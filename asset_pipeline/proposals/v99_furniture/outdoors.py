# v99: what stands outside. The camper as the inside says it is: the door and
# the solid kitchen wall on one side, the long red curtains on the other, the
# stove pipe through the roof. Then the things around a fire.
#   python outdoors.py /tmp/furn [names]
# Directions as in kit.py. The camper keeps the measurements of
# house_phase.build_camper: nose at -x, entry door on +z.
import bpy, bmesh, sys, math, random
from math import sin, cos, pi, tau
from mathutils import Vector
from kit import Piece, R
OUT = sys.argv[1]
ONLY = sys.argv[2].split(",") if len(sys.argv) > 2 else []
ALL = {}


def piece(fn):
    ALL[fn.__name__] = fn
    return fn


def hull(profile, half, inset, steps=3):
    """A closed outline in x and y, pulled out to both sides with a rounded shoulder."""
    t = bmesh.new()
    n = len(profile)
    cx, cy = sum(p[0] for p in profile) / n, sum(p[1] for p in profile) / n
    norms = []
    for i in range(n):
        a, b, c = profile[i - 1], profile[i], profile[(i + 1) % n]
        d = Vector((c[0] - a[0], c[1] - a[1])).normalized()
        q = Vector((d.y, -d.x))
        if q.dot(Vector((b[0] - cx, b[1] - cy))) < 0:
            q = -q
        norms.append(q)
    rings = []
    seq = [(-half + inset * (1 - cos(k / steps * pi / 2)), inset * (1 - sin(k / steps * pi / 2))) for k in range(steps + 1)]
    seq = seq + [(-z, d) for z, d in reversed(seq)]
    for z, d in seq:
        rings.append([t.verts.new((p[0] - q.x * d, p[1] - q.y * d, z)) for p, q in zip(profile, norms)])
    for a, b in zip(rings, rings[1:]):
        for i in range(n):
            j = (i + 1) % n
            t.faces.new((a[i], a[j], b[j], b[i]))
    t.faces.new(rings[0])
    t.faces.new(list(reversed(rings[-1])))
    bmesh.ops.recalc_face_normals(t, faces=t.faces)
    return t


def carve(t, holes):
    """Cut boxes (at, size) out of a shape."""
    def ob(bm, name):
        me = bpy.data.meshes.new(name)
        bm.to_mesh(me)
        o = bpy.data.objects.new(name, me)
        bpy.context.collection.objects.link(o)
        return o
    body = ob(t, "body")
    for at, size in holes:
        c = bmesh.new()
        if len(size) == 2:
            # A wheel well: (radius, depth), the round way across the camper.
            bmesh.ops.create_cone(c, cap_ends=True, segments=24, radius1=size[0], radius2=size[0], depth=size[1])
            for v in c.verts:
                v.co += Vector(at)
            size = (1, 1, 1)
            at = (0, 0, 0)
        else:
            bmesh.ops.create_cube(c, size=1.0)
        for v in c.verts:
            v.co = Vector((v.co.x * size[0] + at[0], v.co.y * size[1] + at[1], v.co.z * size[2] + at[2]))
        cut = ob(c, "cut")
        m = body.modifiers.new("b", "BOOLEAN")
        m.operation = "DIFFERENCE"
        m.solver = "EXACT"
        m.object = cut
    bpy.context.view_layer.update()
    dg = bpy.context.evaluated_depsgraph_get()
    r = bmesh.new()
    r.from_mesh(body.evaluated_get(dg).to_mesh())
    for o in list(bpy.context.collection.objects):
        if o.name.startswith(("body", "cut")):
            bpy.data.objects.remove(o)
    bmesh.ops.triangulate(r, faces=[f for f in r.faces if len(f.verts) > 4], quad_method="BEAUTY", ngon_method="EAR_CLIP")
    for lay in list(r.verts.layers.float.values()):
        r.verts.layers.float.remove(lay)
    return r


def curtain(p, m, x0, x1, y0, y1, z, face, folds):
    def f(u, v):
        return (x0 + (x1 - x0) * u, y0 + (y1 - y0) * v, z + face * (0.018 * sin(u * folds * tau) + 0.006 * sin(u * folds * 3.1 * tau)))
    p.sheet(m, f, folds * 6, 4, 0.004)


def window(p, x, y, w, h, side, cloth="wine", open_=0.0):
    """A camper window: rubber, a dark pane, the curtain behind it."""
    z = side * 1.15
    r = 0.055
    for sx in (-1, 1):
        p.box("rubber", (x + sx * (w / 2 + 0.02), y, z), (0.05, h + 0.09, 0.05), 0.014, seg=2)
    for sy in (-1, 1):
        p.box("rubber", (x, y + sy * (h / 2 + 0.02), z), (w + 0.09, 0.05, 0.05), 0.014, seg=2)
    p.box("pane", (x, y, z - side * 0.075), (w + 0.04, h + 0.04, 0.02), 0)
    if open_ <= 0:
        curtain(p, cloth, x - w / 2 - 0.01, x + w / 2 + 0.01, y - h / 2, y + h / 2, z - side * 0.045, side, int(w * 9))
    else:
        k = w * (1 - open_) / 2
        for sx in (-1, 1):
            a, b = x + sx * w / 2, x + sx * (w / 2 - k)
            curtain(p, cloth, min(a, b), max(a, b), y - h / 2, y + h / 2, z - side * 0.045, side, max(2, int(k * 11)))
    p.box("chrome", (x, y - h * 0.12, z - side * 0.004), (w, 0.012, 0.012), 0)


