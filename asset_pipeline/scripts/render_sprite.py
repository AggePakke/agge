"""Render a 3D asset (.glb/.gltf/.obj/.fbx/.blend) into Still Here style pixel sprites with Blender.

Runs inside Blender's Python (the `bpy` module venv or `blender -b --python`):
  python render_sprite.py -- --in model.glb --out sprite.png [options]

Single sprite      : --out lantern.png --size 128
Turnaround sheet   : --angles 8                      -> sheet + .atlas.json
Animation sheet    : --frames 12 [--action Walk]     -> sheet + .atlas.json (needs an animated glb)
Lighting presets   : --light cabin|day|dusk|night|moon
Palette lock       : --palette ../palettes/still_here_props.json (default) or --palette none
Outline            : --outline 1 (dark 1px rim like the hand-painted sprites), 0 to disable
Weathering         : --weather 0.35 (noise grime multiplied into base colours)

Pipeline: Cycles CPU render at size*supersample with transparent film -> box downsample ->
alpha threshold -> palette snap (perceptual nearest) -> optional outline -> PNG.
"""
import sys, os, json, math, argparse

argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else sys.argv[1:]
ap = argparse.ArgumentParser()
ap.add_argument("--in", dest="inp", required=True, nargs="+")
ap.add_argument("--out", required=True)
ap.add_argument("--size", type=int, default=128, help="target sprite height/width box in px")
ap.add_argument("--supersample", type=int, default=4)
ap.add_argument("--az", type=float, default=30.0, help="camera azimuth deg (0 = front, +Y looking)")
ap.add_argument("--el", type=float, default=12.0, help="camera elevation deg")
ap.add_argument("--persp", type=float, default=0.0, help="0 = orthographic, else lens mm")
ap.add_argument("--angles", type=int, default=1)
ap.add_argument("--frames", type=int, default=1)
ap.add_argument("--action", default="")
ap.add_argument("--fps", type=int, default=12)
ap.add_argument("--light", default="cabin")
ap.add_argument("--palette", default=os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "palettes", "still_here_props.json"))
ap.add_argument("--outline", type=int, default=1)
ap.add_argument("--weather", type=float, default=0.3)
ap.add_argument("--samples", type=int, default=48)
ap.add_argument("--zup", action="store_true", help="input is Z-up already (obj/stl from Rust engines)")
ap.add_argument("--keep-blend", default="", help="save the staged .blend for inspection")
a = ap.parse_args(argv)

import bpy
from mathutils import Vector
import numpy as np

bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene

# ---------- import ----------
for path in a.inp:
    ext = os.path.splitext(path)[1].lower()
    if ext in (".glb", ".gltf"):
        bpy.ops.import_scene.gltf(filepath=path)
    elif ext == ".obj":
        bpy.ops.wm.obj_import(filepath=path, up_axis="Z" if a.zup else "Y", forward_axis="Y" if a.zup else "NEGATIVE_Z")
    elif ext == ".fbx":
        bpy.ops.import_scene.fbx(filepath=path)
    elif ext == ".stl":
        bpy.ops.wm.stl_import(filepath=path)
    elif ext == ".blend":
        with bpy.data.libraries.load(path) as (src, dst):
            dst.objects = src.objects
        for o in dst.objects:
            if o: scene.collection.objects.link(o)
# hide collision hulls / LODs produced by Hullyeah and BoneDry
for o in list(scene.objects):
    n = o.name
    if n.startswith("UCX_") or "_LOD" in n or n.endswith("_col") or "-colonly" in n:
        o.hide_render = True

# the glTF importer adds bone display shapes (e.g. "Icosphere"); never render them
shapes = {pb.custom_shape for o in scene.objects if o.type == "ARMATURE" for pb in o.pose.bones if pb.custom_shape}
for o in shapes:
    o.hide_render = True
meshes = [o for o in scene.objects if o.type == "MESH" and not o.hide_render]
if not meshes:
    sys.exit("no renderable meshes")

