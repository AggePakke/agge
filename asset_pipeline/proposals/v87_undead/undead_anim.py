"""Clips of the undead: Idle-loop, Walk-loop, Chase-loop, Reach-loop,
Bang-loop, Press-loop, Attack, Fall, and since v0.95 Doze-loop, Listen-loop,
Sit-loop, Rise, Scratch-loop and Slap-loop. Angles are rest-space, as in ../v79_cast/rig_anim.py: X pitches
(negative = forward for a limb that hangs, positive = forward for the body),
Y tips sideways, Z turns. One leg drags and one shoulder hangs, so no step is
the mirror of the other.

Fingers (v0.95): every finger has two joints. A hand shape is (knuckle, middle
joint, spread, thumb) in degrees; `hands(left, right, roll left, roll right)`
adds them to a pose. Roll turns the palm: 0 faces the thigh, 90 faces down
on an arm that is held out, and forward on a hand that is raised."""
import bpy
from rig_anim import key_pose


LIMP = (14, 22, 0, 6)
CLAW = (-12, 62, 9, 16)
OPEN = (-20, 14, 13, -8)
GRAB = (52, 74, 2, 34)
FIST = (78, 96, -2, 44)
FLAT = (-4, 6, 11, -4)
DIG = (18, 78, 7, 22)
NAMES = ("index", "middle", "ring", "little")


def between(a, b, t):
    return tuple(x + (y - x) * t for x, y in zip(a, b))


def hands(l=LIMP, r=LIMP, lroll=30, rroll=30):
    return {"_hands": (l, r, lroll, rroll)}


def spelled(rots):
    """Turns the hand shapes of a pose into joints. The turn of the palm is
    shared by the forearm and the wrist, or the wrist would wring."""
    rots = dict(rots)
    l, r, lroll, rroll = rots.pop("_hands", (LIMP, LIMP, 30, 30))
    aslist = lambda v: [] if v is None else v if isinstance(v, list) else [v]
    for side, sg, shape, roll in ((".L", 1, l, lroll), (".R", -1, r, rroll)):
        for b in ("forearm", "hand"):
            rots[b + side] = [("Z", -sg * roll * 0.5)] + aslist(rots.get(b + side))
        base, tip, spread, thumb = shape
        for i, n in enumerate(NAMES):
            # Never four fingers in step: the little one always curls first.
            k = 0.82 + 0.13 * i
            fan = (1.5 - i) * spread * 0.55
            rots[n + "1" + side] = [("X", -fan), ("Y", sg * base * (k if base > 0 else 1.9 - k))]
            rots[n + "2" + side] = ("Y", sg * tip * k)
        rots["thumb1" + side] = [("X", -spread * 0.8), ("Y", sg * thumb)]
        rots["thumb2" + side] = [("X", max(tip, 0) * 0.30), ("Y", sg * thumb * 0.7)]
    return rots


def grounded(rig, keys):
    """Lifts or lowers every pose so that its lowest point rests on the floor:
    a standing foot, or the back of one that has fallen."""
    ob = next(o for o in bpy.data.objects if o.type == "MESH" and o.vertex_groups)
    out = []
    for frame, rots, loc in keys:
        rots = spelled(rots)
        key_pose(rig, None, rots, loc)
        bpy.context.view_layer.update()
        ev = ob.evaluated_get(bpy.context.evaluated_depsgraph_get())
        low = min((ob.matrix_world @ v.co).z for v in ev.data.vertices)
        x, y, z = loc["hips"]
        out.append((frame, rots, {"hips": (x, y, z - low)}))
    return out