@piece
def camper(p):
    W = 1.15
    back, roof = 3.58, 3.05
    side = [(-1.62, 0.50), (back - 0.02, 0.50), (back, 0.60), (back, 2.80), (back - 0.05, 2.94), (back - 0.18, 3.03), (back - 0.36, roof),
            (0.4, roof + 0.02), (-2.30, roof), (-2.62, 3.00), (-2.84, 2.88), (-2.97, 2.66), (-2.94, 2.46), (-2.76, 2.32), (-2.40, 2.25), (-1.62, 2.22)]
    t = hull(side, W, 0.10)
    holes = [((-0.70, 1.42, W), (0.80, 1.96, 0.60))]
    for x, y, w, h, s in WINDOWS:
        holes.append(((x, y, s * W), (w, h, 0.16)))
    holes.append(((back, 1.95, 0.0), (0.16, 0.50, 0.94)))
    holes.append(((-2.93, 2.64, 0.0), (0.16, 0.26, 1.24)))
    for s in (-1, 1):
        holes.append(((2.05, 0.44, s * W), (0.52, 1.0)))
    p.add(carve(t, holes), "coach")
    cab = [(-1.60, 0.52), (-1.60, 2.24), (-2.56, 2.24), (-2.68, 2.18), (-3.08, 1.50), (-3.16, 1.42), (-3.58, 1.30), (-3.68, 1.20), (-3.71, 1.02), (-3.71, 0.55)]
    p.add(carve(hull(cab, 1.02, 0.07), [((-2.86, 0.44, s * 1.02), (0.52, 0.6)) for s in (-1, 1)] + [((-3.395, 1.40, 0), (0.45, 0.46, 1.74))]), "coach")
    # Windscreen, two panes, wipers.
    lean = math.degrees(math.atan2(0.40, 0.68))
    for s in (-1, 1):
        p.box("pane", (-2.905, 1.835, s * 0.455), (0.02, 0.60, 0.84), 0.006, turn=(0, 0, lean * -1))
        p.tube("black", [(-3.115, 1.475, s * 0.25), (-3.01, 1.68, s * 0.52)], 0.010, 5)
    for y, dx in ((1.50, 0.205), (2.17, -0.205)):
        p.box("rubber", (-2.905 - dx * 0.99 + 0.0, y, 0), (0.05, 0.05, 1.86), 0.012, turn=(0, 0, -lean))
    for z in (-0.92, 0, 0.92):
        p.box("rubber", (-2.908, 1.835, z), (0.035, 0.72, 0.05), 0.010, turn=(0, 0, -lean))
    # Grille, lamps, bumper, plate.
    p.box("black", (-3.705, 0.98, 0), (0.03, 0.30, 1.08), 0.01)
    for i in range(5):
        p.box("chrome", (-3.722, 0.87 + i * 0.055, 0), (0.016, 0.020, 1.04), 0.004)
    for s in (-1, 1):
        p.lathe("chrome", (-3.70, 1.02, s * 0.76), [(0.135, 0), (0.135, 0.03), (0.112, 0.036)], 16, (0, 0, 90))
        p.lathe("lamp", (-3.70, 1.02, s * 0.76), [(0.112, 0.02), (0.08, 0.044), (0.0, 0.052)], 16, (0, 0, 90))
        p.box("amber", (-3.71, 0.80, s * 0.76), (0.03, 0.06, 0.22), 0.01)
        # Side window, door seam, handle, mirror on two arms.
        p.box("rubber", (-2.28, 1.83, s * 1.018), (0.84, 0.62, 0.02), 0.02, seg=2)
        p.box("pane", (-2.28, 1.83, s * 1.024), (0.76, 0.54, 0.02), 0.012)
        for x in (-2.76, -1.80):
            p.box("black", (x, 1.36, s * 1.018), (0.012, 1.46, 0.012), 0)
        p.box("black", (-2.28, 0.64, s * 1.018), (0.96, 0.012, 0.012), 0)
        p.tube("chrome", [(-2.02, 1.38, s * 1.02), (-2.02, 1.38, s * 1.055), (-1.88, 1.38, s * 1.055), (-1.88, 1.38, s * 1.02)], 0.011, 6)
        for y in (1.72, 1.98):
            p.tube("black", [(-2.74, y, s * 1.01), (-2.86, y, s * 1.24)], 0.010, 5)
        p.box("black", (-2.87, 1.85, s * 1.27), (0.05, 0.36, 0.20), 0.025, seg=2)
        p.box("mirror", (-2.842, 1.85, s * 1.27), (0.008, 0.31, 0.16), 0.004)
    p.box("chrome", (-3.80, 0.60, 0), (0.12, 0.17, 2.20), 0.04, seg=2)
    p.box("plate", (-3.866, 0.60, 0.55), (0.012, 0.11, 0.32), 0.004)
    # The stripe: blue with a red line over it, along both sides and the cab.
    for s in (-1, 1):
        for a, b, z in ((-1.55, 3.42, W), (-3.55, -1.62, 1.02)):
            cut = [(a, b)] if s < 0 or b < -1.6 else [(a, -1.14), (-0.26, b)]
            for l, r in cut:
                p.box("band", ((l + r) / 2, 1.10, s * (z + 0.004)), (r - l, 0.15, 0.010), 0)
                p.box("stripe", ((l + r) / 2, 1.225, s * (z + 0.004)), (r - l, 0.045, 0.010), 0)
        p.box("band", (0.60, 2.80, s * (W + 0.002)), (5.6, 0.035, 0.010), 0)
        p.box("chrome", (0.98, 0.70, s * (W + 0.006)), (4.9, 0.022, 0.018), 0.004)
    for s in (-1, 1):
        for x, y, w, h, q in WINDOWS:
            if q == s:
                window(p, x, y, w, h, s)
    # The luton's little window and the one at the back, with red at the sides.
    p.box("pane", (-2.89, 2.64, 0), (0.02, 0.28, 1.26), 0)
    for s in (-1, 1):
        p.box("rubber", (-2.955, 2.64, s * 0.64), (0.05, 0.33, 0.05), 0.012)
        p.box("rubber", (-2.95 + s * 0.012, 2.64 + s * 0.15, 0), (0.05, 0.05, 1.30), 0.012)
        p.box("rubber", (back, 1.95, s * 0.49), (0.05, 0.58, 0.05), 0.012)
        p.box("rubber", (back, 1.95 + s * 0.27, 0), (0.05, 0.05, 1.02), 0.012)
        def f(u, v, s=s):
            return (back - 0.045 + 0.015 * sin(u * 3 * tau), 1.70 + 0.5 * v, s * (0.47 - 0.17 * u))
        p.sheet("wine", f, 16, 3, 0.004)
    p.box("pane", (back - 0.075, 1.95, 0), (0.02, 0.52, 0.96), 0)
    # Wheels in dark arches with a lip.
    for x, twin in ((-2.86, False), (2.05, True)):
        for s in (-1, 1):
            face = 1.02 if x < 0 else W
            p.cyl("under", (x, 0.44, s * (face - (0.48 if twin else 0.29))), 0.515, 0.02, seg=22, turn=(90, 0, 0), soft=False)
            arc = [(x + 0.53 * cos(a), 0.44 + 0.53 * sin(a), s * (face + 0.012)) for a in [pi * k / 14 for k in range(15)]]
            p.tube("coach", arc, 0.028, 6)
            z = s * (face - 0.13)
            p.lathe("rubber", (x, 0.40, z), [(0.21, -0.12), (0.30, -0.135), (0.37, -0.12), (0.40, -0.07), (0.40, 0.07), (0.37, 0.12), (0.30, 0.135), (0.21, 0.12)], 22, (90, 0, 0))
            for k in range(22):
                a = tau * k / 22
                p.box("rubber", (x + cos(a) * 0.40, 0.40 + sin(a) * 0.40, z), (0.022, 0.05, 0.19), 0, turn=(0, 0, math.degrees(a)))
            q = s * 90
            p.lathe("metal", (x, 0.40, z + s * 0.10), [(0.215, 0.02), (0.20, 0.0), (0.15, -0.02), (0.10, 0.02), (0.08, 0.05), (0.0, 0.055)], 18, (90 if s > 0 else -90, 0, 0))
            for k in range(5):
                a = tau * k / 5
                p.cyl("black", (x + cos(a) * 0.135, 0.40 + sin(a) * 0.135, z + s * 0.095), 0.017, 0.03, seg=6, turn=(90, 0, 0))
            if twin:
                p.lathe("rubber", (x, 0.40, z - s * 0.29), [(0.21, -0.12), (0.37, -0.12), (0.40, -0.07), (0.40, 0.07), (0.37, 0.12), (0.21, 0.12)], 18, (90, 0, 0))
            # A mud flap.
            p.box("rubber", (x + 0.56, 0.36, s * (face - 0.15)), (0.012, 0.34, 0.28), 0, turn=(0, 0, 4))
    p.box("under", (0.15, 0.44, 0), (6.9, 0.16, 1.7), 0.02)
    for x in (-0.6, 1.0):
        p.box("under", (x, 0.34, -0.55), (0.8, 0.26, 0.5), 0.04)
    p.tube("grime", [(0.9, 0.30, -0.95), (2.9, 0.30, -0.95), (3.62, 0.27, -0.92)], 0.035, 8)
    # Step, inside of the doorway: floor, warm wood, the red curtain, a lamp.
    p.box("metal", (-0.70, 0.30, W + 0.17), (0.74, 0.03, 0.32), 0.008)
    for s in (-1, 1):
        p.box("metal", (-0.70 + s * 0.30, 0.38, W + 0.03), (0.03, 0.18, 0.06), 0.004)
    p.box("wood", (-0.70, 0.452, W - 0.15), (0.80, 0.02, 0.30), 0)
    p.box("inwood", (-0.70, 1.42, W - 0.292), (0.80, 1.96, 0.012), 0)
    p.box("inred", (-0.94, 1.80, W - 0.28), (0.32, 0.72, 0.02), 0)
    p.box("glowlamp", (-0.50, 2.20, W - 0.27), (0.20, 0.06, 0.04), 0.01)
    p.box("inwood", (-0.52, 0.95, W - 0.20), (0.42, 0.9, 0.18), 0.01)
    p.box("counter", (-0.52, 1.41, W - 0.19), (0.46, 0.04, 0.21), 0.006)
    for x, m in ((-0.62, "jam0"), (-0.50, "cream"), (-0.40, "jam1")):
        p.cyl(m, (x, 1.48, W - 0.20), 0.035, 0.10, seg=8)
    for s in (-1, 1):
        p.box("chrome", (-0.70 + s * 0.415, 1.42, W + 0.004), (0.035, 2.02, 0.03), 0.006)
    p.box("chrome", (-0.70, 2.415, W + 0.004), (0.86, 0.035, 0.03), 0.006)
    p.box("lamp", (-0.70, 2.53, W + 0.035), (0.24, 0.075, 0.07), 0.018, seg=2)
    # Awning in its cassette; hatches, filler, the kitchen's vent.
    p.box("enamel", (1.45, 2.88, W + 0.07), (3.9, 0.13, 0.13), 0.035, seg=2)
    p.box("canvas", (1.45, 2.825, W + 0.11), (3.84, 0.03, 0.03), 0.01)
    for x in (-0.42, 3.32):
        p.box("metal", (x, 2.86, W + 0.07), (0.05, 0.17, 0.16), 0.012)
        p.tube("metal", [(x, 2.80, W + 0.03), (x, 1.42, W + 0.03)], 0.012, 5)
    for x, y, w, h in ((0.62, 0.86, 0.62, 0.42), (3.10, 0.80, 0.50, 0.36)):
        p.box("black", (x, y, W + 0.002), (w, h, 0.014), 0)
        p.box("coach", (x, y, W + 0.008), (w - 0.03, h - 0.03, 0.018), 0.008)
        p.box("chrome", (x + w * 0.32, y, W + 0.022), (0.06, 0.035, 0.014), 0.004)
    for y in (1.62, 2.12):
        p.box("enamel", (1.75, y, W + 0.008), (0.52, 0.26, 0.02), 0.006)
        for i in range(5):
            p.box("black", (1.75, y - 0.09 + i * 0.045, W + 0.020), (0.44, 0.014, 0.008), 0)
    p.cyl("black", (0.05, 0.92, W + 0.012), 0.065, 0.02, seg=12, turn=(90, 0, 0))
    # The back: lamps, bumper, ladder, spare wheel under a cover, a plate.
    for s in (-1, 1):
        p.box("black", (back + 0.006, 0.98, s * 0.93), (0.03, 0.46, 0.18), 0.01)
        p.box("tail", (back + 0.022, 1.08, s * 0.93), (0.03, 0.22, 0.15), 0.012)
        p.box("amber", (back + 0.022, 0.90, s * 0.93), (0.03, 0.10, 0.15), 0.012)
        p.tube("metal", [(back, 0.95, -0.76 + s * 0.17), (back + 0.09, 1.00, -0.76 + s * 0.17), (back + 0.09, 2.92, -0.76 + s * 0.17), (back - 0.02, 3.14, -0.76 + s * 0.17), (back - 0.35, 3.16, -0.76 + s * 0.17), (back - 0.36, 3.04, -0.76 + s * 0.17)], 0.017, 7)
    for i in range(8):
        p.tube("metal", [(back + 0.09, 1.10 + i * 0.25, -0.93), (back + 0.09, 1.10 + i * 0.25, -0.59)], 0.013, 6)
    p.box("metal", (back + 0.06, 0.55, 0), (0.12, 0.16, 2.24), 0.03, seg=2)
    p.lathe("canvas", (back, 1.16, 0.40), [(0.37, 0.0), (0.38, 0.05), (0.37, 0.15), (0.32, 0.19), (0.0, 0.20)], 22, (0, 0, -90))
    p.box("plate", (back + 0.03, 0.80, 0.0), (0.012, 0.11, 0.32), 0.004)
    # Roof: hatch, solar panel, the stove pipe, a rack with what didn't fit.
    p.box("enamel", (-0.35, 3.09, 0), (0.56, 0.10, 0.56), 0.03, seg=2)
    p.box("pane", (-0.35, 3.142, 0), (0.44, 0.012, 0.44), 0)
    p.box("black", (0.75, 3.09, -0.30), (1.10, 0.035, 0.68), 0.006)
    for i in range(6):
        p.box("solar", (0.75 - 0.45 + i * 0.18, 3.112, -0.30), (0.165, 0.01, 0.62), 0)
    p.cyl("metal", (2.95, 3.22, 0.72), 0.065, 0.36, seg=12)
    p.lathe("metal", (2.95, 3.40, 0.72), [(0.05, 0.0), (0.05, 0.05), (0.115, 0.055), (0.03, 0.12), (0.0, 0.12)], 12)
    for s in (-1, 1):
        p.tube("metal", [(1.6, 3.05, s * 0.55), (1.6, 3.17, s * 0.55), (2.7, 3.17, s * 0.55), (2.7, 3.05, s * 0.55)], 0.014, 6)
    p.box("canvas2", (2.12, 3.24, 0.12), (0.86, 0.26, 0.60), 0.08, seg=3)
    for x in (1.92, 2.32):
        p.box("rope", (x, 3.245, 0.12), (0.03, 0.275, 0.615), 0.01)
    p.tube("black", [(-2.0, 3.02, 0.7), (-1.9, 3.75, 0.72)], 0.007, 4)


