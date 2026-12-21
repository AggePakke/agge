# v77 proposal (Agge 2026-12-21: "udforske og afprøve de nye programmer for at
# lave 3D modeller til passagerer og items ... kantet PS1 stil, ligesom i Dont
# Sleep With The Fishes").
#
# "Sprite loft": turns the game's own painted sprites (Codex's art) into
# chunky low-poly models, the way many PS1 games built people: a stack of
# 8-sided rings fitted to the silhouette, flat shaded, the sprite projected on
# the front and a hair/back version on the back, nearest-filtered. The model
# matches the 2D art it came from, so a passenger looks like themselves.
#
# Run: /opt/assetpipe/venv/bin/python build_ps1.py <game_root> <out_dir>
import sys, os, math
import bpy, bmesh
import numpy as np
from PIL import Image, ImageFilter

GAME = sys.argv[-2]
OUT = sys.argv[-1]
os.makedirs(OUT, exist_ok=True)
os.makedirs(os.path.join(OUT, "tex"), exist_ok=True)


def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def dilate(img, passes=6):
    """Spread edge colours into transparent pixels so nearest sampling at the
    silhouette never picks up black."""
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
            acc[sa & ~alpha] += sh[sa & ~alpha]
            cnt[sa & ~alpha] += 1
        fill = cnt > 0
        a[fill] = acc[fill] // cnt[fill][:, None]
        a[fill, 3] = 255
    a[..., 3] = 255
    return Image.fromarray(a.astype(np.uint8))


