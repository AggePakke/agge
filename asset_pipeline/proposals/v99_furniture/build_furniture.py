# v99: the furniture of every house (Agge 2026-12-23: "problemer med
# møbelmodeller og huse"). Front faces +z, standing at y=0.
# Run:  /opt/assetpipe/venv/bin/python build_furniture.py <out_dir> [name,name]
import random
import sys, os, math
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import bpy
from kit import Piece, R
from math import sin, cos, pi

OUT = sys.argv[1]
ONLY = sys.argv[2].split(",") if len(sys.argv) > 2 else []
os.makedirs(OUT, exist_ok=True)
bpy.ops.wm.read_factory_settings(use_empty=True)
ALL = {}


def piece(fn):
    ALL[fn.__name__] = fn
    return fn


# ------------------------------------------------------------------ sitting

def seat(p, w, d, seat_h, back_h, n, arm=0.17, cloth="cloth"):
    """A sofa or a chair: frame on feet, loose cushions, round arms."""
    inner = w - 2 * arm
    p.box(cloth, (0, 0.21, 0.0), (w - 0.04, 0.22, d - 0.06), 0.03, seg=2)
    p.box(cloth, (0, (back_h + 0.12) / 2, -d / 2 + 0.10), (w - 0.06, back_h - 0.12, 0.17), 0.05, turn=(-6, 0, 0), seg=2)
    for s in (-1, 1):
        x = s * (w / 2 - arm / 2)
        p.box(cloth, (x, 0.36, 0.01), (arm - 0.02, 0.44, d - 0.05), 0.03, seg=2)
        p.cushion(cloth, (x, 0.59, 0.02), (arm + 0.05, 0.15, d - 0.02), power=3.2, cuts=4)
        for z in (-1, 1):
            p.cyl("wood", (s * (w / 2 - 0.09), 0.05, z * (d / 2 - 0.10)), 0.02, 0.10, 0.032, 8)
    c = inner / n
    for i in range(n):
        x = -inner / 2 + c * (i + 0.5)
        p.cushion(cloth, (x, seat_h - 0.075, 0.055), (c + 0.005, 0.17, d - 0.24), power=6, dent=0.022 + 0.012 * (i % 2))
        p.cushion(cloth, (x, seat_h + (back_h - seat_h) / 2 + 0.03, -d / 2 + 0.25), (c - 0.01, back_h - seat_h + 0.05, 0.19), turn=(-13, 0, R.uniform(-2, 2)), power=4.5)
    p.tube("trim", [(-w / 2 + 0.05, 0.115, d / 2 - 0.028), (w / 2 - 0.05, 0.115, d / 2 - 0.028)], 0.008, 4)


@piece
def sofa3(p):
    seat(p, 2.30, 0.92, 0.54, 0.98, 3)


@piece
def sofa2(p):
    seat(p, 1.72, 0.86, 0.56, 0.96, 2)


@piece
def armchair(p):
    seat(p, 0.84, 0.84, 0.50, 0.99, 1, 0.16, "cloth2")


@piece
def pillow(p):
    p.cushion("cloth2", (0, 0.17, 0), (0.36, 0.34, 0.14), power=2.8, cuts=5, wobble=0.004)


@piece
def chair(p):
    for x in (-0.17, 0.17):
        p.tube("wood", [(x, 0, 0.18), (x * 0.97, 0.44, 0.165)], 0.018, 6)
        p.tube("wood", [(x * 1.08, 0, -0.21), (x, 0.44, -0.17), (x * 0.96, 0.72, -0.185), (x * 0.9, 0.97, -0.235)], 0.018, 6)
        p.tube("wood", [(x, 0.20, 0.175), (x * 1.04, 0.20, -0.19)], 0.011, 5)
    p.tube("wood", [(-0.17, 0.27, 0.0), (0.17, 0.27, 0.0)], 0.010, 5)
    p.box("wood", (0, 0.45, 0), (0.42, 0.035, 0.41), 0.012, taper=0.94)
    p.cushion("cloth2", (0, 0.475, 0.005), (0.37, 0.04, 0.36), power=5, cuts=4, wobble=0.002)
    p.box("wood", (0, 0.91, -0.222), (0.37, 0.10, 0.022), 0.01, turn=(-10, 0, 0))
    p.box("wood", (0, 0.76, -0.195), (0.36, 0.045, 0.018), 0.008, turn=(-6, 0, 0))
    for x in (-0.09, 0, 0.09):
        p.tube("wood", [(x, 0.46, -0.165), (x, 0.88, -0.215)], 0.009, 5)


@piece
def bench(p):
    p.box("wood", (0, 0.455, 0), (1.22, 0.042, 0.44), 0.012)
    for x in (-0.53, 0.53):
        p.box("wood", (x, 0.22, 0), (0.045, 0.43, 0.38), 0.01)
    p.box("wood", (0, 0.36, 0.0), (1.05, 0.08, 0.025), 0.006)
    for z in (-0.12, 0, 0.12):
        p.box("wood", (0, 0.12, z), (1.05, 0.02, 0.07), 0.005)


# ------------------------------------------------------------------ tables

def table(p, w, d, h, drawer=False, leg=0.03, inset=0.07):
    p.box("wood", (0, h - 0.02, 0), (w, 0.04, d), 0.012)
    p.box("trim", (0, h - 0.085, 0), (w - inset * 2, 0.09, d - inset * 2), 0.005)
    for x in (-1, 1):
        for z in (-1, 1):
            p.cyl("wood", (x * (w / 2 - inset), (h - 0.04) / 2, z * (d / 2 - inset)), leg * 0.62, h - 0.04, leg, 8)
    if drawer:
        p.box("wood", (0, h - 0.085, d / 2 - inset + 0.005), (w * 0.4, 0.07, 0.014), 0.004)
        p.lathe("brass", (0, h - 0.085, d / 2 - inset + 0.012), [(0.006, 0), (0.014, 0.012), (0.0, 0.022)], 8, (90, 0, 0))


@piece
def table_dining(p):
    table(p, 1.30, 0.90, 0.785, True)


@piece
def table_small(p):
    table(p, 0.80, 0.80, 0.765, True)


@piece
def coffee_table(p):
    table(p, 1.25, 0.75, 0.465, False, 0.026, 0.09)
    p.box("wood", (0, 0.15, 0), (1.02, 0.022, 0.52), 0.006)
    for i, (m, w) in enumerate((("book1", 0.27), ("book3", 0.25), ("paper", 0.24))):
        p.box(m, (-0.26, 0.172 + i * 0.02, 0.03), (w, 0.018, 0.20), 0.002, turn=(0, 8 - i * 9, 0))


@piece
def coffee_small(p):
    table(p, 0.90, 0.60, 0.41, False, 0.024, 0.08)
    p.box("wood", (0, 0.14, 0), (0.70, 0.02, 0.40), 0.006)


@piece
def nightstand(p):
    p.box("wood", (0, 0.31, 0), (0.44, 0.42, 0.40), 0.01)
    p.box("wood", (0, 0.545, 0), (0.48, 0.03, 0.43), 0.01)
    for y in (0.41, 0.22):
        p.box("trim", (0, y, 0.198), (0.38, 0.155, 0.014), 0.006)
        p.lathe("brass", (0, y, 0.204), [(0.007, 0), (0.017, 0.012), (0.0, 0.024)], 8, (90, 0, 0))
    for x in (-1, 1):
        for z in (-1, 1):
            p.cyl("wood", (x * 0.18, 0.05, z * 0.16), 0.014, 0.10, 0.024, 6)


@piece
def dresser(p):
    p.box("wood", (0, 0.49, 0), (1.06, 0.76, 0.46), 0.01)
    p.box("wood", (0, 0.885, 0), (1.12, 0.03, 0.50), 0.012)
    p.box("trim", (0, 0.07, -0.01), (1.0, 0.10, 0.40), 0.006)
    for j, y in enumerate((0.76, 0.545, 0.30)):
        h = 0.17 if j == 0 else 0.21
        for x in ((-0.26, 0.26) if j == 0 else (0,)):
            w = 0.49 if j == 0 else 1.01
            out = 0.05 if j == 1 else 0.0
            p.box("wood", (x, y, 0.232 + out), (w, h, 0.02), 0.008)
            if out:
                p.box("trim", (x, y, 0.205 + out / 2), (w - 0.04, h - 0.04, 0.06), 0.002)
            for hx in ((x,) if j == 0 else (-0.28, 0.28)):
                p.tube("brass", [(hx - 0.05, y + 0.01, 0.243 + out), (hx - 0.045, y - 0.012, 0.268 + out), (hx + 0.045, y - 0.012, 0.268 + out), (hx + 0.05, y + 0.01, 0.243 + out)], 0.006, 5)