# x, y, width, height, side. The kitchen has no window; the sofa side has.
WINDOWS = [(-1.02, 2.02, 0.62, 0.56, -1), (0.42, 2.02, 1.50, 0.62, -1), (2.30, 2.02, 1.10, 0.62, -1)]


@piece
def camper_bonnet(p):
    # Hinge at the origin (the foot of the windscreen), the nose at -x.
    slope = math.degrees(math.atan2(0.125, 0.45))
    p.box("coach", (-0.235, -0.055, 0), (0.49, 0.028, 1.80), 0.012, turn=(0, 0, slope), seg=2)
    p.box("under", (-0.235, -0.075, 0), (0.44, 0.012, 1.68), 0, turn=(0, 0, slope))
    for z in (-0.45, 0.45):
        p.box("coach", (-0.24, -0.038, z), (0.40, 0.02, 0.05), 0.008, turn=(0, 0, slope))
    p.box("chrome", (-0.44, -0.095, 0), (0.05, 0.02, 0.20), 0.006, turn=(0, 0, slope))


@piece
def engine(p):
    # What is under it. The hose, the belt, the bolt and the steam are the game's.
    p.box("under", (0, -0.005, 0), (0.44, 0.02, 1.70), 0)
    p.box("metal", (0.06, 0.055, 0), (0.30, 0.11, 0.60), 0.012, seg=2)
    for i in range(7):
        p.box("metal", (-0.10, 0.05, -0.27 + i * 0.09), (0.03, 0.09, 0.016), 0.004)
    p.box("red", (0.06, 0.125, 0), (0.22, 0.05, 0.54), 0.022, seg=3)
    p.box("red", (0.06, 0.153, 0), (0.12, 0.014, 0.44), 0.006)
    for z in (-0.24, 0.24):
        for x in (-0.02, 0.14):
            p.cyl("chrome", (x, 0.150, z), 0.011, 0.016, seg=6)
    p.lathe("black", (0.09, 0.162, 0.17), [(0.035, 0), (0.038, 0.02), (0.02, 0.026), (0.0, 0.026)], 10)
    # Plugs and leads to the distributor.
    p.lathe("black", (0.17, 0.10, -0.40), [(0.04, 0), (0.045, 0.05), (0.03, 0.07), (0.0, 0.075)], 12)
    for i in range(4):
        z = -0.18 + i * 0.12
        p.cyl("cream", (-0.075, 0.125, z), 0.011, 0.04, seg=7, turn=(0, 0, 35))
        p.tube("black", [(-0.085, 0.145, z), (-0.09, 0.185, z - 0.02), (-0.02, 0.200, z - 0.10), (0.09, 0.19, -0.33 + i * 0.012), (0.165, 0.17, -0.40 + i * 0.012)], 0.0075, 5)
    # Air filter, a round tin on a pipe.
    p.lathe("blue", (0.09, 0.155, -0.06), [(0.0, 0.0), (0.09, 0.0), (0.105, 0.012), (0.105, 0.048), (0.09, 0.058), (0.0, 0.062)], 18)
    p.lathe("chrome", (0.09, 0.215, -0.06), [(0.016, 0.0), (0.012, 0.014), (0.0, 0.016)], 8)
    # Battery, strapped down.
    p.box("black", (0.05, 0.07, 0.60), (0.20, 0.14, 0.30), 0.010)
    p.box("rubber", (0.05, 0.142, 0.60), (0.205, 0.012, 0.305), 0.004)
    for z, m in ((0.50, "red"), (0.70, "blue")):
        p.cyl("metal", (0.0, 0.158, z), 0.014, 0.025, seg=8)
        p.box(m, (0.0, 0.168, z), (0.045, 0.022, 0.035), 0.006)
    p.tube("red", [(0.0, 0.175, 0.50), (0.07, 0.19, 0.44), (0.14, 0.13, 0.36), (0.16, 0.08, 0.28)], 0.009, 6)
    p.tube("black", [(0.0, 0.175, 0.70), (0.06, 0.18, 0.78), (0.16, 0.10, 0.82)], 0.009, 6)
    p.box("metal", (0.05, 0.156, 0.60), (0.02, 0.008, 0.33), 0)
    # Coolant bottle, washer bottle, their pipes.
    p.box("cream", (0.06, 0.07, -0.60), (0.17, 0.13, 0.19), 0.03, seg=3)
    p.cyl("blue", (0.06, 0.148, -0.60), 0.036, 0.028, seg=12)
    p.tube("rubber", [(0.02, 0.11, -0.50), (-0.02, 0.13, -0.42), (-0.10, 0.10, -0.36)], 0.016, 7)
    p.box("cream", (0.10, 0.05, -0.77), (0.12, 0.09, 0.09), 0.02, seg=2)
    # The top of the radiator at the front.
    p.box("black", (-0.205, 0.02, -0.02), (0.035, 0.07, 1.10), 0.008)
    p.cyl("brass", (-0.205, 0.062, -0.44), 0.026, 0.02, seg=10)
    for i in range(18):
        p.box("metal", (-0.224, 0.02, -0.52 + i * 0.06), (0.006, 0.06, 0.008), 0)


