"""Read the joints and sizes of every figure off its T-pose sheet
(front/side/back views), in sheet pixels, for build_tpose.py.
Writes cast.json and a debug overlay per figure."""
import numpy as np, json, os
from PIL import Image, ImageDraw
from scipy import ndimage
from skimage import filters

HERE = os.path.dirname(os.path.abspath(__file__))
B = json.load(open(os.path.join(HERE, "boxes.json")))

# name, sheet, row (0 top / 1 bottom), height (m), extra settings
CAST = [
    ("thin_man", 1, 0, 1.90, {'shoulder_in': 0.1, 'arm_in_h': 0.03}),
    ("leopard_lady", 2, 0, 1.68, {'shoulder_in': 0.08, 'arm_in_h': 0.02}),
    ("mechanic", 2, 1, 1.62, {'shoulder_in': 0.1, 'arm_in_h': 0.025}),
    ("grandma", 3, 0, 1.55, {'shoulder_in': 0.12, 'arm_in_h': 0.03, 'round_shoulders': 10}),
    ("bodybuilder", 3, 1, 1.88, {'shoulder_in': 0.03, 'arm_in_h': 0.01, 'head_w': 30.0, 'neck_w': 26.0, 'neck_d': 26.0}),
    ("hunter", 4, 0, 1.76, {'shoulder_in': 0.08, 'arm_in_h': 0.02}),
    ("beanie_kid", 4, 1, 1.72, {'shoulder_in': 0.12, 'arm_in_h': 0.03, 'round_shoulders': 10}),
    ("goth", 5, 0, 1.70, {'shoulder_in': 0.08, 'arm_in_h': 0.02}),
    ("biker", 5, 1, 1.86, {'shoulder_in': 0.06, 'arm_in_h': 0.015}),
    ("asha", 6, 0, 1.58, {'shoulder_in': 0.1, 'arm_in_h': 0.025}),
    ("trucker", 6, 1, 1.80, {'shoulder_in': 0.09, 'arm_in_h': 0.02, 'round_shoulders': 10}),
    ("mira", 7, 0, 1.66, {'shoulder_in': 0.12, 'arm_in_h': 0.03, 'round_shoulders': 10}),
    ("older_man", 7, 1, 1.78, {'shoulder_in': 0.12, 'arm_in_h': 0.03, 'round_shoulders': 10}),
    ("nurse", 8, 0, 1.68, {'shoulder_in': 0.1, 'arm_in_h': 0.025}),
    ("teen", 8, 1, 1.60, {'shoulder_in': 0.1, 'arm_in_h': 0.025}),
]

# Chin and neck read by eye on the head close-ups (sheet rows to add).
FIX = {"thin_man": (6, 10), "leopard_lady": (20, 33), "mechanic": (11, 17), "grandma": (30, 30),
       "bodybuilder": (29, 35), "hunter": (33, 36), "beanie_kid": (31, 33), "goth": (-23, -10),
       "biker": (27, 31), "asha": (12, 12), "trucker": (37, 43), "mira": (22, 22),
       "older_man": (12, 12), "nurse": (39, 39), "teen": (29, 29)}

def parts_for(name, c):
    """Hair, caps and other accessories: separate pieces on their own bone
    (rules 11 and 21), picked by colour from the back and side drawings."""
    T, H, chin, neck = c["top_row"], c["fig_h"], c["chin"], c["neck"]
    hair = lambda **k: dict(name="hair", bone="head", **k)
    P = {
        "thin_man": [hair(rows=[T, chin], lum=95)],
        "leopard_lady": [hair(rule="color", ref=[200, 165, 100], tol=60, rows=[T, neck + 4])],
        "mechanic": [hair(rule="color", ref=[165, 80, 40], tol=55, rows=[T, c["armpit"] + 40])],
        "grandma": [hair(rule="color", ref=[165, 160, 160], tol=45, rows=[T, neck])],
        "hunter": [dict(name="cap", bone="head", rule="color", ref=[200, 100, 45], tol=60, rows=[T, chin - int(0.03 * H)])],
        "beanie_kid": [dict(name="beanie", bone="head", rule="band", rows=[T, T + int(0.055 * H)])],
        "goth": [hair(rule="dark", lum=55, rows=[T, c["armpit"] + int(0.12 * H)])],
        "biker": [dict(name="cap", bone="head", rule="color", ref=[150, 50, 45], tol=55, rows=[T, chin - int(0.04 * H)])],
        "asha": [hair(rule="dark", lum=70, rows=[T, chin - int(0.02 * H)]),
                 dict(name="scarf", bone="chest", rule="color", ref=[110, 125, 50], tol=50, source="front",
                      rows=[neck - 6, c["armpit"] + int(0.12 * H)])],
        "trucker": [dict(name="cap", bone="head", rule="band", rows=[T, T + int(0.045 * H)])],
        "older_man": [hair(rule="color", ref=[175, 172, 165], tol=60, rows=[T, chin - int(0.03 * H)])],
        "nurse": [hair(rule="dark", lum=95, rows=[T, T + int(0.45 * (chin - T))])],
        "teen": [dict(name="backpack", bone="chest", rule="color", ref=[130, 115, 70], tol=45,
                      rows=[c["armpit"] - int(0.06 * H), c["crotch"] - int(0.02 * H)],
                      side_max=int(c["side_mid"]))],
    }
    return P.get(name, [])

