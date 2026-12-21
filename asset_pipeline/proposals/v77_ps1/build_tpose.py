# v77c (Agge 2026-12-21 14:31Z): Lenny and Billy from Codex's T-pose sheet
# (front, side and back view of each). The rigid PS1 parts of v77b made
# notches at the elbows and shoulders, and their side and back profiles were
# guessed. Here each body is ONE closed mesh:
#
#   1. Carve a voxel volume from the front and the side silhouette (the
#      visual hull). Every row is rounded with a superellipse so the torso,
#      head and legs get a real cross-section instead of a slab; the
#      outstretched arms are rounded per column instead.
#   2. Blur the volume a little, mesh it (marching cubes), and decimate the
#      result to a PS1 triangle budget. Flat shaded.
#   3. Each face takes its texture from the view it faces: front, side or
#      back (one atlas of the three drawings).
#   4. An armature fitted to the drawing, with smooth automatic weights, so
#      shoulders, elbows, hips and knees bend without gaps.
#   5. Actions from the T-pose rest: Idle (arms down, breathing), Wave,
#      WarmHands, Sit (and Billy's tail swings).
#
# Run: /opt/assetpipe/venv/bin/python build_tpose.py <out_dir> [names]
import sys, os, math
import bpy, bmesh
import numpy as np
from mathutils import Vector, Matrix, Quaternion
from PIL import Image
from skimage import measure, filters
from scipy import ndimage

HERE = os.path.dirname(os.path.abspath(__file__))
SHEET = os.path.join(HERE, "tpose_lenny_billy.png")
i0 = next(i for i, a in enumerate(sys.argv) if a.endswith("build_tpose.py"))
OUT = sys.argv[i0 + 1]
ONLY = sys.argv[i0 + 2:]
os.makedirs(OUT, exist_ok=True)

VOX = 2          # sheet pixels per voxel
TEX = 0.5        # atlas scale of the drawing
TRIS = 2200      # PS1 budget for the body

# Boxes on the sheet (x0, y0, x1, y1) and hand-read landmarks, in sheet pixels.
#  armpit: lowest row of the outstretched arms; torso: half width of the
#  torso at the armpit (columns further out are arm); crotch: the legs part;
#  arm_y: depth centre of the arm in the side view (the fist seen end-on).
CHARS = {
    "lenny": dict(front=(0, 0, 600, 480), side=(600, 0, 900, 480), back=(900, 0, 1536, 480),
                  height=1.84, armpit=146, torso=84, crotch=268, ankle=432, neck=97, arm_y=755,
                  # head and neck: chin row, skull half width, skull depth (the
                  # long hair behind and below is not geometry), neck size/centre
                  chin=82, head_w=29, head_d=70, neck_w=16, neck_d=18, neck_y=778, jaw=0.5,
                  foot_w=17, waist=212, arm_bake=66, head_merge=True, hand_len=30, torso_depth=1.12,
                  parts=[dict(name="hair", bone="head", rows=(14, 100), side_max=774)],
                  face_reach=1.2, arm_in=16, shoulder_in=0.13, thigh_c=0.70, hip_k=0.74, leg_splay=5, leg_k=1.12, hip_in=0.05, round_shoulders=8, no_lift=False, torso_weights=False,
                  shoulder=80, elbow=148, wrist=200),
    "billy": dict(front=(0, 480, 600, 1024), side=(600, 480, 900, 1024), back=(900, 480, 1536, 1024),
                  height=1.98, armpit=668, torso=86, crotch=830, ankle=955, neck=616, arm_y=746,
                  chin=616, head_w=99, head_d=200, neck_w=40, neck_d=34, neck_y=742, jaw=0.0,
                  foot_w=30, waist=775, arm_bake=64, head_guard=72, face_reach=2.0, thigh_c=0.75, leg_splay=4.5, no_lift=False, torso_weights=False,

                  shoulder=84, elbow=160, wrist=218,
                  # the tail hangs between the legs in the front view and behind
                  # them in the side view; it is carved as its own slab.
                  head_side=0.8, tail_front=(238, 838, 342, 1000), tail_side=(600, 780, 703, 1000), tail_top=790),
}


def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def keep_big(mask):
    lab = measure.label(mask, connectivity=2)
    if lab.max() == 0:
        return mask
    sizes = np.bincount(lab.ravel())
    sizes[0] = 0
    return lab == sizes.argmax()


def dilate(a, passes=12):
    a = a.astype(np.int32)
    for _ in range(passes):
        alpha = a[..., 3] > 0
        if alpha.all():
            break
        acc = np.zeros_like(a)
        cnt = np.zeros(alpha.shape, np.int32)
        for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            sh = np.roll(np.roll(a, dy, 0), dx, 1)
            sa = np.roll(np.roll(alpha, dy, 0), dx, 1)
            m = sa & ~alpha
            acc[m] += sh[m]
            cnt[m] += 1
        fill = cnt > 0
        a[fill] = acc[fill] // cnt[fill][:, None]
        a[fill, 3] = 255
    a[..., 3] = 255
    return a.astype(np.uint8)


class View:
    """One drawing on the sheet: its mask, its bottom row and its centre."""
    def __init__(self, sheet, box, centre_row=None):
        x0, y0, x1, y1 = box
        self.x0, self.y0 = x0, y0
        self.rgba = sheet[y0:y1, x0:x1].copy()
        self.mask = keep_big(self.rgba[..., 3] > 128)
        ys, xs = np.nonzero(self.mask)
        self.top, self.bottom = ys.min(), ys.max()
        self.left, self.right = xs.min(), xs.max()
        self.cx = 0.0

    def row_centre(self, row):
        xs = np.flatnonzero(self.mask[row - self.y0])
        return (xs.min() + xs.max()) / 2.0 + self.x0


