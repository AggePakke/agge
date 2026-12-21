# v77b (Agge 2026-12-21 14:12Z): the PS1 passengers need a skeleton and a rig
# so they can use their limbs, clearer faces, and a believable side profile.
#
# Same idea as build_ps1.py (the model comes from Codex's own sprite), but the
# body is cut into PS1-style rigid parts: head, torso, upper and lower arms,
# hands, thighs, shins, feet. Each part is a small loft of 8-sided rings fitted
# to its piece of the silhouette, every vertex belongs to exactly one bone
# (rigid skinning, like the PS1), and a 17-bone armature drives it. Four short
# actions prove it: Idle, Wave, WarmHands, Sit.
#
# Run: /opt/assetpipe/venv/bin/python build_rigged.py <game_root> <out_dir> [names]
import sys, os, math
import bpy, bmesh
import numpy as np
from mathutils import Vector, Matrix, Euler, Quaternion
from PIL import Image, ImageEnhance, ImageFilter

args = [a for a in sys.argv if not a.endswith(".py")]
GAME, OUT = sys.argv[sys.argv.index(next(a for a in sys.argv if a.endswith("build_rigged.py"))) + 1:][:2]
ONLY = sys.argv[sys.argv.index(next(a for a in sys.argv if a.endswith("build_rigged.py"))) + 3:]
os.makedirs(os.path.join(OUT, "tex"), exist_ok=True)

# Landmarks per sprite, as fractions of the figure's height (top = 0):
# neck, shoulder, hand (end of sleeve), split (legs part), ankle; arm = arm
# width as a fraction of the widest row. Read off the sprite rows.
PEOPLE = {
    "mira":      dict(sprite="passenger_mira", height=1.68, neck=0.17, shoulder=0.21, hand=0.52, split=0.71, ankle=0.93, arm=0.21),
    "older_man": dict(sprite="passenger_older_man", height=1.80, neck=0.155, shoulder=0.19, hand=0.53, split=0.67, ankle=0.93, arm=0.20),
    "asha":      dict(sprite="passenger_asha", height=1.70, neck=0.145, shoulder=0.18, hand=0.53, split=0.635, ankle=0.93, arm=0.21),
    "trucker":   dict(sprite="passenger_trucker", height=1.80, neck=0.155, shoulder=0.19, hand=0.56, split=0.67, ankle=0.93, arm=0.20),
}


def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def dilate(img, passes=8):
    a = np.array(img).astype(np.int32)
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
    return Image.fromarray(a.astype(np.uint8))


def row_span(mask, y):
    xs = np.flatnonzero(mask[y])
    return (int(xs[0]), int(xs[-1])) if len(xs) else None


def leg_runs(mask, y, cx):
    """Left and right leg spans in a row: pixels each side of the centre gap."""
    xs = np.flatnonzero(mask[y])
    if not len(xs):
        return None, None
    l = xs[xs < cx]
    r = xs[xs >= cx]
    return ((int(l[0]), int(l[-1])) if len(l) else None, (int(r[0]), int(r[-1])) if len(r) else None)


