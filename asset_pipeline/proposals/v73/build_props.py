# v73 proposals: low-poly PS1-style props with small pixel textures (Blender bpy).
import sys, math, random
sys.path.insert(0, "/home/user/agge/asset_pipeline/scripts")
import bpy, bmesh
import numpy as np
from mathutils import Vector, Matrix
import bl_util as U

OUT = sys.argv[-1]

def tex(name, size, fn, seed=1):
    rng = np.random.default_rng(seed)
    a = np.zeros((size, size, 4), np.float32)
    fn(a, rng, size)
    a[..., 3] = 1.0
    img = bpy.data.images.new(name, size, size)
    img.pixels = a[::-1].ravel()
    img.pack()
    return img

def mat(name, img, rough=0.8, metal=0.0):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    nt = m.node_tree
    b = nt.nodes["Principled BSDF"]
    t = nt.nodes.new("ShaderNodeTexImage"); t.image = img; t.interpolation = "Closest"
    nt.links.new(t.outputs["Color"], b.inputs["Base Color"])
    b.inputs["Roughness"].default_value = rough
    b.inputs["Metallic"].default_value = metal
    return m

def wood(a, r, n):
    base = np.array([0.42, 0.27, 0.15])
    for y in range(n):
        g = 0.85 + 0.15*math.sin(y*0.9 + r.random()*0.5)
        a[y, :, :3] = base*g
    a[..., :3] *= (0.92 + 0.12*r.random((n, n, 1)))
    for _ in range(6):
        y = r.integers(0, n); a[y, :, :3] *= 0.7

def steel(a, r, n):
    a[..., :3] = np.array([0.36, 0.37, 0.38]) * (0.85 + 0.2*r.random((n, n, 1)))
    rust = r.random((n, n)) < 0.18
    a[rust, :3] = np.array([0.42, 0.22, 0.12]) * (0.8 + 0.3*r.random((rust.sum(), 1)))
    a[:, : n//8, :3] = np.array([0.72, 0.73, 0.72])  # honed edge strip

def red_paint(a, r, n):
    a[..., :3] = np.array([0.50, 0.10, 0.08]) * (0.85 + 0.2*r.random((n, n, 1)))
    chip = r.random((n, n)) < 0.22
    a[chip, :3] = np.array([0.20, 0.20, 0.21])

def enamel(a, r, n):
    a[..., :3] = np.array([0.30, 0.42, 0.50]) * (0.9 + 0.12*r.random((n, n, 1)))
    for _ in range(40):
        x, y = r.integers(0, n, 2)
        a[max(0, y-1):y+1, max(0, x-1):x+2, :3] = np.array([0.08, 0.08, 0.09])
    a[n-4:, :, :3] = np.array([0.08, 0.08, 0.09])  # dark rim

def plastic(a, r, n):
    a[..., :3] = np.array([0.43, 0.47, 0.46]) * (0.93 + 0.08*r.random((n, n, 1)))
    for _ in range(20):
        x, y = r.integers(0, n, 2)
        a[y, x:x+3, :3] *= 0.75   # scuffs

def obj_from_bm(name, bm, m):
    me = bpy.data.meshes.new(name); bm.to_mesh(me); bm.free()
    o = bpy.data.objects.new(name, me); U.link(o)
    o.data.materials.append(m)
    U.smart_uv(o)
    return o

def join(objs, name):
    U.activate(objs[0], objs)
    bpy.ops.object.join()
    o = bpy.context.active_object; o.name = name
    return o

def cyl(name, r, h, seg, m, at=(0,0,0), rot=(0,0,0), r2=None):
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=True, segments=seg, radius1=r, radius2=r if r2 is None else r2, depth=h)
    o = obj_from_bm(name, bm, m)
    o.location = at; o.rotation_euler = rot
    return o

def box(name, s, m, at=(0,0,0), bevel=0.0):
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    for v in bm.verts: v.co = Vector((v.co.x*s[0], v.co.y*s[1], v.co.z*s[2]))
    if bevel > 0:
        bmesh.ops.bevel(bm, geom=list(bm.edges), offset=bevel, segments=1, affect="EDGES")
    o = obj_from_bm(name, bm, m)
    o.location = at
    return o

def apply_all(o):
    U.activate(o)
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)

