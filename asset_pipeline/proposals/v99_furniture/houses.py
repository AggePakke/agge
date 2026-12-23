# v99: houses from outside, and what stands along a street.
#   python houses.py /tmp/furn [names]
# Directions as in kit.py: the front faces +z and the house stands on y=0.
import bpy, bmesh, sys, math
from math import sin, cos, pi, tau
from mathutils import Vector
sys_argv, sys.argv = sys.argv, [sys.argv[0], sys.argv[1], "-"]
from outdoors import carve
sys.argv = sys_argv
from kit import Piece
OUT = sys.argv[1]
ONLY = sys.argv[2].split(",") if len(sys.argv) > 2 else []
ALL = {}


def piece(fn):
    ALL[fn.__name__] = fn
    return fn


def walls(p, m, w, d, h, ridge, holes=(), along=True):
    """The body of a house with its gables. The ridge runs in x, or in z."""
    t = bmesh.new()
    half = (d if along else w) / 2
    out = [(-half, 0), (half, 0), (half, h), (0, h + ridge), (-half, h)]
    run = (w if along else d) / 2
    ends = []
    for s in (-1, 1):
        ends.append([t.verts.new((s * run, y, a) if along else (a, y, s * run)) for a, y in out])
    for i in range(5):
        j = (i + 1) % 5
        t.faces.new((ends[0][i], ends[0][j], ends[1][j], ends[1][i]))
    t.faces.new(ends[0])
    t.faces.new(ends[1])
    bmesh.ops.recalc_face_normals(t, faces=t.faces)
    if holes:
        t = carve(t, holes)
    p.add(t, m)


def roof(p, w, d, h, ridge, over=0.38, along=True, thick=0.09, back=0.0):
    half = (d if along else w) / 2
    run = (w if along else d) / 2 + over * 0.8
    ang = math.degrees(math.atan2(ridge, half))
    length = math.hypot(half, ridge) + over
    for s in (-1, 1):
        # The middle of the slab, measured down the slope from the ridge.
        a = length / 2
        off = cos(math.radians(ang)) * a
        y = h + ridge - sin(math.radians(ang)) * a + 0.05
        if along:
            p.box("shingle", (0, y, s * off + back), (run * 2, thick, length), 0.02, turn=(s * ang, 0, 0))
        else:
            p.box("shingle", (s * off, y, 0), (length, thick, run * 2), 0.02, turn=(0, 0, -s * ang))
        for e in (-1, 1):
            # Barge boards along the gable.
            at = (e * run, y - 0.05, s * off + back) if along else (s * off, y - 0.05, e * run)
            size = (0.04, 0.17, length) if along else (length, 0.17, 0.04)
            p.box("paint", at, size, 0.006, turn=(s * ang, 0, 0) if along else (0, 0, -s * ang))
    top = h + ridge + 0.08
    p.box("shingle", (0, top, back), (run * 2, 0.07, 0.26) if along else (0.26, 0.07, run * 2), 0.03, seg=2)


def gutter(p, x0, x1, y, z, down=None):
    p.tube("metal", [(x0, y, z), ((x0 + x1) / 2, y - 0.012, z), (x1, y, z)], 0.055, 6)
    if down is not None:
        s = 1 if z > 0 else -1
        p.tube("metal", [(down, y, z), (down, y - 0.14, z - s * 0.04), (down, y - 0.32, z - s * 0.28), (down, 0.24, z - s * 0.28), (down, 0.12, z - s * 0.10)], 0.042, 6)
        for yy in (0.8, 1.9):
            p.box("metal", (down, yy, z - s * 0.29), (0.13, 0.03, 0.06), 0.004)


