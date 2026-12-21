# v76 road blocks as real low-poly models (Agge 2026-12-21: "Vejblokaderne skal
# være 3D modeller"). PS1 look: a few hundred triangles each, flat shading,
# the detail painted into 32-128 px textures (textures.py), nearest filter.
# Run:  /opt/assetpipe/venv/bin/python build_roadblock.py <out_dir>
# Blender is Z-up, metres. Exported Y-up. Each model sits on the ground at z=0.
import sys, os, math, random
import bpy, bmesh
from mathutils import Vector, Matrix, Euler

HERE = os.path.dirname(os.path.abspath(__file__))
TEX = os.path.join(HERE, "tex")
OUT = sys.argv[-1] if len(sys.argv) > 1 and not sys.argv[-1].endswith(".py") else os.path.join(HERE, "out")
os.makedirs(OUT, exist_ok=True)
R = random.Random(7)
_mats = {}


def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    _mats.clear()


def mat(name):
    """An image-textured material; the glb carries the png, Godot sets nearest."""
    if name in _mats:
        return _mats[name]
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    nt = m.node_tree
    bsdf = nt.nodes["Principled BSDF"]
    bsdf.inputs["Roughness"].default_value = 0.95
    img = bpy.data.images.load(os.path.join(TEX, name + ".png"))
    t = nt.nodes.new("ShaderNodeTexImage")
    t.image = img
    t.interpolation = "Closest"
    nt.links.new(t.outputs["Color"], bsdf.inputs["Base Color"])
    _mats[name] = m
    return m


def obj_from_bm(bm, name, material, uv=1.0):
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    ob = bpy.data.objects.new(name, me)
    bpy.context.collection.objects.link(ob)
    me.materials.append(mat(material))
    box_uv(ob, uv)
    for p in me.polygons:
        p.use_smooth = False
    return ob


def box_uv(ob, size):
    """World-size box projection so every surface gets the same texel size."""
    me = ob.data
    uv = me.uv_layers.new(name="UV")
    for poly in me.polygons:
        n = poly.normal
        ax = max(range(3), key=lambda i: abs(n[i]))
        for li in poly.loop_indices:
            v = me.vertices[me.loops[li].vertex_index].co
            if ax == 0:
                u, w = v.y, v.z
            elif ax == 1:
                u, w = v.x, v.z
            else:
                u, w = v.x, v.y
            uv.data[li].uv = (u / size, w / size)


def join(objs, name):
    bpy.ops.object.select_all(action="DESELECT")
    for o in objs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    bpy.ops.object.join()
    ob = bpy.context.active_object
    ob.name = name
    return ob


def export(path, objs):
    bpy.ops.object.select_all(action="DESELECT")
    for o in objs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", use_selection=True,
                              export_apply=True, export_yup=True, export_animations=False)
    tris = sum(sum(len(p.vertices) - 2 for p in o.data.polygons) for o in objs if o.type == "MESH")
    print("wrote", os.path.basename(path), "tris", tris)


