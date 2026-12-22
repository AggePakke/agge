extends SceneTree
# v88 proposal check: the six rigged animals in the engine, out in the open.
# Loaded from a folder outside the game; nothing is added to it.
# ANIMALS_DIR = folder with .glb files. ONLY = dog,cat,... picks animals.
# Run with --write-movie for the video, or STILLS=folder for pictures of every
# clip from four sides.
const HEIGHT := {"dog":0.80,"cat":0.34,"fox":0.46,"wolf":0.92,"moose":2.05,"crow":0.30}
# Metres a second at which the feet don't slide (stride * height / share on the ground / time).
const PACE := {"dog":[0.58,3.6],"cat":[0.26,1.9],"fox":[0.37,2.3],"wolf":[0.64,4.3],"moose":[0.77,4.9],"crow":[0.20,2.4]}
const SHOW := {
	"dog":["Idle","Walk","Run","Alert","SitDown","Sit","LieDown","Lie","Eat"],
	"cat":["Idle","Walk","Prowl","Run","SitDown","Sit","LieDown","Lie"],
	"wolf":["Idle","Walk","Prowl","Run","SitDown","Howl","LieDown","Lie"],
	"fox":["Idle","Walk","Prowl","Run","SitDown","Sit","LieDown","Lie","Eat"],
	"moose":["Idle","Walk","Run","Threat","Eat","LieDown","Lie"],
	"crow":["Idle","Caw","Walk","Hop","Peck","Rest","Fly","Glide"]}
const LONG := {"Idle":3.6,"Walk":3.2,"Run":2.4,"Prowl":2.8,"SitDown":0.9,"LieDown":1.0,"Sit":3.2,"Lie":3.4,"Eat":3.8,"Alert":3.0,"Howl":3.9,"Threat":3.4,"Caw":2.5,"Hop":2.3,"Peck":3.0,"Rest":2.6,"Fly":3.0,"Glide":2.4}
var world: Node3D
var cam: Camera3D
var ground: MeshInstance3D
var label: Label
var beast: Node3D
var pace := 0.0
var turn := 0.0
var spin := 0.0
var ok := true

func _initialize() -> void:
	call_deferred("run")

func load_glb(path: String) -> Node3D:
	var doc := GLTFDocument.new()
	var st := GLTFState.new()
	if doc.append_from_file(path,st) != OK: return null
	return doc.generate_scene(st)

func soften(n: Node) -> void:
	if n is MeshInstance3D:
		for i in n.mesh.get_surface_count():
			var c: BaseMaterial3D = n.mesh.surface_get_material(i).duplicate()
			c.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
			c.roughness = 1.0
			c.metallic_specular = 0.05
			n.set_surface_override_material(i,c)
	for c in n.get_children(): soften(c)

func stage() -> void:
	world = Node3D.new()
	root.add_child(world)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color("55626a")
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color("aab4bd")
	env.environment.ambient_light_energy = 0.75
	env.environment.fog_enabled = true
	env.environment.fog_light_color = Color("55626a")
	env.environment.fog_density = 0.035
	world.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42,38,0)
	sun.light_energy = 1.25
	sun.light_color = Color("fff1dc")
	sun.shadow_enabled = true
	world.add_child(sun)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var img := Image.create(128,128,false,Image.FORMAT_RGB8)
	var tones := [Color("242b20"),Color("2a3224"),Color("20271d"),Color("343826"),Color("302c22")]
	for y in 128:
		for x in 128: img.set_pixel(x,y,tones[rng.randi() % (5 if rng.randf() < 0.25 else 3)])
	ground = MeshInstance3D.new()
	ground.mesh = PlaneMesh.new()
	ground.mesh.size = Vector2(80,80)
	var m := StandardMaterial3D.new()
	m.albedo_texture = ImageTexture.create_from_image(img)
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	m.roughness = 1.0
	ground.material_override = m
	world.add_child(ground)
	cam = Camera3D.new()
	cam.fov = 34
	world.add_child(cam)
	cam.make_current()