class Builder:
    """Collects rigid parts into one bmesh with a deform group per bone."""

    def __init__(self, w, h, px, atlas_w):
        self.bm = bmesh.new()
        self.uv = self.bm.loops.layers.uv.new("UV")
        self.dl = self.bm.verts.layers.deform.verify()
        self.w, self.h, self.px, self.W = w, h, px, atlas_w
        self.groups = []
        self.ring_of = {}
        self.skin = set()

    def gid(self, bone):
        if bone not in self.groups:
            self.groups.append(bone)
        return self.groups.index(bone)

    def ring(self, cx_px, hw_px, z, hd, boxy, fy, bone):
        px = self.px
        cx = (cx_px - self.w / 2) * px
        hw = max(hw_px * px, px * 1.2)
        out = []
        for k in range(8):
            a = (k + 0.5) / 8 * math.tau
            c, s = math.cos(a), math.sin(a)
            if boxy > 0:
                m = max(abs(c), abs(s))
                c = c * (1 - boxy) + c / m * boxy
                s = s * (1 - boxy) + s / m * boxy
            v = self.bm.verts.new((cx + c * hw, s * hd + fy, z))
            v[self.dl][self.gid(bone)] = 1.0
            self.ring_of[v] = (cx, hw)
            out.append(v)
        return out

    def part(self, rows, span_fn, depth_fn, bone, boxy=0.0, fwd_fn=lambda f: 0.0, skin=False):
        """rows: list of pixel rows top->bottom; span_fn(y) -> (x0, x1) or None."""
        rings = []
        for i, y in enumerate(rows):
            sp = span_fn(y)
            if sp is None:
                continue
            x0, x1 = sp
            f = i / max(1, len(rows) - 1)
            hw = (x1 - x0 + 1) / 2
            hd = depth_fn(f, hw * self.px)
            z = (self.h - 1 - y) * self.px
            rings.append(self.ring((x0 + x1 + 1) / 2, hw, z, hd, boxy, -fwd_fn(f), bone))
        if len(rings) < 2:
            return
        faces = []
        for a, b in zip(rings, rings[1:]):
            for k in range(8):
                j = (k + 1) % 8
                faces.append(self.bm.faces.new((a[k], a[j], b[j], b[k])))
        faces.append(self.bm.faces.new(rings[0]))
        faces.append(self.bm.faces.new(rings[-1][::-1]))
        if skin:
            self.skin.update(faces)

    def finish(self, name, tex_path, skin_u):
        bm = self.bm
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        px, w, h, W = self.px, self.w, self.h, self.W
        inset = 3.0 * px
        for face in bm.faces:
            back = face.normal.y > 0.25
            side = abs(face.normal.x) > abs(face.normal.y) * 1.2
            for loop in face.loops:
                co = loop.vert.co
                if face in self.skin:
                    loop[self.uv].uv = (skin_u, 0.5 + (co.z * 3.0) % 0.2)
                    continue
                x = co.x
                cx, hw = self.ring_of.get(loop.vert, (x, 1.0))
                lim = max(hw - inset, 0.0)
                if side or abs(x - cx) > lim:
                    x = cx + max(-lim, min(lim, x - cx))
                ix = min(max(x / px + w / 2, 0.0), w - 0.01)
                u = (2 * w - ix) / W if back else ix / W
                v = min(max(co.z / (h * px), 0.0), 1.0)
                loop[self.uv].uv = (u, v)
        me = bpy.data.meshes.new(name)
        bm.to_mesh(me)
        bm.free()
        for p in me.polygons:
            p.use_smooth = False
        ob = bpy.data.objects.new(name, me)
        bpy.context.collection.objects.link(ob)
        for g in self.groups:
            ob.vertex_groups.new(name=g)
        m = bpy.data.materials.new(name)
        m.use_nodes = True
        t = m.node_tree.nodes.new("ShaderNodeTexImage")
        t.image = bpy.data.images.load(tex_path)
        t.interpolation = "Closest"
        bsdf = m.node_tree.nodes["Principled BSDF"]
        bsdf.inputs["Roughness"].default_value = 1.0
        m.node_tree.links.new(t.outputs["Color"], bsdf.inputs["Base Color"])
        me.materials.append(m)
        return ob


