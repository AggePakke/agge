extends SceneTree
# v88: everybody shows what they can do, for a film. Run with --write-movie.
# SHOW=people   all passengers, three at a time: a turn all the way round, a wave.
# SHOW=fire     all passengers round a fire, warming their hands.
# SHOW=undead   the fourteen, a few at a time: walk, reach, attack, fall.
# SHOW=chase    all fourteen running at you.
const PEOPLE := [["asha","Asha"],["mira","Mira"],["older_man","Earl"],["trucker","Dale"],["teen","Kenzie"],["mechanic","Casey"],
	["beanie_kid","Dewey"],["lenny","Lenny"],["billy","Billy"],["thin_man","Mortimer"],["leopard_lady","Crystal"],["grandma","Nana Pearl"],
	["bodybuilder","Brock"],["hunter","Hank"],["goth","Raven"],["biker","Tiny"],["nurse","Joyce"],["duck","Winnie"],
	["mask","Smiley"],["drowned","Marina"],["grin","Vince"]]
const UNDEAD := ["undertaker","parka","scrubs","tourist","student","attendant","fisherman","office","bluetop",
	"plaid","oldtimer","nightgown","varsity","roadcrew"]
var world: Node3D
var cam: Camera3D
var env: Environment
var sun: DirectionalLight3D
var layer: CanvasLayer

func _initialize() -> void:
	call_deferred("run")

func figure(path: String) -> Node3D:
	var doc := GLTFDocument.new()
	var st := GLTFState.new()
	if doc.append_from_file(ProjectSettings.globalize_path(path),st) != OK:
		push_error("cannot load "+path)
		quit(1)
		return null
	var f: Node3D = doc.generate_scene(st)
	for m in f.find_children("*","MeshInstance3D",true,false):
		for i in m.mesh.get_surface_count():
			var c: BaseMaterial3D = m.mesh.surface_get_material(i).duplicate()
			c.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
			c.roughness = 1.0
			c.metallic_specular = 0.05
			m.set_surface_override_material(i,c)
	world.add_child(f)
	return f

func play(f: Node3D, what: String, blend := 0.25, from := 0.0) -> void:
	var ap: AnimationPlayer = f.find_children("*","AnimationPlayer",true,false)[0]
	var c := what if ap.has_animation(what) else what+"-loop"
	if c.ends_with("-loop"): ap.get_animation(c).loop_mode = Animation.LOOP_LINEAR
	ap.play(c,blend)
	if from > 0.0: ap.seek(from,true)

func stage(sky: Color, soft: Color, amount: float, light: Color, strength: float, fog: float) -> void:
	world = Node3D.new()
	root.add_child(world)
	var we := WorldEnvironment.new()
	env = Environment.new()
	we.environment = env
	env.background_mode = Environment.BG_COLOR
	env.background_color = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = soft
	env.ambient_light_energy = amount
	env.fog_enabled = true
	env.fog_light_color = sky
	env.fog_density = fog
	world.add_child(we)
	sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-36,30,0)
	sun.light_energy = strength
	sun.light_color = light
	sun.shadow_enabled = true
	world.add_child(sun)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var img := Image.create(128,128,false,Image.FORMAT_RGB8)
	var tones := [Color("242b20"),Color("2a3224"),Color("20271d"),Color("343826"),Color("302c22")]
	for y in 128:
		for x in 128: img.set_pixel(x,y,tones[rng.randi() % (5 if rng.randf() < 0.25 else 3)])
	var ground := MeshInstance3D.new()
	ground.mesh = PlaneMesh.new()
	ground.mesh.size = Vector2(80,80)
	var m := StandardMaterial3D.new()
	m.albedo_texture = ImageTexture.create_from_image(img)
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	m.roughness = 1.0
	m.uv1_scale = Vector3(10,10,1)
	ground.material_override = m
	world.add_child(ground)
	cam = Camera3D.new()
	cam.fov = 34
	world.add_child(cam)
	cam.make_current()
	layer = CanvasLayer.new()
	root.add_child(layer)

func aim(from: Vector3, to: Vector3) -> void:
	cam.position = from
	cam.look_at(to)

func name_under(f: Node3D, text: String) -> void:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size",30)
	l.add_theme_constant_override("outline_size",8)
	l.add_theme_color_override("font_outline_color",Color.BLACK)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.size = Vector2(300,40)
	l.position = Vector2(cam.unproject_position(f.position).x-150,664)
	layer.add_child(l)

func secs(t: float) -> void:
	await create_timer(t).timeout

func run() -> void:
	match OS.get_environment("SHOW"):
		"people": await people()
		"fire": await fire()
		"undead": await undead()
		"chase": await chase()
	print("SHOW_OK")
	quit()

func people() -> void:
	stage(Color("55626a"),Color("aab4bd"),0.8,Color("fff1dc"),1.2,0.03)
	aim(Vector3(0,1.25,5.0),Vector3(0,0.98,0))
	for g in 7:
		var three := []
		for k in 3:
			var who: Array = PEOPLE[g*3+k]
			var f := figure("res://models/cast/%s.glb" % who[0])
			f.position.x = (k-1)*1.45
			play(f,"Idle",0.0,k*0.7)
			name_under(f,who[1])
			three.append(f)
		await secs(0.5)
		var t := create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		for f in three: t.tween_property(f,"rotation:y",TAU,3.2)
		await t.finished
		for f in three:
			play(f,"Wave")
			await secs(0.18)
		await secs(2.7)
		for f in three: f.queue_free()
		for l in layer.get_children(): l.queue_free()
		await process_frame

