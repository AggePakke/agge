# v99: a small kit for furniture and camp things. Everything is written in the
# game's own directions (x right, y up, z towards you), in metres, with the
# piece standing on the floor at y=0 and its front facing +z.
# Materials are only names: furniture.gd in the game paints them, so a sofa can
# be another colour in every house. Shade in the corners is baked into the
# vertex colours, and worn edges are a little lighter.
import math, os, random
import bpy, bmesh
from mathutils import Vector, Matrix, Euler
from mathutils.bvhtree import BVHTree

R = random.Random(99)
RAYS = []
for i in range(28):
    z = (i + 0.5) / 28
    a = i * 2.39996
    r = math.sqrt(1 - z * z)
    RAYS.append(Vector((r * math.cos(a), r * math.sin(a), z)))


def rot(deg):
    return Euler([math.radians(v) for v in deg], "YXZ").to_matrix()


class Piece:
    def __init__(self, name):
        self.name = name
        self.bm = bmesh.new()
        self.edge = self.bm.faces.layers.int.new("edge")
        self.soft = self.bm.faces.layers.int.new("soft")
        self.mats = []

    def slot(self, m):
        if m not in self.mats:
            self.mats.append(m)
        return self.mats.index(m)

    def add(self, tmp, m, at=(0, 0, 0), turn=(0, 0, 0), soft=False, edges=()):
        """Copies a finished small mesh into the piece."""
        k = self.slot(m)
        basis = rot(turn)
        at = Vector(at)
        edges = set(edges)
        new = {v: self.bm.verts.new(basis @ v.co + at) for v in tmp.verts}
        for f in tmp.faces:
            try:
                g = self.bm.faces.new([new[v] for v in f.verts])
            except ValueError:
                continue
            g.material_index = k
            g[self.edge] = 1 if f in edges else 0
            g[self.soft] = 1 if soft else 0
        tmp.free()

    # ---- shapes
    def box(self, m, at, size, bevel=0.008, turn=(0, 0, 0), taper=1.0, seg=1):
        t = bmesh.new()
        bmesh.ops.create_cube(t, size=1.0)
        for v in t.verts:
            s = taper if v.co.y < 0 else 1.0
            v.co = Vector((v.co.x * size[0] * s, v.co.y * size[1], v.co.z * size[2] * s))
        e = []
        b = min(bevel, min(size) * 0.45)
        if b > 0.0015:
            e = bmesh.ops.bevel(t, geom=t.edges[:], offset=b, segments=seg, profile=0.5, affect="EDGES")["faces"]
        self.add(t, m, at, turn, False, e)

    def cushion(self, m, at, size, turn=(0, 0, 0), power=5.0, cuts=5, dent=0.0, sag=0.0, wobble=0.006):
        """A stuffed box: flat in the middle, round at the seams."""
        t = bmesh.new()
        bmesh.ops.create_cube(t, size=2.0)
        bmesh.ops.subdivide_edges(t, edges=t.edges[:], cuts=cuts, use_grid_fill=True)
        for v in t.verts:
            c = v.co
            n = (abs(c.x) ** power + abs(c.y) ** power + abs(c.z) ** power) ** (1 / power)
            p = c / n
            q = Vector((p.x * size[0] / 2, p.y * size[1] / 2, p.z * size[2] / 2))
            r2 = min(1.0, (c.x * c.x + c.z * c.z) / 1.1)
            if p.y > 0:
                q.y -= dent * (1 - r2) ** 2
            q.y -= sag * abs(p.x) ** 2
            q += Vector((R.uniform(-1, 1), R.uniform(-1, 1), R.uniform(-1, 1))) * wobble
            v.co = q
        self.add(t, m, at, turn, True)

    def lathe(self, m, at, profile, seg=14, turn=(0, 0, 0), soft=True, caps=True):
        t = bmesh.new()
        rings = []
        for r, y in profile:
            if r < 1e-4:
                rings.append([t.verts.new((0, y, 0))])
            else:
                rings.append([t.verts.new((r * math.cos(i * math.tau / seg), y, r * math.sin(i * math.tau / seg))) for i in range(seg)])
        for a, b in zip(rings, rings[1:]):
            for i in range(seg):
                j = (i + 1) % seg
                q = [a[i % len(a)], b[i % len(b)], b[j % len(b)], a[j % len(a)]]
                q = list(dict.fromkeys(q))
                if len(q) > 2:
                    t.faces.new(q)
        if caps:
            for ring in (rings[0], rings[-1]):
                if len(ring) > 2:
                    t.faces.new(ring)
        bmesh.ops.recalc_face_normals(t, faces=t.faces)
        self.add(t, m, at, turn, soft)

    def cyl(self, m, at, r, h, top=None, seg=12, turn=(0, 0, 0), soft=True, lip=0.0):
        top = r if top is None else top
        p = [(r, -h / 2), (top, h / 2)]
        if lip:
            p = [(r - lip, -h / 2), (r, -h / 2 + lip), (top, h / 2 - lip), (top - lip, h / 2)]
        self.lathe(m, at, p, seg, turn, soft)

    def tube(self, m, pts, r, seg=6, closed=False):
        t = bmesh.new()
        pts = [Vector(p) for p in pts]
        rings = []
        n = len(pts)
        up = Vector((0.13, 0.98, 0.17)).normalized()
        for i, p in enumerate(pts):
            a = pts[(i - 1) % n] if closed or i > 0 else p
            b = pts[(i + 1) % n] if closed or i < n - 1 else p
            d = (b - a).normalized()
            s = d.cross(up)
            if s.length < 0.1:
                s = d.cross(Vector((1, 0, 0)))
            s.normalize()
            u = s.cross(d)
            rings.append([t.verts.new(p + (s * math.cos(k * math.tau / seg) + u * math.sin(k * math.tau / seg)) * r) for k in range(seg)])
        pairs = list(zip(rings, rings[1:])) + ([(rings[-1], rings[0])] if closed else [])
        for a, b in pairs:
            for k in range(seg):
                j = (k + 1) % seg
                t.faces.new((a[k], a[j], b[j], b[k]))
        if not closed:
            t.faces.new(rings[0])
            t.faces.new(rings[-1])
        bmesh.ops.recalc_face_normals(t, faces=t.faces)
        self.add(t, m, soft=True)

    def sheet(self, m, fn, nu, nv, thick=0.0, soft=True):
        """Cloth: fn(u, v) gives a point, u and v from 0 to 1."""
        t = bmesh.new()
        g = [[t.verts.new(Vector(fn(i / nu, j / nv))) for j in range(nv + 1)] for i in range(nu + 1)]
        for i in range(nu):
            for j in range(nv):
                t.faces.new((g[i][j], g[i][j + 1], g[i + 1][j + 1], g[i + 1][j]))
        bmesh.ops.recalc_face_normals(t, faces=t.faces)
        t.normal_update()
        n = {v: v.normal.copy() for v in t.verts}
        front = t.faces[:]
        back = bmesh.ops.duplicate(t, geom=front)
        inner = [f for f in back["geom"] if isinstance(f, bmesh.types.BMFace)]
        for v in {v for f in inner for v in f.verts}:
            v.normal_update()
            v.co -= v.normal * max(thick, 0.002)
        bmesh.ops.reverse_faces(t, faces=inner)
        self.add(t, m, soft=soft)

    def blob(self, m, at, size, seed=0, rough=0.12, sub=2, flat=0.0, turn=(0, 0, 0)):
        """A stone."""
        t = bmesh.new()
        bmesh.ops.create_icosphere(t, subdivisions=sub, radius=0.5)
        r = random.Random(seed)
        waves = [(Vector((r.uniform(-1, 1), r.uniform(-1, 1), r.uniform(-1, 1))).normalized() * r.uniform(2, 6), r.uniform(0, 6)) for _ in range(5)]
        for v in t.verts:
            k = 1 + sum(math.sin(w.dot(v.co * 2) + a) for w, a in waves) * rough / 2.5
            c = v.co * k
            if flat:
                c.y = max(-0.5 + flat, min(0.5 - flat, c.y))
            v.co = Vector((c.x * size[0], c.y * size[1], c.z * size[2]))
        self.add(t, m, at, turn, False)

    # ---- finishing
    def finish(self, out, cut=0.20, floor=True, reach=0.45, dark=0.62):
        bm = self.bm
        for _ in range(5):
            long = [e for e in bm.edges if e.calc_length() > cut]
            if not long:
                break
            bmesh.ops.triangulate(bm, faces=list({f for e in long for f in e.link_faces if len(f.verts) > 4}))
            long = [e for e in bm.edges if e.calc_length() > cut]
            bmesh.ops.subdivide_edges(bm, edges=long, cuts=1, use_grid_fill=True)
        bmesh.ops.triangulate(bm, faces=bm.faces[:])
        bm.normal_update()
        tree = BVHTree.FromBMesh(bm)
        col = bm.loops.layers.color.new("Color")
        uvl = bm.loops.layers.uv.new("UV")
        cache = {}
        for f in bm.faces:
            soft = f[self.soft]
            mid = f.calc_center_median()
            ax = max(range(3), key=lambda i: abs(f.normal[i]))
            for lp in f.loops:
                v = lp.vert
                n = v.normal if soft else f.normal
                key = (v.index, tuple(round(c, 2) for c in n))
                if key not in cache:
                    o = v.co.lerp(mid, 0.06) + n * 0.004
                    q = Vector((0, 0, 1)).rotation_difference(n)
                    hit = 0.0
                    for ray in RAYS:
                        d = q @ ray
                        h = tree.ray_cast(o, d, reach)
                        dist = h[3]
                        if floor and d.y < -1e-3:
                            df = o.y / -d.y
                            if df < reach and (dist is None or df < dist):
                                dist = df
                        if dist is not None:
                            # A corner that is tucked in under another piece says
                            # nothing about the face it belongs to.
                            hit += 0.30 if dist < 0.02 else 1 - dist / reach * 0.6
                    cache[key] = max(0.50, 1 - dark * min(1.0, hit / len(RAYS) * 1.2))
                k = cache[key]
                if f[self.edge]:
                    k = min(1.0, k * 1.22 + 0.04)
                else:
                    k *= 0.90
                lp[col] = (k, k, k, 1)
                c = v.co
                lp[uvl].uv = ((c.z, c.y) if ax == 0 else (c.x, c.z) if ax == 1 else (c.x, c.y))
            f.smooth = bool(soft)
        # to Blender's directions: x, -z, y
        for v in bm.verts:
            v.co = Vector((v.co.x, -v.co.z, v.co.y))
        me = bpy.data.meshes.new(self.name)
        bm.to_mesh(me)
        n = len(bm.faces)
        bm.free()
        me.color_attributes.active_color_index = 0
        me.color_attributes.render_color_index = 0
        for m in self.mats:
            me.materials.append(bpy.data.materials.get(m) or bpy.data.materials.new(m))
        ob = bpy.data.objects.new(self.name, me)
        bpy.context.collection.objects.link(ob)
        bpy.ops.object.select_all(action="DESELECT")
        ob.select_set(True)
        bpy.context.view_layer.objects.active = ob
        bpy.ops.export_scene.gltf(filepath=os.path.join(out, self.name + ".glb"), export_format="GLB", use_selection=True,
                                  export_yup=True, export_animations=False, export_vertex_color="ACTIVE", export_all_vertex_colors=False)
        bpy.data.objects.remove(ob)
        print("PIECE %-18s tris %5d  %s" % (self.name, n, ",".join(self.mats)))