@piece
def camper_door(p):
    # Hinge at the origin, the door along +z when it stands wide open.
    p.box("coach", (-0.025, 1.42, 0.41), (0.045, 1.94, 0.80), 0.015, seg=2)
    p.box("inwood", (0.002, 1.42, 0.41), (0.010, 1.84, 0.72), 0)
    p.box("rubber", (-0.045, 1.90, 0.41), (0.02, 0.48, 0.48), 0.012, seg=2)
    p.box("pane", (-0.054, 1.90, 0.41), (0.014, 0.40, 0.40), 0.008)
    p.box("band", (-0.050, 1.10, 0.41), (0.008, 0.15, 0.80), 0)
    p.box("stripe", (-0.050, 1.225, 0.41), (0.008, 0.045, 0.80), 0)
    p.tube("chrome", [(-0.05, 1.40, 0.70), (-0.09, 1.40, 0.70), (-0.09, 1.28, 0.70), (-0.05, 1.28, 0.70)], 0.012, 6)


# ------------------------------------------------------------- around the fire

def board_run(p, m, a, b, w, t, r=2.0):
    a, b = Vector(a), Vector(b)
    d = b - a
    yaw = math.degrees(math.atan2(-d.z, d.x))
    pitch = math.degrees(math.atan2(d.y, math.hypot(d.x, d.z)))
    p.box(m, tuple((a + b) / 2), (d.length, t, w), min(t, w) * 0.2, turn=(0, yaw, pitch))


