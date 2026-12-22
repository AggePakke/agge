# v88 (Agge 2026-12-22): the animals as rigged models, measured off the sheets.
#
# Every part of an animal is a loft: a row of oval stations read off the side
# drawing (outline, top and bottom) with the width from the front and back
# drawings. The lofts are melted together as one distance field, so shoulders
# and haunches grow out of the body with no seam, and the surface is cut out
# of that once, smooth, with no steps from the pixels. The texture is painted
# from the side, front and back drawings after which way the surface faces.
#
# Run: /opt/assetpipe/venv/bin/python build_animals.py <out_dir> [names]
import sys, os, math
import numpy as np
import bpy
from mathutils import Vector
from PIL import Image
from scipy import ndimage
from skimage import measure

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
from animals import A
import animal_anim

ATLAS = 1024


def ss(t):
    t = np.clip(t, 0.0, 1.0)
    return t * t * (3 - 2 * t)


class View:
    """One drawing, outline peeled off, colour split into broad and fine."""
    def __init__(self, sheet, box, peel=2):
        x0, y0, x1, y1 = box
        a = sheet[y0:y1, x0:x1].astype(np.float32)
        m = a[..., 3] > 128
        lab, n = ndimage.label(m)
        if n > 1:
            m = lab == 1 + np.argmax(ndimage.sum(m, lab, range(1, n + 1)))
        self.x0, self.y0, self.m = x0, y0, m
        core = ndimage.binary_erosion(m, iterations=peel)
        ij = ndimage.distance_transform_edt(~core, return_distances=False, return_indices=True)
        self.rgb = a[..., :3][ij[0], ij[1]]
        self.low = np.stack([ndimage.gaussian_filter(self.rgb[..., k], 6) for k in range(3)], -1)

    def get(self, x, row):
        c = [np.asarray(row) - self.y0, np.asarray(x) - self.x0]
        f = lambda im: np.stack([ndimage.map_coordinates(im[..., k], c, order=1, mode="nearest") for k in range(3)], -1)
        lo = f(self.low)
        return lo, f(self.rgb) - lo


class Loft:
    """Stations: centre c, half axes u and v (vectors). Points are
    (x along the body, sideways, row) in pixels of the side drawing."""
    def __init__(self, name, st, k, bones, front=1.0, back=1.0, p=2.0, dent=0.0, shell=0):
        self.shell = shell
        self.name, self.k, self.bones, self.front, self.back, self.p = name, k, bones, front, back, p
        self.c = np.array([s[0] for s in st], float); self.u = np.array([s[1] for s in st], float); self.v = np.array([s[2] for s in st], float)
        n = np.cross(self.u, self.v); n /= np.linalg.norm(n, axis=1)[:, None] + 1e-9
        ax = np.gradient(self.c, axis=0)
        self.n = n * np.sign((n * ax).sum(1))[:, None]
        self.hollow = None
        if dent:                 # the hollow of an upright ear, scooped out of the front
            fw = self.v * np.sign(self.v[:, :1] + 1e-9)
            st2 = [(self.c[i] + fw[i] * 1.25, self.u[i] * dent, self.v[i]) for i in range(len(st))]
            st2[0] = (st2[0][0] + (self.c[1] - self.c[0]) * 0.45, st2[0][1], st2[0][2])
            self.hollow = Loft("hollow", st2, k, bones)

    def d(self, P):
        if self.hollow is not None:
            return np.maximum(self.solid(P), -self.hollow.solid(P))
        return self.solid(P)

    def solid(self, P):
        best = np.full(len(P), 1e4)
        p = self.p
        for i in range(len(self.c) - 1):
            s0 = (P - self.c[i]) @ self.n[i]; s1 = (P - self.c[i + 1]) @ self.n[i + 1]
            den = s0 - s1
            t = np.where(np.abs(den) > 1e-6, s0 / np.where(np.abs(den) > 1e-6, den, 1), 0.5)
            bad = (s0 < 0) & (s1 > 0)
            t = np.clip(np.where(s0 < 0, 0, np.where(s1 > 0, 1, t)), 0, 1)
            e = np.where(s0 < 0, -s0, np.where(s1 > 0, s1, 0.0))
            tt = t[:, None]
            c = self.c[i] * (1 - tt) + self.c[i + 1] * tt
            u = self.u[i] * (1 - tt) + self.u[i + 1] * tt; v = self.v[i] * (1 - tt) + self.v[i + 1] * tt
            lu = np.linalg.norm(u, axis=1); lv = np.linalg.norm(v, axis=1)
            q = P - c
            a = np.abs((q * u).sum(1) / lu ** 2); b = np.abs((q * v).sum(1) / lv ** 2)
            f = (a ** p + b ** p) ** (1 / p) + 1e-6
            g = np.sqrt((a / f) ** (2 * p - 2) / lu ** 2 + (b / f) ** (2 * p - 2) / lv ** 2) + 1e-6
            d = np.maximum((f - 1) / g, -np.minimum(lu, lv))
            d = np.where(e > 0, np.hypot(np.maximum(d, 0), e) , d)
            best = np.minimum(best, np.where(bad, 1e4, d))
        return best

    def box(self, m):
        r = np.abs(self.u) + np.abs(self.v)
        return (self.c - r).min(0) - m, (self.c + r).max(0) + m


