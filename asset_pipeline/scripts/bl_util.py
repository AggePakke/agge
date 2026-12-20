"""Shared Blender (bpy 5.x) helpers for the Still Here asset pipeline.

Import from a build script that runs in the bpy venv:
    sys.path.insert(0, "<repo>/asset_pipeline/scripts"); import bl_util as U

Functions
  reset()                              empty scene
  creature(name, nodes, edges, ...)    organic body from a (pos, radius) graph -> skin + subsurf mesh
  armature_from_graph(name, nodes, bones)  named bones (head node, tail node, parent)
  bind(mesh, arm)                      automatic (heat) weights, falls back to envelope
  procedural_mat(name, base, dark, ...)fur/paint style material (noise + AO-ish gradient)
  bake_basecolor(obj, res)             smart UV + Cycles bake so procedural colour survives glTF export
  key_loop(arm, frames, fn)            keyframe a looping clip; fn(pose_bones, phase) per frame
  decimate(obj, ratio) / lod_chain(obj)
  export_glb(path, objs=None, anim=True)
"""
import bpy, bmesh, math
from mathutils import Vector


def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    s = bpy.context.scene
    s.render.engine = "CYCLES"; s.cycles.device = "CPU"
    return s


def link(obj):
    bpy.context.scene.collection.objects.link(obj)
    return obj


def activate(obj, select=()):
    for o in bpy.context.scene.objects:
        o.select_set(False)
    for o in select:
        o.select_set(True)
    obj.select_set(True)
    bpy.context.view_layer.objects.active = obj


def creature(name, nodes, edges, subsurf=2, root=0, apply=True, smooth=True):
    """nodes: {key: ((x,y,z), radius) or ((x,y,z), (rx, ry))}; edges: [(a, b), ...]. Z-up metres."""
    keys = list(nodes)
    idx = {k: i for i, k in enumerate(keys)}
    me = bpy.data.meshes.new(name)
    me.from_pydata([nodes[k][0] for k in keys], [(idx[a], idx[b]) for a, b in edges], [])
    ob = link(bpy.data.objects.new(name, me))
    sk = ob.modifiers.new("Skin", "SKIN"); sk.use_smooth_shade = smooth; sk.branch_smoothing = 0.6
    for k in keys:
        r = nodes[k][1]
        rx, ry = (r, r) if isinstance(r, (int, float)) else r
        me.skin_vertices[0].data[idx[k]].radius = (rx, ry)
        me.skin_vertices[0].data[idx[k]].use_root = (idx[k] == (idx[root] if root in idx else root))
    if subsurf:
        ss = ob.modifiers.new("Subsurf", "SUBSURF"); ss.levels = subsurf; ss.render_levels = subsurf
    if apply:
        activate(ob)
        for m in list(ob.modifiers):
            bpy.ops.object.modifier_apply(modifier=m.name)
        if smooth:
            for p in ob.data.polygons:
                p.use_smooth = True
    return ob


def armature_from_graph(name, nodes, bones):
    """bones: [(bone_name, head_key, tail_key, parent_name_or_None, connect)]
    Every bone gets roll so local Z = world +Y (the creature's left). With +X forward this means:
    rotation_euler.z = pitch (leg swing, nod), rotation_euler.x = yaw for horizontal bones (tail wag)."""
    ad = bpy.data.armatures.new(name)
    arm = link(bpy.data.objects.new(name, ad))
    activate(arm)
    bpy.ops.object.mode_set(mode="EDIT")
    for bn, h, t, par, *rest in bones:
        eb = ad.edit_bones.new(bn)
        eb.head = Vector(nodes[h][0] if isinstance(h, str) else h)
        eb.tail = Vector(nodes[t][0] if isinstance(t, str) else t)
        eb.align_roll(Vector((0, 1, 0)))
        if par:
            eb.parent = ad.edit_bones[par]
            eb.use_connect = bool(rest and rest[0])
    bpy.ops.object.mode_set(mode="OBJECT")
    return arm


def bind(mesh, arm):
    activate(arm, select=(mesh,))
    try:
        bpy.ops.object.parent_set(type="ARMATURE_AUTO")
        ok = any(len(v.groups) for v in mesh.data.vertices)
    except RuntimeError:
        ok = False
    if not ok:
        activate(arm, select=(mesh,))
        bpy.ops.object.parent_set(type="ARMATURE_ENVELOPE")
    return mesh