func size_ground(h: float) -> void:
	var k := 80.0/(h*4.0)
	(ground.material_override as StandardMaterial3D).uv1_scale = Vector3(k,k,1)

func look(h: float, angle: float, high := 0.0) -> void:
	var a := deg_to_rad(angle)
	var mid := Vector3(0,h*(0.50+high),0)
	var d := h*(3.15 if h < 1.9 else 2.9)
	cam.position = mid + Vector3(sin(a)*d,h*0.45,cos(a)*d)
	cam.look_at(mid)

func clip(ap: AnimationPlayer, what: String) -> String:
	for a in ap.get_animation_list():
		if a == what or a == what+"-loop": return a
	push_error("missing clip "+what)
	ok = false
	return ""

func _process(delta: float) -> bool:
	if ground != null and pace > 0.0: ground.position.z = fmod(ground.position.z - pace*delta,1000.0)
	if ground != null and ground.position.z < -20.0:
		var s: float = 80.0/(ground.material_override as StandardMaterial3D).uv1_scale.x
		ground.position.z += s*floorf(20.0/s)
	if beast != null and OS.get_environment("STILLS") == "":
		turn += spin*delta
		var h: float = beast.get_meta("h")
		look(h,turn,beast.get_meta("high",0.0))
	return false

func run() -> void:
	stage()
	var dir := OS.get_environment("ANIMALS_DIR")
	var stills := OS.get_environment("STILLS")
	var only := OS.get_environment("ONLY").split(",",false)
	var layer := CanvasLayer.new()
	root.add_child(layer)
	label = Label.new()
	label.position = Vector2(36,650)
	label.add_theme_font_size_override("font_size",30)
	label.add_theme_constant_override("outline_size",8)
	label.add_theme_color_override("font_outline_color",Color.BLACK)
	layer.add_child(label)
	for id in (only if not only.is_empty() else PackedStringArray(SHOW.keys())):
		beast = load_glb(dir.path_join(id+".glb"))
		if beast == null: push_error("cannot load "+id); quit(1); return
		soften(beast)
		world.add_child(beast)
		var h: float = HEIGHT[id]
		beast.set_meta("h",h)
		size_ground(h)
		var ap: AnimationPlayer = beast.find_children("*","AnimationPlayer",true,false)[0]
		var sk: Skeleton3D = beast.find_children("*","Skeleton3D",true,false)[0]
		print("ANIMAL %s bones %d clips %s" % [id,sk.get_bone_count(),ap.get_animation_list()])
		turn = 62.0
		for what in SHOW[id]:
			var c := clip(ap,what)
			if c == "": continue
			if c.ends_with("-loop"): ap.get_animation(c).loop_mode = Animation.LOOP_LINEAR
			beast.set_meta("high",0.55 if what in ["Fly","Glide"] else 0.0)
			if stills != "":
				label.text = ""
				var n := 0
				for a in [90.0,45.0,0.0,180.0]:
					ap.play(c)
					ap.seek(ap.get_animation(c).length*(0.30 if c.ends_with("-loop") else 0.6),true)
					ap.pause()
					look(h,a,beast.get_meta("high"))
					await process_frame
					await RenderingServer.frame_post_draw
					root.get_texture().get_image().save_png(stills.path_join("%s_%s_%d.png" % [id,what,n]))
					n += 1
				continue
			label.text = "%s   %s" % [id.capitalize(),what.replace("Down"," down")]
			ap.play(c,0.0 if what in ["Fly","Glide"] or ap.current_animation == "" else 0.28)
			pace = 0.0
			if what in ["Walk","Prowl"]: pace = PACE[id][0]*(0.57 if what == "Prowl" else 1.0)
			if what in ["Run","Fly","Glide"]: pace = PACE[id][1]
			spin = 28.0 if what in ["Idle","Sit","Lie","Howl","Rest","Glide","Walk"] else 12.0
			await create_timer(LONG[what]).timeout
		beast.queue_free()
		beast = null
		await process_frame
	print("V88_OK" if ok else "V88_FAIL")
	quit(0 if ok else 1)
