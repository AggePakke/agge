"""The acted loops of the cast (Idle, Wave, WarmHands, Sit), carried over from
v77/v78 build_tpose.py. The rest pose now already has the arms hanging."""
import math, os
import bpy
import numpy as np
from mathutils import Vector, Matrix, Quaternion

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


def reach(rig, bake, target, start=(80.0, 20.0, -95.0, -34.0)):
    """Angles (down, forward, elbow, turn in) that bring the left hand to a
    point in front of the chest, found by trying; the right arm mirrors it."""
    pb = rig.pose.bones
    rng = np.random.default_rng(3)
    lo, hi = np.array([45.0, -35.0, -140.0, -80.0]), np.array([90.0, 75.0, -8.0, 25.0])
    def cost(v):
        for n, r in (("upperarm.L", [("Y", v[0] - bake), ("X", -v[1]), ("Z", v[3])]), ("forearm.L", [("X", v[2])])):
            M = pb[n].bone.matrix_local.to_3x3(); R = Matrix.Identity(3)
            for ax, deg in r: R = Matrix.Rotation(math.radians(float(deg)), 3, ax) @ R
            pb[n].rotation_mode = "QUATERNION"; pb[n].rotation_quaternion = (M.inverted() @ R @ M).to_quaternion()
        bpy.context.view_layer.update()
        h = pb["hand.L"]
        c = 0.5 * (h.head + h.tail)
        return (c - target).length + 0.0006 * abs(v[0] - 80) + 0.12 * max(0.0, (pb["forearm.L"].head.z - h.head.z) * -1 - 0.25)
    best = np.array(start); b = cost(best); step = 1.0
    for i in range(700):
        v = np.clip(best + rng.normal(size=4) * np.array([8, 14, 18, 14]) * step, lo, hi)
        c = cost(v)
        if c < b: best, b = v, c
        step = max(0.06, step * 0.994)
    for n in ("upperarm.L", "forearm.L"): pb[n].rotation_quaternion = Quaternion()
    print("hands meet within %.3f m" % b, [round(float(x)) for x in best])
    return [float(x) for x in best]


def thigh_top(rig, th):
    """How far the front of the thigh lies from its bone: the height of the
    lap above the hip joint once the figure sits."""
    ob = next(o for o in bpy.data.objects if o.type == "MESH" and o.vertex_groups)
    g = ob.vertex_groups["thigh.L"].index
    p = th.head_local.lerp(th.tail_local, 0.66)
    d = [p.y - v.co.y for v in ob.data.vertices if -0.05 * th.length < p.z - v.co.z < 0.30 * th.length
         and any(q.group == g and q.weight > 0.5 for q in v.groups)]
    return max(d) if d else 0.07


def animate(rig, rest, meet, has_tail=False):
    """Small acted loops on the relaxed rest pose. Every turn is a rotation
    about rest-space axes: X pitches forward/back, Y raises/lowers a limb
    held out sideways (sign by side), Z turns about the vertical."""
    bake = hang = rest
    bones = rig.data.bones
    leg = (bones["shin.L"].tail_local - bones["thigh.L"].head_local).length

    # The rest pose hangs, so every elbow and wrist hinge is rest-space X.
    def hz(down, fwd):
        return 1.0

    warm_angles = reach(rig, rest, meet + Vector((0.030, 0, 0)))
    # Sitting: the hands rest on top of the level thighs.
    th = bones["thigh.L"]
    top = thigh_top(rig, th)
    lean = ("spine", "chest")
    for n in lean:
        M = bones[n].matrix_local.to_3x3()
        rig.pose.bones[n].rotation_mode = "QUATERNION"
        rig.pose.bones[n].rotation_quaternion = (M.inverted() @ Matrix.Rotation(math.radians(-3), 3, "X") @ M).to_quaternion()
    sd, sf, se_, st = reach(rig, rest, th.head_local + Vector((0.01, -0.66 * th.length, top + 0.010 - 0.046 * th.length)), (86.0, 5.0, -45.0, 0.0))
    for n in lean:
        rig.pose.bones[n].rotation_quaternion = Quaternion()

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
    def wave(sw, hand):
        return pose(arms(r_down=2, r_fwd=8, r_el=0), {"forearm.R": [("Y", 72 + sw)], "hand.R": ("Y", hand),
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
    def warm(d, sh=0.0):
        # Hands together in front of the chest: upper arms hang a little
        # forward and turn in, elbows bent up; a belly pushes them out.
        wd, wf, we, wi = warm_angles
        return pose(arms(wd, wd, wf, wf, 0, 0,
                         0, 0, 20 - d, 20 + d, d * 1.5, -d * 1.5, exact=True),
                    {"upperarm.L": ("Z", wi), "upperarm.R": ("Z", -wi),
                     "forearm.L": ("X", we + d), "forearm.R": ("X", we - d)},
                    {"shoulder.L": ("Y", -7), "shoulder.R": ("Y", 7), "spine": ("X", -4),
                     "chest": [("X", -5), ("Z", sh)], "neck": ("X", 4), "head": [("X", 6), ("Z", sh * 0.5)]},
                    tail(0, 8))
    action(rig, "WarmHands", [(1, warm(0), None), (7, warm(6), None), (13, warm(-3), None),
                              (19, warm(6), None), (25, warm(-3, 2.5), None), (28, warm(3, -2.5), None),
                              (31, warm(0, 2), None), (38, warm(6), None), (48, warm(0), None)])
    # Sitting: thighs level, shins down, knees forward; hands rest on the
    # thighs; breathing, a look round, one foot tapping.
    def sit(extra=None, tap=0.0):
        p = pose(arms(sd, sd, sf, sf, 0, 0, 0, 0, 10 - tap, 10, exact=True),
                 {"upperarm.L": ("Z", st), "upperarm.R": ("Z", -st), "forearm.L": ("X", se_), "forearm.R": ("X", se_)},
                 {"thigh.L": ("X", -86), "thigh.R": ("X", -86),
                  "shin.L": ("X", 86 - tap), "shin.R": ("X", 86),
                  "foot.L": ("X", tap * 0.6), "spine": ("X", -3), "chest": ("X", -3)},
                 {"tail": [("X", 72)]} if has_tail else {})
        if extra:
            p = pose(p, extra)
        return p
    drop = {"root": (0, 0.03, -leg * 0.47)}
    action(rig, "Sit", [
        (1, sit(), drop),
        (20, sit({"chest": ("X", -2), "head": ("Z", 4)}, 6), drop),
        (30, sit({"chest": ("X", -2), "head": ("Z", 6)}, 0), drop),
        (44, sit({"neck": ("Z", 10), "head": [("Z", 16), ("X", -3)]}, 6), drop),
        (56, sit({"neck": ("Z", 10), "head": [("Z", 16), ("X", -3)], "chest": ("X", -1)}, 0), drop),
        (76, sit({"head": [("Z", -4), ("X", 5)]}), drop),
        (96, sit(), drop)])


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