# ---------- axe ----------
def axe():
    U.reset()
    mw = mat("ax_wood", tex("ax_wood", 32, wood, 3))
    ms = mat("ax_steel", tex("ax_steel", 32, steel, 4), rough=0.5, metal=0.6)
    handle = cyl("handle", 0.023, 0.62, 6, mw, at=(0, 0, 0.31))
    # slight swell at the end
    knob = cyl("knob", 0.024, 0.05, 6, mw, at=(0, 0, 0.02))
    # head: an extruded wedge profile in the XZ plane
    bm = bmesh.new()
    prof = [(-0.05, 0.585), (0.04, 0.59), (0.17, 0.65), (0.20, 0.54), (0.17, 0.43), (0.04, 0.50), (-0.05, 0.505)]
    vs = [bm.verts.new((x, -0.018, z)) for x, z in prof]
    f = bm.faces.new(vs)
    ext = bmesh.ops.extrude_face_region(bm, geom=[f])
    for v in [e for e in ext["geom"] if isinstance(e, bmesh.types.BMVert)]: v.co.y += 0.036
    # thin the blade edge
    for v in bm.verts:
        if v.co.x > 0.1: v.co.y *= 0.25
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    head = obj_from_bm("head", bm, ms)
    return join([handle, knob, head], "Axe")

# ---------- crowbar ----------
def crowbar():
    U.reset()
    mr = mat("cb_paint", tex("cb_paint", 32, red_paint, 5), rough=0.6, metal=0.3)
    pts = [(0, 0, 0.0), (0, 0, 0.62), (0, 0.02, 0.68), (0, 0.06, 0.71), (0, 0.10, 0.70), (0, 0.12, 0.66)]
    curve = bpy.data.curves.new("cb", "CURVE"); curve.dimensions = "3D"
    sp = curve.splines.new("POLY"); sp.points.add(len(pts)-1)
    for p, c in zip(sp.points, pts): p.co = (*c, 1)
    curve.bevel_depth = 0.02; curve.bevel_resolution = 1
    o = bpy.data.objects.new("bar", curve); U.link(o)
    U.activate(o); bpy.ops.object.convert(target="MESH")
    o = bpy.context.active_object
    o.data.materials.append(mr); U.smart_uv(o)
    claw = box("claw", (0.045, 0.08, 0.012), mr, at=(0, -0.03, -0.01))
    claw.rotation_euler = (math.radians(25), 0, 0)
    return join([o, claw], "Crowbar")

# ---------- pot ----------
def pot():
    U.reset()
    me = mat("pot_enamel", tex("pot_enamel", 32, enamel, 6), rough=0.35)
    body = cyl("body", 0.13, 0.15, 12, me, at=(0, 0, 0.075), r2=0.125)
    bm = bmesh.new(); bm.from_mesh(body.data)
    top = [f for f in bm.faces if f.normal.z > 0.9]
    bmesh.ops.delete(bm, geom=top, context="FACES")
    bm.to_mesh(body.data); bm.free()
    sol = body.modifiers.new("t", "SOLIDIFY"); sol.thickness = 0.008
    U.activate(body); bpy.ops.object.modifier_apply(modifier="t")
    parts = [body]
    for s in (-1, 1):
        parts.append(box("ear%d" % s, (0.045, 0.02, 0.012), me, at=(s*0.15, 0, 0.13), bevel=0.004))
    lid = cyl("lid", 0.128, 0.012, 12, me, at=(0, 0, 0.158), r2=0.10)
    knob = cyl("knob", 0.016, 0.02, 6, me, at=(0, 0, 0.175))
    parts += [lid, knob]
    return join(parts, "Pot")

# ---------- 24 L water jug ----------
def jug():
    U.reset()
    mp = mat("jug_plastic", tex("jug_plastic", 32, plastic, 7), rough=0.7)
    dark = mat("jug_dark", tex("jug_dark", 8, lambda a, r, n: a.__setitem__((..., slice(0, 3)), np.array([0.12, 0.13, 0.13])), 8))
    win = mat("jug_win", tex("jug_win", 8, lambda a, r, n: a.__setitem__((..., slice(0, 3)), np.array([0.35, 0.62, 0.62])), 9), rough=0.2)
    body = box("body", (0.36, 0.24, 0.40), mp, at=(0, 0, 0.20), bevel=0.04)
    handle_l = box("hl", (0.04, 0.03, 0.08), mp, at=(-0.08, 0, 0.44))
    handle_r = box("hr", (0.04, 0.03, 0.08), mp, at=(0.08, 0, 0.44))
    handle_t = box("ht", (0.20, 0.035, 0.03), mp, at=(0, 0, 0.485), bevel=0.008)
    cap = cyl("cap", 0.035, 0.04, 8, dark, at=(0.13, 0.0, 0.42))
    window = box("win", (0.03, 0.005, 0.28), win, at=(-0.10, -0.121, 0.19))
    tap = cyl("tap", 0.02, 0.05, 6, dark, at=(0.12, -0.135, 0.05), rot=(math.radians(90), 0, 0))
    return join([body, handle_l, handle_r, handle_t, cap, window, tap], "WaterJug")

for name, fn in [("axe", axe), ("crowbar", crowbar), ("pot", pot), ("water_jug", jug)]:
    o = fn()
    print("TRIS", name, sum(len(p.vertices) - 2 for p in o.data.polygons))
    U.export_glb(f"{OUT}/{name}.glb", [o], anim=False)
