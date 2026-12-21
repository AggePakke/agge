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
                  height=1.84, armpit=146, torso=84, crotch=268, ankle=432, neck=86, arm_y=755,
                  shoulder=80, elbow=148, wrist=200),
    "billy": dict(front=(0, 480, 600, 1024), side=(600, 480, 900, 1024), back=(900, 480, 1536, 1024),
                  height=1.78, armpit=668, torso=86, crotch=830, ankle=955, neck=616, arm_y=746,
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
    # Voxel grid: X across (front image x), Y depth (side image x, front of
    # the body = larger side x), Z rows (front image rows).
    fx = np.arange(F.left, F.right + 1, VOX)
    sy = np.arange(S.left, S.right + 1, VOX)
    rows = np.arange(F.top, F.bottom + 1, VOX)
    V = np.zeros((len(rows), len(fx), len(sy)), np.float32)
    X = (fx + F.x0 - F.cx)[:, None]           # sheet px from the centre line
    Y = (sy + S.x0)[None, :].astype(np.float64)
    arm_band = (c["neck"] + 6, c["armpit"])
    for k, r in enumerate(rows):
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
        yc, b = (y0 + y1) / 2.0, max((y1 - y0) / 2.0, 1.0)
        side_ok = sr[sy][None, :]
        front_ok = fr[fx]
        # Runs of the front row (torso, legs, head).
        cols = np.flatnonzero(front_ok)
        if len(cols) == 0:
            continue
        runs = np.split(cols, np.flatnonzero(np.diff(cols) > 1) + 1)
        sheet_row = r + F.y0
        in_arm_band = arm_band[0] <= sheet_row <= arm_band[1]
        for run in runs:
            xs = X[run, 0]
            if in_arm_band:
                keep = np.abs(xs) <= c["torso"]
                run, xs = run[keep], xs[keep]
                if len(run) == 0:
                    continue
            a = max((xs.max() - xs.min()) / 2.0 + VOX * 0.5, 1.0)
            xc = (xs.max() + xs.min()) / 2.0
            p = 2.6 if sheet_row < c["crotch"] else 2.2
            inside = (np.abs((X[run] - xc) / a) ** p + np.abs((Y - yc) / b) ** p) <= 1.0
            V[k, run, :] = np.maximum(V[k, run, :], (inside & side_ok).astype(np.float32))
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
        z0, z1 = zc - h, zc + h
        dy = h * (0.75 if abs(X[j, 0]) > c["wrist"] else 0.95)   # flat hands
        for k, r in enumerate(rows):
            if z0 - 2 <= r <= z1 + 2 and col[r]:
                inside = (((Y[0] - c["arm_y"]) / dy) ** 2 + ((r - zc) / h) ** 2) <= 1.0
                V[k, j, :] = np.maximum(V[k, j, :], inside.astype(np.float32))
    if tail is not None:
        ftail, stail = tail
        tx0, ty0, tx1, ty1 = c["tail_front"]
        top_cols = np.flatnonzero(ftail[ty0 - F.y0 + 4])
        for k, r in enumerate(rows):
            srow = S.bottom - (F.bottom - r)
            ys = np.flatnonzero(stail[srow]) if 0 <= srow < stail.shape[0] else []
            if len(ys) == 0 or r + F.y0 < c["tail_top"]:
                continue
            yc = (ys.min() + ys.max()) / 2.0 + S.x0
            half = min((ys.max() - ys.min()) / 2.0, 9.0) + 1.0
            frow = ftail[r] if r + F.y0 >= ty0 else np.zeros_like(ftail[0])
            if r + F.y0 < ty0 + 4:
                frow = np.zeros_like(ftail[0])
                frow[top_cols] = True
            sel = frow[fx]
            inside = np.abs(Y[0] - yc) <= half
            V[k, sel, :] = np.maximum(V[k, sel, :], inside[None, :].astype(np.float32))
    return V, F, S, Bk, fx, sy, rows, arm_prof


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


def mesh_from_volume(key, c, V, F, S, fx, sy, rows):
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
    bm.to_mesh(me)
    bm.free()
    n0 = len(me.polygons)
    dec = ob.modifiers.new("dec", "DECIMATE")
    dec.ratio = TRIS / float(n0)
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


def build_rig(key, c, F, S, px, has_tail):
    """Bones at the joints read off the drawing (front view for x/z, side
    view for depth)."""
    fm = F.mask
    def P(sx, srow, sy=None):
        y = (sy if sy is not None else S.cx) - S.cx
        return Vector(((sx - F.cx) * px, -y * px, (F.bottom + F.y0 - srow) * px))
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
    bone("chest", P(cx, chest), P(cx, c["neck"] + 8), "spine", True)
    bone("neck", P(cx, c["neck"] + 8), P(cx, c["neck"] - 10), "chest", True)
    bone("head", P(cx, c["neck"] - 10), P(cx, top), "neck", True)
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
        hx = leg_x(c["crotch"] + 14, sg)
        kn_row = (c["crotch"] + c["ankle"]) // 2
        th0 = P(hx - sg * 6, hip)
        kn = P(leg_x(kn_row, sg), kn_row)
        an = P(leg_x(c["ankle"], sg), c["ankle"])
        # The foot runs forward to the toe (front of the side drawing).
        toe_y = S.right + S.x0 - 6
        ft = P(leg_x(c["ankle"], sg), F.bottom + F.y0 - 4, toe_y)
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


def animate(rig, has_tail):
    bones = rig.data.bones
    # Leg spread of the T-pose: angle of the thigh..ankle line from vertical.
    def spread(side):
        d = bones["shin" + side].tail_local - bones["thigh" + side].head_local
        return math.degrees(math.atan2(abs(d.x), -d.z)), d.length
    phi, leg = spread(".L")
    close = phi - 4.0                            # feet a little apart
    lift = leg * (math.cos(math.radians(phi - close)) - math.cos(math.radians(phi)))

    def stand(arm_down=74.0, extra=None, fwd=(0.0, 0.0), elbow=(8.0, 8.0)):
        p = {"thigh.L": ("Y", close), "thigh.R": ("Y", -close),
             "foot.L": ("Y", -close), "foot.R": ("Y", close),
             "shoulder.L": ("Y", 10), "shoulder.R": ("Y", -10),
             "upperarm.L": [("Y", arm_down - 10), ("X", -fwd[0])],
             "upperarm.R": [("Y", -(arm_down - 10)), ("X", -fwd[1])],
             "forearm.L": ("Z", -elbow[0]), "forearm.R": ("Z", elbow[1])}
        if extra:
            p.update(extra)
        return p
    up = {"root": (0, 0, lift)}

    def tail(deg):
        return {"tail": ("Z", deg), "tail_tip": ("Z", deg * 0.8)} if has_tail else {}

    action(rig, "Idle", [
        (1, stand(extra=tail(0)), up),
        (24, stand(extra=dict({"chest": ("X", -2.5), "head": ("Z", 9), "neck": ("X", 3)}, **tail(10))), up),
        (48, stand(extra=dict({"chest": ("X", 0.5), "head": ("Z", -6)}, **tail(-8))), up),
        (72, stand(extra=tail(0)), up)])
    # Right hand raised beside the head, the forearm swinging.
    def wave(sw):
        return stand(extra={"upperarm.R": [("Y", 30), ("X", -10)], "forearm.R": [("Y", 75 + sw)],
                            "hand.R": ("Y", sw * 0.5), "head": ("Z", -6)})
    action(rig, "Wave", [
        (1, stand(), up), (12, wave(0), up), (20, wave(-25), up), (28, wave(15), up),
        (36, wave(-25), up), (48, stand(), up)], loop=False)
    # Hands out to the warmth, rubbing.
    def warm(d):
        return stand(arm_down=62, fwd=(48, 48), elbow=(62 + d, 62 - d),
                     extra={"chest": ("X", -6), "head": ("X", -8)})
    action(rig, "WarmHands", [(1, warm(0), up), (8, warm(10), up), (16, warm(0), up),
                              (24, warm(10), up), (32, warm(0), up)])
    # Sitting: thighs forward, shins down, hands on the knees.
    def sit(extra=None):
        p = stand(arm_down=70, fwd=(30, 30), elbow=(30, 30))
        p.update({"thigh.L": [("Y", phi - 8), ("X", -88)], "thigh.R": [("Y", -(phi - 8)), ("X", -88)],
                  "shin.L": ("X", 88), "shin.R": ("X", 88),
                  "foot.L": ("Y", -(phi - 8)), "foot.R": ("Y", phi - 8),
                  "chest": ("X", -4)})
        p.update(tail(25))
        if extra:
            p.update(extra)
        return p
    drop = {"root": (0, 0.02, -leg * 0.48)}
    action(rig, "Sit", [(1, sit(), drop), (40, sit({"chest": ("X", -1), "head": ("Z", 7)}), drop), (80, sit(), drop)])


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


sheet = np.array(Image.open(SHEET).convert("RGBA"))
for key, c in CHARS.items():
    if ONLY and key not in ONLY:
        continue
    reset()
    V, F, S, Bk, fx, sy, rows, arm_prof = build_volume(key, c, sheet)
    ob, px = mesh_from_volume(key, c, V, F, S, fx, sy, rows)
    tex = os.path.join(OUT, "tpose_%s_atlas.png" % key)
    offs, size = make_atlas(F, S, Bk, tex)
    uv_by_view(ob, c, F, S, Bk, px, offs, size, arm_prof)
    material(ob, tex)
    rig = build_rig(key, c, F, S, px, "tail_front" in c)
    bind(rig, ob)
    clean_weights(ob, c, F, px)
    animate(rig, "tail_front" in c)
    export(rig, ob, os.path.join(OUT, "tpose_%s.glb" % key))
