"""The sitting pose, made for the camper's own sofa.

The sofa is as high as a counter (0.80 m) and very deep. Feet on the floor would
only be leaning against it, so everybody sits well up on the cushion with the
knees over the front edge and the lower legs hanging. Placement is the same for all figures: put the model on
the floor right under the front edge, facing away from the sofa. In Blender
space the sofa is the block y > 0, z < SEAT, and the figure looks along -Y.

Nothing here is guessed per figure: how high the hips are and where the hands
rest is solved on the bent mesh itself, and the arms are placed joint by joint so the hands stay put while the body breathes."""
import math
import bpy
import numpy as np
from mathutils import Vector, Matrix
from mathutils.bvhtree import BVHTree

SEAT, PRESS = 0.80, 0.018
ARM = ("upperarm", "forearm", "hand", "shoulder")
Rx = lambda deg, ax="X": Matrix.Rotation(math.radians(deg), 3, ax)


class Sofa:
    def __init__(self, rig, key_pose, has_tail):
        self.rig, self.key_pose, self.has_tail = rig, key_pose, has_tail
        self.ob = next(o for o in bpy.data.objects if o.type == "MESH" and o.vertex_groups)
        me = self.ob.data
        names = [g.name for g in self.ob.vertex_groups]
        self.dom = [names[max(v.groups, key=lambda g: g.weight).group] if v.groups else "" for v in me.vertices]
        self.polys = [tuple(p.vertices) for p in me.polygons]
        arm = lambda i: self.dom[i].split(".")[0] in ARM
        self.body = [p for p in self.polys if not any(arm(i) for i in p)]
        self.lap = [p for p in self.body if all(self.dom[i].split(".")[0] in ("thigh", "shin", "hips") for i in p)]
        self.calf = np.array([d.split(".")[0] in ("shin", "foot") for d in self.dom])
        self.low = np.array([d.split(".")[0] in ("hips", "thigh", "spine") for d in self.dom])
        self.foot = np.array([d.startswith("foot") for d in self.dom])
        self.tail = np.array([d == "tail" for d in self.dom])
        self.hand = {s: [i for i, d in enumerate(self.dom) if d == "hand" + s] for s in (".L", ".R")}
        self.fore = {s: [i for i, d in enumerate(self.dom) if d == "forearm" + s] for s in (".L", ".R")}
        self.edges = np.array([tuple(e.vertices) for e in me.edges])
        self.b = rig.data.bones
        self.H = max(v.co.z for v in me.vertices)
        self.wide = 0.75
        self.solve()

    def put(self, rots, loc):
        self.key_pose(self.rig, None, rots, loc)
        bpy.context.view_layer.update()
        ev = self.ob.evaluated_get(bpy.context.evaluated_depsgraph_get())
        me = ev.to_mesh()
        co = np.empty(len(me.vertices) * 3); me.vertices.foreach_get("co", co)
        ev.to_mesh_clear()
        M = np.array(self.ob.matrix_world)
        return co.reshape(-1, 3) @ M[:3, :3].T + M[:3, 3]

    def legs(self, slope, toe=16.0):
        up = 90 - slope
        p = {}
        for s, sg in ((".L", 1), (".R", -1)):
            p["thigh" + s] = [("X", -up), ("Z", 3.0 * sg)]
            p["shin" + s] = [("Z", -3.0 * sg), ("X", up)]
            p["foot" + s] = [("X", toe)]
        p["spine"] = [("X", -2)]; p["chest"] = [("X", -3)]
        return p

    def solve(self):
        hip = self.b["thigh.L"].head_local
        back = 0.115 * self.H                      # hip joint this far behind the edge
        def test(slope):
            co = self.put(self.legs(slope), {"root": (0, back - hip.y, 0)})
            e = self.edges[self.low[self.edges].all(1)]
            pts = np.concatenate([co[self.low]] + [co[e[:, 0]] * (1 - t) + co[e[:, 1]] * t for t in (.25, .5, .75)])
            lift = SEAT - PRESS - pts[pts[:, 1] > 0.0][:, 2].min()
            return lift, co[self.foot][:, 2].min() + lift
        self.slope = 6.0
        lift, gap = test(self.slope)
        for _ in range(12):                        # calves and heels hang free of the front
            co = self.put(self.legs(self.slope), {"root": (0, back - hip.y, lift)})
            near = co[self.calf & (co[:, 2] < SEAT)][:, 1].max()
            if near < -0.012: break
            back -= near + 0.014
            lift, gap = test(self.slope)
        self.loc = {"root": (0, back - hip.y, lift)}
        self.gap = gap
        self.base = self.legs(self.slope)
        if self.has_tail:                          # the tail lies on the cushion
            lo, hi = 20.0, 130.0
            for _ in range(9):
                m = 0.5 * (lo + hi); co = self.put({**self.base, "tail": ("X", m)}, self.loc)
                if co[self.tail][:, 2].min() < SEAT + 0.004: lo = m
                else: hi = m
            self.base["tail"] = [("X", hi)]
        self.hands()

    # ---------------------------------------------------------------- arms
    def deltas(self, rots):
        """World turn of every bone (compared with the rest pose)."""
        D = {}
        for b in self.b:                           # parents come first
            R = Matrix.Identity(3)
            r = rots.get(b.name) or []
            for ax, deg in ([r] if isinstance(r, tuple) else r):
                R = (ax if deg is None else Rx(deg, ax)) @ R
            D[b.name] = (D[b.parent.name] if b.parent else Matrix.Identity(3)) @ R
        return D

    def point(self, D, name, loc):
        """Where the head of a bone ends up."""
        chain, b = [], self.b[name]
        while b: chain.append(b); b = b.parent
        chain.reverse()
        p = chain[0].head_local + Vector(loc["root"])
        for a, c in zip(chain, chain[1:]):
            p = p + D[a.name] @ (c.head_local - a.head_local)
        return p

    def arm(self, rots, loc, s, wrist, fingers, normal):
        """Two-bone reach: the hand lies with its back along `normal`."""
        sg = 1 if s == ".L" else -1
        D = self.deltas(rots)
        J = self.point(D, "upperarm" + s, loc)
        U, F_, H_ = self.b["upperarm" + s], self.b["forearm" + s], self.b["hand" + s]
        a, b = U.length, F_.length
        v = wrist - J; d = min(v.length, (a + b) * 0.985); v = v.normalized()
        pole = Vector((sg * self.wide, 0.75, -0.25)); pole = (pole - v * pole.dot(v)).normalized()
        c = (a * a + d * d - b * b) / (2 * a * d); c = max(-1, min(1, c))
        E = J + v * a * c + pole * a * math.sqrt(1 - c * c)
        W = J + v * d
        def frame(x, n):
            x = x.normalized(); n = (n - x * n.dot(x)).normalized(); y = n.cross(x)
            return Matrix((x, n, y)).transposed()
        n1 = (E - J).cross(W - E)
        n0 = Vector((-1, 0, 0))
        dU = frame(E - J, n1) @ frame(U.tail_local - U.head_local, n0).transposed()
        dF = frame(W - E, n1) @ frame(F_.tail_local - F_.head_local, n0).transposed()
        # hand: fingers along the thigh, back of the hand up
        h0 = H_.tail_local - H_.head_local
        dH = frame(fingers, normal) @ frame(h0, Vector((sg, 0, 0))).transposed()
        # the forearm shares the turn of the hand
        q = (dF.inverted() @ dH).to_quaternion()
        ax = (F_.tail_local - F_.head_local).normalized()
        tw = 2 * math.atan2(Vector((q.x, q.y, q.z)).dot(ax), q.w)
        tw = (tw + math.pi) % (2 * math.pi) - math.pi
        dF = dF @ Matrix.Rotation(tw * 0.55, 3, ax)
        par = D["shoulder" + s]
        out = dict(rots)
        out["upperarm" + s] = [(par.inverted() @ dU, None)]
        out["forearm" + s] = [(dU.inverted() @ dF, None)]
        out["hand" + s] = [(dF.inverted() @ dH, None)]
        return out, (wrist - W).length

    def depth(self, co, idx, tree):
        """How deep the deepest of these vertices lies inside the body."""
        worst = 0.0
        for i in idx:
            p = Vector(co[i]); q, n, _, dist = tree.find_nearest(p, 0.10)
            if q is not None and (p - q).dot(n) < 0: worst = max(worst, dist)
        return worst

    def judge(self, base, loc, goal, wide, tree):
        """How well a pair of hand goals works: (inside hand, inside forearm,
        mesh), or None when the arms cannot reach that far."""
        rots, self.wide = base, wide
        for s in (".L", ".R"):
            rots, miss = self.arm(rots, loc, s, *goal[s])
            if miss > 0.012: return None
        q = self.put(rots, loc)
        return (max(self.depth(q, self.hand[s], tree) for s in goal), max(self.depth(q, self.fore[s], tree) for s in goal), q)

    def hands(self):
        co = self.put(self.base, self.loc)
        tree = BVHTree.FromPolygons([Vector(c) for c in co], self.body)
        lap = BVHTree.FromPolygons([Vector(c) for c in co], self.lap)
        D = self.deltas(self.base)
        L, H = self.b["hand.L"].length, self.H
        best = None
        def offer(goal, wide, cost, where):
            nonlocal best
            r = self.judge(self.base, self.loc, goal, wide, tree)
            if r is None: return False
            hand, fore, q = r
            # the two hands must not run into each other either
            meet = max(0.0, 0.004 - q[self.hand[".L"]][:, 0].min()) if where == "belly" else 0.0
            score = 3 * (hand + meet) + max(fore - 0.008, 0) + cost
            if best is None or score < best[0]: best = (score, (hand, fore), goal, wide, where)
            return hand < 0.002 and fore < 0.008 and not meet
        # On the thighs. A big belly pushes the hands out and the elbows wider.
        for frac in (0.66, 0.78, 0.90, 1.0):
            for side in (0.006, 0.022, 0.038, 0.054):
                for wide in (0.75, 1.6, 3.5):
                    for lift in (0.0, 0.008, 0.018, 0.032):
                        goal = {}
                        for s, sg in ((".L", 1), (".R", -1)):
                            b = self.b["thigh" + s]; d = (D["thigh" + s] @ (b.tail_local - b.head_local)).normalized()
                            n = Vector((0, 0, 1)); n = (n - d * n.dot(d)).normalized()
                            c = self.point(D, "thigh" + s, self.loc) + d * b.length * frac + Vector((sg * side * H, 0, 0))
                            pts = []
                            for t in (-0.35, 0.0, 0.35):        # the hand lies on the highest of three spots
                                hit = lap.ray_cast(c + d * L * t + n * 0.6, -n)
                                if hit[0] is not None: pts.append((hit[0] - c).dot(n))
                            # most of the palm must be over the thigh, not beside it
                            if len(pts) < 3 or lap.ray_cast(c + Vector((sg * 0.012 * H, 0, 0)) + n * 0.6, -n)[0] is None or \
                                    (lap.ray_cast(c + Vector((sg * 0.012 * H, 0, 0)) + n * 0.6, -n)[0] - c).dot(n) < max(pts) - 0.035 * H: break
                            c = c + n * (max(pts) + 0.0135 * H + lift)
                            f = (d + Vector((-sg * 0.16, 0, 0))).normalized()
                            wrist = c - f * L * 0.46 + n * 0.004 * H
                            goal[s] = (wrist, (c + f * L * 0.5 - wrist).normalized(), (n + Vector((sg * 0.14, 0, 0))).normalized())
                        if len(goal) < 2: break
                        if offer(goal, wide, lift * 0.3 + abs(frac - 0.72) * 0.02 + (side - 0.006) * 0.2 + (wide - .75) * 0.003, "thighs"): break
        # Where a belly or a wide coat is in the way: hands folded on the belly.
        if best is None or best[0] > 0.02:
            hip = self.point(D, "thigh.L", self.loc).z
            for z in (0.07, 0.10, 0.13, 0.16, 0.19):
                for x in (0.030, 0.045, 0.062, 0.080):
                    for wide in (1.2, 2.5, 6.0):
                        for lift in (0.004, 0.012, 0.022, 0.035):
                            goal = {}
                            for s, sg in ((".L", 1), (".R", -1)):
                                f0 = Vector((-sg, 0, -0.10)).normalized()
                                hit, n = None, None
                                for t in (-0.45, 0.0, 0.45):
                                    h = tree.ray_cast(Vector((sg * x * H, -2, hip + z * H)) + f0 * L * t, Vector((0, 1, 0)))
                                    if h[0] is None: continue
                                    if t == 0: n = h[1]
                                    if hit is None or h[0].y < hit: hit = h[0].y
                                if hit is None or n is None: break
                                n = (n + Vector((0, -0.6, 0))).normalized()
                                c = Vector((sg * x * H, hit, hip + z * H)) + n * (0.0135 * H + lift)
                                f = (f0 - n * f0.dot(n)).normalized()
                                goal[s] = (c - f * L * 0.46, f, n)
                            if len(goal) < 2: continue
                            if offer(goal, wide, 0.010 + lift * 0.3 + abs(z - .10) * 0.05 + abs(x - .05) * 0.1 + wide * 0.0006, "belly"): break
        self.goal, self.elbow = best[2], best[3]
        print("sofa: soles %.2f above the floor, hands on the %s, elbows %.1f; inside the body: hand %.3f forearm %.3f" % (
            self.gap, best[4], best[3], *best[1]))

    def pose(self, extra=None, swing=0.0):
        """One key of the sitting loop: the hands stay on the thighs and a
        hanging leg swings a little forward."""
        p = {k: list(v) if isinstance(v, list) else [v] for k, v in self.base.items()}
        for k, v in (extra or {}).items():
            p[k] = p.get(k, []) + (v if isinstance(v, list) else [v])
        if swing: p["shin.L"] = p["shin.L"] + [("X", -swing)]; p["foot.L"] = p["foot.L"] + [("X", swing * 0.4)]
        self.wide = self.elbow
        for s in (".L", ".R"):
            p, _ = self.arm(p, self.loc, s, *self.goal[s])
        return p

    # -------------------------------------------------------- warming hands
    def warm_solve(self, base, chest_z):
        """Palms together in front of the chest, as far out as a belly needs,
        with the elbows held wide enough to go round it."""
        loc = {"root": (0, 0, 0)}
        co = self.put(base, loc)
        tree = BVHTree.FromPolygons([Vector(c) for c in co], self.body)
        L, H = self.b["hand.L"].length, self.H
        best = None
        for z in (-0.05, -0.025, -0.075, 0.0, 0.03):
            hit = max([-(h[0].y) for x in (-.03, 0, .03) for h in [tree.ray_cast(Vector((x, -2, chest_z + z * H)), Vector((0, 1, 0)))] if h[0] is not None] or [0.2])
            for out in (0.03, 0.05, 0.075, 0.10, 0.13):
                for wide in (0.9, 2.0, 5.0):
                    g = self.warm_goal(chest_z + z * H, -(hit + out * H), 0.0)
                    r = self.judge(base, loc, g, wide, tree)
                    if r is None: continue
                    score = 3 * r[0] + max(r[1] - 0.008, 0) + abs(z + 0.05) * 0.12 + (out - .03) * 0.15 + (wide - .9) * 0.002
                    if best is None or score < best[0]: best = (score, r[:2], chest_z + z * H, -(hit + out * H), wide)
        self.warm_at = best
        print("warm: hands %.3f in front, elbows %.1f; inside the body: hand %.3f forearm %.3f" % (-best[3], best[4], *best[1]) if best else "warm: out of reach")
        return best is not None

    def warm_goal(self, z, y, rub):
        L, H = self.b["hand.L"].length, self.H
        big = max(abs(self.ob.data.vertices[i].co.x - self.b["hand.L"].head_local.x) for i in self.hand[".L"])
        g = {}
        for s, sg in ((".L", 1), (".R", -1)):
            f = Vector((-sg * 0.10, -0.72, 0.62)).normalized()
            c = Vector((sg * 0.0155 * H, y, z)) + f * sg * rub * H
            g[s] = (c - f * L * 0.5, f, Vector((sg, 0, 0)))
        return g

    def warm(self, base, rub):
        loc = {"root": (0, 0, 0)}
        self.wide = self.warm_at[4]
        p = dict(base)
        for s, g in self.warm_goal(self.warm_at[2], self.warm_at[3], rub).items():
            p, _ = self.arm(p, loc, s, *g)
        return p
