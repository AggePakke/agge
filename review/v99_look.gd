extends SceneTree
# v0.99: every piece of furniture on a plain floor. ONLY=sofa3,camper@120  COLS=6
func _initialize() -> void:
	root.size = Vector2i(1600,1000)
	var F = load("res://furniture.gd")
	var w := Node3D.new()
	root.add_child(w)
	var names := []
	for f in DirAccess.get_files_at("res://models/furniture"):
		if f.ends_with(".glb.import"): names.append(f.trim_suffix(".glb.import"))
	var only := OS.get_environment("ONLY")
	if only != "": names = Array(only.split(","))
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color("4a4f52")
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color("aab4bc")
	env.environment.ambient_light_energy = 0.55
	w.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48,38,0)
	sun.light_energy = 0.95
	sun.light_color = Color("ffe9c8")
	sun.shadow_enabled = true
	w.add_child(sun)
	var floor_mesh := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(60,60)
	floor_mesh.mesh = pm
	var fm := StandardMaterial3D.new()
	fm.albedo_color = Color("6f675c")
	floor_mesh.material_override = fm
	w.add_child(floor_mesh)
	var cam := Camera3D.new()
	cam.fov = 26
	w.add_child(cam)
	var cols := int(OS.get_environment("COLS")) if OS.has_environment("COLS") else 6
	var tile := Vector2i(1600/cols,1000*4/(cols*3))
	var out: Image = null
	for k in 6: await process_frame
	for i in names.size():
		var p: Node3D = F.put(w,names[i].get_slice("@",0),Vector3.ZERO)
		var box := AABB()
		for m in p.find_children("*","MeshInstance3D",true,false): box = box.merge(m.mesh.get_aabb()) if box.size != Vector3.ZERO else m.mesh.get_aabb()
		var c := box.get_center()
		var d := maxf(box.size.length(),0.5)*1.32+0.35
		var turn := deg_to_rad(float(names[i].get_slice("@",1))) if "@" in names[i] else 0.0
		cam.position = c+Vector3(0.52,0.42 if "@" not in names[i] else 0.22,0.86).rotated(Vector3.UP,turn).normalized()*d*1.25
		cam.look_at(c)
		if i == 0: await create_timer(0.5).timeout
		await process_frame
		await process_frame
		await RenderingServer.frame_post_draw
		var im := root.get_texture().get_image()
		im.convert(Image.FORMAT_RGB8)
		im.resize(tile.x,tile.x*10/16,Image.INTERPOLATE_BILINEAR)
		if out == null: out = Image.create(tile.x*cols,tile.x*10/16*ceili(float(names.size())/cols),false,Image.FORMAT_RGB8)
		out.blit_rect(im,Rect2i(Vector2i.ZERO,im.get_size()),Vector2i((i%cols)*tile.x,(i/cols)*(tile.x*10/16)))
		p.queue_free()
		await process_frame
	out.save_png(OS.get_environment("STILL_HERE_REVIEW_DIR")+"/look.png")
	print("LOOK_OK ",names.size()," ",names)
	quit()
