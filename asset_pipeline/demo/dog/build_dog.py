"""Demo 2+4: organic, rigged and skinned dog with a looping trot. Blender (bpy) only.
Run: /opt/assetpipe/venv/bin/python build_dog.py <out_dir>
Outputs: dog.glb (skinned + 'Trot' clip, Godot ready), dog.blend, dog_LOD1.glb
"""
import sys, os, math
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "scripts"))
import bl_util as U
import bpy

out = os.path.abspath(sys.argv[-1] if len(sys.argv) > 1 else ".")
os.makedirs(out, exist_ok=True)
U.reset()

# ---- body graph (Z-up, +X forward, metres; medium dog ~0.55 m at the shoulder) ----
N = {
    "pelvis": ((-0.24, 0, 0.50), (0.13, 0.12)),
    "mid": ((0.00, 0, 0.50), (0.14, 0.13)),
    "chest": ((0.19, 0, 0.48), (0.17, 0.16)),
    "neck": ((0.31, 0, 0.64), 0.095),
    "head": ((0.41, 0, 0.73), (0.11, 0.1)),
    "muzzle": ((0.51, 0, 0.70), 0.06),
    "nose": ((0.565, 0, 0.695), 0.035),
    "tail0": ((-0.35, 0, 0.55), 0.045),
    "tail1": ((-0.44, 0, 0.60), 0.03),
    "tail2": ((-0.55, 0, 0.58), 0.018),
}
for s, y in (("L", 0.075), ("R", -0.075)):
    N.update({
        f"sho{s}": ((0.22, y, 0.42), 0.075), f"elb{s}": ((0.23, y * 1.1, 0.26), 0.05),
        f"wri{s}": ((0.22, y * 1.1, 0.08), 0.034), f"fpaw{s}": ((0.27, y * 1.1, 0.025), (0.035, 0.03)),
        f"hip{s}": ((-0.24, y, 0.43), 0.1), f"kne{s}": ((-0.17, y * 1.1, 0.27), 0.065),
        f"hoc{s}": ((-0.28, y * 1.1, 0.12), 0.036), f"bpaw{s}": ((-0.25, y * 1.1, 0.025), (0.035, 0.03)),
        f"ear{s}": ((0.39, y * 0.75, 0.82), 0.04), f"eart{s}": ((0.375, y * 0.9, 0.92), 0.008),
    })
E = [("pelvis", "mid"), ("mid", "chest"), ("chest", "neck"), ("neck", "head"), ("head", "muzzle"),
     ("muzzle", "nose"), ("pelvis", "tail0"), ("tail0", "tail1"), ("tail1", "tail2")]
for s in "LR":
    E += [("chest", f"sho{s}"), (f"sho{s}", f"elb{s}"), (f"elb{s}", f"wri{s}"), (f"wri{s}", f"fpaw{s}"),
          ("pelvis", f"hip{s}"), (f"hip{s}", f"kne{s}"), (f"kne{s}", f"hoc{s}"), (f"hoc{s}", f"bpaw{s}"),
          ("head", f"ear{s}"), (f"ear{s}", f"eart{s}")]

body = U.creature("Dog", N, E, subsurf=2, root="mid")
fur = U.procedural_mat("dog_fur", base=(0.55, 0.40, 0.25), dark=(0.10, 0.07, 0.05), belly=(0.80, 0.70, 0.55), noise_scale=55)
body.data.materials.append(fur)
# eyes and nose tip as separate small meshes parented to the head bone later
eyes = []
for s, y in (("L", 0.045), ("R", -0.045)):
    bpy.ops.mesh.primitive_uv_sphere_add(radius=0.014, location=(0.49, y * 1.15, 0.765), segments=12, ring_count=8)
    e = bpy.context.active_object; e.name = f"Eye{s}"; eyes.append(e)
eye_mat = U.solid_mat("eye", (0.03, 0.02, 0.02), rough=0.15)
for e in eyes:
    e.data.materials.append(eye_mat)

# ---- skeleton ----
B = [("root", "mid", (0.0, 0, 0.62), None),
     ("spine", "pelvis", "chest", "root"), ("neck", "chest", "head", "spine"), ("head", "head", "nose", "neck"),
     ("tail", "tail0", "tail2", "spine")]
for s in "LR":
    B += [(f"upperarm.{s}", f"sho{s}", f"elb{s}", "spine"), (f"forearm.{s}", f"elb{s}", f"wri{s}", f"upperarm.{s}", True),
          (f"fpaw.{s}", f"wri{s}", f"fpaw{s}", f"forearm.{s}", True),
          (f"thigh.{s}", f"hip{s}", f"kne{s}", "spine"), (f"shin.{s}", f"kne{s}", f"hoc{s}", f"thigh.{s}", True),
          (f"bpaw.{s}", f"hoc{s}", f"bpaw{s}", f"shin.{s}", True), (f"ear.{s}", f"ear{s}", f"eart{s}", "head")]
arm = U.armature_from_graph("DogRig", N, B)
U.bind(body, arm)
arm.data.bones.active = arm.data.bones["head"]  # eyes ride the head bone rigidly
U.activate(arm, select=eyes)
bpy.ops.object.parent_set(type="BONE", keep_transform=True)
U.bake_basecolor(body, res=512)

# ---- looping trot (diagonal pairs: front-L with back-R) ----
def trot(pb, t):
    """Bone roll puts local Z sideways: rotation (0, 0, a) swings in the walking plane, (a, 0, 0) yaws."""
    sw, sw2 = math.sin(t), math.sin(t + math.pi)
    lift = lambda x: max(0.0, math.sin(x)) * 0.9
    pb["root"].location = (0, 0.015 * math.cos(2 * t), 0)            # bob twice per cycle
    pb["spine"].rotation_euler = (0.04 * math.sin(t), 0, 0)
    pb["upperarm.L"].rotation_euler = (0, 0, 0.45 * sw); pb["forearm.L"].rotation_euler = (0, 0, lift(t + 1.4))
    pb["upperarm.R"].rotation_euler = (0, 0, 0.45 * sw2); pb["forearm.R"].rotation_euler = (0, 0, lift(t + math.pi + 1.4))
    pb["thigh.R"].rotation_euler = (0, 0, 0.40 * sw); pb["shin.R"].rotation_euler = (0, 0, -lift(t + 1.6))
    pb["thigh.L"].rotation_euler = (0, 0, 0.40 * sw2); pb["shin.L"].rotation_euler = (0, 0, -lift(t + math.pi + 1.6))
    pb["tail"].rotation_euler = (0.45 * math.sin(2 * t), 0, 0.1)
    pb["head"].rotation_euler = (0, 0, 0.06 * math.sin(2 * t + 0.6))
    pb["ear.L"].rotation_euler = (0, 0, 0.2 * math.sin(2 * t + 1.0)); pb["ear.R"].rotation_euler = (0, 0, 0.2 * math.sin(2 * t + 1.3))

bpy.context.scene.render.fps = 12  # set before keying; clip = 16 frames = 1.33 s
U.key_loop(arm, 16, trot, name="Trot-loop")  # "-loop" suffix: Godot imports it as a looping clip

bpy.ops.wm.save_as_mainfile(filepath=os.path.join(out, "dog.blend"))
U.export_glb(os.path.join(out, "dog.glb"), objs=[arm, body] + eyes, anim=True)
# LOD1: decimated copy, same skeleton
U.decimate(body, 0.35)
U.export_glb(os.path.join(out, "dog_LOD1.glb"), objs=[arm, body] + eyes, anim=True)
print("tris", sum(len(p.vertices) - 2 for p in body.data.polygons), "bones", len(arm.data.bones))
