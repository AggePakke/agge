"""The pieces that are too thin for the melted skin: the moose's antlers, the
crow's spread wings and the cat's whiskers. Each returns meshes for the right
half in drawing pixels, painted straight from the drawings."""
import os
import numpy as np
from PIL import Image
from scipy import ndimage
from skimage import measure
from mathutils import Vector
from mathutils.geometry import delaunay_2d_cdt


def smooth_normals(V, F):
    n = np.zeros_like(V)
    for f in F:
        q = np.cross(V[f[1]] - V[f[0]], V[f[2]] - V[f[0]])
        for i in f: n[i] += q
    return n / (np.linalg.norm(n, axis=1)[:, None] + 1e-9)


def two_sided(V, N, F, U, W):
    """The back of a sheet gets its own corners, lit from its own side."""
    V, N = np.array(V, float), np.array(N, float); k = len(V)
    N /= np.linalg.norm(N, axis=1)[:, None] + 1e-9
    f = [q if np.cross(V[q[1]] - V[q[0]], V[q[2]] - V[q[0]]) @ N[q].sum(0) >= 0 else None for q in F]
    a = [(q[::-1], u[::-1]) if g is None else (q, u) for q, u, g in zip(F, U, f)]
    return dict(v=np.concatenate([V, V - N * 0.6]), n=np.concatenate([N, -N]), f=[q for q, _ in a] + [[i + k for i in q[::-1]] for q, _ in a], uv=[u for _, u in a] + [u[::-1] for _, u in a], w=list(W) * 2)


def antlers(f, out):
    """The front drawing gives the outline. In the side drawing the same plate
    runs outwards and backwards, so it is bent back and cupped."""
    a = f.a; F, B = f.F, f.B
    m = F.m.copy(); rows, cols = np.indices(m.shape); r = rows + F.y0; l = a["cx"] - (cols + F.x0)
    m &= (l > 12) & (r < 117)
    lab, n = ndimage.label(m); m = lab == 1 + np.argmax(ndimage.sum(m, lab, range(1, n + 1)))
    up = ndimage.zoom(ndimage.gaussian_filter(np.pad(m, 3).astype(float), 0.55), 3, order=1)
    c = max(measure.find_contours(up, 0.45), key=len)
    c = c * (m.shape[0] + 5) / (up.shape[0] - 1) - 3
    c = measure.approximate_polygon(c, 0.75)[:-1]
    R, L = c[:, 0] + F.y0, a["cx"] - (c[:, 1] + F.x0)
    dt = ndimage.distance_transform_edt(m)
    inner = [(rr + F.y0, a["cx"] - (cc + F.x0)) for rr in range(0, m.shape[0], 9) for cc in range(0, m.shape[1], 9) if dt[rr, cc] > 5]
    pts = [Vector((x, y)) for y, x in list(zip(R, L)) + inner]
    k = len(R)
    v, _, tri, _, _, _ = delaunay_2d_cdt(pts, [(i, (i + 1) % k) for i in range(k)], [list(range(k))], 1, 1e-4)
    v = np.array([(q.x, q.y) for q in v]); lat, row = v[:, 0], v[:, 1]
    t = ndimage.map_coordinates(dt, [row - F.y0, a["cx"] - lat - F.x0], order=1, mode="nearest")
    th = np.minimum(1.6 + 0.34 * t, 4.6)
    s = np.interp(row, a["f_front"], a["f_side"])
    u = np.clip((lat - 15) / 150.0, 0, 1)
    x = 566 - 118 * u ** 1.1 - 16 * np.sin(np.clip((112 - row) / 95.0, 0, 1) * np.pi) * np.sin(np.pi * np.clip(u * 1.1, 0, 1)) + 10 * np.clip((60 - row) / 45.0, 0, 1)
    M = np.column_stack([x, lat, s])
    tri = [list(q) for q in tri]
    nm = smooth_normals(M, tri); nm *= np.sign(nm[:, :1].sum() + 1e-9)          # towards the front
    n = len(M)
    V = np.concatenate([M + nm * th[:, None], M - nm * th[:, None]])
    # pictures: front half and back half side by side
    H, W0 = F.rgb.shape[0], F.rgb.shape[1]
    h = 118
    cx, bx = a["cx"], a["bx"]
    dF = ndimage.distance_transform_edt(~ndimage.binary_erosion(m, iterations=1), return_distances=False, return_indices=True)
    sheet = f.sheet[..., :3].astype(np.float32)
    fr = sheet[F.y0:F.y0 + m.shape[0], F.x0:F.x0 + m.shape[1]][dF[0], dF[1]][:h]
    mb = B.m.copy(); rb, cb = np.indices(mb.shape); lb = (cb + B.x0) - bx
    mb &= (lb < -12) & (rb + B.y0 < 115)
    dB = ndimage.distance_transform_edt(~ndimage.binary_erosion(mb, iterations=1), return_distances=False, return_indices=True)
    br = sheet[B.y0:B.y0 + mb.shape[0], B.x0:B.x0 + mb.shape[1]][dB[0], dB[1]][:h]
    img = np.concatenate([fr, br], 1); IH, IW = img.shape[:2]
    Image.fromarray(np.clip(img, 0, 255).astype(np.uint8)).save(os.path.join(out, f.key + "_extra.png"))
    U = lambda px, py: (float((px + 0.5) / IW), float(1 - (py + 0.5) / IH))
    uf = [U(cx - la - F.x0, ro - F.y0) for la, ro in v]
    ub = [U(fr.shape[1] + (bx - la * (bx - B.x0 - 2) / (cx - F.x0 - 2)) - B.x0, ro - B.y0) for la, ro in v]
    faces, uvs = [], []
    # which way round is outwards?
    q = tri[0]; good = np.cross(M[q[1]] - M[q[0]], M[q[2]] - M[q[0]]) @ nm[q[0]] > 0
    for q in tri:
        q = q if good else q[::-1]
        faces.append(q); uvs.append([uf[i] for i in q])
        faces.append([i + n for i in q[::-1]]); uvs.append([ub[i] for i in q[::-1]])
    edge = {}
    for q in tri:
        q = q if good else q[::-1]
        for i in range(3): edge[(q[i], q[(i + 1) % 3])] = 1
    for i, j in edge:
        if (j, i) not in edge:
            for g in ([j, i, i + n], [j, i + n, j + n]): faces.append(g); uvs.append([uf[z % n] for z in g])
    N = np.concatenate([nm, -nm])
    return [dict(v=V, n=N, f=faces, uv=uvs, w=[{"head": 1.0}] * len(V))]


