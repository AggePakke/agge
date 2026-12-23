"""How the animals move. Every pose is worked out in the side plane: where the
hips are, how the back bends, and where each foot stands. The legs are then
solved from the feet up, so a paw that stands on the ground stays there.
Angles are degrees, positive lifts the nose. Lengths are parts of the
standing height, so the same gait fits a cat and a moose."""
import math
import numpy as np
import bpy
from mathutils import Matrix, Quaternion, Vector

FPS = 24
FORE = ("scap", "humer", "radius", "cannon", "paw")
HIND = ("thigh", "shin", "meta", "toe")


def rot(v, deg):
    a = math.radians(deg); c, s = math.cos(a), math.sin(a)
    return np.array([v[0] * c - v[1] * s, v[0] * s + v[1] * c])


def ang(v):
    return math.degrees(math.atan2(v[1], v[0]))


def ease(t):
    t = min(max(t, 0.0), 1.0); return t * t * (3 - 2 * t)


class Body:
    def __init__(self, f, rig):
        self.f, self.rig = f, rig
        fl = f.a["floor"]; self.H = fl - f.a["top"]
        P = lambda q: np.array([q[0], fl - q[2]], float)
        self.h = {b: P(v[0]) for b, v in f.a["bones"].items()}; self.t = {b: P(v[1]) for b, v in f.a["bones"].items()}
        self.par = {b: v[2] for b, v in f.a["bones"].items()}
        self.has = set(self.h)

    def solve(self, p):
        """p: x, z (hips, parts of H), pitch, and turns per bone; feet as
        fore.L=(dx, dz, cannon, toe) and so on. Returns bone turns."""
        H = self.H; ab = {"root": 0.0}; pos = {}
        turn = p.get("turn", {})
        def place(b):                                # where a bone's head ends up
            q = self.par[b]
            if q == "root": return self.h[b] + np.array([p.get("x", 0), p.get("z", 0)]) * H
            return pos[q] + rot(self.h[b] - self.h[q], ab[q])
        order = [b for b in self.h if not b.endswith(".L")]
        for b in order:
            pos[b] = place(b); ab[b] = ab[self.par[b]] + (p.get("pitch", 0) if b == "hips" else 0) + turn.get(b, 0)
        want = p.get("tail")                          # (how much, directions): the tail laid out as seen from the side
        if want:
            for i, d in enumerate(want[1]):
                b = "tail%d" % (i + 1)
                if b not in self.has: continue
                rest = ang(self.t[b] - self.h[b]) % 360; pos[b] = place(b); q = ab[self.par[b]]
                ab[b] = (q + turn.get(b, 0)) * (1 - want[0]) + (d - rest) * want[0]
        out = {b: (ab[b] - ab[self.par[b]]) for b in order}
        self.feet = {}
        for s in (".L", ".R"):
            for kind, chain in (("fore", FORE), ("hind", HIND)):
                if chain[0] + ".L" not in self.has: continue
                J = lambda b: self.h[b + ".L"]; root = self.par[chain[0] + ".L"]
                dx, dz, mt, tp = p.get(kind + s, (0, 0, 0, 0))
                base = pos[root]; ra = ab[root]; prev = ra
                a = base + rot(J(chain[0]) - self.h[root], ra)
                if kind == "fore":                   # the shoulder blade glides with the step
                    sw = p.get("scap" + s, 0) ; out["scap" + s] = sw; sa = ra + sw
                    a = a + rot(J("humer") - J("scap"), sa) - np.array([0, p.get("drop", 0) * H]); prev = sa; up, lo, me, to = chain[1:]
                else: up, lo, me, to = chain
                foot = J(to) + np.array([dx, dz]) * H + (np.array([p.get("feet", 0), 0]) * H)
                hock = foot + rot(J(me) - J(to), mt)
                l1, l2 = np.linalg.norm(J(lo) - J(up)), np.linalg.norm(J(me) - J(lo))
                v = hock - a; d = np.linalg.norm(v)
                D = min(max(d, abs(l1 - l2) * 1.05 + 1e-3), (l1 + l2) * 0.997)
                r0 = J(lo) - J(up); w = J(me) - J(up)
                sg = math.copysign(1, w[0] * r0[1] - w[1] * r0[0])
                k = math.degrees(math.acos(max(-1, min(1, (l1 * l1 + D * D - l2 * l2) / (2 * l1 * D)))))
                th = ang(v) + sg * k
                knee = a + rot(np.array([l1, 0]), th); hk = a + v / d * D
                a1 = th - ang(r0); a2 = ang(hk - knee) - ang(J(me) - J(lo))
                n = lambda q: (q + 180) % 360 - 180
                out[up + s] = n(a1 - prev); out[lo + s] = n(a2 - a1)
                am = mt; out[me + s] = n(am - a2); out[to + s] = n(tp - am)
                self.feet[kind + s] = (d / (l1 + l2), hk + rot(J(to) - J(me), mt))
        self.pos, self.ab = pos, ab
        return out

    def key(self, frame, p):
        r = self.solve(p); side = p.get("side", {}); roll = p.get("roll", {}); size = p.get("size", {})
        G = {}                                       # pitch, sway and roll in the world, handed down the chain
        def world(pb):
            if pb is None: return (0, 0, 0)
            if pb.name not in G:
                a, y, o = world(pb.parent); b = pb.name
                G[b] = (a + (r[b] if b in r else p.get("turn", {}).get(b, 0)), y + side.get(b, 0), o + roll.get(b, 0))
            return G[pb.name]
        turned = lambda g: Matrix.Rotation(math.radians(g[1]), 3, "Z") @ Matrix.Rotation(math.radians(g[2]), 3, "Y") @ Matrix.Rotation(math.radians(-g[0]), 3, "X")
        for pb in self.rig.pose.bones:
            pb.rotation_mode = "QUATERNION"
            b = pb.name; M = pb.bone.matrix_local.to_3x3()
            R = turned(world(pb.parent)).inverted() @ turned(world(pb))
            pb.rotation_quaternion = (M.inverted() @ R @ M).to_quaternion()
            pb.location = (M.inverted() @ Vector((p.get("y", 0) * self.H * self.f.px, -p.get("x", 0) * self.H * self.f.px, p.get("z", 0) * self.H * self.f.px))) if b == "hips" else Vector()
            if b.startswith("scap") and p.get("drop"): pb.location = M.inverted() @ turned(world(pb.parent)).inverted() @ Vector((0, 0, -p["drop"] * self.H * self.f.px))
            pb.keyframe_insert("rotation_quaternion", frame=frame); pb.keyframe_insert("location", frame=frame)
            if size or b.startswith(("wing", "fold")):
                k = size.get(b[:-2] if b[-2:] in (".L", ".R") else b, 1.0); pb.scale = (k, k, k); pb.keyframe_insert("scale", frame=frame)

    def clip(self, name, frames, fn, loop=True, step=2):
        act = bpy.data.actions.new(name + ("-loop" if loop else "")); self.rig.animation_data_create(); self.rig.animation_data.action = act
        worst = 0
        for fr in list(range(0, frames, step)) + [frames]:
            self.key(fr, fn(fr / frames)); worst = max([worst] + [q[0] for q in self.feet.values()])
        act.use_fake_user = True; self.rig.animation_data.action = None
        if worst > 1.0: print("   %s %s: a leg is %.2f too long" % (self.f.key, name, worst))


