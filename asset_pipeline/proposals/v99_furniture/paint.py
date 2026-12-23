# v99: the paint for the furniture. 128 px squares that repeat without a seam.
# Most are grey-ish on purpose: the game tints cloth and paint per house.
import sys, os, numpy as np
from PIL import Image
OUT = sys.argv[1]
os.makedirs(OUT, exist_ok=True)
N = 128
r = np.random.default_rng(99)
Y, X = np.mgrid[0:N, 0:N]


def noise(*octaves):
    """Smooth noise that wraps: list of (cells x, cells y, strength)."""
    out = np.zeros((N, N))
    for cx, cy, s in octaves:
        g = r.random((cy, cx)) - 0.5
        g = np.pad(g, ((0, 1), (0, 1)), mode="wrap")
        y, x = Y * cy / N, X * cx / N
        i, j = y.astype(int), x.astype(int)
        f, h = y - i, x - j
        f, h = f * f * (3 - 2 * f), h * h * (3 - 2 * h)
        out += s * ((g[i, j] * (1 - h) + g[i, j + 1] * h) * (1 - f) + (g[i + 1, j] * (1 - h) + g[i + 1, j + 1] * h) * f)
    return out


def save(name, base, light, grain=0.02, steps=0):
    base = np.array(base, float)
    v = 1 + light + (r.random((N, N)) - 0.5) * grain * 2
    if steps:
        v = np.round(v * steps) / steps
    im = np.clip(base[None, None] * v[..., None], 0, 255)
    Image.fromarray(im.astype(np.uint8)).save(os.path.join(OUT, name + ".png"))
    return v


def spots(n, rad, val):
    a = np.zeros((N, N))
    for _ in range(n):
        cx, cy, q = r.integers(0, N), r.integers(0, N), r.uniform(rad * 0.4, rad)
        dx = np.minimum(abs(X - cx), N - abs(X - cx))
        dy = np.minimum(abs(Y - cy), N - abs(Y - cy))
        a = np.where(dx * dx + dy * dy < q * q, val * r.uniform(0.5, 1), a)
    return a


def wood(name, base, contrast):
    # Long streaks along x, with a couple of knots that bend them.
    warp = noise((2, 4, 9.0), (4, 9, 4.0))
    s = np.sin((Y + warp) * 2 * np.pi * 9 / N) * 0.5 + np.sin((Y + warp * 1.6) * 2 * np.pi * 23 / N) * 0.35
    g = noise((3, 64, 0.5), (6, 64, 0.4))
    save(name, base, contrast * (s * 0.55 + g), 0.025, 22)


wood("wood", (124, 78, 48), 0.24)
wood("pine", (172, 132, 86), 0.20)
wood("trim", (74, 48, 34), 0.22)
wood("bark", (92, 74, 58), 0.85)