def runs_of(row):
    cols = np.flatnonzero(row)
    if len(cols) == 0:
        return []
    return [q for q in np.split(cols, np.flatnonzero(np.diff(cols) > 1) + 1) if len(q) > 2]

def view_boxes(sheet, half):
    bx = [b for b in B[str(sheet)]]
    a = np.array(Image.open(os.path.join(HERE, "sheets", "sheet%d.png" % sheet)))
    H, W = a.shape[:2]
    if sheet == 1:
        ysplit = (0, H)
    else:
        top = [b for b in bx if b[3] < H * 0.6]
        bot = [b for b in bx if b[1] > H * 0.4]
        cut = (max(b[3] for b in top) + min(b[1] for b in bot)) // 2 if top and bot else H // 2
        ysplit = (0, cut) if half == 0 else (cut, H)
    # column splits from the boxes of the top row of figures
    row = sorted([b for b in bx if (b[1] < H * 0.4) or sheet == 1], key=lambda b: b[0])
    fronts = row[0]; sides = row[1]; backs = row[-1]
    c1 = (fronts[2] + sides[0]) // 2
    c2 = (sides[2] + backs[0]) // 2
    y0, y1 = ysplit
    return a, (0, y0, c1, y1), (c1, y0, c2, y1), (c2, y0, W, y1)

def mask_of(a, box):
    x0, y0, x1, y1 = box
    m = a[y0:y1, x0:x1, 3] > 128
    lab, n = ndimage.label(m)
    if n > 1:
        s = ndimage.sum(m, lab, range(1, n + 1))
        m = lab == (np.argmax(s) + 1)
    return m