def make_atlas(key, img, neck_px):
    """Front sprite with a clearer face, a back version (hair over the face,
    darker, mirrored), and a skin swatch for the hands."""
    w, h = img.size
    a = np.array(img)
    alpha = a[..., 3] > 110
    # Skin: the middle of the face, a little below the eyes.
    fy0, fy1 = int(neck_px * 0.45), int(neck_px * 0.75)
    cols = np.flatnonzero(alpha[fy0])
    cx = (cols[0] + cols[-1]) // 2 if len(cols) else w // 2
    patch = a[fy0:fy1, max(0, cx - 3):cx + 3, :3].reshape(-1, 3)
    skin = patch.mean(0)
    # Face: more contrast and a touch of light so it reads at low resolution.
    front = img.copy()
    face = front.crop((0, 0, w, neck_px))
    fa = face.getchannel("A")
    face = ImageEnhance.Contrast(face.convert("RGB")).enhance(1.25)
    face = ImageEnhance.Color(face).enhance(0.8)
    face = ImageEnhance.Brightness(face).enhance(1.05)
    face = face.filter(ImageFilter.UnsharpMask(radius=1, percent=90, threshold=2)).convert("RGBA")
    face.putalpha(fa)
    front.paste(face, (0, 0))
    front = dilate(front)
    back = img.transpose(Image.FLIP_LEFT_RIGHT)
    b = np.array(back).astype(np.int32)
    balpha = b[..., 3] > 110
    top = [y for y in range(h) if balpha[y].any()][:4]
    hair = b[top][balpha[top]][:, :3].mean(0)
    rng = np.random.default_rng(3)
    region = balpha[:neck_px]
    noise = rng.integers(-12, 12, (neck_px, w, 1))
    hb = np.clip(hair[None, None, :] * 0.9 + noise, 0, 255)
    b[:neck_px][region, :3] = hb[region]
    b[..., :3] = (b[..., :3] * 0.82).astype(np.int32)
    back = dilate(Image.fromarray(b.clip(0, 255).astype(np.uint8)))
    W = 2 * w + 8
    at = Image.new("RGB", (W, h))
    at.paste(front.convert("RGB"), (0, 0))
    at.paste(back.convert("RGB"), (w, 0))
    sw = np.clip(skin[None, None, :] + np.random.default_rng(4).integers(-8, 8, (h, 8, 1)), 0, 255).astype(np.uint8)
    # Knuckle shade at the bottom of the swatch.
    at.paste(Image.fromarray(sw), (2 * w, 0))
    path = os.path.join(OUT, "tex", "rig_%s.png" % key)
    at.save(path)
    return path, W, (2 * w + 4) / W


