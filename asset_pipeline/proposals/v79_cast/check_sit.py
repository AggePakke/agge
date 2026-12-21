"""Checks the finished files on the camper's sofa, frame by frame:
python check_sit.py a.glb b.glb ... Prints the deepest a vertex goes into the
cushion, through the front of the sofa, into the body (hands) in millimetres."""
import sys, os
import bpy, numpy as np
from mathutils import Vector
from mathutils.bvhtree import BVHTree

for f in sys.argv[1:]:
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=f)
    ob = next(o for o in bpy.data.objects if o.type == "MESH" and o.vertex_groups)
    rig = next(o for o in bpy.data.objects if o.type == "ARMATURE")
    for t in rig.animation_data.nla_tracks: t.mute = True
    n = [g.name for g in ob.vertex_groups]
    dom = [n[max(v.groups, key=lambda g: g.weight).group].split(".")[0] for v in ob.data.vertices]
    arm = np.isin(dom, ["hand", "forearm", "upperarm", "shoulder"]); hand = np.isin(dom, ["hand"]); fore = np.isin(dom, ["forearm"])
    body = [tuple(p.vertices) for p in ob.data.polygons if not any(arm[i] for i in p.vertices)]
    line = os.path.basename(f)[:-4].ljust(14)
    for clip, frames in (("Sit", range(1, 97, 5)), ("WarmHands", range(1, 49, 6)), ("Idle", range(1, 97, 12)), ("Wave", range(1, 73, 8))):
        a = next(a for a in bpy.data.actions if a.name.startswith(clip))
        rig.animation_data.action = a
        if a.slots: rig.animation_data.action_slot = a.slots[0]
        cush = front = deep = fdeep = 0.0; low = 9
        for fr in frames:
            bpy.context.scene.frame_set(fr)
            ev = ob.evaluated_get(bpy.context.evaluated_depsgraph_get()); me = ev.to_mesh()
            M = ob.matrix_world
            co = np.array([M @ v.co for v in me.vertices]); ev.to_mesh_clear()
            if clip == "Sit":
                q = co[(co[:, 1] > 0) & (co[:, 2] < .80) & (co[:, 2] > .62)]
                if len(q): cush = max(cush, np.minimum(.80 - q[:, 2], q[:, 1]).max())
                q = co[(co[:, 1] > .035) & (co[:, 2] <= .62)]
                if len(q): front = max(front, (q[:, 1] - .035).max())
                low = min(low, co[:, 2].min())
            tr = BVHTree.FromPolygons([Vector(c) for c in co], body)
            for i in np.flatnonzero(hand | fore):
                p = Vector(co[i]); s, nn, _, d = tr.find_nearest(p, .1)
                if s is not None and (p - s).dot(nn) < 0:
                    if hand[i]: deep = max(deep, d)
                    else: fdeep = max(fdeep, d)
        line += (" Sit: cushion %2.0f front %2.0f soles above floor %3.0f hands %2.0f forearms %2.0f |" % (cush * 1e3, front * 1e3, low * 1e3, deep * 1e3, fdeep * 1e3)) if clip == "Sit" else " %s %2.0f %2.0f |" % (clip, deep * 1e3, fdeep * 1e3)
    print(line, flush=True)
