extends Node3D
# Still Here v69 (Agge 2026-12-16): the title scene. Dusk, seen from above:
# the house you're about to leave, Dad's camper on the gravel outside, a lit
# window, the pines close around. The menu sits on the left. Built from plain
# boxes and cones far from the cabin; the main camera visits and comes back.

var h
var saved_xform: Transform3D
var saved_fov := 68.0
var hud_was := true
var cam_t := 0.0
# v69 (Agge): the real house and the real camper from the opening, not a
# stand-in. The house is built by house_phase (display only: no zombie, no
# items, no player) at its own origin.
const AT := Vector3(300,0,0)
var CAM_FROM := Vector3(20.0,13.0,-27.0)
var LOOK := Vector3(12.5,0.5,-3.0)
var house: Node = null

func setup(host) -> void:
	h = host
	h.world.add_child(self)
	build()
	saved_xform = h.camera.global_transform
	saved_fov = h.camera.fov
	if h.ui != null and h.ui.hud != null:
		hud_was = h.ui.hud.visible
		h.ui.hud.visible = false
	for n in [h.message, h.ui.sign if h.ui != null else null]:
		if n != null: n.visible = false
	h.sun.visible = false
	dusk()
	place_camera(0.0)

func place_camera(sway: float) -> void:
	h.camera.fov = 38.0
	h.camera.global_position = AT + CAM_FROM + Vector3(sway,0,0)
	h.camera.look_at(AT + LOOK)

func _process(delta: float) -> void:
	# A very slow drift, like someone watching from the trees.
	cam_t += delta
	place_camera(sin(cam_t*0.08)*0.6)

func leave() -> void:
	h.camera.global_transform = saved_xform
	h.camera.fov = saved_fov
	if h.ui != null and h.ui.hud != null: h.ui.hud.visible = hud_was
	for n in [h.message, h.ui.sign if h.ui != null else null]:
		if n != null: n.visible = true
	h.sun.visible = true
	restore_env()
	if house != null and is_instance_valid(house):
		if house.root != null: house.root.queue_free()
		house.queue_free()
	queue_free()

func build() -> void:
	var hp = preload("res://house_phase.gd").new()
	house = hp
	h.add_child(hp)
	hp.h = h
	hp.rng.seed = 7731
	hp.font = load("res://fonts/StillHereText.ttf")
	hp.tex = load("res://textures.gd")
	hp.view_tex = load("res://art/forrude.png") as Texture2D
	hp.root = Node3D.new()
	hp.root.name = "TitleHouse"
	hp.root.position = AT
	h.world.add_child(hp.root)
	hp.build_materials()
	hp.scare = preload("res://house_scare.gd").new()
	hp.scare.setup(hp)
	hp.build_house()
	hp.build_garage()
	hp.build_exterior()
	hp.build_surroundings()
	hp.build_yard_props()
	# The loading square is for the opening, not the title.
	for c in hp.root.get_children():
		if c is MeshInstance3D and c.material_override == hp.zone_material: c.visible = false
	# Dusk: one lit window, the camper's lamp through the open door.
	var moon := DirectionalLight3D.new()
	moon.rotation_degrees = Vector3(-38,150,0)
	moon.light_color = Color("8fa3c8")
	moon.light_energy = 0.5
	moon.shadow_enabled = true
	add_child(moon)


# ---------- v73 (Agge): dusk, rain and a light left on ----------
var env_saved := {}
var rain_sound: AudioStreamPlayer
const ENV_KEYS := ["background_color","ambient_light_color","ambient_light_energy","fog_enabled","fog_light_color","fog_density","tonemap_exposure"]

func dusk() -> void:
	var e: Environment = h.env.environment
	for k in ENV_KEYS: env_saved[k] = e.get(k)
	e.background_color = Color("1c2430")
	e.ambient_light_color = Color("5d6c88")
	e.ambient_light_energy = 0.30
	e.fog_enabled = true
	e.fog_light_color = Color("26303e")
	e.fog_density = 0.012
	# Cold sky light from the west, and warm light where people were.
	var sky := DirectionalLight3D.new()
	sky.rotation_degrees = Vector3(-24,-60,0)
	sky.light_color = Color("6f7fa6")
	sky.light_energy = 0.35
	add_child(sky)
	var warm := [[Vector3(6,2.1,-0.6),Color("ffc77a"),2.6,8.0],     # porch
		[Vector3(5.5,2.2,-7.9),Color("ffd38a"),1.0,4.5],            # camper door
		[Vector3(2.0,1.4,-1.2),Color("ffb860"),1.1,3.5]]            # spill from the lit room
	for w in warm:
		var l := OmniLight3D.new()
		l.position = AT + w[0]
		l.light_color = w[1]
		l.light_energy = w[2]
		l.omni_range = w[3]
		l.shadow_enabled = true
		add_child(l)
	# The living room is still lit; the other window is dark.
	var glow := MeshInstance3D.new()
	var gq := QuadMesh.new()
	gq.size = Vector2(1.18,0.98)
	glow.mesh = gq
	var gm := StandardMaterial3D.new()
	gm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	gm.albedo_color = Color("e7a85a")
	glow.material_override = gm
	glow.position = AT + Vector3(2.0,1.5,-0.105)
	glow.rotation_degrees.y = 180
	add_child(glow)
	# Rain across the yard.
	var rain := CPUParticles3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.03,0.7)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(0.72,0.8,0.9,0.28)
	m.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	q.material = m
	rain.mesh = q
	rain.amount = 1400
	rain.lifetime = 1.1
	rain.preprocess = 1.2
	rain.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	rain.emission_box_extents = Vector3(16,1,14)
	rain.position = AT + LOOK + Vector3(2,12,-4)
	rain.direction = Vector3(0.15,-1,0)
	rain.spread = 3
	rain.gravity = Vector3(0,-12,0)
	rain.initial_velocity_min = 8
	rain.initial_velocity_max = 11
	add_child(rain)
	var path := "res://sounds/rain.ogg"
	if ResourceLoader.exists(path):
		rain_sound = AudioStreamPlayer.new()
		rain_sound.stream = load(path)
		if rain_sound.stream is AudioStreamOggVorbis: rain_sound.stream.loop = true
		rain_sound.volume_db = -16.0
		rain_sound.bus = "Master"
		add_child(rain_sound)
		rain_sound.play()

func restore_env() -> void:
	var e: Environment = h.env.environment
	for k in env_saved: e.set(k,env_saved[k])
	if rain_sound != null: rain_sound.stop()