def build_volume(key, c, sheet):
    F = View(sheet, c["front"])
    S = View(sheet, c["side"])
    Bk = View(sheet, c["back"])
    chest = (c["armpit"] + c["crotch"]) // 2
    F.cx = F.row_centre(chest)
    Bk.cx = Bk.row_centre(chest)
    S.cx = S.row_centre(chest)
    # Soften the outlines first: fuzzy fur and frayed cloth would otherwise
    # turn into saw teeth along the limbs.
    fm = filters.gaussian(F.mask.astype(np.float32), sigma=c.get("soft", 2.5)) > 0.5
    sm = filters.gaussian(S.mask.astype(np.float32), sigma=c.get("soft", 2.5)) > 0.5
    tail = None
    if "tail_front" in c:
        # Take the tail out of both drawings; it gets its own slab below.
        tx0, ty0, tx1, ty1 = c["tail_front"]
        ftail = np.zeros_like(fm)
        ftail[ty0 - F.y0:ty1 - F.y0, tx0 - F.x0:tx1 - F.x0] = fm[ty0 - F.y0:ty1 - F.y0, tx0 - F.x0:tx1 - F.x0]
        fm = fm & ~ftail
        sx0, sy0, sx1, sy1 = c["tail_side"]
        stail = np.zeros_like(sm)
        stail[sy0 - S.y0:sy1 - S.y0, sx0 - S.x0:sx1 - S.x0] = sm[sy0 - S.y0:sy1 - S.y0, sx0 - S.x0:sx1 - S.x0]
        sm = sm & ~stail
        tail = (ftail, stail)
    # Each leg's axis in the drawing (a straight line fitted to the middle
    # of the leg) and its true half width across that axis.
    legs = {}
    for sg in (-1, 1):
        rr, cc, ww = [], [], []
        for row in range(c["crotch"] + 6, c["ankle"] - 4):
            cols = np.flatnonzero(fm[row - F.y0])
            runs = [q for q in np.split(cols, np.flatnonzero(np.diff(cols) > 1) + 1) if len(q) > 3]
            if len(runs) < 2:
                continue
            q = runs[0] if sg < 0 else runs[-1]
            rr.append(row); cc.append((q.min() + q.max()) / 2.0 + F.x0 - F.cx); ww.append((q.max() - q.min()) / 2.0)
        rr, cc, ww = np.array(rr, float), np.array(cc), np.array(ww)
        m, q0 = np.polyfit(rr, cc, 1)
        cosp = 1.0 / math.sqrt(1.0 + m * m)
        hw = np.convolve(np.pad(ww * cosp, 6, mode="edge"), np.ones(13) / 13.0, "valid")
        legs[sg] = (m, q0, cosp, rr, hw)
    # Voxel grid: X across (front image x), Y depth (side image x, front of
    # the body = larger side x), Z rows (front image rows).
    fx = np.arange(F.left, F.right + 1, VOX)
    sy = np.arange(S.left, S.right + 1, VOX)
    rows = np.arange(F.top, F.bottom + 1, VOX)
    V = np.zeros((len(rows), len(fx), len(sy)), np.float32)
    X = (fx + F.x0 - F.cx)[:, None]           # sheet px from the centre line
    Y = (sy + S.x0)[None, :].astype(np.float64)
    arm_band = (c["neck"], c["armpit"])
    # Straight back: in a T-pose side drawing the shoulder and the hand that
    # points at the viewer bulge the rows between the neck and the chest
    # (a hump behind, a shelf in front). There the side outline may not
    # reach past the line from the upper chest to the neck.
    sh_top, sh_r = None, 0.0
    if c.get("shoulder_r"):
        # top of the shoulder where the torso side meets it (drawing row)
        tops = []
        for sg in (-1, 1):
            col = int(round(F.cx + sg * c["torso"] - F.x0))
            zz = np.flatnonzero(fm[:, col])
            if len(zz):
                tops.append(zz.min() + F.y0)
        if tops:
            sh_top = max(min(tops), c["neck"])
            sh_r = c["shoulder_r"] * (F.bottom - F.top)
    sb_ref = None
    if c.get("straight_back"):
        ref = c["armpit"] + int(c.get("back_ref", 0.06) * (F.bottom - F.top))
        ys_ref = np.flatnonzero(sm[S.bottom - (F.bottom - (ref - F.y0))])
        if len(ys_ref):
            sb_ref = (ref, ys_ref.min() + S.x0, ys_ref.max() + S.x0,
                      c["neck_y"] - c["neck_d"] * 1.15, c["neck_y"] + c["neck_d"] * 1.15)
    for k, r in enumerate(rows):
        sheet_row = r + F.y0
        if c["chin"] <= sheet_row < c["neck"]:
            # A real neck between the chin and the collar, so the head turns
            # on it (hair hanging past the chin is left out).
            inside = (X[:, :1] / c["neck_w"]) ** 2 + ((Y - c["neck_y"]) / c["neck_d"]) ** 2 <= 1.0
            V[k] = np.maximum(V[k], inside.astype(np.float32))
            continue
        if c["crotch"] <= sheet_row < c["ankle"]:
            continue          # the legs are carved as tubes below
        fr = fm[r]
        # Matching side row: same distance above the soles.
        srow = S.bottom - (F.bottom - r)
        if not (0 <= srow < sm.shape[0]):
            continue
        sr = sm[srow]
        ys = np.flatnonzero(sr)
        if len(ys) == 0:
            continue
        y0, y1 = ys.min() + S.x0, ys.max() + S.x0
        if sb_ref is not None and c["neck"] <= sheet_row < sb_ref[0]:
            t = (sheet_row - c["neck"]) / max(sb_ref[0] - c["neck"], 1)
            t = 1.0 - (1.0 - t) ** 2            # rounded over the top of the back
            y0 = max(y0, sb_ref[3] + (sb_ref[1] - sb_ref[3]) * t)
            y1 = min(y1, sb_ref[4] + (sb_ref[2] - sb_ref[4]) * t)
        head = sheet_row < c["chin"]
        jaw = 0.0
        if head:
            # The jaw narrows toward the chin so the head sits on the neck
            # instead of ending in a flat box.
            t = min(max((sheet_row - (c["chin"] - 26)) / 26.0, 0.0), 1.0)
            jaw = c.get("jaw", 0.5) * t ** 1.5
            y0 = max(y0, y1 - c["head_d"] * (1.0 - 0.8 * jaw))   # skull, not the hair behind it
        yc, b = (y0 + y1) / 2.0, max((y1 - y0) / 2.0, 1.0)
        if c["neck"] <= sheet_row < c["crotch"]:
            b *= c.get("torso_depth", 1.0)
        side_ok = sr[sy][None, :]
        front_ok = fr[fx]
        # Runs of the front row (torso, legs, head).
        cols = np.flatnonzero(front_ok)
        if len(cols) == 0:
            continue
        runs = np.split(cols, np.flatnonzero(np.diff(cols) > 1) + 1)
        if head and c.get("head_merge"):
            runs = [np.concatenate(runs)]       # long hair beside the face: one skull
        in_arm_band = arm_band[0] <= sheet_row <= arm_band[1]
        for run in runs:
            xs = X[run, 0]
            if in_arm_band:
                lim = c["torso"]
                if sh_top is not None and sheet_row < sh_top + sh_r:
                    # round the top corner of the shoulder (radius sh_r)
                    dz = sh_top + sh_r - sheet_row
                    lim = c["torso"] - sh_r + math.sqrt(max(sh_r * sh_r - dz * dz, 0.0))
                keep = np.abs(xs) <= lim
                run, xs = run[keep], xs[keep]
                if len(run) == 0:
                    continue
            a = max((xs.max() - xs.min()) / 2.0 + VOX * 0.5, 1.0)
            xc = (xs.max() + xs.min()) / 2.0
            if head and c.get("head_merge"):
                xc, a = 0.0, min(a, c["head_w"] * (1.0 - jaw))
                p = 2.1
                run = run[np.abs(xs) <= a + 1]
            elif head:
                p = 2.6                  # a costume head keeps its own outline (ears apart)
            if not head:
                p = 2.6 if sheet_row < c["crotch"] else 2.2
            if sheet_row >= c["ankle"] and "foot_w" in c:
                # The drawn boots splay outward with the spread legs: keep
                # a foot of real width, under its own leg.
                sg = 1 if xc > 0 else -1
                lx = legs[sg][0] * c["ankle"] + legs[sg][1]
                xc = 0.6 * lx + 0.4 * xc
                a = min(a, c["foot_w"])
                run = run[np.abs(X[run, 0] - xc) <= a + 1]
                if len(run) == 0:
                    continue
            inside = (np.abs((X[run] - xc) / a) ** p + np.abs((Y - yc) / b) ** p) <= 1.0
            V[k, run, :] = np.maximum(V[k, run, :], (inside & side_ok).astype(np.float32))
    # The legs: a round tube along each leg's own axis (the rows of a spread
    # leg are cut on the slant and would flatten it), from the hip to the
    # ankle. The feet below the ankle stay row by row.
    for sg in (-1, 1):
        m, q0, cosp, rr, hw = legs[sg]
        top = c["crotch"] - 14
        for k, r in enumerate(rows):
            sheet_row = r + F.y0
            if not (top <= sheet_row <= c["ankle"] + 2):
                continue
            srow = S.bottom - (F.bottom - r)
            ys = np.flatnonzero(sm[srow])
            if len(ys) == 0:
                continue
            yc = (ys.min() + ys.max()) / 2.0 + S.x0
            b = max((ys.max() - ys.min()) / 2.0, 2.0)
            w = np.interp(sheet_row, rr, hw)
            d = (X[:, 0] - (m * sheet_row + q0)) * cosp
            inside = (d[:, None] / w) ** 2 + ((Y - yc) / b) ** 2 <= 1.0
            if sheet_row < c["crotch"]:
                inside &= (X[:, :1] * sg) > -2       # each tube stays on its own side
            V[k] = np.maximum(V[k], inside.astype(np.float32))
    # The arms: every column beyond the torso gets a round cross-section from
    # the arm's height in the front view, centred at arm_y.
    prof = {}
    for j, x in enumerate(fx):
        if abs(X[j, 0]) <= c["torso"] - 4:
            continue
        col = fm[:, x]
        zs = np.flatnonzero(col[arm_band[0] - F.y0 - 30:arm_band[1] - F.y0 + 6]) + arm_band[0] - F.y0 - 30
        if len(zs) == 0:
            continue
        segs = np.split(zs, np.flatnonzero(np.diff(zs) > 1) + 1)
        seg = max(segs, key=len)
        prof[j] = ((seg.min() + seg.max()) / 2.0, (seg.max() - seg.min()) / 2.0)
    # Even out the arm's centre line and thickness along its length.
    js = sorted(prof)
    zc_s = np.array([prof[j][0] for j in js])
    h_s = np.array([prof[j][1] for j in js])
    k = np.ones(7) / 7.0
    zc_s = np.convolve(np.pad(zc_s, 3, mode="edge"), k, "valid")
    h_s = np.convolve(np.pad(h_s, 3, mode="edge"), k, "valid")
    arm_prof = (X[js, 0].astype(np.float64), zc_s, h_s)
    for n, j in enumerate(js):
        col = fm[:, fx[j]]
        zc, h = zc_s[n], max(h_s[n] + VOX * 0.5, 1.5)
        if abs(X[j, 0]) > c["wrist"] + c.get("hand_len", 999):
            continue                     # long thin drawn fingers: cut to a hand
        hand = abs(X[j, 0]) > c["wrist"]
        pw = 2.0
        if c.get("palm"):
            fh = F.bottom - F.top
            if not hand:
                h = max(h, c.get("arm_min", 0.017) * fh)     # no spindly forearms
                dy = h * 0.95
            else:
                # A hand: flat (thin across the palm, wide front to back once
                # it hangs), squarish, rounded off at the finger tips.
                u = (abs(X[j, 0]) - c["wrist"]) / max(c.get("hand_len", 30), 1)
                tip = math.sqrt(max(1.0 - max(u - 0.75, 0.0) / 0.25, 0.0) ** 2 * 0.5 + 0.5)
                h = c.get("palm_t", 0.014) * fh
                dy = c.get("palm_w", 0.021) * fh * tip
                pw = 3.0
        else:
            if hand:
                h = max(h, 7.5)              # a hand with some body to it
            dy = h * (0.85 if hand else 0.95)
        z0, z1 = zc - h, zc + h
        cap = -1e9
        if sh_top is not None and abs(X[j, 0]) < c["torso"] + 2 * sh_r:
            # the arm's inner end stays under the rounded shoulder, so it
            # leaves no stub standing up beside the neck once the arm hangs
            u = (abs(X[j, 0]) - (c["torso"] - sh_r)) / sh_r
            if u <= 1.0:
                cap = sh_top - F.y0 + sh_r * (1.0 - math.sqrt(max(1.0 - max(u, 0.0) ** 2, 0.0)))
            else:                         # and climbs back over the deltoid
                cap = sh_top - F.y0 + sh_r * smoothstep(2.0 - u)
        for k, r in enumerate(rows):
            if r < cap:
                continue
            if z0 - 2 <= r <= z1 + 2 and (col[r] or hand or c.get("palm")):
                inside = ((np.abs(Y[0] - c["arm_y"]) / dy) ** pw + (abs(r - zc) / h) ** pw) <= 1.0
                V[k, j, :] = np.maximum(V[k, j, :], inside.astype(np.float32))
    VT = None
    if tail is not None:
        VT = np.zeros_like(V)          # the tail is its own piece of mesh
        ftail, stail = tail
        tx0, ty0, tx1, ty1 = c["tail_front"]
        top_cols = np.flatnonzero(ftail[ty0 - F.y0 + 4])
        for k, r in enumerate(rows):
            srow = S.bottom - (F.bottom - r)
            ys = np.flatnonzero(stail[srow]) if 0 <= srow < stail.shape[0] else []
            if len(ys) == 0 or r + F.y0 < c["tail_top"]:
                continue
            yc = (ys.min() + ys.max()) / 2.0 + S.x0
            half = min((ys.max() - ys.min()) / 2.0, 5.0) + 1.0     # a flat paddle
            frow = ftail[r] if r + F.y0 >= ty0 else np.zeros_like(ftail[0])
            if r + F.y0 < ty0 + 4:
                frow = np.zeros_like(ftail[0])
                frow[top_cols] = True
            sel = frow[fx]
            inside = np.abs(Y[0] - yc) <= half
            VT[k, sel, :] = np.maximum(VT[k, sel, :], inside[None, :].astype(np.float32))
    # Accessories (hair and the like): their own closed pieces, carved from
    # where they show in the back and the side drawing, so the hair can hang
    # round the skull and the neck without turning the head into a block.
    parts = []
    for part in c.get("parts", []):
        r0, r1 = part["rows"]
        def pick(v):
            a = v.rgba[..., :3].astype(np.int32)
            rr_, gg, bb = a[..., 0], a[..., 1], a[..., 2]
            lum = (rr_ * 3 + gg * 6 + bb) / 10
            rule = part.get("rule")
            if rule == "light":                    # muzzle, teeth: pale parts
                m = v.mask & (lum > part.get("lum", 140))
            elif rule == "color":                  # a cap, a scarf, grey hair: near one colour
                ref = np.array(part["ref"])
                m = v.mask & (np.sqrt(((a - ref) ** 2).sum(-1)) < part.get("tol", 50))
            elif rule == "dark":                   # black hair
                m = v.mask & (lum < part.get("lum", 60))
            elif rule == "band":                   # everything in the rows (a beanie)
                m = v.mask.copy()
            else:                                  # hair: brown and darker
                m = v.mask & (rr_ > gg + 8) & (rr_ > bb + 25) & (lum < part.get("lum", 125))
            band = np.zeros_like(m)
            band[r0 - v.y0:r1 - v.y0] = True
            m &= band
            m = filters.gaussian(m.astype(np.float32), sigma=1.5) > 0.45
            return m
        front_src = part.get("source") == "front"
        bmask, smask = pick(F if front_src else Bk), pick(S)
        if "side_max" in part:
            smask[:, part["side_max"] - S.x0:] = False
        if "side_min" in part:
            smask[:, :part["side_min"] - S.x0] = False
        VP = np.zeros_like(V)
        if front_src:
            bcol = np.round(F.cx - F.x0 + X[:, 0]).astype(int)
        else:
            bcol = np.round(Bk.cx - Bk.x0 - X[:, 0]).astype(int)      # mirrored
        okc = (bcol >= 0) & (bcol < bmask.shape[1])
        # A piece never reaches past the torso's side: in a T-pose the arms
        # and hands share colours with hair or scarves and would otherwise
        # ride the head or chest bone as loose flaps.
        okc &= np.abs(X[:, 0]) <= part.get("x_max", c["torso"])
        for k, r in enumerate(rows):
            srow = S.bottom - (F.bottom - r)
            brow = r if front_src else Bk.bottom - (F.bottom - r)
            if not (0 <= srow < smask.shape[0] and 0 <= brow < bmask.shape[0]):
                continue
            bx = np.zeros(len(fx), bool)
            bx[okc] = bmask[brow, bcol[okc]]
            sy_ = smask[srow, sy]
            if bx.any() and sy_.any():
                cell = bx[:, None] & sy_[None, :]
                if part.get("bone") == "head" and c.get("face_clear") and "top_row" in c:
                    # Hair never covers the face: from the brow down to the
                    # chin, in front of the ears there is only the face (a
                    # hair shell there got the face painted on it twice).
                    brow = c["top_row"] + 0.38 * (c["chin"] - c["top_row"])
                    if brow <= r + F.y0 <= c["chin"]:
                        front = Y[0] > c["neck_y"] - 0.1 * c["head_d"]
                        mid = np.abs(X[:, 0]) < c["head_w"] * c.get("face_clear", 0.8)
                        cell &= ~(mid[:, None] & front[None, :])
                VP[k] = np.maximum(VP[k], cell.astype(np.float32))
            # On top of the skull the hair lies on it: no rim standing off.
            for lim, it in part.get("hug", []):
                if r < lim:
                    VP[k] *= ndimage.binary_dilation(V[k] > 0.5, iterations=it)
                    break
        lab, nl = ndimage.label(VP > 0.5)
        if nl > 1:
            # one piece: crumbs of the same colour elsewhere are dropped
            sz = ndimage.sum(VP > 0.5, lab, range(1, nl + 1))
            VP = VP * (lab == (np.argmax(sz) + 1))
        parts.append((part, VP))
    return (V, VT, parts), F, S, Bk, fx, sy, rows, arm_prof, legs


