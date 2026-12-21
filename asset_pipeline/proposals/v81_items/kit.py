"""v81 kit: small low-poly item models painted with the game's own sprites.

Everything is built in Godot's axes (metres, +Y up, the viewer on +Z) and
written straight to .glb. A part is a mesh with flat faces and a region of the
item's one texture atlas. Regions are cut out of Codex's sprites with a warp,
so a label, a rust stain or a weave on the model is the painted one.

Parts can sit under named nodes (lid, cap, pill ...) that item_anims.gd moves.
"""
import json, math, struct, io
import numpy as np
import cv2
from PIL import Image
import bpy  # noqa: F401  (gives us mathutils)
from mathutils import Vector
from mathutils.geometry import delaunay_2d_cdt

GAME = "."
_cache = {}


def cross2(a, b):
    return a[0]*b[1] - a[1]*b[0]


def sprite(name):
    """RGBA sprite. 'sheet:col,row' names cut a tile out of the old sheets."""
    if name in _cache:
        return _cache[name]
    if ":" in name:
        sheet, at = name.split(":")
        c, r = map(int, at.split(","))
        im = Image.open(f"{GAME}/art/{sheet}.png").convert("RGBA")
        cols = {"sprites": 4, "props": 2}[sheet]
        w, h = im.width // cols, im.height // 2
        im = im.crop((c * w, r * h, c * w + w, r * h + h))
    else:
        im = Image.open(f"{GAME}/art/{name}.png").convert("RGBA")
    a = np.array(im)
    # Bleed the colours outwards, so a sample on the outline is never see-through.
    solid = a[..., 3] > 200
    if not solid.all():
        from scipy import ndimage
        _, idx = ndimage.distance_transform_edt(~solid, return_indices=True)
        rgb = a[..., :3][idx[0], idx[1]]
        a = np.dstack([rgb, a[..., 3]])
    _cache[name] = a
    return a


def patch(name, quad, w, h, rot=0):
    """The four sprite corners TL, TR, BR, BL warped to a w x h picture."""
    src = sprite(name)[..., :3]
    M = cv2.getPerspectiveTransform(np.float32([[0, 0], [w, 0], [w, h], [0, h]]), np.float32(quad))
    ys, xs = np.mgrid[0:h, 0:w]
    p = np.stack([xs + .5, ys + .5, np.ones_like(xs)], -1) @ M.T
    x = np.clip((p[..., 0] / p[..., 2]).astype(int), 0, src.shape[1] - 1)
    y = np.clip((p[..., 1] / p[..., 2]).astype(int), 0, src.shape[0] - 1)
    return np.rot90(src[y, x], rot).copy()


def box_patch(name, x0, y0, x1, y1, w, h, rot=0):
    return patch(name, [(x0, y0), (x1, y0), (x1, y1), (x0, y1)], w, h, rot)


def mirror(img, nx=1, ny=1):
    """Tile a patch without seams by flipping every other copy."""
    row = np.concatenate([img if i % 2 == 0 else img[:, ::-1] for i in range(nx)], 1)
    return np.concatenate([row if i % 2 == 0 else row[::-1] for i in range(ny)], 0)


def hexc(s):
    return np.array([int(s[i:i + 2], 16) for i in (0, 2, 4)], np.uint8)


def speckle(cols, w, h, seed=1, weights=None):
    """Flat painted colour with a few worn pixels: only for hidden sides."""
    r = np.random.default_rng(seed)
    pal = np.stack([hexc(c) for c in cols])
    p = weights or ([1.0] if len(cols) == 1 else [0.72] + [0.28 / (len(cols) - 1)] * (len(cols) - 1))
    return pal[r.choice(len(cols), (h, w), p=p)]


def braid(cols, w=12, h=12):
    """Rope: slanted strands, dark in the grooves."""
    pal = np.stack([hexc(c) for c in cols])
    ys, xs = np.mgrid[0:h, 0:w]
    k = ((xs + ys) % 6)
    return pal[np.array([0, 1, 2, 3, 2, 1])[k] % len(cols)]


def rx(a):
    c, s = math.cos(math.radians(a)), math.sin(math.radians(a))
    return np.array([[1, 0, 0], [0, c, -s], [0, s, c]])


