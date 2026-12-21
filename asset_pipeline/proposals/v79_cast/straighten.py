"""Lenny and Billy were drawn with the legs spread wide. This redraws their
sheet with straight legs, so they can be measured like the other figures:
each leg is read along its own axis and laid out vertically. Billy's tail is
taken off (it is its own part). Run: python straighten.py -> sheets/*.png"""
import os, math
import numpy as np
from PIL import Image
from scipy import ndimage

HERE = os.path.dirname(os.path.abspath(__file__))
SRC = np.array(Image.open(os.path.join(HERE, "..", "v77_ps1", "tpose_lenny_billy.png")))


def sample(im, x, y):
    pre = im.astype(np.float32); a = pre[..., 3:4] / 255.0
    pre = np.concatenate([pre[..., :3] * a, pre[..., 3:4]], -1)
    o = np.stack([ndimage.map_coordinates(pre[..., k], [y, x], order=1, mode="constant") for k in range(4)], -1)
    o[..., :3] /= np.maximum(o[..., 3:4] / 255.0, 1e-3)
    return np.clip(o, 0, 255)


def legs(im, cx, crotch, hip, ankle, half, gap, foot_h, foot_dx):
    """im: one front or back view. hip = distance of the leg axis from cx at
    the crotch row, ankle = (distance, row)."""
    h, w = im.shape[:2]
    L = math.hypot(ankle[0] - hip, ankle[1] - crotch)
    th = math.atan2(ankle[0] - hip, ankle[1] - crotch)
    extra = int(round(L - (ankle[1] - crotch)))
    out = np.zeros((h + extra, w, 4), np.float32)
    out[: crotch] = im[: crotch]
    ys = np.arange(crotch, crotch + int(L))
    for sg in (-1, 1):
        u = np.arange(-half, half + 1)
        U, S = np.meshgrid(u, ys - crotch)
        t = np.clip(S / (0.95 * L), 0, 1); ang = th * (t * t * (3 - 2 * t))   # the cut turns from level to square
        ax = hip + S * math.sin(th); ay = crotch + S * math.cos(th)
        px = cx + sg * (ax + U * np.cos(ang)); py = ay - U * np.sin(ang)
        leg = sample(im, px, py)
        keep = (px - cx) * sg > 0.5
        leg[..., 3] *= keep
        c = hip + (gap - hip) * np.clip(S / (0.5 * L), 0, 1)                  # straight down, close together
        X = np.round(cx + sg * (c + U)).astype(int); Y = S + crotch
        ok = (leg[..., 3] > 100) & ((X - cx) * sg >= 1)
        out[Y[ok], X[ok]] = leg[ok]
        # the shoe keeps its own upright drawing
        y0 = ankle[1] - foot_h
        fx = np.arange(-75, 76); FX, FY = np.meshgrid(fx, np.arange(ankle[1] - 2, h))
        f = sample(im, (cx + sg * (ankle[0] + FX)).astype(float), FY.astype(float))
        X = np.round(cx + sg * (gap + foot_dx + FX)).astype(int); Y = FY + extra
        ok = (f[..., 3] > 100) & ((X - cx) * sg >= 2)
        out[Y[ok], X[ok]] = f[ok]
    return out, extra


def squeeze(im, cx, keys):
    """rows are squeezed sideways so the outline follows keys (row, half width);
    this takes away the flare that is left where the spread leg began"""
    r0, r1 = keys[0][0], keys[-1][0]; w = im.shape[1]; out = im.copy()
    for y in range(r0, r1 + 1):
        lim = np.interp(y, [k[0] for k in keys], [k[1] for k in keys])
        for sg in (-1, 1):
            xs = np.nonzero(im[y, :, 3] > 100)[0]; d = (xs - cx) * sg; d = d[(d > 0) & (d < 170)]
            if len(d) == 0 or d.max() <= lim: continue
            u = np.arange(1, 171); src = np.where(u <= lim, u * d.max() / lim, 9999)
            col = np.zeros((170, 4), np.float32); ok = src < 9000
            col[ok] = im[y, np.clip(np.round(cx + sg * src[ok]).astype(int), 0, w - 1)]
            X = cx + sg * u; g = (X >= 0) & (X < w); out[y, X[g]] = col[g]
    return out