def make_atlas(F, S, Bk, path):
    parts = []
    for v in (F, S, Bk):
        a = v.rgba.copy()
        # Drop the anti-aliased (red-tinted) rim, then grow the colours out.
        a[..., 3] = np.where(v.mask, 255, 0)
        er = v.mask.copy()
        er[1:] &= v.mask[:-1]; er[:-1] &= v.mask[1:]; er[:, 1:] &= v.mask[:, :-1]; er[:, :-1] &= v.mask[:, 1:]
        a[..., 3] = np.where(er, 255, 0)
        a = dilate(a, 14)
        im = Image.fromarray(a).resize((int(a.shape[1] * TEX), int(a.shape[0] * TEX)), Image.BOX)
        parts.append(im)
    w = sum(p.width for p in parts)
    h = max(p.height for p in parts)
    atlas = Image.new("RGB", (w, h))
    offs = []
    x = 0
    for p in parts:
        atlas.paste(p.convert("RGB"), (x, 0))
        offs.append((x, p.width, p.height))
        x += p.width
    atlas.save(path)
    return offs, (w, h)


def mesh_from_volume(key, c, V, F, S, fx, sy, rows, tris=TRIS, smooth=True):
    V = filters.gaussian(np.pad(V, 2), sigma=1.4)
    verts, faces, _, _ = measure.marching_cubes(V, 0.5)
    verts -= 2.0
    px = c["height"] / float(F.bottom - F.top)       # metres per sheet px
    # verts: (row, col, depth) in voxel units -> sheet px -> metres
    r = F.top + verts[:, 0] * VOX
    x = F.left + verts[:, 1] * VOX + F.x0 - F.cx
    y = S.left + verts[:, 2] * VOX + S.x0 - S.cx
    co = np.stack([x * px, -y * px, (F.bottom - r) * px], 1)
    me = bpy.data.meshes.new("Body_" + key)
    me.from_pydata(co.tolist(), [], faces[:, ::-1].tolist())
    me.update()
    ob = bpy.data.objects.new("Body_" + key, me)
    bpy.context.collection.objects.link(ob)
    bpy.context.view_layer.objects.active = ob
    ob.select_set(True)
    bm = bmesh.new()
    bm.from_mesh(me)
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    for _ in range(c.get("mc_smooth", 0) if smooth else 0):
        # Iron out the voxel-row terraces (they light up as stripes across
        # faces and clothes) while keeping the volume.
        bmesh.ops.smooth_laplacian_vert(bm, verts=bm.verts, lambda_factor=0.6, lambda_border=0.0,
                                        use_x=True, use_y=True, use_z=True, preserve_volume=True)
    bm.to_mesh(me)
    bm.free()
    n0 = len(me.polygons)
    dec = ob.modifiers.new("dec", "DECIMATE")
    dec.ratio = min(1.0, tris / float(n0))
    dec.use_collapse_triangulate = True
    bpy.ops.object.modifier_apply(modifier="dec")
    print(key, "marching cubes tris", n0, "->", len(me.polygons))
    return ob, px


