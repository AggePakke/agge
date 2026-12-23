# v79 (Agge 2026-12-21 19:49Z): the 15 passengers rebuilt.
#
# v78 carved each figure out of voxels and decimated the result. That is where
# the lumps, the hump, the stub arms and the odd edges kept coming from, so
# here every figure is laid out ring by ring instead, with the sizes read off
# the drawings (figures.py):
#   * one connected body: head, neck, torso, arms and legs share vertices, and
#     the shoulder is a real round cap modelled with the arm hanging down
#   * arm and hand length follow the drawn arm (at least 0.44 of the height)
#   * the back is a straight, slightly rounded line; hoods and collars are
#     their own pieces and never part of the back
#   * the texture is painted from front, side and back at once: eye, mouth and
#     chin are lined up between the drawings, broad colour fades over a wide
#     band and fine detail over a narrow one, so there is no visible switch
#   * hair, caps, hoods, ears, glasses, scarf, braids and backpack are
#     separate shells that sit on the skull or the shoulders
#
# Run: /opt/assetpipe/venv/bin/python build_cast.py <out_dir> [names]
import sys, os, math, json
import numpy as np
import bpy
from mathutils import Vector
from PIL import Image
from scipy import ndimage

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
from figures import F as FIG
import rig_anim

CAST = json.load(open(os.path.join(HERE, "..", "v78_cast", "cast.json")))
ATLAS = 1024
UNDEAD = []          # figures that get the clips of the undead (../v87_undead)
# The camper is built about a fifth larger than life (worktop 1.15 m, side door
# 2.42 m, sofa 0.80 m), so the figures are too: life-size heights looked small.
SCALE = 1.22
# Where the clean back line starts again under hair, a hood or a pack:
# (front row, side x).
BACK = {"goth": (200, 719), "beanie_kid": (680, 705), "asha": (150, 707), "nurse": (152, 713),
        "teen": (700, 727), "mechanic": (690, 722), "mira": (120, 722)}


def ss(t):
    t = np.clip(t, 0.0, 1.0)
    return t * t * (3 - 2 * t)


def se(phi, p):
    """Superellipse point: (sideways, forward) for an angle from the front."""
    s, c = np.sin(phi), np.cos(phi)
    return np.sign(s) * np.abs(s) ** (2 / p), np.sign(c) * np.abs(c) ** (2 / p)


class View:
    """One drawing: its mask, and its colour split into broad and fine parts.
    The dark outline is peeled off and the inside colour carried outwards."""
    def __init__(self, sheet, box):
        x0, y0, x1, y1 = box
        a = sheet[y0:y1, x0:x1].astype(np.float32)
        m = a[..., 3] > 128
        lab, n = ndimage.label(m)
        if n > 1:
            m = lab == 1 + np.argmax(ndimage.sum(m, lab, range(1, n + 1)))
        self.x0, self.y0, self.m = x0, y0, m
        core = ndimage.binary_erosion(m, iterations=2)
        ij = ndimage.distance_transform_edt(~core, return_distances=False, return_indices=True)
        rgb = a[..., :3][ij[0], ij[1]]
        self.low = np.stack([ndimage.gaussian_filter(rgb[..., k], 5) for k in range(3)], -1)
        self.high = rgb - self.low
        r = np.flatnonzero(m.any(1))
        self.top, self.bottom = r[0] + y0, r[-1] + y0

    def get(self, x, row):
        c = [np.asarray(row) - self.y0, np.asarray(x) - self.x0]
        f = lambda im: np.stack([ndimage.map_coordinates(im[..., k], c, order=1, mode="nearest") for k in range(3)], -1)
        return f(self.low), f(self.high)

    def run(self, row, x):
        """The unbroken stretch of figure on a row that holds column x."""
        r = int(np.clip(round(row) - self.y0, 0, self.m.shape[0] - 1))
        c = np.flatnonzero(self.m[r])
        if not len(c):
            return None
        g = np.split(c, np.flatnonzero(np.diff(c) > 2) + 1)
        q = min(g, key=lambda q: 0 if q[0] <= x - self.x0 <= q[-1] else min(abs(q - (x - self.x0))))
        return q[0] + self.x0, q[-1] + self.x0

    def span(self, row):
        r = int(np.clip(round(row) - self.y0, 0, self.m.shape[0] - 1))
        c = np.flatnonzero(self.m[r])
        return (c[0] + self.x0, c[-1] + self.x0) if len(c) else None


class Mesh:
    def __init__(self):
        self.v, self.w, self.f, self.uv, self.grids = [], [], [], [], []

    def add(self, p, w):
        self.v.append(p)
        self.w.append(w)
        return len(self.v) - 1