def whiskers(f, out):
    Image.fromarray(np.full((4, 4, 3), (226, 216, 196), np.uint8)).save(os.path.join(out, f.key + "_extra.png"))
    V, N, FC, U = [], [], [], []
    for (x0, l0, r0), (x1, l1, r1) in [((709, 21, 643), (690, 84, 634)), ((708, 21, 647), (694, 88, 649)), ((707, 20, 651), (696, 80, 664)), ((700, 24, 596), (694, 40, 566))]:
        a, b = np.array([x0, l0, r0], float), np.array([x1, l1, r1], float)
        mid = (a + b) / 2 + np.array([4, 0, 2.0])
        k = len(V); w = np.array([0, 0, 0.75]); g = np.array([0.6, 0, 0])
        V += [a - w, a + w, mid + w * .8, mid - w * .8, b, a + g, mid + g]
        N += [np.array([0.6, 0.4, -0.7])] * 7
        for q in ([k, k + 1, k + 2], [k, k + 2, k + 3], [k + 3, k + 2, k + 4]):
            FC.append(q); U.append([(0.5, 0.5)] * 3)
    return [two_sided(V, N, FC, U, [{"head": 1.0}] * len(V))]


def wings(f, out):
    """A spread wing, feather by feather. Every feather is a strip of the
    folded wing in the side drawing. It is folded away (scaled to nothing) in
    every clip except the ones in the air."""
    S = f.S; X0, X1, Y0, Y1 = 262, 566, 660, 850
    img = S.rgb[Y0 - S.y0:Y1 - S.y0, X0 - S.x0:X1 - S.x0]
    Image.fromarray(np.clip(img, 0, 255).astype(np.uint8)).save(os.path.join(out, f.key + "_extra.png"))
    H, W = img.shape[:2]
    U = lambda x, y: (float((x - X0) / W), float(1 - (y - Y0) / H))
    strips = [((520, 735), (300, 812)), ((535, 748), (330, 818)), ((500, 722), (300, 796)), ((548, 742), (400, 818)), ((470, 735), (282, 802))]
    V, N, FC, UV, WT = [], [], [], [], []
    J = [np.array(q, float) for q in ((532, 50, 688), (556, 170, 680), (536, 292, 678), (506, 398, 684))]
    def at(s):                       # the arm: 0 shoulder, 1 elbow, 2 wrist, 3 finger
        i = min(int(s), 2); return J[i] + (J[i + 1] - J[i]) * (s - i)
    def bones(s):
        out = {}
        for i in range(3):
            k = max(0.0, 1 - abs(s - (i + 0.5)) / 0.75)
            if k > 0: out["wing%d.L" % (i + 1)] = k
        t = sum(out.values()); return {b: k / t for b, k in out.items()}
    def quad(P, uv, w, up):
        k = len(V); V.extend(P); WT.extend(w); N.extend([up] * len(P))
        for q in ([0, 1, 2], [0, 2, 3], [3, 2, 4], [3, 4, 5]) if len(P) == 6 else ([0, 1, 2], [0, 2, 3]):
            FC.append([k + i for i in q]); UV.append([uv[i] for i in q])
    def feather(s, d, length, width, lift, strip):
        a = at(s) + np.array([-6, 0, lift]); d = np.array(d, float); d /= np.linalg.norm(d)
        side = np.cross(d, [0, 0, -1.0]); side /= np.linalg.norm(side)
        b = a + d * length * 0.72; c = a + d * length
        P = [a - side * width * .42, a + side * width * .42, b + side * width * .5, b - side * width * .5, c + side * width * .20, c - side * width * .12]
        (x0, y0), (x1, y1) = strips[strip % len(strips)]
        q = np.array([x1 - x0, y1 - y0], float); q /= np.linalg.norm(q); o = np.array([-q[1], q[0]]) * 8.5
        T = lambda t, e: U(*(np.array([x0, y0]) + (np.array([x1, y1]) - [x0, y0]) * t + o * e))
        n = np.array([0.0, 0.12, -1.0]) + side * 0.25
        quad(P, [T(0, -1), T(0, 1), T(.75, 1), T(.75, -1), T(1, .3), T(1, -.3)], [bones(s)] * 6, n / np.linalg.norm(n))
    for i in range(11):               # arm feathers, straight back
        s = 0.12 + i * 0.175
        feather(s, (-1, -0.10 + 0.045 * i, 0.03), 150 - 2 * i, 40, 4 + (i % 2) * 1.5, i)
    for i in range(9):                # hand feathers, fanned out to the finger tips
        t = i / 8.0; ang = np.radians(16 + 62 * t)
        feather(2.02 + 0.95 * t, (-np.cos(ang), np.sin(ang), 0.02 - 0.05 * t), 178 - 40 * t ** 3 + 22 * np.sin(np.pi * t), 34 - 8 * t, 3 + (i % 2) * 1.5, i + 2)
    # the rounded front of the wing over the feather roots
    n = 9
    for lay, (chord, z0) in enumerate(((78, 0), (46, -5))):
        for i in range(n):
            s0, s1 = 3.0 * i / n, 3.0 * (i + 1) / n
            a, b = at(s0), at(s1)
            k0, k1 = (1 - 0.72 * max(0, s0 - 1.2) / 1.8), (1 - 0.72 * max(0, s1 - 1.2) / 1.8)
            fx = lambda s: 552 - 118 * s / 3.0
            prof = [(12, -1), (6, -8), (-chord, 1.5)]
            for (d0, h0), (d1, h1) in zip(prof, prof[1:]):
                P = [a + [d0 * k0, 0, h0 + z0 * k0], b + [d0 * k1, 0, h0 + z0 * k1], b + [d1 * k1, 0, h1 + z0 * k1], a + [d1 * k0, 0, h1 + z0 * k0]]
                y = lambda d: 676 + (12 - d) / 90.0 * 50 + lay * 6
                quad([np.array(p, float) for p in P], [U(fx(s0), y(d0) + s0 * 8), U(fx(s1), y(d0) + s1 * 8), U(fx(s1), y(d1) + s1 * 8), U(fx(s0), y(d1) + s0 * 8)],
                     [bones(s0), bones(s1), bones(s1), bones(s0)], np.array([0.35, 0, -0.94]) if d0 > 8 else np.array([-0.1, 0.05, -1.0]))
    for i in range(n):                # and its underside
        s0, s1 = 3.0 * i / n, 3.0 * (i + 1) / n; a, b = at(s0), at(s1)
        k0, k1 = (1 - 0.72 * max(0, s0 - 1.2) / 1.8), (1 - 0.72 * max(0, s1 - 1.2) / 1.8)
        P = [a + [12 * k0, 0, -1], b + [12 * k1, 0, -1], b + [-70 * k1, 0, 8], a + [-70 * k0, 0, 8]]
        quad(P, [U(500 - 40 * s0, 790), U(500 - 40 * s1, 790), U(480 - 40 * s1, 815), U(480 - 40 * s0, 815)], [bones(s0), bones(s1), bones(s1), bones(s0)], np.array([0, 0, 1.0]))
    return [two_sided(V, N, FC, UV, WT)]