def uv_by_view(ob, c, F, S, Bk, px, offs, size, arm_prof):
    me = ob.data
    uvl = me.uv_layers.new(name="UVMap")
    W, H = size
    ax, azc, ah = arm_prof
    order = np.argsort(ax)
    ax, azc, ah = ax[order], azc[order], ah[order]

    def arm_at(xs):
        return np.interp(xs, ax, azc), np.interp(xs, ax, ah)

    def put(li, view, ix, iy):
        ox = offs[view][0]
        uvl.data[li].uv = ((ox + ix * TEX) / W, 1.0 - (iy * TEX) / H)

    for poly in me.polygons:
        # Arms: unwrap the sleeve round its axis, so the top and the underside
        # (which point up and down in the T-pose and hang outward later) take
        # the drawing's sleeve instead of a smeared edge row.
        cen = poly.center
        cx_s = cen.x / px
        if abs(cx_s) > c["torso"] + 2:
            zc, h = arm_at(cx_s)
            crow = F.bottom - cen.z / px
            if abs(crow - zc) <= h + 6:
                cdy = (-cen.y / px + S.cx) - c["arm_y"]
                front = cdy >= 0
                for li in poly.loop_indices:
                    co = me.vertices[me.loops[li].vertex_index].co
                    xs = co.x / px
                    zc, h = arm_at(xs)
                    dz = -((F.bottom - co.z / px) - zc)               # up is positive
                    dy = (-co.y / px + S.cx) - c["arm_y"]
                    t = math.atan2(dz, dy if front else -dy) / (math.pi / 2)
                    row = zc - h * max(-1.0, min(1.0, t))
                    if front:
                        put(li, 0, xs + F.cx - F.x0, row)
                    else:
                        put(li, 2, -xs + Bk.cx - Bk.x0, Bk.bottom - (F.bottom - row))
                continue
        n = poly.normal
        # The head turns to its side drawing sooner, so the profile (nose,
        # glasses, ear, teeth) reads from the side instead of the front's hair.
        head = (F.bottom - cen.z / px) + F.y0 < c["neck"]
        if abs(n.x) > abs(n.y) * (c.get("head_side", 1.15) if head else 1.15):
            view = 1
        else:
            view = 0 if n.y < 0 else 2
        ox, vw, vh = offs[view]
        for li in poly.loop_indices:
            co = me.vertices[me.loops[li].vertex_index].co
            row = F.bottom - co.z / px                 # front-view row (crop coords)
            if view == 0:
                ix = co.x / px + F.cx - F.x0
                iy = row
            elif view == 2:
                ix = -co.x / px + Bk.cx - Bk.x0
                iy = Bk.bottom - (F.bottom - row)
            else:
                ix = -co.y / px + S.cx - S.x0
                iy = S.bottom - (F.bottom - row)
            u = (ox + ix * TEX) / W
            v = 1.0 - (iy * TEX) / H
            uvl.data[li].uv = (u, v)
    for poly in me.polygons:
        poly.use_smooth = False


def view_images(F, S, Bk):
    """The three drawings, rim removed and colours grown outward, at TEX scale."""
    out = []
    for v in (F, S, Bk):
        a = v.rgba.copy()
        er = v.mask.copy()
        er[1:] &= v.mask[:-1]; er[:-1] &= v.mask[1:]; er[:, 1:] &= v.mask[:, :-1]; er[:, :-1] &= v.mask[:, 1:]
        a[..., 3] = np.where(er, 255, 0)
        a = dilate(a, 14)
        im = Image.fromarray(a).resize((int(a.shape[1] * TEX), int(a.shape[0] * TEX)), Image.BOX)
        out.append(np.asarray(im.convert("RGB")).astype(np.float32))
    return out


def bake_texture(ob, c, F, S, Bk, px, arm_prof, path, size=512):
    """Give the mesh its own UV layout and paint every texel from all three
    drawings, blended by which way the surface faces (smooth normals), so
    the face, the snout, the teeth and the glasses fade from the front
    drawing into the side drawing instead of snapping at a face edge."""
    me = ob.data
    bpy.ops.object.select_all(action="DESELECT")
    ob.select_set(True)
    bpy.context.view_layer.objects.active = ob
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.smart_project(angle_limit=math.radians(55), island_margin=0.006)
    bpy.ops.object.mode_set(mode="OBJECT")
    uvl = me.uv_layers.active.data
    imgs = view_images(F, S, Bk)
    co = np.array([v.co[:] for v in me.vertices]) / px
    nv = np.array([v.normal[:] for v in me.vertices])
    sm_n = c.get("smooth_normals", 0)
    if sm_n:
        # The voxel rows leave small terraces: their normals flip the
        # blend between the drawings row by row (stripes across a face).
        # The blend follows the broad shape of the surface instead.
        ed = np.array([e.vertices[:] for e in me.edges])
        for _ in range(sm_n):
            acc = nv.copy()
            np.add.at(acc, ed[:, 0], nv[ed[:, 1]]); np.add.at(acc, ed[:, 1], nv[ed[:, 0]])
            nv = acc / (np.linalg.norm(acc, axis=1, keepdims=True) + 1e-9)
    ax, azc, ah = arm_prof
    order = np.argsort(ax)
    ax, azc, ah = ax[order], azc[order], ah[order]
    tex = np.zeros((size, size, 3), np.float32)
    filled = np.zeros((size, size), bool)

    def sample(img, ix, iy):
        h, w = img.shape[:2]
        xi = np.clip((ix * TEX).astype(int), 0, w - 1)
        yi = np.clip((iy * TEX).astype(int), 0, h - 1)
        return img[yi, xi]

    gain = c.get("side_gain", 1.0)
    for poly in me.polygons:
        vi = list(poly.vertices)
        uv = np.array([uvl[li].uv[:] for li in poly.loop_indices]) * (size - 1)
        x0, y0 = np.floor(uv.min(0)).astype(int)
        x1, y1 = np.ceil(uv.max(0)).astype(int) + 1
        gx, gy = np.meshgrid(np.arange(x0, x1) + 0.5, np.arange(y0, y1) + 0.5)
        (ua, va), (ub, vb), (uc, vc) = uv
        den = (vb - vc) * (ua - uc) + (uc - ub) * (va - vc)
        if abs(den) < 1e-9:
            continue
        l1 = ((vb - vc) * (gx - uc) + (uc - ub) * (gy - vc)) / den
        l2 = ((vc - va) * (gx - uc) + (ua - uc) * (gy - vc)) / den
        l3 = 1 - l1 - l2
        ins = (l1 >= -0.02) & (l2 >= -0.02) & (l3 >= -0.02)
        if not ins.any():
            continue
        L = np.stack([l1[ins], l2[ins], l3[ins]], 1)
        P = L @ co[vi]
        N = L @ nv[vi]
        N /= np.linalg.norm(N, axis=1, keepdims=True) + 1e-9
        xs, ys, row = P[:, 0], -P[:, 1], F.bottom - P[:, 2]
        fr = sample(imgs[0], xs + F.cx - F.x0, row)
        sd = sample(imgs[1], ys + S.cx - S.x0, S.bottom - (F.bottom - row))
        bk = sample(imgs[2], -xs + Bk.cx - Bk.x0, Bk.bottom - (F.bottom - row))
        # Sharp blend (a narrow seam) so a feature is never seen twice; on
        # the head the front drawing reaches further round (stretched, not
        # doubled) before the side drawing takes over.
        head = (row + F.y0) < c["chin"] + 6
        fb = np.where(head, c.get("face_reach", 1.6), 1.0)
        ex = 7
        wf = (np.clip(-N[:, 1], 0, 1) * fb) ** ex + 1e-6
        wb = np.clip(N[:, 1], 0, 1) ** ex
        ws = (np.abs(N[:, 0]) * gain) ** ex
        if c.get("side_arm_skip"):
            # In the shoulder rows the side drawing shows the arm end-on
            # (the hand pointing at the viewer): the body there takes the
            # front and back drawings, never a hand printed on the shoulder.
            srow_ = row + F.y0
            band = (smoothstep((srow_ - (c["neck"] - 4)) / 8.0)
                    * smoothstep((c["armpit"] + 24 - srow_) / 12.0))
            ws = ws * (1.0 - band) + 1e-9
            wf = wf + band * np.clip(-N[:, 1] + 0.3, 0, 1) ** 2 * 1e-3
            wb = wb + band * np.clip(N[:, 1] + 0.3, 0, 1) ** 2 * 1e-3
        col = (fr * wf[:, None] + sd * ws[:, None] + bk * wb[:, None]) / (wf + ws + wb)[:, None]
        # Sleeves: unwrapped round the arm (as drawn in the T-pose) so the
        # top and underside take the sleeve, front half from the front.
        zc, h = np.interp(xs, ax, azc), np.interp(xs, ax, ah)
        arm = (np.abs(xs) > c["torso"] + 2) & (np.abs(row - zc) <= h + 6) & ((row + F.y0) < c["armpit"] + 12)
        if arm.any():
            dz = -(row[arm] - zc[arm])
            dy = (ys[arm] + S.cx) - c["arm_y"]
            tf = np.clip(np.arctan2(dz, np.abs(dy)) / (math.pi / 2), -1, 1)
            arow = zc[arm] - h[arm] * tf
            fa = sample(imgs[0], xs[arm] + F.cx - F.x0, arow)
            ba = sample(imgs[2], -xs[arm] + Bk.cx - Bk.x0, Bk.bottom - (F.bottom - arow))
            t = smoothstep(0.5 + dy / (2 * np.maximum(h[arm], 1)))[:, None]
            col[arm] = fa * t + ba * (1 - t)
        yy, xx = gy[ins].astype(int), gx[ins].astype(int)
        ok = (yy >= 0) & (yy < size) & (xx >= 0) & (xx < size)
        tex[size - 1 - yy[ok], xx[ok]] = col[ok]
        filled[size - 1 - yy[ok], xx[ok]] = True
    a = np.dstack([tex.clip(0, 255).astype(np.uint8), np.where(filled, 255, 0).astype(np.uint8)])
    Image.fromarray(dilate(a, 4)[..., :3]).save(path)
    for poly in me.polygons:
        poly.use_smooth = False