def lin(c):
    """Colours in these helpers are given as display sRGB (like a colour picker) -> linear for shaders."""
    return tuple(x / 12.92 if x <= 0.04045 else ((x + 0.055) / 1.055) ** 2.4 for x in c)


def procedural_mat(name, base, dark, belly=None, noise_scale=40.0, rough=0.8, stripe=0.0):
    base, dark, belly = lin(base), lin(dark), lin(belly or base)
    m = bpy.data.materials.new(name)
    nt = m.node_tree; nodes, links = nt.nodes, nt.links
    bsdf = nodes["Principled BSDF"]; bsdf.inputs["Roughness"].default_value = rough
    geo = nodes.new("ShaderNodeNewGeometry")
    sep = nodes.new("ShaderNodeSeparateXYZ"); links.new(geo.outputs["Normal"], sep.inputs[0])
    ramp = nodes.new("ShaderNodeValToRGB")  # normal.z: belly (down) light, back (up) dark
    ramp.color_ramp.elements[0].position = 0.25; ramp.color_ramp.elements[0].color = (*belly, 1)
    mid = ramp.color_ramp.elements.new(0.5); mid.color = (*base, 1)
    ramp.color_ramp.elements[2].position = 0.8; ramp.color_ramp.elements[2].color = (*dark, 1)
    mapr = nodes.new("ShaderNodeMapRange"); mapr.inputs["From Min"].default_value = -1.0
    links.new(sep.outputs["Z"], mapr.inputs["Value"]); links.new(mapr.outputs["Result"], ramp.inputs["Fac"])
    noise = nodes.new("ShaderNodeTexNoise"); noise.inputs["Scale"].default_value = noise_scale
    noise.inputs["Detail"].default_value = 10.0
    mix = nodes.new("ShaderNodeMix"); mix.data_type = "RGBA"; mix.blend_type = "OVERLAY"
    mix.inputs["Factor"].default_value = 0.35
    links.new(ramp.outputs["Color"], mix.inputs[6]); links.new(noise.outputs["Color"], mix.inputs[7])
    out = mix.outputs[2]
    if stripe > 0:
        wave = nodes.new("ShaderNodeTexWave"); wave.inputs["Scale"].default_value = 6.0
        wave.inputs["Distortion"].default_value = 8.0
        mix2 = nodes.new("ShaderNodeMix"); mix2.data_type = "RGBA"; mix2.blend_type = "MULTIPLY"
        mix2.inputs["Factor"].default_value = stripe
        links.new(out, mix2.inputs[6]); links.new(wave.outputs["Color"], mix2.inputs[7]); out = mix2.outputs[2]
    links.new(out, bsdf.inputs["Base Color"])
    return m


def solid_mat(name, color, rough=0.6, metal=0.0, emit=None, emit_strength=1.0):
    m = bpy.data.materials.new(name)
    b = m.node_tree.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = (*lin(color), 1); b.inputs["Roughness"].default_value = rough
    b.inputs["Metallic"].default_value = metal
    if emit:
        b.inputs["Emission Color"].default_value = (*lin(emit), 1); b.inputs["Emission Strength"].default_value = emit_strength
    return m


def smart_uv(obj, angle=66.0, margin=0.02):
    activate(obj)
    bpy.ops.object.mode_set(mode="EDIT"); bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.smart_project(angle_limit=math.radians(angle), island_margin=margin)
    bpy.ops.object.mode_set(mode="OBJECT")


def bake_basecolor(obj, res=512, name=None):
    """Bake the (procedural) material's colour into an image texture so glTF/Godot get it."""
    s = bpy.context.scene
    if not obj.data.uv_layers:
        smart_uv(obj)
    img = bpy.data.images.new(name or obj.name + "_albedo", res, res)
    for slot in obj.material_slots:
        nt = slot.material.node_tree
        n = nt.nodes.new("ShaderNodeTexImage"); n.image = img; nt.nodes.active = n
    s.cycles.samples = 8
    s.render.bake.use_pass_direct = False; s.render.bake.use_pass_indirect = False
    s.render.bake.margin = 4
    activate(obj)
    bpy.ops.object.bake(type="DIFFUSE", pass_filter={"COLOR"})
    # rewire: image -> base colour, drop procedural graph
    for slot in obj.material_slots:
        nt = slot.material.node_tree
        tex = next(n for n in nt.nodes if n.type == "TEX_IMAGE" and n.image == img)
        bsdf = nt.nodes["Principled BSDF"]
        nt.links.new(tex.outputs["Color"], bsdf.inputs["Base Color"])
    img.pack()
    return img


