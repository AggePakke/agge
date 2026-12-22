"""Clips of the undead: Idle-loop, Walk-loop, Chase-loop, Reach-loop,
Bang-loop, Press-loop, Attack and Fall. Angles are rest-space, as in ../v79_cast/rig_anim.py: X pitches
(negative = forward for a limb that hangs, positive = forward for the body),
Y tips sideways, Z turns. One leg drags and one shoulder hangs, so no step is
the mirror of the other."""
import bpy
from rig_anim import key_pose


def grounded(rig, keys):
    """Lifts or lowers every pose so that its lowest point rests on the floor:
    a standing foot, or the back of one that has fallen."""
    ob = next(o for o in bpy.data.objects if o.type == "MESH" and o.vertex_groups)
    out = []
    for frame, rots, loc in keys:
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
        (1, pose(arms(84, 82, 8, 3, 14, 20, 22, 30), body(0, 0, 0, 10), legs(3, -2, 6, 5)), loc(0, 0, -.004)),
        (24, pose(arms(82, 84, 12, 1, 18, 16, 30, 18), body(3, -6, 5, 13, 3), legs(4, -2, 9, 4)), loc(.012, 0, -.007)),
        (40, pose(arms(84, 82, 7, 5, 12, 24, 16, 34), body(2, 4, 9, 4), legs(4, -1, 8, 4)), loc(.008, 0, -.006)),
        (44, pose(arms(83, 80, 9, 8, 14, 30, 20, 44), body(1, 16, -4, -12), legs(4, -1, 8, 4)), loc(.006, 0, -.006)),
        (48, pose(arms(84, 82, 7, 5, 12, 24, 18, 32), body(1, 13, 0, -6), legs(4, -1, 8, 4)), loc(.004, 0, -.006)),
        (72, pose(arms(82, 84, 4, 9, 16, 14, 26, 20), body(-3, 8, 3, -9, 3), legs(1, 1, 5, 8)), loc(-.012, 0, -.007)),
        (96, pose(arms(84, 82, 8, 3, 14, 20, 22, 30), body(0, 0, 0, 10), legs(3, -2, 6, 5)), loc(0, 0, -.004))])
    # Walking on the spot: the left leg steps, the right one drags behind.
    # The arms hang forward and swing late.
    action(rig, "Walk", [
        (1, pose(arms(80, 82, 22, 6, 26, 14, 34, 20), body(-3, 5, 4, 8), legs(24, -16, 6, 12, 14, 8)), loc(-.004, 0, -.020)),
        (9, pose(arms(80, 82, 17, 12, 24, 18, 26, 26), body(4, 3, 8, 12), legs(8, -7, 13, 26, 5, 18)), loc(.018, 0, -.010)),
        (17, pose(arms(82, 80, 8, 20, 18, 24, 20, 34), body(5, -5, 2, 6), legs(-8, 8, 6, 20, 3, 4)), loc(.020, 0, -.006)),
        (25, pose(arms(82, 80, 5, 24, 14, 28, 18, 30), body(1, -8, 6, -4), legs(-20, 16, 12, 6, 12, 8)), loc(.004, 0, -.022)),
        (33, pose(arms(82, 81, 9, 18, 18, 24, 24, 22), body(-5, -3, 9, -9), legs(-10, 4, 34, 9, 22, 5)), loc(-.018, 0, -.010)),
        (41, pose(arms(80, 82, 17, 10, 24, 18, 32, 18), body(-5, 3, 3, 2), legs(18, -6, 36, 4, 6, 4)), loc(-.020, 0, -.005)),
        (48, pose(arms(80, 82, 22, 6, 26, 14, 34, 20), body(-3, 5, 4, 8), legs(24, -16, 6, 12, 14, 8)), loc(-.004, 0, -.020))])

    def reach(lf, rf, le, re, lh, rh):
        return arms(88, 88, lf, rf, le, re, lh, rh, exact=True)
    lean = {"spine": ("X", 5), "chest": ("X", 6)}
    # Both arms out, the fingers closing on nothing.
    action(rig, "Reach", [
        (1, pose(reach(78, 66, 12, 26, -20, 10), body(0, 0, -8, 6), lean, legs(12, -8, 14, 8)), loc(0, -.012, -.010)),
        (12, pose(reach(86, 60, 6, 34, 26, -14), body(2, 8, -12, -6), lean, legs(13, -8, 16, 8)), loc(.008, -.016, -.012)),
        (24, pose(reach(72, 80, 20, 10, -10, 28), body(-1, -8, -6, 8), lean, legs(12, -9, 14, 9)), loc(-.004, -.012, -.011)),
        (36, pose(reach(82, 74, 10, 16, 20, -16), body(-2, 2, -11, -3), lean, legs(12, -8, 15, 8)), loc(-.008, -.015, -.012)),
        (48, pose(reach(78, 66, 12, 26, -20, 10), body(0, 0, -8, 6), lean, legs(12, -8, 14, 8)), loc(0, -.012, -.010))])
    # Coming for you: the same dragging walk, quicker, with both arms out.
    action(rig, "Chase", [
        (1, pose(reach(80, 62, 12, 28, -14, 12), body(-3, 5, -10, 8), lean, legs(30, -20, 8, 14, 16, 8)), loc(-.004, 0, 0)),
        (6, pose(reach(76, 70, 16, 22, 10, -8), body(4, 3, -5, 12), lean, legs(10, -8, 14, 32, 5, 20)), loc(.018, 0, 0)),
        (11, pose(reach(70, 80, 24, 12, 24, -16), body(5, -5, -11, 4), lean, legs(-10, 10, 6, 24, 3, 4)), loc(.020, 0, 0)),
        (16, pose(reach(66, 82, 26, 10, 8, 6), body(1, -8, -7, -6), lean, legs(-24, 20, 14, 8, 14, 8)), loc(.004, 0, 0)),
        (21, pose(reach(72, 74, 20, 16, -12, 22), body(-5, -3, -3, -10), lean, legs(-12, 5, 38, 10, 24, 5)), loc(-.018, 0, 0)),
        (26, pose(reach(80, 64, 12, 26, -20, 18), body(-5, 3, -11, 2), lean, legs(22, -8, 40, 5, 6, 4)), loc(-.020, 0, 0)),
        (31, pose(reach(80, 62, 12, 28, -14, 12), body(-3, 5, -10, 8), lean, legs(30, -20, 8, 14, 16, 8)), loc(-.004, 0, 0))])
    # Hammering on a door or a pane, one hand after the other.
    action(rig, "Bang", [
        (1, pose(reach(104, 96, 62, 40, -24, -30), body(0, 3, -4, 5), lean, legs(10, -8, 12, 8)), loc(0, 0, -.008)),
        (6, pose(reach(92, 124, 26, 74, -34, -10), body(2, -8, 4, 2), lean, legs(11, -8, 14, 8)), loc(0, -.010, -.010)),
        (9, pose(reach(96, 94, 34, 22, -30, -38), body(-1, 9, 10, -4), lean, legs(12, -8, 16, 8)), loc(0, -.022, -.012)),
        (16, pose(reach(126, 98, 76, 34, -8, -32), body(-2, 8, 2, -6), lean, legs(11, -8, 14, 8)), loc(0, -.008, -.010)),
        (19, pose(reach(94, 96, 20, 38, -38, -30), body(1, -9, 11, 5), lean, legs(12, -8, 16, 8)), loc(0, -.022, -.012)),
        (30, pose(reach(104, 96, 62, 40, -24, -30), body(0, 3, -4, 5), lean, legs(10, -8, 12, 8)), loc(0, 0, -.008))])
    # Both palms flat on a pane, wide apart, so the face between them is free.
    def wide(lf, rf, le, re, lh, rh):
        return arms(62, 58, lf, rf, le, re, lh, rh, exact=True)
    action(rig, "Press", [
        (1, pose(wide(108, 102, 44, 52, -42, -44), body(0, 2, 4, 7), lean, legs(12, -8, 16, 8)), loc(0, -.022, -.012)),
        (14, pose(wide(112, 98, 40, 58, -44, -40), body(2, -5, 0, -9), lean, legs(12, -8, 16, 8)), loc(.008, -.024, -.012)),
        (28, pose(wide(104, 106, 50, 46, -38, -46), body(-2, 4, 6, 4), lean, legs(12, -8, 16, 8)), loc(-.006, -.020, -.012)),
        (40, pose(wide(108, 102, 44, 52, -42, -44), body(0, 2, 4, 7), lean, legs(12, -8, 16, 8)), loc(0, -.022, -.012))])
    # A lunge: pulled back, then thrown forward, the head last.
    action(rig, "Attack", [
        (1, pose(reach(60, 52, 20, 30, 10, 16), body(0, 0, 0, 6), legs(6, -4, 10, 6)), loc(0, 0, -.006)),
        (8, pose(reach(38, 30, 60, 66, 40, 40), body(0, -6, -20, -8), {"spine": ("X", -10), "chest": ("X", -8)}, legs(-4, -6, 16, 18)), loc(0, .030, -.016)),
        (13, pose(reach(104, 96, 4, 10, -20, -14), body(0, 6, -26, 4), {"spine": ("X", 14), "chest": ("X", 12)}, legs(34, -22, 26, 10, 10, 14)), loc(0, -.090, -.040)),
        (18, pose(reach(92, 98, 30, 24, 34, 30), body(0, 2, 16, 10), {"spine": ("X", 16), "chest": ("X", 14)}, legs(34, -24, 30, 12, 8, 14)), loc(0, -.098, -.046)),
        (34, pose(reach(60, 52, 20, 30, 10, 16), body(0, 0, 0, 6), legs(6, -4, 10, 6)), loc(0, 0, -.006))], loop=False)
    # Struck: the head goes back, the knees give, it lands on its back.
    action(rig, "Fall", [
        (1, pose(arms(82, 82, 10, 8, 16, 16), body(0, 0, 0, 6), legs(3, -2, 6, 5)), loc(0, 0, -.004)),
        (5, pose(arms(60, 56, 30, 24, 40, 30), body(4, 16, -34, 12), {"chest": ("X", -18), "spine": ("X", -10)}, legs(-4, 8, 14, 10)), loc(.01, .03, -.012)),
        (13, pose(arms(30, 26, 50, 40, 30, 40), body(4, 10, -10, 14), {"hips": ("X", -38), "chest": ("X", -14)}, legs(36, 24, 60, 52)), loc(.01, .10, -.20)),
        (20, pose(arms(14, 20, 20, 6, 20, 26), body(2, 10, 12, 16), {"hips": ("X", -86), "chest": ("X", -22), "spine": ("X", -6)}, legs(26, 8, 40, 18, 10, 6)), loc(.01, .16, -.425)),
        (24, pose(arms(18, 24, 14, 4, 26, 30), body(2, 14, 4, 20), {"hips": ("X", -86), "chest": ("X", -20), "spine": ("X", -6)}, legs(20, 6, 30, 12, 10, 6)), loc(.01, .16, -.415)),
        (30, pose(arms(12, 18, 12, 4, 20, 26), body(2, 18, 8, 24), {"hips": ("X", -88), "chest": ("X", -21), "spine": ("X", -6)}, legs(12, 4, 18, 8, 16, 10)), loc(.01, .16, -.425))], loop=False)