def wave(t, n=1, ph=0.0):
    return math.sin(2 * math.pi * (n * t + ph))


def bump(t, a, b, soft=0.25):
    """0 outside a..b, 1 inside, with eased ends."""
    w = (b - a) * soft
    return ease((t - a) / w) * ease((b - t) / w)


# How each animal carries itself.
STYLE = {
    "dog": dict(stride=.50, lift=.085, walk=26, run=13, wag=22, tail=6, look=34, breath=0.9, reach=.95),
    "cat": dict(stride=.58, lift=.075, walk=28, run=12, wag=16, tail=8, look=40, breath=0.7, reach=1.0),
    "fox": dict(stride=.52, lift=.085, walk=24, run=12, wag=8, tail=4, look=38, breath=0.9, reach=1.0),
    "wolf": dict(stride=.56, lift=.080, walk=30, run=14, wag=5, tail=3, look=30, breath=0.9, reach=1.05),
    "moose": dict(stride=.40, lift=.095, walk=40, run=18, wag=10, tail=3, look=24, breath=0.6, reach=.7),
}


def sit_pose(q, a):
    """Where the body and the feet are when an animal sits (a: 0 standing, 1 down)."""
    return {"drop": q["drop"] * a, "z": q["z"] * a, "pitch": q["pitch"] * a, "turn": dict(spine1=q["sp"][0] * a, spine2=q["sp"][1] * a, chest=q["sp"][2] * a),
            "hind.L": (q["hx"] * a, (.008 if q["pitch"] > 70 else -.004) * a, 84 * a, 24 * a), "hind.R": (q["hx"] * a, (.008 if q["pitch"] > 70 else -.004) * a, 84 * a, 24 * a),
            "fore.L": (q["fore"] * a, 0, -4 * a, 0), "fore.R": ((q["fore"] - .015) * a, 0, -4 * a, 0), "scap.L": -14 * a, "scap.R": -14 * a}


def tail_sway(t, amp, n=1, lag=.10):
    return {"tail%d" % (i + 1): amp * (0.5 + 0.25 * i) * wave(t, n, -lag * i) for i in range(4)}