def material(ob, tex_path):
    mat = bpy.data.materials.new("Mat_" + ob.name)
    mat.use_nodes = True
    nt = mat.node_tree
    bsdf = nt.nodes["Principled BSDF"]
    bsdf.inputs["Roughness"].default_value = 1.0
    t = nt.nodes.new("ShaderNodeTexImage")
    t.image = bpy.data.images.load(tex_path)
    t.interpolation = "Closest"
    nt.links.new(t.outputs["Color"], bsdf.inputs["Base Color"])
    ob.data.materials.append(mat)


def smoothstep(t):
    t = np.clip(t, 0.0, 1.0)
    return t * t * (3.0 - 2.0 * t)


def make_warp(c, F, px, legs, arm_prof, keep_deg=3.0):
    """Bend the drawing's T-pose into a relaxed rest pose before rigging, so
    the animations only need small turns (big turns are what fold the
    armpits and the crotch):
      * arms: turned down by arm_bake degrees about the shoulder, fading in
        over the top of the shoulder;
      * legs: each stood up about its hip until keep_deg from vertical, the
        foot below the ankle only sliding along (flat on the ground);
      * hips: the legs drawn wide apart are moved in until the thighs meet,
        the pelvis narrowing with them from the waist down."""
    zrow = lambda R: (F.bottom + F.y0 - R) * px
    L = {}
    for sg, (m, q0, cosp, rr, hw) in legs.items():
        Rh, Ra = c["crotch"] - 14, c["ankle"]
        H = np.array([(m * Rh + q0) * px, zrow(Rh)])
        A = np.array([(m * Ra + q0) * px, zrow(Ra)])
        phi = math.atan(abs(m))
        alpha = -sg * (phi - math.radians(c.get("leg_splay", keep_deg)))
        # Inward: thigh centre ends one thigh half width from the middle.
        hk = c.get("hip_k", 0.80)
        # thigh_c < 1 lets the tops of the thighs overlap inside the crotch,
        # so the hips get narrower while the thighs keep their thickness.
        dx = max(abs(H[0]) - hw[0] * px * c.get("thigh_c", 0.92), 0.0)
        # Rule: armpit to armpit is at least as wide as the hips, so the
        # outside of each thigh ends inside the torso's half width.
        dx = max(dx, abs(H[0]) + hw[0] * px - c["torso"] * px * hk)
        L[sg] = (H, A, alpha, dx)
    ax, azc, ah = arm_prof
    order = np.argsort(ax)
    ax, azc = ax[order], azc[order]
    bake = math.radians(c.get("arm_bake", 0.0))
    arm_z = zrow(c["armpit"])
    waist_z = zrow(c.get("waist", c["crotch"] - 50))
    neck_z = zrow(c["neck"])

    def rot(xz, H, a):
        d = xz - H
        ca, sa = math.cos(a), math.sin(a)
        return H + np.stack([d[:, 0] * ca - d[:, 1] * sa, d[:, 0] * sa + d[:, 1] * ca], 1)

    def warp(co, skip=None):
        co = np.array(co, float).reshape(-1, 3)
        out = co.copy()
        for sg, (H, A, a, dx) in L.items():
            sel = (co[:, 0] * sg) >= 0
            if skip is not None:
                sel &= ~skip
            idx = np.flatnonzero(sel)
            xz = co[idx][:, [0, 2]]
            # arms
            if bake > 0:
                sh = c["shoulder"]
                piv = np.array([sg * sh * px, (F.bottom - np.interp(sg * sh, ax, azc)) * px])
                if c.get("bake_pivot") == "armpit":
                    # Turn about the armpit crease: the underside folds, the
                    # top of the shoulder stretches round over it (a deltoid),
                    # instead of the top swinging up into a point.
                    piv = np.array([sg * c["torso"] * px, arm_z])
                wa = (smoothstep((np.abs(xz[:, 0]) / px - max(sh - 8, c["torso"] - 6)) / 34.0)     # from the joint out, nothing inside it lifts
                      # under the armpit only the torso side stays put; the
                      # arm itself turns whole, top and underside alike
                      * np.maximum.reduce([smoothstep((xz[:, 1] - arm_z + 0.01) / 0.05),
                                   smoothstep((np.abs(xz[:, 0]) / px - c["torso"]) / 10.0)
                                   * smoothstep((xz[:, 1] - arm_z + 0.07) / 0.02),
                                   # well outside the torso everything above
                                   # the waist is arm (drooping sleeves, hands)
                                   smoothstep((np.abs(xz[:, 0]) / px - c["torso"] - 14) / 8.0)
                                   * smoothstep((xz[:, 1] - waist_z - 0.04) / 0.03)])
                      # never the head (only right above the shoulders)
                      * np.where(np.abs(xz[:, 0]) / px < c.get("head_guard", 40),
                                 smoothstep((neck_z + 0.014 - xz[:, 1]) / 0.006), 1.0))
                z_before = xz[:, 1].copy()
                if c.get("bend_bake"):
                    # Each point turns by its own share of the angle: the
                    # shoulder bends round like a joint instead of cutting a
                    # straight corner (which left a point on top).
                    d = xz - piv
                    an = -sg * bake * wa
                    ca, sa = np.cos(an), np.sin(an)
                    xz = piv + np.stack([d[:, 0] * ca - d[:, 1] * sa, d[:, 0] * sa + d[:, 1] * ca], 1)
                else:
                    ra = rot(xz, piv, -sg * bake)
                    xz = xz * (1 - wa)[:, None] + ra * wa[:, None]
                # Turning the arm down about the joint lifts whatever lies
                # inside the joint: that is the pointed shoulder corner.
                # Nothing of the shoulder may rise above where it was drawn.
                if c.get("no_lift", True):
                    xz[:, 1] = np.minimum(xz[:, 1], z_before)
            # legs
            w = smoothstep((H[1] + 0.03 - xz[:, 1]) / 0.10) * smoothstep(np.abs(xz[:, 0]) / 0.03)
            f = smoothstep((A[1] + 0.02 - xz[:, 1]) / 0.05)
            r = rot(xz, H, a)
            A2 = rot(A[None, :], H, a)[0]
            slide = xz + (A2 - A)
            full = r * (1 - f)[:, None] + slide * f[:, None]
            res = xz * (1 - w)[:, None] + full * w[:, None]
            # hips in
            wi = smoothstep((waist_z - co[idx][:, 2]) / max(waist_z - H[1], 1e-3))
            res[:, 0] -= sg * dx * wi * np.minimum(np.abs(res[:, 0]) / abs(H[0]), 1.0)
            out[idx, 0] = res[:, 0]
            out[idx, 2] = res[:, 1]
        pk = c.get("pelvis_k", 1.0)
        if pk < 1.0:
            # Narrower pelvis: from just above the waist down to the hip
            # joints the body is drawn in, fading out over the upper thigh.
            Hz = min(v[0][1] for v in L.values())
            wp = (smoothstep((waist_z + c.get("pelvis_up", 0.06) - co[:, 2]) / 0.08)
                  * smoothstep((co[:, 2] - (Hz - 0.14)) / 0.12))
            if skip is not None:
                wp = wp * ~skip
            out[:, 0] *= 1.0 - (1.0 - pk) * wp
        hin = c.get("hip_in", 0.0)
        if hin > 0:
            # The hip itself (sides of the lower torso and the pelvis, where
            # the hanging arms rest) comes in hin metres a side; the legs
            # below the crotch keep their width, the middle hardly moves.
            Hz = min(v[0][1] for v in L.values())
            wp = (smoothstep((arm_z - 0.06 - co[:, 2]) / 0.10)
                  * smoothstep((co[:, 2] - (Hz - 0.20)) / 0.16))
            if skip is not None:
                wp = wp * ~skip
            out[:, 0] -= np.sign(out[:, 0]) * hin * np.minimum(np.abs(out[:, 0]) / 0.09, 1.0) * wp
        lk = c.get("leg_k", 1.0)
        if lk != 1.0:
            # Fuller legs: each leg widened about its own axis (thighs to
            # ankles), so closing the hips never leaves them spindly.
            for sg, (H, A, al, dxs) in L.items():
                cxl = sg * (abs(H[0]) - dxs)
                sel = (out[:, 0] * sg) > 0
                if skip is not None:
                    sel &= ~skip
                wl = (smoothstep((H[1] + 0.02 - co[:, 2]) / 0.10)
                      * smoothstep((co[:, 2] - (A[1] - 0.02)) / 0.06))[sel]
                out[sel, 0] = cxl + (out[sel, 0] - cxl) * (1.0 + (lk - 1.0) * wl)
        si = c.get("shoulder_in", 0.0)
        if si > 0:
            # Narrower shoulder line of the jacket: the band from the armpit
            # up to the neck (arms with it) drawn in toward the middle.
            # The head and neck stay; the top of the shoulder goes in with
            # the rest (guarding it by height alone left a pointed corner).
            guard = np.where(np.abs(co[:, 0]) / px < c["head_w"] + 6,
                             smoothstep((neck_z - 0.005 - co[:, 2]) / 0.02), 1.0)
            wz = smoothstep((co[:, 2] - (arm_z - 0.06)) / 0.06) * guard
            if skip is not None:
                wz = wz * ~skip
            out[:, 0] *= 1.0 - si * wz
        ai = c.get("arm_in", 0.0)
        if ai > 0:
            # Narrower shoulders by moving the shoulder joints in: the arms
            # move whole (not thinner, not shorter), only the shoulder cap
            # between the torso side and the joint gives; the torso and the
            # head keep their width.
            wa2 = (smoothstep((np.abs(co[:, 0]) / px - (c["torso"] - 6)) / (c["shoulder"] - c["torso"] + 10))
                   * smoothstep((co[:, 2] - (arm_z - 0.04)) / 0.03))
            if skip is not None:
                wa2 = wa2 * ~skip
            out[:, 0] -= np.sign(out[:, 0]) * ai * px * wa2
        return out
    return warp