@piece
def chest(p):
    # The chest of drawers by the window: narrower than the dresser.
    p.box("wood", (0, 0.45, 0), (0.88, 0.82, 0.45), 0.01)
    p.box("wood", (0, 0.885, 0), (0.93, 0.03, 0.49), 0.012)
    for y in (0.735, 0.535, 0.335, 0.135):
        p.box("trim", (0, y, 0.226), (0.80, 0.175, 0.016), 0.007)
        for x in (-0.24, 0.24):
            p.lathe("brass", (x, y, 0.232), [(0.008, 0), (0.019, 0.012), (0.0, 0.026)], 8, (90, 0, 0))


def cupboard(p, w, h, d, body, front, slats=False, knob="brass"):
    p.box(body, (0, h / 2 + 0.02, -0.01), (w - 0.04, h - 0.09, d - 0.04), 0.008)
    p.box(body, (0, h - 0.025, 0), (w + 0.02, 0.05, d + 0.02), 0.016, seg=2)
    p.box("trim", (0, 0.045, -0.01), (w - 0.06, 0.09, d - 0.08), 0.004)
    dw = (w - 0.07) / 2
    dh = h - 0.18
    for s in (-1, 1):
        x = s * (dw / 2 + 0.004)
        y = h / 2 + 0.02
        z = d / 2 - 0.02
        for ex, ey, sx, sy in ((-dw / 2 + 0.035, 0, 0.07, dh), (dw / 2 - 0.035, 0, 0.07, dh), (0, dh / 2 - 0.045, dw - 0.13, 0.09), (0, -dh / 2 + 0.045, dw - 0.13, 0.09), (0, 0, dw - 0.13, 0.07)):
            p.box(front, (x + ex, y + ey, z), (sx, sy, 0.026), 0.005)
        if slats:
            n = int(dh / 0.085)
            for i in range(n):
                p.box(front, (x, y - dh / 2 + 0.05 + i * (dh - 0.1) / (n - 1), z - 0.008), (dw - 0.12, 0.052, 0.010), 0, turn=(28, 0, 0))
            p.box("black", (x, y, z - 0.028), (dw - 0.1, dh - 0.1, 0.004), 0)
        else:
            for sy in (-1, 1):
                p.box(front, (x, y + sy * dh / 4, z - 0.006), (dw - 0.15, dh / 2 - 0.15, 0.022), 0.012)
        p.lathe(knob, (s * 0.045, y - 0.02, z + 0.012), [(0.008, 0), (0.018, 0.014), (0.0, 0.028)], 8, (90, 0, 0))


@piece
def wardrobe(p):
    cupboard(p, 1.40, 2.12, 0.58, "wood", "wood")


@piece
def wardrobe_slats(p):
    cupboard(p, 1.20, 2.10, 0.58, "wood", "wood", True)


@piece
def coat_cupboard(p):
    cupboard(p, 1.00, 2.10, 0.60, "wood", "wood", True)


@piece
def larder(p):
    cupboard(p, 1.10, 2.0, 0.56, "paint", "paint", False, "metal")


def books(p, x0, x1, y, z, deep=0.2, gap=0.16):
    x = x0
    lean = 0
    while x < x1 - 0.05:
        w = R.uniform(0.024, 0.055)
        h = R.uniform(0.20, 0.31)
        if R.random() < gap:
            x += R.uniform(0.06, 0.16)
            lean = R.choice((0, 14, 20))
            continue
        m = "book%d" % R.randint(0, 4)
        dz = R.uniform(-0.02, 0.015)
        if lean:
            x += h * sin(math.radians(lean)) * 0.6
        p.box(m, (x + w / 2, y + h / 2 * (0.96 if lean else 1), z + dz), (w, h, deep), 0.004, turn=(0, 0, lean))
        if R.random() < 0.5:
            p.box("paper", (x + w / 2, y + h * 0.72, z + dz + deep / 2 + 0.001), (w * 0.8, 0.03, 0.002), 0, turn=(0, 0, lean))
        x += w + 0.004
        lean = 0


def bookcase(p, w, h, d, levels, full):
    for s in (-1, 1):
        p.box("wood", (s * (w / 2 - 0.018), h / 2, 0), (0.036, h, d), 0.006)
    p.box("trim", (0, h / 2, -d / 2 + 0.012), (w - 0.05, h - 0.03, 0.014), 0)
    p.box("wood", (0, h - 0.018, 0.004), (w + 0.03, 0.036, d + 0.02), 0.01)
    p.box("wood", (0, 0.045, 0), (w - 0.06, 0.09, d - 0.03), 0.004)
    for i, y in enumerate(levels):
        p.box("wood", (0, y - 0.013, 0.0), (w - 0.06, 0.026, d - 0.02), 0.005)
        if i in full:
            books(p, -w / 2 + 0.05, w / 2 - 0.05, y, -0.05, min(0.21, d - 0.12))


@piece
def bookcase_tall(p):
    bookcase(p, 1.10, 2.0, 0.38, [0.10, 0.54, 1.00, 1.46], (0, 1, 2))


@piece
def bookcase_low(p):
    bookcase(p, 1.30, 1.80, 0.42, [0.10, 0.465, 1.065, 1.615], (0, 1, 2))


# ------------------------------------------------------------------ living room

@piece
def tv_stand(p):
    p.box("wood", (0, 0.34, 0), (1.40, 0.36, 0.46), 0.01)
    p.box("wood", (0, 0.545, 0), (1.44, 0.03, 0.49), 0.01)
    for x in (-0.35, 0.35):
        p.box("trim", (x, 0.34, 0.228), (0.62, 0.30, 0.016), 0.008)
        p.box("brass", (x + (0.24 if x < 0 else -0.24), 0.36, 0.242), (0.02, 0.10, 0.016), 0.004)
    for x in (-1, 1):
        for z in (-1, 1):
            p.cyl("wood", (x * 0.60, 0.08, z * 0.16), 0.014, 0.17, 0.026, 8, turn=(z * 9, 0, -x * 9))


@piece
def tv_stand_small(p):
    p.box("wood", (0, 0.30, 0), (0.68, 0.32, 0.44), 0.01)
    p.box("wood", (0, 0.465, 0), (0.72, 0.03, 0.47), 0.01)
    p.box("trim", (0, 0.30, 0.215), (0.60, 0.25, 0.012), 0.006)
    p.tube("brass", [(-0.05, 0.32, 0.222), (-0.045, 0.30, 0.245), (0.045, 0.30, 0.245), (0.05, 0.32, 0.222)], 0.006, 5)
    for x in (-1, 1):
        for z in (-1, 1):
            p.cyl("wood", (x * 0.28, 0.07, z * 0.15), 0.014, 0.15, 0.024, 8)


def telly(p, screen):
    p.box("wood", (0, 0.225, 0.02), (0.60, 0.43, 0.36), 0.02, seg=2)
    p.box("black", (0, 0.24, -0.19), (0.42, 0.32, 0.12), 0.05)
    p.box("black", (-0.055, 0.235, 0.20), (0.45, 0.36, 0.014), 0.008)
    if screen:
        p.cushion("screen", (-0.055, 0.235, 0.205), (0.40, 0.31, 0.03), power=7, cuts=5, wobble=0)
    p.box("metal", (0.225, 0.235, 0.20), (0.11, 0.36, 0.012), 0.004)
    for y in (0.35, 0.275):
        p.lathe("black", (0.225, y, 0.204), [(0.028, 0), (0.026, 0.016), (0.010, 0.02), (0.010, 0.03)], 10, (90, 0, 0), False)
    for i in range(6):
        p.box("black", (0.225, 0.10 + i * 0.018, 0.207), (0.08, 0.007, 0.004), 0)
    for s in (-1, 1):
        p.tube("metal", [(0, 0.44, 0), (s * 0.20, 0.80, -0.03)], 0.005, 4)
    p.cyl("black", (0, 0.445, 0), 0.035, 0.02, 0.028, 10)
    for x in (-0.24, 0.24):
        p.cyl("black", (x, 0.006, 0.12), 0.02, 0.014, seg=6)


@piece
def tv(p):
    telly(p, True)


@piece
def floor_lamp(p):
    p.lathe("brass", (0, 0, 0), [(0.15, 0), (0.15, 0.015), (0.10, 0.03), (0.02, 0.045), (0.012, 0.09), (0.012, 0.70), (0.02, 0.72), (0.012, 0.74), (0.012, 1.46)], 14, soft=True)
    p.lathe("shade", (0, 1.42, 0), [(0.225, 0), (0.135, 0.28)], 16, caps=False)
    p.lathe("shade", (0, 1.42, 0), [(0.131, 0.279), (0.221, 0.001)], 16, caps=False)
    p.tube("brass", [(0.05, 1.44, 0.02), (0.052, 1.30, 0.021)], 0.003, 4)