def pane(p, x, y, z, w, h, state="curtain", trim="paint", bars=(1, 1), turn=0):
    """A window in a hole that is 0.24 m deep. turn 0 faces +z, 90 faces +x, -90 -x, 180 -z."""
    c, s = cos(math.radians(turn)), sin(math.radians(turn))

    def at(dx, dy, dz):
        return (x + dx * c + dz * s, y + dy, z - dx * s + dz * c)
    tr = (0, turn, 0)
    for k in (-1, 1):
        p.box(trim, at(k * (w / 2 + 0.05), 0, 0.02), (0.10, h + 0.20, 0.06), 0.010, turn=tr)
        p.box(trim, at(k * (w / 2 - 0.02), 0, -0.08), (0.045, h, 0.05), 0.004, turn=tr)
        p.box(trim, at(0, k * (h / 2 - 0.02), -0.08), (w, 0.045, 0.05), 0.004, turn=tr)
    p.box(trim, at(0, h / 2 + 0.07, 0.03), (w + 0.26, 0.11, 0.08), 0.012, turn=tr)
    p.box(trim, at(0, -h / 2 - 0.05, 0.05), (w + 0.30, 0.06, 0.15), 0.012, turn=tr)
    for i in range(1, bars[0] + 1):
        p.box(trim, at(-w / 2 + w * i / (bars[0] + 1), 0, -0.07), (0.035, h, 0.04), 0.003, turn=tr)
    for i in range(1, bars[1] + 1):
        p.box(trim, at(0, -h / 2 + h * i / (bars[1] + 1), -0.072), (w, 0.03, 0.035), 0.003, turn=tr)
    p.box("pane" if state != "lit" else "glowlamp", at(0, 0, -0.16), (w, h, 0.012), 0, turn=tr)
    if state in ("curtain", "lit"):
        for k in (-1, 1):
            q = w * 0.30

            def cloth(u, v, k=k):
                xx = k * (w / 2 - q * u * (1 - 0.45 * (1 - v) * (v > -1)))
                return at(xx, -h / 2 + h * v, -0.125 + 0.014 * sin(u * 4 * tau))
            p.sheet("curtain", cloth, 14, 3, 0.004)
    elif state == "boards":
        for i, (dy, t) in enumerate(((-0.32, 5), (-0.02, -4), (0.28, 8))):
            p.box("pine", at(0.02 * i, dy * h, 0.075 + i * 0.012), (w + 0.34, 0.16, 0.028), 0.006, turn=(0, turn, t))
    elif state == "broken":
        # The hole: a darker star, with a few teeth of glass at the edges.
        p.box("black", at(w * 0.16, h * 0.10, -0.150), (w * 0.5, h * 0.55, 0.006), 0, turn=(0, turn, 21))
        p.box("black", at(w * 0.10, h * 0.16, -0.149), (w * 0.34, h * 0.66, 0.006), 0, turn=(0, turn, -28))


def shutter(p, x, y, z, w, h, tilt=0.0):
    a = math.radians(tilt)

    def at(dx, dy, dz):
        return (x + dx * cos(a) - dy * sin(a), y + dx * sin(a) + dy * cos(a), z + dz)
    for k in (-1, 1):
        p.box("shut", at(k * (w / 2 - 0.03), 0, 0), (0.06, h, 0.045), 0.006, turn=(0, 0, tilt))
        p.box("shut", at(0, k * (h / 2 - 0.03), 0), (w, 0.06, 0.045), 0.006, turn=(0, 0, tilt))
    n = int(h / 0.085)
    for i in range(n):
        p.box("shut", at(0, -h / 2 + 0.07 + i * (h - 0.14) / (n - 1), 0), (w - 0.10, 0.06, 0.014), 0, turn=(28, 0, tilt))