def edge(st, l=0.0):
    """((x,row),(x,row),half width[,sideways]) read off the two outlines."""
    out = []
    for s in st:
        a, b, w = np.array(s[0], float), np.array(s[1], float), s[2]
        q = s[3] if len(s) > 3 else l
        c = (a + b) / 2; u = (b - a) / 2
        out.append(((c[0], q, c[1]), (u[0], 0, u[1]), (0, w, 0)))
    return out


def rows(st, l=0.0):
    """(x0,x1,row,half width[,sideways]): a level station."""
    return edge([((s[0], s[2]), (s[1], s[2]), s[3]) + tuple(s[4:5]) for s in st], l)


def cols(st, l=0.0):
    """(x,row0,row1,half width[,sideways]): an upright station."""
    return edge([((s[0], s[1]), (s[0], s[2]), s[3]) + tuple(s[4:5]) for s in st], l)


def ear(st):
    """((x,sideways,row) front edge, (x,sideways,row) back edge, half thickness)."""
    A_, B_ = np.array([s[0] for s in st], float), np.array([s[1] for s in st], float)
    c, u = (A_ + B_) / 2, (B_ - A_) / 2
    ax = np.gradient(c, axis=0)
    v = np.cross(ax, u); v *= np.array([s[2] for s in st], float)[:, None] / (np.linalg.norm(v, axis=1)[:, None] + 1e-9)
    return list(zip(c, u, v))