@piece
def table_lamp(p):
    p.lathe("glaze", (0, 0, 0), [(0.055, 0), (0.06, 0.012), (0.045, 0.03), (0.075, 0.09), (0.07, 0.13), (0.03, 0.175), (0.018, 0.19)], 12)
    p.cyl("brass", (0, 0.205, 0), 0.010, 0.05, seg=6)
    p.lathe("shade", (0, 0.20, 0), [(0.135, 0), (0.08, 0.16)], 14, caps=False)
    p.lathe("shade", (0, 0.20, 0), [(0.077, 0.159), (0.131, 0.001)], 14, caps=False)


@piece
def rug_round(p):
    # A braided rug: rings of cloth, never quite flat.
    for i in range(9):
        r = 0.10 + i * 0.075
        p.lathe(("rag", "rag2", "rag3")[i % 3], (0, 0, 0), [(r - 0.045, 0.004), (r, 0.018), (r + 0.036, 0.004)], 22, caps=False)
    p.cyl("rag3", (0, 0.008, 0), 0.07, 0.014, seg=12)


# ------------------------------------------------------------------ bedroom

def quilt(p, w, l, top, drop, y_foot, m="quilt", seed=3):
    """A quilt that hangs over both sides and the foot. Pillow end at -z."""
    def f(u, v):
        x = (u - 0.5) * (w + 2 * drop)
        z = -l * 0.24 + v * (l * 0.74 + drop)
        ox = max(0, abs(x) - w / 2)
        oz = max(0, z - l / 2)
        y = top + 0.012 * sin(x * 7 + seed) * cos(z * 6) + 0.010 * sin(z * 11 + x * 3)
        side = math.copysign(1, x)
        if ox > 0:
            y = top - 0.01 - ox
            x = side * (w / 2 + 0.022 + 0.018 * sin(z * 13 + seed) * min(1, ox * 5))
        if oz > 0:
            y = min(y, top - 0.01 - oz)
            z = l / 2 + 0.022 + 0.016 * sin(x * 12)
        if v < 0.06:
            y += 0.022
        return (x, max(y, y_foot), z)
    p.sheet(m, f, 18, 18, 0.006)


def bed(p, w, l, raised, two):
    top = 0.60
    p.box("wood", (0, 0.62 if raised else 0.66, -l / 2 + 0.035), (w + 0.08, 0.92 if raised else 1.24, 0.05), 0.02, seg=2)
    for i in range(5):
        p.box("trim", (-w / 2 + w * (i + 0.5) / 5, 0.86 if raised else 0.95, -l / 2 + 0.064), (w / 5 - 0.05, 0.36 if raised else 0.52, 0.012), 0.005)
    for s in (-1, 1):
        p.lathe("wood", (s * (w / 2 + 0.03), 0, -l / 2 + 0.035), [(0.03, 0), (0.035, 0.9 if raised else 1.25), (0.022, 0.93 if raised else 1.28), (0.04, 0.97 if raised else 1.32), (0.0, 1.01 if raised else 1.36)], 8)
        p.box("wood", (s * (w / 2 - 0.0), 0.40 if raised else 0.24, 0.02), (0.035, 0.14 if raised else 0.34, l - 0.08), 0.008)
        p.lathe("wood", (s * (w / 2 - 0.0), 0, l / 2 - 0.03), [(0.024, 0), (0.034, 0.10), (0.030, 0.50), (0.036, 0.53), (0.0, 0.57)], 8)
    p.box("wood", (0, 0.42 if raised else 0.28, l / 2 - 0.03), (w - 0.02, 0.12 if raised else 0.34, 0.03), 0.008)
    p.box("sheet", (0, 0.485, 0.02), (w - 0.05, 0.20, l - 0.10), 0.05, seg=2)
    quilt(p, w - 0.03, l - 0.08, top, 0.17 if raised else 0.24, 0.40 if raised else 0.30)
    for i in range(2 if two else 1):
        x = (i - 0.5) * w * 0.48 if two else 0.03
        p.cushion("ticking", (x, 0.655, -l / 2 + 0.29), (w * 0.45 if two else w * 0.56, 0.15, 0.38), turn=(12, R.uniform(-7, 7), 0), power=3, cuts=5, dent=0.045)


@piece
def bed_double(p):
    bed(p, 1.60, 2.46, False, True)


@piece
def bed_legs(p):
    bed(p, 1.36, 2.02, True, False)


# ------------------------------------------------------------------ kitchen

def front(p, x, y, w, h, z, handle, hy):
    """One painted door with a frame and a sunk panel."""
    t = 0.052
    for ex, ey, sx, sy in ((-w / 2 + t / 2, 0, t, h), (w / 2 - t / 2, 0, t, h), (0, h / 2 - t / 2, w - 2 * t, t), (0, -h / 2 + t / 2, w - 2 * t, t)):
        p.box("paint", (x + ex, y + ey, z), (sx, sy, 0.02), 0.004)
    p.box("paint", (x, y, z - 0.007), (w - 2 * t + 0.01, h - 2 * t + 0.01, 0.010), 0)
    if handle:
        p.tube("metal", [(x + handle, hy - 0.05, z + 0.008), (x + handle, hy - 0.045, z + 0.032), (x + handle, hy + 0.045, z + 0.032), (x + handle, hy + 0.05, z + 0.008)], 0.006, 5)


def base_run(p, n, sink=None, gap=None, w=0.62, d=0.66):
    total = n * w
    for i in range(n):
        x = -total / 2 + (i + 0.5) * w
        if i == gap:
            continue
        p.box("paint", (x, 0.49, -0.02), (w, 0.78, d - 0.06), 0)
        front(p, x, 0.38, w - 0.02, 0.52, d / 2 - 0.04, (w / 2 - 0.09) * (1 if i % 2 else -1), 0.55)
        p.box("paint", (x, 0.75, d / 2 - 0.04), (w - 0.02, 0.17, 0.02), 0.005)
        p.tube("metal", [(x - 0.05, 0.75, d / 2 - 0.03), (x - 0.045, 0.745, d / 2 - 0.004), (x + 0.045, 0.745, d / 2 - 0.004), (x + 0.05, 0.75, d / 2 - 0.03)], 0.006, 5)
    p.box("trim", (0, 0.05, -0.05), (total - 0.02, 0.10, d - 0.12), 0)
    if sink is None:
        p.box("counter", (0, 0.915, 0.005), (total + 0.03, 0.045, d + 0.05), 0.012)
    else:
        a, b = -total / 2 - 0.015, total / 2 + 0.015
        l, r = sink - 0.27, sink + 0.27
        runs = [(a, l), (r, b)]
        if gap is not None:
            g = -total / 2 + gap * w
            runs = [(a, l), (r, g), (g + w, b)]
        for x0, x1 in runs:
            p.box("counter", ((x0 + x1) / 2, 0.915, 0.005), (x1 - x0, 0.045, d + 0.05), 0.010)
        for z in (-0.29, 0.29):
            p.box("counter", (sink, 0.915, z), (0.55, 0.045, 0.14), 0.006)
        for x in (-1, 1):
            p.box("metal", (sink + x * 0.255, 0.86, 0), (0.03, 0.155, 0.45), 0.004)
        for z in (-1, 1):
            p.box("metal", (sink, 0.86, z * 0.225), (0.50, 0.155, 0.03), 0.004)
        p.box("metal", (sink, 0.785, 0), (0.50, 0.02, 0.44), 0)
        p.cyl("black", (sink, 0.797, 0), 0.03, 0.008, seg=10)
        p.tube("chrome", [(sink, 0.94, -0.28), (sink, 1.14, -0.28), (sink, 1.19, -0.24), (sink, 1.18, -0.15), (sink, 1.12, -0.12)], 0.013, 7)
        for x in (-0.08, 0.08):
            p.cyl("chrome", (sink + x, 0.955, -0.28), 0.016, 0.04, seg=8)
            p.box("chrome", (sink + x, 0.985, -0.28), (0.06, 0.012, 0.014), 0.004)


@piece
def counter_long(p):
    base_run(p, 6, sink=-0.62, gap=4)


@piece
def counter_short(p):
    base_run(p, 2, sink=0.22, w=0.70, d=0.62)


@piece
def uppers_long(p):
    for i in range(6):
        x = -1.86 + (i + 0.5) * 0.62
        p.box("paint", (x, 0.36, -0.01), (0.62, 0.72, 0.34), 0)
        front(p, x, 0.36, 0.60, 0.69, 0.165, (0.22 if i % 2 else -0.22), 0.12)
    p.box("paint", (0, 0.735, 0.01), (3.76, 0.04, 0.38), 0.012)


@piece
def uppers_short(p):
    for i in range(3):
        x = -0.70 + (i + 0.5) * 0.4667
        p.box("paint", (x, 0.33, -0.01), (0.4667, 0.66, 0.32), 0)
        front(p, x, 0.33, 0.45, 0.63, 0.155, (0.15 if i % 2 else -0.15), 0.12)
    p.box("paint", (0, 0.675, 0.01), (1.44, 0.04, 0.36), 0.012)