# Upholstery: a coarse weave, with wear and a few old stains.
w = ((X // 2 + Y // 2) % 2) * 0.10 - 0.05 + ((X % 4 == 0) | (Y % 4 == 0)) * -0.05
save("cloth", (205, 200, 190), w + noise((4, 4, 0.22), (9, 9, 0.12)) - spots(3, 13, 0.10), 0.03, 26)
save("knit", (205, 200, 190), np.where((X % 8 < 4) ^ ((Y + X % 4) % 6 < 3), 0.07, -0.09) + noise((4, 4, 0.2)), 0.03, 26)
save("burlap", (158, 132, 92), w * 1.7 + noise((5, 5, 0.25)), 0.05, 22)
save("canvas", (196, 194, 178), w * 0.5 + noise((3, 3, 0.25), (8, 8, 0.16)) - spots(5, 15, 0.13), 0.02, 24)
# Mattress ticking: thin stripes.
save("ticking", (210, 203, 186), np.where(X % 12 < 2, -0.20, 0) + np.where(X % 12 == 5, -0.10, 0) + noise((4, 4, 0.16)) - spots(2, 14, 0.09), 0.02, 26)
save("sheet", (204, 198, 184), noise((3, 5, 0.14), (9, 12, 0.10)) - spots(2, 17, 0.08), 0.015, 28)
save("paint", (216, 210, 196), noise((3, 3, 0.10), (7, 7, 0.06)) - spots(9, 2.2, 0.32) - np.where(noise((16, 3, 1.0)) > 0.41, 0.12, 0), 0.012, 30)
save("enamel", (222, 219, 208), noise((3, 3, 0.07), (6, 6, 0.05)) - spots(4, 1.8, 0.45), 0.01, 32)
save("metal", (126, 130, 130), noise((2, 64, 0.16), (5, 5, 0.18)) - spots(12, 2.4, 0.22), 0.03, 22)
save("rust", (128, 74, 46), noise((6, 6, 0.6), (16, 16, 0.5)), 0.06, 16)
save("black", (42, 41, 42), noise((4, 4, 0.3), (12, 12, 0.2)), 0.05, 20)
save("rubber", (46, 45, 44), noise((6, 6, 0.4)) + (Y % 6 < 2) * -0.15, 0.05, 20)
save("counter", (96, 116, 104), noise((5, 5, 0.12)) + spots(46, 1.5, 0.34) - spots(46, 1.5, 0.30), 0.03, 24)
save("leather", (112, 70, 46), noise((9, 9, 0.22), (20, 20, 0.22)), 0.04, 20)
save("card", (168, 132, 92), (X % 4 == 0) * -0.05 + noise((3, 3, 0.16), (9, 9, 0.10)) - spots(2, 12, 0.10), 0.02, 24)
save("paper", (218, 210, 188), np.where((Y % 7 < 2) & (noise((24, 18, 1.0)) > -0.2), -0.30, 0) + noise((3, 3, 0.08)), 0.01, 28)
save("stone", (134, 132, 124), noise((4, 4, 0.34), (9, 9, 0.30), (24, 24, 0.28)) + spots(9, 4.5, 0.10), 0.06, 16)
save("moss", (92, 106, 54), noise((7, 7, 0.5), (22, 22, 0.6)), 0.10, 12)
save("ash", (112, 106, 100), noise((8, 8, 0.5), (26, 26, 0.5)), 0.08, 14)
save("straw", (176, 146, 84), np.where(X % 3 == 0, -0.24, 0.02) + noise((32, 3, 0.4)), 0.05, 18)
# The end of a log: rings around the middle of every 0.4 m would never line up
# with the piece, so the rings are drawn around the origin and repeat at 1 m.
d = np.hypot(np.minimum(X, N - X), np.minimum(Y, N - Y)) + noise((6, 6, 3.0))
save("rings", (186, 146, 98), np.where(d % 5 < 1.6, -0.20, 0.03) - np.clip(d - 26, 0, 8) * 0.03 + noise((9, 9, 0.12)), 0.03, 20)
# A quilt: sewn squares in four faded cloths.
c = 16
pal = np.array([(150, 84, 70), (92, 112, 128), (188, 172, 136), (108, 118, 86)], float)
pick = np.array([[(i * 3 + j * 5 + (i * j) % 3) % 4 for j in range(8)] for i in range(8)])
im = pal[pick[Y // c, X // c]]
kind = (Y // c + X // c * 3) % 3
pat = np.where(kind == 0, np.where((X + Y) % 6 < 2, 0.16, 0), np.where(kind == 1, np.where((X % 5 == 2) & (Y % 5 == 2), 0.35, 0), np.where(X % 4 == 0, -0.13, 0)))
seam = np.where((X % c < 1) | (Y % c < 1), -0.30, np.where((X % c == c - 1) | (Y % c == c - 1), 0.10, 0))
v = 1 + pat + seam + noise((4, 4, 0.18)) + (r.random((N, N)) - 0.5) * 0.05
Image.fromarray(np.clip(im * v[..., None], 0, 255).astype(np.uint8)).save(os.path.join(OUT, "quilt.png"))
print(len(os.listdir(OUT)))
