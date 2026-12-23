extends SceneTree
# v0.99: everyone up close, as they stand in the game. WHO=cast|undead|animals,
# TURN=degrees, CLIP=Idle-loop, CLOSE=1 for faces. One sheet: people.png
const CAST := ["lenny","billy","thin_man","leopard_lady","mechanic","grandma","bodybuilder","hunter","beanie_kid","goth","biker","asha","trucker","mira","older_man","nurse","teen","drowned","duck","grin","mask"]
func env(k: String, d: String) -> String:
	return d if OS.get_environment(k) == "" else OS.get_environment(k)
func _initialize() -> void:
	call_deferred("run")
func run() -> void:
	var who := env("WHO","cast")
	var names: Array = CAST if who == "cast" else (load("res://undead.gd").KINDS if who == "undead" else ["dog","cat","fox","wolf","moose","crow"])
	if env("ONLY","") != "": names = env("ONLY","").split(",")
	var close := env("CLOSE","") == "1"
	var clip := env("CLIP","Idle-loop")
	var cols := int(env("COLS","7"))
	var size := Vector2i(230,230 if close else 380)
	var sheet := Image.create(size.x*cols,size.y*ceili(float(names.size())/cols),false,Image.FORMAT_RGB8)
	var view := SubViewport.new()
	view.size = size
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	view.own_world_3d = true
	root.add_child(view)
	var env3 := WorldEnvironment.new()
	env3.environment = Environment.new()
	env3.environment.background_mode = Environment.BG_COLOR
	env3.environment.background_color = Color("4a5257")
	env3.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env3.environment.ambient_light_color = Color("aab2b8")
	env3.environment.ambient_light_energy = 0.55
	view.add_child(env3)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-38,-32,0)
	sun.light_energy = 1.0
	view.add_child(sun)
	var cam := Camera3D.new()
	view.add_child(cam)
	cam.current = true
	var rng := RandomNumberGenerator.new()
	for i in names.size():
		var n: Node3D
		if who == "cast": n = load("res://person.gd").make(names[i])
		elif who == "undead": n = load("res://undead.gd").make(rng,1.0,names[i]).root
		else: n = load("res://creatures.gd").make(names[i])
		view.add_child(n)
		n.rotation_degrees.y = float(env("TURN","0"))
		await process_frame
		if n.has_method("play"): n.play(clip)
		elif who == "undead": n.play(clip)
		await create_timer(float(env("WAIT","0.5"))).timeout
		if who == "animals":
			var h: float = load("res://creatures.gd").HEIGHT[names[i]]
			cam.fov = 40
			cam.position = Vector3(0,h*1.1,h*2.9)
			cam.look_at(Vector3(0,h*0.5,0))
		elif close:
			var eye: Vector3 = n.eye() if n.has_method("eye") else Vector3(0,1.6,0)
			cam.fov = 30
			cam.position = Vector3(eye.x,eye.y+0.02,1.05)
			cam.look_at(Vector3(eye.x,eye.y-0.04,0))
		else:
			cam.fov = 34
			cam.position = Vector3(0,1.25,3.6)
			cam.look_at(Vector3(0,0.92,0))
		await process_frame
		await RenderingServer.frame_post_draw
		var img := view.get_texture().get_image()
		img.convert(Image.FORMAT_RGB8)
		sheet.blit_rect(img,Rect2i(Vector2i.ZERO,size),Vector2i(i%cols*size.x,i/cols*size.y))
		n.queue_free()
	sheet.save_png(OS.get_environment("STILL_HERE_REVIEW_DIR")+"/people.png")
	print("PEOPLE_SHEET ",names.size())
	quit()