@piece
def stove(p):
    p.box("enamel", (0, 0.46, -0.01), (0.60, 0.84, 0.58), 0.016, seg=2)
    p.box("trim", (0, 0.04, -0.03), (0.56, 0.08, 0.50), 0)
    p.box("enamel", (0, 0.40, 0.29), (0.55, 0.44, 0.028), 0.014, seg=2)
    p.box("screen", (0, 0.42, 0.303), (0.36, 0.22, 0.008), 0.004)
    p.tube("chrome", [(-0.22, 0.575, 0.30), (-0.22, 0.58, 0.345), (0.22, 0.58, 0.345), (0.22, 0.575, 0.30)], 0.010, 6)
    p.box("enamel", (0, 0.13, 0.285), (0.55, 0.09, 0.02), 0.008)
    p.box("black", (0, 0.72, 0.285), (0.56, 0.11, 0.014), 0.004)
    for i in range(5):
        p.lathe("enamel", (-0.21 + i * 0.105, 0.72, 0.29), [(0.026, 0), (0.023, 0.022), (0.0, 0.024)], 10, (90, 0, 0), False)
    p.box("black", (0, 0.893, -0.01), (0.57, 0.016, 0.54), 0.006)
    for x in (-0.14, 0.14):
        for z in (-0.15, 0.13):
            for r in (0.095, 0.062, 0.03):
                p.tube("coil", [(x + r * cos(a * pi / 7), 0.910, z + r * sin(a * pi / 7)) for a in range(14)], 0.009, 5, True)
    p.box("enamel", (0, 1.00, -0.285), (0.60, 0.20, 0.025), 0.010)


@piece
def hood(p):
    p.box("metal", (0, 0.03, 0), (0.62, 0.06, 0.44), 0.008)
    p.box("metal", (0, 0.13, -0.05), (0.44, 0.16, 0.28), 0.03)
    p.box("black", (0, -0.002, 0), (0.50, 0.01, 0.34), 0)


@piece
def fridge(p):
    p.box("enamel", (0, 0.96, -0.03), (0.70, 1.82, 0.58), 0.05, seg=3)
    p.box("enamel", (0, 1.52, 0.285), (0.68, 0.62, 0.07), 0.03, seg=2)
    p.box("enamel", (0, 0.66, 0.285), (0.68, 1.06, 0.07), 0.03, seg=2)
    p.box("black", (0, 1.20, 0.25), (0.66, 0.02, 0.05), 0)
    p.box("trim", (0, 0.06, 0.0), (0.62, 0.10, 0.50), 0.005)
    for y0, y1 in ((1.27, 1.45), (0.98, 1.14)):
        p.tube("chrome", [(-0.27, y0, 0.318), (-0.27, y0 + 0.01, 0.36), (-0.27, y1 - 0.01, 0.36), (-0.27, y1, 0.318)], 0.012, 6)
    p.box("chrome", (0.16, 1.70, 0.322), (0.16, 0.035, 0.008), 0.004)
    p.box("paper", (0.10, 1.42, 0.322), (0.13, 0.17, 0.003), 0, turn=(0, 0, 4))
    p.box("book0", (0.10, 1.50, 0.325), (0.025, 0.025, 0.008), 0.004)
    p.box("paper", (0.18, 0.96, 0.322), (0.16, 0.11, 0.003), 0, turn=(0, 0, -6))
    p.box("book2", (0.18, 1.005, 0.325), (0.025, 0.025, 0.008), 0.004)


@piece
def plate_shelf(p):
    for y in (0.02, 0.37):
        p.box("wood", (0, y - 0.02, 0), (1.12, 0.03, 0.24), 0.008)
    for x in (-0.53, 0.53):
        p.box("wood", (x, 0.18, 0), (0.03, 0.46, 0.22), 0.01)
    p.box("wood", (0, 0.12, 0.09), (1.05, 0.02, 0.015), 0.004)
    for i in range(4):
        p.lathe("glaze" if i % 2 else "enamel", (-0.36 + i * 0.15, 0.115, -0.05), [(0.0, 0.0), (0.06, 0.003), (0.095, 0.014), (0.098, 0.018), (0.0, 0.010)], 14, (80, 0, 0))


@piece
def pot(p):
    p.lathe("metal", (0, 0, 0), [(0.0, 0.002), (0.105, 0.0), (0.112, 0.012), (0.112, 0.13), (0.118, 0.135), (0.108, 0.133), (0.104, 0.02), (0.0, 0.018)], 14)
    p.tube("black", [(0.112, 0.11, 0), (0.19, 0.125, 0.01), (0.27, 0.13, 0.012)], 0.012, 6)


# ------------------------------------------------------------------ bathroom

def tub(p, w, d=0.74, h=0.58):
    prof = []
    n = 26
    def ring(k, y, out=0.0):
        pts = []
        for i in range(n):
            a = i * math.tau / n
            c, s = cos(a), sin(a)
            e = 5.0
            r = (abs(c) ** e + abs(s) ** e) ** (-1 / e)
            pts.append((c * r * (w / 2 - k), y, s * r * (d / 2 - k)))
        return pts
    rings = [ring(0.03, 0.0), ring(0.02, h - 0.07), ring(0.0, h - 0.045), ring(0.0, h - 0.01), ring(0.012, h), ring(0.065, h), ring(0.08, h - 0.02), ring(0.13, 0.20), ring(0.20, 0.15)]
    import bmesh
    t = bmesh.new()
    vs = [[t.verts.new(q) for q in r] for r in rings]
    for a, b in zip(vs, vs[1:]):
        for i in range(n):
            j = (i + 1) % n
            t.faces.new((a[i], a[j], b[j], b[i]))
    t.faces.new(vs[-1])
    bmesh.ops.recalc_face_normals(t, faces=t.faces)
    p.add(t, "enamel", soft=True)
    x = w / 2 - 0.20
    p.cyl("black", (x - 0.12, 0.153, 0), 0.026, 0.008, seg=10)
    p.tube("grime", [(w / 2 - 0.115, 0.40, 0.02), (w / 2 - 0.15, 0.17, 0.02)], 0.012, 4)
    p.tube("chrome", [(w / 2 - 0.04, h, 0), (w / 2 - 0.04, h + 0.13, 0), (w / 2 - 0.10, h + 0.15, 0), (w / 2 - 0.15, h + 0.10, 0)], 0.014, 7)
    for z in (-0.10, 0.10):
        p.cyl("chrome", (w / 2 - 0.04, h + 0.03, z), 0.018, 0.06, seg=8)
        p.box("chrome", (w / 2 - 0.04, h + 0.065, z), (0.07, 0.012, 0.014), 0.004)


@piece
def tub_long(p):
    tub(p, 2.10)


@piece
def tub_short(p):
    tub(p, 1.72)


@piece
def toilet(p):
    p.lathe("enamel", (0, 0, 0.05), [(0.13, 0), (0.125, 0.03), (0.10, 0.12), (0.12, 0.24), (0.185, 0.36), (0.195, 0.385), (0.15, 0.39), (0.12, 0.32), (0.05, 0.25), (0.0, 0.25)], 16)
    p.box("enamel", (0, 0.20, -0.12), (0.18, 0.36, 0.20), 0.04, seg=2)
    p.lathe("paint", (0, 0.39, 0.06), [(0.135, 0.0), (0.195, 0.0), (0.20, 0.012), (0.19, 0.022), (0.14, 0.022), (0.13, 0.010)], 16)
    p.cushion("paint", (0, 0.61, -0.115), (0.37, 0.40, 0.028), turn=(-8, 0, 0), power=3.2, cuts=5, wobble=0)
    p.box("enamel", (0, 0.655, -0.225), (0.44, 0.36, 0.17), 0.025, seg=2)
    p.box("enamel", (0, 0.855, -0.225), (0.47, 0.035, 0.20), 0.014, seg=2)
    p.box("chrome", (-0.14, 0.76, -0.132), (0.07, 0.014, 0.014), 0.004)


@piece
def basin(p):
    p.lathe("enamel", (0, 0, -0.03), [(0.11, 0), (0.10, 0.03), (0.06, 0.12), (0.055, 0.62), (0.10, 0.74)], 12)
    p.cushion("enamel", (0, 0.815, 0), (0.58, 0.17, 0.45), power=5, cuts=6, dent=0.10, wobble=0)
    p.cyl("black", (0, 0.803, 0), 0.02, 0.006, seg=8)
    p.tube("chrome", [(0, 0.89, -0.17), (0, 0.99, -0.17), (0, 1.02, -0.13), (0, 0.985, -0.08)], 0.012, 7)
    for x in (-0.13, 0.13):
        p.cyl("chrome", (x, 0.915, -0.17), 0.016, 0.04, seg=8)
        p.box("chrome", (x, 0.942, -0.17), (0.055, 0.012, 0.014), 0.004)