def build_person(key, cfg):
    reset()
    img = Image.open(os.path.join(GAME, "art", cfg["sprite"] + ".png")).convert("RGBA")
    bb = img.getbbox()
    img = img.crop((0, bb[1], img.width, bb[3]))
    w, h = img.size
    mask = np.array(img)[..., 3] > 110
    px = cfg["height"] / h
    Y = lambda f: int(round(f * (h - 1)))
    neck, sho, hand, split, ankle = Y(cfg["neck"]), Y(cfg["shoulder"]), Y(cfg["hand"]), Y(cfg["split"]), Y(cfg["ankle"])
    tex, W, skin_u = make_atlas(key, img, neck)
    B = Builder(w, h, px, W)
    widest = max((row_span(mask, y)[1] - row_span(mask, y)[0]) for y in range(h) if row_span(mask, y))
    aw = int(round(widest * cfg["arm"]))
    split_span = row_span(mask, split)
    cxp = (split_span[0] + split_span[1]) / 2
    band = 8

    def rows(a, b, step=band):
        r = list(range(a, b, step))
        if not r or r[-1] != b:
            r.append(b)
        return r

    # Head: a boxy, slightly larger block with a flat front for the face.
    head_rows = rows(0, neck + 2, 5)
    B.part(head_rows, lambda y: row_span(mask, y) or row_span(mask, min(y + 2, h - 1)),
           lambda f, hw: hw * 0.95, "head", boxy=0.5)
    # Neck/collar into the chest, then the torso without the arms.
    def torso_span(y):
        sp = row_span(mask, y)
        if sp is None:
            return None
        x0, x1 = sp
        if sho <= y <= hand:
            return (x0 + aw, x1 - aw)
        return sp
    # Depth from a smoothed width so a widening hem doesn't bulge sideways.
    tw = {}
    for y in range(neck, split + 1):
        sp = torso_span(y)
        if sp:
            tw[y] = (sp[1] - sp[0] + 1) / 2 * px
    def smooth_hw(y, r=10):
        vals = [tw[k] for k in range(y - r, y + r + 1) if k in tw]
        return sum(vals) / len(vals)
    trows = rows(neck - 2, split + 4)
    torso_depth = {}
    for y in trows:
        f = (y - neck) / max(1, split - neck)
        base = min(smooth_hw(min(max(y, neck), split)), 0.24)
        torso_depth[y] = base * (0.62 if f < 0.75 else 0.62 - (f - 0.75) * 0.4)
    it = iter(trows)
    B.part(rows(neck - 2, sho, 4), torso_span, lambda f, hw: min(hw, 0.2) * 0.72, "chest", boxy=0.25)
    B.part(rows(sho, (sho + split) // 2), torso_span, lambda f, hw: min(hw, 0.22) * 0.74, "chest", boxy=0.25)
    B.part(rows((sho + split) // 2, split + 4), torso_span, lambda f, hw: min(hw, 0.22) * (0.74 - 0.14 * f), "spine", boxy=0.25)
    # Arms: the outer strips, upper arm to the elbow, forearm to the cuff.
    elbow = (sho + hand) // 2
    for side, bone in (("R", ".R"), ("L", ".L")):
        def arm_span(y, side=side):
            sp = row_span(mask, y)
            if sp is None:
                return None
            x0, x1 = sp
            return (x0, x0 + aw) if side == "R" else (x1 - aw, x1)
        B.part(rows(sho + 2, elbow), arm_span, lambda f, hw: hw * 0.9, "upperarm" + bone)
        B.part(rows(elbow, hand), arm_span, lambda f, hw: hw * 0.85, "forearm" + bone)
        sp = arm_span(hand)
        hc = (sp[0] + sp[1]) / 2
        hhw = aw * 0.32
        hl = int(0.065 * h)
        B.part(rows(hand - 1, hand + hl, 3), lambda y, hc=hc, hhw=hhw: (int(hc - hhw), int(hc + hhw)),
               lambda f, hw: hw * 0.75 * (1 - 0.3 * f), "hand" + bone, boxy=0.5, skin=True)
    # Legs: thighs start hidden under the coat so a bent leg leaves no gap.
    knee = (split + ankle) // 2
    hip_top = split - int(0.07 * h)
    for idx, bone in ((0, ".R"), (1, ".L")):
        def leg_span(y, idx=idx):
            yy = max(y, split + 1)
            l, r = leg_runs(mask, yy, cxp)
            sp = (l, r)[idx]
            if sp is None:
                return None
            if sp[1] - sp[0] > aw * 2:  # boots flare; keep it a leg
                c = (sp[0] + sp[1]) / 2
                sp = (int(c - aw), int(c + aw))
            return sp
        B.part(rows(hip_top, knee), leg_span, lambda f, hw: hw * 0.95, "thigh" + bone)
        B.part(rows(knee, ankle), leg_span, lambda f, hw: hw * 0.95, "shin" + bone)
        # Foot: a boot, longer than it is wide, toe forward, heel under the leg.
        fs = [leg_span(y) for y in range(ankle, h)]
        fs = [s for s in fs if s]
        fx0 = min(s[0] for s in fs)
        fx1 = max(s[1] for s in fs)
        fhw = (fx1 - fx0 + 1) / 2 * px
        B.part(rows(ankle, h - 1, 3), lambda y, a=fx0, b=fx1: (a, b),
               lambda f, hw: max(hw, 0.05) * (1.0 + 0.9 * f), "foot" + bone, boxy=0.7,
               fwd_fn=lambda f, fhw=fhw: max(fhw, 0.05) * 0.85 * f)
    ob = B.finish("Person_" + key, tex, skin_u)
    # ---------------- the armature
    P = lambda xp, y: Vector(((xp - w / 2) * px, 0.0, (h - 1 - y) * px))
    arm_d = bpy.data.armatures.new("Rig_" + key)
    rig = bpy.data.objects.new("Rig_" + key, arm_d)
    bpy.context.collection.objects.link(rig)
    bpy.context.view_layer.objects.active = rig
    bpy.ops.object.mode_set(mode="EDIT")
    eb = arm_d.edit_bones
    def bone(name, head, tail, parent=None):
        b = eb.new(name)
        b.head, b.tail = head, tail
        b.roll = 0.0
        if parent:
            b.parent = eb[parent]
            b.use_connect = False
        return b
    hip_z = (h - 1 - split) * px + 0.05
    bone("root", Vector((0, 0, 0)), Vector((0, 0.25, 0)))
    bone("hips", Vector((0, 0, hip_z)), Vector((0, 0, hip_z + 0.12)), "root")
    mid = (split + sho) // 2
    bone("spine", Vector((0, 0, hip_z + 0.12)), P(w / 2, mid) * Vector((0, 0, 1)), "hips")
    bone("chest", P(w / 2, mid) * Vector((0, 0, 1)), P(w / 2, neck) * Vector((0, 0, 1)), "spine")
    bone("neck", P(w / 2, neck) * Vector((0, 0, 1)), P(w / 2, neck - 4) * Vector((0, 0, 1)), "chest")
    bone("head", P(w / 2, neck - 4) * Vector((0, 0, 1)), Vector((0, 0, cfg["height"] + 0.02)), "neck")
    sp = row_span(mask, sho + 4)
    for side, sx in ((".R", sp[0] + aw / 2), (".L", sp[1] - aw / 2)):
        bone("upperarm" + side, P(sx, sho + 2), P(sx, elbow), "chest")
        bone("forearm" + side, P(sx, elbow), P(sx, hand), "upperarm" + side)
        bone("hand" + side, P(sx, hand), P(sx, hand + int(0.065 * h)), "forearm" + side)
    for idx, side in ((0, ".R"), (1, ".L")):
        l, r = leg_runs(mask, split + 3, cxp)
        s = (l, r)[idx]
        lx = (s[0] + s[1]) / 2
        bone("thigh" + side, P(lx, hip_top + 4), P(lx, knee), "hips")
        bone("shin" + side, P(lx, knee), P(lx, ankle), "thigh" + side)
        ft = P(lx, h - 4)
        bone("foot" + side, P(lx, ankle), ft + Vector((0, -0.16, 0)), "shin" + side)
    bpy.ops.object.mode_set(mode="OBJECT")
    # "spine" etc. already lie on the centre line; the chest part belongs to chest.
    ob.parent = rig
    mod = ob.modifiers.new("Armature", "ARMATURE")
    mod.object = rig
    return rig, ob


# ---------------- small actions, keyed as rotations about rest-pose axes
def key_pose(rig, frame, rots, loc=None):
    """rots: {bone: (axis 'X'|'Y'|'Z', degrees) or list of them} in the rig's
    rest space; loc: {bone: world offset}. Unlisted bones go back to rest."""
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


def animate(rig, height):
    # Breathing and a look round. Arms in pockets don't move much.
    action(rig, "Idle", [
        (1, {}, None),
        (24, {"chest": ("X", -2.5), "head": ("Z", 9), "neck": ("X", 3)}, None),
        (48, {"chest": ("X", 0.5), "head": ("Z", -6)}, None),
        (72, {}, None)])
    # A raised hand: right arm out and up, the hand moving.
    up = {"upperarm.R": [("Y", 165)], "forearm.R": ("X", -25)}
    action(rig, "Wave", [
        (1, {}, None),
        (12, dict(up, **{"hand.R": ("Y", 20), "head": ("Z", -6)}), None),
        (20, dict(up, **{"forearm.R": [("X", -25), ("Y", -20)], "hand.R": ("Y", -15)}), None),
        (28, dict(up, **{"forearm.R": [("X", -25), ("Y", 20)], "hand.R": ("Y", 20)}), None),
        (36, dict(up, **{"forearm.R": [("X", -25), ("Y", -20)]}), None),
        (48, {}, None)], loop=False)
    # Hands held out to warmth (the stove, a fire), rubbing them.
    warm = lambda d: {"upperarm.R": [("X", -38), ("Y", -14)], "upperarm.L": [("X", -38), ("Y", 14)],
                      "forearm.R": [("X", -70), ("Y", -18 + d)], "forearm.L": [("X", -70), ("Y", 18 - d)],
                      "chest": ("X", -6), "head": ("X", -8)}
    action(rig, "WarmHands", [(1, warm(0), None), (8, warm(10), None), (16, warm(0), None), (24, warm(10), None), (32, warm(0), None)])
    # Sitting on the bench: hips down, thighs forward, shins down, hands on knees.
    sit = {"thigh.R": ("X", -88), "thigh.L": ("X", -88), "shin.R": ("X", 86), "shin.L": ("X", 86),
           "foot.R": ("X", 2), "foot.L": ("X", 2),
           "upperarm.R": ("X", -30), "upperarm.L": ("X", -30), "forearm.R": ("X", -35), "forearm.L": ("X", -35),
           "chest": ("X", -4)}
    drop = {"hips": (0, 0.03, -height * 0.27)}
    action(rig, "Sit", [(1, sit, drop), (40, dict(sit, **{"chest": ("X", -1), "head": ("Z", 7)}), drop), (80, sit, drop)])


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


for key, cfg in PEOPLE.items():
    if ONLY and key not in ONLY:
        continue
    rig, ob = build_person(key, cfg)
    animate(rig, cfg["height"])
    export(rig, ob, os.path.join(OUT, "rigged_%s.glb" % key))