def door(p, x, z, y=0.0, w=0.92, h=2.04, colour="doorpaint", light=True, glass=True):
    p.box(colour, (x, y + h / 2, z - 0.09), (w, h, 0.05), 0.006)
    for k in (-1, 1):
        p.box("paint", (x + k * (w / 2 + 0.06), y + h / 2 + 0.04, z + 0.02), (0.12, h + 0.08, 0.07), 0.010)
        for yy, hh in ((0.42, 0.52), (1.05, 0.50)):
            p.box("trimpaint", (x + k * w * 0.21, y + yy, z - 0.062), (w * 0.33, hh, 0.012), 0.004)
            p.box(colour, (x + k * w * 0.21, y + yy, z - 0.056), (w * 0.25, hh - 0.09, 0.016), 0.006)
    p.box("paint", (x, y + h + 0.08, z + 0.03), (w + 0.36, 0.15, 0.09), 0.014)
    if glass:
        p.box("paint", (x, y + 1.66, z - 0.064), (w * 0.72, 0.46, 0.014), 0.004)
        for i in range(3):
            p.box("pane", (x + (i - 1) * w * 0.23, y + 1.66, z - 0.055), (w * 0.19, 0.36, 0.010), 0)
    p.lathe("brass", (x + w * 0.40, y + 1.00, z - 0.062), [(0.028, 0), (0.028, 0.008), (0.010, 0.012), (0.010, 0.035), (0.026, 0.045), (0.028, 0.060), (0.0, 0.070)], 8, turn=(90, 0, 0))
    p.box("concrete", (x, y - 0.02, z + 0.02), (w + 0.22, 0.05, 0.24), 0.01)
    if light:
        p.box("black", (x + w / 2 + 0.34, y + 1.90, z + 0.05), (0.11, 0.05, 0.13), 0.01)
        p.cyl("lamp", (x + w / 2 + 0.34, y + 1.79, z + 0.06), 0.045, 0.15, 0.055, 8)
        p.cyl("black", (x + w / 2 + 0.34, y + 1.70, z + 0.06), 0.05, 0.02, seg=8)


def corners(p, w, d, h, m="paint"):
    for sx in (-1, 1):
        for sz in (-1, 1):
            p.box(m, (sx * (w / 2 + 0.005), h / 2, sz * (d / 2 + 0.005)), (0.13, h, 0.13), 0.010)
    p.box("concrete", (0, 0.13, 0), (w + 0.09, 0.27, d + 0.09), 0.02)


def chimney(p, x, z, y0, y1, w=0.60):
    p.box("brick", (x, (y0 + y1) / 2, z), (w, y1 - y0, w), 0.01)
    p.box("brick", (x, y1 - 0.09, z), (w + 0.10, 0.10, w + 0.10), 0.01)
    p.box("concrete", (x, y1 + 0.02, z), (w + 0.16, 0.07, w + 0.16), 0.015)
    p.cyl("clay", (x, y1 + 0.17, z), 0.12, 0.26, 0.10, 10)


def porch(p, x, z, w, d, h=2.42, floor=0.20, gap=0.62, lost=()):
    """Deck, posts, rails and a roof of its own; the front edge is at z + d."""
    n = int(w / 0.145)
    for i in range(n):
        p.box("deck", (x - w / 2 + (i + 0.5) * w / n, floor - 0.02, z + d / 2), (w / n - 0.012, 0.045, d), 0.004)
    p.box("trim", (x, floor / 2 - 0.03, z + d - 0.06), (w, floor - 0.05, 0.05), 0.004)
    for s in (-1, 1):
        p.box("trim", (x + s * (w / 2 - 0.04), floor / 2 - 0.03, z + d / 2), (0.05, floor - 0.05, d), 0.004)
        px = x + s * (w / 2 - 0.09)
        p.box("deck", (px, floor + (h - floor) / 2, z + d - 0.10), (0.115, h - floor, 0.115), 0.012)
        p.box("deck", (px, floor + 0.06, z + d - 0.10), (0.16, 0.12, 0.16), 0.012)
        p.box("deck", (px, h - 0.05, z + d - 0.10), (0.17, 0.10, 0.17), 0.012)
        p.box("deck", (px - s * 0.17, h - 0.22, z + d - 0.10), (0.42, 0.075, 0.07), 0.008, turn=(0, 0, s * 45))
        # The rail back to the wall, with a missing stick here and there.
        p.box("deck", (px, floor + 0.86, z + d / 2 - 0.05), (0.09, 0.06, d - 0.18), 0.010)
        p.box("deck", (px, floor + 0.14, z + d / 2 - 0.05), (0.06, 0.05, d - 0.18), 0.006)
        m = max(3, int(d / 0.15))
        for j in range(m):
            if (s, j) in lost:
                continue
            p.box("deck", (px, floor + 0.50, z + 0.08 + j * (d - 0.30) / (m - 1)), (0.04, 0.70, 0.04), 0.005)
    p.box("trim", (x, h + 0.03, z + d - 0.10), (w + 0.10, 0.14, 0.12), 0.010)
    lean = 11.0
    run = d + 0.46
    p.box("shingle", (x, h + 0.20 + sin(math.radians(lean)) * (d / 2 + 0.02), z + run / 2 - 0.02), (w + 0.36, 0.07, run), 0.014, turn=(lean, 0, 0))
    for s in (-1, 1):
        p.box("trim", (x + s * (w / 2 + 0.05), h + 0.13 + sin(math.radians(lean)) * (d / 2 + 0.02), z + run / 2 - 0.02), (0.05, 0.12, run), 0.006, turn=(lean, 0, 0))
    p.box("deck", (x, floor * 0.42, z + d + 0.17), (min(w * 0.75, 1.6), 0.05, 0.34), 0.008)
    p.box("trim", (x, floor * 0.20, z + d + 0.05), (min(w * 0.7, 1.5), floor * 0.4, 0.05), 0.004)