def prism(points2d, depth, name, material, uv=1.0, plane="xz", y0=None):
    """Extrude a 2D outline (x, z) along y by depth, centred."""
    bm = bmesh.new()
    y0 = -depth / 2 if y0 is None else y0
    a = [bm.verts.new((x, y0, z)) for x, z in points2d]
    b = [bm.verts.new((x, y0 + depth, z)) for x, z in points2d]
    bm.faces.new(a[::-1])
    bm.faces.new(b)
    n = len(points2d)
    for i in range(n):
        j = (i + 1) % n
        bm.faces.new((a[i], a[j], b[j], b[i]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return obj_from_bm(bm, name, material, uv)


def box(name, material, size, at, rot=(0, 0, 0), uv=1.0):
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    bmesh.ops.scale(bm, vec=size, verts=bm.verts)
    bmesh.ops.transform(bm, matrix=Matrix.Translation(at) @ Euler(rot).to_matrix().to_4x4(), verts=bm.verts)
    return obj_from_bm(bm, name, material, uv)


def cyl(name, material, r, depth, segs, at, rot, r2=None, uv=1.0, jag=0.0):
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=True, segments=segs, radius1=r, radius2=r if r2 is None else r2, depth=depth)
    if jag:
        for v in bm.verts:
            v.co.x *= 1 + R.uniform(-jag, jag)
            v.co.y *= 1 + R.uniform(-jag, jag)
    bmesh.ops.transform(bm, matrix=Matrix.Translation(at) @ Euler(rot).to_matrix().to_4x4(), verts=bm.verts)
    return obj_from_bm(bm, name, material, uv)


# ---------------------------------------------------------------- the tree
def spruce_down(seed=1, length=11.5):
    """A spruce fallen across the road: trunk along +X lying on the asphalt,
    a torn root plate standing up at the base end, drooping branch whorls
    (the ones under the trunk crushed flat), a broken crown and loose twigs."""
    global R
    R = random.Random(seed)
    parts = []
    base_r = 0.42
    tilt = math.radians(4)  # crown end rests a little lower on its branches
    # Trunk: 7-sided, tapering, slightly bent in three pieces.
    bm = bmesh.new()
    rings = []
    segs = 7
    steps = 6
    for s in range(steps + 1):
        f = s / steps
        x = f * length
        r = base_r * (1 - 0.82 * f)
        bend = math.sin(f * 2.4) * 0.25
        zc = base_r + 0.05 - x * math.sin(tilt) * 0.6
        ring = []
        for k in range(segs):
            a = k / segs * math.tau + 0.2
            ring.append(bm.verts.new((x, bend + math.cos(a) * r, max(0.02, zc + math.sin(a) * r))))
        rings.append(ring)
    for s in range(steps):
        for k in range(segs):
            j = (k + 1) % segs
            bm.faces.new((rings[s][k], rings[s][j], rings[s + 1][j], rings[s + 1][k]))
    bm.faces.new(rings[-1][::-1])
    trunk = obj_from_bm(bm, "trunk", "bark", uv=1.4)
    parts.append(trunk)
    # Split, ragged end at the base, light wood showing.
    end = cyl("trunk_end", "wood_end", base_r * 0.98, 0.06, segs, (0.0, 0, base_r + 0.05), (0, math.radians(90), 0), uv=0.7, jag=0.12)
    parts.append(end)
    # Root plate: a jagged disc of soil and roots standing on edge.
    bm = bmesh.new()
    n = 11
    rim = []
    for k in range(n):
        a = k / n * math.tau
        rr = 1.45 * R.uniform(0.72, 1.1)
        rim.append((math.cos(a) * rr, math.sin(a) * rr * 0.85))
    front = [bm.verts.new((-0.05, y, max(-0.1, 1.05 + z))) for y, z in rim]
    back = [bm.verts.new((-0.55 + R.uniform(-.08, .08), y * 0.82, max(-0.1, 1.05 + z * 0.82))) for y, z in rim]
    cf = bm.verts.new((0.08, 0, 0.75))
    cb = bm.verts.new((-0.85, 0, 1.0))
    for k in range(n):
        j = (k + 1) % n
        bm.faces.new((cf, front[k], front[j]))
        bm.faces.new((cb, back[j], back[k]))
        bm.faces.new((front[k], back[k], back[j], front[j]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    parts.append(obj_from_bm(bm, "rootplate", "dirt", uv=1.2))
    # Torn roots sticking out of the plate.
    for k in range(9):
        a = R.uniform(0, math.tau)
        rr = R.uniform(0.9, 1.4)
        y, z = math.cos(a) * rr, 1.05 + math.sin(a) * rr * 0.85
        if z < 0.1:
            continue
        ln = R.uniform(0.5, 1.0)
        rot = (0, math.radians(90) + R.uniform(-0.6, 0.6), a)
        c = cyl("root", "bark", 0.05, ln, 4, (-0.35, y * 1.05, z), (R.uniform(-.5, .5), math.radians(90) + R.uniform(-.5, .5), 0), r2=0.01, uv=0.6)
        parts.append(c)
    # Soil crumbs on the asphalt below the plate.
    for k in range(7):
        parts.append(box("clod", "dirt", (R.uniform(.15, .4), R.uniform(.15, .4), R.uniform(.06, .14)),
                         (R.uniform(-.9, .6), R.uniform(-1.4, 1.4), 0.04), (0, 0, R.uniform(0, 3)), uv=0.8))
    # Branch whorls: flattened 4-sided cones, needle textured. Upward ones
    # stand out, the ones underneath are crushed flat along the road.
    whorls = 12
    for w in range(whorls):
        f = 0.12 + 0.86 * w / (whorls - 1)
        x = f * length
        tr = base_r * (1 - 0.82 * f)
        zc = base_r + 0.05 - x * math.sin(tilt) * 0.6
        bend = math.sin(f * 2.4) * 0.25
        blen = 1.6 * (1 - 0.6 * f) + 0.45
        for b in range(6):
            a = b / 6 * math.tau + R.uniform(-.3, .3) + w
            dy, dz = math.cos(a), math.sin(a)
            if dz < -0.35:
                dz = -0.05; dy = math.copysign(1.0, dy)  # pinned under the trunk: lies flat
            ln = blen * R.uniform(0.75, 1.15)
            bm = bmesh.new()
            bmesh.ops.create_cone(bm, cap_ends=False, segments=5, radius1=0.05, radius2=ln * 0.42, depth=ln)
            for v in bm.verts:  # ragged tips so it reads as needles, not a paper cone
                if v.co.z < 0:
                    v.co.x *= R.uniform(0.6, 1.25); v.co.y *= R.uniform(0.6, 1.25); v.co.z += R.uniform(0, ln * 0.2)
            bmesh.ops.scale(bm, vec=(1.0, 0.45, 1.0), verts=bm.verts)  # flat like a real spruce bough
            # Point the cone (local +z) outwards from the trunk, swept back toward the crown.
            d = Vector((0.45, dy, dz)).normalized()
            q = Vector((0, 0, 1)).rotation_difference(d)
            bmesh.ops.rotate(bm, verts=bm.verts, cent=(0, 0, 0), matrix=q.to_matrix())
            off = d * (tr + ln * 0.5)
            p = Vector((x, bend, zc)) + off
            # Boughs droop: tips sag a little.
            for v in bm.verts:
                v.co += p
                t = (v.co - Vector((x, bend, zc))).length / (ln + tr)
                v.co.z -= 0.35 * t * t * ln * 0.3
                v.co.z = max(0.03, v.co.z)
            parts.append(obj_from_bm(bm, "bough", "needles", uv=0.9))
    # Broken-off crown lying beyond the tip.
    crown = cyl("crown", "needles", 0.9, 2.2, 5, (length + 0.9, 0.2, 0.55), (0, math.radians(84), 0.3), r2=0.05, uv=0.9, jag=0.2)
    parts.append(crown)
    # Loose branches and twigs thrown across the lane by the fall.
    for k in range(6):
        x = R.uniform(1.5, length)
        y = R.choice([-1, 1]) * R.uniform(1.6, 3.2)
        ln = R.uniform(0.8, 1.8)
        parts.append(cyl("twig", "bark", 0.04, ln, 4, (x, y, 0.05), (0, math.radians(90), R.uniform(0, 3.1)), r2=0.015, uv=0.5))
        bm = bmesh.new()
        bmesh.ops.create_cone(bm, cap_ends=False, segments=4, radius1=0.04, radius2=ln * 0.28, depth=ln * 0.8)
        bmesh.ops.scale(bm, vec=(1.0, 0.3, 1.0), verts=bm.verts)
        bmesh.ops.transform(bm, matrix=Matrix.Translation((x, y, 0.09)) @ Euler((math.radians(90), 0, R.uniform(0, 3.1))).to_matrix().to_4x4(), verts=bm.verts)
        parts.append(obj_from_bm(bm, "twigleaf", "needles", uv=0.9))
    # Centre the model on the road crossing: base end on the left shoulder.
    tree = join(parts, "SpruceDown")
    bpy.ops.object.origin_set(type="ORIGIN_GEOMETRY", center="BOUNDS")
    tree.location = (0, 0, tree.dimensions.z / 2)
    bpy.ops.object.transform_apply(location=True)
    return tree


# ---------------------------------------------------------------- the cars
def wreck(name, paint, burnt=False, door_open=True, broken=True, seed=3):
    """A small hatchback/sedan wreck. Body from a side profile, a narrower
    glasshouse, 8-sided wheels, painted lamps. Variants: a door hanging open
    with the dark cabin behind it, a cracked windscreen, burnt on its rims."""
    global R
    R = random.Random(seed)
    parts = []
    L, W = 4.3, 1.72
    ride = 0.12 if burnt else 0.24
    # Lower body side profile (x forward, z up).
    body = [(-L / 2, ride + 0.18), (-L / 2 + 0.05, ride + 0.62), (-L / 2 + 0.95, ride + 0.74),
            (L / 2 - 1.0, ride + 0.74), (L / 2 - 0.05, ride + 0.58), (L / 2, ride + 0.2),
            (L / 2 - 0.25, ride + 0.02), (-L / 2 + 0.25, ride + 0.02)]
    parts.append(prism(body, W, "body", paint, uv=1.6))
    # Glasshouse: pillars and roof as a narrower prism, glass quads on it.
    cab = [(-L / 2 + 0.95, ride + 0.74), (-0.95, ride + 1.36), (0.55, ride + 1.38), (L / 2 - 1.0, ride + 0.74)]
    roof = prism(cab, W - 0.16, "cabin", paint, uv=1.6)
    parts.append(roof)
    # Windows: thin slabs set just proud of the cabin sides and slopes.
    gl = "glass_burnt" if burnt else "glass"
    sw = [(-L / 2 + 1.1, ride + 0.8), (-0.95, ride + 1.28), (0.5, ride + 1.3), (L / 2 - 1.12, ride + 0.8)]
    for side in (-1, 1):
        y0 = side * (W - 0.16) / 2 - (0.02 if side < 0 else 0.0)
        parts.append(prism(sw, 0.02, "sideglass", "interior" if burnt else "glass", uv=1.0, y0=y0))
    # Windscreen and rear glass as sloped quads.
    def slope_glass(p0, p1, matname):
        bm = bmesh.new()
        hw = (W - 0.3) / 2
        v = [bm.verts.new((p0[0], -hw, p0[1])), bm.verts.new((p0[0], hw, p0[1])),
             bm.verts.new((p1[0], hw, p1[1])), bm.verts.new((p1[0], -hw, p1[1]))]
        bm.faces.new(v)
        ob = obj_from_bm(bm, "screen", matname, uv=1.2)
        return ob
    fx = 0.012
    front_glass = "interior" if burnt else ("glass_broken" if broken else "glass")
    parts.append(slope_glass((L / 2 - 1.02 + fx, ride + 0.78), (0.57, ride + 1.34), front_glass))
    parts.append(slope_glass((-L / 2 + 0.97 - fx, ride + 0.78), (-0.97, ride + 1.32), "interior" if burnt else "glass"))
    # Lamps and bumpers.
    for side in (-1, 1):
        parts.append(box("headlamp", "headlamp", (0.04, 0.32, 0.14), (L / 2 + 0.005, side * 0.58, ride + 0.48), uv=0.35))
        parts.append(box("taillamp", "taillamp", (0.04, 0.26, 0.16), (-L / 2 - 0.005, side * 0.6, ride + 0.5), uv=0.35))
    parts.append(box("bumper_f", "trim", (0.12, W + 0.04, 0.16), (L / 2 - 0.02, 0, ride + 0.2), uv=0.5))
    parts.append(box("bumper_r", "trim", (0.12, W + 0.04, 0.16), (-L / 2 + 0.02, 0, ride + 0.2), uv=0.5))
    parts.append(box("sill", "trim", (L - 1.4, W + 0.02, 0.1), (0, 0, ride + 0.08), uv=0.5))
    # Wheels: 8-sided tyres with a hub cap, wheel arches painted dark.
    for sx in (-1, 1):
        for sy in (-1, 1):
            at = (sx * (L / 2 - 0.85), sy * (W / 2 - 0.08), 0.32 if not burnt else 0.24)
            r = 0.32 if not burnt else 0.24
            parts.append(cyl("tyre", "hub" if burnt else "tire", r, 0.22, 8, at, (math.radians(90), 0, 0), uv=0.4))
            parts.append(cyl("hub", "hub", r * 0.62, 0.23, 8, at, (math.radians(90), 0, 0), uv=0.4 * r / 0.32))
    # The open door: driver side (y+), a slab hinged at its front edge,
    # and the dark cabin showing through the gap.
    if door_open:
        dx0, dx1 = 0.15, -0.95
        dl = dx0 - dx1
        parts.append(prism([(dx1, ride + 0.1), (dx1, ride + 1.2), (dx0, ride + 1.22), (dx0, ride + 0.1)], 0.02,
                           "gap", "interior", uv=1.0, y0=W / 2 + 0.003))
        door_shape = [(0, 0.1), (0, 0.72), (-0.05, 0.78), (-dl + 0.12, 1.2), (-dl, 1.2), (-dl, 0.1)]
        door = prism([(x, z + ride) for x, z in door_shape], 0.08, "door", paint, uv=1.6)
        win = prism([(-0.1, ride + 0.8), (-dl + 0.16, ride + 1.15), (-dl + 0.06, ride + 1.15), (-dl + 0.06, ride + 0.8)],
                    0.09, "doorglass", "glass_broken", uv=1.0)
        hinge = Vector((dx0, W / 2 + 0.04, 0))
        for o in (door, win):
            for v in o.data.vertices:
                v.co += Vector((dx0, W / 2 + 0.04, 0))
            o.data.update()
        d = join([door, win], "door")
        bpy.ops.object.origin_set(type="ORIGIN_CURSOR")
        d.location = (0, 0, 0)
        mw = Matrix.Translation(hinge) @ Matrix.Rotation(math.radians(-58), 4, "Z") @ Matrix.Translation(-hinge)
        d.data.transform(mw)
        parts.append(d)
    # Crumpled front: the nose is pushed in and tilted.
    if broken:
        for o in parts[:2]:
            for v in o.data.vertices:
                if v.co.x > L / 2 - 0.4:
                    v.co.x -= 0.18 * (1 if v.co.y > 0 else 0.4)
                    v.co.z -= 0.04
    # Glass and plastic on the road around it.
    for k in range(14 if not burnt else 6):
        bm = bmesh.new()
        c = Vector((R.uniform(-L / 2 - 0.6, L / 2 + 1.2), R.uniform(-W / 2 - 1.2, W / 2 + 1.4), 0.012))
        s = R.uniform(0.05, 0.14)
        a = R.uniform(0, 6.3)
        vs = [bm.verts.new(c + Vector((math.cos(a + i * 2.1) * s * R.uniform(.6, 1.2), math.sin(a + i * 2.1) * s, 0))) for i in range(3)]
        bm.faces.new(vs)
        parts.append(obj_from_bm(bm, "shard", "glass_broken" if not burnt else "trim", uv=0.3))
    car = join(parts, name)
    if burnt:
        # Burnt out: soot over everything, sitting low and a touch crooked.
        car.rotation_euler = (math.radians(2.5), 0, 0)
        bpy.ops.object.transform_apply(rotation=True)
    return car


def triangle():
    """A red warning triangle on its wire stand."""
    parts = []
    s = 0.44
    h = s * math.sqrt(3) / 2
    outer = [(-s / 2, 0.06), (s / 2, 0.06), (0, 0.06 + h)]
    k = 0.07
    inner = [(-s / 2 + k * 1.7, 0.06 + k), (s / 2 - k * 1.7, 0.06 + k), (0, 0.06 + h - k * 2)]
    bm = bmesh.new()
    o = [bm.verts.new((x, 0, z)) for x, z in outer]
    i = [bm.verts.new((x, 0, z)) for x, z in inner]
    o2 = [bm.verts.new((x, 0.025, z)) for x, z in outer]
    i2 = [bm.verts.new((x, 0.025, z)) for x, z in inner]
    for a in range(3):
        b = (a + 1) % 3
        bm.faces.new((o[a], o[b], i[b], i[a]))
        bm.faces.new((o2[b], o2[a], i2[a], i2[b]))
        bm.faces.new((o[a], o2[a], o2[b], o[b]))
        bm.faces.new((i[b], i2[b], i2[a], i[a]))
    tri = obj_from_bm(bm, "triangle", "warn", uv=0.2)
    parts.append(tri)
    parts.append(box("foot", "trim", (0.36, 0.22, 0.02), (0, 0.05, 0.01), uv=0.3))
    parts.append(box("leg", "trim", (0.02, 0.18, 0.02), (0, 0.11, 0.05), (math.radians(-35), 0, 0), uv=0.3))
    return join(parts, "WarningTriangle")


# ---------------------------------------------------------------- build
reset()
t = spruce_down(seed=11)
export(os.path.join(OUT, "spruce_down.glb"), [t])

reset()
a = wreck("WreckHatch", "paint_green", burnt=False, door_open=True, broken=True, seed=3)
export(os.path.join(OUT, "wreck_open.glb"), [a])

reset()
b = wreck("WreckBurnt", "paint_burnt", burnt=True, door_open=False, broken=True, seed=5)
export(os.path.join(OUT, "wreck_burnt.glb"), [b])

reset()
c = wreck("WreckRust", "paint_rust", burnt=False, door_open=False, broken=False, seed=9)
export(os.path.join(OUT, "wreck_rust.glb"), [c])

reset()
w = triangle()
export(os.path.join(OUT, "warning_triangle.glb"), [w])