@piece
def camp_chair(p):
    # Folding chair with torn webbing.
    for x in (-0.29, 0.29):
        p.tube("metal", [(x, 0.0, -0.26), (x, 0.44, 0.22)], 0.014, 6)
        p.tube("metal", [(x, 0.0, 0.26), (x, 0.46, -0.24), (x, 0.90, -0.40)], 0.014, 6)
        p.box("wood", (x, 0.62, -0.02), (0.05, 0.022, 0.44), 0.008)
        p.tube("metal", [(x, 0.44, 0.18), (x, 0.61, 0.16)], 0.010, 5)
    for z, y in ((-0.24, 0.45), (0.22, 0.44)):
        p.tube("metal", [(-0.29, y, z), (0.29, y, z)], 0.013, 6)
    for i in range(6):
        z = -0.22 + i * 0.085
        if i == 4:
            p.tube("cloth", [(-0.28, 0.44, z), (-0.10, 0.36, z + 0.02), (-0.04, 0.26, z + 0.03)], 0.012, 5)
            continue
        def f(u, v, z=z):
            return (-0.29 + 0.58 * u, 0.445 - 0.05 * sin(pi * u), z + 0.066 * (v - 0.5))
        p.sheet("cloth", f, 8, 1, 0.004)
    for i in range(5):
        y, z = 0.55 + i * 0.075, -0.275 - i * 0.0275
        def g(u, v, y=y, z=z):
            return (-0.29 + 0.58 * u, y + 0.056 * (v - 0.5), z - 0.045 * sin(pi * u))
        p.sheet("cloth", g, 8, 1, 0.004)