def atlas(name, sprite, head_rows=0, back_darken=0.82):
    """Front = the sprite. Back = the sprite mirrored and darker, with the
    face covered by the hair colour sampled from the top of the head."""
    w, h = sprite.size
    front = dilate(sprite)
    back = sprite.transpose(Image.FLIP_LEFT_RIGHT).copy()
    if head_rows:
        a = np.array(back).astype(np.int32)
        alpha = a[..., 3] > 128
        top = [y for y in range(h) if alpha[y].any()][:max(3, head_rows // 5)]
        pix = a[top][alpha[top]][:, :3]
        hair = pix.mean(0) if len(pix) else np.array([70, 55, 45])
        noise = np.random.default_rng(1).integers(-10, 10, (head_rows, w, 1))
        hb = np.clip(hair[None, None, :] * 0.92 + noise, 0, 255)
        region = alpha[:head_rows]
        a[:head_rows][region, :3] = hb[region]
        back = Image.fromarray(a.astype(np.uint8))
    b = np.array(back).astype(np.float32)
    b[..., :3] *= back_darken
    back = dilate(Image.fromarray(b.clip(0, 255).astype(np.uint8)))
    at = Image.new("RGBA", (w * 2, h))
    at.paste(front, (0, 0))
    at.paste(back, (w, 0))
    path = os.path.join(OUT, "tex", name + ".png")
    at.convert("RGB").save(path)
    return path


def keep_big(mask, frac=0.03):
    """Drop specks: connected pieces smaller than frac of the largest."""
    h, w = mask.shape
    lab = np.zeros((h, w), np.int32)
    sizes = [0]
    n = 0
    for y in range(h):
        for x in range(w):
            if mask[y, x] and not lab[y, x]:
                n += 1
                stack = [(y, x)]
                lab[y, x] = n
                c = 0
                while stack:
                    cy, cx = stack.pop()
                    c += 1
                    for ny, nx in ((cy+1, cx), (cy-1, cx), (cy, cx+1), (cy, cx-1)):
                        if 0 <= ny < h and 0 <= nx < w and mask[ny, nx] and not lab[ny, nx]:
                            lab[ny, nx] = n
                            stack.append((ny, nx))
                sizes.append(c)
    big = max(sizes)
    keep = np.array([s >= big * frac for s in sizes])
    keep[0] = False
    return keep[lab]


def runs(row, min_gap=3, min_len=4):
    xs = np.flatnonzero(row)
    if len(xs) == 0:
        return []
    out = []
    s = p = xs[0]
    for x in xs[1:]:
        if x - p > min_gap:
            out.append((s, p))
            s = x
        p = x
    out.append((s, p))
    return [(a, b) for a, b in out if b - a + 1 >= min_len]


def ring_pts(cx, hw, hd, boxy, segs=8):
    """8 points round a section: an octagon that goes towards a rectangle as
    boxy goes to 1 (radio, first aid pouch)."""
    pts = []
    for k in range(segs):
        a = (k + 0.5) / segs * math.tau
        c, s = math.cos(a), math.sin(a)
        if boxy > 0:
            m = max(abs(c), abs(s))
            c = c * (1 - boxy) + (c / m) * boxy
            s = s * (1 - boxy) + (s / m) * boxy
        pts.append((cx + c * hw, s * hd))
    return pts


def sprite_loft(name, png, height_m, depth_fn, band_px=7, boxy_fn=lambda f: 0.0,
                head_frac=0.0, forward_fn=lambda f: 0.0, min_gap=3):
    """depth_fn(f) / boxy_fn(f) / forward_fn(f): by height fraction f (0 top, 1 bottom)."""
    img = Image.open(png).convert("RGBA")
    bbox = img.getbbox()
    img = img.crop((0, bbox[1], img.width, bbox[3]))
    w, h = img.size
    mask = keep_big(np.array(img)[..., 3] > 110)
    px = height_m / h
    head_rows = int(h * head_frac)
    tex = atlas(name, img, head_rows)
    bm = bmesh.new()
    uv_layer = bm.loops.layers.uv.new("UV")
    prev = []  # list of (x0, x1, verts)
    ring_of = {}
    bands = list(range(0, h, band_px))
    if bands[-1] != h - 1:
        bands.append(h - 1)
    def cap(verts, up):
        try:
            return bm.faces.new(verts if up else verts[::-1])
        except ValueError:
            return None  # a one-band sliver: already closed
    for bi, y in enumerate(bands):
        f = y / (h - 1)
        # Width from the widest of the rows around this band line.
        lo, hi = max(0, y - band_px // 2), min(h, y + band_px // 2 + 1)
        row = mask[lo:hi].any(0) if bi not in (0, len(bands) - 1) else mask[y]
        rs = runs(row, min_gap=min_gap)
        if not rs and bi == 0:
            rs = runs(mask[lo:hi].any(0), min_gap=min_gap)
        cur = []
        z = (h - 1 - y) * px
        for x0, x1 in rs:
            cx = ((x0 + x1) / 2 - w / 2) * px
            hw = max((x1 - x0 + 1) / 2 * px, px)
            hd = hw * depth_fn(f)
            pts = ring_pts(cx, hw, hd, boxy_fn(f))
            fy = -forward_fn(f)
            verts = [bm.verts.new((x, d + fy, z)) for x, d in pts]
            for v in verts:
                ring_of[v] = (cx, hw)
            cur.append((x0, x1, verts))
        # Join to the band above where they overlap one to one.
        used = set()
        for (a0, a1, av) in prev:
            hits = [i for i, (b0, b1, bv) in enumerate(cur) if b0 <= a1 and b1 >= a0]
            if len(hits) == 1 and hits[0] not in used and \
               sum(1 for (c0, c1, _) in prev if cur[hits[0]][0] <= c1 and cur[hits[0]][1] >= c0) == 1:
                bv = cur[hits[0]][2]
                used.add(hits[0])
                for k in range(8):
                    j = (k + 1) % 8
                    bm.faces.new((av[k], av[j], bv[j], bv[k]))
            else:
                # Ends here: carry the section down to this band, then close.
                ext = [bm.verts.new((v.co.x, v.co.y, z)) for v in av]
                for v, e in zip(av, ext):
                    ring_of[e] = ring_of[v]
                for k in range(8):
                    j = (k + 1) % 8
                    bm.faces.new((av[k], av[j], ext[j], ext[k]))
                cap(ext, False)
        for i, (b0, b1, bv) in enumerate(cur):
            if i not in used:
                # Starts here (a leg under the coat): reach up to the band
                # above so there is no gap, then close the top.
                if prev:
                    top = [bm.verts.new((v.co.x, v.co.y, z_prev)) for v in bv]
                    for v, e in zip(bv, top):
                        ring_of[e] = ring_of[v]
                    for k in range(8):
                        j = (k + 1) % 8
                        bm.faces.new((top[k], top[j], bv[j], bv[k]))
                    cap(top, True)
                else:
                    cap(bv, True)
        prev = cur
        z_prev = z
    for (a0, a1, av) in prev:
        cap(av, False)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    # Front projection; faces turned away get the back half of the atlas.
    inset = 3.5 * px  # the sprite's outline pixels stay off the sides
    for face in bm.faces:
        back = face.normal.y > 0.25
        side = abs(face.normal.x) > abs(face.normal.y) * 1.2
        for loop in face.loops:
            co = loop.vert.co
            x = co.x
            if loop.vert in ring_of:
                cx, hw = ring_of[loop.vert]
                lim = max(hw - inset, 0.0)
                if side or abs(x - cx) > lim:
                    x = cx + max(-lim, min(lim, x - cx))
            u = (x / px + w / 2) / w
            v = co.z / (h * px)
            u = min(max(u, 0.0), 0.999)
            if back:
                u = 1.0 - u   # mirrored
                u = 0.5 + u * 0.5
            else:
                u = u * 0.5
            loop[uv_layer].uv = (u, v)
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    for p in me.polygons:
        p.use_smooth = False
    ob = bpy.data.objects.new(name, me)
    bpy.context.collection.objects.link(ob)
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    t = m.node_tree.nodes.new("ShaderNodeTexImage")
    t.image = bpy.data.images.load(tex)
    t.interpolation = "Closest"
    bsdf = m.node_tree.nodes["Principled BSDF"]
    bsdf.inputs["Roughness"].default_value = 1.0
    m.node_tree.links.new(t.outputs["Color"], bsdf.inputs["Base Color"])
    me.materials.append(m)
    return ob


def export(ob, path):
    bpy.ops.object.select_all(action="DESELECT")
    ob.select_set(True)
    bpy.context.view_layer.objects.active = ob
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", use_selection=True,
                              export_apply=True, export_yup=True, export_animations=False)
    tris = sum(len(p.vertices) - 2 for p in ob.data.polygons)
    print("wrote", os.path.basename(path), "tris", tris)


def art(n):
    return os.path.join(GAME, "art", n + ".png")


# People: head round-ish, coat deep, legs round, boots long towards the front.
def person_depth(f):
    if f < 0.13: return 0.92   # head
    if f < 0.18: return 0.8    # neck / collar
    if f < 0.62: return 0.58   # coat
    if f < 0.92: return 0.85   # legs
    return 1.35                # boots
def person_fwd(f):
    return 0.05 if f > 0.93 else 0.0

PEOPLE = [("mira", "passenger_mira", 1.68), ("older_man", "passenger_older_man", 1.8),
          ("asha", "passenger_asha", 1.7), ("trucker", "passenger_trucker", 1.8),
          ("nurse", "passenger_nurse", 1.7), ("teen", "passenger_teen", 1.62)]
for key, spr, hgt in PEOPLE:
    if not os.path.exists(art(spr)):
        continue
    reset()
    ob = sprite_loft("person_" + key, art(spr), hgt, person_depth, band_px=7, head_frac=0.16 if key in ("older_man", "trucker") else 0.12,
                     forward_fn=person_fwd, min_gap=5)
    export(ob, os.path.join(OUT, "person_%s.glb" % key))

# Items: round things loft into bottles and lanterns, boxy things into boxes.
ITEMS = [("lantern", "gear_camping_lantern", 0.32, lambda f: 0.95, lambda f: 0.0),
         ("canteen", "canteen", 0.24, lambda f: 0.45, lambda f: 0.2),
         ("radio", "gear_hand_crank_radio", 0.2, lambda f: 0.32, lambda f: 0.85),
         ("medicine", "medicine_bottle", 0.13, lambda f: 0.95, lambda f: 0.0),
         ("water_bottle", "water_bottle_full", 0.26, lambda f: 0.95, lambda f: 0.0),
         ("first_aid", "first_aid_pouch", 0.2, lambda f: 0.42, lambda f: 0.7),
         ("hatchet", "hatchet", 0.38, lambda f: 0.18, lambda f: 0.6),
         ("antiseptic", "antiseptic_bottle", 0.14, lambda f: 0.9, lambda f: 0.15)]
for key, spr, hgt, dfn, bfn in ITEMS:
    reset()
    ob = sprite_loft("item_" + key, art(spr), hgt, dfn, band_px=6, boxy_fn=bfn, min_gap=4)
    export(ob, os.path.join(OUT, "item_%s.glb" % key))