def key_loop(arm, frames, fn, name="Loop"):
    s = bpy.context.scene
    s.frame_start, s.frame_end = 0, frames  # key at `frames` == key at 0, so the clip is exactly one cycle long
    arm.animation_data_create()
    act = bpy.data.actions.new(name); arm.animation_data.action = act
    activate(arm); bpy.ops.object.mode_set(mode="POSE")
    pbs = arm.pose.bones
    for pb in pbs:
        pb.rotation_mode = "XYZ"
    for f in range(0, frames + 1):  # last key == first key -> seamless loop
        phase = (f % frames) / frames
        for pb in pbs:
            pb.rotation_euler = (0, 0, 0); pb.location = (0, 0, 0)
        fn(pbs, phase * 2 * math.pi)
        for pb in pbs:
            pb.keyframe_insert("rotation_euler", frame=f); pb.keyframe_insert("location", frame=f)
    bpy.ops.object.mode_set(mode="OBJECT")
    return act


def decimate(obj, ratio):
    if obj.data.users > 1:
        obj.data = obj.data.copy()
    mod = obj.modifiers.new("Dec", "DECIMATE"); mod.ratio = ratio
    activate(obj)
    bpy.ops.object.modifier_move_to_index(modifier=mod.name, index=0)  # before Armature, keep rest pose
    bpy.ops.object.modifier_apply(modifier=mod.name)
    return obj


def export_glb(path, objs=None, anim=True):
    if objs is not None:
        activate(objs[0], select=objs)
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", use_selection=objs is not None,
                              export_animations=anim, export_apply=True, export_yup=True,
                              export_animation_mode="ACTIONS")
    return path


def stylized_conifer(name="Spruce", height=9.0, tiers=7, radius=1.9, seed=0, needles=(0.13, 0.22, 0.14), bark=(0.25, 0.19, 0.14)):
    """Dense low-poly spruce: jagged stacked cones + trunk. Reads well at sprite size where
    botanical generators (RootCause) look too sparse. ~600 tris."""
    import random
    rnd = random.Random(seed)
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=True, segments=6, radius1=height * 0.025, radius2=height * 0.01, depth=height * 0.35,
                          matrix=__import__("mathutils").Matrix.Translation((0, 0, height * 0.17)))
    trunk_faces = len(bm.faces)
    for t in range(tiers):
        f = t / max(tiers - 1, 1)
        z0 = height * (0.14 + 0.8 * f)
        r = radius * (1.0 - 0.82 * f) * rnd.uniform(0.9, 1.1)
        depth = height * 0.26 * (1.0 - 0.4 * f)
        geom = bmesh.ops.create_cone(bm, cap_ends=True, segments=9, radius1=r, radius2=r * 0.12, depth=depth,
                                     matrix=__import__("mathutils").Matrix.Translation((0, 0, z0 + depth / 2)))
        for v in geom["verts"]:  # jag the skirt so it reads as branches
            if v.co.z < z0 + depth * 0.1:
                v.co.x *= rnd.uniform(0.75, 1.15); v.co.y *= rnd.uniform(0.75, 1.15); v.co.z -= rnd.uniform(0, depth * 0.18)
    me = bpy.data.meshes.new(name); bm.to_mesh(me); bm.free()
    ob = link(bpy.data.objects.new(name, me))
    ob.data.materials.append(procedural_mat(name + "_needles", base=needles, dark=tuple(c * 0.55 for c in needles),
                                            belly=tuple(c * 0.7 for c in needles), noise_scale=12, rough=0.9))
    ob.data.materials.append(solid_mat(name + "_bark", bark, rough=0.95))
    for i, p in enumerate(ob.data.polygons):
        p.material_index = 1 if i < trunk_faces else 0
    return ob


def needs_bake(obj):
    """True if any material drives Base Color with procedural nodes glTF cannot carry."""
    for slot in obj.material_slots:
        m = slot.material
        if not m or not m.node_tree:
            continue
        b = next((n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED"), None)
        if b and b.inputs["Base Color"].is_linked and b.inputs["Base Color"].links[0].from_node.type != "TEX_IMAGE":
            return True
    return False


def prepare_for_gltf(objs, res=512):
    """Bake every procedural colour to an image texture. Run before export_glb, otherwise Godot shows white."""
    done = set()
    for o in objs:
        if o.type == "MESH" and o.data.name not in done and needs_bake(o):
            bake_basecolor(o, res=res); done.add(o.data.name)