def ry(a):
    c, s = math.cos(math.radians(a)), math.sin(math.radians(a))
    return np.array([[c, 0, s], [0, 1, 0], [-s, 0, c]])


def rz(a):
    c, s = math.cos(math.radians(a)), math.sin(math.radians(a))
    return np.array([[c, -s, 0], [s, c, 0], [0, 0, 1]])


def rrect(w, h, r, n=2):
    """Rounded rectangle, counter-clockwise from the lower right."""
    pts = []
    for cx, cy, a0 in ((w/2-r, -h/2+r, -90), (w/2-r, h/2-r, 0), (-w/2+r, h/2-r, 90), (-w/2+r, -h/2+r, 180)):
        for i in range(n):
            a = math.radians(a0 + 90 * (i / (n - 1) if n > 1 else .5))
            pts.append((cx + r * math.cos(a), cy + r * math.sin(a)))
    return pts


class Item:
    def __init__(self, name):
        self.name = name
        self.regions = []
        self.nodes = {"": {"pos": (0, 0, 0), "parent": None, "parts": []}}

    # ------------------------------------------------------------ building
    def node(self, name, pos=(0, 0, 0), parent=""):
        self.nodes[name] = {"pos": tuple(map(float, pos)), "parent": parent, "parts": []}
        return name

    def tex(self, img):
        self.regions.append(np.ascontiguousarray(img[..., :3]))
        return len(self.regions) - 1

    def add(self, faces, reg, node="", cls="std", rot=None, at=(0, 0, 0)):
        """faces: list of ([xyz...], [uv...]) polygons, wound counter-clockwise."""
        if isinstance(reg, np.ndarray):
            reg = self.tex(reg)
        at = np.array(at, float)
        for ps, uv in faces:
            ps = np.array(ps, float)
            if rot is not None:
                ps = ps @ rot.T
            self.nodes[node]["parts"].append((cls, ps + at, np.array(uv, float), reg))

    def lathe(self, prof, reg, segs=10, squash=1.0, vs=None, caps=True, **kw):
        """prof: (radius, y) from top to bottom. u runs round it with .5 at the
        front (+Z); v follows the profile unless vs is given."""
        if isinstance(reg, np.ndarray):
            reg = self.tex(reg)
        if vs is None:
            d = [0.0]
            for (r0, y0), (r1, y1) in zip(prof, prof[1:]):
                d.append(d[-1] + math.hypot(r1 - r0, y1 - y0))
            vs = [x / max(d[-1], 1e-9) for x in d]

        def P(r, y, k):
            t = math.tau * (k / segs) - math.pi
            return (r * math.sin(t), y, r * math.cos(t) * squash)
        f = []
        for i in range(len(prof) - 1):
            (r0, y0), (r1, y1) = prof[i], prof[i + 1]
            for k in range(segs):
                u0, u1 = k / segs, (k + 1) / segs
                a, b, c, d_ = P(r0, y0, k), P(r0, y0, k + 1), P(r1, y1, k + 1), P(r1, y1, k)
                if r0 < 1e-6:
                    f.append(([d_, c, a], [(u0, vs[i+1]), (u1, vs[i+1]), ((u0+u1)/2, vs[i])]))
                elif r1 < 1e-6:
                    f.append(([a, d_, b], [(u0, vs[i]), ((u0+u1)/2, vs[i+1]), (u1, vs[i])]))
                else:
                    f.append(([a, d_, c, b], [(u0, vs[i]), (u0, vs[i+1]), (u1, vs[i+1]), (u1, vs[i])]))
        self.add(f, reg, **kw)

    def disc(self, r, y, reg, up=True, segs=10, squash=1.0, inner=0.0, **kw):
        """A flat lid; the region is a square picture seen from above."""
        ring = [(math.sin(math.tau*k/segs - math.pi), math.cos(math.tau*k/segs - math.pi)) for k in range(segs)]
        uv = lambda x, z, q: (.5 + x*q*.49, .5 + z*q*.49)
        f = []
        if inner <= 0:
            ps = [(x*r, y, z*r*squash) for x, z in ring]
            us = [uv(x, z, 1) for x, z in ring]
            f.append((ps, us) if up else (ps[::-1], us[::-1]))
        else:
            q = inner / r
            for k in range(segs):
                (x0, z0), (x1, z1) = ring[k], ring[(k+1) % segs]
                ps = [(x0*r, y, z0*r), (x1*r, y, z1*r), (x1*inner, y, z1*inner), (x0*inner, y, z0*inner)]
                us = [uv(x0, z0, 1), uv(x1, z1, 1), uv(x1, z1, q), uv(x0, z0, q)]
                f.append((ps, us) if up else (ps[::-1], us[::-1]))
        self.add(f, reg, **kw)

    def turned(self, name, top, bot, prof, height, y0=0.0, r_scale=1.0, back="edge", fill=.9, w=None,
               h=None, segs=10, squash=1.0, back_from=.66, side=1, **kw):
        """A round thing seen from the side in a sprite, at any tilt. top/bot
        are the ends of its axis in sprite pixels, prof is (half width px,
        t 0..1). The painted front wraps round; the back repeats only the
        outer bands, so a label is on one side."""
        top, bot = np.array(top, float), np.array(bot, float)
        ax = bot - top
        L = np.linalg.norm(ax)
        s = height / L
        n = np.array([-ax[1], ax[0]]) / L     # points to the sprite's right for an upright thing
        if n[0] < 0:
            n = -n
        n = n * side
        src = sprite(name)[..., :3]
        mw = max(p[0] for p in prof)
        k = src.shape[1] / 128 if src.shape[1] > 300 else 1.0   # old sheets have big pixels
        W = w or int(np.clip(mw * math.pi / k, 16, 128))
        H = h or int(np.clip(L / k, 8, 140))
        th = (np.arange(W) + .5) / W * math.tau - math.pi
        sn = np.sin(th)
        front = np.cos(th) >= 0
        if back == "edge":
            q = np.abs(sn)
            sn = np.where(front, sn, np.sign(sn) * (back_from + (1 - back_from) * q))
        ts = (np.arange(H) + .5) / H
        t0, t1 = prof[0][1], prof[-1][1]
        tt = t0 + (t1 - t0) * ts
        hw = np.interp(tt, [p[1] for p in prof], [p[0] for p in prof])
        c = top + ax * tt[:, None]
        X = c[:, 0:1] + n[0] * hw[:, None] * fill * sn[None]
        Y = c[:, 1:2] + n[1] * hw[:, None] * fill * sn[None]
        img = src[np.clip(Y.astype(int), 0, src.shape[0]-1), np.clip(X.astype(int), 0, src.shape[1]-1)]
        pr = [(p[0]*s*r_scale, y0 + height*(1 - p[1])) for p in prof]
        vs = [(p[1]-t0)/(t1-t0) for p in prof]
        self.lathe(pr, img, segs=segs, squash=squash, vs=vs, **kw)
        return s

    def prism(self, poly, depth, front, side=None, back=None, axis="z", bevel=0.0, wrap=False, **kw):
        """A cut-out shape with thickness. axis z: front looks at +Z; y: front
        is the top; x: front looks at +X (polygon is then (-z, y))."""
        poly = np.array(poly, float)
        if np.sum(poly[:, 0]*np.roll(poly[:, 1], -1) - np.roll(poly[:, 0], -1)*poly[:, 1]) < 0:
            poly = poly[::-1]
        lo, hi = poly.min(0), poly.max(0)
        inner = poly
        if bevel > 0:
            c = (lo + hi) / 2
            inner = c + (poly - c) * (1 - 2 * bevel / (hi - lo))
        conv = {"z": lambda x, y, d: (x, y, d), "y": lambda x, y, d: (x, d, -y), "x": lambda x, y, d: (d, y, -x)}[axis]
        uv = lambda p: ((p[0]-lo[0])/(hi[0]-lo[0]), 1-(p[1]-lo[1])/(hi[1]-lo[1]))
        front = self.tex(front) if isinstance(front, np.ndarray) else front
        side = front if side is None else (self.tex(side) if isinstance(side, np.ndarray) else side)
        back = front if back is None else (self.tex(back) if isinstance(back, np.ndarray) else back)
        tris = tri_poly(inner)
        d = depth / 2
        self.add([([conv(*inner[i], d) for i in t], [uv(inner[i]) for i in t]) for t in tris], front, **kw)
        self.add([([conv(*inner[i], -d) for i in t[::-1]], [uv(inner[i]) for i in t[::-1]]) for t in tris], back, **kw)
        n = len(poly)
        per = np.concatenate([[0], np.cumsum(np.linalg.norm(np.roll(poly, -1, 0) - poly, axis=1))])
        f, b = [], []
        e = d - bevel
        for i in range(n):
            j = (i + 1) % n
            u0, u1 = (per[i]/per[-1], per[i+1]/per[-1]) if wrap else (0, 1)
            f.append(([conv(*poly[i], e), conv(*poly[i], -e), conv(*poly[j], -e), conv(*poly[j], e)],
                      [(u0, 0), (u0, 1), (u1, 1), (u1, 0)]))
            if bevel > 0:
                for sg in (1, -1):
                    q = [conv(*inner[i], d*sg), conv(*poly[i], e*sg), conv(*poly[j], e*sg), conv(*inner[j], d*sg)]
                    w_ = [uv(inner[i]), uv(poly[i]), uv(poly[j]), uv(inner[j])]
                    b.append((q, w_) if sg > 0 else (q[::-1], w_[::-1]))
        self.add(f, side, **kw)
        if b:
            self.add(b, front, **kw)

    def box(self, c, size, reg, faces=None, bevel=None, **kw):
        """faces: regions for some of front/back/left/right/top/bottom."""
        w, h, d = size
        faces = dict(faces or {})
        reg = self.tex(reg) if isinstance(reg, np.ndarray) else reg
        rot = kw.pop("rot", None)
        for k in faces:
            if isinstance(faces[k], np.ndarray):
                faces[k] = self.tex(faces[k])
        self.frustum(c, (w, d), (w, d), h, reg, faces, rot=rot, bevel=min(size)*.12 if bevel is None else bevel, **kw)

    def frustum(self, c, bot, top, h, reg, faces=None, bevel=0.0, rot=None, shift=(0, 0), **kw):
        """A block that can narrow towards the top; edges cut by a small bevel."""
        faces = faces or {}
        reg = self.tex(reg) if isinstance(reg, np.ndarray) else reg
        g = lambda k: self.tex(faces[k]) if isinstance(faces.get(k), np.ndarray) else faces.get(k, reg)
        b = bevel
        (w0, d0), (w1, d1) = bot, top
        def corner(sx, sy, sz, ax):
            w, d = (w1, d1) if sy > 0 else (w0, d0)
            ox, oz = shift if sy > 0 else (0, 0)
            x, y, z = w/2 - (0 if ax == 0 else b), h/2 - (0 if ax == 1 else b), d/2 - (0 if ax == 2 else b)
            return (sx*max(x, .0002) + ox, sy*y, sz*max(z, .0002) + oz)
        uvs = [(0, 1), (1, 1), (1, 0), (0, 0)]
        F = {"front": [(-1, -1, 1), (1, -1, 1), (1, 1, 1), (-1, 1, 1)], "back": [(1, -1, -1), (-1, -1, -1), (-1, 1, -1), (1, 1, -1)],
             "right": [(1, -1, 1), (1, -1, -1), (1, 1, -1), (1, 1, 1)], "left": [(-1, -1, -1), (-1, -1, 1), (-1, 1, 1), (-1, 1, -1)],
             "top": [(-1, 1, 1), (1, 1, 1), (1, 1, -1), (-1, 1, -1)], "bottom": [(-1, -1, -1), (1, -1, -1), (1, -1, 1), (-1, -1, 1)]}
        AX = {"front": 2, "back": 2, "left": 0, "right": 0, "top": 1, "bottom": 1}
        for k, cs in F.items():
            self.add([([corner(*p, AX[k]) for p in cs], uvs)], g(k), rot=rot, at=c, **kw)
        if b <= 0:
            return
        bands = []
        ctr = np.zeros(3)
        def poly(ps):
            ps = np.array(ps)
            n = np.cross(ps[1]-ps[0], ps[2]-ps[0])
            if n @ (ps.mean(0) - ctr) < 0:
                ps = ps[::-1]
            return ps
        for s1 in (-1, 1):
            for s2 in (-1, 1):
                bands.append((poly([corner(-1, s1, s2, 1), corner(1, s1, s2, 1), corner(1, s1, s2, 2), corner(-1, s1, s2, 2)]), (0, 1)))
                bands.append((poly([corner(s1, -1, s2, 0), corner(s1, 1, s2, 0), corner(s1, 1, s2, 2), corner(s1, -1, s2, 2)]), (0, 1)))
                bands.append((poly([corner(s1, s2, -1, 0), corner(s1, s2, 1, 0), corner(s1, s2, 1, 1), corner(s1, s2, -1, 1)]), (0, 1)))
                for s3 in (-1, 1):
                    bands.append((poly([corner(s1, s2, s3, a) for a in range(3)]), None))
        self.add([(p, [(.02, .02), (.98, .02), (.98, .1), (.02, .1)][:len(p)]) for p, _ in bands], reg, rot=rot, at=c, **kw)

    def tube(self, path, r, reg, sides=6, closed=False, caps=True, flat=1.0, taper=None, step=1.0, **kw):
        """A bent bar, cable or rope along points. flat < 1 squashes it (a strap)."""
        P = [np.array(p, float) for p in path]
        n = len(P)
        reg = self.tex(reg) if isinstance(reg, np.ndarray) else reg
        rings = []
        up = None
        for i in range(n):
            a = P[(i-1) % n] if closed or i > 0 else P[i]
            b = P[(i+1) % n] if closed or i < n-1 else P[i]
            t = b - a
            t /= np.linalg.norm(t) + 1e-12
            if up is None:
                up = np.array([0, 0, 1.]) if abs(t[2]) < .8 else np.array([0, 1., 0])
            x = np.cross(up, t)
            x /= np.linalg.norm(x) + 1e-12
            y = np.cross(t, x)
            up = y
            q = r * (taper[i] if taper else 1)
            rings.append([P[i] + x*q*math.cos(math.tau*k/sides) + y*q*flat*math.sin(math.tau*k/sides) for k in range(sides)])
        f = []
        m = n if closed else n-1
        for i in range(m):
            A, B = rings[i], rings[(i+1) % n]
            v0, v1 = (0, step) if i % 2 == 0 else (step, 0)
            if closed and i == m - 1:   # a closed ring frame can end turned: join the nearest points
                off = min(range(sides), key=lambda o: sum(np.linalg.norm(A[k]-B[(k+o) % sides]) for k in range(sides)))
                B = B[off:] + B[:off]
            for k in range(sides):
                j = (k+1) % sides
                f.append(([A[k], A[j], B[j], B[k]], [(k/sides, v0), ((k+1)/sides, v0), ((k+1)/sides, v1), (k/sides, v1)]))
        if not closed and caps:
            u = [(.5+.5*math.cos(math.tau*k/sides), .5+.5*math.sin(math.tau*k/sides)) for k in range(sides)]
            f.append((rings[0][::-1], u))
            f.append((rings[-1], u))
        self.add(f, reg, **kw)

    def relief(self, name, s, origin, thick, edge=.45, soft=None, axis="z", flip=False, clip=None, sx=None,
               tol=1.2, grid=9, hfn=None, img=None, inset=1.6, alpha=128, **kw):
        """A shape with the outline of the sprite and a rounded body. origin is
        the sprite pixel at 0,0. thick: half thickness (m) at the middle;
        soft: pixels from the outline until it is reached. hfn(x, y, h) can
        reshape it (an axe head that narrows to its edge)."""
        a = sprite(name) if img is None else img
        mask = (a[..., 3] > alpha).astype(np.uint8)
        if clip is not None:
            m2 = np.zeros_like(mask)
            cv2.fillPoly(m2, [np.array(clip, np.int32)], 1)
            mask &= m2
        nlab, lab, st, _ = cv2.connectedComponentsWithStats(mask, connectivity=4)
        mask = (lab == 1 + np.argmax(st[1:, 4])).astype(np.uint8)
        ys, xs = np.nonzero(mask)
        x0, y0, x1, y1 = xs.min(), ys.min(), xs.max()+1, ys.max()+1
        crop = a[y0:y1, x0:x1, :3]
        # Texels outside the shape take the colour of the shape.
        from scipy import ndimage
        _, idx = ndimage.distance_transform_edt(mask[y0:y1, x0:x1] == 0, return_indices=True)
        crop = crop[idx[0], idx[1]]
        reg = self.tex(crop)
        big = cv2.resize(np.pad(mask, 2), None, fx=4, fy=4, interpolation=cv2.INTER_NEAREST)
        dt = ndimage.distance_transform_edt(np.pad(mask, 2))
        cs, hier = cv2.findContours(big, cv2.RETR_CCOMP, cv2.CHAIN_APPROX_NONE)
        pts, edges, loops = [], [], []
        for c in cs:
            if cv2.contourArea(c) < 16*12:
                continue
            c = cv2.approxPolyDP(c, tol*4, True)[:, 0].astype(float)/4 - 2 + .125
            if len(c) < 3:
                continue
            b = len(pts)
            pts += [tuple(p) for p in c]
            edges += [(b+i, b+(i+1) % len(c)) for i in range(len(c))]
            loops.append(list(range(b, b+len(c))))
        nb = len(pts)
        soft = soft or max(dt.max()*.8, 2)
        def depth_at(p):
            y, x = np.clip(p[1]+2, 0, dt.shape[0]-1), np.clip(p[0]+2, 0, dt.shape[1]-1)
            d = ndimage.map_coordinates(dt, [[y], [x]], order=1)[0]
            q = min(d/soft, 1)
            return edge + (1-edge)*math.sqrt(1-(1-q)**2)
        # Inner points: the ridge of the shape, thinned to one per grid cell.
        ridge = (dt >= ndimage.maximum_filter(dt, 5) - .01) & (dt > 2.0)
        inn = []
        for y, x in sorted(zip(*np.nonzero(ridge)), key=lambda p: -dt[p]):
            p = (x-2+.5, y-2+.5)
            if all((p[0]-q[0])**2+(p[1]-q[1])**2 > grid*grid for q in inn):
                inn.append(p)
        if dt.max() > grid*1.3:
            for y in np.arange(y0+grid/2, y1, grid):
                for x in np.arange(x0+grid/2, x1, grid):
                    if dt[int(y)+2, int(x)+2] > grid*.55 and all((x-q[0])**2+(y-q[1])**2 > (grid*.7)**2 for q in inn):
                        inn.append((x, y))
        pts += inn
        out = delaunay_2d_cdt([Vector(p) for p in pts], edges, [], 0, 1e-5)
        V = [tuple(v) for v in out[0]]
        src = [o[0] if o else -1 for o in out[3]]
        tris = []
        for t in out[2]:
            cx, cy = np.mean([V[i] for i in t], 0)
            if big[int(np.clip((cy+2)*4, 0, big.shape[0]-1)), int(np.clip((cx+2)*4, 0, big.shape[1]-1))]:
                tris.append(list(t))
        H = []
        for p, o in zip(V, src):
            h = thick * (edge if 0 <= o < nb else depth_at(p))
            H.append(hfn(p[0], p[1], h) if hfn else h)
        ox, oy = origin
        sx = sx or s
        sg = -1 if flip else 1
        def pos(p, d):
            x, y = (p[0]-ox)*sx*sg, (oy-p[1])*s
            return (x, y, d) if axis == "z" else (d, y, -x)
        ctr = {}
        def uv(i):
            x, y = V[i]
            if 0 <= src[i] < nb:   # stay off the dark outline
                gy, gx = np.gradient(dt[max(0, int(y)-1):int(y)+6, max(0, int(x)-1):int(x)+6]) if dt.size else (0, 0)
                g = np.array([np.mean(gx), np.mean(gy)])
                if np.linalg.norm(g) > 1e-3:
                    x, y = np.array([x, y]) + g/np.linalg.norm(g)*inset
            return (np.clip((x-x0)/(x1-x0), .005, .995), np.clip((y-y0)/(y1-y0), .005, .995))
        U = [uv(i) for i in range(len(V))]
        ff = []
        for t in tris:
            a_, b_, c_ = (np.array(V[i]) for i in t)
            ccw = cross2(b_-a_, c_-a_) * -sg > 0
            if not ccw:
                t = t[::-1]
            ff.append(([pos(V[i], H[i]) for i in t], [U[i] for i in t]))
            ff.append(([pos(V[i], -H[i]) for i in t[::-1]], [U[i] for i in t[::-1]]))
        # The rim between the two halves, only where a face ends.
        cnt = {}
        for t in tris:
            for i in range(3):
                e = (t[i], t[(i+1) % 3])
                cnt[tuple(sorted(e))] = cnt.get(tuple(sorted(e)), 0) + 1
        for t in tris:
            a_, b_, c_ = (np.array(V[i]) for i in t)
            if cross2(b_-a_, c_-a_) * -sg <= 0:
                t = t[::-1]
            for i in range(3):
                p, q = t[i], t[(i+1) % 3]
                if cnt[tuple(sorted((p, q)))] == 1:
                    ff.append(([pos(V[p], H[p]), pos(V[p], -H[p]), pos(V[q], -H[q]), pos(V[q], H[q])], [U[p], U[p], U[q], U[q]]))
        self.add(ff, reg, **kw)

    # ------------------------------------------------------------ writing
    def pack(self):
        order = sorted(range(len(self.regions)), key=lambda i: -self.regions[i].shape[0])
        area = sum((r.shape[0]+2)*(r.shape[1]+2) for r in self.regions)
        W = max(64, max(r.shape[1]+2 for r in self.regions))
        while W*W < area*1.15:
            W += 16
        x = y = rowh = 0
        place = {}
        for i in order:
            h, w = self.regions[i].shape[:2]
            if x + w + 2 > W:
                x, y, rowh = 0, y+rowh, 0
            place[i] = (x+1, y+1)
            x += w+2
            rowh = max(rowh, h+2)
        H = y+rowh
        at = np.zeros((H, W, 3), np.uint8)
        for i, (px, py) in place.items():
            r = np.pad(self.regions[i], ((1, 1), (1, 1), (0, 0)), mode="edge")
            at[py-1:py-1+r.shape[0], px-1:px-1+r.shape[1]] = r
        return at, place

    def write(self, path):
        at, place = self.pack()
        H, W = at.shape[:2]
        mats = {"std": 0, "metal": 1, "glow": 2}
        blob = bytearray()
        views, acc, meshes, nodes = [], [], [], []
        def put(arr, target):
            while len(blob) % 4:
                blob.append(0)
            views.append({"buffer": 0, "byteOffset": len(blob), "byteLength": arr.nbytes, "target": target})
            blob.extend(arr.tobytes())
            return len(views)-1
        tris = 0
        names = list(self.nodes)
        idx = {}
        for n in names:
            idx[n] = len(nodes)
            nd = {"name": n or self.name.replace(" ", "_")}
            if any(self.nodes[n]["pos"]):
                nd["translation"] = list(self.nodes[n]["pos"])
            nodes.append(nd)
        lo, hi = np.full(3, 9.), np.full(3, -9.)
        for n in names:
            kids = [idx[m] for m in names if self.nodes[m]["parent"] == n and m != n]
            for cls in mats:
                P, N, T = [], [], []
                for c, ps, uv, reg in self.nodes[n]["parts"]:
                    if c != cls:
                        continue
                    rw, rh = self.regions[reg].shape[1], self.regions[reg].shape[0]
                    px, py = place[reg]
                    uv = np.clip(uv, 0, 1)
                    w = np.stack([(px + .02 + uv[:, 0]*(rw-.04))/W, (py + .02 + uv[:, 1]*(rh-.04))/H], 1)
                    # Newell normal: works for bent quads too.
                    q = np.roll(ps, -1, 0)
                    nn = np.array([np.sum((ps[:, 1]-q[:, 1])*(ps[:, 2]+q[:, 2])), np.sum((ps[:, 2]-q[:, 2])*(ps[:, 0]+q[:, 0])),
                                   np.sum((ps[:, 0]-q[:, 0])*(ps[:, 1]+q[:, 1]))])
                    ln = np.linalg.norm(nn)
                    if ln < 1e-12:
                        continue
                    nn /= ln
                    for k in range(1, len(ps)-1):
                        P += [ps[0], ps[k], ps[k+1]]
                        T += [w[0], w[k], w[k+1]]
                        N += [nn]*3
                        tris += 1
                if not P:
                    continue
                P, N, T = (np.array(v, np.float32) for v in (P, N, T))
                if n == "":
                    lo, hi = np.minimum(lo, P.min(0)), np.maximum(hi, P.max(0))
                b = len(acc)
                acc.append({"bufferView": put(P, 34962), "componentType": 5126, "count": len(P), "type": "VEC3",
                            "min": P.min(0).tolist(), "max": P.max(0).tolist()})
                acc.append({"bufferView": put(N, 34962), "componentType": 5126, "count": len(P), "type": "VEC3"})
                acc.append({"bufferView": put(T, 34962), "componentType": 5126, "count": len(P), "type": "VEC2"})
                mname = (n or "body") + "_" + cls
                meshes.append({"name": mname, "primitives": [{"attributes": {"POSITION": b, "NORMAL": b+1, "TEXCOORD_0": b+2}, "material": mats[cls]}]})
                nodes.append({"name": mname, "mesh": len(meshes)-1})
                kids.append(len(nodes)-1)
            if kids:
                nodes[idx[n]]["children"] = kids
        png = io.BytesIO()
        Image.fromarray(at).save(png, "PNG")
        while len(blob) % 4:
            blob.append(0)
        views.append({"buffer": 0, "byteOffset": len(blob), "byteLength": len(png.getvalue())})
        blob.extend(png.getvalue())
        while len(blob) % 4:
            blob.append(0)
        def mat(name, metal, **x):
            return {"name": name, "pbrMetallicRoughness": {"baseColorTexture": {"index": 0}, "metallicFactor": metal, "roughnessFactor": .9}, **x}
        used = {"asset": {"version": "2.0", "generator": "still-here v81 kit"}, "scene": 0, "scenes": [{"nodes": [0]}],
                "nodes": nodes, "meshes": meshes, "accessors": acc, "bufferViews": views, "buffers": [{"byteLength": len(blob)}],
                "materials": [mat("std", 0.0), mat("metal", 0.6), mat("glow", 0.0, extensions={"KHR_materials_unlit": {}})],
                "extensionsUsed": ["KHR_materials_unlit"],
                "textures": [{"source": 0, "sampler": 0}], "images": [{"bufferView": len(views)-1, "mimeType": "image/png", "name": "tex"}],
                "samplers": [{"magFilter": 9728, "minFilter": 9728, "wrapS": 33071, "wrapT": 33071}]}
        js = json.dumps(used, separators=(",", ":")).encode()
        js += b" " * (-len(js) % 4)
        with open(path, "wb") as f:
            f.write(struct.pack("<4sII", b"glTF", 2, 12+8+len(js)+8+len(blob)))
            f.write(struct.pack("<I4s", len(js), b"JSON") + js + struct.pack("<I4s", len(blob), b"BIN\0") + blob)
        print(f"{self.name:18s} {tris:5d} tris  atlas {W}x{H}  size {np.round(hi-lo, 3).tolist()}")
        return tris


def tri_poly(p):
    """Triangles of a simple polygon (ear clipping), counter-clockwise."""
    p = [tuple(q) for q in p]
    ix = list(range(len(p)))
    out = []
    cr = lambda a, b, c: (b[0]-a[0])*(c[1]-a[1])-(b[1]-a[1])*(c[0]-a[0])
    guard = 0
    while len(ix) > 3 and guard < 5000:
        guard += 1
        for k in range(len(ix)):
            i, j, l = ix[k-1], ix[k], ix[(k+1) % len(ix)]
            if cr(p[i], p[j], p[l]) <= 1e-15:
                continue
            if any(cr(p[i], p[j], p[m]) > 0 and cr(p[j], p[l], p[m]) > 0 and cr(p[l], p[i], p[m]) > 0 for m in ix if m not in (i, j, l)):
                continue
            out.append([i, j, l])
            ix.pop(k)
            break
        else:
            break
    if len(ix) >= 3:
        out += [[ix[0], ix[k], ix[k+1]] for k in range(1, len(ix)-1)]
    return out