def vent(p, y, x=None, z=None):
    """Slats up in the gable."""
    for i in range(5):
        if x is not None:
            p.box("paint", (x, y - 0.16 + i * 0.08, 0), (0.05, 0.022, 0.42), 0, turn=(0, 0, -30 if x > 0 else 30))
        else:
            p.box("paint", (0, y - 0.16 + i * 0.08, z), (0.42, 0.022, 0.05), 0, turn=(30, 0, 0))
    if x is not None:
        p.box("black", (x * 0.997, y, 0), (0.02, 0.42, 0.42), 0)
    else:
        p.box("black", (0, y, z * 0.997), (0.42, 0.42, 0.02), 0)


def hole(x, y, z, w, h, side=False):
    return ((x, y, z), (0.48, h, w) if side else (w, h, 0.48))


@piece
def farm(p):
    # The farmhouse behind the broken fence. The gutter ends over the rain
    # barrel, which stands at (-4.39, 3.22).
    w, d, h, r = 7.0, 6.0, 3.0, 1.7
    z = d / 2
    spots = [(-2.24, 1.55, 1.25, 1.10), (2.24, 1.55, 1.25, 1.10)]
    walls(p, "siding", w, d, h, r, [hole(x, y, z, a, b) for x, y, a, b in spots] + [hole(s * w / 2, 1.6, 0.4, 0.9, 1.1, True) for s in (-1, 1)] + [hole(0, 1.22, z, 0.92, 2.04)])
    corners(p, w, d, h)
    roof(p, w, d, h, r)
    pane(p, -2.24, 1.55, z, 1.25, 1.10, "boards")
    pane(p, 2.24, 1.55, z, 1.25, 1.10, "broken")
    pane(p, w / 2, 1.6, 0.4, 0.9, 1.1, "curtain", turn=90)
    pane(p, -w / 2, 1.6, 0.4, 0.9, 1.1, "curtain", turn=-90)
    shutter(p, 1.33, 1.53, z + 0.05, 0.44, 1.14)
    shutter(p, 3.10, 1.42, z + 0.07, 0.44, 1.14, -9)
    shutter(p, -3.13, 1.55, z + 0.05, 0.44, 1.14)
    door(p, 0, z, 0.20, light=False)
    porch(p, 0, z, 2.3, 1.10, h=2.42, floor=0.20, lost=((1, 3), (-1, 5)))
    # A lantern on a hook and a boot somebody left.
    p.tube("black", [(0.96, 2.36, z + 0.72), (0.96, 2.20, z + 0.72)], 0.008, 5)
    p.cyl("black", (0.96, 2.17, z + 0.72), 0.055, 0.03, 0.02, 8)
    p.cyl("pane", (0.96, 2.08, z + 0.72), 0.045, 0.13, seg=8)
    p.cyl("black", (0.96, 2.00, z + 0.72), 0.055, 0.03, seg=8)
    chimney(p, -2.1, -0.75, 3.6, 5.45)
    y = h - 0.10
    gz = z + 0.36
    p.tube("metal", [(3.7, y, gz), (0, y - 0.02, gz), (-3.40, y - 0.04, gz)], 0.055, 6)
    p.tube("metal", [(-3.40, y - 0.04, gz), (-3.42, y - 0.20, gz - 0.05), (-3.45, y - 0.36, z + 0.10), (-3.46, 1.62, z + 0.10), (-3.52, 1.46, z + 0.11), (-3.90, 1.28, z + 0.15), (-4.27, 1.09, z + 0.20)], 0.045, 7)
    for yy in (1.8, 2.4):
        p.box("metal", (-3.46, yy, z + 0.09), (0.13, 0.03, 0.12), 0.004)
    gutter(p, -3.7, 3.7, y, -gz, 3.3)
    vent(p, h + 0.75, x=w / 2)
    vent(p, h + 0.75, x=-w / 2)
    # Stones and a leaning plank along the foot.
    p.box("pine", (3.05, 0.62, z + 0.28), (0.18, 1.35, 0.03), 0.006, turn=(-14, 0, 6))