def apply_warp(ob, c, warp, F, S, px):
    me = ob.data
    co = np.array([v.co[:] for v in me.vertices])
    skip = None
    if "tail_side" in c:
        # Billy's tail hangs from the hips between the legs: it stays put.
        skip = np.zeros(len(co), bool)
        skip[list(ob["tail_verts"])] = True
    w = warp(co, skip)
    z0, z1 = w[:, 2].min(), w[:, 2].max()
    k = c["height"] / (z1 - z0)
    def final(p):
        q = warp(p)
        q[:, 2] -= z0
        return q * k
    w = warp(co, skip)
    if skip is not None:
        w[skip, 0] *= 0.7          # the tail narrower, clear of the closed legs
        # The tail's root goes into the seat of the suit (+y is the back):
        # no gap between body and tail, seen from the side.
        # Along its whole length it lies against the back of the suit, so it
        # reads as attached from the side, not as a stick hanging free.
        t, bdy = w[skip], w[~skip]
        zs = np.linspace(t[:, 2].min(), t[:, 2].max(), 14)
        sh = []
        for z in zs:
            bz = (np.abs(bdy[:, 2] - z) < 0.04) & (np.abs(bdy[:, 0]) < 0.12)
            tz = np.abs(t[:, 2] - z) < 0.04
            if bz.any() and tz.any():
                sh.append(max(t[tz, 1].min() - (bdy[bz, 1].max() - 0.015), 0.0))
            else:
                sh.append(0.0)
        sh = np.convolve(np.pad(sh, 2, mode="edge"), np.ones(5) / 5.0, "valid")
        w[skip, 1] -= np.interp(t[:, 2], zs, sh)
        # The root: the top of the paddle thickens into a wedge that runs
        # forward and up into the seat, so the tail grows out of the rump.
        t = w[skip]
        zt, zb = t[:, 2].max(), t[:, 2].min()
        rl = (zt - zb) * 0.30
        f = smoothstep((t[:, 2] - (zt - rl)) / rl)
        mid = np.median(t[:, 1])
        front = t[:, 1] < mid
        t[:, 1] -= f * np.where(front, 0.07, 0.02)
        t[:, 2] += f * f * 0.04
        t[:, 0] *= 1.0 + f * 0.25
        w[skip] = t
    w[:, 2] -= z0
    w *= k
    if c.get("round_shoulders"):
        # Round off the top corner of the shoulder (the lowered arm leaves a
        # point there): a few Laplacian passes over the shoulder cap only.
        zr = lambda R: (F.bottom + F.y0 - R) * px
        ax_ = np.abs(co[:, 0]) / px
        sel = ((co[:, 2] > zr(c["armpit"]) - 0.02) & (co[:, 2] < zr(c["neck"]) + 0.01)
               & (ax_ > c["torso"] - 18) & (ax_ < c["shoulder"] + c.get("round_w", 20)))
        if skip is not None:
            sel &= ~skip
        for spec in ob.get("rigid", []):
            _, a0, a1 = spec.split(":")
            sel[int(a0):int(a1)] = False
        ed = np.array([e.vertices[:] for e in me.edges])
        nb = np.zeros(len(w)); acc = np.zeros_like(w)
        for _ in range(c["round_shoulders"]):
            acc[:] = 0; nb[:] = 0
            np.add.at(acc, ed[:, 0], w[ed[:, 1]]); np.add.at(acc, ed[:, 1], w[ed[:, 0]])
            np.add.at(nb, ed[:, 0], 1); np.add.at(nb, ed[:, 1], 1)
            avg = acc / np.maximum(nb, 1)[:, None]
            w[sel] = w[sel] * 0.4 + avg[sel] * 0.6
    ob["tpose_xz"] = co[:, [0, 2]].ravel().tolist()     # where each vertex was drawn
    for v, p in zip(me.vertices, w):
        v.co = p
    me.update()
    return final


def torso_weights(ob, c, F, px):
    """Bone heat lets a raised arm drag the side of a long coat or jacket
    up with it (a wing under the arm). What was drawn as torso (inside the
    torso's side, below the armpit) belongs to the torso bones only."""
    vg = ob.vertex_groups
    arm = {g.index for g in vg if g.name.split(".")[0] in ("upperarm", "forearm", "hand", "shoulder")}
    chest = vg["chest"].index
    xz = np.array(ob["tpose_xz"]).reshape(-1, 2)
    arm_z = (F.bottom + F.y0 - c["armpit"]) * px
    ax = np.abs(xz[:, 0]) / px
    t = np.maximum(smoothstep(((c["torso"] - 4) - ax) / 8.0)
                   * smoothstep((arm_z - 0.02 - xz[:, 1]) / 0.04),
                   # well below the drawn arm a flared coat is torso too,
                   # however wide (the hands stay out at arm's length)
                   smoothstep((arm_z - 0.06 - xz[:, 1]) / 0.03)
                   * smoothstep((c["torso"] * 1.6 - ax) / 10.0))
    rigid = np.zeros(len(xz), bool)
    for spec in ob.get("rigid", []):
        _, a0, a1 = spec.split(":")
        rigid[int(a0):int(a1)] = True
    for v in ob.data.vertices:
        k = t[v.index]
        if k <= 0 or rigid[v.index]:
            continue
        moved = 0.0
        for g in list(v.groups):
            if g.group in arm:
                moved += g.weight * k
                g.weight *= 1.0 - k
        if moved > 0:
            vg[chest].add([v.index], moved, "ADD")


