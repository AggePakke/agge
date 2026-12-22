"""Does anything sink through the floor, and do standing paws stay put?
python check.py a.glb .. : lowest point per clip in parts of the height, with
the bone it hangs on."""
import sys
import bpy, numpy as np

for f in sys.argv[1:]:
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=f)
    rig = next(o for o in bpy.data.objects if o.type == "ARMATURE"); ob = next(o for o in bpy.data.objects if o.type == "MESH" and o.vertex_groups)
    names = [g.name for g in ob.vertex_groups]; n = len(ob.data.vertices)
    P = np.array([(*(ob.matrix_world @ v.co), 1) for v in ob.data.vertices]); H = P[:, 2].max()
    W = np.zeros((n, len(names)))
    for v in ob.data.vertices:
        for g in v.groups: W[v.index, g.group] = g.weight
    W /= W.sum(1)[:, None]; top = W.argmax(1)
    for t in rig.animation_data.nla_tracks: t.mute = True
    for a in sorted(bpy.data.actions, key=lambda a: a.name):
        rig.animation_data.action = a; rig.animation_data.action_slot = a.slots[0]
        s, e = a.frame_range; low = {}
        for fr in np.linspace(s, e, 9):
            bpy.context.scene.frame_set(int(round(fr)))
            M = np.array([rig.pose.bones[b].matrix @ rig.data.bones[b].matrix_local.inverted() for b in names])
            z = np.einsum("nb,bk,nk->n", W, M[:, 2, :], P) / H
            for i in np.flatnonzero(z < -0.012): low[names[top[i]]] = min(low.get(names[top[i]], 0), z[i])
        print("%-6s %-14s %s" % (ob.name[:6], a.name, "  ".join("%s %.3f" % (b, q) for b, q in sorted(low.items(), key=lambda q: q[1])[:6]) or "ok"))