# ---------- weathering ----------
def weather(mat, amt):
    if amt <= 0 or not mat or not mat.use_nodes:
        return
    nt = mat.node_tree
    bsdf = next((n for n in nt.nodes if n.type == "BSDF_PRINCIPLED"), None)
    if not bsdf:
        return
    inp = bsdf.inputs["Base Color"]
    noise = nt.nodes.new("ShaderNodeTexNoise"); noise.inputs["Scale"].default_value = 18.0
    noise.inputs["Detail"].default_value = 8.0
    ramp = nt.nodes.new("ShaderNodeValToRGB")
    ramp.color_ramp.elements[0].position = 0.35; ramp.color_ramp.elements[0].color = (1 - amt, 1 - amt * 1.05, 1 - amt * 1.2, 1)
    ramp.color_ramp.elements[1].position = 0.7; ramp.color_ramp.elements[1].color = (1, 1, 1, 1)
    nt.links.new(noise.outputs["Fac"], ramp.inputs["Fac"])
    mix = nt.nodes.new("ShaderNodeMix"); mix.data_type = "RGBA"; mix.blend_type = "MULTIPLY"
    mix.inputs["Factor"].default_value = 1.0
    if inp.is_linked:
        nt.links.new(inp.links[0].from_socket, mix.inputs[6])
    else:
        mix.inputs[6].default_value = inp.default_value
    nt.links.new(ramp.outputs["Color"], mix.inputs[7])
    nt.links.new(mix.outputs[2], inp)
    bsdf.inputs["Roughness"].default_value = max(bsdf.inputs["Roughness"].default_value, 0.45)

for m in bpy.data.materials:
    weather(m, a.weather)

# ---------- bounds ----------
def world_bounds(objs):
    lo = Vector((1e9,) * 3); hi = Vector((-1e9,) * 3)
    deps = bpy.context.evaluated_depsgraph_get()
    for o in objs:
        ev = o.evaluated_get(deps)
        for c in ev.bound_box:
            w = o.matrix_world @ Vector(c)
            lo = Vector(map(min, lo, w)); hi = Vector(map(max, hi, w))
    return lo, hi

# animation range
action = None
if a.frames > 1:
    acts = list(bpy.data.actions)
    if a.action:
        acts = [x for x in acts if x.name == a.action or a.action in x.name] or acts
    if acts:
        action = acts[0]
        for o in scene.objects:
            if o.animation_data is not None:
                o.animation_data.action = action
        f0, f1 = action.frame_range
    else:
        f0, f1 = 1, 1
else:
    f0 = f1 = scene.frame_current

# bounds over the whole animation so the sprite does not jitter in its frame
lo = Vector((1e9,) * 3); hi = Vector((-1e9,) * 3)
steps = max(a.frames, 1)
for i in range(steps):
    scene.frame_set(int(round(f0 + (f1 - f0) * i / max(steps, 1))))
    l, h = world_bounds(meshes)
    lo = Vector(map(min, lo, l)); hi = Vector(map(max, hi, h))
center = (lo + hi) / 2
radius = (hi - lo).length / 2

# ---------- camera ----------
cam_data = bpy.data.cameras.new("cam")
cam = bpy.data.objects.new("cam", cam_data); scene.collection.objects.link(cam); scene.camera = cam
if a.persp > 0:
    cam_data.lens = a.persp
else:
    cam_data.type = "ORTHO"; cam_data.ortho_scale = radius * 2.05
cam_data.clip_end = radius * 50

def place_cam(az, el):
    az, el = math.radians(az), math.radians(el)
    d = radius * (6 if a.persp == 0 else 3.2 * 50 / a.persp)
    # glTF imports are Y-up -> Blender -Y forward; az 0 looks at the front (-Y side)
    cam.location = center + Vector((math.sin(az) * math.cos(el), -math.cos(az) * math.cos(el), math.sin(el))) * d
    cam.rotation_euler = (center - cam.location).to_track_quat("-Z", "Y").to_euler()