def quadruped(B, f):
    k = f.key; s = STYLE[k]; big = k == "moose"
    ear = lambda a, b=None: {"ear.L": a, "ear.R": a if b is None else b}

    def breath(t, n=4):
        b = s["breath"] * (0.5 - 0.5 * math.cos(2 * math.pi * n * t)); return b

    # ---- standing
    def idle(t):
        b = breath(t, 4); look = s["look"] * (bump(t, .18, .42) - 0.8 * bump(t, .58, .82)); down = 6 * bump(t, .42, .60)
        flick = 22 * max(0, wave(t, 9)) * (bump(t, .10, .16) + bump(t, .66, .72))
        sh = .010 * wave(t, 1)
        return dict(z=-.004 + .0025 * b, y=sh, turn=dict(spine1=.4 * b, chest=-.7 * b, neck1=.8 * b - down * .4, neck2=-down * .3, head=-.4 * b - down * .3, **{"ear.L": -flick, "ear.R": -flick * .3}),
                    side=dict(neck1=look * .30, neck2=look * .30, head=look * .40, **tail_sway(t, s["wag"] * .5, 2 if k == "dog" else 1)),
                    roll=dict(head=-look * .10, hips=.5 * wave(t, 1)), **{"fore.L": (0, 0, 0, 0)})

    # ---- walking: hind, fore, hind, fore, always two or three feet down
    def gait(t, phase, stride, lift, duty, fold):
        q = (t + phase) % 1.0
        if q < duty:
            u = q / duty; x = stride * (.5 - u)
            late = ease((u - .72) / .28)
            return x, .012 * late, 16 * (u - .5) * -1 - 20 * late, -18 * late, u, 0
        u = (q - duty) / (1 - duty); e = ease(u)
        x = stride * (-.5 + e); z = lift * math.sin(math.pi * u ** .85)
        c = math.sin(math.pi * min(1, u * 1.15)) if u < .87 else 0
        return x, z + .012 * (1 - e), -8 - 20 * (1 - ease(u / .4)) + 16 * e - fold * c, -18 * (1 - ease(u / .5)) - fold * .9 * c, u, 1

    def walk(t, low=0.0, stride=None, pace=1.0):
        st = (stride or s["stride"]); d = .64; p = {}
        ph = {"hind.L": 0, "fore.L": .77, "hind.R": .5, "fore.R": .27}
        for leg, a in ph.items():
            x, z, m, tp, u, sw = gait(t, a, st, s["lift"], d, 46 if leg.startswith("fore") else 26)
            p[leg] = (x, z, m, tp)
            if leg.startswith("fore"): p["scap" + leg[-2:]] = 9 * (x / (st * .5))
        bob = wave(t, 2, .10)
        nod = wave(t, 2, .02)
        return dict(z=-.018 + .008 * bob - low * .07, pitch=.6 * wave(t, 2, .3),
                    turn=dict(spine1=.6 * nod, chest=-.8 * nod - low * 1.5, neck1=2.0 * nod - low * 26, neck2=-low * 10, head=-1.6 * nod + low * 26, tail1=(-7 - 9 * low) if k == "fox" else 0, **ear(-2 * nod - low * 20)),
                    side=dict(hips=3.0 * wave(t, 1, .02), spine1=-2.0 * wave(t, 1, .02), spine2=-2.0 * wave(t, 1), chest=-1.0 * wave(t, 1), neck1=1.0 * wave(t, 1), head=1.0 * wave(t, 1), **tail_sway(t, s["tail"])),
                    roll=dict(hips=2.0 * wave(t, 1, .20), chest=-2.8 * wave(t, 1, .16), neck1=.8 * wave(t, 1, .16)), **p)

    # ---- running: gather, push, fly, land
    def run(t):
        st = s["stride"] * (1.75 if not big else 1.6); d = .36; p = {}
        ph = {"hind.L": 0, "hind.R": -.09, "fore.L": -.42, "fore.R": -.52}
        for leg, a in ph.items():
            x, z, m, tp, u, sw = gait(t, a % 1.0, st, s["lift"] * 2.1, d, (80 if leg.startswith("fore") else 55) * (.62 if big else 1))
            p[leg] = (x + (.05 if leg.startswith("hind") else .02), z, m * 1.3, tp)
            if leg.startswith("fore"): p["scap" + leg[-2:]] = 16 * (x / (st * .5))
        g = wave(t, 1, -.02); fl = 1.0 if not big else .45                   # +1 stretched, -1 gathered
        return dict(z=-.045 + .040 * wave(t, 1, .40), pitch=-5 * g * fl + 3 * wave(t, 1, .30),
                    turn=dict(spine1=7 * g * fl, spine2=7 * g * fl, chest=5 * g * fl, neck1=-14 - 6 * g * fl, neck2=-4, head=12 - 3 * g * fl, tail1=-26 - 8 * g, tail2=-14 - 6 * wave(t, 1, -.1), tail3=-6 - 6 * wave(t, 1, -.2), **ear(-28 + 6 * g)), **p)

    # ---- sitting
    part = next(q for q in f.parts if q.name == "tail")

    def lay_tail(pose):
        """Lets the tail sink until it rests on the floor, with its own thickness under it."""
        if big: return (250, 255)
        rad = np.linalg.norm(part.u, axis=1); r = [float(np.interp(v, np.linspace(0, 1, len(rad)), rad)) * {"fox": 1.72, "wolf": 1.55}.get(k, 1.22) for v in (.3, .55, .8, 1)]
        dirs = []
        for i in range(4):
            best = 180
            for d in range(236, 150, -2):
                B.solve(dict(pose, turn=dict(pose["turn"], tail1=0), tail=(1, dirs + [d] + [180] * (3 - i))))
                b = "tail%d" % (i + 1); end = B.pos[b] + rot(B.t[b] - B.h[b], B.ab[b])
                best = d
                if end[1] >= r[i]: break
            dirs.append(best)
        return tuple(dirs)

    SIT = {"dog": dict(drop=.035, pitch=54, z=-.365, sp=(-4, -8, -8), neck=(-18, -8, -12), fore=-.17, hx=.18, curl=(14, 20, 26, 28)),
           "cat": dict(drop=.075, pitch=84, z=-.355, sp=(-20, -18, -8), neck=(-8, -10, -14), fore=-.30, hx=.20, curl=(34, 52, 50, 40)),
           "fox": dict(drop=.045, pitch=60, z=-.36, sp=(-8, -10, -8), neck=(-14, -8, -10), fore=-.20, hx=.19, curl=(40, 52, 48, 34)),
           "wolf": dict(drop=.035, pitch=54, z=-.355, sp=(-4, -8, -8), neck=(-16, -8, -12), fore=-.17, hx=.18, curl=(36, 50, 46, 34))}

    if k in SIT:                                     # sit as upright as the forelegs allow
        q = SIT[k]
        for _ in range(60):
            B.solve(sit_pose(q, 1.0)); worst = max(v[0] for n, v in B.feet.items() if n.startswith("fore"))
            if worst <= .992: break
            q["pitch"] -= .5
        q["tail"] = lay_tail(sit_pose(q, 1.0)); print("   %s sits at %.0f, tail %s" % (k, q["pitch"], q["tail"]))

    def sit(t, howl=0.0, amount=1.0):
        q = SIT[k]; a = amount; b = breath(t, 3)
        look = s["look"] * .8 * (bump(t, .15, .40) - bump(t, .55, .80)) * (1 - howl)
        flick = 20 * max(0, wave(t, 8)) * bump(t, .45, .52)
        curl = 1.0
        return dict(drop=q["drop"] * a, z=q["z"] * a, pitch=q["pitch"] * a,
                    turn=dict(spine1=q["sp"][0] * a + .4 * b, spine2=q["sp"][1] * a, chest=q["sp"][2] * a - .8 * b, neck1=q["neck"][0] * a + .6 * b + 30 * howl, neck2=q["neck"][1] * a + 22 * howl, head=q["neck"][2] * a + 26 * howl,
                              **{"ear.L": -flick - 24 * howl, "ear.R": -24 * howl}),
                    tail=(a, q["tail"]),
                    side=dict(neck1=look * .3, neck2=look * .3, head=look * .4, tail1=q["curl"][0] * a, tail2=(q["curl"][1] + 2 * wave(t, 1)) * a, tail3=(q["curl"][2] + 4 * wave(t, 1, -.1)) * a, tail4=(q["curl"][3] + 7 * wave(t, 1, -.2)) * a),
                    roll={"thigh.L": 10 * a, "thigh.R": -10 * a, "head": -look * .1},
                    **{n: v for n, v in sit_pose(q, a).items() if "." in n})

    # ---- lying down, head up
    LIE = {"dog": dict(z=-.352, pitch=3, fx=.34, fz=.0, hx=.15), "cat": dict(z=-.392, pitch=3, fx=.18, fz=.0, hx=.16),
           "fox": dict(z=-.39, pitch=3, fx=.30, fz=.0, hx=.16), "wolf": dict(z=-.385, pitch=3, fx=.32, fz=.0, hx=.15), "moose": dict(z=-.425, pitch=1, hx=.17)}

    LIE[k]["tail"] = lay_tail(dict(z=LIE[k]["z"], pitch=LIE[k]["pitch"], turn={}))

    def lie(t, amount=1.0):
        q = LIE[k]; a = amount; b = breath(t, 3); look = s["look"] * .8 * (bump(t, .2, .45) - bump(t, .6, .85)); flick = 22 * max(0, wave(t, 8)) * bump(t, .48, .55)
        wide = 30 if big else 12
        if big: feet = {"fore.L": (.05 * a, -.045 * a, -88 * a, -118 * a), "fore.R": (.02 * a, -.045 * a, -88 * a, -118 * a)}
        else: feet = {"fore.L": (q["fx"] * a, -.002 * a, 84 * a, 20 * a), "fore.R": ((q["fx"] - .05) * a, -.002 * a, 84 * a, 20 * a)}
        return dict(z=q["z"] * a, pitch=q["pitch"] * a,
                    turn=dict(spine1=.4 * b, chest=-.8 * b, neck1=(4 if not big else 8) * a + .5 * b, neck2=2 * a, head=-6 * a, **{"ear.L": -flick, "ear.R": -flick * .4}),
                    tail=(a, q["tail"]),
                    side=dict(neck1=look * .3, neck2=look * .3, head=look * .4, tail1=12 * a, tail2=(18 + 3 * wave(t, 1)) * a, tail3=(20 + 4 * wave(t, 1, -.1)) * a, tail4=(20 + 6 * wave(t, 1, -.2)) * a),
                    roll={"thigh.L": wide * a, "thigh.R": -wide * a, "humer.L": (wide - 12) * a, "humer.R": (12 - wide) * a},
                    **{"hind.L": (q["hx"] * a, (-.006 if not big else -.040) * a, 86 * a, (26 if not big else 40) * a), "hind.R": (q["hx"] * a, (-.006 if not big else -.040) * a, 86 * a, (26 if not big else 40) * a)}, **feet)

    # ---- head to the ground: sniffing, drinking, grazing
    def eat(t):
        e = bump(t, 0, 1, .22); n = wave(t, 8) * bump(t, .25, .75, .3); lo = {"moose": (56, 14, -8), "cat": (52, 20, -18), "wolf": (52, 20, -24), "dog": (52, 22, -22), "fox": (50, 22, -20)}[k]
        return dict(z=-.03 * e, pitch=-5 * e, turn=dict(chest=-7 * e, neck1=-lo[0] * e + 1.5 * n, neck2=-lo[1] * e, head=-lo[2] * e * .6 + 2.0 * n, **ear(-6 * e)),
                    side=dict(neck1=10 * wave(t, 1) * e, head=4 * wave(t, 2) * e, **tail_sway(t, s["wag"] * .4, 1)), **{"fore.L": (.05 * e, 0, 0, 0), "fore.R": (-.03 * e, 0, 0, 0)})

    B.clip("Idle", 144, idle, step=3)
    B.clip("Walk", s["walk"], walk)
    B.clip("Run", s["run"], run, step=1)
    B.clip("Lie", 120, lie, step=3); B.clip("LieDown", 24, lambda t: lie(0, ease(t)), False)
    B.clip("Eat", 96, eat)
    if not big: B.clip("Sit", 120, sit, step=3); B.clip("SitDown", 20, lambda t: sit(0, 0, ease(t)), False)
    if k in ("wolf", "fox", "cat"): B.clip("Prowl", int(s["walk"] * 1.5), lambda t: walk(t, 1.0, s["stride"] * .85))
    if k == "wolf": B.clip("Howl", 96, lambda t: sit(t, bump(t, .1, .9, .2)))
    if k == "dog":                                  # hears something: rises, stares, a short bark with the whole body
        def alert(t):
            b = sum(bump(t, c, c + .07, .45) for c in (.30, .42, .70)); r = 1.0
            return dict(x=.02 - .025 * b, z=-.012 * b, pitch=1.5 * b, turn=dict(neck1=8 * r + 5 * b, neck2=2, head=-7 * r + 9 * b, chest=1.5, tail1=-34, tail2=-22, tail3=-14, **{"ear.L": 12 - 14 * b, "ear.R": 12 - 14 * b}),
                        side=dict(neck1=3 * wave(t, 1), head=3 * wave(t, 1), **tail_sway(t, 5, 3)), **{"fore.L": (0, 0, 0, 0)})
        B.clip("Alert", 72, alert)
    # ---- v0.97: more to do
    def settle_in(t, a=.16):                          # eases in from standing and out again, so a clip never starts in a pose
        return bump(t, 0, 1, a)

    up = 1.0 if not big else .6

    def listen(t):                                  # frozen in the middle of a step, only the ears search
        e = settle_in(t); l = 26 * bump(t, .22, .50) - 30 * bump(t, .56, .86); tilt = 12 * bump(t, .30, .46, .3) * (not big)
        paw = bump(t, .10, .82, .2) * up
        return dict(x=.012 * e, z=-.006 * paw, pitch=1.0 * e, turn=dict(neck1=9 * e, neck2=3 * e, head=-8 * e, chest=.8 * e, tail1=-12 * e * up, **ear(10 * e + 16 * bump(t, .24, .36), 10 * e + 16 * bump(t, .60, .72))),
                    side=dict(neck1=l * .3, neck2=l * .3, head=l * .4, **{"ear.L": 26 * bump(t, .40, .62), "ear.R": -26 * bump(t, .62, .84)}), roll=dict(head=tilt),
                    **{"fore.R": (.03 * paw, .10 * paw, -52 * paw, -92 * paw), "scap.R": 6 * paw})

    def look_back(t):                               # something behind it: the whole neck comes round, the body stays
        a = bump(t, .06, .94, .22); w = {"moose": 62, "cat": 96}.get(k, 88) * a
        return dict(z=-.006 * a, turn=dict(neck1=5 * a, neck2=2 * a, head=-6 * a, **ear(8 * a + 12 * bump(t, .5, .6))), side=dict(spine2=5 * a, chest=7 * a, neck1=w * .36, neck2=w * .30, head=w * .34, **tail_sway(t, s["tail"], 1)),
                    roll=dict(head=-7 * a), **{"scap.L": 0, "fore.L": (0, 0, 0, 0)})

    def shake(t):                                   # water off, from the head and back to the tail
        r = {}
        def w(d, amp): return amp * bump(t, .10 + d, .74 + d, .22) * math.sin(2 * math.pi * (9 * t - d * 5))
        r["head"] = w(0, 24); r["neck2"] = w(.02, 14); r["neck1"] = w(.03, 12)
        ch = w(.06, 11); hp = w(.14, 12); r["hips"] = hp; r["spine1"] = (ch - hp) * .5; r["spine2"] = (ch - hp) * .5
        for q in (".L", ".R"): r["scap" + q] = -ch; r["thigh" + q] = -hp
        e = bump(t, .04, .92, .2)
        return dict(z=-.035 * e, pitch=-1.5 * e, turn=dict(neck1=-22 * e, neck2=-6 * e, head=12 * e, **{"ear.L": -30 * e + w(0, 34), "ear.R": -30 * e - w(0, 34)}),
                    roll=r, side={"tail%d" % (i + 1): w(.17 + .02 * i, 20 + 8 * i) for i in range(4)}, **{"fore.L": (.04 * e, 0, 0, 0), "fore.R": (.02 * e, 0, 0, 0), "hind.L": (-.03 * e, 0, 0, 0), "hind.R": (.02 * e, 0, 0, 0)})

    def growl(t):                                   # low in front, stiff, trembling
        e = 1.0; tr = .5 * wave(t, 22) + .3 * wave(t, 31); n = bump(t, .35, .62)
        return dict(x=-.02, z=-.045 - .008 * n, pitch=-3.5, turn=dict(spine1=2.5, chest=-4, neck1=-24 - 5 * n, neck2=-6, head=19 + 3 * n + tr, tail1=-16, tail2=-10, **ear(-46 - 8 * n)),
                    side=dict(neck1=2.5 * wave(t, 1) + tr * .6, head=2.5 * wave(t, 1), **tail_sway(t, 2.0, 2)), roll=dict(head=tr),
                    **{"fore.L": (.07, 0, 0, 0), "fore.R": (.01, 0, 0, 0), "hind.L": (-.05, 0, 0, 0)})

    def bow(t):                                     # the long stretch after a sleep: front down, rear up, then forward
        a = bump(t, .04, .58, .32); b = bump(t, .56, .96, .35); r = 1.0 if k != "cat" else 1.12
        p = dict(x=-.10 * a + .07 * b, z=-.035 * a + .015 * b, pitch=-(20 if k != "cat" else 25) * a * r + 2 * b, turn=dict(spine1=6 * a - 3 * b, spine2=5 * a - 3 * b, chest=2 * a, neck1=16 * a + 10 * b, neck2=8 * a, head=6 * a - 6 * b, tail1=-34 * a - 6 * b, tail2=-20 * a, **ear(-20 * a)),
                 side=dict(tail3=10 * wave(t, 3) * a, tail4=16 * wave(t, 3, -.1) * a))
        p["fore.L"] = (.30 * a * r, .0, 66 * a, 14 * a); p["fore.R"] = (.27 * a * r, .0, 66 * a, 14 * a)
        p["scap.L"] = p["scap.R"] = 12 * a
        p["hind.L"] = (-.02 * a - .13 * b, 0, -10 * b, 0); p["hind.R"] = (.01 * a - .02 * b, 0, 0, 0)
        return p

    if not big: B.clip("Stretch", 84, bow, False)
    B.clip("Listen", 108, listen, False); B.clip("LookBack", 84, look_back, False)
    if k in ("dog", "wolf", "fox"): B.clip("Shake", 40, shake, False, step=1); B.clip("Growl", 72, growl, step=1)
    if k == "dog":
        def wag(t):                                 # the whole back half goes along
            w = wave(t, 4)
            return dict(z=-.010 + .004 * wave(t, 8), pitch=.5, turn=dict(neck1=5, neck2=2, head=-3 + 2 * wave(t, 2), tail1=-30, tail2=-10, tail3=-6, **ear(-14)),
                        side=dict(hips=4.5 * w, **{"thigh.L": -4.5 * w, "thigh.R": -4.5 * w}, spine1=-3 * w, spine2=-1.5 * w, neck1=4 * wave(t, 1), head=-1.5 * w + 4 * wave(t, 1), tail1=20 * w, tail2=14 * wave(t, 4, -.06), tail3=12 * wave(t, 4, -.12), tail4=12 * wave(t, 4, -.18)),
                        **{"fore.L": (0, 0, 0, 0)})
        B.clip("Wag", 48, wag, step=1)
        def dig(t):                                 # rump up, both front paws going
            e = settle_in(t, .12); p = {}
            for leg, ph in (("fore.L", 0), ("fore.R", .5)):
                x, z, m, tp, u, sw = gait((t * 9) % 1.0, ph, .26, .085, .55, 58); act = bump(t, .12, .52, .15) + bump(t, .62, .88, .2)
                p[leg] = ((.10 + x * act) * e, z * act * e, (m * act + 14 * (1 - act)) * e, tp * act * e); p["scap" + leg[-2:]] = 8 * x / .13 * act * e
            sn = bump(t, .52, .62, .4)
            return dict(x=-.03 * e, z=-.03 * e, pitch=-13 * e, turn=dict(spine1=3 * e, chest=-2 * e, neck1=-26 * e - 8 * sn, neck2=-12 * e, head=14 * e + 4 * sn * wave(t, 12), tail1=-34 * e, tail2=-16 * e, **ear(-8 * e)),
                        side=dict(neck1=5 * wave(t, 2) * e, **tail_sway(t, 16 * e, 5)), **p)
        B.clip("Dig", 96, dig, False, step=1)
    if k == "cat":
        def lick(t):                                # sits, holds one paw up and washes it, then behind the ear
            p = sit(0); e = bump(t, .05, .95, .14); l = .5 - .5 * math.cos(2 * math.pi * 11 * t); l *= bump(t, .16, .60, .1); rub = bump(t, .60, .90, .2); m = wave(t * 1, 9) * rub
            p["turn"] = dict(p["turn"]); p["side"] = dict(p["side"]); p["roll"] = dict(p["roll"])
            p["turn"]["neck1"] -= (20 + 5 * l) * e - 6 * rub; p["turn"]["neck2"] -= (14 + 4 * l) * e; p["turn"]["head"] -= (6 - 12 * l) * e; p["turn"]["ear.L"] = -30 * rub
            p["side"]["neck1"] = 9 * e; p["side"]["head"] = 9 * e; p["roll"]["head"] = -10 * e - 12 * rub
            x, z, mt, tp = p["fore.L"]
            p["fore.L"] = (x + (.13 + .02 * m) * e, z + (.33 + .10 * rub + .035 * m) * e, mt - (30 + 30 * rub) * e, -(62 - 40 * l * .3) * e); p["scap.L"] = p["scap.L"] + 14 * e
            p["roll"]["humer.L"] = -6 * e
            return p
        B.clip("Wash", 132, lick, False, step=1)
        def arch(t):                                # every hair on end
            tr = .6 * wave(t, 16); h = bump(t, .30, .55)
            return dict(x=0, z=.045 + .01 * h, pitch=27, turn=dict(spine1=-19, spine2=-23, chest=-12 - tr, neck1=-14 - 6 * h, neck2=-4, head=22 + 6 * h, **ear(-58)), tail=(1, (118, 98, 84, 72)),
                        side=dict(spine1=4, spine2=5, chest=6, neck1=-6 + tr, head=-9, tail3=5 * wave(t, 1), tail4=9 * wave(t, 1, -.1)), size={"tail1": 1.45},
                        **{"hind.L": (.13, 0, 0, 0), "hind.R": (.08, 0, 0, 0), "fore.L": (-.10, 0, 0, 0), "fore.R": (-.05, 0, 0, 0)})
        B.clip("Arch", 60, arch, step=1)
        def cower(t):                               # as flat as a cat goes, ears gone
            tr = .7 * wave(t, 18); b = breath(t, 6); q = LIE["cat"]
            return dict(z=-.335 + .004 * b, pitch=1, turn=dict(spine1=5, spine2=-3, chest=-3, neck1=-22 + .6 * b, neck2=-6, head=22, **ear(-66)), tail=(.8, q["tail"]),
                        side=dict(neck1=tr * .5, head=5 * wave(t, 1) + tr, tail1=26, tail2=34, tail3=34, tail4=30), roll={"thigh.L": 12, "thigh.R": -12, "humer.L": 6, "humer.R": -6},
                        **{"hind.L": (.13, -.004, 66, 20), "hind.R": (.13, -.004, 66, 20), "fore.L": (.13, -.002, 62, 14), "fore.R": (.10, -.002, 62, 14)})
        B.clip("Cower", 72, cower, step=1)
        def jump(t):                                # gather, reach, land. The way through the air is the game's
            c = bump(t, 0, .34, .45); f = bump(t, .30, .74, .3); l = bump(t, .68, 1, .4)
            return dict(z=-.20 * c - .13 * l, x=-.05 * c, pitch=8 * c + 16 * f * (1 - 2 * ease((t - .40) / .3)), turn=dict(spine1=-4 * c + 6 * f, spine2=4 * f, neck1=8 * c - 6 * f, head=-4 * c + 6 * f, tail1=-20 * f - 22 * (c + l), tail2=-10 * (c + l), **ear(-12 * f)),
                        **{"fore.L": (.24 * f, .10 * f, -30 * f, -40 * f), "fore.R": (.20 * f, .08 * f, -30 * f, -40 * f), "hind.L": (-.26 * f, .06 * f, -40 * f, -60 * f), "hind.R": (-.22 * f, .06 * f, -40 * f, -60 * f)})
        B.clip("Jump", 24, jump, False, step=1)
    if k == "moose":                                # lowers the antlers and scrapes the ground
        def threat(t):
            c = (t * 2) % 1.0; act = bump(t, .12, .88, .15); x, z, m, tp, u, sw = gait(c, 0, .26, .07, .55, 40)
            return dict(z=-.012, pitch=-2, turn=dict(chest=-4, neck1=-24, neck2=-8, head=-6 + 3 * wave(t, 2), ), side=dict(neck1=5 * wave(t, 1), head=5 * wave(t, 2)), **{"fore.L": (x * act, z * act, m * act, tp * act)})
        B.clip("Threat", 64, threat)


