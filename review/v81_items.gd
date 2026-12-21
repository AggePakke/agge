extends SceneTree
# v81: every held item turned round on a plain ground, with the game's own
# held shader. ITEM_DIR = folder of .glb files (default res://models/items),
# ITEM_OUT = where the pictures go, ITEM_ONLY = a,b,c.
const WM := preload("res://weapon_models.gd")
const VIEWS := [Vector3(0,0,0),Vector3(12,-35,0),Vector3(12,-90,0),Vector3(12,-145,0),Vector3(8,-215,0),Vector3(38,30,0)]

func _initialize() -> void:
	call_deferred("run")

func load_glb(path: String) -> Node3D:
	if path.begins_with("res://"): return (load(path) as PackedScene).instantiate()
	var doc := GLTFDocument.new()
	var state := GLTFState.new()
	if doc.append_from_file(path,state) != OK: return null
	return doc.generate_scene(state)

func bounds(n: Node3D) -> AABB:
	var box := AABB()
	var first := true
	for m in n.find_children("*","MeshInstance3D",true,false):
		var b: AABB = n.global_transform.affine_inverse() * (m as MeshInstance3D).global_transform * (m as MeshInstance3D).get_aabb()
		box = b if first else box.merge(b)
		first = false
	return box

func run() -> void:
	var dir := OS.get_environment("ITEM_DIR") if OS.get_environment("ITEM_DIR") != "" else "res://models/items"
	var out := OS.get_environment("ITEM_OUT")
	var only := OS.get_environment("ITEM_ONLY").split(",",false)
	DirAccess.make_dir_recursive_absolute(out)
	var vp := SubViewport.new()
	vp.size = Vector2i(1500,270)
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.own_world_3d = true
	root.add_child(vp)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color("5c625f")
	vp.add_child(env)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 1.08
	cam.position = Vector3(0,0,6)
	vp.add_child(cam)
	for f in DirAccess.get_files_at(dir):
		var file := f.trim_suffix(".import")
		if not file.ends_with(".glb") or (f.ends_with(".import") and FileAccess.file_exists(dir+"/"+file) and not dir.begins_with("res://")): continue
		if f.ends_with(".import") and dir.begins_with("res://") and FileAccess.file_exists(dir+"/"+file): continue
		if not only.is_empty() and not file.trim_suffix(".glb") in only: continue
		var made: Array[Node3D] = []
		for i in VIEWS.size():
			var n := load_glb(dir+"/"+file)
			var turn := Node3D.new()
			vp.add_child(turn)
			turn.add_child(n)
			WM.ps1(n)
			for m in n.find_children("*","MeshInstance3D",true,false):
				if (m as MeshInstance3D).material_override is ShaderMaterial: (m as MeshInstance3D).material_override.set_shader_parameter("snap_res",Vector2(3000,3000))
			var b := bounds(n)
			var k := 0.92/maxf(b.size.length()*0.86,0.001)
			n.position = -b.get_center()*k
			n.scale = Vector3.ONE*k
			turn.rotation_degrees = VIEWS[i]
			turn.position = Vector3(-2.5+i,0,0)
			made.append(turn)
		await process_frame
		await process_frame
		await RenderingServer.frame_post_draw
		vp.get_texture().get_image().save_png(out+"/"+file.trim_suffix(".glb")+".png")
		for n in made: n.queue_free()
	print("V81_ITEMS_DONE")
	quit()