def patch(im, cx, y0, y1, hw, shift):
    """what is left of the tail between the legs is covered with fur from the thigh"""
    for sg in (-1, 1):
        for y in range(y0, y1):
            for u in range(0, hw):
                im[y, cx + sg * u] = im[y, cx + sg * (2 * hw + shift - u)] if y < y1 - 28 else 0
    return im


def side(im, crotch, ank, extra):
    h, w = im.shape[:2]
    yo = np.arange(h + extra, dtype=float)
    ys = np.interp(yo, [0, crotch, ank + extra, h + extra], [0, crotch, ank, h])
    X, Y = np.meshgrid(np.arange(w, dtype=float), ys)
    return sample(im, X, Y)


def save(name, parts):
    H = max(p.shape[0] for p in parts); W = sum(p.shape[1] for p in parts)
    o = np.zeros((H, W, 4), np.uint8); x = 0; box = []
    for p in parts:
        q = np.clip(p, 0, 255).astype(np.uint8); q[..., 3] = np.where(q[..., 3] > 128, 255, 0); q[q[..., 3] == 0] = 0
        o[: p.shape[0], x: x + p.shape[1]] = q; box.append((x, 0, x + p.shape[1], p.shape[0])); x += p.shape[1]
    Image.fromarray(o).save(os.path.join(HERE, "sheets", name + ".png"))
    print(name, box)


def lenny():
    s = SRC[:480]
    f, e = legs(s[:, :600].copy(), 297, 272, 41, (184, 432), 40, 26, 0, 8)
    b, _ = legs(s[:, 900:].copy(), 337, 272, 41, (183, 432), 40, 26, 0, 8)
    k = [(256, 78), (275, 76), (330, 70), (400, 60)]
    f, b = squeeze(f, 297, k), squeeze(b, 337, k)
    save("lenny", [f, side(s[:, 600:900], 272, 432, e), b])


def billy():
    s = SRC[480:].copy()
    f = s[:, :600].copy(); sd = s[:, 600:900].copy(); b = s[:, 900:].copy()
    yy, xx = np.mgrid[0: f.shape[0], 0: 600]
    f[(yy > 348) & (np.abs(xx - 298) < np.minimum(47, (yy - 346) * 1.0))] = 0
    tail = b[308:508, 280:392].copy()
    ty, tx = np.mgrid[0:200, 0:112]
    Image.fromarray(tail).save(os.path.join(HERE, "sheets", "billy_tail.png"))
    # the back under the root of the tail repeats the cloth above it
    b[306:350, 285:390] = b[262:306, 285:390][::-1]
    yy, xx = np.mgrid[0: b.shape[0], 0: b.shape[1]]
    b[(yy >= 350) & (np.abs(xx - 337) < np.minimum(52, (yy - 348) * 1.0 + 1))] = 0
    yy, xx = np.mgrid[0: sd.shape[0], 0:300]
    sd[(yy > 292) & (yy < 478) & (xx < 103 - np.clip((330 - yy) * 0.25, 0, 10))] = 0
    f, e = legs(f, 298, 348, 62, (190, 474), 62, 44, 0, 6)
    b, _ = legs(b, 337, 348, 62, (190, 474), 62, 44, 0, 6)
    k = [(270, 100), (310, 104), (348, 104), (400, 97), (470, 88)]
    f, b = squeeze(f, 298, k), squeeze(b, 337, k)
    f, b = patch(f, 298, 340, 386, 26, 4), patch(b, 337, 340, 386, 30, 4)
    save("billy", [f, side(sd, 348, 474, e), b])


lenny(); billy()
