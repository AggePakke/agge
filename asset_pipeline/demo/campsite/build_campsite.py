"""Demo 5: small campsite at dusk with cinematic lighting, assembled from all engines.
camper.glb + fire.glb (Sculta), spruce.glb + boulder_game.glb (RootCause -> Hullyeah), lantern_game.glb (Sculta -> Hullyeah)
Run: /opt/assetpipe/venv/bin/python build_campsite.py <parts_dir> <out_dir> [--night]
Outputs: campsite.blend, campsite.glb (Godot), campsite_cine.png (640x360 Cycles), campsite_pixel.png (320x180 palette)
"""
import sys, os, math, json
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "scripts"))
import bl_util as U
import bpy, numpy as np
from mathutils import Vector

args = [a for a in sys.argv[1:] if not a.startswith("--")]
parts, out = os.path.abspath(args[0]), os.path.abspath(args[1])
night = "--night" in sys.argv
os.makedirs(out, exist_ok=True)
s = U.reset()


def imp(name, loc=(0, 0, 0), rot_z=0.0, scale=1.0):
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=os.path.join(parts, name))
    new = [o for o in bpy.data.objects if o not in before]
    shapes = {pb.custom_shape for o in new if o.type == "ARMATURE" for pb in o.pose.bones if pb.custom_shape}
    for o in new:
        if o.name.startswith("UCX_") or "_LOD" in o.name or o in shapes:  # hulls, LODs, bone display shapes
            bpy.data.objects.remove(o)
    roots = [o for o in bpy.data.objects if o not in before and o.parent is None]
    for r in roots:
        r.location = Vector(loc) + r.location; r.rotation_euler.z += math.radians(rot_z); r.scale *= scale
    return roots


# ---- ground: displaced clearing with dirt -> grass blend ----
bpy.ops.mesh.primitive_grid_add(x_subdivisions=160, y_subdivisions=160, size=120)
ground = bpy.context.active_object; ground.name = "Ground"
tex = bpy.data.textures.new("gnoise", "CLOUDS"); tex.noise_scale = 3.0
d = ground.modifiers.new("Disp", "DISPLACE"); d.texture = tex; d.strength = 0.35; d.mid_level = 0.6
U.activate(ground); bpy.ops.object.modifier_apply(modifier="Disp"); bpy.ops.object.shade_smooth()
gm = bpy.data.materials.new("ground"); nt = gm.node_tree
bsdf = nt.nodes["Principled BSDF"]; bsdf.inputs["Roughness"].default_value = 0.95
tc = nt.nodes.new("ShaderNodeTexCoord"); n1 = nt.nodes.new("ShaderNodeTexNoise"); n1.inputs["Scale"].default_value = 0.25
grad = nt.nodes.new("ShaderNodeValToRGB")
grad.color_ramp.elements[0].color = (*U.lin((0.36, 0.30, 0.22)), 1); grad.color_ramp.elements[0].position = 0.45  # trodden dirt
grad.color_ramp.elements[1].color = (*U.lin((0.24, 0.30, 0.16)), 1); grad.color_ramp.elements[1].position = 0.6   # grass
nt.links.new(tc.outputs["Object"], n1.inputs["Vector"]); nt.links.new(n1.outputs["Fac"], grad.inputs["Fac"])
n2 = nt.nodes.new("ShaderNodeTexNoise"); n2.inputs["Scale"].default_value = 60
mix = nt.nodes.new("ShaderNodeMix"); mix.data_type = "RGBA"; mix.blend_type = "OVERLAY"; mix.inputs[0].default_value = 0.4
nt.links.new(grad.outputs["Color"], mix.inputs[6]); nt.links.new(n2.outputs["Color"], mix.inputs[7])
nt.links.new(mix.outputs[2], bsdf.inputs["Base Color"])
bump = nt.nodes.new("ShaderNodeBump"); bump.inputs["Strength"].default_value = 0.3
nt.links.new(n2.outputs["Fac"], bump.inputs["Height"]); nt.links.new(bump.outputs["Normal"], bsdf.inputs["Normal"])
ground.data.materials.append(gm)


def ground_z(x, y):
    from mathutils.bvhtree import BVHTree
    global _bvh
    try:
        _bvh
    except NameError:
        _bvh = BVHTree.FromObject(ground, bpy.context.evaluated_depsgraph_get())
    hit = _bvh.ray_cast(Vector((x, y, 50)), Vector((0, 0, -1)))
    return hit[0].z if hit[0] else 0.0


# ---- props (Z of each item snapped to the ground so nothing floats or sinks) ----
cz = ground_z(0, 0)
imp("camper.glb", (0, 0, cz - 0.02), rot_z=0)
imp("fire.glb", (1.2, -4.2, ground_z(1.2, -4.2) - 0.02))
imp("lantern_game.glb", (0.3, -2.0, ground_z(0.3, -2.0)), scale=1.0)
# hero tree from RootCause (botanical, sparse) + a dense stylized forest ring (bl_util.stylized_conifer)
imp("spruce.glb", (-6, 5, ground_z(-6, 5) - 0.05), rot_z=10)
import random
rnd = random.Random(4)
protos = [U.stylized_conifer(f"SprucePrototype{i}", height=rnd.uniform(8, 13), seed=i) for i in range(4)]
for p in protos:
    p.location = (0, 0, -100)  # parked out of view, instanced below
    U.bake_basecolor(p, res=256)  # procedural needles -> texture, so glTF/Godot keep the colour