def bird(B, f):
    down = {"wing1": .001, "wing2": 1, "wing3": 1, "fold": 1}; up = {"wing1": 1, "wing2": 1, "wing3": 1, "fold": .001}

    def snap(t, seq):                                # a bird holds its head still, then jerks it
        v = seq[-1][1]
        for (a, x) in seq:
            if t >= a: v0 = v; v = x; last = a
        prev = [x for a, x in seq if a <= t]; cur = prev[-1]; before = prev[-2] if len(prev) > 1 else seq[-1][1]
        a = [a for a, x in seq if a <= t][-1]
        return before + (cur - before) * ease((t - a) / .03)

    def idle(t):
        b = .5 - .5 * math.cos(2 * math.pi * 4 * t); y = snap(t, [(0, 0), (.14, 34), (.30, -18), (.46, 8), (.60, -42), (.80, 0)]); r = snap(t, [(0, 0), (.22, 14), (.46, 0), (.66, -10), (.85, 0)])
        tl = 8 * bump(t, .50, .56, .4)
        return dict(z=.002 * b, size=down, turn=dict(chest=-.8 * b, neck1=.6 * b, head=r * .4, tail1=tl), side=dict(neck1=y * .3, neck2=y * .3, head=y * .4), roll=dict(head=r))

    def caw(t):
        k = sum(bump(t, c, c + .14, .35) for c in (.18, .40, .62))
        return dict(x=.02 * k, z=-.015 * k, pitch=-9 * k, size=down, turn=dict(neck1=-10 * k, neck2=8 * k, head=12 * k, jaw=-24 * k, beak=5 * k, tail1=-8 * k))

    def peck(t):
        e = bump(t, .05, .95, .2); h = sum(bump(t, c, c + .09, .45) for c in (.30, .44, .60))
        return dict(z=-.05 * e, pitch=-(30 + 22 * h) * e, size=down, turn=dict(neck1=-(8 + 16 * h) * e, neck2=-(4 + 10 * h) * e, head=-(6 + 8 * h) * e, jaw=-10 * h * e, tail1=14 * e))

    def walk(t):
        p = {}
        for leg, ph in (("hind.L", 0), ("hind.R", .5)):
            q = (t + ph) % 1.0
            if q < .6: u = q / .6; p[leg] = (.30 * (.5 - u), .01 * ease((u - .7) / .3), -14 * (u - .5), -22 * ease((u - .75) / .25))
            else: u = (q - .6) / .4; p[leg] = (.30 * (-.5 + ease(u)), .10 * math.sin(math.pi * u), 7 - 14 * ease(u) - 24 * math.sin(math.pi * u), -22 * (1 - ease(u)) - 40 * math.sin(math.pi * u))
        hd = wave(t, 2, .1)
        return dict(z=-.02 + .008 * wave(t, 2, .2), size=down, side=dict(hips=5 * wave(t, 1)), roll=dict(hips=4 * wave(t, 1, .2)), turn=dict(neck1=5 * hd, head=-5 * hd, tail1=2 * hd), **p)

    def hop(t):
        a = bump(t, .18, .72, .5); c = bump(t, 0, .22, .5) + bump(t, .68, 1, .5)
        return dict(z=.20 * math.sin(math.pi * min(1, max(0, (t - .18) / .52))) - .06 * c, pitch=-6 * a + 3 * c, size=down, turn=dict(neck1=4 * a, tail1=-10 * a - 12 * c),
                    **{"hind" + s: (0, .19 * math.sin(math.pi * min(1, max(0, (t - .20) / .48))) , -20 * a, -34 * a) for s in (".L", ".R")})

    def rest(t):
        b = .5 - .5 * math.cos(2 * math.pi * 3 * t); y = snap(t, [(0, 0), (.25, 28), (.55, -30), (.85, 0)])
        return dict(z=-.255 + .003 * b, pitch=-13, size=down, turn=dict(chest=2 - .8 * b, neck1=-2, neck2=2, head=10, tail1=-13), side=dict(neck1=y * .3, neck2=y * .3, head=y * .4),
                    **{"hind" + s: (.02, .015, 50, 0) for s in (".L", ".R")})

    def fly(t, glide=False):
        f1 = wave(t) if not glide else .25 + .06 * wave(t); f2 = wave(t, 1, -.13) if not glide else .1; f3 = wave(t, 1, -.24) if not glide else .1 * wave(t, 1, -.2)
        roll = {}; side = {}
        for s, g in ((".L", 1), (".R", -1)):         # sideways joints: roll lifts the wing, side draws it back
            roll["wing1" + s] = -g * (8 + 38 * f1); roll["wing2" + s] = -g * (-6 + 18 * f2 - 8); roll["wing3" + s] = -g * (-2 + 24 * f3)
            back = max(0, -wave(t, 1, -.25)) if not glide else 0
            side["wing1" + s] = g * (10 * back); side["wing2" + s] = -g * (10 * back); side["wing3" + s] = -g * (20 * back + (0 if not glide else 6))
        return dict(z=.35 - (.05 * wave(t, 1, -.05) if not glide else .01 * wave(t)), pitch=-33 + 2 * wave(t, 1, .2) * (not glide), size=up,
                    turn=dict(neck1=-10, neck2=16, head=22, tail1=4, tail2=2), roll=roll, side=side, **{"hind" + s: (-.20, .46, -70, -120) for s in (".L", ".R")})

    B.clip("Idle", 144, idle); B.clip("Caw", 60, caw); B.clip("Peck", 72, peck); B.clip("Walk", 18, walk, step=1); B.clip("Hop", 14, hop, step=1)
    B.clip("Rest", 120, rest); B.clip("Fly", 12, fly, step=1); B.clip("Glide", 48, lambda t: fly(t, True))


def animate(f, rig):
    B = Body(f, rig)
    (bird if f.key == "crow" else quadruped)(B, f)
    for pb in rig.pose.bones: pb.matrix_basis.identity()


def export(rig, path):
    bpy.context.scene.render.fps = FPS
    bpy.ops.object.select_all(action="DESELECT"); rig.select_set(True)
    for c in rig.children_recursive: c.select_set(True)
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", use_selection=True, export_yup=True, export_animations=True, export_animation_mode="ACTIONS",
                              export_force_sampling=True, export_frame_step=1, export_optimize_animation_size=True)