@piece
def lean_to(p):
    # A tarp over a line between two poles, sagging, one corner loose.
    def f(u, v):
        x = (u - 0.5) * 2.4
        s = (v - 0.5) * 2
        sag = 0.12 * (1 - (2 * u - 1) ** 2)
        y = 1.18 - sag - abs(s) * 1.02 + 0.10 * sin(abs(s) * pi) * -0.6 + 0.02 * sin(u * 21 + v * 9)
        z = s * (0.98 + 0.05 * sin(u * 9))
        if u > 0.8 and v > 0.8:
            y += 0.35 * (u - 0.8) * 5 * (v - 0.8) * 5
        return (x, max(0.02, y), z)
    p.sheet("canvas", f, 16, 18, 0.008)
    for s in (-1, 1):
        p.tube("bark", [(s * 1.24, -0.05, 0.02), (s * 1.22, 1.28, -0.02)], 0.028, 7)
        p.tube("rope", [(s * 1.22, 1.20, 0), (s * 1.95, 0.02, 0.0)], 0.008, 4)
        p.box("bark", (s * 1.95, 0.05, 0), (0.03, 0.18, 0.03), 0.004, turn=(0, 0, s * 18))
    p.tube("rope", [(-1.22, 1.20, 0), (0, 1.07, 0), (1.22, 1.20, 0)], 0.010, 5)
    def q(u, v):
        return ((u - 0.5) * 1.7, 0.03 + 0.05 * sin(v * pi) * (1 + 0.3 * sin(u * 25)), (v - 0.5) * 0.66 + 0.1)
    p.sheet("cloth2", q, 20, 8, 0.012)