class Animal:
    def __init__(self, key):
        self.key, self.a = key, A[key]
        a = self.a
        sheet = np.array(Image.open(os.path.join(HERE, "raw", a["sheet"] + ".png")).convert("RGBA"))
        self.sheet = sheet
        self.S, self.F, self.B = (View(sheet, a[k]) for k in ("side", "front", "back"))
        self.px = a["height"] / float(a["floor"] - a["top"])
        self.parts = a["parts"](self)
        self.vox = a.get("vox", 3.0)

    # ------------------------------------------------------------ surface
    def field(self, P, shell=0):
        r = None
        for q in self.parts:
            if q.shell != shell: continue
            d = np.full(len(P), 60.0)
            lo, hi = q.box(45)
            m = ((P >= lo) & (P <= hi)).all(1)
            if m.any(): d[m] = np.minimum(q.d(P[m]), 60)
            if r is None: r = d
            else:
                h = np.clip(0.5 + 0.5 * (r - d) / q.k, 0, 1)
                r = r * (1 - h) + d * h - q.k * h * (1 - h)
        return r

    def surface(self):
        """One closed skin per shell (body, beak, folded wing), right half."""
        import bmesh
        V_, T_, self.vshell = [], [], []
        n = 0
        for sh in sorted({q.shell for q in self.parts}):
            V, T = self.skin(sh)
            V_.append(V); T_ += [tuple(int(i) + n for i in t) for t in T]; n += len(V); self.vshell += [sh] * len(V)
        P = np.concatenate(V_); self.vshell = np.array(self.vshell)
        me = bpy.data.meshes.new(self.key); me.from_pydata(P.tolist(), [], T_)
        self.ob = bpy.data.objects.new(self.key, me); bpy.context.collection.objects.link(self.ob)
        bpy.context.view_layer.objects.active = self.ob; self.ob.select_set(True)

    def skin(self, sh):
        import bmesh
        parts = [q for q in self.parts if q.shell == sh]
        lo = np.min([q.box(8)[0] for q in parts], 0); hi = np.max([q.box(8)[1] for q in parts], 0)
        v = self.vox * (1.0 if sh == 0 else 0.6)
        l0 = 0.0 if lo[1] <= 0 else lo[1]
        xs = np.arange(lo[0], hi[0] + v, v); ls = np.arange(l0, hi[1] + v, v); zs = np.arange(lo[2], hi[2] + v, v)
        G = np.stack(np.meshgrid(xs, ls, zs, indexing="ij"), -1).reshape(-1, 3)
        f = np.concatenate([self.field(G[i:i + 200000], sh) for i in range(0, len(G), 200000)]).reshape(len(xs), len(ls), len(zs))
        f = np.maximum(f, (zs - self.a["floor"])[None, None, :])      # paws stand flat on the ground
        V, T, _, _ = measure.marching_cubes(np.pad(f, ((1, 1), (0, 1), (1, 1)), constant_values=60.0), 0.0)
        V = (V - [1, 0, 1]) * v + [xs[0], l0, zs[0]]
        me = bpy.data.meshes.new("skin"); me.from_pydata(V.tolist(), [], T.tolist()); me.validate()
        ob = bpy.data.objects.new("skin", me); bpy.context.collection.objects.link(ob)
        bpy.context.view_layer.objects.active = ob
        want = self.a.get("tris", 3600) if sh == 0 else self.a.get("tris2", 260)
        m = ob.modifiers.new("d", "DECIMATE"); m.ratio = min(1.0, want / max(len(T), 1))
        if sh == 0:                                                   # the head stays denser than the body
            g = ob.vertex_groups.new(name="keep"); hx = self.a["dense"]
            for i, p in enumerate(V): g.add([i], 1 - 0.75 * float(ss((p[0] - hx[0]) / 30.0) * (p[2] < hx[1])), "REPLACE")
            m.vertex_group = "keep"; m.vertex_group_factor = 1.0
        with bpy.context.temp_override(object=ob, active_object=ob): bpy.ops.object.modifier_apply(modifier="d")
        bm = bmesh.new(); bm.from_mesh(me)
        for e in bm.edges:
            if e.is_boundary:
                for q in e.verts: q.co.y = 0.0
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        # outwards: the face normal must agree with the field
        P = np.array([q.co for q in bm.verts]); mid = np.abs(P[:, 1]) < 1e-3
        for _ in range(3):                                            # back on to the exact surface
            P -= self.grad(P, sh) * np.clip(self.field(P, sh), -3, 3)[:, None] * 0.8
            P[mid, 1] = 0; P[:, 1] = np.maximum(P[:, 1], 0); P[:, 2] = np.minimum(P[:, 2], self.a["floor"])
        F = [[q.index for q in fc.verts] for fc in bm.faces]; bm.free(); bpy.data.objects.remove(ob)
        N = self.grad(P, sh); vote = 0.0
        for t in F: vote += np.cross(P[t[1]] - P[t[0]], P[t[2]] - P[t[0]]) @ N[t[0]]
        if vote < 0: F = [t[::-1] for t in F]
        return P, F

    def grad(self, P, sh=0):
        e = 1.5
        f = lambda Q: self.field(np.column_stack([Q[:, 0], np.abs(Q[:, 1]), Q[:, 2]]), sh)
        g = np.stack([f(P + np.eye(3)[k] * e) - f(P - np.eye(3)[k] * e) for k in range(3)], -1)
        return g / (np.linalg.norm(g, axis=1)[:, None] + 1e-9)

    def dist(self, P):
        """Distance of every vertex to every part of its own skin."""
        D = np.stack([np.minimum(q.d(P), 60) for q in self.parts], 1)
        for j, q in enumerate(self.parts): D[self.vshell != q.shell, j] = 400.0
        return D

    # ------------------------------------------------------------ texture
    def unwrap(self):
        ob = self.ob
        bpy.ops.object.mode_set(mode="EDIT"); bpy.ops.mesh.select_all(action="SELECT")
        bpy.ops.uv.smart_project(angle_limit=math.radians(66), island_margin=0.004, area_weight=0.0, scale_to_bounds=False)
        bpy.ops.object.mode_set(mode="OBJECT")

    def bake(self, path):
        me = self.ob.data
        n = len(me.vertices); P = np.empty(n * 3); me.vertices.foreach_get("co", P); P = P.reshape(-1, 3)
        N = np.zeros_like(P)
        for sh in set(self.vshell): m = self.vshell == sh; N[m] = self.grad(P[m], sh)
        self.N = N
        D = self.dist(P); D = D - np.minimum(D.min(1), 0)[:, None]
        w = np.exp(-D / 6.0); w /= w.sum(1)[:, None]
        fr = w @ np.array([q.front for q in self.parts]); bk = w @ np.array([q.back for q in self.parts])
        isbody = w @ np.array([0.0 if q.name in ("head", "ear", "beak", "jaw") else 1.0 for q in self.parts])
        rad = np.array([np.mean(np.linalg.norm(q.u, axis=1)) for q in self.parts])
        rr = w @ rad
        at = np.column_stack([P, N, fr, bk, isbody, rr, (self.vshell == 0) * isbody])
        S = ATLAS
        buf = np.zeros((S, S, at.shape[1])); hit = np.zeros((S, S), bool)
        uv = np.empty(len(me.loops) * 2); me.uv_layers[0].data.foreach_get("uv", uv); uv = uv.reshape(-1, 2)
        for pl in me.polygons:
            li = list(pl.loop_indices); vi = [me.loops[i].vertex_index for i in li]
            for k in range(1, len(li) - 1):
                t = [0, k, k + 1]
                q = uv[[li[i] for i in t]] * S - 0.5; q[:, 1] = S - 1 - q[:, 1]
                x0, y0 = np.floor(q.min(0) - 0.6).astype(int); x1, y1 = np.ceil(q.max(0) + 0.6).astype(int)
                x0, y0 = max(x0, 0), max(y0, 0); x1, y1 = min(x1, S - 1), min(y1, S - 1)
                X, Y = np.meshgrid(np.arange(x0, x1 + 1), np.arange(y0, y1 + 1))
                (ax, ay), (bx, by), (cx, cy) = q
                de = (by - cy) * (ax - cx) + (cx - bx) * (ay - cy)
                if abs(de) < 1e-9: continue
                a = ((by - cy) * (X - cx) + (cx - bx) * (Y - cy)) / de; b = ((cy - ay) * (X - cx) + (ax - cx) * (Y - cy)) / de; c = 1 - a - b
                m = (a > -0.02) & (b > -0.02) & (c > -0.02)
                W = np.stack([a[m], b[m], c[m]], 1)
                buf[Y[m], X[m]] = W @ at[[vi[i] for i in t]]; hit[Y[m], X[m]] = True
        ij = ndimage.distance_transform_edt(~hit, return_distances=False, return_indices=True)
        Q = buf[hit]
        col = self.paint(Q[:, :3], Q[:, 3:6], Q[:, 6], Q[:, 7], Q[:, 8], Q[:, 9], Q[:, 10])
        tex = np.zeros((S, S, 3), np.float32); tex[hit] = col
        tex = tex[ij[0], ij[1]]
        Image.fromarray(np.clip(tex, 0, 255).astype(np.uint8)).save(path)
        self.fill = hit.mean()

    def paint(self, P, N, fr, bk, body, rad, core):
        a = self.a
        N = N / (np.linalg.norm(N, axis=1)[:, None] + 1e-9)
        x, l, z = P.T; nx, nl, nz = N[:, 0], np.abs(N[:, 1]), -N[:, 2]        # nz up
        # Over the back and under the belly the side drawing is seen on edge:
        # walk down (up) its rows evenly instead, so the fur doesn't smear.
        th = np.arcsin(np.clip(nz, -1, 1))
        z2 = z + rad * (0.5 * np.sin(th) - th / math.pi) * a.get("wrap", 1.0) * body
        # ... and pull the outermost few pixels in.
        sl, sh = self.S.get(x, z2)
        rf = np.interp(z, a["f_side"], a["f_front"]); rb = np.interp(z, a["f_side"], a["f_back"])
        fl, fh = self.F.get(a["cx"] + a.get("fsign", -1) * l, rf); bl, bh = self.B.get(a["bx"] + a.get("bsign", 1) * l, rb)
        lead = a.get("lead", 0.0) * (1 - body)                    # the face keeps the front drawing longer
        def weights(p0, p1):
            f = ss(((nx - nl * 0.9 + lead) - p0) / (p1 - p0)) * fr
            b = ss(((-nx - nl * 0.9) - p0) / (p1 - p0)) * bk
            return f, b
        f1, b1 = weights(-0.10, 0.10); f2, b2 = weights(-0.45, 0.45)
        for ex, er, r0, which in a.get("eyes", []):               # one drawing owns the eye
            k = 1 - ss((np.hypot(x - ex, z - er) - r0) / (0.5 * r0)); k = k * (1 - body)
            f1 = f1 * (1 - k) + which * k; f2 = f2 * (1 - k) + which * k; b1 = b1 * (1 - k); b2 = b2 * (1 - k)
        if "under" in a:                                             # what the folded wing covers is plain coat, not a painted wing
            k = a["under"](x, z) * ss((l - 20) / 25.0); X0, X1, Y0, Y1 = a["plain"]
            fold = lambda v, p, q: p + np.abs((v - p) % (2 * (q - p)) - (q - p))
            pl, ph = self.S.get(fold(x, X0, X1), fold(z, Y0, Y1)); q = (k * core)[:, None]
            sl = sl * (1 - q) + pl * q; sh = sh * (1 - q) + ph * q
        e = lambda q: q[:, None]
        s1, s2 = np.clip(1 - f1 - b1, 0, 1), np.clip(1 - f2 - b2, 0, 1)
        c = fl * e(f2) + sl * e(s2) + bl * e(b2) + fh * e(f1) + sh * e(s1) + bh * e(b1)
        return c

    # ------------------------------------------------------------ Blender
    def world(self, p):
        """Side-drawing pixels to metres: looks along -Y, feet on z = 0."""
        return (p[1] * self.px, -(p[0] - self.a["mid"]) * self.px, (self.a["floor"] - p[2]) * self.px)

    def finish(self, tex, out):
        """Fur tips, the other half, the extra pieces, and one skinned mesh."""
        me = self.ob.data
        n = len(me.vertices); P = np.empty(n * 3); me.vertices.foreach_get("co", P); P = P.reshape(-1, 3)
        W = self.weights(P); N = self.N
        uv = np.empty(len(me.loops) * 2); me.uv_layers[0].data.foreach_get("uv", uv); uv = uv.reshape(-1, 2)
        F = [([me.loops[i].vertex_index for i in p.loop_indices], [uv[i] for i in p.loop_indices], 0) for p in me.polygons]
        if "fur" in self.a: P, N, W, F = self.tufts(P, N, W, F)
        extra = self.a["extra"](self, out) if "extra" in self.a else []
        idx = {b: i for i, b in enumerate(self.bone_names)}
        for x in extra:
            k = len(P); w = np.zeros((len(x["v"]), W.shape[1]))
            for i, d in enumerate(x["w"]):
                for b, q in d.items(): w[i, idx[b]] = q
            P = np.concatenate([P, x["v"]]); N = np.concatenate([N, x["n"]]); W = np.concatenate([W, w])
            F += [([i + k for i in f], u, 1) for f, u in zip(x["f"], x["uv"])]
        # the other half
        n = len(P); mid = np.abs(P[:, 1]) < 1e-3; other = np.where(mid, np.arange(n), 0); other[~mid] = n + np.arange((~mid).sum())
        flip = np.array([1, -1, 1.0])
        V = np.concatenate([P, P[~mid] * flip]); N = np.concatenate([N, N[~mid] * flip])
        N[:n][mid, 1] = 0
        L = [self.world(p) for p in V]
        NN = np.array([(q[1], -q[0], -q[2]) for q in N]); NN /= np.linalg.norm(NN, axis=1)[:, None] + 1e-9
        faces = [f for f, _, _ in F] + [[int(other[i]) for i in f[::-1]] for f, _, _ in F]
        uvs = [u for _, u, _ in F] + [u[::-1] for _, u, _ in F]; mats = [m for _, _, m in F] * 2
        # the world map keeps handedness if a face still points along its normal
        vote = sum(np.cross(np.subtract(L[f[1]], L[f[0]]), np.subtract(L[f[2]], L[f[0]])) @ NN[f[0]] for f in faces[:len(F)])
        if vote < 0: faces = [f[::-1] for f in faces]; uvs = [u[::-1] for u in uvs]
        me = bpy.data.meshes.new(self.key); me.from_pydata(L, [], faces)
        me.uv_layers.new(name="UV").data.foreach_set("uv", np.array([c for u in uvs for c in u]).ravel())
        me.polygons.foreach_set("material_index", mats); me.polygons.foreach_set("use_smooth", [True] * len(faces))
        me.update()
        bpy.data.objects.remove(self.ob); self.ob = ob = bpy.data.objects.new(self.key, me); bpy.context.collection.objects.link(ob)
        me.normals_split_custom_set_from_vertices(NN.tolist())
        for j, b in enumerate(self.bone_names):
            w = W[:, j]
            pair = b.endswith(".L")
            g = ob.vertex_groups.new(name=b)
            r = ob.vertex_groups.new(name=b[:-2] + ".R") if pair else g
            for i in np.flatnonzero(w > 0.004):
                q = float(w[i])
                if mid[i]:
                    if pair: g.add([int(i)], q / 2, "REPLACE"); r.add([int(i)], q / 2, "REPLACE")
                    else: g.add([int(i)], q, "REPLACE")
                else: g.add([int(i)], q, "REPLACE"); r.add([int(other[i])], q, "REPLACE")
        for path in [tex] + ([os.path.join(out, self.key + "_extra.png")] if extra else []):
            mat = bpy.data.materials.new(os.path.basename(path)[:-4]); mat.use_nodes = True
            b = mat.node_tree.nodes["Principled BSDF"]
            b.inputs["Roughness"].default_value = 1.0; b.inputs["Specular IOR Level"].default_value = 0.0
            t = mat.node_tree.nodes.new("ShaderNodeTexImage"); t.image = bpy.data.images.load(path); t.interpolation = "Closest"
            mat.node_tree.links.new(t.outputs["Color"], b.inputs["Base Color"])
            mat.use_backface_culling = True
            me.materials.append(mat)
        return ob

    def tufts(self, P, N, W, F):
        """Pulls single faces out into fur tips, lying along the coat. They keep
        the paint of the face they grow from, so only the outline changes."""
        rng = np.random.default_rng(3)
        used = set(); out = []; V2, N2, W2 = [], [], []
        order = rng.permutation(len(F)); grow = {}
        zones = self.a["fur"]
        D = self.dist(P)
        near = D.argmin(1); names = [q.name for q in self.parts]
        for k in order:
            f = F[k][0]
            if len(f) != 3 or any(i in used for i in f): continue
            c = P[f].mean(0); nm = N[f].mean(0); nm /= np.linalg.norm(nm) + 1e-9
            for part, test, length, along, rate in zones:
                if names[near[f[0]]] == part and test(c, nm):
                    if rng.random() < rate:
                        d = np.array(along, float); d[1] *= 1; d -= nm * (d @ nm) * 0.75; d /= np.linalg.norm(d) + 1e-9
                        size = math.sqrt(max(np.linalg.norm(np.cross(P[f[1]] - P[f[0]], P[f[2]] - P[f[0]])) / 2, 1))
                        grow[int(k)] = c + (d * 0.95 + nm * 0.36) * length * (0.75 + 0.5 * rng.random()) * min(1.3, size / 7.0)
                        used.update(f)
                    break
        for k, (f, u, m) in enumerate(F):
            if k not in grow: out.append((f, u, m)); continue
            t = len(P) + len(V2); V2.append(grow[k]); q = N[f].mean(0); N2.append(q / (np.linalg.norm(q) + 1e-9)); W2.append(W[f].mean(0))
            um = np.mean(u, 0)
            for a, b in ((0, 1), (1, 2), (2, 0)): out.append(([f[a], f[b], t], [u[a], u[b], um], m))
        if not V2: return P, N, W, F
        V2 = np.array(V2); V2[:, 2] = np.minimum(V2[:, 2], self.a["floor"] - 1); V2[:, 1] = np.maximum(V2[:, 1], 0.5)
        return np.concatenate([P, V2]), np.concatenate([N, N2]), np.concatenate([W, W2]), out

    def weights(self, P):
        """Each part follows its own chain of bones; where parts melt together
        the weights melt too, and are then evened out over the surface."""
        J = self.a["bones"]
        self.bone_names = list(J)
        idx = {b: i for i, b in enumerate(self.bone_names)}
        D = self.dist(P)
        soft = np.array([getattr(q, "soft", 9.0) for q in self.parts])
        c = np.exp(-(D - D.min(1)[:, None]) / soft); c /= c.sum(1)[:, None]
        W = np.zeros((len(P), len(J)))
        for j, q in enumerate(self.parts):
            W += c[:, j:j + 1] * self.chain(P, q.bones, idx)
        me = self.ob.data
        E = np.array([e.vertices[:] for e in me.edges]); deg = np.bincount(E.ravel(), minlength=len(P))[:, None]
        for _ in range(self.a.get("relax", 5)):
            s = np.zeros_like(W); np.add.at(s, E[:, 0], W[E[:, 1]]); np.add.at(s, E[:, 1], W[E[:, 0]])
            W = 0.5 * W + 0.5 * s / np.maximum(deg, 1)
        k = np.sort(W, 1)[:, -4][:, None]; W = np.where(W >= k, W, 0)
        return W / W.sum(1)[:, None]

    def chain(self, P, names, idx):
        """Weights along a chain: a bone hands over to the next around the joint."""
        J = self.a["bones"]; out = np.zeros((len(P), len(J)))
        best = None
        A_ = np.array([J[b][0] for b in names], float); B_ = np.array([J[b][1] for b in names], float)
        d = []
        for a, b in zip(A_, B_):
            ab = b - a; t = np.clip(((P - a) @ ab) / (ab @ ab), 0, 1)
            d.append(np.linalg.norm(P - a - t[:, None] * ab, axis=1))
        d = np.stack(d, 1)
        ln = np.linalg.norm(B_ - A_, axis=1).mean()
        w = np.exp(-(d - d.min(1)[:, None]) / (0.16 * ln)); w /= w.sum(1)[:, None]
        for i, b in enumerate(names): out[:, idx[b]] += w[:, i]
        return out

    def rig(self):
        arm = bpy.data.armatures.new("Rig_" + self.key); rig = bpy.data.objects.new("Rig_" + self.key, arm)
        bpy.context.collection.objects.link(rig); bpy.context.view_layer.objects.active = rig
        bpy.ops.object.mode_set(mode="EDIT")
        r = arm.edit_bones.new("root"); r.head, r.tail = (0, 0, 0), (0, .15, 0)
        for b, (h, t, par) in self.a["bones"].items():
            for sd in ((1, -1) if b.endswith(".L") else (1,)):
                nm = b if sd == 1 else b[:-2] + ".R"
                e = arm.edit_bones.new(nm)
                H, T = Vector(self.world(h)), Vector(self.world(t))
                H.x *= sd; T.x *= sd
                e.head, e.tail, e.roll = H, T, 0.0
                p = par if sd == 1 or not par.endswith(".L") else par[:-2] + ".R"
                e.parent = arm.edit_bones[p]
        bpy.ops.object.mode_set(mode="OBJECT")
        return rig


def main():
    out = sys.argv[1]; os.makedirs(out, exist_ok=True)
    for key in sys.argv[2:] or list(A):
        bpy.ops.wm.read_factory_settings(use_empty=True)
        f = Animal(key)
        f.surface(); f.unwrap()
        tex = os.path.join(out, key + "_atlas.png")
        f.bake(tex)
        ob = f.finish(tex, out); rig = f.rig()
        ob.parent = rig; ob.modifiers.new("Armature", "ARMATURE").object = rig
        animal_anim.animate(f, rig)
        animal_anim.export(rig, os.path.join(out, key + ".glb"))
        print("%-6s tris %d  atlas used %.2f" % (key, sum(len(p.vertices) - 2 for p in ob.data.polygons), f.fill), flush=True)


if __name__ == "__main__":
    main()