for i in range(70):
    ang = rnd.uniform(0, 2 * math.pi); dist = rnd.uniform(9, 40)
    x, y = math.cos(ang) * dist, math.sin(ang) * dist + 6
    if -12 < x < 14 and y < -2:  # keep the camera's sight line to the camper open
        continue
    inst = bpy.data.objects.new(f"Spruce{i}", protos[i % 4].data); U.link(inst)
    inst.location = (x, y, ground_z(x, y) - 0.1); inst.rotation_euler.z = rnd.uniform(0, 6.28)
    inst.scale = (rnd.uniform(0.8, 1.2),) * 3
for p in protos:
    bpy.data.objects.remove(p)
for x, y, r, sc in [(-2.2, -5.0, 30, 0.6), (3.6, -3.2, 100, 0.45), (-4.5, 1.5, 200, 0.9)]:
    imp("boulder_game.glb", (x, y, ground_z(x, y) - 0.15), rot_z=r, scale=sc)

# ---- lights ----
world = bpy.data.worlds.new("sky"); s.world = world
wn = world.node_tree.nodes; sky = wn.new("ShaderNodeTexSky")
try:
    sky.sky_type = "MULTIPLE_SCATTERING"
except TypeError:
    pass
sky.sun_elevation = math.radians(-2.0 if night else 1.2); sky.sun_rotation = math.radians(250)
world.node_tree.links.new(sky.outputs["Color"], wn["Background"].inputs["Color"])
wn["Background"].inputs["Strength"].default_value = 0.02 if night else 0.22
sun = bpy.data.objects.new("Sun", bpy.data.lights.new("Sun", "SUN")); U.link(sun)
sun.data.energy = 0.15 if night else 0.9; sun.data.color = (0.55, 0.65, 1.0) if night else (1.0, 0.55, 0.32)
sun.data.angle = math.radians(3); sun.rotation_euler = (math.radians(82), 0, math.radians(250 - 90))
for name, loc, col, pw, rad in [("Fire", (1.2, -4.2, cz + 0.45), (1.0, 0.45, 0.15), 260, 0.25),
                                ("Lantern", (0.3, -2.0, cz + 0.15), (1.0, 0.75, 0.45), 20, 0.04),
                                ("CamperWindow", (-0.3, 0.2, cz + 1.75), (1.0, 0.7, 0.4), 60, 0.4)]:
    L = bpy.data.objects.new(name, bpy.data.lights.new(name, "POINT")); U.link(L)
    L.location = loc; L.data.color = col; L.data.energy = pw * (1.6 if night else 1.0); L.data.shadow_soft_size = rad

# ---- cinematic camera: low, 35 mm, slight dutch-free three-quarter on the door side ----
cam = bpy.data.objects.new("Cam", bpy.data.cameras.new("Cam")); U.link(cam); s.camera = cam
cam.data.lens = 32; cam.data.dof.use_dof = True; cam.data.dof.focus_distance = 8.5; cam.data.dof.aperture_fstop = 4.0
cam.location = (7.2, -9.5, cz + 1.45)
cam.rotation_euler = (Vector((0.0, -1.2, cz + 1.4)) - cam.location).to_track_quat("-Z", "Y").to_euler()

s.render.resolution_x, s.render.resolution_y = 640, 360
s.cycles.samples = 96; s.cycles.use_denoising = True; s.cycles.max_bounces = 6
s.view_settings.view_transform = "AgX"; s.view_settings.look = "AgX - Medium High Contrast"
# atmospheric depth without a world volume (that blacks out the sky): mist-tinted far geometry via Cycles mist pass is
# overkill here; distance haze comes from the sky colour + DOF instead.
tag = "night" if night else "dusk"
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(out, f"campsite_{tag}.blend"))
s.render.filepath = os.path.join(out, f"campsite_{tag}_cine.png"); bpy.ops.render.render(write_still=True)

# ---- pixel version at half resolution, palette-locked like the game plates (+ fire/lamp light colours) ----
import pixelize as PX
from PIL import Image
here = os.path.dirname(os.path.abspath(__file__))
pal = PX.load_palette(os.path.join(here, "..", "..", "palettes", "still_here_plates.json"), extra="#ffd27a,#ff9a3c")
PX.pixelize(Image.open(s.render.filepath), scale=0.5, pal=pal, dither=0.3).save(os.path.join(out, f"campsite_{tag}_pixel.png"))

U.bake_basecolor(ground, res=1024)

# ---- Godot export (no lights from Cycles world; Godot uses its own environment) ----
U.export_glb(os.path.join(out, "campsite.glb"), anim=False)
print("done", tag)