@piece
def grate(p):
    for z in (-0.24, 0.24):
        p.tube("grime", [(-0.70, 0, z), (0.70, 0, z)], 0.012, 6)
    for i in range(11):
        x = -0.62 + i * 0.124
        p.tube("grime", [(x, 0.006, -0.25), (x, -0.004 + 0.012 * sin(i), 0), (x, 0.006, 0.25)], 0.006, 5)


@piece
def stick(p):
    # One piece of firewood, 0.7 long, lying along x around y 0.
    p.tube("bark", [(-0.35, 0, 0), (-0.12, 0.012, 0.008), (0.14, -0.008, -0.006), (0.35, 0.006, 0.004)], 0.040, 8)
    for s in (-1, 1):
        p.cyl("rings", (s * 0.352, 0.002, 0.0), 0.036, 0.006, seg=8, turn=(0, 0, 90), soft=False)


@piece
def rowboat(p):
    # Upside down on the bank: planked, peeling, the keel in the air.
    n, k = 16, 8
    def f(u, v):
        t = 2 * u - 1
        w = 0.56 * (1 - abs(t) ** 2.6) + 0.03
        if t > 0.86:
            w = max(w, 0.26)
        a = pi * v
        h = 0.46 - 0.10 * abs(t) ** 2
        return (t * 1.55, 0.02 + h * sin(a) ** 0.62 + 0.05 * abs(t) ** 3, -cos(a) * w)
    p.sheet("green", f, 22, 14, 0.02)
    for v in (0.14, 0.26, 0.38, 0.62, 0.74, 0.86):
        line = []
        for i in range(17):
            a = Vector(f(i / 16, v))
            line.append((a.x, a.y + 0.004, a.z * 1.012))
        p.tube("trim", line, 0.010, 4)
    p.tube("trim", [(-1.52, 0.30, 0), (-1.2, 0.47, 0), (0, 0.52, 0), (1.2, 0.47, 0), (1.56, 0.30, 0)], 0.026, 6)
    for s in (0.0, 1.0):
        p.tube("wood", [tuple(Vector(f(i / 16, s)) + Vector((0, 0.01, 0))) for i in range(17)], 0.026, 6)
    # An oar leaned over it.
    p.tube("pine", [(-1.1, 0.03, 0.95), (0.55, 0.44, 0.34)], 0.022, 7)
    p.box("pine", (-1.32, 0.02, 1.03), (0.46, 0.022, 0.15), 0.008, turn=(0, 20, 6))


@piece
def pump(p):
    p.box("stone", (0, 0.04, 0.05), (1.5, 0.14, 1.3), 0.03, seg=2)
    p.lathe("pumpgreen", (0, 0.10, 0), [(0.15, 0), (0.15, 0.03), (0.08, 0.06), (0.075, 0.70), (0.11, 0.74), (0.115, 0.95), (0.13, 0.97), (0.13, 1.00), (0.05, 1.05), (0.02, 1.12)], 14)
    p.tube("pumpgreen", [(0, 0.92, 0.08), (0, 0.93, 0.26), (0, 0.90, 0.36), (0, 0.80, 0.40)], 0.042, 8)
    p.box("pumpgreen", (0, 1.13, -0.10), (0.05, 0.10, 0.16), 0.01)


@piece
def pump_handle(p):
    p.tube("pumpgreen", [(0, 0, 0.12), (0, 0.02, -0.10), (0, -0.03, -0.55), (0, -0.09, -0.82)], 0.020, 7)
    p.lathe("wood", (0, -0.09, -0.86), [(0.0, -0.06), (0.03, -0.05), (0.032, 0.05), (0.0, 0.06)], 8, (80, 0, 0))