class Fig:
    def __init__(self, key):
        self.key, self.d, self.c = key, FIG[key], FIG[key].get("cast") or CAST[key]
        c = self.c
        sheet = np.array(Image.open(os.path.join(HERE, "..", "v78_cast", c["sheet"])))
        self.d = dict(self.d)
        self.F, self.S, self.B = (View(sheet, c[k]) for k in ("front", "side", "back"))
        self.H = float(self.F.bottom - self.F.top)
        self.px = c["height"] * SCALE / self.H
        self.cx = float(self.d["cx"])
        pr = [(self.F.top, self.S.top)] + list(self.d["pairs"]) + [(self.F.bottom, self.S.bottom)]
        self.fr, self.sr = np.array([p[0] for p in pr], float), np.array([p[1] for p in pr], float)
        # Body axis on the back drawing: the middle of the torso.
        q = self.B.run(self.to_back(c["armpit"] + 0.06 * self.H), self.back_mid())
        self.bcx = (q[0] + q[1]) / 2.0
        self.mesh = Mesh()
        self.shift = 0.0
        self.build()

    def back_mid(self):
        q = self.B.span(self.to_back(self.d["pairs"][0][0]))
        return (q[0] + q[1]) / 2.0

    def to_side(self, r):
        return np.interp(r, self.fr, self.sr)

    def to_front(self, r):
        return np.interp(r, self.sr, self.fr)

    def to_back(self, r):
        return self.B.top + (np.asarray(r, float) - self.F.top) * (self.B.bottom - self.B.top) / self.H

    # ------------------------------------------------------------ grids
    def grid(self, P, W, src, size, closed=False, ids=None, skip=(), tint=None, flip=False, mode="body", pole=None, patch=None):
        """A sheet of quads. P[r][c] = (x, side y, front row) in sheet pixels.
        src: dict of per-vertex arrays: xf (x from the middle in the front
        drawing), rf (row), ys (x in the side drawing), phi (degrees from the
        front, for the blend). ids re-uses vertices that already exist."""
        M = self.mesh
        P = np.asarray(P, float)
        R, C = P.shape[:2]
        idx = np.zeros((R, C), int)
        for r in range(R):
            for c in range(C):
                if ids is not None and ids[r][c] is not None:
                    idx[r, c] = ids[r][c]
                elif closed and c == C - 1:
                    idx[r, c] = idx[r, 0]
                elif pole is not None and r == pole and c > 0:
                    idx[r, c] = idx[r, 0]
                else:
                    idx[r, c] = M.add(tuple(P[r, c]), W(r, c))
        def along(ax):
            step = np.linalg.norm(np.diff(P, axis=ax), axis=2).mean(1 - ax)
            step = step / (step.sum() + 1e-9) * 0.75 + 0.25 / len(step)
            return np.append(0, np.cumsum(step)) / step.sum()
        vp, up_ = along(0), along(1)
        g = dict(vp=vp, up=up_, src={k: np.broadcast_to(np.asarray(v, float), (R, C)).copy() for k, v in src.items()},
                 tint=np.ones((R, C)) if tint is None else np.asarray(tint, float), size=size, mode=mode, patch=patch)
        gi = len(M.grids)
        M.grids.append(g)
        for r in range(R - 1):
            for c in range(C - 1):
                if (r, c) in skip:
                    continue
                q = [(r, c), (r, c + 1), (r + 1, c + 1), (r + 1, c)]
                if flip:
                    q = q[::-1]
                seen, out = set(), []
                for a in q:
                    if idx[a] not in seen:
                        seen.add(idx[a])
                        out.append(a)
                if len(out) >= 3:
                    M.f.append([idx[a] for a in out])
                    M.uv.append((gi, [(up_[a[1]], vp[a[0]]) for a in out]))
        return idx

    # ------------------------------------------------------------ measures
    def measure(self):
        d, c, H, F, S = self.d, self.c, self.H, self.F, self.S
        self.base = float(d["base"])
        self.armpit = float(c["armpit"]) + 1
        self.crotch = float(d.get("crotch", c["crotch"]))
        q = F.run(self.armpit + 5, self.cx)
        self.wt = (q[1] - q[0]) / 2.0 * 0.94            # torso half width at the armpit
        # The drawn arm, both sides averaged: top and bottom row per distance.
        dist = np.arange(int(self.wt * 0.4), int(0.6 * H))
        tops, bots = [], []
        for x in dist:
            t, b = [], []
            for sg in (-1, 1):
                col = int(round(self.cx + sg * x)) - F.x0
                if 0 <= col < F.m.shape[1]:
                    rr = np.flatnonzero(F.m[: int(self.armpit + 0.10 * H - F.y0), col])
                    if len(rr) > 2:
                        g = np.split(rr, np.flatnonzero(np.diff(rr) > 1) + 1)
                        g = max(g, key=len)
                        t.append(g[0] + F.y0); b.append(g[-1] + F.y0)
            tops.append(np.mean(t) if len(t) == 2 else np.nan)
            bots.append(np.mean(b) if len(b) == 2 else np.nan)
        ok = ~np.isnan(tops)
        self.adx, self.at, self.ab = dist[ok].astype(float), np.array(tops)[ok], np.array(bots)[ok]
        self.at, self.ab = ndimage.median_filter(self.at, 5), ndimage.median_filter(self.ab, 5)
        self.tip = self.adx.max()
        # Torso depth per row from the side drawing.
        rows = np.arange(int(self.base), int(F.bottom) + 1)
        lo, hi = [], []
        for r in rows:
            q = S.span(self.to_side(r))
            lo.append(q[0]); hi.append(q[1])
        self.trow = rows.astype(float)
        self.tlo = ndimage.gaussian_filter1d(np.array(lo, float), 0.008 * H)
        self.thi = ndimage.gaussian_filter1d(np.array(hi, float), 0.008 * H)
        if "front" in d:         # a hanging belt end is not part of the body
            self.thi = np.minimum(self.thi, np.interp(self.trow, [q[0] for q in d["front"]], [q[1] for q in d["front"]]))
        # Straight back: one easy curve from the nape to the shoulder blades.
        N, nb, nf = d["neck"]
        br, bx = BACK.get(self.key, (self.armpit + 0.05 * H, None))
        if bx is None:
            bx = np.interp(br, self.trow, self.tlo)
        hump = max(0.0, (nb - bx) - 0.026 * H)
        self.hump = 0.72 * hump                 # the body moves forward ...
        nb = nb - 0.28 * hump                   # ... and the nape a little back
        d["neck"] = (N, nb, nf)
        t0 = self.base - 0.03 * H
        t = np.clip((self.trow - t0) / (br - t0), 0, 1)
        curve = nb + (bx - nb) * (0.45 * np.sin(t * math.pi / 2) + 0.55 * t)
        self.tlo = np.where(self.trow < br, curve, self.tlo)
        if self.key == "teen":
            self.tlo = np.where(self.trow < 830, np.maximum(self.tlo, 727), self.tlo)
        if self.key == "goth":
            self.tlo = np.where(self.trow < 230, np.maximum(self.tlo, 717), self.tlo)
        at = lambda x: float(np.interp(x, self.adx, self.at))
        a1 = at(1.02 * self.wt)
        inner = float(np.clip(at(0.62 * self.wt), a1 - 0.040 * H, a1 - 0.012 * H))
        r2 = a1 + 0.016 * H
        r1 = min(inner + 0.006 * H, r2 - 0.014 * H)
        side0 = min(self.base, r1 - 0.014 * H)        # the neck opening sits higher at the sides and back
        self.side0, self.r1, self.r2_ = side0, r1, r2
        # The whole body moves forward under the head instead of a hump.
        self.shift = self.hump
        s_ = self.shift * ss((self.trow - self.base) / (0.05 * H))
        f_ = 0.45 * np.sin(t * math.pi / 2) + 0.55 * t
        self.wlo = np.where(self.trow < br, nb + (bx + self.shift - nb) * f_, self.tlo + s_)

    def lohi(self, r):
        s = self.shift * ss((r - self.base) / (0.05 * self.H))
        return np.interp(r, self.trow, self.wlo), np.interp(r, self.trow, self.thi) + s, s

    # ------------------------------------------------------------ head
    HPHI = np.radians([0, 15, 31, 49, 68, 90, 114, 146, 180, 214, 246, 270, 292, 311, 329, 345, 360])

    def skull(self, r):
        """(half width, back, face line without nose, nose line) at a row."""
        d = self.d
        pr = [(float(self.to_front(a)), x) for a, x in d["prof"]]
        crown, top = float(d["crown"]), d["W"][0]
        eye = d["pairs"][0][0]
        wr, wv = [a for a, _ in d["W"]], [b for _, b in d["W"]]
        w = np.interp(r, wr, wv)
        nb, nf = d["neck"][1:]
        f = np.interp(r, [a for a, _ in pr], [b for _, b in pr])
        mid = 0.5 * (d["back"] + pr[2][1])
        b = d["back"]
        chin = d["pairs"][2][0]
        p = d.get("boxy", 2.3)
        def dome(edge):
            t = np.clip((edge - r) / max(edge - crown, 1), 0, 1)
            return (1 - t ** p) ** (1 / p)
        w *= dome(d.get("dome", max(wr[0], crown + 0.45 * (eye - crown))))
        if r < pr[0][0]:
            f = mid + (f - mid) * dome(pr[0][0])
        b = mid + (b - mid) * dome(crown + 0.75 * (eye - crown))
        if "backs" in d:         # a costume head is round at the back too
            b = np.interp(r, [a for a, _ in d["backs"]], [x for _, x in d["backs"]])
        else:
            b += (nb - b) * ss((r - eye) / (chin - eye))
        n0, n1, nx, n2 = d["nose"]
        n0, n1, n2 = (float(self.to_front(v)) for v in (n0, n1, n2))
        g = lambda q: np.interp(q, [a for a, _ in pr], [b_ for _, b_ in pr])
        nose = f if r <= n0 or r >= n2 else np.interp(r, [n0, n1, n2], [g(n0), nx, g(n2)])
        return w, b, f, max(nose, f)

    def head(self):
        d, H = self.d, self.H
        chin, eye, mouth = d["pairs"][2][0], d["pairs"][0][0], d["pairs"][1][0]
        crown = float(d["crown"])
        n0, n1, _, n2 = d["nose"]
        n0, n1, n2 = (float(self.to_front(v)) for v in (n0, n1, n2))
        fh = eye - crown
        rows = [crown, crown + .035 * fh, crown + .13 * fh, crown + .30 * fh, crown + .52 * fh, crown + .78 * fh,
                n0, 0.5 * (n0 + n1), n1, max(n2, n1 + 1.5), mouth, 0.55 * mouth + 0.45 * chin, chin - .10 * (chin - mouth), chin]
        N, nb, nf = d["neck"]
        P, xf, rf, ys, ph = [], [], [], [], []
        rise = d.get("rise", 0.42) * (chin - eye)
        cen = 0.5 * (d["back"] + d["prof"][2][1])
        for i, r in enumerate(rows):
            line, a, b, c_, e = [], [], [], [], []
            for phi in self.HPHI:
                deg = abs((math.degrees(phi) + 180) % 360 - 180)
                # the jaw line climbs from the chin to the ear
                low = ss((r - n2) / (chin - n2))
                rr = r - rise * low * ss((deg - 18) / 72.0)
                w, bk, f, nose = self.skull(rr)
                wj = self.skull(r)[0]
                w = wj + (w - wj) * ss((deg - 25) / 60.0)
                w = w + (max(w, N * 1.06) - w) * ss((deg - 55) / 45.0) * ss((r - eye) / (0.4 * (chin - eye)))   # a thick neck, not a wide crown
                fr = self.skull(r)[2]
                sx, cy = se(phi, d.get("boxy", 2.35))
                yc = cen
                y = yc + ((fr - yc) if cy > 0 else (yc - bk)) * cy
                if deg < 1:
                    y = self.skull(r)[3]
                elif deg < 16:       # the side of the nose
                    y += 0.22 * (self.skull(r)[3] - fr)
                elif deg < 32 and abs(r - n0) < 0.5:
                    y -= 0.012 * H * 0.5     # eye sockets
                x = w * sx
                if i == 0:
                    x, y = 0.0, cen + (0.25 * (fr - cen))
                line.append((x, y, rr)); a.append(x); b.append(rr); c_.append(y); e.append(deg)
            P.append(line); xf.append(a); rf.append(b); ys.append(c_); ph.append(e)
        # Neck: top ring tucked under the jaw, a middle ring, the collar line.
        for k, (rn, wn) in enumerate([(chin - 0.004 * H, 0.97), (0.5 * (chin + self.base), 0.97), (self.base, 1.10)]):
            line, a, b, c_, e = [], [], [], [], []
            for phi in self.HPHI:
                deg = abs((math.degrees(phi) + 180) % 360 - 180)
                sx, cy = se(phi, 2.1)
                rr = rn - (rise * 0.8 * ss((deg - 18) / 72.0) if k == 0 else 0)
                if k == 2: rr = self.base + (self.side0 - self.base) * ss((deg - 30) / 55.0)
                if k == 1: rr = 0.5 * (P[-1][len(line)][2] + self.base + (self.side0 - self.base) * ss((deg - 30) / 55.0))
                yy = 0.5 * (nb + nf) + 0.5 * (nf - nb) * cy * (1.0 if k < 2 else 1.05)
                line.append((N * wn * sx, yy, rr)); a.append(N * wn * sx * 0.94); c_.append(yy); e.append(deg)
                b.append(max(rr, chin + 0.35 * (self.base - chin)) if deg < 40 else rr)
            P.append(line); xf.append(a); rf.append(b); ys.append(c_); ph.append(e)
        nr = len(P)
        def W(r, c):
            if r <= nr - 4: return {"head": 1.0}
            if r == nr - 3: return {"head": 0.7, "neck": 0.3}
            if r == nr - 2: return {"neck": 0.8, "chest": 0.2}
            return {"neck": 0.15, "chest": 0.85}
        ys, rf = np.array(ys), np.array(rf)
        idx = self.grid(P, W, dict(xf=xf, rf=rf, ys=ys, phi=ph), (250, 170), closed=True, pole=0, mode="head", flip=True)
        self.neck_ring = idx[-1]

    # ------------------------------------------------------------ torso, arms, legs
    def halfw(self, r):
        """Torso half width on a row, legs and belt pouches kept out."""
        d, H = self.d, self.H
        q = self.F.run(r, self.cx)
        w = (q[1] - q[0]) / 2.0
        drawn = w
        end = d.get("coat")
        if end is not None and r > end - 0.025 * H:
            r = end - 0.025 * H
            q = self.F.run(r, self.cx); drawn = w = (q[1] - q[0]) / 2.0
        if end is None:
            hem = d.get("hem", self.armpit + 0.55 * (self.crotch - self.armpit))
            if r > hem:
                w = min(w, d["hip"])
            t = float(ss((r - (self.crotch - 0.09 * H)) / (0.05 * H)))
            w += (d["hip"] - w) * t
        else:
            w = min(w, 1.6 * self.wt)
        if r > self.armpit and (end or r <= hem):
            # The arms hang beside the body: a wide jacket flares half as much.
            w = min(w, self.wt + 0.50 * max(w - self.wt, 0))
        return w, drawn

    def torso(self):
        d, H, cx = self.d, self.H, self.cx
        base, ap, wt = self.base, self.armpit, self.wt
        at = lambda x: float(np.interp(x, self.adx, self.at))
        coat = d.get("coat")
        end = coat if coat else self.crotch - 1
        side0, r1, r2 = self.side0, self.r1, self.r2_
        span = ap - r2
        self.r2 = r2
        rows = [side0, r1, r2, r2 + .33 * span, r2 + .68 * span, ap]
        wid = [d["neck"][0] * 1.10, 0.62 * wt, 0.93 * wt, 0.985 * wt, wt, wt]
        hem = d.get("hem")
        if hem and not coat:
            rest = list(np.linspace(ap, hem, 5)[1:]) + [hem + 1.5] + list(np.linspace(hem, end, 3)[1:])
        else:
            rest = list(np.linspace(ap, end, 8)[1:])
        for i, r in enumerate(rest):
            w, _ = self.halfw(r if not (hem and abs(r - hem) < 0.1) else r - 3)
            if not coat and hem is None:
                w = min(w, wt * 1.08 + 4) if r < ap + 0.1 * H else w
            rows.append(r); wid.append(w)
        # iron out single-row jumps (a wrench, a rag) but keep a hem
        w_ = np.array(wid)
        if not hem:
            w_[6:-1] = 0.25 * w_[5:-2] + 0.5 * w_[6:-1] + 0.25 * w_[7:]
        phi = np.radians(np.arange(17) * 22.5)
        P, xf, rf, ys, ph = [], [], [], [], []
        self.tw = (np.array(rows), w_)
        for i, (r, w) in enumerate(zip(rows, w_)):
            lo, hi, s = self.lohi(min(r, coat - 0.025 * H) if coat else r)
            if hem and r > hem and r < hem + 3:
                pad = 0.012 * H
                lo, hi = lo + pad, hi - pad
            if i == 0:
                lo, hi = d["neck"][1], d["neck"][2]
            p = 2.1 if i == 0 else 2.35 if i < 3 else 2.5
            sx, cy = se(phi, p)
            mid, dep = 0.5 * (lo + hi), 0.5 * (hi - lo)
            drawn = self.halfw(r)[1] if i > 5 else w
            deg = np.abs((np.degrees(phi) + 180) % 360 - 180)
            low = np.maximum(0, base + 0.014 * H * i - r) * (1 - ss((deg - 30) / 55.0)) if i < 5 else 0 * sx
            # the shoulder line drops towards the arm
            drop = ((0.006 if i == 1 else 0.017) * H * np.abs(sx) ** 2) if i in (1, 2) else 0 * sx
            if i in (1, 2):         # and the slope is thinner than the chest
                k = 0.80 if i == 1 else 0.86
                back = 1 - (1 - k) * np.abs(sx) ** 1.0
                cy = cy * back
            y = mid + dep * cy
            P.append(np.stack([w * sx, y, r + drop + low], -1))
            xf.append(drawn * 0.97 * sx); rf.append(r + low); ys.append(y - s); ph.append(deg)
        self.rows = rows
        self.hipr = (self.crotch - 0.03 * H) if not coat else self.F.top + 0.535 * H
        if coat: self.hipr = min(self.hipr, coat - 0.05 * H)
        hipr = self.hipr
        chest_r, spine_r = ap + 0.02 * H, 0.5 * (ap + hipr) + 0.02 * H
        P = np.array(P)
        # The chest swells in one even curve from the collar to the armpit
        # row, so no shelf or notch forms at the top of it.
        yn, yb = P[0, 0, 1], P[5, 0, 1]
        for i in range(1, 5):
            t = i / 5.0
            k = 1 - ss((ph[i] - 20) / 65.0)
            dy = yn + (yb - yn) * (0.45 * t + 0.55 * math.sin(t * math.pi / 2)) - P[i, 0, 1]
            dr = base + (rows[5] - base) * t - P[i, 0, 2]
            P[i, :, 1] += dy * k; P[i, :, 2] += dr * k
            rf[i] = rf[i] + dr * k; ys[i] = ys[i] + dy * k
        def bodyw(r):
            if r <= chest_r: return {"chest": 1.0}
            if r <= spine_r:
                t = float(ss((r - chest_r) / (spine_r - chest_r))); return {"chest": 1 - t, "spine": t}
            t = float(ss((r - spine_r) / (hipr - 0.02 * H - spine_r))); return {"spine": 1 - t, "hips": t}
        self.bodyw = bodyw
        wmax = w_[-1]
        def W(r, c):
            c16 = c % 16
            w = dict(bodyw(rows[r]))
            side = ".L" if c16 < 8 else ".R"
            k = c16 if c16 <= 8 else 16 - c16
            if 2 <= r <= 5 and 3 <= k <= 5:
                a = {2: .22, 3: .32, 4: .30, 5: .20}[r] * (1.0 if k == 4 or r in (3, 4) else .8)
                sh = {2: .30, 3: .25, 4: .15, 5: .05}[r]
                w = {"chest": 1 - a - sh, "shoulder" + side: sh, "upperarm" + side: a}
            elif r == 1 and 3 <= k <= 5:
                w = {"chest": .8, "shoulder" + side: .2}
            top = hipr - 0.01 * H
            if rows[r] > top:
                x = P[r, c][0] / wmax
                kk = (0.80 if coat else 0.5) * float(ss((rows[r] - top) / (max(end - top, 1))))
                l = float(ss(0.5 + x * 1.1))
                w = {"hips": 1 - kk, "thigh.L": kk * l, "thigh.R": kk * (1 - l)}
            return w
        skip = {(r, c) for r in (2, 3) for c in (3, 4, 11, 12)}
        ids = [[None] * 17 for _ in rows]
        idx = None
        # The neck ring is shared: the 16 head columns meet the 16 torso columns.
        ids[0] = [int(v) for v in self.neck_ring]
        idx = self.grid(P, W, dict(xf=xf, rf=rf, ys=ys, phi=ph), (250, 150), closed=True, ids=ids, skip=skip, mode="torso", flip=True)
        self.tidx, self.tP = idx, P
        if coat:
            lo, hi, s = self.lohi(end)
            q = P[-1].copy()
            m = np.array([0, 0.5 * (lo + hi)])
            q2 = q.copy(); q2[:, :2] = m + (q[:, :2] - m) * 0.90; q2[:, 2] -= 0.012 * H
            q3 = q.copy(); q3[:, :2] = m + (q[:, :2] - m) * 0.05; q3[:, 2] -= 0.02 * H
            R = len(rows) - 1
            self.grid([q, q2, q3], lambda r, c: W(R, c), dict(xf=xf[-1], rf=np.full(17, end - 2), ys=ys[-1], phi=ph[-1]),
                      (60, 8), closed=True, ids=[list(map(int, idx[-1])), [None] * 17, [None] * 17],
                      tint=np.array([[.75] * 17, [.55] * 17, [.45] * 17]), flip=True, mode="torso")
        self.end = end

    def arm(self, sg):
        d, H, wt = self.d, self.H, self.wt
        side = ".L" if sg > 0 else ".R"
        at = lambda x: float(np.interp(x, self.adx, self.at))
        ab = lambda x: float(np.interp(x, self.adx, self.ab))
        # drawn distances from the middle
        j = wt * 0.98
        hand = 0.105 * H
        wr = self.tip - hand
        # cuff: the biggest step in thickness between forearm and hand
        th = ndimage.gaussian_filter1d(self.ab - self.at, 1.0)
        zone = (self.adx > j + 0.55 * (self.tip - j)) & (self.adx < self.tip - 0.6 * hand)
        g = np.gradient(th)
        gi = np.flatnonzero(zone)[np.argmin(g[zone])]
        cuff = self.adx[gi] if g[gi] < -1.0 else None
        if cuff is not None and abs(cuff - wr) < 0.045 * H:
            wr = cuff + 0.006 * H
        Ld = wr - j
        def rad(x):          # puffy sleeves are tamed so the arms stay slim
            r = 0.5 * (ab(x) - at(x)); m = 0.040 * H
            return r if r < m else m + 0.45 * (r - m)
        r_up = rad(j + 0.30 * Ld)
        lim = r_up * 1.06
        elbow = 0.485
        fr = [0.17, 0.30, elbow - 0.07, elbow, elbow + 0.07, 0.72, 0.88]
        if cuff is not None and cuff < wr + 1 and (cuff - j) / Ld > 0.93:
            fr += [0.985, 1.0]
        elif cuff is not None:
            fc = (cuff - j) / Ld
            fr = [f for f in fr if abs(f - fc) > 0.05] + [fc - 0.012, fc + 0.02, 1.0]
        else:
            fr += [1.0]
        fr = sorted(fr)
        # Clear the body: hanging arm angle from the widest thing below.
        tr, tw = self.tw
        zj = self.r2 + 0.016 * H + r_up * 0.85
        xj = wt * 0.90
        # Fingertips reach the middle of the thigh, however short the legs are.
        crotch = self.crotch if not d.get("coat") else self.F.top + 0.565 * H
        reach = np.clip((crotch - self.F.top) / H + 0.05, 0.625, 0.67)
        L = self.F.top + reach * H - zj - hand                # shoulder to wrist
        self.arm_scale = L / Ld
        best = 4.0
        for th_ in np.arange(4.0, 24.0, 0.5):
            ok = True
            for f in np.linspace(0.35, 1.25, 12):
                r = zj + f * L * math.cos(math.radians(th_)); x = xj + r_up * 0.25 + f * L * math.sin(math.radians(th_))
                if r < self.end and r > self.armpit + 0.03 * H:
                    need = np.interp(r, tr, tw) * 0.97 + (rad(j + min(f, 0.99) * Ld) * 0.55 if f < 1 else 0.012 * H)
                    ok &= x > need
            best = th_
            if ok: break
        if self.d.get("pack"): best = max(best, 6.0)
        self.hang = 90 - best
        dn = math.radians(best)
        dirv = np.array([math.sin(dn), math.cos(dn)])          # (out, down)
        J = np.array([xj + r_up * 0.25, zj])
        lo, hi, s = self.lohi(0.5 * (self.r2 + self.armpit))
        lo2, hi2, _ = self.lohi(self.armpit)
        # The arm sits in the middle of the armhole.
        cols_ = [3, 4, 5]
        hy = np.array([[self.tP[r_, c_ if sg > 0 else 16 - c_][1] for c_ in cols_] for r_ in (2, 3, 4)])
        yc = 0.5 * (hy.max() + hy.min())
        yc = min(yc, lo2 + 0.125 * H)
        hdep = 0.5 * (hy.max() - hy.min())
        self.arm_y = yc
        alpha = np.radians(np.arange(11) * 36.0)
        P, xf, rf, ph, ws = [], [], [], [], []
        def ring(cen, dv, r, rdep, xd, u_s, w):
            u = np.array([dv[1], -dv[0]])       # outward/up, across the arm
            line = []
            for a in alpha:
                o = cen + u * r * math.cos(a)
                line.append((sg * o[0], yc + rdep * math.sin(a), o[1]))
            P.append(line)
            t = np.where(alpha <= math.pi, alpha / math.pi, (2 * math.pi - alpha) / math.pi)
            a_, b_ = at(xd), ab(xd)
            m = 0.07 * (b_ - a_)
            rf.append(a_ + m + (b_ - a_ - 2 * m) * t)
            xf.append(np.full(11, sg * xd))
            ph.append(np.where((alpha > 0.01) & (alpha < math.pi - 0.01), 0, np.where((alpha < 0.01) | (np.abs(alpha - math.pi) < 0.01) | (alpha > 6.27), 90, 180)))
            ws.append(w)
        # ring 0 is the hole in the torso
        cols = [4, 3, 3, 3, 3, 4, 5, 5, 5, 5, 4]
        rws = [2, 2, 3, 3, 4, 4, 4, 3, 3, 2, 2]
        cc = [c if sg > 0 else 16 - c for c in cols]
        hole = [int(self.tidx[r, c]) for r, c in zip(rws, cc)]
        P.append([self.tP[r, c] for r, c in zip(rws, cc)])
        a_, b_ = at(j), self.armpit
        x1 = j + 0.05 * Ld                       # stay inside the drawn sleeve
        rf.append(np.clip([self.tP[r, c][2] for r, c in zip(rws, cc)], at(x1) + 0.12 * (ab(x1) - at(x1)), at(x1) + 0.80 * (ab(x1) - at(x1)))); xf.append(np.array([self.tP[r, c][0] for r, c in zip(rws, cc)]) * 0.98)
        ph.append(np.array([90, 0, 0, 0, 0, 90, 180, 180, 180, 180, 90])); ws.append({})
        depth = max(r_up * 1.02, 0.5 * r_up + 0.5 * hdep)
        # The shoulder is a round cap: three rings turn from the slope of the
        # shoulder down along the arm.
        for tilt, rr_, cx_, cz_, x_, u_ in ((58, 0.84, -0.04, 0.40, .03, .60), (38, 0.95, -0.02, 0.50, .05, .80), (18, 1.0, 0.0, 0.62, .09, .95)):
            q = math.radians(max(tilt, best))
            ring(J + r_up * np.array([cx_, cz_]), np.array([math.sin(q), math.cos(q)]), r_up * rr_, depth * (0.94 if tilt == 62 else 1.0), j + x_ * Ld, 0,
                 {"upperarm" + side: u_, "shoulder" + side: 1 - u_})
        for f in fr:
            x = j + f * Ld
            r = min(rad(x), lim)
            if f == 1.0:
                r = min(max(rad(wr + 0.01 * H), 0.013 * H), 0.024 * H)
            k = f * L
            if f <= elbow:
                t = float(ss((f - (elbow - 0.09)) / 0.18)); w = {"upperarm" + side: 1 - t, "forearm" + side: t}
            elif f < 0.93:
                t = float(ss((f - (elbow - 0.09)) / 0.18)); w = {"upperarm" + side: 1 - t, "forearm" + side: t}
            else:
                w = {"forearm" + side: 1.0} if f < 1 else {"forearm" + side: .5, "hand" + side: .5}
            ring(J + dirv * k, dirv, r * (0.97 if f < 1 else 0.92), r * (1.0 if f < 1 else 1.12), min(x, wr), f, w)
        ids = [hole] + [[None] * 11 for _ in P[1:]]
        idx = self.grid(P, lambda r, c: ws[r], dict(xf=xf, rf=rf, ys=np.zeros((len(P), 11)), phi=ph), (76, 118), closed=True,
                        ids=ids, mode="arm", flip=sg < 0)
        W0 = J + dirv * L
        self.joints = getattr(self, "joints", {})
        self.joints[side] = (np.array([sg * J[0], yc, J[1]]), np.array([sg * (J + dirv * elbow * L)[0], yc, (J + dirv * elbow * L)[1]]),
                             np.array([sg * W0[0], yc, W0[1]]), np.array([sg * (W0 + dirv * hand)[0], yc, (W0 + dirv * hand)[1]]))
        self.hand(sg, W0, dirv, yc, idx[-1], hand, np.array(P[-1]))

    def hand(self, sg, W0, dv, yc, wrist, L, wp):
        """Palm, closed fingers with painted gaps, and a thumb: the back of the
        hand looks outward and the thumb points forward."""
        if self.key in UNDEAD and "paw" not in self.d:
            return self.claw(sg, W0, dv, yc, wrist, L, wp)
        H = self.H
        d_ = self.d
        side = ".L" if sg > 0 else ".R"
        alpha = np.radians(np.arange(11) * 36.0)
        big = d_["paw"] if "paw" in d_ else 1.12 if self.key in ("bodybuilder", "biker", "hunter", "trucker", "older_man") else 1.0
        prof = [(0.16, .0125, .0215, 0), (0.42, .0130, .0265, 0), (0.58, .0120, .0255, .001), (0.80, .0098, .0225, .005), (0.95, .0070, .0165, .010)]
        u = np.array([dv[1], -dv[0]])
        P = [wp]
        for f, th, wd, curl in prof:
            if "paw" in d_: th *= 1.45
            cen = W0 + dv * L * f - u * curl * H * 1.3
            P.append([(sg * (cen + u * th * H * big * math.copysign(abs(math.cos(a)) ** .75, math.cos(a)))[0],
                       yc + wd * H * big * math.copysign(abs(math.sin(a)) ** .85, math.sin(a)),
                       (cen + u * th * H * big * math.cos(a))[1]) for a in alpha])
        cen = W0 + dv * L - u * .013 * H * 1.3
        P.append([(sg * cen[0], yc, cen[1])] * 11)
        v = np.array([0.0] + [p[0] for p in prof] + [1.0])
        w = lambda r, c: {"forearm" + side: .5, "hand" + side: .5} if r == 0 else {"hand" + side: 1.0}
        self.grid(P, w, dict(xf=np.tile(np.degrees(alpha), (len(P), 1)), rf=np.tile(v[:, None], (1, 11)), ys=0, phi=0), (56, 44), closed=True,
                  ids=[list(map(int, wrist))] + [[None] * 11] * (len(P) - 1), pole=len(P) - 1, mode="hand", flip=sg < 0)
        T = []
        for f, fwd, rr in ((0.10, .012, .0095), (0.30, .0285, .0098), (0.46, .0365, .0085), (0.60, .0385, .0055)):
            c = W0 + dv * L * f - u * .006 * H
            T.append([(sg * (c + u * rr * H * big * math.cos(a))[0], yc + (fwd + rr * 0.9 * math.sin(a)) * H * big, (c + u * rr * H * math.cos(a))[1]) for a in np.radians(np.arange(7) * 60)])
        c = W0 + dv * L * 0.66 - u * .008 * H
        T.append([(sg * c[0], yc + .037 * H * big, c[1])] * 7)
        self.grid(T, lambda r, c: {"hand" + side: 1.0}, dict(xf=0, rf=np.tile(np.linspace(.2, .95, 5)[:, None], (1, 7)), ys=0, phi=0), (20, 20), closed=True,
                  pole=4, mode="thumb", flip=sg < 0)

    def claw(self, sg, W0, dv, yc, wrist, L, wp):
        """A hand with real fingers: a palm, four fingers and a thumb, each with
        two joints of its own. Bony, and a little too long."""
        H = self.H
        side = ".L" if sg > 0 else ".R"
        u = np.array([dv[1], -dv[0]])                   # the back of the hand
        def at(f, out, fwd):
            c = W0 + dv * L * f + u * out * H
            return np.array([sg * c[0], yc + fwd * H, c[1]])
        alpha = np.radians(np.arange(11) * 36.0)
        P = [wp]
        prof = [(0.14, .0115, .0190, 0), (0.34, .0125, .0245, 0), (0.50, .0105, .0262, 0), (0.56, .0070, .0240, 0)]
        for f, th, wd, _ in prof:
            P.append([at(f, th * math.copysign(abs(math.cos(a)) ** .75, math.cos(a)), wd * math.copysign(abs(math.sin(a)) ** .85, math.sin(a))) for a in alpha])
        P.append([at(0.58, 0, 0)] * 11)
        v = np.array([0.0] + [p[0] for p in prof] + [0.58])
        w = lambda r, c: {"forearm" + side: .5, "hand" + side: .5} if r == 0 else {"hand" + side: 1.0}
        self.grid(P, w, dict(xf=np.tile(np.degrees(alpha), (len(P), 1)), rf=np.tile(v[:, None], (1, 11)), ys=0, phi=0), (56, 30), closed=True,
                  ids=[list(map(int, wrist))] + [[None] * 11] * (len(P) - 1), pole=len(P) - 1, mode="palm", flip=sg < 0)
        beta = np.radians(np.arange(7) * 60.0)
        self.fingers = getattr(self, "fingers", {})
        # name: across the hand (front is the thumb's side), knuckle, length, thickness
        for name, y0, y1, k0, ln, rr in (("index", .0190, .0225, .53, .60, .0062), ("middle", .0064, .0075, .56, .68, .0064),
                                         ("ring", -.0064, -.0075, .55, .62, .0061), ("little", -.0186, -.0225, .50, .48, .0053)):
            T, ws = [], []
            a, b = name + "1" + side, name + "2" + side
            for q, rk, wt in ((-.12, .92, {a: 1.0}), (.10, 1.0, {a: 1.0}), (.40, .84, {a: .85, b: .15}), (.50, .98, {a: .5, b: .5}),
                              (.60, .82, {a: .15, b: .85}), (.86, .74, {b: 1.0}), (.97, .46, {b: 1.0})):
                f, y = k0 + ln * q, y0 + (y1 - y0) * max(q, 0)
                T.append([at(f, .001 + rr * rk * math.cos(t), y + rr * rk * math.sin(t)) for t in beta]); ws.append(wt)
            T.append([at(k0 + ln, 0, y1)] * 7); ws.append({b: 1.0})
            self.grid(T, lambda r, c: ws[r], dict(xf=np.tile(np.degrees(beta), (8, 1)), rf=np.tile(np.array([0, .1, .4, .5, .6, .86, .95, 1.0])[:, None], (1, 7)), ys=0, phi=0),
                      (20, 30), closed=True, pole=7, mode="finger", flip=sg < 0)
            self.fingers[name + side] = (at(k0, .001, y0), at(k0 + ln * .5, .001, .5 * (y0 + y1)), at(k0 + ln, 0, y1))
        way = [(0.06, -.003, .011), (0.20, -.006, .024), (0.42, -.008, .0355), (0.50, -.0085, .0385), (0.58, -.009, .0405), (0.74, -.010, .0425), (0.80, -.010, .043)]
        T, ws = [], []
        a, b = "thumb1" + side, "thumb2" + side
        for (f, o, y), rk, wt in zip(way, (.0085, .0092, .0070, .0076, .0066, .0056, .0036),
                                     ({"hand" + side: .5, a: .5}, {a: 1.0}, {a: .85, b: .15}, {a: .5, b: .5}, {a: .15, b: .85}, {b: 1.0}, {b: 1.0})):
            T.append([at(f - .10 * math.sin(t) * rk / .009, o + rk * math.cos(t), y + rk * .9 * math.sin(t)) for t in beta]); ws.append(wt)
        T.append([at(.84, -.010, .043)] * 7); ws.append({b: 1.0})
        self.grid(T, lambda r, c: ws[r], dict(xf=np.tile(np.degrees(beta), (8, 1)), rf=np.tile(np.array([0, .1, .4, .5, .6, .86, .95, 1.0])[:, None], (1, 7)), ys=0, phi=0),
                  (20, 30), closed=True, pole=7, mode="finger", flip=sg < 0)
        self.fingers["thumb" + side] = tuple(at(*way[i]) for i in (0, 3, 6))

    def leg(self, sg):
        d, H, F, S = self.d, self.H, self.F, self.S
        side = ".L" if sg > 0 else ".R"
        coat = d.get("coat")
        bottom = float(F.bottom)
        hip = d["hip"]
        first = (self.crotch + 0.022 * H) if not coat else coat - 0.075 * H
        ank = bottom - 0.078 * H
        self.ankle = ank
        knee = 0.5 * (self.hipr + ank) + 0.01 * H
        self.knee = knee
        rows = [first]
        if coat:
            rows += [coat - 0.03 * H, coat + 0.012 * H]
        cand = [knee - 0.10 * H, knee - 0.035 * H, knee, knee + 0.035 * H, 0.5 * (knee + ank), ank - 0.035 * H]
        rows += [r for r in cand if r > rows[-1] + 0.02 * H]
        # A trouser leg ends in a step where the boot or shoe begins.
        foot = [ank, bottom - 0.052 * H, bottom - 0.030 * H, bottom - 0.010 * H, bottom]
        psi = np.radians(np.append(np.linspace(-32, 212, 9), 270))
        psi = np.append(psi, psi[0] + 2 * math.pi)
        def drawn(r):
            r = max(r, (coat + 3) if coat else self.crotch + 4)
            q = F.run(r, self.cx + sg * (0.10 * H + 0.55 * (r - self.crotch) * 0.6))
            x0, x1 = q
            if x0 < self.cx < x1:        # still joined: take this half
                x0, x1 = (self.cx, x1) if sg > 0 else (x0, self.cx)
            return x0, x1
        cen = lambda r: 0.5 * sum(drawn(r))
        r_a, r_b = max(first, (coat or self.crotch) + 0.06 * H), ank
        cosv = 1.0 / math.hypot(1.0, (cen(r_b) - cen(r_a)) / (r_b - r_a))
        P, xf, rf, ys, ph, ws = [], [], [], [], [], []
        x_an = hip * 0.5 + 0.006 * H
        if not coat:
            cols = list(range(9)) if sg > 0 else [16 - c for c in range(9)]
            if not hasattr(self, "mid_v"):
                lo, hi, s = self.lohi(self.end)
                self.mid_p = (0.0, 0.5 * (lo + hi), self.crotch + 0.004 * H)
                self.mid_v = self.mesh.add(self.mid_p, {"hips": 1.0})
            loop = [int(self.tidx[-1, c]) for c in cols] + [self.mid_v]
            loop.append(loop[0])
            Pt = [self.tP[-1, c] for c in cols] + [np.array(self.mid_p)]
            Pt.append(Pt[0])
            P.append(Pt)
            a, b = drawn(self.crotch + 4)
            sp = np.sin(psi)
            xf.append(0.5 * (a + b) - self.cx + 0.5 * (b - a) * 0.9 * sg * sp); rf.append(np.full(11, self.crotch + 1.0))
            ys.append(np.array([p[1] for p in Pt]) - self.shift)
            ph.append(np.abs((np.degrees(psi) + 180) % 360 - 180)); ws.append({})
        fw = d.get("footw", 0.034 * H * (1.12 if d["hip"] / H > 0.15 else 1.0))
        for i, r in enumerate(rows + foot):
            a, b = drawn(r)
            hw = 0.5 * (b - a) * cosv
            lo, hi, s = self.lohi(r)
            t = np.clip((r - first) / (ank - first), 0, 1)
            if r < ank:
                if not coat or r > coat: hw = min(hw, hip * 0.515)
                else: hw = min(hw, hip * 0.46)
                xc = max(hip * 0.49 + (x_an - hip * 0.49) * t, hw - 0.004 * H * (1 - t))
                if coat and r < coat: lo, hi = lo + 0.03 * H, hi - 0.03 * H
                p = 2.25
                dep, mid = 0.5 * (hi - lo) * 0.97, 0.5 * (hi + lo)
                if coat and r < coat: dep = min(dep, 0.07 * H)
            else:
                k = foot.index(r)
                hw = [min(hw, fw * 1.12), fw * 1.0, fw * 1.05, fw * 1.12, fw * 1.10][k]
                xc = x_an + 0.004 * H
                mid, dep, p = 0.5 * (lo + hi), 0.5 * (hi - lo), 2.7
            sx, cy = se(psi, p)
            y = mid + dep * cy
            slant = float(ss((r - first) / (0.08 * H)) * (1 - ss((r - ank) / (0.045 * H))))
            sn = math.sqrt(1 - cosv ** 2) * slant
            off = 0.5 * (b - a) * 0.88 * cosv * sx
            P.append(np.stack([sg * (xc + hw * sx), y, np.full(11, r)], -1))
            xf.append(0.5 * (a + b) - self.cx + sg * off * (1 + (1 / cosv - 1) * (1 - slant) + (cosv - 1) * slant))
            rf.append(np.clip(r - off * sn, (coat + 3) if coat else 0, bottom - 1)); ys.append(y - s)
            ph.append(np.abs((np.degrees(psi) + 180) % 360 - 180))
            if r >= ank:
                w = {"shin" + side: .45, "foot" + side: .55} if r == ank else {"foot" + side: 1.0}
            else:
                t = float(ss((r - (knee - 0.055 * H)) / (0.11 * H)))
                w = {"thigh" + side: 1 - t, "shin" + side: t}
                if i == 0 and not coat: w = {"thigh" + side: .82, "hips": .18}
            ws.append(w)
        # sole
        q = P[-1]
        P.append(np.stack([np.full(11, q[:, 0].mean()), np.full(11, q[:, 1].mean()), np.full(11, bottom)], -1))
        for l in (xf, rf, ys, ph): l.append(l[-1])
        ws.append({"foot" + side: 1.0})
        n = len(P)
        ids = [[None] * 11 for _ in P]
        if not coat: ids[0] = loop
        tint = np.ones((n, 11)); tint[-1] = 0.3
        self.grid(P, lambda r, c: ws[r], dict(xf=xf, rf=rf, ys=ys, phi=ph), (124, 170), closed=True, ids=ids, mode="leg", flip=sg > 0,
                  pole=n - 1, tint=tint)
        a = rows.index(knee) if knee in rows else 0
        lo, hi, _ = self.lohi(ank); lk, hk, _ = self.lohi(knee); lt, ht, _ = self.lohi(self.hipr); lf, hf, _ = self.lohi(bottom - 4)
        self.legj = getattr(self, "legj", {})
        self.legj[side] = ((sg * hip * 0.5, 0.5 * (lt + ht), self.hipr), (sg * 0.5 * (hip * 0.5 + x_an), 0.5 * (lk + hk) + 0.01 * H, knee),
                           (sg * x_an, 0.5 * (lo + hi), ank), (sg * x_an, hf - 0.01 * H, bottom - 3))

    # ------------------------------------------------------------ shells
    def hold(self, rows, kind):
        """Outline of hair or hat per row; stops widening at the shoulders."""
        eye = self.d["pairs"][0][0]
        out, best = [], None
        for r in rows:
            if kind == "w":
                q = self.B.run(max(self.to_back(r), self.B.top + 1), self.hcx)
                v = (q[1] - q[0]) / 2.0
                if best is not None and r > eye and v > 1.12 * best: v = best * 0.98
                best = max(best or 0, v)
            else:
                q = self.S.span(max(self.to_side(r), self.S.top + 1))
                v = q[0] if kind == "b" else q[1]
                if kind == "b":
                    if best is not None and r > eye and v < best - 1.5: v = best
                    best = min(best if best is not None else 1e9, v)
            out.append(v)
        return ndimage.gaussian_filter1d(np.array(out, float), 1.2)

    def shell(self, s, name, bone="head", size=(170, 110), lining=False, push=1.6):
        d, H = self.d, self.H
        op = s.get("open") or [(1e4, 0, 0)]
        lowf, lows, lowb = s["low"]
        top = s["top"]
        pole = not isinstance(top, tuple)
        topf, tops, topb = (top,) * 3 if pole else top
        rr = np.arange(int(min(topf, tops, topb)), int(max(s["low"])) + 2)
        self.hcx = self.back_mid()
        hw, hb, hf = self.hold(rr, "w"), self.hold(rr, "b"), self.hold(rr, "f")
        if "hw" in s: hw = np.minimum(hw, s["hw"])
        if "hb" in s: hb = np.maximum(hb, s["hb"])
        if "hf" in s: hf = np.minimum(hf, s["hf"])
        if s["open"][0][1] == 0 if s.get("open") else False:
            hf = np.minimum(hf, op[0][2] + 1.5)
        if "tuck" in s:          # the lower back of long hair falls in to the neck
            hb = np.maximum(hb, s["tuck"][1] - 60 * (1 - ss((rr - s["tuck"][0] + 40) / 40.0)))
        if name == "hair" and s.get("nape"):   # short hair closes in on the neck
            hb = np.maximum(hb, d["neck"][1] - 5 - 60 * (1 - ss((rr - max(s["low"]) + 0.055 * H) / (0.055 * H))) ** 0.8 + 0)
        if name == "hair": self.hairback = float(hb[-1]) + 1
        o = np.array(op, float)
        T = np.radians([0, 20, 42, 66, 90, 114, 140, 160, 180])
        cols = [(1, t) for t in T] + [(-1, t) for t in T[:-1][::-1]]
        n = 9
        v = np.linspace(0, 1, n)
        if pole: v = np.array([0, .035, .11, .22, .36, .52, .68, .84, 1.0])
        eye = d["pairs"][0][0]
        if s.get("open") and pole:           # one row lies exactly where the opening starts
            q = (op[0][0] - topf) / (lowf - topf)
            v[1 + np.argmin(np.abs(v[1:-1] - q))] = q; v = np.sort(v)
        cen = 0.5 * (d["back"] + d["prof"][2][1])
        P = np.zeros((n, len(cols), 3)); xf = np.zeros((n, len(cols))); ph = np.zeros((n, len(cols)))
        for c, (sg, t) in enumerate(cols):
            deg = math.degrees(t)
            lo = np.interp(deg, [0, 90, 180], [lowf, lows, lowb]) + s.get("rag", 0) * math.sin(c * 2.4) * (0.4 + 0.6 * math.sin(c * 1.1) ** 2); to = np.interp(deg, [0, 90, 180], [topf, tops, topb])
            for i in range(n):
                r = to + (lo - to) * v[i]
                W, B, Ff = (np.interp(r, rr, a) for a in (hw, hb, hf))
                if s.get("half") and sg < 0:      # one side hangs down over the face
                    fw, sx_ = 0.0, Ff
                elif r >= o[0, 0]:
                    fw, sx_ = np.interp(r, o[:, 0], o[:, 1]), np.interp(r, o[:, 0], o[:, 2])
                else:
                    fw, sx_ = 0.0, Ff
                yc = min(cen, sx_ - 0.004 * H) if fw else cen
                p = 2.2
                S_, C_ = abs(math.sin(t)) ** (2 / p), abs(math.cos(t)) ** (2 / p)
                if deg <= 90:
                    x, y = fw + max(W - fw, 1.0) * S_, yc + (sx_ - yc) * C_
                else:
                    x, y = W * S_, yc + (B - yc) * C_
                if i == 0 and pole:
                    x, y = 0.0, 0.5 * (B + Ff)
                # never inside the skull
                w, bk, f, _ = self.skull(min(r, d["pairs"][2][0]))
                q = 2.35
                dy = (y - cen) / max((f - cen) if y > cen else (cen - bk), 1)
                k = (abs(x / max(w, 1)) ** q + abs(dy) ** q) ** (1 / q)
                lim = 1 + push / max(w, 6)
                if 0 < k < lim and not (i == 0 and pole) and r > d["crown"] + 0.30 * (eye - d["crown"]):
                    x, y = x * lim / k, cen + (y - cen) * lim / k
                if i == 0 and s.get("bald"):       # the fringe grows out of a bald head
                    k_ = 0.985 / max(k, 1e-6); x, y = x * k_, cen + (y - cen) * k_
                if "rag" in s and i >= n - 2:      # loose ends fall in towards the neck
                    k_ = 0.95 if i == n - 2 else 0.86; x, y = x * k_, cen + (y - cen) * (1 - (1 - k_) * .7)
                P[i, c] = (sg * x, y, r); xf[i, c] = sg * (x + (0.8 if fw else 0)); ph[i, c] = deg
        tint = np.ones((n, len(cols)))
        rf, ys = P[..., 2].copy(), P[..., 1].copy()
        # The free edges fold in towards the head, so the shell has a thickness.
        if s.get("open"):
            def fold(a, c, k):
                e = a[:, c].copy()
                if k: e[:, 0] *= 0.84; e[:, 1] -= 0.012 * H
                return e[:, None]
            P = np.concatenate([fold(P, 0, 1), P, fold(P, 0, 1) * np.array([-1, 1, 1])], 1)
            P2 = P[:, 1:2].copy(); P2[..., 0] *= -1
            if s.get("half"):
                P2 = P[:, -2:-1].copy(); P[:, -1:] = P2 - np.array([1.0, 0.012 * H, 0])
            P = np.concatenate([P[:, :-1], P2, P[:, -1:]], 1)
            ex = lambda a: np.concatenate([a[:, :1], a, a[:, :1], a[:, :1]], 1)
            sgn = np.ones(P.shape[1]); sgn[-2:] = -1
            xf = ex(xf) * sgn; ph, rf, ys = ex(ph), ex(rf), ex(ys)
            tint = ex(tint); tint[:, 0] = tint[:, -1] = 0.45
            closed = False
        else:
            cl = lambda a: np.concatenate([a, a[:, :1]], 1)
            P, xf, ph, rf, ys, tint = map(cl, (P, xf, ph, rf, ys, tint))
            closed = True
        P = np.concatenate([P, P[-1:]], 0)
        c0 = np.array([0, cen]); P[-1, :, :2] = c0 + (P[-1, :, :2] - c0) * (0.80 if not lining else 0.93); P[-1, :, 2] -= 0.004 * H
        if name == "hood":
            P[-2, :, 0] *= 0.86; P[-2, :, 1] = cen + (P[-2, :, 1] - cen) * 0.84
            for q in range(P.shape[1]):
                ang = math.atan2(P[-2, q, 0], P[-2, q, 1] - cen)
                P[-1, q] = self.body_at(0.95, ang) + self.out(ang, 0.012 * H)
        dbl = lambda a: np.concatenate([a, a[-1:]], 0)
        if "texmax" in s: rf = np.minimum(rf, s["texmax"])
        xf, ph, rf, ys, tint = map(dbl, (xf, ph, rf, ys, tint)); tint[-1] = 0.4 if name != "hood" else 0.85
        w = (lambda r, c: {bone: 1.0}) if name != "hood" else (lambda r, c: {"chest": 1.0} if r == n else {"head": 1.0} if P[r, c][2] < d["pairs"][2][0] else {"head": .6, "neck": .25, "chest": .15})
        self.grid(P, w, dict(xf=xf, rf=rf, ys=ys, phi=ph), size, closed=closed, pole=0 if pole else None, tint=tint, mode="shell", flip=True)
        if lining:
            Q = P[:-1].copy()
            c0 = np.array([0, cen]); Q[..., :2] = c0 + (Q[..., :2] - c0) * 0.94; Q[..., 2] += 1.2
            self.grid(Q, w, dict(xf=xf[:-1], rf=rf[:-1], ys=ys[:-1], phi=ph[:-1]), (24, 24), closed=closed, pole=0 if pole else None,
                      tint=np.full(Q.shape[:2], .22), mode="shell", flip=False)

    def brim(self, cap):
        tx, tr = cap["tip"]; rx, rr = cap["root"]
        H, hw, hf, low = self.H, cap["hw"], cap["hf"], cap["low"]
        cen = 0.5 * (self.d["back"] + self.d["prof"][2][1])
        a = np.radians(np.linspace(-78, 78, 9))
        tr, rr = float(self.to_front(tr)), float(self.to_front(rr))
        inner, outer, xo = [], [], []
        for t in a:
            s, c = se(t, 2.2)
            x0, y0 = hw * 0.99 * s, cen + (hf - 1.5 - cen) * abs(c)
            k = abs(math.sin(t))
            r0 = low[0] - 1.5 + (low[1] - low[0]) * k ** 2
            x1 = hw * 1.03 * s; y1 = y0 + (tx - hf) * abs(math.cos(t)) ** .65
            r1 = tr + (rr + 2.5 - tr) * k ** 1.6 + 1.0
            inner.append((x0, y0, r0)); outer.append((x1, y1, r1))
        inner, outer = np.array(inner), np.array(outer)
        midl = 0.5 * (inner + outer); midl[:, 2] -= 1.2
        th = np.array([0, 0, 0.008 * H])
        n = len(a)
        ys = np.array([np.linspace(rx + 4, rx + 8, n), np.linspace(0.5 * (rx + tx), 0.5 * (rx + tx) + 3, n), np.full(n, tx - 3.0)])
        rows = np.array([np.full(n, rr - 4.0), np.full(n, 0.5 * (rr + tr) - 1.0), np.full(n, tr - 0.5)])
        w = lambda r, c: {"head": 1.0}
        self.grid([inner, midl, outer], w, dict(xf=0, rf=rows, ys=ys, phi=90), (56, 14), mode="shell", flip=True)
        self.grid([outer, outer + th, midl + th, inner + th], w, dict(xf=0, rf=np.vstack([rows[2:], rows[2:], rows[1:2], rows[:1]]), ys=np.vstack([ys[2:], ys[2:], ys[1:2], ys[:1]]), phi=90),
                  (56, 10), mode="shell", tint=np.array([[.8] * n, [.5] * n, [.30] * n, [.22] * n]), flip=True)

    def ears(self):
        x0, x1, r0, r1, out = self.d["ear"]
        cx, cr = 0.5 * (x0 + x1), 0.5 * (r0 + r1)
        a = np.radians(np.arange(9) * 45.0)
        for sg in (-1, 1):
            def at(x, r, k):
                fr = float(self.to_front(r))
                w = self.skull(fr)[0]
                t = np.clip((x1 - x) / (x1 - x0), 0, 1)      # 0 at the front edge
                return (sg * (w * 0.97 + 0.5 + out * t ** .8 * k), x, fr)
            rim, src_x, src_r = [], [], []
            for t in a:
                ex, er = cx + 0.5 * (x1 - x0) * math.cos(t), cr - 0.5 * (r1 - r0) * math.sin(t)
                if self.d.get("pointed") and abs(t - math.radians(135)) < .01: ex, er = x0 + 1, r0 + 1
                rim.append(at(ex, er, 1.0)); src_x.append(ex); src_r.append(float(self.to_front(er)))
            mid = [at(cx + 1, cr, 0.62)] * 9
            fr = float(self.to_front(cr))
            back = [(sg * self.skull(fr)[0] * 0.92, 0.35 * x0 + 0.65 * x1, fr)] * 9
            w = lambda r, c: {"head": 1.0}
            self.grid([mid, rim], w, dict(xf=0, rf=[[fr] * 9, src_r], ys=[[cx] * 9, src_x], phi=90), (40, 14), closed=True, pole=0, mode="shell", flip=sg < 0)
            self.grid([rim, back], w, dict(xf=0, rf=[src_r, [fr] * 9], ys=[src_x, [cx] * 9], phi=90), (24, 8), closed=True, pole=1, mode="shell",
                      tint=np.array([[.9] * 9, [.6] * 9]), flip=sg < 0)

    def collar(self, c):
        """Collar, folded-down hood or scarf: a band round the neck that opens
        out over the shoulders. A hood has a middle row that bulges at the back."""
        H, sh = self.H, self.shift
        rings = [(c["top"], c["wt"], c["yt"], 0.35)]
        if "mid" in c: rings.append((c["mid"], c["wm"], c["ym"], 0.8))
        rings.append((c["bot"], c["wb"], c["yb"], 1.0))
        g = c["gap"]
        a = np.radians(np.linspace(g * 90, 360 - g * 90, 17))
        closed = g == 0
        P, xf, rf, ys, ph = [], [], [], [], []
        full = [rings[0]] + rings
        for i, (rw, w, y, k) in enumerate(full):
            sx, cy = se(a, 2.1)
            deg = np.abs((np.degrees(a) + 180) % 360 - 180)
            r = np.interp(deg, [0, 90, 180], rw)
            mid = 0.5 * (y[0] + y[1]); dep = 0.5 * (y[0] - y[1])
            yy = mid + dep * cy + sh * k
            x = w * sx
            if i == 0:
                N, nb, nf = self.d["neck"]
                x = (N + 0.5) * sx * 0.98; yy = 0.5 * (nb + nf) + 0.5 * (nf - nb) * cy; r = r + 0.012 * H
            P.append(np.stack([x, yy, r], -1)); xf.append(x); rf.append(r); ys.append(yy - sh * k); ph.append(deg)
        # Lay the rows on the body: the top stands at the neck, the bottom
        # touches the shoulders, a hood or scarf bulges in between.
        deg = np.abs((np.degrees(a) + 180) % 360 - 180)
        ringw = np.array(self.tw[1][:7]); ringr = np.array(self.rows[:7])
        fr_ = np.array([self.tP[i_, 0][2] for i_ in range(7)]); bk_ = np.array([self.tP[i_, 8][2] for i_ in range(7)])
        tf = np.interp(c["bot"][0], fr_, np.arange(7)); ts = np.interp(c["wb"], ringw[:3], np.arange(3)); tb = np.interp(c["bot"][2], bk_, np.arange(7))
        tb = max(tb, 0.7); ts = max(ts, 0.55); tf = max(tf, 0.6)
        t_end = np.interp(deg, [0, 90, 180], [tf, ts, tb])
        n_ = len(P)
        for i in range(1, n_):
            f = (i - 1) / (n_ - 2)
            for q in range(17):
                b_ = self.body_at(t_end[q] * f, a[q])
                if i == n_ - 1:
                    P[i][q] = b_ + self.out(a[q], 0.011 * H)
                elif i == 1:
                    lift = c.get("lift", 0.014) * H
                    k_ = float(ss((deg[q] - g * 60) / 60.0)) if g else 1.0
                    P[i][q] = b_ + self.out(a[q], (0.004 + 0.008 * k_) * H) - np.array([0, 0, lift * (0.15 + 0.85 * k_)])
                else:
                    P[i][q] = b_ + self.out(a[q], c.get("bulge", 0.026) * H * (1 + (c.get("back", 1.3) - 1) * ss((deg[q] - 80) / 80))) - np.array([0, 0, 0.012 * H])
        P[0] = np.array([self.body_at(0, q) + self.out(q, -0.004 * H) for q in a]) - np.array([0, 0, 0.004 * H])
        P.append(P[-1].copy())           # hem folded back to the body
        P[-1][:, 0] *= 0.94; P[-1][:, 1] = 0.5 * (P[-2][:, 1].max() + P[-2][:, 1].min()) + (P[-2][:, 1] - 0.5 * (P[-2][:, 1].max() + P[-2][:, 1].min())) * 0.90
        P[-1][:, 2] -= 0.002 * H
        for l in (xf, rf, ys, ph): l.append(l[-1])
        n = len(P)
        tint = np.ones((n, 17)); tint[0] = .45; tint[-1] = .4
        wf = [{"neck": .5, "chest": .5}, {"neck": .35, "chest": .65}] + [{"chest": 1.0}] * (n - 2)
        half = (180 - np.array(ph)) / 180          # 0 at the back, 1 at the front
        # cloth from the front drawing is mirrored, so the two ends match
        xs = 2 * half - 1 if c["tex"][0] == "F" else np.where(a > math.pi, -1, 1) * half
        self.grid(P, lambda r, c_: wf[r], dict(xf=xs, rf=np.tile(np.array([0, 0] + list(np.linspace(0, 1, n - 2)[1:]) + [1])[:n, None], (1, 17)), ys=0, phi=0), (110, 30), closed=closed, tint=tint, mode="patch", flip=True, patch=c["tex"])

    def body_at(self, t, ang):
        """A point on the torso: ring number t (0 = neck opening), angle."""
        i = min(int(t), len(self.rows) - 2); f = t - i
        c = (ang % (2 * math.pi)) / math.radians(22.5); j = int(c) % 16; g = c - int(c)
        T = self.tP
        return (1 - f) * ((1 - g) * T[i, j] + g * T[i, j + 1]) + f * ((1 - g) * T[i + 1, j] + g * T[i + 1, j + 1])

    def out(self, ang, k):
        return np.array([k * math.sin(ang), k * math.cos(ang), 0.0])

    def chest_at(self, x, r, back=False):
        wv = float(np.interp(r, *self.tw)); lo, hi, _ = self.lohi(r)
        c_ = max(1 - abs(x / wv) ** 2.4, 0.03) ** (1 / 2.4)
        m, dp = 0.5 * (lo + hi), 0.5 * (hi - lo)
        return m - dp * c_ if back else m + dp * c_

    def surface(self, x, r, back):
        """Depth of the body where a strand at (x, row) touches it."""
        if not hasattr(self, "_sf"):
            t, a = np.meshgrid(np.linspace(0, len(self.rows) - 1.01, 90), np.radians(np.linspace(0, 359, 120)), indexing="ij")
            self._sf = np.array([self.body_at(p, q) for p, q in zip(t.ravel(), a.ravel())]), np.cos(a.ravel()) < 0
        p, b = self._sf
        q = p[b == back]
        return float(q[np.argmin((q[:, 0] - x) ** 2 + (q[:, 2] - r) ** 2)][1])

    def ribbon(self, pts, view, thick, bone="chest", size=(20, 60), top_y=None):
        """A soft strand on the body: pts = [(x, row, half width)], view front
        or back; it rides on the chest or back line, never inside it."""
        H = self.H
        a = np.radians(np.arange(7) * 60.0)
        P, xf, rf = [], [], []
        back = view == "back"
        for i, (x, r, hw) in enumerate(pts):
            y0 = (min if back else max)(self.surface(x, r_, back) for r_ in (r - 3, r + 3))
            if not back and top_y is not None:      # a strand starts up at the hair
                t = float(ss((self.rows[1] + 0.01 * H - r) / (0.05 * H)))
                y0 += (min(y0, top_y) - y0) * t
            if back and r < self.base + 0.025 * H:
                t = float(ss((self.base + 0.025 * H - r) / (0.05 * H)))
                y0 += (min(y0, self.d["back"] + 6) - y0) * t
            sg = -1 if back else 1
            P.append([(x + hw * math.cos(t), y0 + sg * (thick * 0.25 + thick * math.sin(t) * 0.75), r) for t in a])
            xf.append([(x + hw * 0.86 * math.cos(t)) for t in a]); rf.append([r] * 7)
        for e, ins in ((0, 0), (-1, len(P) + 1)):
            m = np.mean(np.array(P[e])[:-1], 0)
            P.insert(ins if e == 0 else len(P), [tuple(m)] * 7); xf.insert(ins if e == 0 else len(xf), [m[0]] * 7); rf.insert(ins if e == 0 else len(rf), [m[2]] * 7)
        n = len(P)
        tint = np.ones((n, 7)); tint[:, 4:6] = .5
        self.grid(P, lambda r, c: {bone: 1.0}, dict(xf=xf, rf=rf, ys=0, phi=180 if back else 0), size, closed=True, mode="shell", tint=tint, flip=back)

    def box(self, x0, x1, y0, y1, r0, r1, w, size=(110, 90), p=5.0, taper=0.92, ymin=-1e9):
        """Backpack, tool pouch: a box with rounded corners."""
        a = np.radians([0, 40, 50, 90, 130, 140, 180, 220, 230, 270, 310, 320, 360])
        mx, my, hx, hy = 0.5 * (x0 + x1), 0.5 * (y0 + y1), 0.5 * abs(x1 - x0), 0.5 * (y1 - y0)
        P, xf, rf, ys, ph = [], [], [], [], []
        prof = [(0, .05), (.0, taper * .9), (.06, .99), (.5, 1.0), (.93, 1.0), (1.0, .9), (1.0, .05)]
        for v, k in prof:
            sx, cy = se(a, p)
            r = r0 + (r1 - r0) * v
            P.append(np.stack([mx + hx * k * sx, my + hy * k * cy, np.full(13, r)], -1))
            xf.append(mx + hx * .95 * sx); ys.append(np.maximum(my + hy * .95 * cy - self.shift, ymin)); rf.append(np.full(13, np.clip(r, r0 + 1.5, r1 - 1.5)))
            ph.append(np.abs((np.degrees(a) + 180) % 360 - 180))
        self.grid(P, w, dict(xf=xf, rf=rf, ys=ys, phi=ph), size, closed=True, mode="shell", flip=True)

    def plain(self, P, rgb, closed=False, bone="head", flip=False, tint=None):
        P = np.asarray(P, float)
        self.grid(P, lambda r, c: {bone: 1.0}, dict(xf=rgb[0], rf=rgb[1], ys=rgb[2], phi=0), (8, 8), closed=closed, mode="flat", flip=flip, tint=tint)

    def tube(self, A, B, r, rgb, n=5, bone="head"):
        """A thin round bar from A to B (x, side y, row)."""
        A, B = np.array(A, float), np.array(B, float)
        d = B - A; d /= np.linalg.norm(d)
        u = np.cross(d, [0.3, 0.5, 0.8]); u /= np.linalg.norm(u); v = np.cross(d, u)
        a = np.radians(np.arange(n + 1) * 360.0 / n)
        self.plain([[tuple(q + r * (math.cos(t) * u + math.sin(t) * v)) for t in a] for q in (A, B)], rgb, closed=True, bone=bone)

    def eyewear(self):
        d, H = self.d, self.H
        if "glasses" in d:
            g = d["glasses"]; r0, r1 = g["rows"]; y = g["y"]; col = g.get("col", (62, 36, 30))
            for x0, x1 in g["xs"]:
                x0, x1 = x0 - self.cx, x1 - self.cx
                sg = 1 if x0 + x1 > 0 else -1
                yo = lambda x: y - 9.0 * (abs(x) / 30.0) ** 2
                k = [(x0 + 2, r0), (x1 - 2, r0), (x1, r0 + 4), (x1 - 1, r1 - 3), (x1 - 4, r1), (x0 + 4, r1), (x0 + 1, r1 - 3), (x0, r0 + 4)]
                for i in range(8):
                    a, b = k[i], k[(i + 1) % 8]
                    self.tube((a[0], yo(a[0]), a[1]), (b[0], yo(b[0]), b[1]), g.get("thick", 1.15), col, 4)
                out = x1 if sg > 0 else x0
                w = self.skull(0.5 * (r0 + r1))[0] + 1.5
                self.tube((out, yo(out), r0 + 4), (sg * w, g["arm"] + 22, r0 + 5), 1.0, col, 4)
                self.tube((sg * w, g["arm"] + 22, r0 + 5), (sg * (w + 1), g["arm"], r0 + 8), 1.0, col, 4)
            self.tube((-5.5, y, r0 + 6), (5.5, y, r0 + 6), 1.2, col, 4)
        for key in ("shades", "goggles"):
            if key not in d: continue
            g = d[key]; R = g["r"]; gog = key == "goggles"
            a = np.radians(np.arange(9) * 45.0 + 22.5)
            tilt = 0.55 if gog else 0.75           # leaning back on the hair
            for sg in (-1, 1):
                c = np.array([sg * g["dx"], g["y"], g["row"]], float)
                def disc(k, fwd):
                    out = []
                    for t in a:
                        dx, dz = R * k * math.cos(t), R * k * (0.9 if gog else 0.72) * math.sin(t)
                        out.append((c[0] + dx, c[1] + fwd - abs(c[0] + dx) * 0.10 - (-dz) * -tilt * 0.6, c[2] + dz))
                    return out
                dep = 7.0 if gog else 2.0
                w = lambda r, c_: {"head": 1.0}
                srcx = np.array([[c[0] + R * k * math.cos(t) for t in a] for k in (1.0, 1.0, .0)])
                srcr = np.array([[c[2] + R * k * (0.95 if gog else .8) * math.sin(t) for t in a] for k in (1.0, 1.0, .0)])
                self.grid([disc(1.08, -dep), disc(1.0, 1.0), disc(0.0, 1.0)], w, dict(xf=srcx, rf=srcr, ys=0, phi=0), (30, 24), closed=True, pole=2,
                          mode="shell", tint=np.array([[.5] * 9, [1] * 9, [1] * 9]), flip=True)
                if not gog:
                    self.tube((sg * (g["dx"] + R), g["y"] - 3, g["row"] - 2), (sg * (g["dx"] + R + 3), g["y"] - 32, g["row"] + 27), 1.2, (24, 22, 24), 4)
            self.tube((-6, g["y"], g["row"]), (6, g["y"], g["row"]), 1.6, (60, 46, 30) if gog else (24, 22, 24), 4)

    def ball(self, c, rad, size, bone="head", view=0, p=2.0, tint=1.0):
        """A soft lump for a costume: centre and radii in (x, side y, row),
        its pole towards the front (view 0) or the back (view 180)."""
        a = np.radians(np.arange(13) * 30.0)
        sg = 1 if view == 0 else -1
        P, xf, rf, ys, ph, tn = [], [], [], [], [], []
        for t in np.radians([0, 26, 50, 72, 92, 118]):
            sx, cy = se(a, p)
            k = math.sin(t)
            P.append(np.stack([c[0] + rad[0] * k * sx, np.full(13, c[1] + sg * rad[1] * math.cos(t)), c[2] - rad[2] * k * cy], -1))
            q = min(k, 1.0) * 0.94
            xf.append(c[0] + rad[0] * q * sx); rf.append(c[2] - rad[2] * q * cy); ys.append(P[-1][:, 1] - sg)
            ph.append(np.where(np.abs(np.sin(a)) > .4, min(math.degrees(t), 66), 0) if view == 0 else np.full(13, 180.0)); tn.append(np.full(13, tint * (1.0 if math.degrees(t) < 100 else .7)))
        self.grid(P, lambda r, c_: {bone: 1.0}, dict(xf=xf, rf=rf, ys=ys, phi=ph), size, closed=True, pole=0, mode="shell", tint=np.array(tn), flip=sg < 0)

    def mascot(self):
        """Billy: a costume head with muzzle, nose, teeth, round ears, a
        button eye and a flat tail on a bone of its own."""
        m, H = self.d["mascot"], self.H
        for x, y, r, a, b, c in m["balls"]:
            self.ball((x, y, r), (a, b, c), (64, 56))
        for x, y, r, a, b, c in m["ears"]:      # front half and back half
            self.ball((x, y, r), (a, b, c), (44, 40)); self.ball((x, y + 1, r), (a, b, c), (44, 40), view=180)
        x0, x1, y0, y1, r0, r1 = m["teeth"]
        self.shift, keep = 0.0, self.shift
        self.box(x0, x1, y0, y1, r0, r1, lambda r, c: {"head": 1.0}, size=(50, 34), p=6.0, taper=1.0, ymin=y0 + 11)
        self.shift = keep
        t = m["tail"]
        self.T = View(np.array(Image.open(os.path.join(HERE, t["sheet"]))), (0, 0, 112, 200))
        rows = np.array([q[0] for q in t["w"]], float); hw = np.array([q[1] for q in t["w"]], float)
        a = np.radians(np.arange(13) * 30.0)
        k = (t["to"] - t["at"]) / rows[-1]
        P, xs, rs = [], [], []
        ln = [self.lohi(r)[0] for r in np.linspace(t["at"], self.crotch, 6)]
        root = self.lohi(t["at"])[0]
        for r, w in zip(rows, hw):
            f = r / rows[-1]
            row = t["at"] + r * k
            y = min(root + 5 - t["out"] * f ** 1.1, min(ln))  if f > .05 else root + 8
            th = t["thick"] * (1 - 0.45 * f) * min(1, w / 14.0)
            sx, cy = se(a, 2.3)
            P.append(np.stack([w * .92 * sx, y - th * cy, np.full(13, row)], -1))
            xs.append(-sx * w * .95 / 56.0); rs.append(np.full(13, (r + 1) / 200.0))
        self.tailj = (P[0][:, 1].mean(), t["at"]), (P[-1][:, 1].mean(), t["to"])
        P.append(np.tile(P[-1].mean(0), (13, 1))); P[-1][:, 2] += 1; xs.append(xs[-1] * 0); rs.append(rs[-1])
        n = len(P)
        self.grid(P, lambda r, c: {"tail": 1.0}, dict(xf=xs, rf=rs, ys=0, phi=0), (120, 90), closed=True, pole=n - 1, mode="patch", patch=("T", 0, 112, 0, 200), flip=False)

    def tails(self, t):
        """The skirts of an open tailcoat: a cloth that hangs from the waist
        round the back and both sides, open in front, with a torn hem."""
        H = self.H
        r0, r1 = t["rows"]; g = t["open"]
        a = np.radians(np.linspace(g, 360 - g, 21))
        deg = np.abs((np.degrees(a) + 180) % 360 - 180)
        tear = np.array([0, 5, 14, 3, 11, 0, 9, 2, 12, 5, -10, 6, 13, 1, 10, 0, 12, 4, 15, 5, 0], float)
        P, xf, rf, ys = [], [], [], []
        n = 8
        for i, f in enumerate(np.linspace(0, 1, n)):
            line = []
            r = r0 + (r1 - r0) * f
            q = min(r, self.end - 2)
            w = np.interp(q, *self.tw); lo, hi, s = self.lohi(q)
            w = max(w, self.d["hip"]) if f > .3 else w
            k = 1.03 + (t["flare"] - 1.0) * f
            sx, cy = se(a, 2.3)
            mid, dep = 0.5 * (lo + hi), 0.5 * (hi - lo)
            drop = (r1 - 0.20 * (r1 - r0) * (1 - ss((deg - 60) / 60.0)) - r0) * f     # shorter towards the front
            rr = r0 + drop + (tear * -0.8 if i == n - 1 else 0)
            x, y = w * k * sx, mid + dep * (1.05 + 0.32 * f) * cy
            P.append(np.stack([x, y - 0.5, rr], -1))
            xf.append(np.clip(x, -1e3, 1e3) * .97); rf.append(np.minimum(rr, r1 - 6)); ys.append(y - s)
        P = np.array(P); ph = np.tile(np.maximum(deg, 92), (n, 1))
        def W(r, c):
            f = r / (n - 1.0); sd = P[r, c][0] / (abs(P[..., 0]).max())
            k = 0.62 * float(ss(f * 1.3)); l = float(ss(0.5 + sd * 1.2))
            return {"hips": 1 - k, "thigh.L": k * l, "thigh.R": k * (1 - l)} if r else {"hips": .6, "spine": .4}
        self.grid(P, W, dict(xf=xf, rf=rf, ys=ys, phi=ph), (170, 100), mode="shell", flip=True)
        Q = P.copy(); m = P.mean(1, keepdims=True); Q[..., :2] = m[..., :2] + (P[..., :2] - m[..., :2]) * 0.97
        self.grid(Q, W, dict(xf=xf, rf=rf, ys=ys, phi=ph), (40, 24), mode="shell", tint=np.full((n, 21), .4), flip=False)

    # ------------------------------------------------------------ all of it
    def build(self):
        d, H = self.d, self.H
        self.measure()
        self.head()
        self.torso()
        for sg in (1, -1):
            self.arm(sg)
        for sg in (1, -1):
            self.leg(sg)
        if "ear" in d: self.ears()
        if "hair" in d: self.shell(d["hair"], "hair", size=(180, 110))
        if "cap" in d:
            self.shell(d["cap"], "cap", size=(130, 50), push=2.2)
            if "tip" in d["cap"]: self.brim(d["cap"])
        if "hood" in d: self.shell(d["hood"], "hood", size=(180, 100), lining=True, push=4.0)
        for c in d.get("collar", []): self.collar(c)
        self.eyewear()
        if "mascot" in d: self.mascot()
        if "bun" in d:
            y, r, R = d["bun"]
            a = np.radians(np.arange(11) * 36.0)
            P, xf, rf, ys, ph = [], [], [], [], []
            for t in np.radians([0, 35, 70, 105, 140, 180]):
                k = math.sin(t)
                P.append([(R * 1.05 * k * math.sin(q), y + 1 + R * k * math.cos(q), r - R * math.cos(t)) for q in a])
                xf.append([R * k * math.sin(q) for q in a]); rf.append([r - R * .95 * math.cos(t)] * 11); ys.append([y + 1 + R * .9 * k * math.cos(q) for q in a])
                ph.append([max(abs((math.degrees(q) + 180) % 360 - 180), 75) for q in a])
            self.grid(P, lambda r_, c: {"head": 1.0}, dict(xf=xf, rf=rf, ys=ys, phi=ph), (60, 34), closed=True, mode="shell", flip=True)
        if "drape" in d:            # long hair down the back
            r0, r1 = d["drape"]["rows"]; ws = d["drape"]["w"]
            n = 7; P, xf, rf, tint = [], [], [], []
            hb = d["back"] - 6
            for i, t in enumerate(np.linspace(0, 1, n)):
                r = r0 + (r1 - r0) * t
                w = np.interp(t, [0, .45, 1], ws)
                u = np.linspace(-1, 1, 9)
                y = np.array([min(self.chest_at(w * q * .85, max(r, self.rows[1]), True) - 0.012 * H * (1.25 - abs(q)) - 1, d["drape"].get("lim", 717) if t < .3 else 999) for q in u])
                k_ = 1 - float(ss(t / 0.32))     # starts inside the hair, then lies on the back
                y = y - 2.5 * (1 - u ** 2)
                y = y + (np.minimum(y, self.hairback + 12 + 26 * np.abs(u) ** 2.5) - y) * k_
                y = y + 16 * np.abs(u) ** 5          # the edges tuck in against the back
                rr = r + (3.0 * np.cos(np.arange(9) * 2.4) if i == n - 1 else 0)
                P.append(np.stack([w * u, y, np.full(9, r) + (rr - r)], -1)); xf.append(w * u * .95); rf.append(np.full(9, min(r, r1 - 4)))
            P = np.array(P); bw = lambda r, c: ({"head": .55, "chest": .45} if r == 0 else {"head": .15, "chest": .85} if r == 1 else {"chest": 1.0})
            self.grid(P, bw, dict(xf=xf, rf=rf, ys=0, phi=180), (90, 100), mode="shell", flip=False)
            Q = P.copy(); Q[..., 1] += 9.0
            self.grid(Q, bw, dict(xf=xf, rf=rf, ys=0, phi=180), (20, 20), mode="shell", tint=np.full((n, 9), .4), flip=True)
        for x, r0, r1, w in d.get("locks", []):
            self.ribbon([(x * .92, r0 - 6, w * .8), (x, r0 + 14, w), (x * 1.02, .5 * (r0 + r1), w * .9), (x, r1 - 14, w * .6), (x * .97, r1, w * .25)], "front", 3.0, top_y=d.get("lock_y", 740))
        if "tails" in d: self.tails(d["tails"])
        for x, r0, r1, w in d.get("strap", []):
            self.ribbon([(x, r0, w * .8), (x, r0 + 18, w), (x, .5 * (r0 + r1), w), (x + 1, r1 - 6, w), (x + 1, r1, w * .98)], "front", 3.2)
        if d.get("braids"):
            for view, x0, x1, r0, r1 in (d["braids"] if isinstance(d["braids"], list) else (("back", 2, 2, 590, 672), ("front", -30, -38, 606, 684))):
                pts = []
                for i, t in enumerate(np.linspace(0, 1, 9)):
                    wd = 10.5 * (1.0 if i % 2 else .80) * (1 - .25 * t)
                    if i == 7: wd = 4.5
                    if i == 8: wd = 5.5
                    pts.append((x0 + (x1 - x0) * t, r0 + (r1 - r0) * t, wd))
                self.ribbon(pts, view, 5.5, size=(26, 80), top_y=d.get("braid_y", 748))
        for b in d.get("boxes", []):
            x0, x1, r0, r1 = b["front"]
            hw = float(np.interp(r0, *self.tw)); lo, hi, s = self.lohi(r0)
            self.box(-hw * 1.12, -hw * .62, 0.5 * (lo + hi) - 9, hi - 1, r0 - 4, r1 - 6, lambda r, c: {"hips": .75, "thigh.R": .25}, size=(60, 36))
        if "pack" in d:
            r0, r1 = d["pack"]["rows"]; w = d["pack"]["w"]; y0, y1 = d["pack"]["y"]
            y1 = self.lohi(0.5 * (r0 + r1))[0] + 12
            self.box(-w, w, y1 - 50, y1, r0 + 6, r1 - 6, lambda r, c: {"chest": .85, "spine": .15}, p=4.0, size=(190, 100))
            self.box(-w * .82, w * .82, y1 - 56, y1 - 6, r0 + 4, r0 + 44, lambda r, c: {"chest": 1.0}, p=4.0, size=(120, 34))

    # ------------------------------------------------------------ painting
    def bake(self, path):
        gs = self.mesh.grids
        order = sorted(range(len(gs)), key=lambda i: -gs[i]["size"][1])
        def pack(k):
            x = y = sh = 0
            pos = {}
            for i in order:
                w, h = max(int(gs[i]["size"][0] * k), 5), max(int(gs[i]["size"][1] * k), 5)
                if x + w + 2 > ATLAS: x, y, sh = 0, y + sh + 2, 0
                pos[i] = (x + 1, y + 1, w, h); x += w + 2; sh = max(sh, h)
            return pos, y + sh + 2
        k = 1.9
        while True:
            pos, hh = pack(k)
            if hh <= ATLAS: break
            k *= 0.98
        self.texscale = k
        tex = np.zeros((ATLAS, ATLAS, 3), np.float32)
        rng = np.random.default_rng(7)
        skin = self.skin()
        for i, g in enumerate(gs):
            x, y, w, h = pos[i]
            R, C = g["tint"].shape
            vv, uu = np.meshgrid(np.interp(np.linspace(0, 1, h), g["vp"], np.arange(R)), np.interp(np.linspace(0, 1, w), g["up"], np.arange(C)), indexing="ij")
            up = lambda a: ndimage.map_coordinates(a, [vv, uu], order=1, mode="nearest")
            s = {k_: up(a) for k_, a in g["src"].items()}
            t = up(g["tint"])[..., None]
            if g["mode"] in ("hand", "thumb", "palm", "finger"):
                col = self.paint_hand(s, skin, g["mode"], rng)
            elif g["mode"] == "patch":
                v_, x0, x1, r0, r1 = g["patch"]
                l_, h_ = {"F": self.F, "B": self.B, "T": getattr(self, "T", None)}[v_].get(0.5 * (x0 + x1) + 0.5 * (x1 - x0) * s["xf"], r0 + (r1 - r0) * s["rf"])
                col = l_ + h_
            elif g["mode"] == "flat":
                col = np.stack([s["xf"], s["rf"], s["ys"]], -1)
            else:
                col = self.paint(s, g["mode"])
            col = np.clip(col * t, 0, 255)
            tex[y:y + h, x:x + w] = col
            tex[y - 1, x:x + w] = col[0]; tex[min(y + h, ATLAS - 1), x:x + w] = col[-1]
            tex[y - 1:y + h + 1, x - 1] = tex[y - 1:y + h + 1, x]; tex[y - 1:y + h + 1, min(x + w, ATLAS - 1)] = tex[y - 1:y + h + 1, x + w - 1]
        Image.fromarray(tex.astype(np.uint8)).save(path)
        self.pos = pos

    def paint(self, s, mode):
        phi, r = s["phi"], s["rf"]
        fl, fh = self.F.get(self.cx + s["xf"], r)
        bl, bh = self.B.get(self.bx(r) - s["xf"], self.to_back(r))
        sl, sh = self.S.get(s["ys"], self.to_side(r))
        if mode == "arm":
            wb = ss((phi - 60) / 60.0)[..., None]
            return (fl + fh) * (1 - wb) + (bl + bh) * wb
        a0, a1, b0, b1 = {"head": (50, 66, 116, 132), "torso": (56, 72, 108, 124), "leg": (50, 68, 112, 130), "shell": (46, 62, 118, 134)}[mode]
        if mode == "head":              # a boxy head keeps the front drawing longer: one eye, not two
            a0, a1 = a0 + self.d.get("reach", 0), a1 + self.d.get("reach", 0)
        def bands(wide):
            f = 1 - ss((phi - (a0 - wide)) / (a1 - a0 + 2 * wide))
            b = ss((phi - (b0 - wide)) / (b1 - b0 + 2 * wide))
            return f, np.clip(1 - f - b, 0, 1), b
        f1, s1, b1_ = bands(0); f2, s2, b2 = bands(14)
        if mode == "torso":
            # In the shoulder rows the side drawing shows the raised hand.
            k = 1 - ss((r - (self.armpit + 0.015 * self.H)) / (0.04 * self.H))
            f0 = 1 - ss((phi - 82) / 16.0)
            f1, s1, b1_ = f1 * (1 - k) + f0 * k, s1 * (1 - k), b1_ * (1 - k) + (1 - f0) * k
            f2, s2, b2 = f2 * (1 - k) + f0 * k, s2 * (1 - k), b2 * (1 - k) + (1 - f0) * k
        e = lambda a: a[..., None]
        return fl * e(f2) + sl * e(s2) + bl * e(b2) + fh * e(f1) + sh * e(s1) + bh * e(b1_)

    def bx(self, r):
        """Middle of the back drawing: the head's middle above, the torso's below."""
        t = ss((np.asarray(r) - self.d["pairs"][2][0]) / (0.05 * self.H))
        return self.back_mid() * (1 - t) + self.bcx * t

    def skin(self):
        """Skin colour of the hands, from both drawn hands."""
        px = []
        for sg in (-1, 1):
            xs = self.cx + sg * np.linspace(self.tip - 0.085 * self.H, self.tip - 0.03 * self.H, 24)
            for x in xs:
                a, b = np.interp(abs(x - self.cx), self.adx, self.at), np.interp(abs(x - self.cx), self.adx, self.ab)
                l, h = self.F.get(np.full(5, x), np.linspace(a + 2, b - 2, 5))
                px.append(l + h)
        return np.median(np.concatenate(px), 0)

    def paint_hand(self, s, skin, mode, rng):
        v = s["rf"]
        h, w = v.shape
        if "paw" in self.d:             # a costume paw keeps its drawn fur
            a = np.radians(s["xf"]) if mode == "hand" else np.zeros_like(v)
            x = self.tip - 0.105 * self.H * (1 - np.clip(v, .06, .92))
            t_, b_ = np.interp(x, self.adx, self.at), np.interp(x, self.adx, self.ab)
            lo, hi = self.F.get(self.cx + x, t_ + (b_ - t_) * (0.5 + 0.36 * np.sin(a)))
            return (lo + hi) * (1.0 - 0.18 * (np.cos(a) < 0))[..., None]
        n = ndimage.gaussian_filter(rng.normal(size=(h, w)), 0.7) * 0.10
        if mode in ("palm", "finger"):
            a = np.radians(s["xf"])
            outer = np.cos(a)
            k = 0.96 + 0.12 * outer + n * 1.3
            if mode == "palm":
                for q in (-0.62, -0.2, 0.2, 0.62):      # the tendons stand out on the back
                    k += 0.12 * np.exp(-((np.sin(a) - q) / 0.09) ** 2) * (outer > .2) * ss(v / 0.3)
                k -= 0.12 * np.exp(-((v - 0.52) / 0.05) ** 2) * (outer > 0)
                return skin * k[..., None]
            k -= 0.20 * np.exp(-((v - 0.50) / 0.05) ** 2) * (outer > 0) + 0.10 * np.exp(-((v - 0.10) / 0.06) ** 2)
            dirt = ss((v - 0.45) / 0.5)[..., None]      # the tips have gone dark
            col = skin * k[..., None] * (1 - dirt * np.array([.42, .52, .52]))
            nail = (v > .82) & (outer > .35)
            col[nail] = skin * 0.5 + np.array([44, 38, 26])
            col[nail & (v > .96)] *= 0.5
            return col
        if mode == "thumb":
            k = 1.02 + n - 0.10 * v
            k = np.where(v > .80, k * 1.10, k)
            return skin * k[..., None]
        a = np.radians(s["xf"])
        across, outer = np.sin(a), np.cos(a)            # across the hand, back of the hand
        k = 0.95 + 0.13 * outer + n - 0.05 * np.abs(across)
        fing = ss((v - 0.50) / 0.06)
        for q in (-0.50, 0.0, 0.50):
            k -= fing * 0.42 * np.exp(-((across - q) / 0.075) ** 2) * (np.abs(outer) > .18)
        k -= 0.13 * np.exp(-((v - 0.50) / 0.035) ** 2) * (outer > 0)          # knuckles
        k -= 0.10 * np.exp(-((v - 0.72) / 0.03) ** 2)
        k += 0.16 * ((v > .86) & (outer > .3))                                # nails
        return skin * k[..., None]

    # ------------------------------------------------------------ Blender
    def world(self, p):
        """Sheet pixels to metres: the face looks along -Y, feet on z = 0."""
        return ((p[0]) * self.px, -(p[1] - self.y0) * self.px, (self.F.bottom - p[2]) * self.px)

    def to_blender(self, tex):
        lo, hi, _ = self.lohi(self.F.bottom - 0.08 * self.H)
        self.y0 = 0.5 * (lo + hi)
        M = self.mesh
        me = bpy.data.meshes.new(self.key)
        me.from_pydata([self.world(p) for p in M.v], [], M.f)
        uvl = me.uv_layers.new(name="UV")
        for poly, (gi, uv) in zip(me.polygons, M.uv):
            x, y, w, h = self.pos[gi]
            for li, (u, v) in zip(poly.loop_indices, uv):
                uvl.data[li].uv = ((x + 0.5 + u * (w - 1)) / ATLAS, 1 - (y + 0.5 + v * (h - 1)) / ATLAS)
            poly.use_smooth = True
        ob = bpy.data.objects.new(self.key, me)
        bpy.context.collection.objects.link(ob)
        me.validate()
        for i, w in enumerate(M.w):
            for b, k in w.items():
                if k > 0.004:
                    (ob.vertex_groups.get(b) or ob.vertex_groups.new(name=b)).add([i], float(k), "REPLACE")
        ob.data.set_sharp_from_angle(angle=math.radians(62))
        mat = bpy.data.materials.new("Mat_" + self.key)
        mat.use_nodes = True
        b = mat.node_tree.nodes["Principled BSDF"]
        b.inputs["Roughness"].default_value = 1.0
        if "Specular IOR Level" in b.inputs: b.inputs["Specular IOR Level"].default_value = 0.0
        t = mat.node_tree.nodes.new("ShaderNodeTexImage")
        t.image = bpy.data.images.load(tex); t.interpolation = "Closest"
        mat.node_tree.links.new(t.outputs["Color"], b.inputs["Base Color"])
        mat.use_backface_culling = False      # collars and hoods are thin: seen from inside too
        me.materials.append(mat)
        return ob

    def rig(self):
        d, H = self.d, self.H
        V = lambda *p: Vector(self.world(p))
        arm = bpy.data.armatures.new("Rig_" + self.key)
        rig = bpy.data.objects.new("Rig_" + self.key, arm)
        bpy.context.collection.objects.link(rig)
        bpy.context.view_layer.objects.active = rig
        bpy.ops.object.mode_set(mode="EDIT")
        def bone(n, a, b, parent=None, con=False):
            e = arm.edit_bones.new(n); e.head, e.tail, e.roll = a, b, 0.0
            if parent: e.parent = arm.edit_bones[parent]; e.use_connect = con
        m = lambda r: 0.5 * sum(self.lohi(r)[:2])
        hp, ap = self.hipr, self.armpit
        sp = 0.5 * (ap + hp) + 0.02 * H
        chin = d["pairs"][2][0]
        nm = 0.5 * (d["neck"][1] + d["neck"][2])
        bone("root", Vector((0, 0, 0)), Vector((0, .25, 0)))
        bone("hips", V(0, m(hp), hp), V(0, m(hp), hp - 0.05 * H), "root")
        bone("spine", V(0, m(hp), hp - 0.05 * H), V(0, m(sp), sp - 0.04 * H), "hips", True)
        bone("chest", V(0, m(sp), sp - 0.04 * H), V(0, nm, self.base), "spine", True)
        bone("neck", V(0, nm, self.base), V(0, nm + 2, chin - 0.02 * H), "chest", True)
        bone("head", V(0, nm + 2, chin - 0.02 * H), V(0, nm + 2, self.F.top), "neck", True)
        for s, sg in ((".L", 1), (".R", -1)):
            J, E, Wr, T = self.joints[s]
            bone("shoulder" + s, V(sg * self.wt * .3, J[1], J[2] - 2), V(*J), "chest")
            bone("upperarm" + s, V(*J), V(*E), "shoulder" + s, True)
            bone("forearm" + s, V(*E), V(*Wr), "upperarm" + s, True)
            bone("hand" + s, V(*Wr), V(*T), "forearm" + s, True)
            for name in ("index", "middle", "ring", "little", "thumb"):
                if name + s not in getattr(self, "fingers", {}): continue
                p0, p1, p2 = self.fingers[name + s]
                bone(name + "1" + s, V(*p0), V(*p1), "hand" + s); bone(name + "2" + s, V(*p1), V(*p2), name + "1" + s, True)
            a, k, n, t = self.legj[s]
            bone("thigh" + s, V(*a), V(*k), "hips"); bone("shin" + s, V(*k), V(*n), "thigh" + s, True); bone("foot" + s, V(*n), V(*t), "shin" + s, True)
        if hasattr(self, "tailj"):
            (ya, ra), (yb, rb) = self.tailj
            bone("tail", V(0, ya, ra), V(0, yb, rb), "hips")
        bpy.ops.object.mode_set(mode="OBJECT")
        return rig