@piece
def shed(p):
    # Upright boards, double doors with braces, a tin roof.
    w, d, h, r = 3.5, 3.5, 2.4, 1.25
    z = d / 2
    walls(p, "boards", w, d, h, r, [hole(0, 1.02, z, 1.70, 2.0)], along=False)
    roof(p, w, d, h, r, 0.26, along=False)
    corners(p, w, d, h)
    for s in (-1, 1):
        x = s * 0.425
        ajar = 12 if s > 0 else 0
        p.box("boards", (x, 1.04, z + 0.02 + (0.09 if ajar else 0)), (0.83, 1.96, 0.045), 0.006, turn=(0, -ajar, 0))
        if not ajar:
            for yy in (0.30, 1.78):
                p.box("paint", (x, yy, z + 0.055), (0.80, 0.11, 0.025), 0.006)
            p.box("paint", (x, 1.04, z + 0.055), (0.11, 1.62, 0.022), 0.006, turn=(0, 0, 25))
        else:
            for yy in (0.30, 1.78):
                p.box("paint", (x, yy, z + 0.145), (0.80, 0.11, 0.025), 0.006, turn=(0, -ajar, 0))
            p.box("paint", (x, 1.04, z + 0.145), (0.11, 1.62, 0.022), 0.006, turn=(0, -ajar, -25))
        p.box("paint", (s * 0.91, 1.05, z + 0.03), (0.11, 2.12, 0.07), 0.008)
    p.box("paint", (0, 2.12, z + 0.035), (1.98, 0.13, 0.08), 0.010)
    p.box("black", (0, 1.0, z - 0.25), (1.68, 1.98, 0.02), 0)
    # A hatch up under the ridge, with a beam for a pulley.
    p.box("paint", (0, 2.92, z + 0.02), (0.66, 0.62, 0.04), 0.008)
    p.box("boards", (0, 2.92, z + 0.035), (0.54, 0.50, 0.04), 0.004)
    p.box("trim", (0, 3.38, z + 0.32), (0.11, 0.12, 0.62), 0.010)
    p.lathe("metal", (0, 3.24, z + 0.54), [(0.05, -0.015), (0.07, -0.012), (0.05, 0), (0.07, 0.012), (0.05, 0.015)], 10, turn=(0, 0, 90))


@piece
def cottage(p):
    # Long side to the street: a porch, a bay of windows, a side room.
    w, d, h, r = 8.6, 6.6, 2.9, 1.75
    z = d / 2
    spots = [(-2.9, 1.55, 1.5, 1.15), (1.55, 1.55, 0.85, 1.15), (3.05, 1.55, 0.85, 1.15)]
    walls(p, "siding", w, d, h, r, [hole(x, y, z, a, b) for x, y, a, b in spots] + [hole(s * w / 2, 1.6, 0.6, 1.0, 1.1, True) for s in (-1, 1)] + [hole(-0.6, 1.22, z, 0.92, 2.04)])
    corners(p, w, d, h)
    roof(p, w, d, h, r)
    pane(p, -2.9, 1.55, z, 1.5, 1.15, "curtain", bars=(2, 0))
    pane(p, 1.55, 1.55, z, 0.85, 1.15, "curtain")
    pane(p, 3.05, 1.55, z, 0.85, 1.15, "boards")
    for x in (0.90, 2.20, 3.70):
        shutter(p, x, 1.55, z + 0.05, 0.34, 1.16)
    for s in (-1, 1):
        pane(p, s * w / 2, 1.6, 0.6, 1.0, 1.1, "curtain", turn=90 * s)
        vent(p, h + 0.8, x=s * w / 2)
    door(p, -0.6, z, 0.20)
    porch(p, -0.6, z, 2.4, 1.3)
    chimney(p, 2.3, -0.6, 3.7, 5.5)
    gutter(p, -4.6, 4.6, h - 0.10, z + 0.34, 4.15)
    gutter(p, -4.6, 4.6, h - 0.10, -z - 0.34, 4.15)
    # A dormer over the front room.
    p.box("siding", (-2.4, h + 0.88, z - 1.05), (1.35, 0.95, 1.1), 0.004)
    pane(p, -2.4, h + 0.90, z - 0.50, 0.66, 0.56, "broken", bars=(1, 0))
    for s in (-1, 1):
        p.box("shingle", (-2.4 + s * 0.42, h + 1.53, z - 1.10), (1.02, 0.07, 1.45), 0.012, turn=(0, 0, -s * 28))