def measure(name, sheet, half, height, extra):
    a, fb, sb, bb = view_boxes(sheet, half)
    fm = mask_of(a, fb); sm = mask_of(a, sb)
    fm = filters.gaussian(fm.astype(float), 2.0) > 0.5
    sm = filters.gaussian(sm.astype(float), 2.0) > 0.5
    x0, y0 = fb[0], fb[1]
    ys, xs = np.nonzero(fm)
    T, Bt = ys.min(), ys.max(); H = Bt - T
    ext = np.array([(np.ptp(np.flatnonzero(fm[r])) if fm[r].any() else 0) for r in range(fm.shape[0])])
    upper = np.arange(T, T + int(0.5 * H))
    mx = ext[upper].max()
    band = upper[ext[upper] > 0.7 * mx]
    arm_top, armpit_guess = band.min(), band.max()
    # centre line: middle of the run under the arms
    def centre_run(r, cx):
        for q in runs_of(fm[r]):
            if q[0] <= cx <= q[-1]:
                return q
        return None
    cx0 = (xs.min() + xs.max()) / 2.0
    # armpit: below the arm band, the first row where the torso run is narrow
    # armpit: going down from the arm band, the first row where the centre
    # run has let go of the arms (its half width under 45 % of the span)
    span = mx / 2.0
    armpit = armpit_guess
    r0 = arm_top
    for r in range(arm_top, T + int(0.5 * H)):
        q = centre_run(r, cx0)
        if q is not None and (q[-1] - q[0]) / 2.0 > 0.8 * span:
            r0 = r; break
    for r in range(r0, T + int(0.5 * H)):
        q = centre_run(r, cx0)
        if q is not None and (q[-1] - q[0]) / 2.0 < 0.42 * span:
            armpit = r; break
    q = centre_run(armpit + 4, cx0)
    torso_half = (q[-1] - q[0]) / 2.0 if q is not None else 0.12 * H
    cx = (q[0] + q[-1]) / 2.0 if q is not None else cx0
    # neck: narrowest centre run between the head top and the arm top
    hw_ = []
    for r in range(T + 3, T + int(0.13 * H)):
        q = centre_run(r, cx0)
        hw_.append((q[-1] - q[0]) if q is not None else 0)
    head_mid = T + 3 + int(np.argmax(hw_))
    lo, hi = head_mid + int(0.03 * H), arm_top - 1
    est = T + 0.19 * H
    wid = []
    for r in range(lo, hi):
        q = centre_run(r, cx)
        wid.append((q[-1] - q[0]) if q is not None else 999)
    wid = np.array(wid)
    neck = lo + int(np.argmin(wid)) if len(wid) else int(est)
    if wid.min() > 0.6 * 2 * torso_half:
        neck = int(est)
    neck = min(neck, arm_top - 3)
    chin = int(neck - 0.02 * H)
    qh = centre_run(int(T + 0.5 * (chin - T)), cx)
    head_w = (min(cx - qh[0], qh[-1] - cx) if qh is not None else 0.06 * H)
    qn = centre_run(neck, cx)
    neck_w = max(0.6 * ((qn[-1] - qn[0]) / 2.0 if qn is not None else head_w), 0.35 * head_w)
    neck_w = min(neck_w, 0.75 * head_w)
    # crotch: going down from the armpit, centre column empty for good
    crotch = None
    for r in range(armpit + 10, Bt - int(0.2 * H)):
        if not fm[r, int(round(cx))] and not fm[min(r + 6, Bt), int(round(cx))]:
            crotch = r; break
    if crotch is None:
        crotch = int(T + 0.5 * H)
    ankle = int(Bt - 0.09 * H)
    waist = int(armpit + 0.6 * (crotch - armpit))
    # arm reach
    tip = max(cx - np.flatnonzero(fm[arm_top:armpit + 1].any(0)).min(),
              np.flatnonzero(fm[arm_top:armpit + 1].any(0)).max() - cx)
    shoulder = torso_half - 3
    wrist = tip - 0.075 * H
    elbow = shoulder + 0.55 * (wrist - shoulder)
    # side view
    sx0, sy0 = sb[0], sb[1]
    sys_, sxs = np.nonzero(sm)
    SB = sys_.max()
    def srow(fr):   # front row -> side row (same height above the soles)
        return SB - (Bt - fr)
    def side_mid(fr):
        r = srow(fr)
        c = np.flatnonzero(sm[r])
        return ((c.min() + c.max()) / 2.0 + sx0, (c.max() - c.min()) / 2.0) if len(c) else (None, None)
    nmid, nhalf = side_mid(neck)
    hmid, hhalf = side_mid(int(T + 0.55 * (chin - T)))
    amid, _ = side_mid(int((arm_top + armpit) / 2))
    cmid, _ = side_mid(int((armpit + crotch) / 2))
    c = dict(
        sheet="../v78_cast/sheets/sheet%d.png" % sheet,
        front=list(fb), side=list(sb), back=list(bb), height=height,
        armpit=int(armpit + y0), torso=round(float(torso_half), 1), crotch=int(crotch + y0),
        ankle=int(ankle + y0), neck=int(neck + y0), chin=int(chin + y0), waist=int(waist + y0),
        arm_y=round(float(cmid), 1), neck_y=round(float(cmid if nmid is None else 0.5 * (nmid + cmid)), 1),
        head_w=round(float(head_w), 1), head_d=round(float(hhalf * 2 * 0.95), 1),
        neck_w=round(float(neck_w), 1), neck_d=round(float(max(min(nhalf * 0.8, hhalf * 0.6), 6)), 1),
        jaw=0.5, foot_w=round(float(0.036 * H), 1), arm_bake=66, head_merge=True,
        hand_len=round(float(0.046 * H), 1), shoulder=round(float(shoulder), 1),
        elbow=round(float(elbow), 1), wrist=round(float(wrist), 1),
        hip_k=0.85, thigh_c=0.85, leg_splay=4.0, hip_in=0.03, round_shoulders=8, leg_k=1.08,
        straight_back=True, palm=True, bend_bake=True, shoulder_r=0.045, side_arm_skip=True, face_clear=0.8, smooth_normals=4, mc_smooth=3, auto_hang=True,
        face_reach=1.5,
    )
    c["top_row"] = int(T + y0); c["fig_h"] = int(H); c["side_mid"] = round(float(cmid), 1)
    dc, dn = FIX.get(name, (0, 0))
    c["chin"] += int(round(dc)); c["neck"] += int(round(dn))
    c["parts"] = parts_for(name, c)
    c.update(extra)
    # Body type: shoulder joints in by a share of the figure height (px).
    c["arm_in"] = round(c.pop("arm_in_h", 0.02) * H, 1)
    # debug overlay
    im = Image.fromarray(a[fb[1]:fb[3], fb[0]:fb[2]]).convert("RGB")
    d = ImageDraw.Draw(im)
    for k, col in (("neck", "red"), ("chin", "orange"), ("armpit", "blue"), ("waist", "cyan"), ("crotch", "magenta"), ("ankle", "green")):
        yy = c[k] - y0; d.line([(0, yy), (im.width, yy)], fill=col, width=2)
    for k in ("torso", "shoulder", "elbow", "wrist", "head_w"):
        for s in (-1, 1):
            xx = cx + s * c[k]; d.line([(xx, T), (xx, T + 0.5 * H)], fill="yellow", width=1)
    return c, im

if __name__ == "__main__":
    out = {}
    ims = []
    for name, sheet, half, h, extra in CAST:
        c, im = measure(name, sheet, half, h, extra)
        out[name] = c
        ims.append(im.resize((im.width * 300 // im.height, 300)))
        print(name, {k: c[k] for k in ("armpit", "neck", "chin", "crotch", "torso", "head_w", "wrist")})
    json.dump(out, open(os.path.join(HERE, "cast.json"), "w"), indent=1)
    W = sum(i.width for i in ims[:8]); 
    sheet = Image.new("RGB", (max(sum(i.width for i in ims[:8]), sum(i.width for i in ims[8:])), 600), "white")
    x = 0
    for i in ims[:8]: sheet.paste(i, (x, 0)); x += i.width
    x = 0
    for i in ims[8:]: sheet.paste(i, (x, 300)); x += i.width
    sheet.save("/tmp/lm.png")