def main():
    out = sys.argv[1]
    os.makedirs(out, exist_ok=True)
    for key in sys.argv[2:] or list(FIG):
        bpy.ops.wm.read_factory_settings(use_empty=True)
        f = Fig(key)
        tex = os.path.join(out, "%s_atlas.png" % key)
        f.bake(tex)
        ob = f.to_blender(tex)
        rig = f.rig()
        ob.parent = rig
        ob.modifiers.new("Armature", "ARMATURE").object = rig
        chest = f.r2 + 0.085 * f.H
        front = max(f.lohi(r)[1] for r in np.linspace(chest - 0.03 * f.H, chest + 0.09 * f.H, 8))
        meet = Vector(f.world((0, front + 0.045 * f.H, chest)))
        rig_anim.animate(rig, f.hang, meet, hasattr(f, "tailj"), key in UNDEAD)
        rig_anim.export(rig, ob, os.path.join(out, "%s.glb" % key), key in UNDEAD)
        tip = f.joints[".L"][3][2]
        print("%-13s tris %d tex %.2f arm x%.2f hang %.0f body forward %.1f px, fingertips at %.2f, crotch %.2f of height" % (
            key, sum(len(p.vertices) - 2 for p in ob.data.polygons), f.texscale, f.arm_scale, f.hang, f.shift,
            (tip - f.F.top) / f.H, (f.crotch - f.F.top) / f.H), flush=True)


if __name__ == "__main__":
    main()