@piece
def gabled(p):
    # The gable faces the street; the door sits under a small hood at one side.
    w, d, h, r = 6.4, 7.4, 3.0, 2.2
    z = d / 2
    spots = [(-1.35, 1.55, 1.7, 1.15), (0.0, 3.75, 0.95, 0.90)]
    walls(p, "boards", w, d, h, r, [hole(x, y, z, a, b) for x, y, a, b in spots] + [hole(s * w / 2, 1.6, -1.0, 1.0, 1.1, True) for s in (-1, 1)] + [hole(1.75, 1.22, z, 0.92, 2.04)], along=False)
    corners(p, w, d, h)
    roof(p, w, d, h, r, 0.42, along=False)
    pane(p, -1.35, 1.55, z, 1.7, 1.15, "curtain", bars=(2, 0))
    pane(p, 0.0, 3.75, z, 0.95, 0.90, "curtain")
    for s in (-1, 1):
        pane(p, s * w / 2, 1.6, -1.0, 1.0, 1.1, "curtain", turn=90 * s)
    p.box("paint", (0, h + 0.02, z + 0.03), (w + 0.1, 0.16, 0.06), 0.010)
    door(p, 1.75, z, 0.20)
    # Hood on brackets, two steps, a box of dead flowers under the window.
    for s in (-1, 1):
        p.box("shingle", (1.75 + s * 0.36, 2.72, z + 0.42), (0.86, 0.06, 0.95), 0.012, turn=(0, 0, -s * 24))
        p.box("paint", (1.75 + s * 0.62, 2.35, z + 0.26), (0.07, 0.07, 0.62), 0.008, turn=(-42, 0, 0))
    p.box("concrete", (1.75, 0.09, z + 0.42), (1.5, 0.18, 0.80), 0.02)
    p.box("concrete", (1.75, 0.045, z + 0.98), (1.3, 0.09, 0.36), 0.02)
    p.box("deck", (-1.35, 0.82, z + 0.17), (1.7, 0.20, 0.20), 0.010)
    for i in range(9):
        x = -2.05 + i * 0.175
        p.tube("straw", [(x, 0.90, z + 0.17), (x + 0.03 * sin(i * 2.1), 1.02, z + 0.19), (x + 0.10 * sin(i * 1.7), 1.06 - 0.05 * (i % 3), z + 0.24)], 0.010, 4)
    chimney(p, -1.7, -1.6, 3.2, 5.7)
    for s in (-1, 1):
        p.tube("metal", [(s * (w / 2 + 0.36), h - 0.10, -z - 0.3), (s * (w / 2 + 0.36), h - 0.10, z + 0.3)], 0.055, 6)
        p.tube("metal", [(s * (w / 2 + 0.36), h - 0.10, z + 0.1), (s * (w / 2 + 0.30), h - 0.26, z + 0.08), (s * (w / 2 + 0.07), h - 0.46, z + 0.02), (s * (w / 2 + 0.07), 0.2, z + 0.02)], 0.042, 6)