# ---------- lighting presets ----------
PRESETS = {
    #        key (az, el, kelvin-ish rgb, power), fill, world colour, world strength
    "cabin": [((45, 40), (1.0, 0.78, 0.52), 4.0), ((-120, 20), (0.45, 0.55, 0.75), 1.2), (0.20, 0.16, 0.12), 0.35],
    "day":   [((40, 50), (1.0, 0.96, 0.90), 4.5), ((-130, 25), (0.70, 0.80, 1.00), 1.5), (0.55, 0.62, 0.70), 0.6],
    "dusk":  [((70, 12), (1.0, 0.55, 0.30), 4.0), ((-110, 30), (0.35, 0.40, 0.70), 1.4), (0.25, 0.22, 0.30), 0.4],
    "night": [((-60, 35), (0.45, 0.55, 0.90), 2.2), ((50, 15), (1.0, 0.65, 0.35), 1.8), (0.04, 0.05, 0.08), 0.25],
    "moon":  [((-60, 45), (0.55, 0.65, 1.00), 2.6), ((120, 10), (0.20, 0.25, 0.40), 0.6), (0.03, 0.04, 0.07), 0.2],
}
key, fill, wcol, wstr = PRESETS.get(a.light, PRESETS["cabin"])
for nm, ((laz, lel), col, pw) in (("key", key), ("fill", fill)):
    ld = bpy.data.lights.new(nm, "SUN"); ld.color = col; ld.energy = pw; ld.angle = math.radians(8)
    lo_ = bpy.data.objects.new(nm, ld); scene.collection.objects.link(lo_)
    lo_.rotation_euler = (Vector((math.sin(math.radians(laz)), -math.cos(math.radians(laz)), math.tan(math.radians(lel))))).to_track_quat("Z", "Y").to_euler()
world = bpy.data.worlds.new("w"); scene.world = world; world.use_nodes = True
bg = world.node_tree.nodes["Background"]; bg.inputs[0].default_value = (*wcol, 1); bg.inputs[1].default_value = wstr

# ---------- render settings ----------
scene.render.engine = "CYCLES"
scene.cycles.device = "CPU"; scene.cycles.samples = a.samples; scene.cycles.use_denoising = True
scene.render.film_transparent = True
scene.view_settings.view_transform = "AgX"; scene.view_settings.look = "AgX - Medium High Contrast"
S = a.size * a.supersample
scene.render.resolution_x = scene.render.resolution_y = S
scene.render.image_settings.file_format = "PNG"; scene.render.image_settings.color_mode = "RGBA"
if a.keep_blend:
    bpy.ops.wm.save_as_mainfile(filepath=os.path.abspath(a.keep_blend))

# ---------- palette ----------
pal = None
if a.palette and a.palette != "none" and os.path.exists(a.palette):
    cols = json.load(open(a.palette))["colors"]
    pal = np.array([[int(c[i:i + 2], 16) for i in (1, 3, 5)] for c in cols], dtype=np.float32)

def to_lab(rgb):
    c = rgb / 255.0
    c = np.where(c > 0.04045, ((c + 0.055) / 1.055) ** 2.4, c / 12.92)
    M = np.array([[0.4124, 0.3576, 0.1805], [0.2126, 0.7152, 0.0722], [0.0193, 0.1192, 0.9505]])
    xyz = c @ M.T / np.array([0.9505, 1.0, 1.089])
    f = np.where(xyz > 0.008856, np.cbrt(xyz), 7.787 * xyz + 16 / 116)
    return np.stack([116 * f[..., 1] - 16, 500 * (f[..., 0] - f[..., 1]), 200 * (f[..., 1] - f[..., 2])], -1)

pal_lab = to_lab(pal) if pal is not None else None