@piece
def mirror_cabinet(p):
    p.box("paint", (0, 0.31, -0.01), (0.56, 0.62, 0.17), 0.008)
    p.box("paint", (0, 0.31, 0.085), (0.55, 0.61, 0.02), 0.006)
    p.box("mirror", (0, 0.31, 0.097), (0.47, 0.53, 0.004), 0)
    p.lathe("chrome", (0.245, 0.27, 0.094), [(0.006, 0), (0.012, 0.01), (0, 0.02)], 8, (90, 0, 0))


@piece
def washer(p):
    p.box("enamel", (0, 0.47, 0), (0.64, 0.86, 0.60), 0.016, seg=2)
    p.box("enamel", (0, 0.89, 0), (0.65, 0.03, 0.62), 0.008)
    p.box("trim", (0, 0.03, 0), (0.60, 0.06, 0.54), 0)
    p.box("metal", (0, 0.80, 0.30), (0.60, 0.11, 0.012), 0.004)
    p.lathe("black", (0.20, 0.80, 0.305), [(0.034, 0), (0.03, 0.022), (0, 0.024)], 12, (90, 0, 0), False)
    p.box("paint", (-0.19, 0.80, 0.308), (0.16, 0.07, 0.008), 0.004)
    p.lathe("metal", (0, 0.42, 0.295), [(0.215, 0), (0.215, 0.015), (0.19, 0.03), (0.155, 0.028), (0.15, 0.01)], 18, (90, 0, 0), caps=False)
    p.lathe("screen", (0, 0.42, 0.295), [(0.152, 0.012), (0.10, 0.034), (0.0, 0.042)], 18, (90, 0, 0), caps=False)


@piece
def towel(p):
    p.tube("chrome", [(-0.30, 0.46, 0), (0.30, 0.46, 0)], 0.010, 6)
    for x in (-0.30, 0.30):
        p.box("chrome", (x, 0.46, -0.03), (0.025, 0.04, 0.07), 0.006)
    def f(u, v):
        x = (u - 0.5) * (0.44 - 0.02 * v)
        w = 0.010 * sin(u * 17) * v
        return (x, 0.475 - v * 0.46, 0.016 + w) if v > 0 else (x, 0.475, 0)
    p.sheet("towel", f, 12, 8, 0.012)
    p.box("cloth2", (0, 0.10, 0.026), (0.44, 0.03, 0.022), 0.004)


@piece
def shower_curtain(p):
    for i in range(9):
        p.lathe("chrome", (i * 0.065 - 0.26, 1.99, 0), [(0.02, -0.004), (0.024, 0), (0.02, 0.004)], 8, (90, 0, 0), caps=False)
    def f(u, v):
        return ((u - 0.5) * 0.56, 1.96 - v * 1.55, 0.045 * sin(u * pi * 9) * (0.55 + 0.45 * v))
    p.sheet("curtain", f, 36, 8, 0.0)


# ------------------------------------------------------------------ hall, larder, garage

def coat(p, x, m, long, seed):
    def f(u, v):
        a = (u - 0.5) * pi * 1.15
        r = 0.10 + 0.10 * v ** 0.6 + 0.012 * sin(u * 20 + seed) * v
        y = 1.72 - 0.03 * (abs(u - 0.5) * 2) ** 2 * 3 - v * long
        return (x + sin(a) * r, y, 0.02 + cos(a) * r * 0.62)
    p.sheet(m, f, 14, 9, 0.014)
    for s in (-1, 1):
        p.tube(m, [(x + s * 0.12, 1.60, 0.06), (x + s * 0.17, 1.36, 0.08), (x + s * 0.165, 1.62 - long * 0.72, 0.10)], 0.042, 7)
    p.tube(m, [(x - 0.07, 1.68, 0.05), (x, 1.72, 0.09), (x + 0.07, 1.68, 0.05)], 0.028, 6)


@piece
def coat_rack(p):
    p.box("wood", (0, 1.78, -0.07), (1.40, 0.11, 0.025), 0.008)
    for i, x in enumerate((-0.55, -0.20, 0.18, 0.55)):
        p.tube("brass", [(x, 1.76, -0.06), (x, 1.735, 0.0), (x, 1.77, 0.025)], 0.008, 5)
    coat(p, -0.55, "coat1", 0.92, 1)
    coat(p, -0.20, "coat2", 0.74, 4)
    coat(p, 0.55, "coat3", 1.02, 8)


@piece
def shoes(p):
    for i, (m, y) in enumerate((("leather", 0), ("black", 0), ("coat1", 0))):
        for s in (-1, 1):
            x = (i - 1) * 0.32 + s * 0.06
            t = R.uniform(-9, 9)
            p.cushion(m, (x, 0.045, 0.045), (0.10, 0.085, 0.20), turn=(0, t, 0), power=3, cuts=3, wobble=0.002)
            p.cushion(m, (x - 0.0, 0.07, -0.07), (0.092, 0.13, 0.12), turn=(0, t, 0), power=3.4, cuts=3, dent=0.05, wobble=0.002)
            p.box("trim", (x, 0.009, 0), (0.10, 0.018, 0.27), 0.006, turn=(0, t, 0))


@piece
def umbrella_stand(p):
    p.lathe("metal", (0, 0, 0), [(0.0, 0.01), (0.10, 0.0), (0.09, 0.06), (0.10, 0.46), (0.108, 0.48), (0.094, 0.47), (0.086, 0.05), (0, 0.04)], 12)
    for x, m, t in ((0.03, "coat1", 6), (-0.035, "coat3", -8)):
        k = math.radians(t)
        p.lathe(m, (x, 0.06, 0), [(0.004, 0), (0.030, 0.25), (0.036, 0.60), (0.012, 0.66)], 8, (0, 0, -t))
        q = [(x + sin(k) * y, 0.06 + cos(k) * y, 0) for y in (0.66, 0.80)]
        p.tube("wood", q + [(q[1][0] + 0.02, q[1][1] + 0.035, 0), (q[1][0] + 0.055, q[1][1] + 0.03, 0), (q[1][0] + 0.065, q[1][1] - 0.005, 0)], 0.010, 6)


def rack(p, w, d, levels, m="metal"):
    top = levels[-1] + 0.08
    for x in (-1, 1):
        for z in (-1, 1):
            p.box(m, (x * (w / 2 - 0.018), top / 2, z * (d / 2 - 0.004)), (0.036, top, 0.006), 0)
            p.box(m, (x * (w / 2 - 0.002), top / 2, z * (d / 2 - 0.018)), (0.006, top, 0.036), 0)
    for y in levels:
        p.box(m, (0, y - 0.006, 0), (w - 0.01, 0.012, d - 0.01), 0)
        for z in (-1, 1):
            p.box(m, (0, y - 0.022, z * (d / 2 - 0.008)), (w - 0.01, 0.036, 0.008), 0)
    for s in (-1, 1):
        p.tube(m, [(s * (w / 2 - 0.01), levels[0], -d / 2 + 0.02), (s * (w / 2 - 0.01), levels[1], d / 2 - 0.02)], 0.005, 4)


@piece
def rack_tall(p):
    rack(p, 2.40, 0.42, [0.14, 0.72, 1.30, 1.88])


@piece
def rack_garage(p):
    rack(p, 2.40, 0.42, [0.14, 0.77, 1.40, 2.02])


@piece
def rack_low(p):
    rack(p, 1.40, 0.45, [0.47, 1.02, 1.46])


@piece
def carton(p):
    # Half packed: two flaps up, one down, one torn.
    w, h, d = 0.46, 0.31, 0.36
    for s in (-1, 1):
        p.box("card", (s * (w / 2 - 0.004), h / 2, 0), (0.008, h, d), 0)
        p.box("card", (0, h / 2, s * (d / 2 - 0.004)), (w, h, 0.008), 0)
    p.box("card", (0, 0.10, 0), (w - 0.02, 0.012, d - 0.02), 0)
    p.box("card", (-w / 2 - 0.055, h + 0.055, 0), (0.006, 0.16, d - 0.01), 0, turn=(0, 0, 44))
    p.box("card", (w / 2 + 0.07, h - 0.045, 0), (0.006, 0.16, d - 0.01), 0, turn=(0, 0, 58))
    p.box("card", (0.02, h + 0.07, -d / 2 - 0.03), (w - 0.02, 0.15, 0.006), 0, turn=(-24, 0, 0))
    p.box("tape", (0, h / 2, d / 2 + 0.001), (0.05, h, 0.003), 0)
    p.cushion("cloth2", (-0.06, 0.20, 0.02), (0.28, 0.16, 0.24), power=3, wobble=0.02)
    p.box("book1", (0.13, 0.25, -0.02), (0.045, 0.24, 0.18), 0.004, turn=(0, 0, -12))
    p.cyl("glaze", (0.10, 0.25, 0.11), 0.04, 0.12, 0.045, 10)