@piece
def own_front(p):
    # What hangs on your own house: porch, chimney, gutters, shutters. The
    # origin is the front door, in the middle of the wall (x 6, z 0 there).
    porch(p, 0, 0.12, 2.5, 1.42, h=2.36, floor=0.075, lost=((-1, 6),))
    roof(p, 12.2, 9.16, 2.98, 1.9, 0.42, back=-4.5)
    chimney(p, 3.0, -6.0, 3.2, 5.55)
    y = 2.80
    gutter(p, -6.35, 6.35, y, 0.42, 6.22)
    gutter(p, -6.35, 6.35, y, -9.42, 6.22)
    p.box("black", (-0.86, 1.92, 0.15), (0.11, 0.05, 0.14), 0.01)
    p.cyl("glowlamp", (-0.86, 1.81, 0.16), 0.045, 0.15, 0.055, 8)
    p.cyl("black", (-0.86, 1.72, 0.16), 0.05, 0.02, seg=8)
    # The number, 14, in brass.
    p.box("brass", (0.80, 1.72, 0.125), (0.022, 0.13, 0.012), 0)
    p.box("brass", (0.90, 1.72, 0.125), (0.022, 0.13, 0.012), 0)
    p.box("brass", (0.868, 1.715, 0.125), (0.078, 0.020, 0.012), 0)
    p.box("brass", (0.845, 1.755, 0.125), (0.020, 0.07, 0.012), 0, turn=(0, 0, -18))
    # A bench and two pots by the rail.
    p.box("deck", (0.98, 0.50, 0.42), (0.34, 0.045, 0.62), 0.008)
    for z in (0.18, 0.66):
        p.box("deck", (0.98, 0.29, z), (0.30, 0.40, 0.05), 0.006)
    for x, z, r in ((-0.98, 0.42, 0.14), (-1.0, 0.80, 0.11)):
        p.lathe("clay", (x, 0.08, z), [(r * 0.68, 0), (r, r * 1.6), (r * 1.1, r * 1.6), (r * 1.1, r * 1.9), (r * 0.9, r * 1.9), (r * 0.85, r * 1.7), (0, r * 1.7)], 10)
        for i in range(7):
            a = i * tau / 7 + r * 9
            p.tube("moss", [(x, 0.08 + r * 1.7, z), (x + cos(a) * r * 0.7, 0.08 + r * 3.2, z + sin(a) * r * 0.7), (x + cos(a) * r * 1.5, 0.08 + r * 3.0, z + sin(a) * r * 1.5)], 0.012, 4)


@piece
def shutters(p):
    # A pair, for a window 1.4 m wide and 1.1 m high at the origin.
    for s in (-1, 1):
        shutter(p, s * 0.93, 0, 0, 0.40, 1.20)


@piece
def mailbox(p):
    p.box("trim", (0, 0.55, 0), (0.09, 1.12, 0.09), 0.010, turn=(0, 0, 2))
    p.box("trim", (0, 1.02, 0.06), (0.10, 0.07, 0.46), 0.008)
    n = 8
    t = bmesh.new()
    prof = [(-0.11, 0), (0.11, 0), (0.11, 0.14)] + [(0.11 * cos(a * pi / n), 0.14 + 0.10 * sin(a * pi / n)) for a in range(1, n)] + [(-0.11, 0.14)]
    ends = [[t.verts.new((x, 1.06 + y, z)) for x, y in prof] for z in (-0.24, 0.24)]
    for i in range(len(prof)):
        j = (i + 1) % len(prof)
        t.faces.new((ends[0][i], ends[0][j], ends[1][j], ends[1][i]))
    t.faces.new(ends[0])
    t.faces.new(ends[1])
    bmesh.ops.recalc_face_normals(t, faces=t.faces)
    p.add(t, "red")
    p.box("black", (0, 1.16, 0.236), (0.17, 0.16, 0.012), 0)
    p.box("red", (0, 1.03, 0.34), (0.21, 0.19, 0.014), 0.004, turn=(74, 0, 0))
    p.box("paper", (0.01, 1.10, 0.23), (0.12, 0.012, 0.18), 0, turn=(6, 8, 0))
    p.box("paint", (0.122, 1.26, 0.06), (0.012, 0.20, 0.03), 0)
    p.box("paint", (0.122, 1.33, 0.10), (0.012, 0.07, 0.10), 0)