def pixelate(path):
    img = bpy.data.images.load(path)
    w, h = img.size
    arr = np.array(img.pixels[:], dtype=np.float32).reshape(h, w, 4)[::-1]  # top-down, linear->already display (PNG)
    bpy.data.images.remove(img)
    k = a.supersample
    arr = arr.reshape(h // k, k, w // k, k, 4)
    alpha = arr[..., 3].mean(axis=(1, 3))
    # premultiplied average so edges do not pick up black fringe
    rgb = (arr[..., :3] * arr[..., 3:4]).sum(axis=(1, 3)) / np.maximum(arr[..., 3].sum(axis=(1, 3))[..., None], 1e-6)
    rgb = np.clip(rgb * 255, 0, 255)
    mask = alpha > 0.45
    if pal is not None:
        lab = to_lab(rgb)
        d = ((lab[..., None, :] - pal_lab[None, None]) ** 2).sum(-1)
        rgb = pal[d.argmin(-1)]
    out = np.zeros((h // k, w // k, 4), dtype=np.uint8)
    out[..., :3] = rgb.astype(np.uint8); out[..., 3] = np.where(mask, 255, 0)
    if a.outline:
        m = mask
        edge = np.zeros_like(m)
        edge[1:] |= m[:-1]; edge[:-1] |= m[1:]; edge[:, 1:] |= m[:, :-1]; edge[:, :-1] |= m[:, 1:]
        edge &= ~m
        dark = pal[0] if pal is not None else np.array([20, 16, 14])
        out[edge, :3] = dark; out[edge, 3] = 255
    return out

def crop_box(frames):
    ys, xs = np.nonzero(np.any(np.stack([f[..., 3] for f in frames]), axis=0))
    return (xs.min(), ys.min(), xs.max() + 1, ys.max() + 1) if len(xs) else (0, 0, frames[0].shape[1], frames[0].shape[0])

def save_png(arr, path):
    h, w = arr.shape[:2]
    img = bpy.data.images.new("o", w, h, alpha=True)
    img.pixels[:] = (arr[::-1].astype(np.float32) / 255.0).ravel()
    img.filepath_raw = path; img.file_format = "PNG"; img.save()
    bpy.data.images.remove(img)

# ---------- render loop ----------
tmp = os.path.abspath(a.out) + ".tmp.png"
frames = []
n_ang = max(a.angles, 1); n_fr = max(a.frames, 1)
for ai in range(n_ang):
    place_cam(a.az + 360.0 * ai / n_ang, a.el)
    for fi in range(n_fr):
        scene.frame_set(int(round(f0 + (f1 - f0) * fi / n_fr)) if n_fr > 1 else int(f0))
        scene.render.filepath = tmp
        bpy.ops.render.render(write_still=True)
        frames.append(pixelate(tmp))
os.remove(tmp)

x0, y0, x1, y1 = crop_box(frames)
x0, y0 = max(x0 - 1, 0), max(y0 - 1, 0)
frames = [f[y0:y1 + 1, x0:x1 + 1] for f in frames]
fh, fw = frames[0].shape[:2]
if len(frames) == 1:
    save_png(frames[0], a.out)
    print(f"sprite {a.out} {fw}x{fh}")
else:
    cols = n_fr if n_fr > 1 else min(n_ang, 8)
    rows = math.ceil(len(frames) / cols)
    sheet = np.zeros((rows * fh, cols * fw, 4), dtype=np.uint8)
    for i, f in enumerate(frames):
        r, c = divmod(i, cols)
        sheet[r * fh:(r + 1) * fh, c * fw:(c + 1) * fw] = f
    save_png(sheet, a.out)
    meta = {"image": os.path.basename(a.out), "frame_w": fw, "frame_h": fh, "cols": cols, "rows": rows,
            "angles": n_ang, "frames_per_angle": n_fr, "fps": a.fps, "loop": n_fr > 1,
            "angle_step_deg": 360.0 / n_ang, "light": a.light}
    json.dump(meta, open(os.path.splitext(a.out)[0] + ".atlas.json", "w"), indent=1)
    print(f"sheet {a.out} {cols}x{rows} frames of {fw}x{fh}")
