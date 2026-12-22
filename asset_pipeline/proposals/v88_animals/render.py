"""Turnaround pictures: python render.py OUT.png view.. -- a.glb ..
A view is an angle (0 face on, 90 looking right, 180 behind), angle@Clip:frame,
"h" in front for the head, "o" for from a little above, "g" for plain grey."""
import sys, math, os
import bpy, numpy as np
from mathutils import Vector
from PIL import Image

out = sys.argv[1]; i = sys.argv.index("--")
views, files = sys.argv[2:i], sys.argv[i + 1:]
SZ = int(os.environ.get("SZ", "300"))
grid = []
for f in files:
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=f)
    sc = bpy.context.scene; sc.render.engine = "CYCLES"; sc.cycles.device = "CPU"; sc.cycles.samples = 10; sc.cycles.max_bounces = 1; sc.cycles.use_denoising = False
    sc.view_settings.view_transform = "Standard"; sc.render.film_transparent = False
    w = bpy.data.worlds.new("w"); sc.world = w; w.use_nodes = True
    w.node_tree.nodes["Background"].inputs[0].default_value = (.20, .23, .26, 1)
    rig = next(o for o in bpy.data.objects if o.type == "ARMATURE"); obs = [o for o in bpy.data.objects if o.type == "MESH" and (o.vertex_groups or o.parent_type == "BONE")]
    for o in list(bpy.data.objects):
        if o.type == "MESH" and o not in obs: bpy.data.objects.remove(o)
    P = np.array([o.matrix_world @ v.co for o in obs for v in o.data.vertices]); lo, hi = P.min(0), P.max(0)
    L = max(hi[1] - lo[1], hi[2]) * 1.08; hb = rig.data.bones["head"]; hc = (hb.head_local + hb.tail_local) / 2; hl = (hb.tail_local - hb.head_local).length
    grey = bpy.data.materials.new("grey")
    cam = bpy.data.objects.new("c", bpy.data.cameras.new("c")); sc.collection.objects.link(cam); sc.camera = cam; cam.data.type = "ORTHO"
    sun = bpy.data.objects.new("s", bpy.data.lights.new("s", "SUN")); sc.collection.objects.link(sun); sun.data.energy = 3.0; sun.data.angle = .3
    row = []
    for v0 in views:
        head, over, gr = "h" in v0.split("@")[0], "o" in v0.split("@")[0], "g" in v0.split("@")[0]
        ang, _, act = v0.lstrip("hog").partition("@")
        if rig.animation_data:
            rig.animation_data.action = None
            for t in rig.animation_data.nla_tracks: t.mute = True
        for pb in rig.pose.bones: pb.matrix_basis.identity()
        sc.view_layers[0].material_override = grey if gr else None
        if act:
            n, fr = act.split(":"); a = next(a for a in bpy.data.actions if a.name.startswith(n)); rig.animation_data_create(); rig.animation_data.action = a
            if a.slots: rig.animation_data.action_slot = a.slots[0]
            sc.frame_set(int(fr))
        a = math.radians(float(ang)); d = Vector((math.sin(a), -math.cos(a), .45 if over else 0.0)).normalized()
        c = Vector(hc) if head else Vector((0, (lo[1] + hi[1]) / 2, hi[2] * float(os.environ.get("MID", ".5"))))
        cam.location = c + d * 9; cam.rotation_euler = (-d).to_track_quat("-Z", "Y").to_euler(); cam.data.ortho_scale = hl * float(os.environ.get("HZ", "2.6")) if head else L * float(os.environ.get("WIDE", "1"))
        s = Vector((math.sin(a - .6), -math.cos(a - .6), .9)); sun.rotation_euler = (-s).to_track_quat("-Z", "Y").to_euler()
        sc.render.resolution_x = sc.render.resolution_y = SZ
        sc.render.filepath = "/tmp/_ra%d.png" % os.getpid(); bpy.ops.render.render(write_still=True)
        row.append(np.array(Image.open(sc.render.filepath).convert("RGB")))
    grid.append(row)
if len(grid) == 1 and len(views) > 4:          # one animal: wrap to rows of four
    r = grid[0]; r += [np.zeros_like(r[0])] * (-len(r) % 4); grid = [r[k:k + 4] for k in range(0, len(r), 4)]
Image.fromarray(np.concatenate([np.concatenate(r, 1) for r in grid], 0)).save(out)