@piece
def carton_shut(p):
    p.box("card", (0, 0.15, 0), (0.46, 0.30, 0.36), 0.006)
    p.box("tape", (0, 0.302, 0), (0.46, 0.003, 0.05), 0)
    p.box("tape", (0.231, 0.26, 0), (0.003, 0.08, 0.05), 0)
    p.box("paper", (0.08, 0.17, 0.181), (0.14, 0.09, 0.002), 0, turn=(0, 0, 3))


@piece
def sack(p):
    p.lathe("burlap", (0, 0, 0), [(0.0, 0.0), (0.16, 0.005), (0.20, 0.06), (0.205, 0.20), (0.17, 0.34), (0.07, 0.40), (0.05, 0.42), (0.10, 0.47), (0.11, 0.50), (0.04, 0.46)], 12)
    p.tube("rope", [(0.056 * cos(a), 0.418 + 0.004 * sin(a * 2), 0.056 * sin(a)) for a in [i * math.tau / 10 for i in range(10)]], 0.009, 5, True)


@piece
def crate(p):
    w, h, d = 0.60, 0.34, 0.44
    for i in range(4):
        y = 0.05 + i * 0.083
        for s in (-1, 1):
            p.box("pine", (0, y, s * (d / 2 - 0.008)), (w, 0.068, 0.014), 0.003, turn=(0, 0, R.uniform(-0.6, 0.6)))
            p.box("pine", (s * (w / 2 - 0.008), y, 0), (0.014, 0.068, d - 0.03), 0.003)
    for x in (-1, 1):
        for z in (-1, 1):
            p.box("pine", (x * (w / 2 - 0.035), h / 2, z * (d / 2 - 0.03)), (0.035, h, 0.03), 0.003)
    p.box("pine", (0, 0.02, 0), (w - 0.03, 0.014, d - 0.03), 0)


@piece
def jars(p):
    for i in range(7):
        x = -0.45 + i * 0.15
        h = 0.13 + 0.02 * (i % 3)
        p.lathe("jam%d" % (i % 3), (x, 0, 0.01 * (i % 2)), [(0.0, 0), (0.046, 0.002), (0.05, 0.012), (0.05, h - 0.03), (0.036, h - 0.012)], 10)
        p.cyl("brass" if i % 2 else "metal", (x, h, 0.01 * (i % 2)), 0.041, 0.022, seg=10)
        if i % 3 != 1:
            p.box("paper", (x, h * 0.45, 0.051 + 0.01 * (i % 2)), (0.05, 0.045, 0.002), 0)


@piece
def broom(p):
    p.tube("pine", [(0, 0.24, 0), (0, 1.42, 0)], 0.013, 6)
    p.box("wood", (0, 0.23, 0), (0.26, 0.05, 0.05), 0.012)
    p.box("straw", (0, 0.105, 0), (0.29, 0.21, 0.07), 0.01, taper=1.18)


@piece
def workbench(p):
    for z in (-0.23, 0, 0.23):
        p.box("pine", (0, 0.885, z), (2.40, 0.07, 0.226), 0.008)
    for x in (-1.1, 1.1):
        for z in (-0.28, 0.28):
            p.box("pine", (x, 0.425, z), (0.09, 0.85, 0.07), 0.008)
        p.box("pine", (x, 0.76, 0), (0.07, 0.10, 0.5), 0.006)
    p.box("pine", (0, 0.78, 0.29), (2.12, 0.12, 0.035), 0.006)
    for z in (-0.15, 0.15):
        p.box("pine", (0, 0.25, z), (2.24, 0.028, 0.27), 0.004)
    # The vice.
    p.box("vice", (-1.0, 0.96, 0.24), (0.15, 0.09, 0.14), 0.012)
    p.box("vice", (-1.0, 1.01, 0.32), (0.16, 0.07, 0.035), 0.008)
    p.box("vice", (-1.0, 1.01, 0.38), (0.16, 0.07, 0.035), 0.008)
    p.tube("metal", [(-1.0, 0.975, 0.40), (-1.0, 0.975, 0.50)], 0.014, 7)
    p.tube("metal", [(-1.08, 0.975, 0.485), (-0.92, 0.975, 0.485)], 0.008, 5)


@piece
def drum(p):
    p.lathe("drum", (0, 0, 0), [(0.0, 0.02), (0.27, 0.02), (0.29, 0.0), (0.29, 0.02), (0.285, 0.03), (0.285, 0.29), (0.298, 0.305), (0.285, 0.32), (0.285, 0.58), (0.298, 0.595), (0.285, 0.61), (0.285, 0.87), (0.295, 0.885), (0.29, 0.90), (0.275, 0.88), (0.0, 0.875)], 18)
    p.cyl("metal", (0.15, 0.885, 0.05), 0.03, 0.02, seg=8)


@piece
def tyres(p):
    for i in range(3):
        a = R.uniform(-0.03, 0.03)
        p.lathe("rubber", (a, 0.11 + i * 0.215, a / 2), [(0.18, -0.06), (0.21, -0.095), (0.31, -0.10), (0.34, -0.07), (0.345, 0), (0.34, 0.07), (0.31, 0.10), (0.21, 0.095), (0.18, 0.06), (0.18, -0.06)], 20, caps=False)
        for k in range(20):
            t = k * math.tau / 20
            p.box("rubber", (a + cos(t) * 0.342, 0.11 + i * 0.215, a / 2 + sin(t) * 0.342), (0.02, 0.15, 0.05), 0, turn=(0, -math.degrees(t), 0))


@piece
def jerrycan(p):
    p.box("red", (0, 0.21, 0), (0.34, 0.40, 0.16), 0.03, seg=2)
    for t in (45, -45):
        p.box("red", (0, 0.21, 0.081), (0.36, 0.025, 0.008), 0.003, turn=(0, 0, t))
    for x in (-0.05, 0.0, 0.05):
        p.tube("red", [(-0.09, 0.40, x), (-0.09, 0.45, x), (0.07, 0.45, x), (0.07, 0.40, x)], 0.011, 5)
    p.cyl("black", (0.13, 0.43, 0), 0.026, 0.06, seg=8, turn=(0, 0, -28))


@piece
def bicycle(p):
    for x in (-0.52, 0.52):
        p.tube("rubber", [(x + 0.32 * cos(a), 0.335 + 0.32 * sin(a), 0) for a in [i * math.tau / 24 for i in range(24)]], 0.017, 6, True)
        p.tube("metal", [(x + 0.297 * cos(a), 0.335 + 0.297 * sin(a), 0) for a in [i * math.tau / 24 for i in range(24)]], 0.008, 4, True)
        for i in range(10):
            a = i * math.tau / 10 + 0.1
            p.tube("metal", [(x, 0.335, 0), (x + 0.295 * cos(a), 0.335 + 0.295 * sin(a), 0)], 0.0025, 3)
        p.cyl("metal", (x, 0.335, 0), 0.025, 0.09, seg=8, turn=(90, 0, 0))
    S, H, B = (-0.17, 0.80, 0), (0.33, 0.78, 0), (-0.04, 0.30, 0)
    for a, b in ((S, B), (S, H), ((0.36, 0.68, 0), B), ((-0.52, 0.335, 0.03), B), ((-0.52, 0.335, 0.03), (-0.155, 0.74, 0.01)), ((-0.52, 0.335, -0.03), B), ((-0.52, 0.335, -0.03), (-0.155, 0.74, -0.01))):
        p.tube("red", [a, b], 0.014, 6)
    p.tube("red", [(0.31, 0.86, 0), (0.37, 0.66, 0)], 0.018, 6)
    for z in (-0.045, 0.045):
        p.tube("red", [(0.37, 0.66, z * 0.7), (0.45, 0.48, z), (0.52, 0.335, z)], 0.011, 5)
    p.tube("chrome", [(0.24, 0.98, -0.25), (0.30, 0.98, -0.12), (0.30, 0.95, 0), (0.30, 0.98, 0.12), (0.24, 0.98, 0.25)], 0.011, 6)
    for z in (-0.24, 0.24):
        p.tube("black", [(0.245, 0.98, z), (0.17, 0.975, z * 1.05)], 0.016, 6)
    p.tube("metal", [(-0.17, 0.78, 0), (-0.185, 0.90, 0)], 0.011, 5)
    p.cushion("black", (-0.20, 0.93, 0), (0.27, 0.07, 0.15), power=2.6, cuts=4, wobble=0)
    p.tube("metal", [(-0.04 + 0.085 * cos(a), 0.30 + 0.085 * sin(a), 0.05) for a in [i * math.tau / 14 for i in range(14)]], 0.006, 4, True)
    p.tube("metal", [(-0.04, 0.30, 0.06), (0.09, 0.19, 0.07)], 0.009, 5)
    p.tube("metal", [(-0.04, 0.30, -0.06), (-0.17, 0.41, -0.07)], 0.009, 5)
    p.box("black", (0.09, 0.19, 0.11), (0.09, 0.02, 0.07), 0.004)
    p.box("black", (-0.17, 0.41, -0.11), (0.09, 0.02, 0.07), 0.004)