func fire() -> void:
	stage(Color("10161c"),Color("6f86a0"),0.35,Color("8fa8cc"),0.35,0.02)
	var glow := OmniLight3D.new()
	glow.light_color = Color("ff9a48")
	glow.omni_range = 9.0
	glow.position = Vector3(0,0.75,0.0)
	glow.shadow_enabled = true
	world.add_child(glow)
	for k in 3:
		var log := MeshInstance3D.new()
		log.mesh = CylinderMesh.new()
		log.mesh.top_radius = 0.06; log.mesh.bottom_radius = 0.07; log.mesh.height = 0.75; log.mesh.radial_segments = 6
		var bark := StandardMaterial3D.new()
		bark.albedo_color = Color("2c1c12")
		log.material_override = bark
		log.rotation = Vector3(PI/2.0,k*TAU/3.0+0.5,0)
		log.position = Vector3(0,0.05,0)
		log.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		world.add_child(log)
	var flames := []
	for k in 7:
		var fl := MeshInstance3D.new()
		fl.mesh = CylinderMesh.new()
		fl.mesh.top_radius = 0.0; fl.mesh.bottom_radius = 0.11; fl.mesh.height = 0.5; fl.mesh.radial_segments = 5
		var hot := StandardMaterial3D.new()
		hot.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		hot.albedo_color = [Color("ffcf6a"),Color("ff9a3c"),Color("e8622a")][k%3]
		fl.material_override = hot
		fl.position = Vector3(0.13*cos(k*2.4),0.32,0.13*sin(k*2.4))*(0.0 if k == 0 else 1.0)+Vector3(0,0.32 if k == 0 else 0.0,0)
		fl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		world.add_child(fl)
		flames.append(fl)
	for i in PEOPLE.size():
		var f := figure("res://models/cast/%s.glb" % PEOPLE[i][0])
		# Two rows, the open side towards the camera.
		var a := lerpf(-1.62,1.62,float(i)/(PEOPLE.size()-1))
		var r := 3.1 if i % 2 else 2.15
		f.position = Vector3(sin(a)*r,0,-cos(a)*r)
		f.rotation.y = atan2(-f.position.x,-f.position.z)
		play(f,"WarmHands",0.0,fmod(i*0.37,2.0))
	var time := 0.0
	while time < 11.0:
		await process_frame
		time += 1.0/24.0
		var a := lerpf(-0.24,0.24,time/11.0)
		aim(Vector3(sin(a)*5.6,1.9,cos(a)*5.6),Vector3(0,0.95,-0.8))
		glow.light_energy = 3.0+0.35*sin(time*11.0)+0.25*sin(time*17.3)
		for k in 7:
			flames[k].scale = Vector3(1,1.0+0.30*sin(time*(9.0+k)+k*1.7),1)

func undead() -> void:
	stage(Color("1a2329"),Color("8ba0b4"),0.55,Color("bcd0ea"),1.15,0.05)
	aim(Vector3(0,1.45,5.5),Vector3(0,1.02,0))
	var at := 0
	for count in [4,4,3,3]:
		var some := []
		for k in count:
			var f := figure("res://models/undead/%s.glb" % UNDEAD[at])
			at += 1
			f.position = Vector3((k-(count-1)/2.0)*(1.12 if count == 4 else 1.4),0,-2.35-0.4*(k%2))
			play(f,"Walk",0.0,k*0.55)
			some.append(f)
		var t := create_tween().set_parallel()
		for f in some: t.tween_property(f,"position:z",f.position.z+2.9,4.3)
		await t.finished
		for f in some:
			play(f,"Reach")
			await secs(0.12)
		await secs(1.5)
		for f in some:
			play(f,"Attack",0.15)
			await secs(0.10)
		await secs(1.25)
		for f in some:
			play(f,"Fall",0.12)
			await secs(0.14)
		await secs(1.35)
		for f in some: f.queue_free()
		await process_frame

func chase() -> void:
	stage(Color("0d1418"),Color("8ba0b4"),0.40,Color("bcd0ea"),0.9,0.075)
	aim(Vector3(0,1.35,4.6),Vector3(0,1.15,0))
	cam.fov = 48
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var t := create_tween().set_parallel()
	for i in UNDEAD.size():
		var f := figure("res://models/undead/%s.glb" % UNDEAD[i])
		var row := i / 5
		f.position = Vector3((i%5-2.0)*1.15+(0.55 if row%2 else 0.0)+rng.randf_range(-0.15,0.15),0,-5.0-row*1.5-rng.randf_range(0.0,0.9))
		play(f,"Chase",0.0,rng.randf()*1.2)
		t.tween_property(f,"position:z",f.position.z+9.5,3.8)
	await secs(3.6)
