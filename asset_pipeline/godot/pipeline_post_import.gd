@tool
extends EditorScenePostImport
## Post-import script for assets made by the Still Here asset pipeline (Sculta/Hullyeah/BoneDry/RootCause/Blender).
## Set it on a .glb in the Import dock: Import Script > Path, or in the .import file:
##   nodes/import_script/path="res://<where you put it>/pipeline_post_import.gd"
## What it does
##  - UCX_<part>_<n> meshes (Hullyeah/BoneDry collision hulls, Unreal naming) -> one StaticBody3D with
##    ConvexPolygonShape3D children; the hull meshes are removed so they never render.
##  - <part>_LOD1 / _LOD2 meshes -> visibility ranges (manual HLOD) next to the LOD0 mesh.
##    Godot also auto-generates mesh LODs on import; delete the LOD nodes instead if you prefer that.
##  - Animations named *-loop / *_loop / Trot / Walk / Idle / Run get loop mode LINEAR.
const LOD_RANGES := [0.0, 8.0, 20.0, 60.0]  # metres: LOD0 0-8, LOD1 8-20, LOD2 20-60
const LOOP_HINTS := ["-loop", "_loop", "trot", "walk", "idle", "run", "sway", "flicker"]

func _post_import(scene: Node) -> Object:
	var hulls: Array[MeshInstance3D] = []
	var lods: Array[MeshInstance3D] = []
	_collect(scene, hulls, lods)
	if hulls.size() > 0:
		var body := StaticBody3D.new()
		body.name = "Collision"
		scene.add_child(body)
		body.owner = scene
		for h in hulls:
			var cs := CollisionShape3D.new()
			cs.name = h.name
			cs.shape = h.mesh.create_convex_shape(true, false)
			cs.transform = _rel_xform(scene, h)
			body.add_child(cs)
			cs.owner = scene
			h.get_parent().remove_child(h)
			h.free()
	for l in lods:
		var lvl := int(l.name.get_slice("_LOD", 1).substr(0, 1))
		l.visibility_range_begin = LOD_RANGES[clampi(lvl, 0, 3)]
		l.visibility_range_end = LOD_RANGES[clampi(lvl + 1, 0, 3)]
		var base_name := l.name.get_slice("_LOD", 0)
		var base := l.get_parent().find_child(base_name, false, false)
		if base is GeometryInstance3D:
			base.visibility_range_end = LOD_RANGES[1]
	for ap in scene.find_children("*", "AnimationPlayer", true, false):
		for anim_name in ap.get_animation_list():
			var low := String(anim_name).to_lower()
			for hint in LOOP_HINTS:
				if low.contains(hint):
					ap.get_animation(anim_name).loop_mode = Animation.LOOP_LINEAR
					break
	return scene

func _collect(n: Node, hulls: Array[MeshInstance3D], lods: Array[MeshInstance3D]) -> void:
	for c in n.get_children():
		_collect(c, hulls, lods)
	if n is MeshInstance3D:
		if String(n.name).begins_with("UCX_"):
			hulls.append(n)
		elif String(n.name).contains("_LOD"):
			lods.append(n)

func _rel_xform(root: Node, n: Node3D) -> Transform3D:
	var t := Transform3D.IDENTITY
	var cur: Node = n
	while cur != root and cur is Node3D:
		t = (cur as Node3D).transform * t
		cur = cur.get_parent()
	return t