@piece
def mower(p):
    p.box("green", (0, 0.20, 0.03), (0.50, 0.14, 0.58), 0.05, seg=2)
    p.cyl("black", (0, 0.32, 0.04), 0.125, 0.11, 0.105, 14, lip=0.015)
    p.box("metal", (0.13, 0.32, 0.12), (0.07, 0.08, 0.09), 0.01)
    p.cyl("chrome", (0, 0.385, 0.04), 0.05, 0.02, seg=10)
    for x in (-1, 1):
        for z in (-0.21, 0.25):
            p.cyl("rubber", (x * 0.27, 0.095, z), 0.095, 0.05, seg=14, turn=(0, 0, 90), lip=0.012)
            p.cyl("paint", (x * 0.297, 0.095, z), 0.05, 0.012, seg=10, turn=(0, 0, 90))
    p.tube("metal", [(-0.20, 0.24, -0.24), (-0.20, 0.62, -0.50), (-0.19, 0.90, -0.70), (0.19, 0.90, -0.70), (0.20, 0.62, -0.50), (0.20, 0.24, -0.24)], 0.012, 6)
    p.tube("black", [(-0.13, 0.90, -0.70), (0.13, 0.90, -0.70)], 0.018, 6)


@piece
def boiler(p):
    p.lathe("enamel", (0, 0, 0), [(0.0, 0.0), (0.18, 0.0), (0.22, 0.03), (0.22, 0.78), (0.18, 0.83), (0.0, 0.84)], 18)
    p.box("metal", (0, 0.20, 0.215), (0.16, 0.14, 0.03), 0.006)
    p.lathe("red", (0, 0.20, 0.23), [(0.022, 0), (0.018, 0.018), (0, 0.02)], 8, (90, 0, 0), False)
    for x in (-0.08, 0.08):
        p.tube("copper", [(x, 0.01, 0), (x, -0.42, 0), (x, -0.45, -0.10)], 0.013, 6)


# ------------------------------------------------------------------ the camps

@piece
def stump(p):
    pr = []
    n = 14
    import bmesh
    t = bmesh.new()
    rings = []
    for r, y in ((0.36, -0.06), (0.30, 0.05), (0.255, 0.20), (0.245, 0.40)):
        rings.append([t.verts.new((cos(i * math.tau / n) * r * (1 + (0.16 if i % 4 == 0 else -0.03) * max(0, 0.22 - y) * 4 + R.uniform(-0.03, 0.03)), y + (0.012 * sin(i * 2.0) if y > 0.3 else 0), sin(i * math.tau / n) * r * (1 + (0.16 if i % 4 == 0 else -0.03) * max(0, 0.22 - y) * 4 + R.uniform(-0.03, 0.03)))) for i in range(n)])
    for a, b in zip(rings, rings[1:]):
        for i in range(n):
            j = (i + 1) % n
            t.faces.new((a[i], b[i], b[j], a[j]))
    top = t.faces.new(rings[-1][::-1])
    bmesh.ops.recalc_face_normals(t, faces=t.faces)
    cap = bmesh.new()
    cv = [cap.verts.new(v.co * 1.0 + __import__("mathutils").Vector((0, 0.002, 0))) for v in rings[-1]]
    cap.faces.new(cv[::-1])
    bmesh.ops.recalc_face_normals(cap, faces=cap.faces)
    p.add(t, "bark", soft=True)
    p.add(cap, "rings")
    for i in range(3):
        a = i * 2.1 + 0.4
        p.box("trim", (cos(a) * 0.09, 0.405, sin(a) * 0.07), (0.13, 0.006, 0.008), 0, turn=(0, i * 50, 0))


@piece
def log(p):
    def ring(x, r):
        return [(x, 0.17 + cos(i * math.tau / 12) * r * (1 + 0.05 * sin(i * 3 + x * 4)), sin(i * math.tau / 12) * r * (1 + 0.05 * cos(i * 2 + x * 5))) for i in range(12)]
    import bmesh
    t = bmesh.new()
    xs = [-0.95, -0.6, -0.2, 0.25, 0.6, 0.95]
    rs = [[t.verts.new(q) for q in ring(x, 0.175 - 0.012 * i)] for i, x in enumerate(xs)]
    for a, b in zip(rs, rs[1:]):
        for i in range(12):
            j = (i + 1) % 12
            t.faces.new((a[i], a[j], b[j], b[i]))
    bmesh.ops.recalc_face_normals(t, faces=t.faces)
    p.add(t, "bark", soft=True)
    for x, r in ((-0.951, 0.172), (0.951, 0.112)):
        p.cyl("rings", (x, 0.17, 0), r, 0.006, seg=12, turn=(0, 0, 90), soft=False)
    p.tube("bark", [(0.30, 0.27, 0.05), (0.38, 0.42, 0.10), (0.40, 0.47, 0.12)], 0.028, 6)
    p.tube("bark", [(-0.45, 0.20, 0.12), (-0.50, 0.24, 0.30)], 0.022, 6)
    p.cushion("moss", (-0.15, 0.325, -0.02), (0.55, 0.05, 0.20), power=2.5, cuts=4, wobble=0.012)


@piece
def woodpile(p):
    k = 0
    for row, n in enumerate((4, 3, 2)):
        for i in range(n):
            z = (i - (n - 1) / 2) * 0.155
            y = 0.075 + row * 0.125
            a = R.uniform(0, 360)
            L = R.uniform(0.36, 0.44)
            x = R.uniform(-0.03, 0.03)
            p.lathe("bark" if (k % 3) else "pine", (x, y, z), [(0.074, -L / 2), (0.074, L / 2)], 7, (0, R.uniform(-5, 5), 90), False)
            for s in (-1, 1):
                p.cyl("rings", (x + s * (L / 2 + 0.001), y, z), 0.070, 0.004, seg=7, turn=(0, 0, 90), soft=False)
            k += 1


@piece
def fire_ring(p):
    for i in range(11):
        a = i * math.tau / 11 + R.uniform(-0.08, 0.08)
        s = R.uniform(0.15, 0.23)
        p.blob("stone", (cos(a) * 0.46, s * 0.28, sin(a) * 0.46), (s * 1.25, s * 0.85, s), i + 1, 0.22, 2, turn=(R.uniform(-20, 20), R.uniform(0, 360), 0))
    p.lathe("ash", (0, 0.0, 0), [(0.40, 0.0), (0.30, 0.03), (0.0, 0.045)], 14, caps=False)
    for i in range(5):
        a = i * 1.25
        p.tube("char", [(cos(a) * 0.30, 0.035, sin(a) * 0.30), (cos(a + 2.7) * 0.12, 0.10, sin(a + 2.7) * 0.12)], R.uniform(0.022, 0.034), 6)


@piece
def step_stone(p):
    p.blob("stone", (0, 0.0, 0), (0.78, 0.34, 0.62), 5, 0.20, 3, flat=0.12)


@piece
def boulder(p):
    p.blob("stone", (0, 0.24, 0), (0.80, 0.62, 0.66), 21, 0.26, 3)
    p.cushion("moss", (-0.05, 0.50, -0.02), (0.46, 0.07, 0.36), power=2.3, cuts=4, wobble=0.014)


@piece
def tent(p):
    # A ridge tent that has stood alone too long: the roof sags, one flap is open.
    W, H, L = 1.05, 1.25, 2.3
    def side(s):
        def f(u, v):
            z = (u - 0.5) * L
            sag = 0.10 * sin(pi * v) * (0.5 + 0.5 * sin(pi * u)) + 0.025 * sin(u * 9 + s) * sin(pi * v)
            top = H - 0.09 * sin(pi * u)
            return (s * (v * W - sag * 0.8), top * (1 - v) - sag * 0.6, z)
        return f
    for s in (-1, 1):
        p.sheet("canvas", side(s), 12, 9, 0.012)
        for u in (0.0, 0.5, 1.0):
            z = (u - 0.5) * L
            p.tube("rope", [(s * W * 0.72, 0.36, z), (s * (W + 0.55), 0.0, z + (u - 0.5) * 0.4)], 0.006, 4)
            p.tube("pine", [(s * (W + 0.53), -0.05, z + (u - 0.5) * 0.4), (s * (W + 0.58), 0.12, z + (u - 0.5) * 0.42)], 0.012, 5)
    def back(u, v):
        x = (u - 0.5) * 2 * W * v
        return (x, H * (1 - v), -L / 2 + 0.03)
    p.sheet("canvas", back, 8, 6)
    def flap(u, v):
        x = -(1 - u) * W * v
        return (x, H * (1 - v), L / 2 - 0.02 + 0.03 * sin(u * 8) * v)
    p.sheet("canvas", flap, 7, 7)
    def rolled(u, v):
        return (W * (0.15 + 0.80 * v) + 0.03 * sin(u * 6), H * (1 - 0.15 - 0.80 * v), L / 2 + 0.04 + 0.05 * sin(u * pi * 2))
    p.tube("canvas", [rolled(0.2, v / 7) for v in range(8)], 0.05, 7)
    p.tube("pine", [(0, 0, L / 2), (0, H + 0.08, L / 2)], 0.018, 6)
    p.box("black", (0.0, 0.01, 0), (W * 1.8, 0.012, L * 0.95), 0)
    p.cushion("cloth", (0.32, 0.08, 0.1), (0.55, 0.14, 1.7), power=3, wobble=0.02)