def clips(rig, make, arms, pose):
    H = rig.data.bones["head"].tail_local.z

    def action(rig, name, keys, loop=True):
        make(rig, name, grounded(rig, keys), loop)

    def loc(x=0.0, y=0.0, z=0.0):
        return {"hips": (x * H, y * H, z * H)}

    slump = {"spine": ("X", 7), "chest": [("X", 9), ("Y", 4)], "neck": ("X", 6), "shoulder.L": ("Y", 6), "shoulder.R": ("Y", 9)}

    def body(sway=0.0, turn=0.0, nod=0.0, loll=0.0, breath=0.0):
        return pose(slump, {"hips": ("Y", sway), "spine": ("Y", -0.6 * sway), "chest": [("X", breath), ("Z", turn * 0.3)],
                            "neck": [("Y", loll * 0.5), ("Z", turn * 0.3)], "head": [("X", -12 + nod), ("Y", loll), ("Z", turn * 0.4)]})

    def legs(l=0.0, r=0.0, lk=4.0, rk=4.0, lf=None, rf=None):
        return {"thigh.L": ("X", -l), "thigh.R": ("X", -r), "shin.L": ("X", lk), "shin.R": ("X", rk),
                "foot.L": ("X", (l - lk) if lf is None else lf), "foot.R": ("X", (r - rk) if rf is None else rf)}

    # Standing: a slow sway, a breath that rattles, the head tips and twitches.
    action(rig, "Idle", [
        (1, pose(hands(LIMP, LIMP, 34, 26), arms(84, 82, 8, 3, 14, 20, 22, 30), body(0, 0, 0, 10), legs(3, -2, 6, 5)), loc(0, 0, -.004)),
        (24, pose(hands((20, 30, 0, 8), LIMP, 38, 24), arms(82, 84, 12, 1, 18, 16, 30, 18), body(3, -6, 5, 13, 3), legs(4, -2, 9, 4)), loc(.012, 0, -.007)),
        (40, pose(hands(LIMP, (26, 40, 2, 12), 34, 30), arms(84, 82, 7, 5, 12, 24, 16, 34), body(2, 4, 9, 4), legs(4, -1, 8, 4)), loc(.008, 0, -.006)),
        (44, pose(hands((18, 26, 2, 6), CLAW, 34, 40), arms(83, 80, 9, 8, 14, 30, 20, 44), body(1, 16, -4, -12), legs(4, -1, 8, 4)), loc(.006, 0, -.006)),
        (48, pose(hands(LIMP, (24, 36, 2, 12), 34, 30), arms(84, 82, 7, 5, 12, 24, 18, 32), body(1, 13, 0, -6), legs(4, -1, 8, 4)), loc(.004, 0, -.006)),
        (72, pose(hands((26, 34, 0, 12), LIMP, 30, 26), arms(82, 84, 4, 9, 16, 14, 26, 20), body(-3, 8, 3, -9, 3), legs(1, 1, 5, 8)), loc(-.012, 0, -.007)),
        (96, pose(hands(LIMP, LIMP, 34, 26), arms(84, 82, 8, 3, 14, 20, 22, 30), body(0, 0, 0, 10), legs(3, -2, 6, 5)), loc(0, 0, -.004))])
    # Walking on the spot: the left leg steps, the right one drags behind.
    # The arms hang forward and swing late.
    action(rig, "Walk", [
        (1, pose(hands((20, 34, 2, 10), LIMP, 46, 26), arms(80, 82, 22, 6, 26, 14, 34, 20), body(-3, 5, 4, 8), legs(24, -16, 6, 12, 14, 8)), loc(-.004, 0, -.020)),
        (9, pose(hands((20, 34, 2, 10), LIMP, 46, 26), arms(80, 82, 17, 12, 24, 18, 26, 26), body(4, 3, 8, 12), legs(8, -7, 13, 26, 5, 18)), loc(.018, 0, -.010)),
        (17, pose(hands((20, 34, 2, 10), LIMP, 46, 26), arms(82, 80, 8, 20, 18, 24, 20, 34), body(5, -5, 2, 6), legs(-8, 8, 6, 20, 3, 4)), loc(.020, 0, -.006)),
        (25, pose(hands((20, 34, 2, 10), LIMP, 46, 26), arms(82, 80, 5, 24, 14, 28, 18, 30), body(1, -8, 6, -4), legs(-20, 16, 12, 6, 12, 8)), loc(.004, 0, -.022)),
        (33, pose(hands((20, 34, 2, 10), LIMP, 46, 26), arms(82, 81, 9, 18, 18, 24, 24, 22), body(-5, -3, 9, -9), legs(-10, 4, 34, 9, 22, 5)), loc(-.018, 0, -.010)),
        (41, pose(hands((20, 34, 2, 10), LIMP, 46, 26), arms(80, 82, 17, 10, 24, 18, 32, 18), body(-5, 3, 3, 2), legs(18, -6, 36, 4, 6, 4)), loc(-.020, 0, -.005)),
        (48, pose(hands((20, 34, 2, 10), LIMP, 46, 26), arms(80, 82, 22, 6, 26, 14, 34, 20), body(-3, 5, 4, 8), legs(24, -16, 6, 12, 14, 8)), loc(-.004, 0, -.020))])

    def reach(lf, rf, le, re, lh, rh):
        return arms(88, 88, lf, rf, le, re, lh, rh, exact=True)
    lean = {"spine": ("X", 5), "chest": ("X", 6)}
    # Both arms out, the fingers closing on nothing.
    action(rig, "Reach", [
        (1, pose(hands(OPEN, CLAW, 82, 70), reach(78, 66, 12, 26, -20, 10), body(0, 0, -8, 6), lean, legs(12, -8, 14, 8)), loc(0, -.012, -.010)),
        (12, pose(hands(GRAB, OPEN, 86, 78), reach(86, 60, 6, 34, 26, -14), body(2, 8, -12, -6), lean, legs(13, -8, 16, 8)), loc(.008, -.016, -.012)),
        (24, pose(hands(CLAW, GRAB, 74, 84), reach(72, 80, 20, 10, -10, 28), body(-1, -8, -6, 8), lean, legs(12, -9, 14, 9)), loc(-.004, -.012, -.011)),
        (36, pose(hands(OPEN, (30, 60, 6, 20), 84, 74), reach(82, 74, 10, 16, 20, -16), body(-2, 2, -11, -3), lean, legs(12, -8, 15, 8)), loc(-.008, -.015, -.012)),
        (48, pose(hands(OPEN, CLAW, 82, 70), reach(78, 66, 12, 26, -20, 10), body(0, 0, -8, 6), lean, legs(12, -8, 14, 8)), loc(0, -.012, -.010))])
    # Coming for you: the same dragging walk, quicker, with both arms out.
    action(rig, "Chase", [
        (1, pose(hands(OPEN, CLAW, 80, 72), reach(80, 62, 12, 28, -14, 12), body(-3, 5, -10, 8), lean, legs(30, -20, 8, 14, 16, 8)), loc(-.004, 0, 0)),
        (6, pose(hands(CLAW, OPEN, 84, 76), reach(76, 70, 16, 22, 10, -8), body(4, 3, -5, 12), lean, legs(10, -8, 14, 32, 5, 20)), loc(.018, 0, 0)),
        (11, pose(hands(GRAB, CLAW, 76, 84), reach(70, 80, 24, 12, 24, -16), body(5, -5, -11, 4), lean, legs(-10, 10, 6, 24, 3, 4)), loc(.020, 0, 0)),
        (16, pose(hands(CLAW, GRAB, 80, 74), reach(66, 82, 26, 10, 8, 6), body(1, -8, -7, -6), lean, legs(-24, 20, 14, 8, 14, 8)), loc(.004, 0, 0)),
        (21, pose(hands(OPEN, CLAW, 74, 80), reach(72, 74, 20, 16, -12, 22), body(-5, -3, -3, -10), lean, legs(-12, 5, 38, 10, 24, 5)), loc(-.018, 0, 0)),
        (26, pose(hands(CLAW, OPEN, 84, 70), reach(80, 64, 12, 26, -20, 18), body(-5, 3, -11, 2), lean, legs(22, -8, 40, 5, 6, 4)), loc(-.020, 0, 0)),
        (31, pose(hands(OPEN, CLAW, 80, 72), reach(80, 62, 12, 28, -14, 12), body(-3, 5, -10, 8), lean, legs(30, -20, 8, 14, 16, 8)), loc(-.004, 0, 0))])
    # Hammering on a door or a pane, one hand after the other.
    action(rig, "Bang", [
        (1, pose(hands(FIST, FLAT, 20, 82), reach(104, 96, 62, 40, -24, -30), body(0, 3, -4, 5), lean, legs(10, -8, 12, 8)), loc(0, 0, -.008)),
        (6, pose(hands(FIST, FIST, 24, 14), reach(92, 124, 26, 74, -34, -10), body(2, -8, 4, 2), lean, legs(11, -8, 14, 8)), loc(0, -.010, -.010)),
        (9, pose(hands(FIST, FIST, 18, 18), reach(96, 94, 34, 22, -30, -38), body(-1, 9, 10, -4), lean, legs(12, -8, 16, 8)), loc(0, -.022, -.012)),
        (16, pose(hands(FIST, FIST, 12, 24), reach(126, 98, 76, 34, -8, -32), body(-2, 8, 2, -6), lean, legs(11, -8, 14, 8)), loc(0, -.008, -.010)),
        (19, pose(hands(FIST, FIST, 18, 18), reach(94, 96, 20, 38, -38, -30), body(1, -9, 11, 5), lean, legs(12, -8, 16, 8)), loc(0, -.022, -.012)),
        (30, pose(hands(FIST, FLAT, 20, 82), reach(104, 96, 62, 40, -24, -30), body(0, 3, -4, 5), lean, legs(10, -8, 12, 8)), loc(0, 0, -.008))])
    # Both palms flat on a pane, wide apart, so the face between them is free.
    def wide(lf, rf, le, re, lh, rh):
        return arms(62, 58, lf, rf, le, re, lh, rh, exact=True)
    action(rig, "Press", [
        (1, pose(hands(FLAT, FLAT, 88, 88), wide(108, 102, 44, 52, -42, -44), body(0, 2, 4, 7), lean, legs(12, -8, 16, 8)), loc(0, -.022, -.012)),
        (14, pose(hands((-4, 34, 9, 8), FLAT, 88, 88), wide(112, 98, 40, 58, -44, -40), body(2, -5, 0, -9), lean, legs(12, -8, 16, 8)), loc(.008, -.024, -.012)),
        (28, pose(hands(FLAT, (-6, 42, 9, 10), 88, 88), wide(104, 106, 50, 46, -38, -46), body(-2, 4, 6, 4), lean, legs(12, -8, 16, 8)), loc(-.006, -.020, -.012)),
        (40, pose(hands(FLAT, FLAT, 88, 88), wide(108, 102, 44, 52, -42, -44), body(0, 2, 4, 7), lean, legs(12, -8, 16, 8)), loc(0, -.022, -.012))])
    # Slapping the pane, one palm after the other. It starts and ends in the
    # hands of Press, so it never reaches further than Press does.
    def pane(l_back=0, r_back=0, roll=2, nod=4, loll=7):
        lh, rh = (CLAW if l_back else FLAT), (CLAW if r_back else FLAT)
        return pose(hands(lh, rh, 88, 88), wide(108 - 34 * l_back, 102 - 34 * r_back, 44 + 62 * l_back, 52 + 58 * r_back, -42 + 30 * l_back, -44 + 30 * r_back),
                    body(roll, 2 + 8 * (l_back - r_back), nod, loll), lean, legs(12, -8, 16, 8))
    action(rig, "Slap", [
        (1, pane(), loc(0, -.022, -.012)),
        (5, pane(1, 0, -2, 0, -6), loc(0, -.014, -.011)),
        (8, pane(0, 0, 2, 9, 6), loc(0, -.022, -.012)),
        (12, pane(0, 1, 3, 0, 9), loc(0, -.014, -.011)),
        (15, pane(0, 0, -1, 9, -5), loc(0, -.022, -.012)),
        (26, pane(), loc(0, -.022, -.012))])
    # A lunge: pulled back, then thrown forward, the head last.
    action(rig, "Attack", [
        (1, pose(hands(CLAW, CLAW, 70, 66), reach(60, 52, 20, 30, 10, 16), body(0, 0, 0, 6), legs(6, -4, 10, 6)), loc(0, 0, -.006)),
        (8, pose(hands(OPEN, OPEN, 84, 84), reach(38, 30, 60, 66, 40, 40), body(0, -6, -20, -8), {"spine": ("X", -10), "chest": ("X", -8)}, legs(-4, -6, 16, 18)), loc(0, .030, -.016)),
        (13, pose(hands(OPEN, CLAW, 74, 74), reach(104, 96, 4, 10, -20, -14), body(0, 6, -26, 4), {"spine": ("X", 14), "chest": ("X", 12)}, legs(34, -22, 26, 10, 10, 14)), loc(0, -.090, -.040)),
        (18, pose(hands(FIST, GRAB, 60, 60), reach(92, 98, 30, 24, 34, 30), body(0, 2, 16, 10), {"spine": ("X", 16), "chest": ("X", 14)}, legs(34, -24, 30, 12, 8, 14)), loc(0, -.098, -.046)),
        (34, pose(hands(CLAW, CLAW, 70, 66), reach(60, 52, 20, 30, 10, 16), body(0, 0, 0, 6), legs(6, -4, 10, 6)), loc(0, 0, -.006))], loop=False)
    # Struck: the head goes back, the knees give, it lands on its back.
    action(rig, "Fall", [
        (1, pose(hands(CLAW, LIMP, 40, 30), arms(82, 82, 10, 8, 16, 16), body(0, 0, 0, 6), legs(3, -2, 6, 5)), loc(0, 0, -.004)),
        (5, pose(hands(OPEN, OPEN, 60, 50), arms(60, 56, 30, 24, 40, 30), body(4, 16, -34, 12), {"chest": ("X", -18), "spine": ("X", -10)}, legs(-4, 8, 14, 10)), loc(.01, .03, -.012)),
        (13, pose(hands(OPEN, CLAW, 40, 40), arms(30, 26, 50, 40, 30, 40), body(4, 10, -10, 14), {"hips": ("X", -38), "chest": ("X", -14)}, legs(36, 24, 60, 52)), loc(.01, .10, -.20)),
        (20, pose(hands((10, 30, 6, 8), LIMP, 20, 20), arms(14, 20, 20, 6, 20, 26), body(2, 10, 12, 16), {"hips": ("X", -86), "chest": ("X", -22), "spine": ("X", -6)}, legs(26, 8, 40, 18, 10, 6)), loc(.01, .16, -.425)),
        (24, pose(hands((16, 34, 4, 8), LIMP, 20, 20), arms(18, 24, 14, 4, 26, 30), body(2, 14, 4, 20), {"hips": ("X", -86), "chest": ("X", -20), "spine": ("X", -6)}, legs(20, 6, 30, 12, 10, 6)), loc(.01, .16, -.415)),
        (30, pose(hands((22, 38, 2, 10), (18, 30, 2, 8), 20, 20), arms(12, 18, 12, 4, 20, 26), body(2, 18, 8, 24), {"hips": ("X", -88), "chest": ("X", -21), "spine": ("X", -6)}, legs(12, 4, 18, 8, 16, 10)), loc(.01, .16, -.425))], loop=False)
    # ---- v0.95: what the dead do when nobody is there.
    # Asleep on their feet: the chin on the chest, a slow sway, the arms dead.
    deep = {"spine": ("X", 8), "chest": ("X", 10), "neck": ("X", 16)}
    action(rig, "Doze", [
        (1, pose(hands(LIMP, LIMP, 30, 24), arms(84, 82, 16, 12, 8, 10, 26, 30), deep, body(-1, 0, 30, 7), legs(3, -2, 8, 7)), loc(-.006, 0, -.006)),
        (40, pose(hands((20, 30, 0, 8), LIMP, 32, 22), arms(83, 83, 19, 10, 10, 8, 30, 26), deep, body(3, 3, 34, 10, 3), legs(4, -2, 11, 6)), loc(.016, 0, -.010)),
        (62, pose(hands(LIMP, (24, 34, 0, 8), 30, 26), arms(84, 82, 15, 13, 8, 12, 24, 32), deep, body(1, 1, 31, 4), legs(3, -1, 8, 8)), loc(.004, 0, -.007)),
        (100, pose(hands(LIMP, LIMP, 28, 24), arms(82, 84, 12, 17, 7, 11, 28, 28), deep, body(-4, -4, 35, -5, 3), legs(1, 1, 6, 11)), loc(-.018, 0, -.010)),
        (120, pose(hands(LIMP, LIMP, 30, 24), arms(84, 82, 16, 12, 8, 10, 26, 30), deep, body(-1, 0, 30, 7), legs(3, -2, 8, 7)), loc(-.006, 0, -.006))])
    # It heard something: dead still, the head up and cocked, the fingers wait.
    up = {"spine": ("X", -5), "chest": ("X", -7), "neck": ("X", -8)}
    action(rig, "Listen", [
        (1, pose(hands(CLAW, (10, 30, 6, 10), 46, 40), arms(80, 82, 6, 2, 26, 18, 10, 14), up, body(1, 6, -4, 16), legs(3, -3, 5, 5)), loc(.004, 0, -.004)),
        (22, pose(hands(CLAW, CLAW, 46, 44), arms(80, 81, 7, 3, 28, 20, 8, 12), up, body(1, 7, -5, 18, -2), legs(3, -3, 5, 5)), loc(.004, 0, -.004)),
        (26, pose(hands(CLAW, CLAW, 46, 44), arms(80, 81, 7, 3, 28, 20, 8, 12), up, body(1, -6, -6, -14, -2), legs(3, -3, 5, 5)), loc(.003, 0, -.004)),
        (52, pose(hands((-6, 40, 8, 12), CLAW, 46, 44), arms(80, 82, 6, 2, 26, 20, 10, 12), up, body(0, -7, -5, -16), legs(3, -3, 5, 5)), loc(.002, 0, -.004)),
        (56, pose(hands(CLAW, (10, 30, 6, 10), 46, 40), arms(80, 82, 6, 2, 26, 18, 10, 14), up, body(1, 4, -4, 13), legs(3, -3, 5, 5)), loc(.004, 0, -.004)),
        (72, pose(hands(CLAW, (10, 30, 6, 10), 46, 40), arms(80, 82, 6, 2, 26, 18, 10, 14), up, body(1, 6, -4, 16), legs(3, -3, 5, 5)), loc(.004, 0, -.004))])
    # Sitting on the floor against a wall, the legs out, the chin on the chest.
    seat = -(rig.data.bones["thigh.L"].head_local.z / H) + 0.02
    def sat(nod, loll, breath=0.0, open_=LIMP):
        return pose(hands(open_, LIMP, 60, 70), {"upperarm.L": [("Y", -8), ("X", 4)], "upperarm.R": [("Y", 10), ("X", 2)], "forearm.L": ("X", -28), "forearm.R": ("X", -20),
                                               "hand.L": ("X", 10), "hand.R": ("X", 6)},
                    {"hips": ("X", -14), "spine": ("X", 8), "chest": [("X", 10 + breath), ("Y", 5)], "neck": [("X", 14), ("Y", loll * .5)], "head": [("X", nod), ("Y", loll)]},
                    {"thigh.L": [("Y", -9), ("X", -80)], "thigh.R": [("Y", 12), ("X", -104)], "shin.L": ("X", 3), "shin.R": ("X", 62), "foot.L": [("X", -4), ("Y", -16)], "foot.R": [("X", 10), ("Y", 10)]})
    action(rig, "Sit", [
        (1, sat(18, 9), loc(0, .02, seat)),
        (34, sat(22, 12, 3, (24, 36, 0, 8)), loc(0, .02, seat)),
        (70, sat(17, 6), loc(0, .02, seat)),
        (84, sat(20, 10, 2), loc(0, .02, seat)),
        (100, sat(18, 9), loc(0, .02, seat))])
    # It gets up: the head first, then a hand on the floor, then all of it.
    action(rig, "Rise", [
        (1, sat(18, 9), loc(0, .02, seat)),
        (7, sat(-26, -12, -4, CLAW), loc(0, .02, seat)),
        (16, pose(hands(FLAT, CLAW, 70, 60), arms(66, 70, -10, 40, 14, 40, -40, 10), body(-6, 8, -20, 8), {"hips": ("X", 16), "spine": ("X", 10)}, legs(96, 66, 120, 104, -40, -20)), loc(.02, -.01, -.30)),
        (26, pose(hands(CLAW, CLAW, 60, 60), arms(72, 66, 34, 40, 20, 26, 20, 10), body(5, -6, -18, -8), {"hips": ("X", 18), "spine": ("X", 14)}, legs(58, 44, 66, 60, -26, -10)), loc(-.01, -.02, -.14)),
        (36, pose(hands(CLAW, LIMP, 44, 30), arms(82, 80, 12, 8, 18, 22, 22, 30), body(0, 0, -6, 10), legs(6, -4, 12, 9)), loc(0, 0, -.010))], loop=False)
    # Nails down a door, one hand after the other, the face close to the wood.
    action(rig, "Scratch", [
        (1, pose(hands(CLAW, DIG, 84, 84), reach(128, 84, 40, 48, -10, -34), body(0, 4, 2, 10), lean, legs(12, -8, 15, 8)), loc(0, -.016, -.011)),
        (13, pose(hands(DIG, CLAW, 84, 84), reach(98, 106, 42, 50, -30, -20), body(2, -4, 6, 4), lean, legs(12, -8, 17, 8)), loc(.004, -.018, -.013)),
        (18, pose(hands(DIG, CLAW, 84, 84), reach(82, 126, 50, 42, -36, -10), body(1, -6, 4, -8), lean, legs(12, -8, 16, 8)), loc(0, -.016, -.012)),
        (31, pose(hands(CLAW, DIG, 84, 84), reach(108, 96, 48, 44, -18, -32), body(-2, 4, 7, -5), lean, legs(12, -8, 17, 8)), loc(-.004, -.018, -.013)),
        (36, pose(hands(CLAW, DIG, 84, 84), reach(128, 84, 40, 48, -10, -34), body(0, 4, 2, 10), lean, legs(12, -8, 15, 8)), loc(0, -.016, -.011))])
    # ---- v0.97: more ways to move, and what they do at a door that is shut.
    # The nose first: short pulls of air, the head going from side to side.
    nose = {"spine": ("X", 9), "chest": ("X", 5), "neck": ("X", -4)}
    def sniff(turn, nod, loll, puff, sway=0.0):
        return pose(hands(CLAW, LIMP, 44, 30), arms(82, 82, 14 + puff, 6, 30, 22, 14, 26), nose, body(sway, turn, nod - 2.5 * puff, loll, -2.0 * puff), legs(7, -5, 10, 8))
    action(rig, "Sniff", [
        (1, sniff(0, -14, 4, 0), loc(0, -.006, -.006)), (6, sniff(14, -18, 8, 1), loc(.004, -.008, -.007)), (9, sniff(16, -16, 9, 0), loc(.004, -.008, -.007)), (13, sniff(20, -19, 10, 1), loc(.005, -.008, -.007)),
        (16, sniff(21, -16, 10, 0), loc(.005, -.008, -.007)), (30, sniff(4, 2, 2, 0), loc(.002, -.014, -.010)), (38, sniff(-18, -14, -9, 0), loc(-.006, -.010, -.008)), (42, sniff(-24, -19, -12, 1), loc(-.008, -.008, -.007)),
        (45, sniff(-25, -16, -12, 0), loc(-.008, -.008, -.007)), (49, sniff(-29, -20, -13, 1), loc(-.008, -.008, -.007)), (60, sniff(-26, -15, -11, 0), loc(-.006, -.008, -.007)), (76, sniff(0, -14, 4, 0), loc(0, -.006, -.006))])
    # A foot that catches on something, and only just not a fall.
    action(rig, "Stumble", [
        (1, pose(hands((20, 34, 2, 10), LIMP, 46, 26), arms(80, 82, 22, 6, 26, 14, 34, 20), body(-3, 5, 4, 8), legs(24, -16, 6, 12, 14, 8)), loc(-.004, 0, 0)),
        (6, pose(hands(OPEN, OPEN, 60, 60), arms(66, 60, 44, 30, 20, 26, -10, -10), body(6, 12, -8, 18), {"spine": ("X", 16), "chest": ("X", 12)}, legs(10, -30, 12, 44, 2, 18)), loc(.02, -.05, 0)),
        (11, pose(hands(OPEN, OPEN, 80, 80), arms(56, 62, 66, 50, 14, 20, -20, -16), body(8, -10, 10, -16), {"hips": ("X", 14), "spine": ("X", 20), "chest": ("X", 14)}, legs(-6, 52, 34, 58, -4, -10)), loc(.03, -.10, 0)),
        (17, pose(hands(CLAW, OPEN, 60, 70), arms(70, 58, 40, 52, 22, 18, 10, -10), body(-7, -6, 14, 12), {"hips": ("X", 8), "spine": ("X", 14), "chest": ("X", 8)}, legs(38, 22, 40, 34, 2, 4)), loc(-.01, -.06, 0)),
        (24, pose(hands(CLAW, LIMP, 50, 40), arms(80, 76, 26, 20, 24, 18, 24, 20), body(-4, 4, 2, -10), {"spine": ("X", 5)}, legs(20, -12, 12, 14, 8, 6)), loc(0, -.02, 0)),
        (32, pose(hands((20, 34, 2, 10), LIMP, 46, 26), arms(80, 82, 22, 6, 26, 14, 34, 20), body(-3, 5, 4, 8), legs(24, -16, 6, 12, 14, 8)), loc(-.004, 0, 0))], loop=False)
    # On its belly: one arm reaches and hauls, the legs only follow.
    def drag(l, r, tw, nod, leg):
        flat = {"hips": [("X", 80), ("Z", 0)], "spine": [("X", -8), ("Z", tw * .5)], "chest": [("X", -14), ("Z", tw)], "neck": [("X", -22), ("Z", -tw * .4)], "head": [("X", -26 + nod), ("Z", -tw * .5), ("Y", tw * .5)]}
        a = arms(74, 74, 44 + 66 * l, 44 + 66 * r, 80 - 68 * l, 80 - 68 * r, 6, 6, exact=True)
        return pose(hands(CLAW if l > .5 else DIG, CLAW if r > .5 else DIG, 80, 80), a, flat, legs(4 + 10 * leg, 2 - 4 * leg, 14 + 22 * leg, 10, -50, -56))
    action(rig, "Crawl", [
        (1, drag(1, 0, -9, 0, 0), loc(0, 0, -.40)), (12, drag(.55, .25, 0, 8, .4), loc(0, 0, -.40)), (22, drag(0, 1, 9, -4, 1), loc(0, 0, -.40)), (34, drag(.25, .55, 2, 9, .5), loc(0, 0, -.40)), (44, drag(1, 0, -9, 0, 0), loc(0, 0, -.40))])
    # Both hands round a handle, and the whole weight thrown back.
    def pull(back, turn=0.0, loll=0.0):
        k = 1 - back
        return pose(hands(FIST, FIST, 40, 40), arms(84, 84, 58 + 14 * back, 54 + 14 * back, 52 * k + 6, 46 * k + 6, -8, -8, exact=True), {"hips": ("X", -13 * back), "spine": ("X", 6 - 12 * back), "chest": ("X", 5 - 9 * back), "shoulder.L": ("Z", 5 * back), "shoulder.R": ("Z", -5 * back)},
                    body(2 * turn, 8 * turn, -14 + 24 * back, loll), legs(26 * back + 4, -10 + 26 * back, 14 + 22 * back, 8 + 14 * back))
    action(rig, "Pull", [
        (1, pull(0, 0, 6), loc(0, -.01, 0)), (6, pull(.25, .3, 2), loc(0, 0, 0)), (10, pull(1, -.3, -8), loc(0, .075, 0)), (14, pull(.86, .2, -4), loc(0, .062, 0)), (20, pull(.1, 0, 6), loc(0, 0, 0)), (25, pull(.95, .5, 9), loc(0, .070, 0)),
        (29, pull(.8, .2, 5), loc(0, .058, 0)), (40, pull(0, 0, 6), loc(0, -.01, 0))])
    # Two more ways to walk. Lurch: stiff legs, the shoulders do the work.
    # Limp: bent over a leg that no longer bends, one arm held to the body.
    fall_in = {"spine": ("X", -3), "chest": ("X", -2)}
    def lurch(s, l, r, lk, rk, nod): return pose(hands((24, 40, 0, 12), (10, 24, 4, 6), 60, 60), arms(78, 76, 10 + 14 * s, 10 - 14 * s, 10, 12, 30, 24), fall_in, body(8 * s, 13 * s, nod, 12 * s), legs(l, r, lk, rk))
    action(rig, "Lurch", [
        (1, lurch(-.4, 20, -18, 2, 4, 2), loc(-.010, 0, 0)), (8, lurch(.7, 4, -8, 4, 14, 8), loc(.026, 0, 0)), (14, lurch(1, -10, 10, 3, 14, 4), loc(.034, 0, 0)), (20, lurch(.4, -18, 20, 4, 2, 0), loc(.010, 0, 0)),
        (27, lurch(-.7, -8, 4, 14, 4, 8), loc(-.026, 0, 0)), (33, lurch(-1, 10, -10, 14, 3, 4), loc(-.034, 0, 0)), (39, lurch(-.4, 20, -18, 2, 4, 2), loc(-.010, 0, 0))])
    bent = {"spine": [("X", 14), ("Y", 5)], "chest": ("X", 10), "neck": ("X", -8), "head": ("X", -12)}
    def limp(s, l, r, lk, rk, nod, z=0.0): return pose(hands(GRAB, CLAW, 60, 40), arms(80, 76, 34, 6 + 16 * s, 86, 22, 30, 16), bent, body(6 * s, 6 * s, nod, 8 * s), legs(l, r, lk, rk), {"foot.R": ("Z", -24)})
    action(rig, "Limp", [
        (1, limp(-1, 26, -14, 14, 2, 4), loc(-.026, 0, 0)), (10, limp(-.6, 12, -20, 18, 2, 10), loc(-.030, 0, 0)), (18, limp(.2, -6, -14, 12, 3, 6), loc(-.004, 0, 0)), (26, limp(1, -16, 4, 10, 2, -4), loc(.034, 0, 0)),
        (31, limp(1.2, -8, 14, 30, 1, -6), loc(.036, 0, 0)), (37, limp(.3, 14, 4, 40, 2, 2), loc(.010, 0, 0)), (43, limp(-1, 26, -14, 14, 2, 4), loc(-.026, 0, 0))])