@piece
def rail(p):
    # Two metres of guardrail, with its post at the left end.
    def f(u, v):
        a = v * 2 - 1
        return (u * 2.02 - 0.01, 0.66 + a * 0.16, 0.05 + 0.045 * cos(a * pi * 1.5))
    p.sheet("metal", f, 4, 14, 0.006)
    p.box("trim", (0, 0.30, -0.06), (0.14, 1.0, 0.12), 0.012)
    p.cyl("grime", (0, 0.66, 0.07), 0.022, 0.03, seg=6, turn=(90, 0, 0))


@piece
def bag(p):
    p.lathe("bag", (0, 0, 0), [(0.0, 0.01), (0.20, 0.0), (0.29, 0.08), (0.28, 0.24), (0.17, 0.36), (0.05, 0.42), (0.035, 0.45), (0.08, 0.54), (0.03, 0.52)], 11)
    p.blob("bag", (0.06, 0.16, 0.05), (0.56, 0.36, 0.50), 4, 0.20)


@piece
def washing(p):
    # A line between two poles 3 m apart, and what was left on it.
    for s in (-1, 1):
        p.tube("bark", [(s * 1.5, -0.1, 0), (s * 1.52, 1.72, 0.02)], 0.035, 7)
        p.tube("bark", [(s * 1.52 - 0.25, 1.62, 0), (s * 1.52 + 0.25, 1.62, 0)], 0.022, 6)
    line = [(-1.5 + 3.0 * i / 10, 1.62 - 0.13 * (1 - (i / 5 - 1) ** 2), 0) for i in range(11)]
    p.tube("rope", line, 0.007, 4)
    def cloth(m, x, w, h, seed):
        def f(u, v):
            b = 0.05 * v * sin(u * 9 + seed)
            return (x + (u - 0.5) * w * (1 - 0.06 * v), 1.515 - v * h + 0.02 * sin(u * pi * 3) * (1 - v), b + 0.05 * v * v)
        p.sheet(m, f, 10, 8, 0.005)
    cloth("coat1", -0.75, 0.62, 0.62, 1)
    cloth("sheet", 0.15, 0.80, 0.86, 3)
    cloth("coat3", 0.90, 0.36, 0.42, 5)
    for s in (-1, 1):
        def arm(u, v, s=s):
            return (-0.75 + s * (0.27 + 0.16 * u), 1.50 - 0.42 * v - 0.05 * u, 0.03 * sin(v * 6))
        p.sheet("coat1", arm, 3, 6, 0.005)
    for x in (-1.0, -0.5, -0.2, 0.5, 0.78, 1.04):
        p.box("pine", (x, 1.53, 0), (0.016, 0.07, 0.02), 0.002)


@piece
def board(p):
    # A notice board under a little roof.
    for s in (-1, 1):
        p.box("trim", (s * 0.85, 0.88, 0), (0.11, 1.95, 0.11), 0.012)
        p.box("trim", (0, 2.02, s * 0.20), (2.25, 0.035, 0.46), 0.006, turn=(s * 24, 0, 0))
    for i in range(6):
        p.box("pine", (0, 1.04 + i * 0.15, 0.02), (1.74, 0.144, 0.035), 0.005)
    p.box("trim", (0, 1.90, 0.02), (1.80, 0.06, 0.06), 0.006)
    p.box("trim", (0, 0.95, 0.02), (1.80, 0.06, 0.06), 0.006)
    for x, y, t in ((-0.55, 1.62, 5), (0.60, 1.30, -7)):
        p.box("paper", (x, y, 0.042), (0.24, 0.31, 0.004), 0, turn=(0, 0, t))


@piece
def site_post(p):
    p.box("trim", (0, 0.36, 0), (0.11, 0.90, 0.11), 0.012)
    p.box("pine", (0, 0.70, 0.066), (0.38, 0.27, 0.028), 0.008, turn=(0, 0, -3))


@piece
def fence(p):
    # Three metres of split rail; the post at the left end.
    p.box("bark", (0, 0.50, 0), (0.12, 1.15, 0.12), 0.02, turn=(0, 7, 2))
    p.tube("bark", [(-0.05, 0.82, 0.02), (1.5, 0.79, 0.03), (3.05, 0.84, 0.0)], 0.045, 6)
    p.tube("bark", [(-0.05, 0.42, 0.02), (1.4, 0.44, 0.0), (3.05, 0.40, 0.02)], 0.042, 6)


for name, fn in ALL.items():
    if ONLY and name not in ONLY:
        continue
    q = Piece(name)
    fn(q)
    if name.startswith("camper"):
        q.finish(OUT, floor=name == "camper", cut=0.42, dark=0.55)
    else:
        q.finish(OUT, floor=name not in ("engine", "grate", "stick", "pump_handle"), cut=0.24)
print("DONE", len(ALL))
