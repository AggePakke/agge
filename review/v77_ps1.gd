extends SceneTree
# v77 proposal check: load the PS1 sprite-loft models straight from the
# proposal folder (not imported into the game), draw them with held_ps1 at a
# PS1 resolution and save four turns of each. PS1_DIR = folder of .glb files.
var out := ""
func _initialize(): call_deferred("run")
func load_glb(path: String) -> Node3D:
	var doc := GLTFDocument.new()
	var st := GLTFState.new()
	if doc.append_from_file(path,st) != OK: return null
	return doc.generate_scene(st)
func ps1(n: Node, warm: bool):
	if n is MeshInstance3D:
		var mi: MeshInstance3D = n
		for i in mi.mesh.get_surface_count():
			var src = mi.mesh.surface_get_material(i)
			var m := ShaderMaterial.new()
			m.shader = load("res://held_ps1.gdshader")
			if src is BaseMaterial3D and src.albedo_texture != null:
				m.set_shader_parameter("tex",src.albedo_texture)
				m.set_shader_parameter("use_tex",true)
			m.set_shader_parameter("snap_res",Vector2(160,120))
			m.set_shader_parameter("bands",10.0)
			if not warm:
				m.set_shader_parameter("key_col",Color(0.85,0.88,0.95))
			mi.set_surface_override_material(i,m)
	for c in n.get_children(): ps1(c,warm)
func run():
	var dir := OS.get_environment("PS1_DIR")
	out = OS.get_environment("PS1_OUT")
	DirAccess.make_dir_recursive_absolute(out)
	var vp := SubViewport.new()
	vp.size = Vector2i(160,200)
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.transparent_bg = false
	root.add_child(vp)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color("2a2d30")
	env.environment = e
	vp.add_child(env)
	var cam := Camera3D.new()
	vp.add_child(cam)
	var files := DirAccess.get_files_at(dir)
	for f in files:
		if not f.ends_with(".glb"): continue
		var only := OS.get_environment("PS1_ONLY")
		if only != "" and not f.get_basename() in only.split(","): continue
		var model := load_glb(dir.path_join(f))
		if model == null: print("PS1 could not load ",f); continue
		vp.add_child(model)
		ps1(model,true)
		var aabb := AABB()
		var first := true
		for mi in model.find_children("*","MeshInstance3D",true,false):
			var bb: AABB = mi.global_transform * mi.get_aabb()
			aabb = bb if first else aabb.merge(bb)
			first = false
		var hgt := aabb.size.y
		var mid := aabb.get_center()
		cam.fov = 34.0
		var dist := maxf(hgt,aabb.size.x*0.85) * 1.9 + 0.2
		var spin := OS.get_environment("PS1_SPIN") != ""
		var steps := 72 if spin else 4
		for k in steps:
			var yaw: float = (k*5.0) if spin else [0.0,35.0,90.0,180.0][k]
			model.rotation_degrees.y = yaw
			cam.position = mid + Vector3(0,hgt*0.08,dist)
			cam.look_at(mid,Vector3.UP)
			await process_frame
			await process_frame
			await RenderingServer.frame_post_draw
			vp.get_texture().get_image().save_png(out.path_join(("%s_%03d.png" if spin else "%s_%d.png") % [f.get_basename(),k]))
		model.queue_free()
		await process_frame
	print("PS1_DONE")
	quit()
