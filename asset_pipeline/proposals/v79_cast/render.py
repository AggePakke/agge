"""Turnaround pictures of finished .glb files: python render.py OUT.png view.. -- a.glb b.glb
Rows are figures, columns are views: an angle in degrees, or angle@Action:frame,
with "h" in front for a head close-up or "t" for the upper body."""
import sys, math, os
import bpy, numpy as np
from mathutils import Vector
from PIL import Image

out = sys.argv[1]; i = sys.argv.index("--")
views, files = sys.argv[2:i], sys.argv[i + 1:]
SZ = int(os.environ.get("SZ", "300"))
rows = []
for f in files:
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=f)
    sc = bpy.context.scene
    sc.render.engine = "CYCLES"; sc.cycles.device = "CPU"; sc.cycles.samples = 12; sc.cycles.max_bounces = 1; sc.cycles.use_denoising = False
    sc.view_settings.view_transform = "Standard"
    w = bpy.data.worlds.new("w"); sc.world = w; w.use_nodes = True
    w.node_tree.nodes["Background"].inputs[0].default_value = (.20, .23, .26, 1); w.node_tree.nodes["Background"].inputs[1].default_value = 1.0
    rig = next(o for o in bpy.data.objects if o.type == "ARMATURE"); ob = next(o for o in bpy.data.objects if o.type == "MESH" and o.vertex_groups)
    for o in list(bpy.data.objects):
        if o.type == "MESH" and o is not ob: bpy.data.objects.remove(o)
    H = max(v.co.z for v in ob.data.vertices)
    hz = rig.data.bones["head"].head_local.z
    cam = bpy.data.objects.new("c", bpy.data.cameras.new("c")); sc.collection.objects.link(cam); sc.camera = cam
    cam.data.type = "ORTHO"
    sun = bpy.data.objects.new("s", bpy.data.lights.new("s", "SUN")); sc.collection.objects.link(sun); sun.data.energy = 3.0; sun.data.angle = .3
    if os.environ.get("BACK"):          # inside-out faces and holes light up magenta
        nt = ob.data.materials[0].node_tree; o = next(n for n in nt.nodes if n.type == "OUTPUT_MATERIAL")
        s0 = o.inputs["Surface"].links[0].from_socket
        g, m, e = (nt.nodes.new("ShaderNode" + k) for k in ("NewGeometry", "MixShader", "Emission"))
        e.inputs[0].default_value = (1, 0, 1, 1)
        nt.links.new(g.outputs["Backfacing"], m.inputs[0]); nt.links.new(s0, m.inputs[1]); nt.links.new(e.outputs[0], m.inputs[2]); nt.links.new(m.outputs[0], o.inputs["Surface"])
    bpy.ops.mesh.primitive_cube_add(location=(0, .66, .71)); sofa = bpy.context.object   # the camper's sofa, for the Sit clip
    sofa.scale = (1.02, .66, .09)
    bpy.ops.mesh.primitive_cube_add(location=(0, .66, .31)); wood = bpy.context.object; wood.scale = (1.0, .625, .31)
    mt = bpy.data.materials.new("sofa"); mt.use_nodes = True; mt.node_tree.nodes["Principled BSDF"].inputs[0].default_value = (.16, .07, .05, 1)
    sofa.data.materials.append(mt); wood.data.materials.append(mt)
    cells = []
    for v in views:
        v0 = v; head = v.startswith("h"); v = v.lstrip("ht")
        ang, _, act = v.partition("@")
        if rig.animation_data:
            rig.animation_data.action = None
            for t in rig.animation_data.nla_tracks: t.mute = True
        for pb in rig.pose.bones: pb.matrix_basis.identity()
        if act:
            n, fr = act.split(":")
            a = next(a for a in bpy.data.actions if a.name.startswith(n)); rig.animation_data_create(); rig.animation_data.action = a
            if hasattr(rig.animation_data, "action_slot") and a.slots: rig.animation_data.action_slot = a.slots[0]
            sc.frame_set(int(fr))
        sofa.hide_render = wood.hide_render = not act.startswith("Sit") or bool(os.environ.get("FLOOR"))   # the dead sit on the floor
        a = math.radians(float(ang))
        d = Vector((math.sin(a), -math.cos(a), 0))      # 0 = face on
        c = Vector((0, 0, hz + .10 * H * .8)) if head else Vector((0, 0, H * .70)) if v0.startswith("t") else Vector((0, 0, H * .5))
        if head: c.y = rig.data.bones["head"].head_local.y
        cam.location = c + d * 6; cam.rotation_euler = (-d).to_track_quat("-Z", "Y").to_euler()
        cam.data.ortho_scale = H * (.36 if head else .5 if v0.startswith("t") else 1.12)
        s = Vector((math.sin(a - .6), -math.cos(a - .6), .75)); sun.rotation_euler = (-s).to_track_quat("-Z", "Y").to_euler()
        sc.render.resolution_x = SZ if v0[0] in "ht" else int(SZ * .62); sc.render.resolution_y = SZ
        sc.render.filepath = "/tmp/_r%d.png" % os.getpid(); bpy.ops.render.render(write_still=True)
        cells.append(np.array(Image.open("/tmp/_r%d.png" % os.getpid()).convert("RGB")))
    rows.append(np.concatenate(cells, 1))
Image.fromarray(np.concatenate(rows, 0)).save(out)