@piece
def streetlight(p):
    p.lathe("metal", (0, 0, 0), [(0.13, 0), (0.13, 0.30), (0.075, 0.42), (0.055, 4.6), (0.05, 4.7), (0, 4.72)], 9)
    p.tube("metal", [(0, 4.55, 0), (0, 4.95, 0.25), (0, 5.08, 0.75), (0, 5.06, 1.15)], 0.032, 6)
    p.box("metal", (0, 5.05, 1.38), (0.20, 0.10, 0.56), 0.03, seg=2)
    p.box("glowlamp", (0, 4.995, 1.42), (0.14, 0.02, 0.38), 0.004)
    p.box("metal", (0, 0.75, 0.07), (0.10, 0.28, 0.03), 0.006)


@piece
def bin(p):
    # A wheeled bin with its lid thrown back.
    t = bmesh.new()
    a = [t.verts.new((x * 0.23, 0.09, z * 0.24)) for x, z in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
    b = [t.verts.new((x * 0.28, 1.00, z * 0.32)) for x, z in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
    c = [t.verts.new((x * 0.25, 1.00, z * 0.29)) for x, z in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
    e = [t.verts.new((x * 0.22, 0.55, z * 0.25)) for x, z in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
    for lo, hi in ((a, b), (b, c), (c, e)):
        for i in range(4):
            j = (i + 1) % 4
            t.faces.new((lo[i], lo[j], hi[j], hi[i]))
    t.faces.new(a)
    t.faces.new(e)
    bmesh.ops.recalc_face_normals(t, faces=t.faces)
    p.add(t, "bingreen")
    p.box("bingreen", (0, 1.0, 0.33), (0.60, 0.05, 0.04), 0.01)
    p.box("bingreen", (0, 0.72, -0.40), (0.58, 0.62, 0.035), 0.014, turn=(9, 0, 0))
    p.tube("rubber", [(-0.27, 1.00, -0.33), (-0.27, 1.03, -0.41), (0.27, 1.03, -0.41), (0.27, 1.00, -0.33)], 0.016, 6)
    for s in (-1, 1):
        p.lathe("rubber", (s * 0.27, 0.11, -0.25), [(0.0, -0.03), (0.10, -0.03), (0.11, -0.02), (0.11, 0.02), (0.10, 0.03), (0.0, 0.03)], 14, turn=(0, 0, 90))
    p.blob("bag", (0.02, 0.73, 0.02), (0.42, 0.44, 0.46), 5, 0.3)
    p.blob("bag", (0.42, 0.20, 0.26), (0.44, 0.40, 0.42), 8, 0.3)


@piece
def gate(p):
    # Seven metres of farm gate, chained in the middle.
    for x in (-3.5, 3.5):
        p.box("paint", (x, 0.78, 0), (0.17, 1.56, 0.17), 0.012)
        p.box("paint", (x, 1.59, 0), (0.23, 0.06, 0.23), 0.02)
    for s in (-1, 1):
        for i, y in enumerate((0.32, 0.62, 0.92, 1.22)):
            p.box("paint", (s * 1.73, y, 0), (3.34, 0.10, 0.035), 0.006)
        for x in (0.10, 3.36):
            p.box("paint", (s * x, 0.77, 0.03), (0.10, 1.05, 0.045), 0.006)
        p.box("paint", (s * 1.73, 0.77, 0.032), (3.36, 0.09, 0.03), 0.006, turn=(0, 0, s * 15))
    p.tube("chrome", [(-0.16, 0.98, 0.06), (0.0, 0.90, 0.09), (0.16, 0.98, 0.06), (0.12, 1.06, -0.06), (-0.12, 1.06, -0.06)], 0.016, 5, True)
    p.box("brass", (0.0, 0.83, 0.095), (0.075, 0.085, 0.035), 0.008)
    p.tube("chrome", [(-0.022, 0.87, 0.095), (-0.022, 0.92, 0.095), (0.022, 0.92, 0.095), (0.022, 0.87, 0.095)], 0.007, 5)


for name, fn in ALL.items():
    if ONLY and name not in ONLY:
        continue
    q = Piece(name)
    fn(q)
    big = name in ("farm", "shed", "cottage", "gabled")
    q.finish(OUT, cut=0.62 if big else 0.30, dark=0.55, reach=0.6 if big else 0.45)
print("DONE", len(ALL))
