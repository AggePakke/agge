# v73 proposal: the camper from outside, low-poly, PS1 textures (Blender bpy).
import sys, math
sys.path.insert(0, "/opt/assetpipe/work/v73"); sys.path.insert(0, "/home/user/agge/asset_pipeline/scripts")
import bpy, bmesh
import numpy as np
from mathutils import Vector
import bl_util as U
import importlib.util
spec = importlib.util.spec_from_file_location("bp", "/opt/assetpipe/work/v73/build_props.py")
OUT = sys.argv[-1]

def tex(name, size, color, dirt=0.1, seed=1, streaks=False):
    rng = np.random.default_rng(seed)
    a = np.zeros((size, size, 4), np.float32)
    a[..., :3] = np.array(color) * (1 - dirt + dirt*2*rng.random((size, size, 1)))
    if streaks:
        for _ in range(size//3):
            x = rng.integers(0, size); l = rng.integers(size//6, size//2)
            a[size-l:, x, :3] *= 0.86
    a[..., 3] = 1
    img = bpy.data.images.new(name, size, size); img.pixels = a.ravel(); img.pack()
    return img

def mat(name, img, rough=0.8, metal=0.0):
    m = bpy.data.materials.new(name); m.use_nodes = True
    nt = m.node_tree; b = nt.nodes["Principled BSDF"]
    t = nt.nodes.new("ShaderNodeTexImage"); t.image = img; t.interpolation = "Closest"
    nt.links.new(t.outputs["Color"], b.inputs["Base Color"])
    b.inputs["Roughness"].default_value = rough; b.inputs["Metallic"].default_value = metal
    return m

U.reset()
M = {
 "white": mat("c_white", tex("c_white", 32, (0.78, 0.76, 0.70), 0.035, 1, True)),
 "glass": mat("c_glass", tex("c_glass", 16, (0.10, 0.13, 0.15), 0.15, 2), rough=0.15),
 "red": mat("c_red", tex("c_red", 8, (0.55, 0.14, 0.10), 0.1, 3)),
 "blue": mat("c_blue", tex("c_blue", 8, (0.18, 0.24, 0.40), 0.1, 4)),
 "black": mat("c_black", tex("c_black", 8, (0.06, 0.06, 0.06), 0.2, 5)),
 "metal": mat("c_metal", tex("c_metal", 8, (0.45, 0.46, 0.46), 0.2, 6), rough=0.4, metal=0.6),
 "solar": mat("c_solar", tex("c_solar", 8, (0.10, 0.14, 0.24), 0.2, 7), rough=0.2),
 "rust": mat("c_rust", tex("c_rust", 16, (0.32, 0.20, 0.13), 0.25, 8)),
}
parts = []
def box(s, at, m, bevel=0.0, rot=(0,0,0)):
    bm = bmesh.new(); bmesh.ops.create_cube(bm, size=1.0)
    for v in bm.verts: v.co = Vector((v.co.x*s[0], v.co.y*s[1], v.co.z*s[2]))
    if bevel: bmesh.ops.bevel(bm, geom=list(bm.edges), offset=bevel, segments=1, affect="EDGES")
    me = bpy.data.meshes.new("b"); bm.to_mesh(me); bm.free()
    o = bpy.data.objects.new("b", me); U.link(o); o.location = at; o.rotation_euler = rot
    o.data.materials.append(M[m]); U.smart_uv(o); parts.append(o); return o
def cyl(r, h, at, m, seg=8, rot=(math.radians(90), 0, 0)):
    bm = bmesh.new(); bmesh.ops.create_cone(bm, cap_ends=True, segments=seg, radius1=r, radius2=r, depth=h)
    me = bpy.data.meshes.new("c"); bm.to_mesh(me); bm.free()
    o = bpy.data.objects.new("c", me); U.link(o); o.location = at; o.rotation_euler = rot
    o.data.materials.append(M[m]); U.smart_uv(o); parts.append(o); return o

W = 2.35
# Living box, cab-over and cab.
box((5.0, W, 2.45), (-0.9, 0, 1.75), "white", 0.08)
box((1.5, W-0.05, 0.75), (2.15, 0, 2.55), "white", 0.12)
box((1.45, W-0.15, 1.15), (2.15, 0, 1.15), "white", 0.06)
box((0.75, W-0.25, 0.7), (3.05, 0, 0.85), "white", 0.08)   # hood
box((0.06, W-0.45, 0.6), (2.86, 0, 1.55), "glass", rot=(0, math.radians(-18), 0))  # windshield
for s in (-1, 1):
    box((0.9, 0.03, 0.5), (2.2, s*(W/2-0.06), 1.5), "glass")           # cab side windows
    box((5.0, 0.02, 0.10), (-0.9, s*(W/2+0.005), 1.30), "red")         # stripes
    box((5.0, 0.02, 0.05), (-0.9, s*(W/2+0.005), 1.18), "blue")
    box((1.4, 0.02, 0.10), (2.15, s*(W/2-0.01), 1.30), "red")
    for x in (-2.6, -0.4):
        box((1.0, 0.03, 0.55), (x, s*(W/2+0.01), 2.05), "glass")       # living windows
    for x in (2.25, -2.3):
        cyl(0.42, 0.28, (x, s*(W/2-0.12), 0.42), "black", 10)          # tyres
        cyl(0.22, 0.30, (x, s*(W/2-0.12), 0.42), "metal", 8)           # hubs
box((0.9, 0.03, 1.85), (0.9, -(W/2+0.01), 1.45), "white", 0.01)        # door
box((0.4, 0.03, 0.3), (0.9, -(W/2+0.025), 1.95), "glass")              # door window
box((0.12, 0.04, 0.05), (0.62, -(W/2+0.04), 1.45), "metal")            # handle
box((0.06, 0.6, 0.05), (0.9, -(W/2+0.25), 0.35), "metal")              # step
# Roof: solar panel, AC, vent; rear ladder and spare wheel.
box((1.3, 0.9, 0.05), (-0.4, 0.3, 3.02), "solar")
box((0.7, 0.6, 0.25), (-2.2, 0, 3.1), "white", 0.04)
box((0.4, 0.4, 0.1), (1.1, 0, 3.0), "metal")
for y in (-0.35, -0.75):
    box((0.04, 0.04, 2.2), (-3.43, y, 1.9), "metal")
for z in (1.1, 1.5, 1.9, 2.3, 2.7):
    box((0.04, 0.44, 0.03), (-3.43, -0.55, z), "metal")
cyl(0.38, 0.25, (-3.5, 0.5, 1.4), "black", 10, rot=(0, math.radians(90), 0))
box((0.2, W, 0.18), (3.45, 0, 0.55), "metal", 0.03)                    # bumper
box((0.15, W-0.1, 0.18), (-3.45, 0, 0.5), "metal", 0.03)
for s in (-1, 1):
    box((0.03, 0.25, 0.18), (3.43, s*0.8, 0.95), "glass")              # headlights
    box((0.03, 0.2, 0.3), (-3.42, s*0.95, 0.95), "red")                # tail lights
box((5.8, W-0.3, 0.25), (0.2, 0, 0.45), "rust")                        # chassis/underside
U.activate(parts[0], parts); bpy.ops.object.join()
o = bpy.context.active_object; o.name = "Camper"
print("TRIS camper", sum(len(p.vertices)-2 for p in o.data.polygons))
U.export_glb(f"{OUT}/camper.glb", [o], anim=False)