@piece
def tent_down(p):
    # The other one came down.
    def f(u, v):
        x, z = (u - 0.5) * 2.3, (v - 0.5) * 2.0
        e = max(0.0, 1 - (x * x / 1.35 + z * z / 1.0))
        y = 0.03 + e * (0.12 + 0.10 * sin(x * 5 + z * 3) + 0.06 * sin(z * 9 - x * 4)) + 0.30 * math.exp(-((x - 0.45) ** 2 + (z + 0.2) ** 2) * 7)
        k = 1 + 0.10 * sin(u * 12 + v * 9)
        return (x * k, max(0.012, y), z * k)
    p.sheet("canvas2", f, 22, 20, 0.01)
    p.tube("pine", [(0.45, 0.0, -0.2), (0.62, 0.62, -0.34)], 0.017, 6)
    p.tube("pine", [(-0.95, 0.10, 0.50), (0.25, 0.24, 0.72)], 0.017, 6)
    p.tube("rope", [(0.9, 0.05, 0.6), (1.2, 0.02, 0.9), (1.5, 0.015, 0.8)], 0.007, 4)


@piece
def cooler(p):
    p.box("blue", (0, 0.17, 0), (0.56, 0.32, 0.36), 0.025, seg=2)
    p.box("paint", (0, 0.385, -0.10), (0.58, 0.07, 0.38), 0.02, turn=(-32, 0, 0), seg=2)
    p.box("paint", (0, 0.325, 0), (0.52, 0.02, 0.32), 0)
    p.box("black", (0, 0.334, 0), (0.45, 0.006, 0.26), 0)
    for s in (-1, 1):
        p.box("paint", (s * 0.29, 0.22, 0), (0.03, 0.05, 0.16), 0.008)


@piece
def picnic(p):
    for i in range(5):
        p.box("pine", (0, 0.74 + R.uniform(-0.004, 0.004), -0.30 + i * 0.15), (1.75, 0.035, 0.135), 0.006)
    for s in (-1, 1):
        for i in (0, 1):
            p.box("pine", (0, 0.44, s * (0.66 + i * 0.14)), (1.75, 0.035, 0.125), 0.006)
        x = s * 0.62
        p.box("pine", (x, 0.70, 0), (0.04, 0.09, 0.72), 0.005)
        p.box("pine", (x, 0.40, 0), (0.04, 0.09, 1.60), 0.005)
        for t in (-1, 1):
            p.box("pine", (x + 0.045 * s, 0.36, t * 0.47), (0.04, 0.84, 0.09), 0.005, turn=(t * -30, 0, 0))


@piece
def suitcase(p):
    p.box("leather", (0, 0.21, 0), (0.58, 0.42, 0.19), 0.03, seg=2)
    p.box("black", (0, 0.21, 0.0), (0.585, 0.425, 0.012), 0.005)
    p.tube("black", [(-0.08, 0.42, 0), (-0.07, 0.465, 0), (0.07, 0.465, 0), (0.08, 0.42, 0)], 0.012, 6)
    for x in (-0.18, 0.18):
        p.box("brass", (x, 0.405, 0.02), (0.05, 0.03, 0.055), 0.006)
        p.box("trim", (x, 0.21, 0), (0.035, 0.43, 0.198), 0.006)


# ------------------------------------------------------------------ small things

def _heap(p, m, w, d, h, seed):
    r = random.Random(seed)
    k = [(r.uniform(5, 13), r.uniform(5, 13), r.uniform(0, 6)) for _ in range(4)]
    def f(u, v):
        a, b = u - 0.5, v - 0.5
        edge = max(0.0, 1 - (2 * max(abs(a), abs(b))) ** 3)
        fold = sum(abs(sin(a * x + b * z + q)) for x, z, q in k) / 4
        return (a * w * (1 + 0.12 * sin(b * 9 + seed)), 0.012 + edge * h * (0.35 + 0.65 * fold), b * d * (1 + 0.14 * sin(a * 8 + seed * 2)))
    p.sheet(m, f, 12, 12, 0.008)


@piece
def heap(p):
    _heap(p, "cloth", 0.52, 0.44, 0.13, 3)


@piece
def heap_two(p):
    _heap(p, "cloth", 0.58, 0.42, 0.11, 8)
    _heap(p, "towel", 0.36, 0.40, 0.16, 5)


@piece
def bedroll(p):
    def f(u, v):
        x, z = u - 0.5, v - 0.5
        puff = 0.055 * (1 - (2 * abs(x)) ** 4) * (0.72 + 0.28 * abs(sin(z * math.pi * 6)))
        return (x * 0.66 + 0.02 * sin(z * 5), 0.03 + puff + 0.02 * max(0, sin(x * 9 + z * 5)), z * 1.72)
    p.sheet("cloth", f, 14, 30, 0.02)
    p.cushion("sheet", (0.02, 0.12, -0.70), (0.44, 0.11, 0.28), turn=(0, 9, 0))


@piece
def rug_long(p):
    def f(u, v):
        x, z = u - 0.5, v - 0.5
        lift = 0.03 * max(0, 1 - ((x - 0.42) ** 2 + (z - 0.38) ** 2) * 42)
        return (x * 1.50, 0.010 + 0.004 * sin(x * 17 + z * 7) + lift, z * 1.0)
    p.sheet("rug", f, 20, 14, 0.008)
    for s in (-1, 1):
        for i in range(32):
            z = -0.48 + i * 0.031
            p.box("rope", (s * 0.775, 0.008, z), (0.055, 0.006, 0.010), 0, turn=(0, R.uniform(-14, 14), 0))


@piece
def papers(p):
    for i in range(5):
        a, q = R.uniform(0, math.tau), R.uniform(0.1, 0.52)
        cx, cz, t = cos(a) * q, sin(a) * q, R.uniform(0, math.tau)
        k = R.uniform(0.01, 0.05)
        def f(u, v, cx=cx, cz=cz, t=t, k=k, i=i):
            x, z = (u - 0.5) * 0.21, (v - 0.5) * 0.29
            return (cx + x * cos(t) - z * sin(t), 0.004 + i * 0.002 + k * max(0, v - 0.55) ** 2 * 5, cz + x * sin(t) + z * cos(t))
        p.sheet("paper", f, 2, 6, 0.002)


@piece
def lamp_ceiling(p):
    # Hangs from y 0.
    p.cyl("black", (0, -0.02, 0), 0.05, 0.03, seg=10)
    p.tube("black", [(0, 0, 0), (0.004, -0.12, 0), (0, -0.24, 0)], 0.006, 5)
    p.lathe("glaze", (0, -0.40, 0), [(0.205, 0.0), (0.19, 0.03), (0.10, 0.11), (0.045, 0.14), (0.03, 0.17)], 16, caps=False)
    p.lathe("enamel", (0, -0.40, 0), [(0.20, 0.0), (0.184, 0.028), (0.095, 0.104), (0.04, 0.13)], 16, caps=False)
    p.lathe("shade", (0, -0.41, 0), [(0.0, 0.0), (0.03, 0.012), (0.036, 0.04), (0.018, 0.08), (0.014, 0.11)], 10)


@piece
def frame(p):
    # 1 x 1; the picture goes in at z 0.008.
    for s in (-1, 1):
        p.box("trim", (0, s * 0.46, 0.012), (1.0, 0.08, 0.05), 0.012)
        p.box("trim", (s * 0.46, 0, 0.012), (0.08, 0.86, 0.05), 0.012)
    p.box("paper", (0, 0, 0.0), (0.88, 0.88, 0.006), 0)


for name, fn in ALL.items():
    if ONLY and name not in ONLY:
        continue
    q = Piece(name)
    fn(q)
    outdoor = name in ("step_stone",)
    q.finish(OUT, floor=not outdoor and name not in ("lamp_ceiling", "frame"), cut=0.26 if name.startswith("bed") else 0.20, dark=0.34 if name.startswith(("upper", "counter", "larder", "fridge", "stove", "washer", "mirror")) else 0.62)
print("DONE", len(ALL))