def build_rig(key, c, F, S, px, has_tail, legs, final=None):
    """Bones at the joints read off the drawing (front view for x/z, side
    view for depth)."""
    fm = F.mask
    def P(sx, srow, sy=None):
        y = (sy if sy is not None else S.cx) - S.cx
        v = np.array([(sx - F.cx) * px, -y * px, (F.bottom + F.y0 - srow) * px])
        return Vector(final(v)[0]) if final is not None else Vector(v)
    def arm_row(dx, sign):
        x = int(round(F.cx + sign * dx)) - F.x0
        zs = np.flatnonzero(fm[c["neck"] - F.y0:c["armpit"] + 20 - F.y0, x]) + c["neck"]
        segs = np.split(zs, np.flatnonzero(np.diff(zs) > 1) + 1)
        seg = segs[-1] if dx > c["torso"] else max(segs, key=len)
        return (seg.min() + seg.max()) / 2.0
    def leg_x(row, sign):
        cols = np.flatnonzero(fm[row - F.y0])
        runs = np.split(cols, np.flatnonzero(np.diff(cols) > 1) + 1)
        runs = [r for r in runs if len(r) > 3]
        run = runs[0] if sign < 0 else runs[-1]
        return (run.min() + run.max()) / 2.0 + F.x0
    arm_d = bpy.data.armatures.new("Rig_" + key)
    rig = bpy.data.objects.new("Rig_" + key, arm_d)
    bpy.context.collection.objects.link(rig)
    bpy.context.view_layer.objects.active = rig
    bpy.ops.object.mode_set(mode="EDIT")
    eb = arm_d.edit_bones
    def bone(name, head, tail, parent=None, connect=False):
        b = eb.new(name)
        b.head, b.tail = head, tail
        b.roll = 0.0
        if parent:
            b.parent = eb[parent]
            b.use_connect = connect
        return b
    cx = F.cx
    hip = c["crotch"] - 18
    chest = (c["armpit"] + hip) // 2
    top = F.top + F.y0
    bone("root", Vector((0, 0, 0)), Vector((0, 0.25, 0)))
    bone("hips", P(cx, hip + 12), P(cx, hip - 10), "root")
    bone("spine", P(cx, hip - 10), P(cx, chest), "hips", True)
    ny = c["neck_y"]
    bone("chest", P(cx, chest), P(cx, c["neck"] + 4, ny), "spine", True)
    bone("neck", P(cx, c["neck"] + 4, ny), P(cx, c["chin"] - 4, ny), "chest", True)
    bone("head", P(cx, c["chin"] - 4, ny), P(cx, top, ny), "neck", True)
    ay = c["arm_y"]
    for side, sg in ((".L", 1), (".R", -1)):
        sh = P(cx + sg * c["shoulder"] * 0.55, arm_row(c["shoulder"] * 0.55, sg) - 4, ay)
        a0 = P(cx + sg * c["shoulder"], arm_row(c["shoulder"], sg), ay)
        el = P(cx + sg * c["elbow"], arm_row(c["elbow"], sg), ay)
        wr = P(cx + sg * c["wrist"], arm_row(c["wrist"], sg), ay)
        tip_dx = (F.right - F.cx + F.x0) if sg > 0 else (F.cx - F.x0 - F.left)
        tp = P(cx + sg * (tip_dx - 6), arm_row(tip_dx - 6, sg), ay)
        bone("shoulder" + side, sh, a0, "chest")
        bone("upperarm" + side, a0, el, "shoulder" + side, True)
        bone("forearm" + side, el, wr, "upperarm" + side, True)
        bone("hand" + side, wr, tp, "forearm" + side, True)
        m, q0 = legs[sg][0], legs[sg][1]
        lx = lambda R: m * R + q0 + F.cx
        Rh = c["crotch"] - 14
        kn_row = (Rh + c["ankle"]) // 2
        th0 = P(lx(Rh), Rh)
        kn = P(lx(kn_row), kn_row, S.cx + 4)
        an = P(lx(c["ankle"]), c["ankle"])
        # The foot runs forward to the toe (front of the side drawing).
        toe_y = S.right + S.x0 - 6
        ft = P(lx(c["ankle"]), F.bottom + F.y0 - 4, toe_y)
        bone("thigh" + side, th0, kn, "hips")
        bone("shin" + side, kn, an, "thigh" + side, True)
        bone("foot" + side, an, ft, "shin" + side, True)
    if has_tail:
        tx0, ty0, tx1, ty1 = c["tail_front"]
        sx0, sy0, sx1, sy1 = c["tail_side"]
        bone("tail", P(cx, c["tail_top"], sx1 - 12), P(cx, (c["tail_top"] + ty1) // 2, sx0 + 30), "hips")
        bone("tail_tip", P(cx, (c["tail_top"] + ty1) // 2, sx0 + 30), P(cx, ty1 - 30, sx0 + 30), "tail", True)
    bpy.ops.object.mode_set(mode="OBJECT")
    return rig


def clean_weights(ob, c, F, px):
    """Bone heat lets the arm bones grab the side of the torso under the
    armpit, which then folds out as fins when the arms come down. Torso
    vertices keep only torso weights; the shoulder blends in over a short band."""
    vg = ob.vertex_groups
    arm = {g.index for g in vg if g.name.split(".")[0] in ("upperarm", "forearm", "hand")}
    sh = {g.index for g in vg if g.name.startswith("shoulder")}
    chest = vg["chest"].index
    tx = c["torso"] * px
    for v in ob.data.vertices:
        ax = abs(v.co.x)
        t = min(max((ax - tx * 0.80) / (tx * 0.30), 0.0), 1.0)    # 0 inside the torso, 1 on the arm
        moved = 0.0
        for g in list(v.groups):
            if g.group in arm or g.group in sh:
                keep = t if g.group in arm else min(1.0, t + 0.35)
                moved += g.weight * (1.0 - keep)
                g.weight *= keep
        if moved > 0:
            vg[chest].add([v.index], moved, "ADD")


def part_weights(rig, ob):
    """Separate pieces (hair, tail) ride one bone each, whole."""
    vg = ob.vertex_groups
    for spec in ob.get("rigid", []):
        bone, a, b = spec.split(":")
        if bone not in vg:
            continue
        gi = vg[bone].index
        for i in range(int(a), int(b)):
            v = ob.data.vertices[i]
            for g in list(v.groups):
                vg[g.group].remove([i])
            vg[gi].add([i], 1.0, "REPLACE")


def tail_weights(rig, ob):
    """The tail belongs to the tail bones only (bone heat lets the legs and
    hips grab its lower end, which then stays behind as a spike)."""
    if "tail" not in rig.data.bones:
        return
    h = rig.data.bones["tail"].head_local
    m = rig.data.bones["tail_tip"].head_local
    vg = ob.vertex_groups
    t0, t1 = vg["tail"].index, vg["tail_tip"].index
    tv = set(ob.get("tail_verts", []))
    for v in ob.data.vertices:
        co = v.co
        if v.index in tv:
            for g in list(v.groups):
                vg[g.group].remove([v.index])
            f = 0.0          # one stiff paddle: all of it rides the tail bone
            vg[t0].add([v.index], 1.0 - f, "REPLACE")
            if f > 0:
                vg[t1].add([v.index], f, "REPLACE")


def arm_hang(rig, ob, c, F, px):
    """Degrees below horizontal at which the arms hang clear of the body:
    86 for a slim figure, less where a belly or coat is wider than the
    hanging arm would be at that height."""
    xz = np.array(ob["tpose_xz"]).reshape(-1, 2)
    co = np.array([v.co[:] for v in ob.data.vertices])
    arm_z = (F.bottom + F.y0 - c["armpit"]) * px
    torso = (np.abs(xz[:, 0]) / px < c["torso"] - 6) & (xz[:, 1] < arm_z - 0.03)
    b = rig.data.bones["upperarm.R"]
    sx, sz = abs(b.head_local.x), b.head_local.z
    tip = rig.data.bones["hand.R"].tail_local
    L = (tip - b.head_local).length
    r_arm = 0.045
    best = 86.0
    for ang in np.arange(86.0, 60.0, -1.0):
        t = math.radians(ang)
        ok = True
        for f in (0.35, 0.5, 0.65, 0.8, 0.95):
            z = sz - f * L * math.sin(t)
            x = sx + f * L * math.cos(t)
            band = torso & (np.abs(co[:, 2] - z) < 0.03)
            if band.any() and np.abs(co[band, 0]).max() + r_arm > x:
                ok = False
                break
        best = ang
        if ok:
            break
    print("arm hang", best)
    return float(best)


def bind(rig, ob):
    bpy.ops.object.select_all(action="DESELECT")
    ob.select_set(True)
    rig.select_set(True)
    bpy.context.view_layer.objects.active = rig
    bpy.ops.object.parent_set(type="ARMATURE_AUTO")
    nv = len(ob.data.vertices)
    weighted = sum(1 for v in ob.data.vertices if any(g.weight > 0.01 for g in v.groups))
    print("weighted verts", weighted, "/", nv)
    if weighted < nv * 0.98:
        # Bone heat failed somewhere: fall back to envelope-free nearest bone.
        bpy.ops.object.parent_set(type="ARMATURE_ENVELOPE")


# ---------------- actions, keyed as rotations about rest-space axes
def key_pose(rig, frame, rots, loc=None):
    for pb in rig.pose.bones:
        pb.rotation_mode = "QUATERNION"
        M = pb.bone.matrix_local.to_3x3()
        q = Quaternion()
        r = rots.get(pb.name)
        if r:
            if isinstance(r, tuple):
                r = [r]
            R = Matrix.Identity(3)
            for ax, deg in r:
                R = Matrix.Rotation(math.radians(deg), 3, ax) @ R
            q = (M.inverted() @ R @ M).to_quaternion()
        pb.rotation_quaternion = q
        pb.location = (M.inverted() @ Vector(loc[pb.name])) if loc and pb.name in loc else Vector()
        pb.keyframe_insert("rotation_quaternion", frame=frame)
        pb.keyframe_insert("location", frame=frame)


def action(rig, name, keys, loop=True):
    act = bpy.data.actions.new(name + ("-loop" if loop else ""))
    rig.animation_data_create()
    rig.animation_data.action = act
    for frame, rots, loc in keys:
        key_pose(rig, frame, rots, loc)
    act.use_fake_user = True
    rig.animation_data.action = None
    return act


HZ = float(os.environ.get("HZ", "1"))
WRIST = float(os.environ.get("WRIST", "1"))
WARM = tuple(float(v) for v in os.environ.get("WARM", "86,14,-95,-34").split(","))


def animate(rig, has_tail, bake, hang=86.0):
    """Small acted loops on the relaxed rest pose. Every turn is a rotation
    about rest-space axes: X pitches forward/back, Y raises/lowers a limb
    held out sideways (sign by side), Z turns about the vertical."""
    bones = rig.data.bones
    leg = (bones["shin.L"].tail_local - bones["thigh.L"].head_local).length

    def hz(down, fwd):
        return min(max((down - 60.0) / 20.0, 0.0), 1.0) * min(max((25.0 - fwd) / 10.0, 0.0), 1.0) * HZ

    def arms(l_down=86.0, r_down=86.0, l_fwd=0.0, r_fwd=0.0, l_el=10.0, r_el=10.0,
             l_twist=0.0, r_twist=0.0, l_hand=12.0, r_hand=12.0, l_hroll=0.0, r_hroll=0.0):
        """Arm angles in plain terms: degrees down from horizontal, forward
        swing, elbow bend (forward), and a turn of the forearm."""
        # A wide body (belly, coat) keeps the hanging arms a little out,
        # so the hands never sink into it; raised arms are unchanged.
        off = 86.0 - hang
        l_down -= off * min(max((l_down - 40.0) / 40.0, 0.0), 1.0) * min(max((20.0 - l_fwd) / 10.0, 0.0), 1.0)
        r_down -= off * min(max((r_down - 40.0) / 40.0, 0.0), 1.0) * min(max((20.0 - r_fwd) / 10.0, 0.0), 1.0)
        return {"upperarm.L": [("Y", l_down - bake), ("X", -l_fwd)],
                "upperarm.R": [("Y", -(r_down - bake)), ("X", -r_fwd)],
                # hanging arms: the elbow hinge is rest-space X (a forward
                # bend); Z there only swings the forearm into the thigh
                "forearm.L": [("Z", -l_el * (1 - hz(l_down, l_fwd))), ("X", l_twist - l_el * 0.6 * hz(l_down, l_fwd))],
                "forearm.R": [("Z", r_el * (1 - hz(r_down, r_fwd))), ("X", r_twist - r_el * 0.6 * hz(r_down, r_fwd))],
                # wrists: the hand bends at its own joint (not a stiff
                # extension of the forearm) and rolls a little
                # (rest-space X is the hinge of a hanging wrist: a small
                # curl forward; Z would only spin the flat hand edge-on)
                "hand.L": [("X", -l_hand * 0.5 * WRIST), ("Z", l_hroll * 0.5)] if WRIST else [("Z", l_hand * 0.5), ("X", l_hroll)],
                "hand.R": [("X", -r_hand * 0.5 * WRIST), ("Z", -r_hroll * 0.5)] if WRIST else [("Z", -r_hand * 0.5), ("X", r_hroll)]}

    def pose(*parts):
        p = {}
        for q in parts:
            for k, v in q.items():
                if k in p:
                    a = p[k] if isinstance(p[k], list) else [p[k]]
                    b = v if isinstance(v, list) else [v]
                    p[k] = a + b
                else:
                    p[k] = v
        return p

    def tail(deg, lift=0.0):
        return {"tail": [("Z", deg), ("X", lift)]} if has_tail else {}

    # Idle: breathing, the weight settling onto one leg, a look round and a
    # glance down, the arms hanging and swinging a little after the body.
    action(rig, "Idle", [
        (1,  pose(arms(), tail(0)), None),
        (18, pose(arms(87, 84, 2, -1, 12, 8, l_hand=6, r_hand=16), {"chest": ("X", -2.5), "spine": ("X", -1)}, tail(6)), None),
        (36, pose(arms(86, 86, 0, 2, 10, 12, l_hand=16, r_hand=8, r_hroll=8),
                  {"hips": [("Y", 2.5)], "spine": ("Y", -2), "thigh.L": ("X", -5), "shin.L": ("X", 9),
                   "foot.L": ("X", -4), "neck": ("Z", 8), "head": [("Z", 14), ("Y", -3)]}, tail(-4)), None),
        (54, pose(arms(85, 87, -1, 1, 9, 10, l_hand=18, r_hand=10, l_hroll=-6),
                  {"hips": [("Y", 2.5)], "spine": ("Y", -2), "thigh.L": ("X", -5), "shin.L": ("X", 9),
                   "foot.L": ("X", -4), "chest": ("X", -2), "neck": [("Z", 4), ("X", 6)], "head": [("Z", 4), ("X", 8)]}, tail(-8)), None),
        (72, pose(arms(86, 85, 1, 0, 11, 9, l_hand=9, r_hand=15), {"chest": ("X", -1.5), "head": ("Z", -6)}, tail(3)), None),
        (96, pose(arms(), tail(0)), None)])
    # Wave: a small wind-up, the shoulder lifts the arm, the forearm swings
    # from the elbow with the hand trailing, the head tips toward it.
    up = arms(r_down=-28, r_fwd=12, r_el=-8)
    def wave(sw, hand):
        return pose(arms(r_down=-30, r_fwd=12), {"forearm.R": [("Y", 80 + sw)], "hand.R": ("Y", hand),
                    "shoulder.R": ("Y", 8), "chest": [("Z", -5), ("Y", 2)], "neck": ("Z", -4),
                    "head": [("Z", -6), ("Y", 6)]})
    action(rig, "Wave", [
        (1, pose(arms()), None),
        (6, pose(arms(r_down=78, r_el=18, r_hand=24), {"chest": ("Z", 3)}), None),
        (16, pose(up, {"forearm.R": [("Y", 40)], "shoulder.R": ("Y", 6), "chest": ("Z", -4)}), None),
        (24, wave(-22, 12), None), (31, wave(22, -14), None), (38, wave(-22, 12), None),
        (45, wave(22, -14), None), (52, wave(-10, 6), None),
        (62, pose(arms(r_down=70, r_el=20), {"chest": ("Z", 1)}), None),
        (72, pose(arms()), None)], loop=False)
    # Warming the hands: bent forward a little, shoulders hunched, the hands
    # rubbing against each other, a shiver every so often.
    def warm(d, sh=0.0):
        # Hands together in front of the chest: upper arms hang a little
        # forward and turn in, elbows bent up; a belly pushes them out.
        bo = 86.0 - hang
        wd, wf, we, wi = WARM
        return pose(arms(wd - bo * 0.3, wd - bo * 0.3, wf + bo * 0.8, wf + bo * 0.8, 0, 0,
                         0, 0, 20 - d, 20 + d, d * 1.5, -d * 1.5),
                    {"upperarm.L": ("Z", wi), "upperarm.R": ("Z", -wi),
                     "forearm.L": ("X", we + d), "forearm.R": ("X", we - d)},
                    {"shoulder.L": ("Y", -7), "shoulder.R": ("Y", 7), "spine": ("X", -4),
                     "chest": [("X", -5), ("Z", sh)], "neck": ("X", 4), "head": [("X", 6), ("Z", sh * 0.5)]},
                    tail(0, 8))
    action(rig, "WarmHands", [(1, warm(0), None), (7, warm(12), None), (13, warm(-4), None),
                              (19, warm(12), None), (25, warm(-4, 2.5), None), (28, warm(6, -2.5), None),
                              (31, warm(0, 2), None), (38, warm(12), None), (48, warm(0), None)])
    # Sitting: thighs level, shins down, knees forward; hands rest on the
    # thighs; breathing, a look round, one foot tapping.
    def sit(extra=None, tap=0.0):
        p = pose(arms(88, 88, 34, 34, 46, 46, 0, 0, -14 + tap, -14),
                 {"thigh.L": ("X", -86), "thigh.R": ("X", -86),
                  "shin.L": ("X", 86 - tap), "shin.R": ("X", 86),
                  "foot.L": ("X", tap * 0.6), "spine": ("X", -3), "chest": ("X", -3)},
                 {"tail": [("X", 72)]} if has_tail else {})
        if extra:
            p = pose(p, extra)
        return p
    drop = {"root": (0, 0.03, -leg * 0.47)}
    action(rig, "Sit", [
        (1, sit(), drop),
        (20, sit({"chest": ("X", -2), "head": ("Z", 4)}, 6), drop),
        (30, sit({"chest": ("X", -2), "head": ("Z", 6)}, 0), drop),
        (44, sit({"neck": ("Z", 10), "head": [("Z", 16), ("X", -3)]}, 6), drop),
        (56, sit({"neck": ("Z", 10), "head": [("Z", 16), ("X", -3)], "chest": ("X", -1)}, 0), drop),
        (76, sit({"head": [("Z", -4), ("X", 5)]}), drop),
        (96, sit(), drop)])


def export(rig, ob, path):
    bpy.ops.object.select_all(action="DESELECT")
    rig.select_set(True)
    ob.select_set(True)
    bpy.context.view_layer.objects.active = rig
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", use_selection=True,
                              export_apply=False, export_yup=True, export_animations=True,
                              export_animation_mode="ACTIONS", export_skins=True,
                              export_def_bones=False, export_force_sampling=True,
                              export_optimize_animation_size=False, export_optimize_animation_keep_anim_armature=True)
    tris = sum(len(p.vertices) - 2 for p in ob.data.polygons)
    print("wrote", os.path.basename(path), "tris", tris, "bones", len(rig.data.bones),
          "actions", [a.name for a in bpy.data.actions])


# More figures from a JSON cast file (v78: auto-read landmarks per sheet).
if os.environ.get("CAST_JSON"):
    import json
    CHARS = json.load(open(os.environ["CAST_JSON"]))
_sheets = {}
def sheet_for(c):
    path = os.path.join(HERE, c.get("sheet", SHEET))
    if path not in _sheets:
        _sheets[path] = np.array(Image.open(path).convert("RGBA"))
    return _sheets[path]
for key, c in CHARS.items():
    if ONLY and key not in ONLY:
        continue
    reset()
    sheet = sheet_for(c)
    V, F, S, Bk, fx, sy, rows, arm_prof, legs = build_volume(key, c, sheet)
    V, VT, parts = V
    ob, px = mesh_from_volume(key, c, V, F, S, fx, sy, rows)
    rigid = []          # (bone, first vertex, end) of each separate piece
    pieces = []
    if VT is not None:
        pieces.append(("tail", VT, 180))
    for part, VP in parts:
        if VP.sum() < 30:
            print("part", part.get("name"), "found nothing, skipped")
            continue
        pieces.append((part["bone"], VP, part.get("tris", 320)))
    for bone_name, VP, tr in pieces:
        try:
            pob, _ = mesh_from_volume(key + "_" + bone_name, c, VP, F, S, fx, sy, rows, tris=tr, smooth=False)
        except ValueError:
            print("piece on", bone_name, "too thin, skipped")
            continue
        nb = len(ob.data.vertices)
        bpy.ops.object.select_all(action="DESELECT")
        ob.select_set(True)
        pob.select_set(True)
        bpy.context.view_layer.objects.active = ob
        bpy.ops.object.join()
        rigid.append("%s:%d:%d" % (bone_name, nb, len(ob.data.vertices)))
        if bone_name == "tail":
            ob["tail_verts"] = list(range(nb, len(ob.data.vertices)))
    ob["rigid"] = rigid
    tex = os.path.join(OUT, "tpose_%s_atlas.png" % key)
    bake_texture(ob, c, F, S, Bk, px, arm_prof, tex)
    final = apply_warp(ob, c, make_warp(c, F, px, legs, arm_prof), F, S, px)
    material(ob, tex)
    rig = build_rig(key, c, F, S, px, "tail_front" in c, legs, final)
    bind(rig, ob)
    if c.get("torso_weights", True):
        torso_weights(ob, c, F, px)
    part_weights(rig, ob)
    animate(rig, "tail_front" in c, c.get("arm_bake", 0.0), arm_hang(rig, ob, c, F, px) if c.get("auto_hang") else 86.0)
    export(rig, ob, os.path.join(OUT, "tpose_%s.glb" % key))
