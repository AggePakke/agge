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

# Outside walls: lapped boards lying down, upright boards, shingles, brick.
# White and grey ones take the colour of the house in the game.
lap = Y % 16
save("siding", (214, 210, 200), np.where(lap < 2, -0.34, np.where(lap > 13, 0.05, 0)) + noise((3, 32, 0.14), (6, 6, 0.12)) - spots(7, 2.0, 0.22) - np.where(noise((20, 3, 1.0)) > 0.43, 0.10, 0), 0.02, 26)
gap = X % 21
save("boards", (206, 202, 192), np.where(gap < 2, -0.42, np.where(gap == 2, 0.08, 0)) + noise((40, 3, 0.30), (6, 6, 0.14)) - spots(5, 1.8, 0.24), 0.03, 24)
row = Y // 16
tab = (X + (row % 2) * 8 + (row * 5) % 7) % 16
shade = r.random((8, 9))[row, ((X + (row % 2) * 8 + (row * 5) % 7) // 16) % 9] * 0.26 - 0.13
save("shingle", (92, 90, 90), np.where(Y % 16 < 2, -0.36, 0) + np.where(tab < 1, -0.30, 0) + shade + noise((5, 5, 0.22)), 0.05, 20)
row = Y // 8
br = (X + (row % 2) * 8) % 16
tone = r.random((16, 9))[row, ((X + (row % 2) * 8) // 16) % 9] * 0.30 - 0.15
mortar = (Y % 8 < 1) | (br < 1)
im = np.where(mortar[..., None], np.array([150, 142, 130.]), np.array([140, 76, 58.]) * (1 + tone[..., None]))
im = im * (1 + noise((6, 6, 0.24)) + (r.random((N, N)) - 0.5) * 0.10)[..., None]
Image.fromarray(np.clip(im, 0, 255).astype(np.uint8)).save(os.path.join(OUT, "brick.png"))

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
# A woven rug: stripes and diamonds; greys, so the game can dye it.
band = Y % 32
dia = (np.abs(X % 16 - 8) + np.abs(band - 16)) % 8 < 3
v = 0.80 + np.where(band < 4, -0.30, 0) + np.where((band >= 6) & (band < 8), 0.24, 0) + np.where((band > 9) & (band < 23) & dia, 0.22, 0) + (X % 2) * 0.04 + noise((4, 4, 0.2)) + (r.random((N, N)) - 0.5) * 0.07
Image.fromarray(np.clip(np.array([200, 188, 170], float) * v[..., None], 0, 255).astype(np.uint8)).save(os.path.join(OUT, "rug.png"))


# Six pictures for the walls, painted the way people bought them.
def canvas(sky, low, h):
    t = np.clip(Y / h, 0, 1)[..., None]
    return np.array(sky, float) * (1 - t) + np.array(low, float) * t


def ridge(im, h, amp, colour, seed):
    q = np.random.default_rng(seed)
    x = np.arange(N) / N
    line = h + amp * sum(np.sin(2 * np.pi * x * f + q.uniform(0, 6)) / f for f in (1, 2, 5, 11))
    m = Y > line[None]
    im[m] = np.array(colour, float)
    return m


def done(im, name):
    v = 1 + noise((9, 9, 0.16), (30, 30, 0.14)) + (r.random((N, N)) - 0.5) * 0.05
    small = Image.fromarray(np.clip(im * v[..., None], 0, 255).astype(np.uint8)).resize((64, 64), Image.BOX)
    small.quantize(48).convert("RGB").save(os.path.join(OUT, name + ".png"))


im = canvas((126, 150, 160), (214, 190, 150), 70)          # a lake in the hills
ridge(im, 56, 9, (96, 112, 120), 1); ridge(im, 66, 7, (70, 88, 78), 2)
im[78:] = np.array((112, 134, 142)); im[78:][(X[78:] + Y[78:] * 3) % 23 < 5] = (168, 176, 168)
ridge(im, 108, 6, (58, 66, 44), 3)
done(im, "pic0")
im = canvas((190, 176, 140), (222, 204, 160), 60)          # the red barn
ridge(im, 74, 5, (150, 132, 74), 4); ridge(im, 96, 4, (118, 112, 60), 5)
im[52:88, 38:78] = (134, 52, 40); im[66:88, 52:64] = (62, 34, 28)
for i in range(16): im[36 + i:37 + i, 58 - i - 6:58 + i + 6] = (82, 78, 74)
im[44:92, 84:96] = (150, 146, 136); im[38:44, 85:95] = (96, 98, 98)
done(im, "pic1")
im = canvas((58, 52, 44), (84, 70, 54), 128)               # a grandfather
face = ((X - 64) / 19.0) ** 2 + ((Y - 50) / 25.0) ** 2
im[(((X - 64) / 46.0) ** 2 + ((Y - 128) / 48.0) ** 2) < 1] = (42, 42, 48)
im[(np.abs(X - 64) < 9) & (Y > 68) & (Y < 96)] = (206, 198, 178)
im[face < 1] = (186, 146, 116); im[(face < 1) & (X > 70)] = (150, 112, 88)
im[(face < 1.15) & (Y < 36)] = (188, 184, 176); im[(((X - 64) / 15.0) ** 2 + ((Y - 70) / 12.0) ** 2) < 1] = (178, 172, 160)
for x in (56, 72): im[47:50, x - 3:x + 3] = (44, 34, 30)
done(im, "pic2")
im = canvas((196, 186, 160), (170, 156, 128), 128)         # flowers in a jug
im[96:] = (120, 86, 58); im[72:104, 52:76] = (92, 116, 130)
for x, y, q, col in ((64, 40, 13, (176, 78, 62)), (44, 52, 11, (206, 170, 84)), (84, 50, 12, (150, 92, 128)), (56, 62, 9, (212, 200, 184)), (76, 66, 9, (176, 78, 62))):
    e = np.hypot(X - x, Y - y); im[e < q + 4] = np.where(((X + Y) % 7 < 3)[e < q + 4][:, None], np.array((78, 96, 58.)), im[e < q + 4]); im[e < q] = col; im[e < q * 0.35] = (92, 60, 40)
done(im, "pic3")
im = canvas((150, 158, 164), (206, 206, 200), 80)          # two boys and a boat
im[80:] = (118, 132, 132); ridge(im, 74, 3, (86, 98, 90), 7); im[86:] = (128, 138, 136)
hull = (np.abs(X - 64) < 40 - (Y - 84) * 0.8) & (Y > 84) & (Y < 100); im[hull] = (120, 70, 46)
for x, col in ((50, (170, 66, 52)), (76, (66, 92, 126))): im[60:86, x - 7:x + 7] = col; im[np.hypot(X - x, Y - 53) < 7] = (206, 164, 132); im[(np.hypot(X - x, Y - 52) < 8) & (Y < 51)] = (74, 48, 32)
done(im, "pic4")
im = canvas((118, 126, 104), (164, 158, 118), 90)          # a stag in the mist
ridge(im, 60, 8, (104, 112, 92), 8); ridge(im, 92, 5, (74, 78, 50), 9)
im[(((X - 66) / 20.0) ** 2 + ((Y - 74) / 10.0) ** 2) < 1] = (92, 64, 42)
for x in (52, 58, 74, 80): im[78:100, x:x + 3] = (76, 52, 36)
im[48:74, 46:54] = (92, 64, 42); im[42:51, 38:52] = (92, 64, 42)
for s in (-1, 1):
    for i in range(18): im[42 - i, 48 + s * (2 + i // 2)] = im[42 - i, 49 + s * (2 + i // 2)] = (208, 192, 156)
    for i in range(7): im[32 - i, 48 + s * (7 + i)] = (208, 192, 156)
done(im, "pic5")
# The camper's own paint: old cream, rust that ran down from the seams.
v = noise((3, 3, 0.10), (9, 9, 0.06))
run = np.zeros((N, N))
for _ in range(9):
    x, y, l, w = r.integers(0, N), r.integers(0, N), r.integers(14, 52), r.uniform(0.8, 2.4)
    for k in range(l):
        run[(y + k) % N, :] = np.maximum(run[(y + k) % N, :], np.clip(w * (1 - k / l) - np.minimum(abs(X[0] - x), N - abs(X[0] - x)), 0, 1) * (1 - k / l))
im = np.array([206, 194, 166], float) * (1 + v[..., None])
im = im * (1 - run[..., None] * 0.55) + np.array([128, 78, 46], float) * run[..., None] * 0.55
im *= 1 + (r.random((N, N)) - 0.5)[..., None] * 0.03
Image.fromarray(np.clip(im, 0, 255).astype(np.uint8)).save(os.path.join(OUT, "coach.png"))
print(len(os.listdir(OUT)))
