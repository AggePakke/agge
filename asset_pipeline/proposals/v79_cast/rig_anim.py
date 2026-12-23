"""The acted loops of the cast (Idle, Wave, WarmHands, Sit), carried over from
v77/v78 build_tpose.py. The rest pose now already has the arms hanging."""
import math, os
import bpy
from mathutils import Vector, Matrix, Quaternion

from sofa import Sofa

HZ, WRIST = 1.0, 1.0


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
                R = (ax if deg is None else Matrix.Rotation(math.radians(deg), 3, ax)) @ R
            q = (M.inverted() @ R @ M).to_quaternion()
        pb.rotation_quaternion = q
        pb.location = (M.inverted() @ Vector(loc[pb.name])) if loc and pb.name in loc else Vector()
        if frame is not None:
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


def animate(rig, rest, meet, has_tail=False, undead=False):
    """Small acted loops on the relaxed rest pose. Every turn is a rotation
    about rest-space axes: X pitches forward/back, Y raises/lowers a limb
    held out sideways (sign by side), Z turns about the vertical."""
    bake = hang = rest
    bones = rig.data.bones
    leg = (bones["shin.L"].tail_local - bones["thigh.L"].head_local).length

    # The rest pose hangs, so every elbow and wrist hinge is rest-space X.
    def hz(down, fwd):
        return 1.0

    def arms(l_down=86.0, r_down=86.0, l_fwd=0.0, r_fwd=0.0, l_el=10.0, r_el=10.0,
             l_twist=0.0, r_twist=0.0, l_hand=12.0, r_hand=12.0, l_hroll=0.0, r_hroll=0.0, exact=False):
        """Arm angles in plain terms: degrees down from horizontal, forward
        swing, elbow bend (forward), and a turn of the forearm."""
        # A wide body (belly, coat) keeps the hanging arms a little out,
        # so the hands never sink into it; raised arms are unchanged.
        off = 0.0 if exact else 86.0 - hang      # angles from reach() are exact
        l_down -= off * min(max((l_down - 40.0) / 40.0, 0.0), 1.0) * min(max((20.0 - l_fwd) / 10.0, 0.0), 1.0)
        r_down -= off * min(max((r_down - 40.0) / 40.0, 0.0), 1.0) * min(max((20.0 - r_fwd) / 10.0, 0.0), 1.0)
        return {"upperarm.L": [("Y", l_down - bake), ("X", -l_fwd)],
                "upperarm.R": [("Y", -(r_down - bake)), ("X", -r_fwd)],
                # hanging arms: the elbow hinge is rest-space X (a forward
                # bend); Z there only swings the forearm into the thigh
                "forearm.L": [("Z", -l_el * (1 - hz(l_down, l_fwd))), ("X", l_twist - l_el * hz(l_down, l_fwd))],
                "forearm.R": [("Z", r_el * (1 - hz(r_down, r_fwd))), ("X", r_twist - r_el * hz(r_down, r_fwd))],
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

    if undead:
        import undead_anim
        return undead_anim.clips(rig, action, arms, pose)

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
    up = arms(r_down=8, r_fwd=8, r_el=0)
    ob = next(o for o in bpy.data.objects if o.type == "MESH" and o.vertex_groups)
    g = ob.vertex_groups["head"].index       # a big costume head: wave further out
    big = max(abs(v.co.x) for v in ob.data.vertices if any(q.group == g and q.weight > .9 for q in v.groups)) > 0.17 * bones["head"].head_local.z
    def wave(sw, hand):
        return pose(arms(r_down=2, r_fwd=8, r_el=0), {"forearm.R": [("Y", (44 if big else 72) + sw * (0.8 if big else 1))], "hand.R": ("Y", hand),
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
    so = Sofa(rig, key_pose, has_tail)
    def warm(d, sh=0.0, solve=False):
        body = pose({"shoulder.L": ("Y", -7), "shoulder.R": ("Y", 7), "spine": ("X", -4),
                     "chest": [("X", -5), ("Z", sh)], "neck": ("X", 4), "head": [("X", 6), ("Z", sh * 0.5)]},
                    tail(0, 8))
        return so.warm_solve(body, meet.z) if solve else so.warm(body, d * 0.0016)
    warm(0, solve=True)
    action(rig, "WarmHands", [(1, warm(0), None), (7, warm(6), None), (13, warm(-5), None),
                              (19, warm(6), None), (25, warm(-5, 2.5), None), (28, warm(3, -2.5), None),
                              (31, warm(0, 2), None), (38, warm(6), None), (48, warm(0), None)])
    # Sitting on the camper's sofa: breathing, a leg swinging. The driver's
    # seat is to the right, so the head is turned half that way, looks right
    # at the player for a while and then down the aisle again.
    def sit(look, nod=0.0, breath=0.0, swing=0.0):
        return so.pose({"chest": [("X", -breath)], "neck": ("Z", -0.40 * look), "head": [("Z", -0.60 * look), ("X", nod)]}, swing)
    action(rig, "Sit", [
        (1, sit(38), so.loc), (18, sit(40, 1, 2, 9), so.loc), (32, sit(62, -2, 0), so.loc),
        (48, sit(64, -1, 2, 8), so.loc), (60, sit(60, 2, 0), so.loc), (74, sit(14, 5, 1.5), so.loc),
        (84, sit(16, 4, 0), so.loc), (96, sit(38), so.loc)])

    acts(rig, so, arms, pose, sit)


def acts(rig, so, arms, pose, sit):
    """v0.97: what people do besides sitting. On the bench: getting up and
    down, eating, drinking, warming the hands, a shrug, pointing, looking out
    of the window behind them, laughing, crying and a bad sleep. On their
    feet: shrug, point, laugh, cry. Hands are placed on the bent body, so they
    find the mouth of a tall man and a small woman alike."""
    b, H, V = so.b, so.H, Vector
    L = b["hand.L"].length
    me = so.ob.data
    hd = b["head"].head_local
    front = [v.co for i, v in enumerate(me.vertices) if so.dom[i] == "head" and abs(v.co.x) < .03 * H and hd.z + .015 * H < v.co.z < hd.z + .06 * H]
    MOUTH = V((0, min((c.y for c in front), default=hd.y - .06 * H), hd.z + .038 * H)) - hd
    seat_goal, seat_wide = dict(so.goal), so.elbow
    ZERO = {"root": (0, 0, 0)}

    def full(rots): return {k: (list(v) if isinstance(v, list) else [v]) for k, v in rots.items()}

    def reach(rots, loc, right=None, left=None, wide=None):
        """right / left: functions of (point, turn) giving (wrist, fingers, back of the hand)."""
        p = full(rots); so.wide = wide or seat_wide
        for s, g in ((".R", right), (".L", left)):
            if g is None: continue
            D = so.deltas(p); at = lambda n: so.point(D, n, loc)
            goal = g(at, D) if callable(g) else g
            p, _ = so.arm(p, loc, s, *goal)
        return p

    def lap(extra, swing=0.0, right=None, left=None, wide=None, loc=None):
        p = {k: list(v) if isinstance(v, list) else [v] for k, v in so.base.items()}
        for k, v in extra.items(): p[k] = p.get(k, []) + (v if isinstance(v, list) else [v])
        if swing: p["shin.L"] = p["shin.L"] + [("X", -swing)]
        loc = loc or so.loc
        so.wide = seat_wide
        return reach(p, loc, right or seat_goal[".R"], left or seat_goal[".L"], wide)

    def at_mouth(sg, low=0.0, out=0.0):
        def g(at, D):
            m = at("head") + D["head"] @ (MOUTH + V((sg * .012 * H, -.030 * H - out, -low)))
            f = V((-sg * .50, .28, .80)).normalized()
            return m - f * L * .95, f, V((sg * .45, -.80, .10)).normalized()
        return g

    def at_face(sg):                                 # the palms over the eyes
        def g(at, D):
            m = at("head") + D["head"] @ (MOUTH + V((sg * .030 * H, -.022 * H, .012 * H)))
            f = (D["head"] @ V((-sg * .16, .10, 1.0))).normalized()
            return m - f * L * .35, f, (D["head"] @ V((sg * .15, -1, .1))).normalized()
        return g

    def before(sg, side, fwd, up, f, n):             # somewhere in front of the chest
        return lambda at, D: (at("chest") + V((sg * side * H, -fwd * H, up * H)), V(f).normalized(), V(n).normalized())

    def bowl(sg): return before(sg, .035, .17, .015, (-sg * .75, -.60, .05), (sg * .1, -.35, -1))

    def head(z=0.0, x=0.0, y=0.0, share=.4):
        return {"neck": [("Z", -share * z), ("X", x * .4), ("Y", y * .4)], "head": [("Z", -(1 - share) * z), ("X", x * .6), ("Y", y * .6)]}

    # ---- the bench: up and down. It is as high as a counter, so it is a small hop.
    low = [v.co.y for i, v in enumerate(me.vertices) if so.dom[i].split(".")[0] in ("hips", "thigh", "spine")]
    off = -(max(low) + .03)
    x, y, z = so.loc["root"]
    st = lambda a, b_: (0, off + (y - off) * a, z * b_)
    def way(a, lean, up=0.0, turn_=0.0):              # a: how far the legs have folded
        p = {}
        for s, sg in ((".L", 1), (".R", -1)):
            k = (90 - so.slope) * a
            p["thigh" + s] = [("X", -k - up), ("Z", 3 * sg * a)]; p["shin" + s] = [("Z", -3 * sg * a), ("X", k + up * 1.7)]; p["foot" + s] = [("X", 16 * a - up * .4)]
        p["spine"] = [("X", -2 * a + lean * .5)]; p["chest"] = [("X", -3 * a + lean * .5)]
        return pose(p, head(38 * a, -lean * .5))
    edge = lambda sg: (V((sg * .16 * H, .02, .80 + .02 * H)), V((sg * .25, -.55, -.35)).normalized(), V((sg * .1, -.2, 1)).normalized())
    down = [(1, pose(arms(), {}), {"root": st(0, 0)}),
            (8, reach(way(.0, 14, 12), {"root": st(.05, -.012)}, edge(-1), edge(1), 1.4), {"root": st(.05, -.012)}),
            (15, reach(way(.45, 16), {"root": st(.45, .75)}, edge(-1), edge(1), 1.4), {"root": st(.45, .75)}),
            (22, reach(way(.92, 6), {"root": st(.95, 1.02)}, edge(-1), edge(1), 1.4), {"root": st(.95, 1.02)}),
            (34, sit(38), so.loc)]
    action(rig, "SitDown", down, loop=False)

    # ---- eating from a bowl, drinking from a mug: one hand, twice to the mouth
    chew = lambda k: head(30, 5 + 2.5 * k)
    e0 = lambda k=0: lap(pose({"chest": ("X", 5)}, chew(k)), left=bowl(1), right=before(-1, .05, .19, .035, (.55, -.70, .1), (-.4, -.3, .9)))
    e1 = lambda: lap(pose({"chest": ("X", 7)}, head(26, 9)), left=bowl(1), right=at_mouth(-1))
    action(rig, "SitEat", [(1, sit(38), so.loc), (12, e0(), so.loc), (22, e1(), so.loc), (27, e1(), so.loc), (36, e0(), so.loc), (41, e0(1), so.loc), (46, e0(-1), so.loc), (51, e0(1), so.loc),
                           (56, e0(-1), so.loc), (66, e1(), so.loc), (71, e1(), so.loc), (80, e0(), so.loc), (86, e0(1), so.loc), (92, e0(-1), so.loc), (108, sit(38), so.loc)], loop=False)
    m0 = lambda z=34: lap(pose({"chest": ("X", 2)}, head(z, 3)), right=before(-1, .02, .20, .05, (.80, -.45, .1), (-.35, -.9, .1)), left=before(1, .02, .20, .035, (-.80, -.45, .1), (.35, -.9, .1)))
    m1 = lambda t: lap(pose({"chest": ("X", -2 - t * .2)}, head(24, -4 - t)), right=at_mouth(-1, .010 * H, .012 * H), left=at_mouth(1, .022 * H, .012 * H))
    action(rig, "SitDrink", [(1, sit(38), so.loc), (12, m0(), so.loc), (22, m0(30), so.loc), (32, m1(0), so.loc), (38, m1(12), so.loc), (50, m1(16), so.loc), (58, m1(2), so.loc), (70, m0(44), so.loc),
                             (86, m0(56), so.loc), (102, sit(40), so.loc)], loop=False)
    # ---- warming the hands on the bench
    def rub(d, sh=0.0):
        g = {}
        for s, sg in ((".L", 1), (".R", -1)):
            def goal(at, D, sg=sg):
                f = V((-sg * .10, -.80, .50)).normalized(); c = at("chest") + V((sg * .0155 * H, -.215 * H, .02 * H)) + f * sg * d * .0014 * H
                return c - f * L * .5, f, V((sg, 0, 0))
            g[s] = goal
        return lap(pose({"shoulder.L": ("Y", -7), "shoulder.R": ("Y", 7), "spine": ("X", 4), "chest": [("X", 5), ("Z", sh)]}, head(26 + sh, 8)), right=g[".R"], left=g[".L"], wide=1.6)
    action(rig, "SitWarm", [(1, rub(0), so.loc), (7, rub(7), so.loc), (13, rub(-6), so.loc), (19, rub(7), so.loc), (25, rub(-6, 2.5), so.loc), (28, rub(3, -2.5), so.loc), (31, rub(0, 2), so.loc), (38, rub(7), so.loc), (48, rub(0), so.loc)])
    # ---- the window is behind them
    def out(z, t=0.0): return lap(pose({"spine": ("Z", -z * .16), "chest": [("Z", -z * .20), ("X", -t)]}, head(z * .64, 2 + t, share=.42)))
    action(rig, "SitWindow", [(1, sit(38), so.loc), (18, out(118), so.loc), (40, out(122, 1.5), so.loc), (64, out(112, 0), so.loc), (90, out(121, 1.5), so.loc), (108, sit(38), so.loc)], loop=False)
    # ---- a bad sleep: chin on the chest, a start, a mumble, away again
    def doze(n, side, br=0.0, z=20, up=0.0): return lap(pose({"spine": [("X", 5), ("Y", side * .4)], "chest": [("X", 7 - br), ("Y", side * .6)], "shoulder.L": ("Y", -3 * up), "shoulder.R": ("Y", 3 * up)}, head(z, n, side * 1.6)))
    action(rig, "SitDoze", [(1, doze(26, 5), so.loc), (20, doze(25, 5, 2), so.loc), (42, doze(27, 5), so.loc), (62, doze(25, 5, 2), so.loc), (70, doze(18, -2, 1, 34, 1), so.loc), (76, doze(20, -4, 0, 44, .4), so.loc),
                            (92, doze(24, -3, 2, 30), so.loc), (112, doze(27, 1, 0), so.loc), (128, doze(25, 4, 2), so.loc), (144, doze(26, 5), so.loc)])
    # ---- laughing and crying
    def ha(k, h=0.0): return lap(pose({"spine": ("X", -2 - 3 * h), "chest": ("X", -4 * h + 4 * k), "shoulder.L": ("Y", -5 * k), "shoulder.R": ("Y", 5 * k)}, head(50, -15 * h + 4 * k)), right=before(-1, .03, .13 , -.035, (.9, -.15, -.1), (-.2, -1, .2)))
    action(rig, "SitLaugh", [(1, sit(38), so.loc), (10, ha(0, .7), so.loc)] + [(14 + 5 * i, ha(1 if i % 2 == 0 else -.4, 1 - .06 * i), so.loc) for i in range(9)] + [(66, lap(head(30, 10)), so.loc), (84, sit(38), so.loc)], loop=False)
    def sob(k, n=0): return lap(pose({"spine": ("X", 9), "chest": ("X", 14 + 3 * k), "shoulder.L": ("Y", -6 - 5 * k), "shoulder.R": ("Y", 6 + 5 * k)}, head(8, 22 + 3 * k + n)), right=at_face(-1), left=at_face(1), wide=1.4)
    action(rig, "SitCry", [(1, sob(0), so.loc), (7, sob(1), so.loc), (12, sob(-.2), so.loc), (18, sob(1), so.loc), (24, sob(0), so.loc), (44, sob(-.5, 3), so.loc), (52, sob(.9), so.loc), (58, sob(0), so.loc), (72, sob(-.4, 2), so.loc), (84, sob(.2), so.loc), (96, sob(0), so.loc)])
    # ---- shrug and point, sitting and standing
    open_ = lambda sg: before(sg, .135, .15, .02, (sg * .75, -.60, .22), (sg * .25, -.15, -1))
    lift = {"shoulder.L": ("Y", -13), "shoulder.R": ("Y", 13), "chest": ("X", -2)}
    def far(sg, side, up):
        def g(at, D):
            f = V((sg * side, -1, up)).normalized(); r = (b["upperarm.L"].length + b["forearm.L"].length) * .955
            return at("upperarm" + (".L" if sg > 0 else ".R")) + f * r, f, V((sg * .5, 0, 1)).normalized()
        return g
    on = lambda extra, right=None, left=None, wide=1.0: reach(pose(arms(), extra), ZERO, right, left, wide)
    stand = lambda extra=None: pose(arms(), extra or {})
    action(rig, "SitShrug", [(1, sit(38), so.loc), (9, lap(pose(lift, head(58, -3, 9)), right=open_(-1), left=open_(1), wide=1.4), so.loc), (22, lap(pose(lift, head(60, -2, 10)), right=open_(-1), left=open_(1), wide=1.4), so.loc), (38, sit(40, 4), so.loc)], loop=False)
    action(rig, "Shrug", [(1, stand(), None), (9, on(pose(lift, head(0, -3, 9)), open_(-1), open_(1), 1.4), ZERO), (22, on(pose(lift, head(2, -2, 10)), open_(-1), open_(1), 1.4), ZERO), (38, stand(), None)], loop=False)
    action(rig, "SitPoint", [(1, sit(38), so.loc), (9, lap(head(34, 2), right=before(-1, .10, .16, .04, (-.1, -1, .3), (-.7, 0, .7)), wide=1.2), so.loc), (16, lap(head(52), right=far(-1, .75, .05), wide=1.0), so.loc), (40, lap(head(60, 1), right=far(-1, .78, .07), wide=1.0), so.loc), (60, sit(40), so.loc)], loop=False)
    action(rig, "Point", [(1, stand(), None), (9, on(head(8, 2), before(-1, .10, .16, .02, (-.1, -1, .3), (-.7, 0, .7)), None, 1.2), ZERO), (16, on(pose({"chest": ("Z", -8)}, head(26)), far(-1, .8, .02)), ZERO), (40, on(pose({"chest": ("Z", -8)}, head(20, 1)), far(-1, .82, .04)), ZERO), (60, stand(), None)], loop=False)
    def hs(k, h=0.0): return on(pose({"spine": ("X", -2 * h), "chest": ("X", -4 * h + 4 * k), "shoulder.L": ("Y", -5 * k), "shoulder.R": ("Y", 5 * k)}, head(6, -13 * h + 4 * k)), before(-1, .03, .13, -.04, (.9, -.15, -.1), (-.2, -1, .2)), None, 1.4)
    action(rig, "Laugh", [(1, stand(), None), (10, hs(0, .7), ZERO)] + [(14 + 5 * i, hs(1 if i % 2 == 0 else -.4, 1 - .06 * i), ZERO) for i in range(9)] + [(66, stand(head(0, 8)), None), (84, stand(), None)], loop=False)
    def ss(k, n=0): return on(pose({"spine": ("X", 5), "chest": ("X", 9 + 3 * k), "shoulder.L": ("Y", -6 - 5 * k), "shoulder.R": ("Y", 6 + 5 * k)}, head(0, 20 + 3 * k + n)), at_face(-1), at_face(1), 1.3)
    action(rig, "Cry", [(1, ss(0), ZERO), (7, ss(1), ZERO), (12, ss(-.2), ZERO), (18, ss(1), ZERO), (24, ss(0), ZERO), (44, ss(-.5, 3), ZERO), (52, ss(.9), ZERO), (58, ss(0), ZERO), (72, ss(-.4, 2), ZERO), (84, ss(.2), ZERO), (96, ss(0), ZERO)])
    so.wide = seat_wide


def export(rig, ob, path, undead=False):
    bpy.ops.object.select_all(action="DESELECT")
    rig.select_set(True)
    ob.select_set(True)
    bpy.context.view_layer.objects.active = rig
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", use_selection=True,
                              export_apply=False, export_yup=True, export_animations=True,
                              export_animation_mode="ACTIONS", export_skins=True,
                              export_def_bones=False, export_force_sampling=True,
                              export_optimize_animation_size=True, export_optimize_animation_keep_anim_armature=True)
    tris = sum(len(p.vertices) - 2 for p in ob.data.polygons)
    print("wrote", os.path.basename(path), "tris", tris, "bones", len(rig.data.bones),
          "actions", [a.name for a in bpy.data.actions])
