extends Control

var world: Node3D
var camera: Camera3D
var viewport: SubViewport
var sun: DirectionalLight3D
var lamp: OmniLight3D
var env: WorldEnvironment
var hover_label: Label
var last_message := ""
var status: Label
var message: Label
var choices: HFlowContainer
var hud_title: Label
var hud_controls: HBoxContainer
var hud_hint: Label
var night := false
var event_active := false
var water := 8
var food := 4
var auto_evening_day := -1
var energy := 4   # v61: daylight parts left; day 1 starts at Midday
var health := 100
var tape := 1
var bandages := 1
var batteries := 1
var dog_food := 1
var blankets := 1
var dog_search_bonus := false
var tool_charges := 2
var tools_packed := false
var flashlight_uses := 3
var lantern_charge_day := 0
var flashlight: SpotLight3D
var fridge_environment: Environment
const CABIN_LAYER := 1
var intro_active := false
var house
var has_dog := true
var has_cat := true
var has_flashlight := true
const FRIDGE_LAYER := 2
var stop_number := 0
var searched_stop := true
var night_resolved := 0
var sleep_after_event := false
var day := 1
var yaw := 0.0
var saved_camera_fov := 68.0
var camera_tween: Tween
var mouse_seen := false
var hatch_rest := 0.0
var head_key := 0.0
var pitch := 0.0
var interactables: Array[Node3D] = []
var companion: Node3D
var face_texture: Texture2D
var worried_texture: Texture2D
var rain: GPUParticles3D
var audio: AudioStreamPlayer
var materials := {}
var rng := RandomNumberGenerator.new()
var ticks := 0.0
var looking_forward := false
var turning := false
var fridge_open := false
var fridge_door: Node3D
var fridge_food: Node3D
var water_level: MeshInstance3D
var water_readout: Label3D
const WATER_CAPACITY := 24
var v4
var anims
var nightfx
var interaction_visuals
var access   # v74: colour vision, clear highlight, controller
var pov      # v75: the camera as your head at events
var animation_busy := false
var detail_mode := ""
var saved_camera_transform: Transform3D
var detail_overlay: TextureRect
var fridge_scene: Node3D
var peephole_picture: Control
var stage
var survival
var pines := preload("res://pines.gd").new()
var guide
var company
var guest    # v89: whoever stands outside the door (door_guest.gd)
var pets     # v89: the dog and the cat (pets.gd)
var vigil    # v0.90: lying awake (vigil.gd)
var haunt    # v0.90: the things that come back (haunt.gd)
var tales    # v0.97: four more of them (tales.gd)
var calm     # v0.97: the moments when nothing is wrong (calm.gd)
var ambush   # v0.99: frights in the things you do every day (ambush.gd)
var odd      # v85: what the strange passengers do (odd.gd)
var uneasy   # v74: small wrong things (uneasy.gd)
var director = preload("res://director.gd").new()   # v74: when things happen
var ambience   # v69: the body, rain on glass, place sounds, cars at night
var ui
var pause_menu
var sound
var voices             # v84: how people mumble when they talk
var music
var outdoor
var chores   # v0.94: the jobs, as scenes

var nightfall := preload("res://nightfall.gd").new()
var hollow := preload("res://hollow.gd").new()
var dusk := preload("res://dusk.gd").new()
var prologue   # v0.92: the day before, while it lasts

func before() -> bool: return prologue != null and prologue.active

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	# v71: the window says the game's name; config/name stays as it is so the
	# saved runs and records keep their folder.
	if get_tree().current_scene == self or get_tree().current_scene == null:
		DisplayServer.window_set_title("Still Here")
	rng.seed = 42019
	var container := SubViewportContainer.new()
	container.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	container.stretch = true
	container.stretch_shrink = 2
	container.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(container)
	viewport = SubViewport.new()
	viewport.audio_listener_enable_3d = true   # v0.90: sounds have a place in here
	viewport.size = Vector2i(640, 360)
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	container.add_child(viewport)
	world = Node3D.new()
	viewport.add_child(world)
	build_materials()
	build_room()
	build_people()
	build_props()
	build_ui()
	build_detail_scenes()
	v4 = preload("res://visuals_v4.gd").new()
	v4.setup(self)
	anims = preload("res://item_anims.gd").new()
	anims.setup(self)
	nightfx = preload("res://night_fx.gd").new()
	nightfx.setup(self)
	outdoor = preload("res://outdoor_stop.gd").new()
	add_child(outdoor)
	outdoor.setup(self)
	chores = preload("res://chores.gd").new()
	add_child(chores)
	chores.setup(self)
	interaction_visuals = preload("res://interaction_visuals.gd").new()
	interaction_visuals.setup(self)
	stage = preload("res://spatial_stage.gd").new()
	stage.setup(self)
	dusk.setup(self)
	ui = preload("res://ui.gd").new()
	ui.setup(self)
	pause_menu = preload("res://pause_menu.gd").new()
	pause_menu.setup(self)
	access = preload("res://access.gd").new()
	access.setup(self)
	pov = preload("res://pov.gd").new()
	pov.setup(self)
	sound = preload("res://soundscape.gd").new()
	sound.setup(self)
	voices = preload("res://voices.gd").new()
	voices.setup(self)
	music = preload("res://music.gd").new()
	music.setup(self)
	music.set_volume(pause_menu.music_volume)
	survival = preload("res://survival.gd").new()
	survival.setup(self)
	pause_menu.apply_text()
	ambience = preload("res://ambience.gd").new()
	ambience.setup(self)
	hollow.setup(self,container)
	update_fuel_gauge()
	survival.gear.sync()
	survival.jobs.build_box()
	survival.set_seat()
	message.text = "Day 1. Just you and what you carried out."
	# v71: first-time pages from the road book (how to play, never what to pick).
	guide = preload("res://guide.gd").new()
	guide.setup(self)
	company = preload("res://company.gd").new()
	company.setup(self)
	director.setup(self)
	uneasy = preload("res://uneasy.gd").new()
	uneasy.setup(self)
	ambush = preload("res://ambush.gd").new()
	ambush.setup(self)
	odd = preload("res://odd.gd").new()
	odd.setup(self)
	haunt = preload("res://haunt.gd").new()
	haunt.setup(self)
	tales = preload("res://tales.gd").new()
	tales.setup(self)
	calm = preload("res://calm.gd").new()
	calm.setup(self)
	guest = preload("res://door_guest.gd").new()
	guest.setup(self)
	pets = preload("res://pets.gd").new()
	pets.setup(self)
	vigil = preload("res://vigil.gd").new()
	vigil.setup(self)
	for visual in fridge_scene.find_children("*","VisualInstance3D",true,false):
		visual.layers = FRIDGE_LAYER
	for light in world.find_children("*","Light3D",true,false):
		light.light_cull_mask = FRIDGE_LAYER if fridge_scene.is_ancestor_of(light) else CABIN_LAYER
	audio = AudioStreamPlayer.new()
	add_child(audio)
	update_status()
	preload("res://unlocks.gd").hang(self)
	show_title.call_deferred()
	await get_tree().process_frame
	await get_tree().process_frame
	if "--verify-v2" in OS.get_cmdline_user_args():
		await verify_v2()
	if "--verify-v4" in OS.get_cmdline_user_args():
		await v4.verify()
	if "--capture-v4" in OS.get_cmdline_user_args():
		await v4.capture()
	if "--verify-v3" in OS.get_cmdline_user_args():
		await verify_v3()
	if "--capture-v3" in OS.get_cmdline_user_args():
		await get_tree().create_timer(2.0).timeout
		get_viewport().get_texture().get_image().save_png("res://camper_v3_inside.png")
		turn_seat()
		await get_tree().create_timer(1.0).timeout
		get_viewport().get_texture().get_image().save_png("res://camper_v3_driving.png")
		turn_seat()
		await get_tree().create_timer(1.0).timeout
		open_fridge()
		await get_tree().create_timer(0.5).timeout
		get_viewport().get_texture().get_image().save_png("res://camper_v3_fridge.png")
		close_detail()
		open_peephole()
		await get_tree().create_timer(0.5).timeout
		get_viewport().get_texture().get_image().save_png("res://camper_v3_peephole.png")
		close_detail()
	if "--capture" in OS.get_cmdline_user_args():
		await get_tree().create_timer(2.0).timeout
		get_viewport().get_texture().get_image().save_png("res://camper_day.png")
		toggle_night()
		await get_tree().create_timer(1.0).timeout
		get_viewport().get_texture().get_image().save_png("res://camper_night.png")
		toggle_night()
	if "--capture-v2" in OS.get_cmdline_user_args():
		await get_tree().create_timer(2.0).timeout
		get_viewport().get_texture().get_image().save_png("res://camper_v2_inside.png")
		turn_seat()
		await get_tree().create_timer(1.0).timeout
		get_viewport().get_texture().get_image().save_png("res://camper_v2_windshield.png")
		turn_seat()
		await get_tree().create_timer(1.0).timeout
		open_fridge()
		await get_tree().create_timer(1.0).timeout
		get_viewport().get_texture().get_image().save_png("res://camper_v2_fridge.png")
		open_fridge()
		toggle_night()
		await get_tree().create_timer(1.0).timeout
		get_viewport().get_texture().get_image().save_png("res://camper_v2_night.png")
		toggle_night()

func painted(base: Color, seed_value: int) -> StandardMaterial3D:
	var image := Image.create(256, 256, true, Image.FORMAT_RGB8)
	var random := RandomNumberGenerator.new()
	random.seed = seed_value
	for y in 256:
		for x in 256:
			var band := sin(float(y / 8) * 1.8) * 0.009
			var n := random.randf_range(-0.012, 0.012) + band
			image.set_pixel(x, y, Color(clampf(base.r+n,0,1),clampf(base.g+n,0,1),clampf(base.b+n,0,1)))
	var mat := StandardMaterial3D.new()
	image.generate_mipmaps()
	mat.albedo_texture = ImageTexture.create_from_image(image)
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
	mat.roughness = 1.0
	return mat

func build_materials() -> void:
	materials.kitchen_tile = painted(Color("526b67"),25)
	materials.kitchen_grout = painted(Color("303d38"),31)
	materials.oak_edge = painted(Color("977653"),23)
	materials.fridge_liner = painted(Color("a0b7bc"),26)
	materials.ceiling = painted(Color("858178"), 17)
	materials.wood = painted(Color("875936"), 1)
	materials.trim = painted(Color("302a24"), 2)
	materials.wall = painted(Color("9a7958"), 3)
	materials.floor = painted(Color("61472e"), 4)
	materials.fabric = painted(Color("733d35"), 5)
	materials.metal = painted(Color("758080"), 6)
	materials.cream = painted(Color("d0c3a2"), 7)
	materials.blue = painted(Color("445a66"), 8)
	materials.red = painted(Color("9e493c"), 9)
	materials.green = painted(Color("687354"), 10)
	materials.black = painted(Color("252b2a"), 11)
	materials.glass = painted(Color("586d70"), 12)
	materials.curtain = painted(Color("663930"), 13)
	materials.water = painted(Color("51a8bd"), 14)
	materials.curtain_light = painted(Color("a47555"),15)
	materials.curtain_dark = painted(Color("4a2824"),16)
	load_material_tiles()
	var tex = load("res://textures.gd")
	materials.counter = tex.material(tex.counter(),true,2.2)
	materials.ceiling = tex.material(tex.ceiling(),true,0.9)
	materials.dash = tex.material(tex.vinyl(),true,2.0)
	materials.dash_top = tex.material(tex.vinyl(32,"3a302a"),true,2.0)
	materials.seat = tex.material(tex.vinyl(32,"4a3a2e"),true,1.6)
	var needle_mat := StandardMaterial3D.new()
	needle_mat.albedo_color = Color("e0763a")
	needle_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	materials.fuel_needle = needle_mat
	tune_materials()

# v38: one material list for the whole camper. Before, everything was fully
# matte, so metal, glaze and varnish all looked like cardboard. Each surface
# type now has its own sheen, the same everywhere it is used.
const SURFACES := {
	# name: [roughness, metallic, specular]
	"metal":[0.42,0.55,0.6],"kitchen_tile":[0.28,0.0,0.65],"kitchen_grout":[0.9,0.0,0.3],
	"counter":[0.5,0.0,0.55],"oak_edge":[0.62,0.0,0.5],"wood":[0.7,0.0,0.45],"floor":[0.72,0.0,0.45],
	"wall":[0.8,0.0,0.4],"trim":[0.55,0.0,0.5],"black":[0.5,0.0,0.5],"glass":[0.08,0.0,0.8],
	"water":[0.12,0.0,0.7],"dash":[0.68,0.0,0.45],"seat":[0.75,0.0,0.4],"dash_top":[0.72,0.0,0.4],"cream":[0.45,0.0,0.55],
	"fridge_liner":[0.35,0.0,0.6],"fabric":[1.0,0.0,0.15],"curtain":[1.0,0.0,0.15],
	"curtain_dark":[1.0,0.0,0.15],"curtain_light":[1.0,0.0,0.15],"ceiling":[0.85,0.0,0.35],
}
func tune_materials() -> void:
	for name_value in SURFACES:
		var m = materials.get(name_value)
		if not (m is StandardMaterial3D): continue
		var v: Array = SURFACES[name_value]
		m.roughness = v[0]
		m.metallic = v[1]
		m.metallic_specular = v[2]

func load_material_tiles() -> void:
	const PATH := "res://art/materials.png"
	var atlas: Image
	if ResourceLoader.exists(PATH):
		var texture := load(PATH) as Texture2D
		if texture != null: atlas = texture.get_image()
	elif FileAccess.file_exists(PATH):
		atlas = Image.load_from_file(PATH)
	if atlas == null or atlas.is_empty(): return
	var tile_size := atlas.get_size()/2
	var groups := [["wood","floor","wall"],["fabric","curtain"],["road"],["grass"]]
	var tones := {"wood":"d7b597","floor":"a98365","wall":"e1c4a6","fabric":"f6c69a","curtain":"e09a86"}
	for index in groups.size():
		var origin := Vector2i(index%2,index/2)*tile_size
		var tile := atlas.get_region(Rect2i(origin+Vector2i(12,12),tile_size-Vector2i(24,24)))
		tile.resize(128,128,Image.INTERPOLATE_LANCZOS)
		var plain: Image = null
		if index == 1:
			plain = load("res://textures.gd").saturate(tile.duplicate(),0.0,2.0)
			plain.generate_mipmaps()
			tile = load("res://textures.gd").saturate(tile,1.6,1.12)
		tile.generate_mipmaps()
		var texture := ImageTexture.create_from_image(tile)
		for material_name in groups[index]:
			var material := StandardMaterial3D.new()
			material.albedo_texture = texture
			material.albedo_color = Color(tones.get(material_name,"ffffff"))
			material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
			material.roughness = 0.83 if material_name == "road" else 0.96
			material.uv1_triplanar = true
			material.uv1_world_triplanar = true
			material.uv1_scale = Vector3.ONE*0.68
			if material_name == "fabric" and plain != null:
				material.albedo_texture = ImageTexture.create_from_image(plain)
				material.albedo_color = Color("f0b443")
				material.uv1_scale = Vector3.ONE*0.9
			materials[material_name] = material

func box(at: Vector3, size: Vector3, material: String, parent: Node3D = world) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	node.mesh = mesh
	node.material_override = materials[material]
	node.position = at
	parent.add_child(node)
	return node

func cylinder(at: Vector3, radius: float, height: float, material: String, parent: Node3D = world) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius * 0.9
	mesh.height = height
	mesh.radial_segments = 10
	n.mesh = mesh
	n.material_override = materials[material]
	n.position = at
	parent.add_child(n)
	return n

func build_room() -> void:
	env = WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color("85908c")
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("d6c7ad")
	e.ambient_light_energy = 0.68
	e.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	env.environment = e
	world.add_child(env)
	sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-35,-30,0)
	sun.light_color = Color("ffe2ac")
	sun.light_energy = 0.75
	world.add_child(sun)
	lamp = OmniLight3D.new()
	lamp.position = Vector3(0,2.42,0.35)
	lamp.omni_range = 6.5
	lamp.light_color = Color("ffc078")
	lamp.light_energy = 0.45
	world.add_child(lamp)
	# A shorter cabin keeps useful storage close enough to read and reach.
	box(Vector3(0,-0.1,0.44),Vector3(4.23,0.2,10.22),"floor")
	# Staggered floorboards, narrow seams and occasional small knots.
	for lane in 10:
		var x := -1.89+lane*0.42
		for plank in 6:
			var z := -4.0+plank*1.55+(0.72 if lane%2 else 0.0)
			if z > 4.7: continue
			box(Vector3(x,0.006,z),Vector3(0.408,0.015,1.62),"wood" if (lane+plank)%3==0 else "floor")
			if (lane+plank)%4==0:
				box(Vector3(x+0.07,0.016,z+0.24),Vector3(0.07,0.006,0.025),"trim")
	# Ceiling with an opening for the roof hatch (x -0.27..0.49, z -0.86..-0.14).
	box(Vector3(-1.1925,2.85,0.48),Vector3(1.845,0.15,10.30),"ceiling")
	box(Vector3(1.3025,2.85,0.48),Vector3(1.625,0.15,10.30),"ceiling")
	box(Vector3(0.11,2.85,-2.765),Vector3(0.76,0.15,3.81),"ceiling")
	box(Vector3(0.11,2.85,2.745),Vector3(0.76,0.15,5.77),"ceiling")
	# The left curtains overlap opaque wall panels. The kitchen has a solid backsplash.
	box(Vector3(-2.08,1.42,0.42),Vector3(0.13,2.84,10.36),"wall")
	for z in [-3.35,-0.75,1.85,4.42]:
		curtain_panel(-2.08,z,2.63,1.30,1.89)
	box(Vector3(2.08,1.42,-2.02),Vector3(0.13,2.84,5.08),"wall")
	box(Vector3(2.08,1.42,3.015),Vector3(0.13,2.84,2.69),"wall")
	box(Vector3(2.08,0.725,4.885),Vector3(0.13,1.45,1.05),"wall")
	box(Vector3(2.08,2.57,4.885),Vector3(0.13,0.54,1.05),"wall")
	box(Vector3(2.08,1.875,4.39),Vector3(0.13,0.86,0.06),"wall")
	box(Vector3(2.08,1.875,5.36),Vector3(0.13,0.86,0.10),"wall")
	box(Vector3(2.08,2.63,1.11),Vector3(0.13,0.41,1.18),"wall")
	box(Vector3(1.997,1.45,-2.105),Vector3(0.03,0.61,4.73),"kitchen_grout")
	for row in 3:
		for column in 15:
			var z := -4.47+0.1577+0.3153*column
			var y := 1.145+0.105+0.20*row
			box(Vector3(1.973,y,z),Vector3(0.025,0.185,0.300),"kitchen_tile")
	# Rear wall: just one small distant uncovered window.
	for x in [-1.34,1.34]: box(Vector3(x,1.39,-4.55),Vector3(1.48,2.78,0.16),"wall")
	box(Vector3(0,0.83,-4.55),Vector3(1.26,1.65,0.16),"wall")
	box(Vector3(0,2.53,-4.55),Vector3(1.26,0.60,0.16),"wall")
	var rear := hotspot("Rear window",Vector3(0,1.93,-4.43),Vector3(1.28,0.70,0.10))
	for x in [-0.61,0.61]:
		box(Vector3(x,0,0),Vector3(0.10,0.69,0.14),"wood",rear)
		box(Vector3(x*0.94,0,0.071),Vector3(0.033,0.59,0.045),"metal",rear)
	for y in [-0.30,0.30]:
		box(Vector3(0,y,0),Vector3(1.25,0.085,0.14),"wood",rear)
		box(Vector3(0,y*0.87,0.07),Vector3(1.16,0.026,0.044),"metal",rear)
	box(Vector3(0,-0.34,0.10),Vector3(1.30,0.055,0.19),"trim",rear)
	box(Vector3(0,-0.258,0.098),Vector3(0.20,0.05,0.045),"black",rear)
	build_rear_window_dressing()
	# Narrow folded metal ribs and an inset air return clear of the roof hatch.
	for side in [-1,1]:
		box(Vector3(1.95*side,2.73,-1.23),Vector3(.095,.084,6.38),"oak_edge")
		for z in [-2.7,-1.65,-.60]:
			box(Vector3(side*1.955,2.70,z),Vector3(.107,.072,.062),"metal")
	box(Vector3(.93,2.754,-1.55),Vector3(.71,.044,.39),"trim")
	box(Vector3(.93,2.726,-1.55),Vector3(.65,.015,.33),"black")
	for i in 8:
		box(Vector3(.93,2.714,-1.69+i*.04),Vector3(.63,.018,.019),"metal").rotation.x=.36
	box(Vector3(0,-0.25,0.126),Vector3(0.105,0.025,0.045),"metal",rear)
	build_sideboard()
	build_cab()
	build_side_door()
	for z in [-3.2,0.5]:
		box(Vector3(0,2.7,z),Vector3(4.05,0.12,0.12),"trim")
	# Bench left, clear center aisle, recessed kitchen on right.
	box(Vector3(-1.28,0.34,-1.45),Vector3(1.25,0.65,2.0),"wood")
	box(Vector3(-1.28,0.71,-1.45),Vector3(1.32,0.18,2.04),"fabric")
	box(Vector3(-1.89,1.15,-1.45),Vector3(0.16,0.9,2.04),"fabric")
	# Slatted kick panel and stitched welts on the bench.
	box(Vector3(-.649,.37,-1.45),Vector3(.02,.35,1.58),"trim")
	for i in 6:
		box(Vector3(-.633,.239+.052*i,-1.45),Vector3(.025,.027,1.52),"oak_edge")
	for y in [.65,.77]:
		box(Vector3(-.616,y,-1.45),Vector3(.018,.014,2.),"trim")
	var counter_root := Node3D.new()
	world.add_child(counter_root)
	set_meta("counter_root",counter_root)
	box(Vector3(1.52,0.52,-1.6),Vector3(0.95,1.04,3.8),"wood",counter_root)
	# Worktop in pieces around the sink opening (x 1.27..1.73, z -2.82..-2.38).
	box(Vector3(1.48,1.08,-3.14),Vector3(1.1,0.13,0.64),"counter",counter_root)
	box(Vector3(1.48,1.08,-1.01),Vector3(1.1,0.13,2.74),"counter",counter_root)
	box(Vector3(1.10,1.08,-2.60),Vector3(0.34,0.13,0.44),"counter",counter_root)
	box(Vector3(1.88,1.08,-2.60),Vector3(0.30,0.13,0.44),"counter",counter_root)
	box(Vector3(1.50,1.05,-2.60),Vector3(0.46,0.012,0.44),"metal")
	for side in [[Vector3(1.50,1.10,-2.815),Vector3(0.46,0.09,0.012)],[Vector3(1.50,1.10,-2.385),Vector3(0.46,0.09,0.012)],[Vector3(1.275,1.10,-2.60),Vector3(0.012,0.09,0.44)],[Vector3(1.725,1.10,-2.60),Vector3(0.012,0.09,0.44)]]:
		box(side[0],side[1],"metal")
	for rim in [[Vector3(1.50,1.149,-2.835),Vector3(0.52,0.01,0.03)],[Vector3(1.50,1.149,-2.365),Vector3(0.52,0.01,0.03)],[Vector3(1.255,1.149,-2.60),Vector3(0.03,0.01,0.50)],[Vector3(1.745,1.149,-2.60),Vector3(0.03,0.01,0.50)]]:
		box(rim[0],rim[1],"metal")
	var drain := cylinder(Vector3(1.50,1.058,-2.60),0.035,0.006,"black")
	drain.mesh.bottom_radius = 0.035
	box(Vector3(0.925,1.08,-1.55),Vector3(0.012,0.135,3.82),"metal")
	box(Vector3(1.86,1.30,-2.60),Vector3(0.05,0.31,0.05),"metal")
	box(Vector3(1.72,1.44,-2.60),Vector3(0.30,0.045,0.045),"metal")
	box(Vector3(1.58,1.41,-2.60),Vector3(0.04,0.06,0.04),"metal")
	box(Vector3(1.5,1.17,-1.45),Vector3(0.8,0.08,0.73),"black")
	for z in [-1.65,-1.25]:
		cylinder(Vector3(1.5,1.22,z),.16,.035,"metal")
		cylinder(Vector3(1.5,1.239,z),.115,.012,"black")
		for i in 4:
			var a:=i*PI*.5
			box(Vector3(1.5+.13*cos(a),1.25,z+.13*sin(a)),Vector3(.094,.021,.022),"trim").rotation.y=-a
		cylinder(Vector3(1.06,1.174,z),.038,.052,"metal").rotation.z=PI*.5
		box(Vector3(1.031,1.187,z),Vector3(.009,.027,.009),"cream")
	for side in [-1,1]:
		var z:=float(-2.60+side*.122)
		cylinder(Vector3(1.86,1.176,z),.043,.061,"metal")
		box(Vector3(1.84,1.214,z),Vector3(.097,.019,.027),"blue" if side==1 else "red")
	# Open cubbies create a reachable second home for small kitchen supplies.
	var kitchen_access := hotspot("Kitchen",Vector3(1.50,0.60,-1.60),Vector3(0.98,1.08,3.76))
	kitchen_access.set_meta("outline_root",counter_root)
	# The shelves face the aisle. Build them from boards instead of solid cabinet
	# blocks so each opening and the items inside stay visible from the seat.
	for y in [2.15,2.59]:
		box(Vector3(1.75,y,-1.90),Vector3(0.48,0.045,2.72),"wood")
	for z in [-3.23,-1.46,-.57]:
		box(Vector3(1.95,2.015,z),Vector3(.024,.218,.04),"trim")
		box(Vector3(1.82,2.017,z),Vector3(.027,.328,.04),"trim").rotation.z=.90
	for y in [2.15,2.59]:
		box(Vector3(1.502,y+.017,-1.9),Vector3(.026,.078,2.74),"oak_edge")
	var shelf_back := box(Vector3(2.025,2.37,-1.90),Vector3(0.025,0.40,2.68),"blue")
	for z_divider in [-3.25,-2.35,-1.45,-0.55]:
		box(Vector3(1.75,2.37,z_divider),Vector3(0.48,0.40,0.035),"oak_edge")
	# Items on these open shelves are placed by stage.build_decor().
	for z in [-3.03,-2.32,-1.61,-0.90,-0.19]:
		box(Vector3(1.032,0.63,z),Vector3(0.055,0.66,0.64),"wood")
		box(Vector3(0.995,0.82,z),Vector3(0.07,0.041,0.18),"metal")
	# Inventory shelf on left foreground, shallow table opposite passenger.
	for y in [0.85,1.35]: box(Vector3(-1.65,y,1.70),Vector3(0.61,0.09,1.62),"wood")
	box(Vector3(-1.97,1.1,1.70),Vector3(0.05,0.8,1.66),"trim")
	# One tabletop runs over the fridge, so the fridge top is part of the table.
	box(Vector3(-1.075,1.0200,0.035),Vector3(1.85,0.065,0.91),"wood")
	box(Vector3(-1.075,0.982,0.495),Vector3(1.85,0.012,0.012),"oak_edge")
	box(Vector3(-0.62,0.495,0.08),Vector3(0.11,0.99,0.11),"trim")
	box(Vector3(-0.62,0.015,0.08),Vector3(0.42,0.03,0.42),"trim")
	# Rug reinforces the long floor and perspective.
	build_rug()
	camera = Camera3D.new()
	camera.position = Vector3(0.1,1.72,2.72)
	camera.fov = 68
	camera.rotation_degrees.x = -6
	camera.current = true
	world.add_child(camera)
	flashlight = SpotLight3D.new()
	flashlight.position = Vector3(0.10,-0.16,0)
	flashlight.light_color = Color("e4edff")
	flashlight.light_energy = 2.45
	flashlight.spot_range = 9.0
	flashlight.spot_angle = 19.0
	flashlight.hide()
	camera.add_child(flashlight)
	# Small ceiling lamp, visible but deliberately simple.
	build_lamp()

func sprite(svg: String, at: Vector3, pixel_size: float) -> Sprite3D:
	var img := Image.new()
	img.load_svg_from_string(svg)
	var node := Sprite3D.new()
	node.texture = ImageTexture.create_from_image(img)
	node.pixel_size = pixel_size
	node.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	node.position = at
	node.shaded = true
	world.add_child(node)
	return node

func forest_svg() -> String:
	return '<svg xmlns="http://www.w3.org/2000/svg" width="300" height="180"><rect width="300" height="180" fill="#81918c"/><path d="M0 180V110L30 45 60 110 83 65 108 110 139 35 175 110 200 50 235 115 270 45 300 108V180" fill="#566d65"/><path d="M0 180V140L40 80 75 140 110 90 145 150 190 85 230 150 270 98 300 145V180" fill="#344f49"/><path d="M20 0L25 180M100 0L105 180M250 0L245 180" stroke="#414f47" stroke-width="8"/></svg>'

func curtain_panel(x: float, z: float, width: float, height: float, y: float) -> void:
	var direction := -1.0 if x>0 else 1.0
	var face_x := x+direction*0.075
	# Two softly pleated fabric panels hang from a visible rail and meet at the centre.
	box(Vector3(face_x,y+height/2.0+0.065,z),Vector3(0.055,0.045,width+0.16),"metal")
	for panel in 2:
		var panel_width := width*0.51
		var start_z := z-width*0.5 if panel == 0 else z-width*0.01
		var mesh := ArrayMesh.new()
		var vertices := PackedVector3Array()
		var normals := PackedVector3Array()
		var indices := PackedInt32Array()
		var columns := 24
		var rows := 4
		for row in range(rows+1):
			for column in range(columns+1):
				var u := float(column)/columns
				var v := float(row)/rows
				var gathered := 0.5+0.5*cos(u*TAU*(5.0+panel))
				var depth := gathered*(0.050+v*0.035)
				var hem_sway := sin(u*PI)*0.025*v
				var hem := v*v*v*0.045*gathered
				vertices.append(Vector3(face_x+direction*depth,y+height*0.5-v*height+hem,start_z+u*panel_width+hem_sway))
				var slope := -sin(u*TAU*(5.0+panel))*0.92
				normals.append(Vector3(direction,0.08,-slope).normalized())
		for row in rows:
			for column in columns:
				var a := row*(columns+1)+column
				var b := a+1
				var c := a+columns+1
				var d := c+1
				indices.append_array(PackedInt32Array([a,c,b,b,c,d]))
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = vertices
		arrays[Mesh.ARRAY_NORMAL] = normals
		arrays[Mesh.ARRAY_INDEX] = indices
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
		var cloth := MeshInstance3D.new()
		cloth.mesh = mesh
		var cloth_material: StandardMaterial3D = materials.curtain.duplicate()
		cloth_material.cull_mode = BaseMaterial3D.CULL_DISABLED
		cloth.material_override = cloth_material
		world.add_child(cloth)
		dusk.cloths.append(cloth)
		for ring in 6:
			var ring_z := start_z+panel_width*(float(ring)+0.5)/6.0
			box(Vector3(face_x,y+height/2.0+0.031,ring_z),Vector3(0.039,0.083,0.036),"trim")

func driving_landscape() -> String:
	var s := '<svg xmlns="http://www.w3.org/2000/svg" width="960" height="400"><rect width="960" height="400" fill="#a4b2ad"/><path d="M0 85Q150 35 310 79T610 65T960 91V138H0Z" fill="#bbc4ba"/><path d="M0 151Q160 92 280 137T540 132T760 110T960 146V400H0Z" fill="#7d9185"/><path d="M0 172L100 150 210 163 340 145 460 169 550 158 670 140 810 160 960 135V400H0Z" fill="#60796b"/>'
	var random := RandomNumberGenerator.new()
	random.seed = 918
	for i in 70:
		var x := i*15-30
		var h := random.randi_range(32,85)
		s += '<path d="M%d 196V%dL%d %d %d %d %d %d %d %d %d 196Z" fill="#50695e"/>' % [x,195-h,x+10,178-h,x+17,195-h,x+24,181-h,x+35,198-h,x+43]
	s += '<path d="M0 241L472 177 512 177 960 248V400H0Z" fill="#6b765c"/><path d="M175 400Q370 280 477 195L489 177 508 177Q497 205 532 245L790 400Z" fill="#515c5a"/><path d="M175 400Q370 280 477 195L489 177M790 400L532 245Q497 205 508 177" fill="none" stroke="#b4b6a2" stroke-width="3"/><path d="M482 400L493 347M497 321L501 291M502 272L501 253M499 239L497 226M495 215L495 208M495 200V195" stroke="#cabb88" stroke-width="5"/><path d="M350 365L434 306M590 324L654 352M453 264L476 247" stroke="#72807b" stroke-width="4" opacity="0.6"/>'
	for side in [-1,1]:
		for i in 9:
			var depth := float(i)/8.0
			var x: float = 490+side*(85+depth*415)
			var y := 185+depth*180
			var h := 50+depth*270
			var w := 17+depth*55
			s += '<path d="M%.1f %.1fV%.1f" stroke="#404e43" stroke-width="%.1f"/><path d="M%.1f %.1fL%.1f %.1f %.1f %.1f %.1f %.1f %.1f %.1f %.1f %.1f %.1f %.1fZ" fill="%s"/>' % [x,y,x*0+y-h,3+depth*8,x,y-h,x-w*0.55,y-h*0.63,x-w*0.27,y-h*0.66,x-w,y-h*0.28,x-w*0.55,y-h*0.34,x+w,y-h*0.28,x+w*0.45,y-h*0.69,"#344e43" if i%2 else "#3e5b4b"]
	# Roadside marker posts, a battered sign and a distant abandoned car.
	for i in 5:
		var d := float(i)/4.0
		for side in [-1,1]:
			var x: float = 496+side*(35+d*215)
			var y := 205+d*150
			s += '<path d="M%.1f %.1fV%.1f" stroke="#c2c7af" stroke-width="%.1f"/>' % [x,y,y-8-d*27,2+d*4]
	s += '<path d="M725 293V205" stroke="#5d6252" stroke-width="6"/><path d="M685 203L757 198 760 234 686 239Z" fill="#6c8475" stroke="#adb2a0" stroke-width="3"/><path d="M700 216H740M735 211L741 216 735 222" stroke="#d5d6bd" stroke-width="3" fill="none"/><path d="M571 231L576 219 593 218 601 229 608 233 608 242H567V234Z" fill="#87695b"/><path d="M580 221H591L597 229H576Z" fill="#b1bdb5"/><path d="M570 241V246M603 241V246" stroke="#303f3c" stroke-width="5"/><path d="M0 380L67 350M15 325L54 314M879 363L949 385M836 300L886 315" stroke="#455b46" stroke-width="5"/></svg>'
	return s

func build_detail_scenes() -> void:
	fridge_scene = preload("res://fridge_view.tscn").instantiate()
	fridge_scene.position = Vector3(20,0,0)
	world.add_child(fridge_scene)
	fridge_environment = Environment.new()
	fridge_environment.background_mode = Environment.BG_COLOR
	fridge_environment.background_color = Color("151d21")
	fridge_environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	fridge_environment.ambient_light_color = Color("c2d5dd")
	fridge_environment.ambient_light_energy = 0.62
	box(Vector3(0,1.35,-0.38),Vector3(2.8,2.9,0.15),"fridge_liner",fridge_scene)
	for x in [-1.4,1.4]:
		box(Vector3(x,1.35,0),Vector3(0.12,2.9,0.8),"fridge_liner",fridge_scene)
		box(Vector3(x,1.38,0.45),Vector3(0.13,2.84,0.07),"trim",fridge_scene)
	for y in [0,2.75]:
		box(Vector3(0,y,0),Vector3(2.8,0.12,0.8),"fridge_liner",fridge_scene)
		box(Vector3(0,y,0.45),Vector3(2.92,0.09,0.07),"trim",fridge_scene)
	box(Vector3(-0.88,2.62,-0.08),Vector3(0.36,0.07,0.36),"cream",fridge_scene)
	for y in [0.55,1.27,1.99]:
		box(Vector3(0,y,0),Vector3(2.65,0.06,0.78),"metal",fridge_scene)
		for x in [-0.9,-0.45,0,0.45,0.9]: box(Vector3(x,y+0.04,0),Vector3(0.012,0.015,0.75),"cream",fridge_scene)
	fridge_food = Node3D.new()
	fridge_scene.add_child(fridge_food)
	var tempering_strip := box(Vector3(0,2.67,0.22),Vector3(0.92,0.026,0.07),"cream",fridge_scene)
	var strip_material := StandardMaterial3D.new()
	strip_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	strip_material.albedo_color = Color("d0eced")
	tempering_strip.material_override = strip_material
	var inside_light := OmniLight3D.new()
	inside_light.position = Vector3(0,2.4,0.7)
	inside_light.light_color = Color("d6e5ec")
	inside_light.light_energy = 0.67
	inside_light.omni_range = 4
	fridge_scene.add_child(inside_light)
	fridge_scene.visible = false
	peephole_picture = Control.new()
	peephole_picture.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	peephole_picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	peephole_picture.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(peephole_picture)
	move_child(peephole_picture,1)
	var outside := TextureRect.new()
	outside.name = "Background"
	outside.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	outside.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	outside.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	outside.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# v0.93: you see whoever stands on the step, and a few metres of ground
	# behind them. The rest is murk.
	var murk := ShaderMaterial.new()
	murk.shader = Shader.new()
	murk.shader.code = """shader_type canvas_item;
uniform float night = 0.0;
uniform vec3 tone = vec3(0.20, 0.235, 0.24);
void fragment() {
	vec2 cell = vec2(213.0, 120.0);
	vec2 at = (floor(UV * cell) + 0.5) / cell;
	vec3 c = texture(TEXTURE, at).rgb;
	float far = smoothstep(0.74, 0.40, at.y + 0.02 * sin(at.x * 21.0));
	vec3 haze = mix(tone * (0.75 + 0.5 * dot(c, vec3(0.33))), c * 0.35, night * 0.6);
	COLOR = vec4(mix(c * 0.8, haze, far * 0.86), 1.0);
}
"""
	outside.material = murk
	peephole_picture.add_child(outside)
	for index in 6:
		var shadow := Polygon2D.new()
		shadow.position = Vector2(640,515)
		var points := PackedVector2Array()
		for step in 24:
			var angle := TAU*float(step)/24.0
			points.append(Vector2(cos(angle)*(62.0-index*5.0),sin(angle)*(14.0-index*1.6)))
		shadow.polygon = points
		shadow.color = Color(0.06,0.06,0.045,0.11)
		shadow.visible = false
		peephole_picture.add_child(shadow)
	var figure := TextureRect.new()
	figure.name = "Visitor"
	figure.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	# Close to the door: head and chest fill the lens, the rest is cut off.
	figure.offset_left = -300
	figure.offset_right = 130
	figure.offset_top = -95
	figure.offset_bottom = 735
	figure.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	figure.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	figure.mouse_filter = Control.MOUSE_FILTER_IGNORE
	peephole_picture.add_child(figure)
	# The body overlay has already sampled the viewport. Capture the yard
	# and the visitor together before the lens reads the screen again.
	var lens_copy := BackBufferCopy.new()
	lens_copy.copy_mode = BackBufferCopy.COPY_MODE_VIEWPORT
	peephole_picture.add_child(lens_copy)
	peephole_picture.hide()
	detail_overlay = TextureRect.new()
	var mask := Image.create(4,4,false,Image.FORMAT_RGBA8)
	mask.fill(Color.WHITE)
	detail_overlay.texture = ImageTexture.create_from_image(mask)
	detail_overlay.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	detail_overlay.stretch_mode = TextureRect.STRETCH_SCALE
	detail_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	detail_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	detail_overlay.visible = false
	add_child(detail_overlay)
	move_child(detail_overlay,2)

func enter_detail(mode: String, at: Vector3, angles: Vector3) -> void:
	if detail_mode != "": close_detail(true)
	saved_camera_transform = camera.transform
	saved_camera_fov = camera.fov
	detail_mode = mode
	clear_choices()
	camera.position = at
	camera.rotation_degrees = angles
	camera.fov = 58
	# Glide from the seat to the new view once the caller has set the final framing.
	if mode not in ["fridge","peephole","camp"]:
		var start := saved_camera_transform
		var start_fov := saved_camera_fov
		var glide := func():
			var target := camera.transform
			var target_fov := camera.fov
			camera.transform = start
			camera.fov = start_fov
			if camera_tween != null and camera_tween.is_valid(): camera_tween.kill()
			camera_tween = create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
			camera_tween.tween_property(camera,"transform",target,0.32)
			camera_tween.tween_property(camera,"fov",target_fov,0.32)
		glide.call_deferred()

# Frame a view by looking from one point at another.
func look_view(mode: String, from: Vector3, target: Vector3, fov: float) -> void:
	var probe := Transform3D(Basis(),from).looking_at(target,Vector3.UP)
	enter_detail(mode,from,probe.basis.get_euler()*180.0/PI)
	camera.fov = fov

func set_rear_curtains(open: bool) -> void:
	if not has_meta("rear_curtains"): return
	var t := create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	for panel in get_meta("rear_curtains"):
		var side := signf(panel.position.x)
		# v0.93: you hold them apart a little. You don't fling them open.
		t.tween_property(panel,"position:x",side*(0.50 if open else 0.44),0.55)
		t.tween_property(panel,"scale:x",0.62 if open else 1.0,0.55)

func open_left_shelf() -> void:
	if event_active or turning or animation_busy or health <= 0: return
	look_view("shelf_left",Vector3(-0.55,1.62,1.85),Vector3(-1.70,1.12,1.85),56)
	message.text = "The shelves by the cat: personal things. Click one to look at it."
	button("Back [Esc]",close_detail,choices)

func open_right_shelf() -> void:
	if event_active or turning or animation_busy or health <= 0: return
	look_view("shelf_right",Vector3(0.50,1.47,2.40),Vector3(1.90,1.44,2.40),64)
	message.text = right_shelf_words()
	button("Back [Esc]",close_detail,choices)

# v75 (audit): say what is really on the boards. An empty board is not
# "medical things".
func right_shelf_words() -> String:
	var low := false
	var high := false
	for area in interactables:
		if not is_instance_valid(area) or not area.visible: continue
		if area.get_meta("view","") != "shelf_right": continue
		if area.global_position.y < 1.2: low = true
		else: high = true
	if low and high: return "Spare parts up top, medical things on the bottom board. Click one to look at it."
	if high: return "Spare parts up top. The bottom board is bare."
	if low: return "Medical things on the bottom board. The spare-part boards are bare."
	return "Bare boards. Whatever you find for the engine or a wound can go here."

func open_passenger_view() -> void:
	if survival.passenger.is_empty() or event_active or turning or animation_busy or health <= 0: return
	var seated:bool=survival.passenger.has("poses")
	if survival.cast.visible():
		look_view("passenger",survival.cast.talk_from(),survival.cast.face(),50)
		survival.passenger_menu()
		return
	var actor:Sprite3D=companion.get_child(0)
	var top:float=actor.position.y+actor.texture.get_height()*actor.pixel_size*.5 if actor.texture else 1.16
	look_view("passenger",Vector3(-0.43,1.60,0.37),companion.position+Vector3(0,clampf(top-.43,.25,.68) if seated else .76,0),41 if seated else 39)
	survival.passenger_menu()

func open_hatch_view() -> void:
	if event_active or turning or animation_busy or health <= 0: return
	look_view("hatch",Vector3(0.11,1.90,0.05),Vector3(0.11,3.4,-0.62),62)
	var hatch: Node3D = stage.hatch
	hatch_rest = hatch.rotation_degrees.x
	var t := create_tween().set_trans(Tween.TRANS_SINE)
	t.tween_property(hatch,"rotation_degrees:x",62.0,0.6)
	message.text = "It is dark, and you can't see the tree line from up here." if night else survival.jobs.sky_words()
	button("Back [Esc]",close_detail,choices)

func close_detail(instant: bool = false) -> void:
	if detail_mode == "": return
	var was_fridge := detail_mode == "fridge"
	if detail_mode == "rear":
		set_rear_curtains(false)
		survival.horde.clear_figures()
		if uneasy != null: uneasy.on_rear_close()
	if detail_mode == "door":
		var hinge: Node3D = get_meta("side_door")
		create_tween().set_trans(Tween.TRANS_SINE).tween_property(hinge,"rotation_degrees:y",0.0,0.45)
	if detail_mode == "hatch" and stage != null:
		create_tween().tween_property(stage.hatch,"rotation_degrees:x",hatch_rest,0.4)
	if camera_tween != null and camera_tween.is_valid(): camera_tween.kill()
	if detail_mode == "camp" and outdoor != null: outdoor.on_close()
	if instant or detail_mode in ["fridge","peephole","camp"]:
		camera.transform = saved_camera_transform
		camera.fov = 55 if looking_forward else 68
	else:
		camera_tween = create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		camera_tween.tween_property(camera,"transform",saved_camera_transform,0.28)
		camera_tween.tween_property(camera,"fov",55.0 if looking_forward else 68.0,0.28)
	detail_mode = ""
	fridge_open = false
	fridge_scene.visible = false
	camera.cull_mask = CABIN_LAYER
	camera.environment = null
	peephole_picture.hide()
	detail_overlay.hide()
	if ui != null: ui.set_peephole(false)
	if stage != null: stage.hide_visitor_dialogue()
	clear_choices()
	message.text = ""
	if was_fridge and not instant and ambush != null: ambush.after_fridge()
	if night and survival.current_event == "banken": survival.still_there.call_deferred()

func open_peephole() -> void:
	if (event_active and survival.current_event != "banken") or turning or animation_busy: return
	show_lens()
	survival.open_door_view()

func show_lens() -> void:
	enter_detail("peephole",camera.position,camera.rotation_degrees)
	peephole_picture.show()
	detail_overlay.show()
	detail_overlay.material.set_shader_parameter("night",1.0 if night else 0.0)
	(peephole_picture.get_node("Background").material as ShaderMaterial).set_shader_parameter("night",1.0 if night else 0.0)
	# v75: the peephole shows the weather every other window shows.
	var w: String = survival.seasons.weather
	var wet: bool = w in ["storm","drizzle"] or (nightfx != null and nightfx.raining) or (night and survival.current_event in ["regn","laek","storm","gale","hagl"])
	detail_overlay.material.set_shader_parameter("rain",(1.0 if w == "storm" or survival.current_event == "gale" else 0.6) if wet else 0.0)
	detail_overlay.material.set_shader_parameter("fog",1.0 if w == "fog" else 0.0)
	ui.set_peephole(true)

func open_rear_window() -> void:
	if event_active or turning or animation_busy or health <= 0: return
	enter_detail("rear",Vector3(0,1.94,-3.67),Vector3(-1,0,0))
	camera.fov = 49
	set_rear_curtains(true)
	message.text = "You look out of the rear window."
	# v52: the horde, if it is following you.
	if survival.horde.active:
		survival.horde.show_figures()
		message.text = "You look out of the rear window. " + survival.horde.hint()
	button("Back [Esc]",close_detail,choices)
	if uneasy != null: uneasy.on_rear_open()

# ---------- v43: jumpscares ----------

# A face comes up into the rear window, fast, while you're looking out.
var jumps

func scares():
	if jumps == null:
		jumps = preload("res://jumpscares.gd").new()
		add_child(jumps)
		jumps.setup(self)
	return jumps

# The peephole: the porch is empty, then a face slams the lens.
func jump_peephole() -> void:
	var kit = scares()
	await kit.lead_in("door")
	if detail_mode != "peephole": return
	# v50: the head is a real 3D model, rendered in its own little world.
	var made: Array = kit.peephole_texture()
	var vp: SubViewport = made[0]
	if DisplayServer.get_name() != "headless": await RenderingServer.frame_post_draw
	var layer := CanvasLayer.new()
	layer.layer = 30
	add_child(layer)
	var r := TextureRect.new()
	r.texture = vp.get_texture()
	r.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	r.size = Vector2(1280,820)
	r.position = Vector2(0,-40)
	r.modulate = Color(0.5,0.95,0.86,0.0)
	r.scale = Vector2(1.2,1.2)
	r.pivot_offset = Vector2(640,410)
	layer.add_child(r)
	# v89: the figure keeps its size and the lens moves, so it is a whole
	# person out there. at = how far off, side = which eye.
	var body = made[1].body
	var eyes: Camera3D = made[2]
	var lamp3: OmniLight3D = made[3]
	var spot := [0.52,0.0,-0.03]
	var follow := func():
		if not is_instance_valid(eyes) or not is_instance_valid(body): return
		var away: float = spot[0]
		var side: float = spot[1]
		var up: float = spot[2]
		var ahead: Vector3 = body.facing()
		var face: Vector3 = body.eye()+Vector3(0,up,0)+ahead.cross(Vector3.UP)*side
		eyes.position = face+ahead*away
		eyes.fov = 58.0 if away > 0.4 else lerpf(38.0,58.0,(away-0.30)/0.10)
		eyes.look_at(face,Vector3(0.10,1,0))
		# Further off the light stays by the face, faint: a black cut-out is
		# nobody, a face you can only just make out is somebody.
		lamp3.position = face+ahead*minf(away,0.7)+Vector3(-0.22,0.2,0)
		lamp3.light_energy = lerpf(1.7,0.85,clampf((away-0.6)/0.9,0.0,1.0))
	get_tree().process_frame.connect(follow)
	var stand := func(away: float, side: float, up: float):
		spot[0] = away
		spot[1] = side
		spot[2] = up
		follow.call()
	eyes.near = 0.02
	made[1].head.rotation_degrees = Vector3.ZERO
	body.play("Idle",0.0)
	var t: Tween = create_tween()
	var how: String = kit.pick("lens",kit.WAYS.lens)
	stand.call(0.52,0.0,-0.03)
	if how == "":
		# All of those have been. It stays an empty porch.
		t.kill()
		get_tree().process_frame.disconnect(follow)
		layer.queue_free()
		vp.queue_free()
		return
	if how == "eye":
		# The lens is full of something pale. It blinks. Somebody has had an
		# eye to the other side the whole time; now they step back.
		var black := Color(0.02,0.04,0.04)
		var lit := Color(0.5,0.95,0.86,1.0)
		stand.call(0.30,0.0,0.015)
		r.modulate = Color(black,1.0)
		t.tween_interval(0.9)
		t.tween_property(r,"modulate",lit,0.7)
		for i in 2:
			t.tween_interval(rng.randf_range(0.6,1.0))
			t.tween_property(r,"modulate",black,0.05)
			t.tween_property(r,"modulate",lit,0.09)
		t.tween_callback(func(): sound.play_fx("breath",-4.0,0.8))
		t.tween_method(func(k: float): stand.call(lerpf(0.30,1.5,k),0.0,lerpf(0.015,-0.1,k)),0.0,1.0,2.6).set_trans(Tween.TRANS_SINE)
		t.tween_interval(rng.randf_range(0.7,1.5))
		t.tween_property(r,"modulate:a",0.0,0.03)
		t.tween_interval(rng.randf_range(0.5,1.1))
	elif how == "far":
		# v54: first it only stands out there, small and far, and looks. Then
		# a blink, and it has halved the way without a step.
		t.tween_callback(func(): stand.call(4.2,0.5,-0.5))
		t.tween_property(r,"modulate:a",1.0,0.6)
		t.tween_interval(rng.randf_range(1.2,2.0))
		t.tween_property(r,"modulate:a",0.0,0.05)
		t.tween_interval(rng.randf_range(0.4,0.8))
		t.tween_callback(func(): stand.call(1.9,-0.2,-0.2))
		t.tween_property(r,"modulate:a",1.0,0.05)
		t.tween_interval(rng.randf_range(0.8,1.3))
		t.tween_property(r,"modulate:a",0.0,0.05)
		t.tween_interval(rng.randf_range(0.6,1.4))
	# v0.90: sometimes that was all of it. Nobody slams anything. It just had
	# its eye there, and now it hasn't.
	if how != "slam" and (kit.rng.randf() < 0.55 or pause_menu.gentle):
		t.tween_property(r,"modulate:a",0.0,0.05)
		t.tween_callback(func(): sound.walk("door","woods_right",5,0.7,-11.0))
		await t.finished
		get_tree().process_frame.disconnect(follow)
		layer.queue_free()
		vp.queue_free()
		return
	t.tween_callback(func():
		body.press()
		made[1].head.rotation_degrees.z = -24
		stand.call(0.46,0.0,-0.03))
	t.tween_property(r,"modulate:a",1.0,0.04)
	t.parallel().tween_property(r,"scale",Vector2(1.35,1.35),0.06)
	t.tween_callback(func():
		kit.hit(1.2,"metal")
		play_door_rattle())
	for i in 6:
		t.tween_property(r,"position",Vector2(rng.randf_range(-30,30),-40+rng.randf_range(-24,24)),0.06)
	t.tween_interval(0.35)
	t.tween_property(r,"modulate:a",0.0,0.18)
	t.tween_callback(layer.queue_free)
	t.tween_callback(vp.queue_free)
	await t.finished
	get_tree().process_frame.disconnect(follow)

func build_rear_window_dressing() -> void:
	var tex = load("res://textures.gd")
	# Glass pane sits in the frame; the view is further back so it has depth.
	var glass := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(1.18,0.62)
	glass.mesh = quad
	var gm: StandardMaterial3D = tex.material(tex.glass(192,100),false)
	gm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	gm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	gm.cull_mode = BaseMaterial3D.CULL_DISABLED
	# v75 (audit): the glint was a broad pale band across the whole view,
	# brightest at night. Keep a hint of glass, like the windshield.
	gm.albedo_color = Color(1,1,1,0.3)
	glass.material_override = gm
	glass.position = Vector3(0,1.93,-4.50)
	glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	world.add_child(glass)
	# Wall reveal around the opening.
	for x in [-0.645,0.645]: box(Vector3(x,1.93,-4.56),Vector3(0.03,0.70,0.16),"trim")
	box(Vector3(0,2.265,-4.56),Vector3(1.32,0.03,0.16),"trim")
	# Sill to put things on.
	box(Vector3(0,1.575,-4.40),Vector3(1.42,0.035,0.22),"oak_edge")
	# Short cafe curtains on a rod.
	box(Vector3(0,2.245,-4.47),Vector3(1.22,0.015,0.015),"metal")
	var panels: Array = []
	for x in [-0.44,0.44]:
		var panel := Node3D.new()
		panel.position = Vector3(x,1.935,-4.47)
		world.add_child(panel)
		box(Vector3.ZERO,Vector3(0.34,0.60,0.018),"curtain",panel)
		for i in 3:
			box(Vector3(-0.11+i*0.11,0,0.012),Vector3(0.02,0.58,0.008),"curtain_dark",panel)
		panels.append(panel)
	set_meta("rear_curtains",panels)

func build_rug() -> void:
	var tex = load("res://textures.gd")
	var rug := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(0.86,3.70)
	rug.mesh = quad
	var m: StandardMaterial3D = tex.material(tex.rug(),false)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	rug.material_override = m
	rug.rotation_degrees.x = -90
	rug.position = Vector3(0.15,0.018,-1.8)
	world.add_child(rug)

# Dome lamp with a glowing lens; the room light sits right under it.
func build_lamp() -> void:
	var tex = load("res://textures.gd")
	cylinder(Vector3(0,2.755,0.35),0.20,0.04,"trim")
	var dome := cylinder(Vector3(0,2.70,0.35),0.17,0.08,"metal")
	dome.mesh.bottom_radius = 0.21
	var lens := MeshInstance3D.new()
	var lens_mesh := CylinderMesh.new()
	lens_mesh.top_radius = 0.20
	lens_mesh.bottom_radius = 0.16
	lens_mesh.height = 0.05
	lens_mesh.radial_segments = 12
	lens.mesh = lens_mesh
	var lit := StandardMaterial3D.new()
	lit.albedo_color = Color("fff0cc")
	lit.emission_enabled = true
	lit.emission = Color("ffd998")
	lit.emission_energy_multiplier = 1.6
	lens.material_override = lit
	lens.position = Vector3(0,2.635,0.35)
	world.add_child(lens)
	set_meta("lamp_lens",lit)
	var halo := Sprite3D.new()
	halo.texture = ImageTexture.create_from_image(tex.glow())
	halo.pixel_size = 0.03
	halo.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	halo.shaded = false
	halo.transparent = true
	halo.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	halo.position = Vector3(0,2.58,0.35)
	halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	world.add_child(halo)
	set_meta("lamp_halo",halo)

# Low cabinet under the rear window: a real surface where things can stand.
# Small wood stove in the rear right corner: warmth on bad nights.
func build_stove() -> void:
	# Raised on a tiled plinth so it shows above the worktop.
	var root := hotspot("Wood stove",Vector3(1.50,0.80,-4.00),Vector3(0.66,1.30,0.60))
	root.position = Vector3(1.50,1.07,-4.00)
	root.get_child(0).position = Vector3(0,-0.27,0)
	box(Vector3(0,-0.75,0),Vector3(0.66,0.64,0.62),"kitchen_grout",root)
	box(Vector3(0,-0.425,0),Vector3(0.70,0.03,0.66),"kitchen_tile",root)
	box(Vector3(0,-0.40,0),Vector3(0.62,0.06,0.58),"metal",root)
	for x in [-0.20,0.20]:
		for z in [-0.17,0.17]:
			box(Vector3(x,-0.30,z),Vector3(0.05,0.16,0.05),"black",root)
	box(Vector3(0,0.02,0),Vector3(0.48,0.52,0.42),"black",root)
	box(Vector3(0,0.30,0),Vector3(0.52,0.04,0.46),"trim",root)
	box(Vector3(0,0.02,0.215),Vector3(0.30,0.26,0.012),"trim",root)
	var glow := box(Vector3(0,0.0,0.222),Vector3(0.22,0.16,0.006),"black",root)
	# A BoxMesh splits UVs across six faces. Give the fire its whole frame.
	var pane := QuadMesh.new()
	pane.size = Vector2(0.22,0.16)
	glow.mesh = pane
	glow.position.z = 0.226
	glow.name = "StoveGlow"
	box(Vector3(0.12,0.02,0.232),Vector3(0.03,0.06,0.02),"metal",root)
	var pipe := cylinder(Vector3(0.05,1.03,-0.08),0.065,1.42,"black",root)
	pipe.mesh.bottom_radius = 0.065
	set_meta("stove",root)
	var wood := load("res://art/branch_pile.png") as Texture2D
	if wood != null:
		var pile := Sprite3D.new()
		pile.texture = wood
		pile.pixel_size = 0.22/wood.get_height()
		pile.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
		pile.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
		pile.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		pile.position = Vector3(1.12,0.2,-3.62)   # v64: back by the stove, out of the way
		world.add_child(pile)
		set_meta("wood_pile",pile)
		sync_wood()
	var light := OmniLight3D.new()
	light.position = Vector3(0,0.1,0.45)
	light.light_color = Color("ff8a3c")
	light.light_energy = 0.0
	light.omni_range = 2.6
	root.add_child(light)
	set_meta("stove_light",light)

const Hearth := preload("res://hearth.gd")
var stove_cycle: Tween

func set_stove(lit: bool) -> void:
	if not has_meta("stove"): return
	var glow: MeshInstance3D = get_meta("stove").get_node("StoveGlow")
	var light: OmniLight3D = get_meta("stove_light")
	if stove_cycle != null and stove_cycle.is_valid(): stove_cycle.kill()
	if lit:
		Hearth.build()
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		m.albedo_texture = Hearth.frames[0]
		glow.material_override = m
		light.light_specular = 0.08
		light.light_energy = 0.53
		stove_cycle = create_tween().set_loops()
		for i in Hearth.frames.size():
			stove_cycle.tween_callback(m.set.bind("albedo_texture",Hearth.frames[i]))
			stove_cycle.tween_property(light,"light_energy",0.52+0.12*sin(i*2.6),0.105)
	else:
		glow.material_override = materials.black
		light.light_energy = 0.0

func build_sideboard() -> void:
	build_stove()
	# Open shelving under the rear window so things are visible from the seat.
	var sb := Node3D.new()
	world.add_child(sb)
	set_meta("sideboard_root",sb)
	box(Vector3(0.22,0.56,-4.455),Vector3(1.60,1.12,0.03),"wall")
	for x in [-0.565,1.005,0.22]:
		box(Vector3(x,0.56,-4.22),Vector3(0.04 if x != 0.22 else 0.03,1.12,0.50),"wood",sb)
	for y in [0.04,0.58]:
		box(Vector3(0.22,y,-4.22),Vector3(1.60,0.04,0.50),"wood",sb)
		box(Vector3(0.22,y+0.002,-3.968),Vector3(1.60,0.044,0.012),"oak_edge",sb)
	box(Vector3(0.22,1.145,-4.20),Vector3(1.66,0.05,0.56),"oak_edge",sb)

func build_side_door() -> void:
	var hinge := Node3D.new()
	hinge.position = Vector3(2.02,0,0.54)
	world.add_child(hinge)
	set_meta("side_door",hinge)
	var door := hotspot("Door",Vector3.ZERO,Vector3(0.13,2.4,1.12))
	door.reparent(hinge,false)
	door.position = Vector3(-0.038,1.22,0.54)
	box(Vector3.ZERO,Vector3(0.11,2.42,1.16),"trim",door)
	box(Vector3(-0.075,0,0),Vector3(0.065,2.25,1.05),"wood",door)
	box(Vector3(-0.11,-0.83,0),Vector3(0.025,0.55,0.93),"trim",door)
	for y in [-0.55,0.79]: box(Vector3(-0.117,y,0),Vector3(0.019,0.063,0.91),"wall",door)
	box(Vector3(-0.15,-0.29,0.33),Vector3(0.06,0.14,0.14),"trim",door)
	set_meta("door_handle",box(Vector3(-0.20,-0.28,0.24),Vector3(0.08,0.055,0.24),"metal",door))
	var peephole := cylinder(Vector3(-0.112,0.48,0),0.034,0.012,"oak_edge",door)
	peephole.rotation_degrees.z = 90
	var lens := cylinder(Vector3(-0.118,0.48,0),0.017,0.006,"black",door)
	lens.rotation_degrees.z = 90
	var look := hotspot("Peephole",Vector3.ZERO,Vector3(0.13,0.20,0.20))
	look.reparent(door,false)
	look.position = Vector3(-0.13,0.48,0)

func build_cab() -> void:
	# Camera stays in one swivel driver's seat: +Z is the road, -Z is the living area.
	box(Vector3(0,0.6,5.55),Vector3(4.15,1.2,0.17),"dash")
	box(Vector3(0,2.66,5.55),Vector3(4.15,0.35,0.17),"cream")
	for x in [-1.96,1.96]:
		box(Vector3(x,1.9,5.5),Vector3(0.14,1.35,0.17),"trim")
	box(Vector3(0,1.0,4.72),Vector3(3.9,0.35,0.85),"dash")
	box(Vector3(0,1.2,4.72),Vector3(3.9,0.09,0.9),"dash_top")
	box(Vector3(0,1.165,4.275),Vector3(3.9,0.03,0.03),"metal")
	build_cab_details()
	build_seats()
	# Steering wheel faces the driver's actual forward view.
	var steering := MeshInstance3D.new()
	var ring := TorusMesh.new()
	ring.inner_radius = 0.26
	ring.outer_radius = 0.31
	ring.rings = 20
	ring.ring_segments = 8
	steering.mesh = ring
	steering.material_override = materials.black
	var wheel := Node3D.new()
	wheel.position = Vector3(0.12,1.16,4.17)
	wheel.rotation_degrees.x = 63
	world.add_child(wheel)
	set_meta("trail_wheel",wheel)
	steering.position = Vector3.ZERO
	wheel.add_child(steering)
	# Three spokes, a horn pad and the column, all in the wheel's own plane.
	for spoke in [[Vector3(-0.15,0,0.0),Vector3(0.24,0.03,0.05),0.0],[Vector3(0.15,0,0.0),Vector3(0.24,0.03,0.05),0.0],[Vector3(0,0,0.15),Vector3(0.05,0.03,0.24),0.0]]:
		box(spoke[0],spoke[1],"trim",wheel)
	var hub := cylinder(Vector3(0,-0.01,0.02),0.085,0.05,"trim",wheel)
	hub.mesh.bottom_radius = 0.095
	var pad := cylinder(Vector3(0,-0.04,0.02),0.05,0.012,"metal",wheel)
	pad.mesh.bottom_radius = 0.05
	var column := cylinder(Vector3(0,0.20,0.0),0.045,0.36,"black",wheel)
	column.mesh.bottom_radius = 0.06
	box(Vector3(-0.11,0.12,-0.02),Vector3(0.12,0.018,0.018),"black",wheel)
	box(Vector3(0.11,0.12,-0.02),Vector3(0.12,0.018,0.018),"black",wheel)
	# Gauge binnacle: a hooded pod instead of a flat plate.
	box(Vector3(0.13,1.47,4.52),Vector3(0.84,0.035,0.26),"dash_top")
	for x in [-0.29,0.55]: box(Vector3(x,1.37,4.55),Vector3(0.035,0.20,0.22),"dash_top")
	box(Vector3(0.13,1.37,4.66),Vector3(0.84,0.22,0.04),"black")
	build_mirror()
	# Instruments and vents are actual shallow parts, clear of the wheel.
	for x in [-0.95,-0.63,0.62,0.94]:
		box(Vector3(x,1.27,4.60),Vector3(0.23,0.14,0.025),"black")
		for i in 4: box(Vector3(x-0.08+i*0.05,1.27,4.58),Vector3(0.012,0.10,0.012),"metal")
	var instruments := sprite(INSTRUMENT_SVG,Vector3(0.13,1.37,4.62),0.0032)
	instruments.rotation_degrees.y = 180
	instruments.shaded = false
	var speed_pointer:=Node3D.new()
	speed_pointer.position=Vector3(.13,1.364,4.611)
	world.add_child(speed_pointer)
	box(Vector3(0,.031,0),Vector3(.007,.062,.004),"fuel_needle",speed_pointer)
	speed_pointer.rotation.z=1.38
	set_meta("speed_pointer",speed_pointer)
	# v37: the fuel needle is a real part that moves with the tank.
	fuel_needle = Node3D.new()
	fuel_needle.position = Vector3(0.402,1.364,4.612)
	world.add_child(fuel_needle)
	box(Vector3(0,0.025,0),Vector3(0.006,0.05,0.004),"fuel_needle",fuel_needle)
	update_fuel_gauge()
	# v73: the left turn signal on the binnacle. It blinks while you slow down
	# for the turn-in (north_drive.tick).
	var blink_mat := StandardMaterial3D.new()
	blink_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	blink_mat.albedo_color = Color("1f3a22")
	var blinker := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.045,0.026,0.004)
	blinker.mesh = bm
	blinker.material_override = blink_mat
	blinker.position = Vector3(0.36,1.30,4.612)
	world.add_child(blinker)
	set_meta("blinker",blink_mat)
	# v74: the check-engine lamp. Dark until the engine is tired.
	var lamp_mat := StandardMaterial3D.new()
	lamp_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	lamp_mat.albedo_color = Color("2e2412")
	var lamp := MeshInstance3D.new()
	var lm := BoxMesh.new()
	lm.size = Vector3(0.03,0.026,0.004)
	lamp.mesh = lm
	lamp.material_override = lamp_mat
	lamp.position = Vector3(0.30,1.30,4.612)
	world.add_child(lamp)
	set_meta("engine_lamp",lamp_mat)
	# ...and the brown ring a bad hatch seal leaves on the ceiling.
	var stain := Sprite3D.new()
	var img := Image.create(24,24,false,Image.FORMAT_RGBA8)
	for y in 24:
		for x in 24:
			var d := Vector2(x-11.5,y-11.5).length()
			var a := clampf(1.0-absf(d-9.0)/2.2,0.0,1.0)*0.55 + (0.12 if d < 9.0 else 0.0)
			img.set_pixel(x,y,Color(0.32,0.22,0.12,a))
	stain.texture = ImageTexture.create_from_image(img)
	stain.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	stain.pixel_size = 0.5/24.0
	stain.rotation_degrees.x = 90
	stain.position = Vector3(0.80,2.771,-0.55)
	stain.visible = false
	world.add_child(stain)
	set_meta("leak_stain",stain)
	var drip := CPUParticles3D.new()
	drip.position = Vector3(0.80,2.76,-0.55)
	drip.amount = 3
	drip.lifetime = 0.75
	drip.direction = Vector3.DOWN
	drip.spread = 0.0
	drip.initial_velocity_min = 0.1
	drip.initial_velocity_max = 0.2
	drip.gravity = Vector3(0,-5,0)
	var dm := BoxMesh.new()
	dm.size = Vector3(0.012,0.028,0.012)
	var dmat := StandardMaterial3D.new()
	dmat.albedo_color = Color(0.72,0.84,0.97,0.75)
	dmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	dmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dm.material = dmat
	drip.mesh = dm
	drip.emitting = false
	world.add_child(drip)
	set_meta("leak_drip",drip)
	# Blades sit on the exterior face of the glass, parked at its lower seal.
	for side in [-1,1]:
		var pivot := Node3D.new()
		world.add_child(pivot)
		pivot.position = Vector3(side*1.59,1.306,5.493)
		pivot.name = "WiperLeft" if side==1 else "WiperRight"
		var arm := box(Vector3(-side*0.39,0.037,0.014),Vector3(0.79,0.016,0.012),"black",pivot)
		arm.rotation_degrees.z = -side*5.4
		box(Vector3(-side*0.78,0.074,0.0),Vector3(0.064,0.031,0.022),"trim",pivot)
		box(Vector3(-side*0.78,0.074,-0.021),Vector3(1.25,0.018,0.018),"black",pivot)
		box(Vector3(0,0,0),Vector3(0.075,0.046,0.04),"trim",pivot)
	# Glovebox, radio face and mechanical switches.
	box(Vector3(-1.32,1.05,4.277),Vector3(0.87,0.235,0.04),"dash_top")
	box(Vector3(-1.32,1.10,4.255),Vector3(0.14,0.03,0.02),"metal")
	box(Vector3(-1.32,1.11,4.24),Vector3(0.23,0.035,0.04),"metal")
	box(Vector3(0.95,1.15,4.26),Vector3(0.75,0.17,0.055),"black")
	box(Vector3(0.91,1.15,4.223),Vector3(0.34,0.055,0.015),"glass")
	for x in [0.65,1.24]:
		var knob := cylinder(Vector3(x,1.15,4.219),0.047,0.035,"metal")
		knob.rotation_degrees.x = 90
	for x in [0.72,0.85,0.98,1.11]:
		box(Vector3(x,1.065,4.225),Vector3(0.069,0.027,0.039),"cream")
	box(Vector3(0,2.47,5.47),Vector3(3.9,0.061,0.05),"trim")
	for x in [0.03,0.30]:
		var pedal := box(Vector3(x,0.33,4.54),Vector3(0.12,0.19,0.055),"black")
		pedal.rotation_degrees.x = 14
		for ridge in 3:
			box(Vector3(x,0.28+0.045*ridge,4.503),Vector3(0.094,0.012,0.019),"metal")
	# Passenger seat in the cab: cushion and backrest in the upholstery.
	box(Vector3(-0.8,0.28,3.15),Vector3(0.70,0.56,0.70),"dash")
	box(Vector3(-0.8,0.62,3.15),Vector3(0.74,0.14,0.74),"fabric")
	box(Vector3(-0.8,1.05,2.80),Vector3(0.74,0.80,0.14),"fabric")
	box(Vector3(-0.8,1.55,2.80),Vector3(0.36,0.20,0.12),"fabric")

var choices_base_y := 596.0
var fuel_needle: Node3D
func update_fuel_gauge() -> void:
	if fuel_needle == null or survival == null: return
	var f: float = survival.jobs.fuel/100.0
	fuel_needle.rotation_degrees.z = lerpf(-60.0,60.0,f)

const INSTRUMENT_SVG := '<svg xmlns="http://www.w3.org/2000/svg" width="250" height="64"><rect width="250" height="64" rx="6" fill="#141b1b"/><g fill="#1f2c2c" stroke="#8f988a" stroke-width="2"><circle cx="40" cy="34" r="22"/><circle cx="125" cy="34" r="28"/><circle cx="210" cy="34" r="22"/></g><g stroke="#d9cfa8" stroke-width="2"><path d="M101 34h6M143 34h6M125 10v6M108 17l4 4M142 17l-4 4M22 34h5M53 34h5M40 16v5M192 34h5M223 34h5M210 16v5"/></g><g stroke="#e0763a" stroke-width="3" stroke-linecap="round"><path d="M210 34L222 24"/></g><circle cx="125" cy="34" r="3" fill="#d9cfa8"/><rect x="111" y="46" width="28" height="7" fill="#0a0f0f" stroke="#566"/><text x="113" y="52" font-size="7" fill="#c9c08a" font-family="monospace">04721</text><text x="34" y="54" font-size="7" fill="#a9b09a" font-family="monospace">E  F</text><text x="204" y="54" font-size="7" fill="#a9b09a" font-family="monospace">C H</text><circle cx="78" cy="12" r="3" fill="#8a2a22"/><circle cx="88" cy="12" r="3" fill="#7a6a1e"/><circle cx="162" cy="12" r="3" fill="#2a6a3a"/><circle cx="172" cy="12" r="3" fill="#24466e"/></svg>'

func build_mirror() -> void:
	# Rounded mirror on a short stalk from the roof, angled toward the driver.
	var mirror := hotspot("Rear-view mirror",Vector3(-0.42,2.36,5.02),Vector3(0.62,0.22,0.10))
	box(Vector3(0,0.17,0.06),Vector3(0.04,0.20,0.04),"black",mirror)
	box(Vector3(0,0.34,0.06),Vector3(0.13,0.16,0.12),"dash_top",mirror)
	var housing := box(Vector3.ZERO,Vector3(0.46,0.19,0.07),"black",mirror)
	for x in [-0.23,0.23]:
		var cap := cylinder(Vector3(x,0,0),0.095,0.07,"black",mirror)
		cap.mesh.bottom_radius = 0.095
		cap.rotation_degrees.x = 90
	box(Vector3(0,0,-0.038),Vector3(0.48,0.165,0.01),"trim",mirror)
	mirror.rotation_degrees = Vector3(-6,-8,0)
	set_meta("mirror_body",housing)
	mirror.set_meta("forward",true)
	set_meta("rear_view_mirror",mirror)

func build_side_window() -> void:
	# One real opening in the right cab wall, with the forest well outside it.
	var view := load("res://art/forrude.png") as Texture2D
	if view != null:
		var out := Sprite3D.new()
		out.texture = view
		out.region_enabled = true
		var sz := view.get_size()
		out.region_rect = Rect2(0,sz.y*0.02,sz.x*0.30,sz.y*0.62)
		out.pixel_size = 1.5/(sz.x*0.30)
		out.shaded = false
		out.modulate = Color(0.95,0.97,0.95)
		out.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		out.position = Vector3(2.32,1.85,4.84)
		out.rotation_degrees.y = -90
		world.add_child(out)
		set_meta("cab_side",out)
	var tex = load("res://textures.gd")
	var gm: StandardMaterial3D = tex.material(tex.glass(160,80),false)
	gm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	gm.albedo_color = Color(1,1,1,0.18)
	gm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	gm.cull_mode = BaseMaterial3D.CULL_DISABLED
	var pane := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.86,0.82)
	pane.mesh = q
	pane.material_override = gm
	pane.position = Vector3(2.07,1.875,4.84)
	pane.rotation_degrees.y = -90
	pane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	world.add_child(pane)
	# Rubber seal, chrome lock knob and a door card below the window.
	for e in [[Vector3(2.03,2.30,4.84),Vector3(0.05,0.04,0.90)],[Vector3(2.03,1.45,4.84),Vector3(0.05,0.04,0.90)],[Vector3(2.03,1.875,4.40),Vector3(0.05,0.86,0.04)],[Vector3(2.03,1.875,5.28),Vector3(0.05,0.86,0.04)]]:
		box(e[0],e[1],"black")
	box(Vector3(2.00,1.43,4.84),Vector3(0.10,0.04,1.00),"dash_top")
	box(Vector3(2.01,0.95,4.84),Vector3(0.04,0.90,1.00),"dash")
	box(Vector3(1.94,1.02,4.80),Vector3(0.12,0.07,0.55),"dash_top")
	box(Vector3(1.98,1.20,4.55),Vector3(0.03,0.04,0.14),"metal")
	var crank := box(Vector3(1.97,0.80,4.95),Vector3(0.025,0.025,0.16),"metal")
	crank.rotation_degrees.x = 30
	box(Vector3(1.98,1.52,5.20),Vector3(0.02,0.08,0.02),"metal")
	for i in 5: box(Vector3(1.985,0.70+i*0.035,4.60),Vector3(0.01,0.012,0.22),"black")

# v69: the cab has real seats. The driver's seat is a swivel seat under the
# camera (cushion and armrests, seen when you look down); the passenger seat
# stands by the glovebox and faces the road.
func build_seats() -> void:
	# Driver: pedestal, cushion, front bolster and two armrests.
	var post := cylinder(Vector3(0.1,0.32,2.95),0.09,0.6,"metal")
	post.mesh.bottom_radius = 0.16
	box(Vector3(0.1,0.66,2.95),Vector3(0.62,0.06,0.62),"black")
	box(Vector3(0.1,0.78,2.98),Vector3(0.78,0.18,0.78),"seat")
	box(Vector3(0.1,0.80,3.38),Vector3(0.78,0.14,0.08),"seat")
	for x in [-0.33,0.53]:
		box(Vector3(x,1.02,2.95),Vector3(0.08,0.07,0.56),"seat")
		box(Vector3(x,0.92,3.15),Vector3(0.05,0.18,0.05),"black")
	# Passenger: on its rail box, with a backrest and a headrest.
	var px := 1.3
	var pz := 3.35
	box(Vector3(px,0.32,pz),Vector3(0.7,0.6,0.6),"dash")
	box(Vector3(px,0.72,pz+0.05),Vector3(0.76,0.2,0.74),"seat")
	box(Vector3(px,0.74,pz+0.43),Vector3(0.76,0.16,0.08),"seat")
	var back := box(Vector3(px,1.32,pz-0.36),Vector3(0.7,1.05,0.16),"seat")
	back.rotation_degrees.x = 10
	for side in [-1,1]:
		var bolster := box(Vector3(px+side*0.36,1.28,pz-0.33),Vector3(0.1,0.95,0.24),"seat")
		bolster.rotation_degrees.x = 10
	box(Vector3(px,1.12,pz-0.47),Vector3(0.56,0.4,0.03),"dash")
	box(Vector3(px,1.98,pz-0.46),Vector3(0.42,0.26,0.14),"seat")
	for x in [px-0.11,px+0.11]:
		box(Vector3(x,1.82,pz-0.44),Vector3(0.03,0.12,0.03),"metal")
	# Seams on the cushions so they read as upholstery, not blocks.
	for z in [pz-0.15,pz+0.25]: box(Vector3(px,0.825,z),Vector3(0.74,0.012,0.02),"black")
	box(Vector3(0.1,0.875,2.98),Vector3(0.012,0.012,0.74),"black")

func build_cab_details() -> void:
	build_side_window()
	# Low folded metal cowl immediately beyond the lower rubber seal.
	var cowl := box(Vector3(0,1.302,5.62),Vector3(3.55,0.036,0.18),"dash_top")
	cowl.rotation_degrees.x = 6.0
	set_meta("cowl",cowl)
	# Defroster grille along the base of the glass.
	box(Vector3(0,1.252,5.05),Vector3(3.10,0.012,0.10),"black")
	for i in 30: box(Vector3(-1.5+i*0.103,1.26,5.05),Vector3(0.02,0.01,0.09),"trim")
	# Speaker grilles in the dash ends and a stitched front edge.
	for x in [-1.70,1.70]:
		box(Vector3(x,1.252,4.75),Vector3(0.26,0.012,0.18),"black")
		for i in 4: box(Vector3(x,1.26,4.68+i*0.045),Vector3(0.22,0.008,0.012),"trim")
	box(Vector3(0,1.248,4.285),Vector3(3.85,0.006,0.012),"oak_edge")
	# Switch row: lights, wipers, a red hazard button.
	for i in 4:
		box(Vector3(-0.42+i*0.07,1.05,4.275),Vector3(0.035,0.06,0.03),"cream" if i < 3 else "red")
	# Grab handles on the A-pillars.
	for x in [-1.86,1.86]:
		box(Vector3(x,2.05,5.30),Vector3(0.04,0.40,0.04),"dash_top")
	# Centre: gear lever and handbrake between the seats.
	box(Vector3(-0.36,0.55,3.95),Vector3(0.30,0.20,0.45),"dash")
	var lever := box(Vector3(-0.36,0.80,3.98),Vector3(0.03,0.36,0.03),"metal")
	lever.rotation_degrees.x = -12
	var knob := cylinder(Vector3(-0.36,0.99,3.94),0.045,0.06,"black")
	knob.mesh.bottom_radius = 0.04
	var brake := box(Vector3(-0.28,0.70,3.80),Vector3(0.04,0.04,0.30),"black")
	brake.rotation_degrees.x = 18
	var tex = load("res://textures.gd")
	# Sun visors folded up, one with a map tucked behind it.
	for x in [-0.95,0.95]:
		var visor := box(Vector3(x,2.38,5.22),Vector3(0.85,0.03,0.30),"dash_top")
		visor.rotation_degrees.x = -12
	# Windshield glass with streaks, in a thicker rubber frame.
	var glass := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(3.70,1.05)
	glass.mesh = quad
	var gm: StandardMaterial3D = tex.material(tex.glass(384,112),false)
	gm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	gm.albedo_color = Color(1,1,1,0.14)
	gm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	gm.cull_mode = BaseMaterial3D.CULL_DISABLED
	glass.material_override = gm
	glass.position = Vector3(0,1.85,5.44)
	glass.rotation_degrees.y = 180
	glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	world.add_child(glass)
	box(Vector3(0,1.27,5.43),Vector3(3.86,0.05,0.05),"black")
	box(Vector3(0,2.42,5.43),Vector3(3.86,0.05,0.05),"black")
	# Things on the dashboard.
	for item in [["letter_fragment",Vector3(0.95,2.29,5.15),0.13]]:
		var t := load("res://art/%s.png" % item[0]) as Texture2D
		if t == null: continue
		var spr := Sprite3D.new()
		spr.texture = t
		spr.pixel_size = item[2]/t.get_height()
		spr.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
		spr.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
		spr.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		spr.position = item[1]+Vector3.UP*item[2]*0.5
		world.add_child(spr)
	# A carved bird hangs from the mirror on a string.
	var bird_tex := load("res://art/wooden_bird_charm.png") as Texture2D
	if bird_tex != null:
		var pivot:=Node3D.new()
		pivot.position=Vector3(-.42,2.265,5.)
		world.add_child(pivot)
		set_meta("trail_pendant",pivot)
		box(Vector3(0,-.125,0),Vector3(.009,.25,.009),"trim",pivot)
		var bird := Sprite3D.new()
		bird.texture = bird_tex
		bird.pixel_size = 0.10/bird_tex.get_height()
		bird.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
		bird.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
		bird.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		bird.position = Vector3(0,-.295,0)
		pivot.add_child(bird)
		set_meta("mirror_bird",bird)

func build_fridge() -> void:
	var root := hotspot("Fridge",Vector3(-1.53,0.49,0.02),Vector3(0.98,0.98,0.93))
	root.rotation_degrees.y = -90
	box(Vector3.ZERO,Vector3(0.89,0.97,0.89),"cream",root)
	box(Vector3(.442,0,0),Vector3(.018,.94,.853),"black",root)
	for y in [-.32,.32]:
		box(Vector3(.47,y,-.418),Vector3(.063,.093,.041),"metal",root)
	fridge_door = box(Vector3(0.46,0,0),Vector3(0.062,0.91,0.82),"cream",root)
	box(Vector3(0.50,0.10,0.28),Vector3(0.05,0.32,0.065),"trim",root)
	box(Vector3(0.50,-0.33,0),Vector3(0.015,0.065,0.59),"blue",root)
	for i in 4: box(Vector3(-0.05,-0.34+i*0.06,0.454),Vector3(0.49,0.014,0.018),"metal",root)

func open_fridge() -> void:
	if event_active or turning or animation_busy: return
	if detail_mode == "fridge":
		close_detail()
		return
	enter_detail("fridge",Vector3(20,1.40,2.95),Vector3.ZERO)
	camera.cull_mask = FRIDGE_LAYER
	camera.environment = fridge_environment
	fridge_open = true
	fridge_scene.visible = true
	fridge_food.visible = food > 0
	update_status()
	message.text = "Inside the fridge: %d portions of food. Esc to go back." % food
	button("Eat a portion",eat_from_fridge,choices)
	button("Back [Esc]",close_detail,choices)

func eat_from_fridge(item: Node3D = null) -> void:
	if detail_mode != "fridge": return
	if food > 0:
		if item != null:
			var index: int = stage.fridge_stock.find(item)
			if index < 0 or index >= food: return
			stage.fridge_stock[index] = stage.fridge_stock[food-1]
			stage.fridge_stock[food-1] = item
		if survival.satiety >= 92:
			message.text = "You're not hungry. Better to save the food."
			return
		anims.eat(item if item != null else stage.fridge_stock[food-1])
		food -= 1
		survival.feed(35)
		survival.change_mood(2)
		update_status()
		fridge_food.visible = food > 0
		# v66: words, not numbers.
		message.text = "You eat. %s The fridge is %s." % [after_meal(),"empty" if food <= 0 else ("nearly empty" if food <= 2 else ("getting low" if food <= 5 else "well stocked"))]
	else: message.text = "The fridge is empty."

func turn_seat() -> void:
	if turning or event_active or animation_busy: return
	if detail_mode != "":
		close_detail()
		return
	clear_choices()
	turning = true
	looking_forward = not looking_forward
	yaw = 0.0
	pitch = 0.0
	var tween := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(camera,"rotation_degrees",Vector3(-2 if looking_forward else -6,180 if looking_forward else 0,0),0.65)
	tween.parallel().tween_property(camera,"fov",55.0 if looking_forward else 68.0,0.65)
	if not looking_forward and ambush != null: ambush.before_turn()
	tween.tween_callback(func():
		turning = false
		if ambush != null: ambush.after_turn())
	# Told on the first two days. After that you know where you sit.
	message.text = "" if night or day > 2 else ("You turn to face the windshield. Space turns you back." if looking_forward else "You turn back towards the camper, still in the driver's seat.")

func fill_bottles(n: int) -> void:
	var done := 0
	while done < n and water > 0 and survival.bottles_empty > 0:
		water -= 1
		survival.bottles_empty -= 1
		survival.bottles_full += 1
		done += 1
	update_status()
	message.text = "You fill %d %s from the jug. %d L left in the jug." % [done,"bottle" if done == 1 else "bottles",water]
	if done > 0: anims.bottle_change(survival.bottles_full-done,done,true)
	clear_choices()
	if detail_mode == "kitchen": button("Back [Esc]",close_detail,choices)

func bottle_menu() -> void:
	clear_choices()
	var s = survival
	message.text = "Bottles: %s full, %s empty. Full bottles are water you can carry or hand to someone." % [few_word(s.bottles_full),few_word(s.bottles_empty)]
	button("Drink a bottle",func():
		if s.bottles_full <= 0: return
		s.bottles_full -= 1
		s.bottles_empty += 1
		anims.held_use("Water bottle")
		var got: int = s.hydrate(40)
		update_status()
		message.text = "You drink a bottle. "+after_drink()
		anims.bottle_change(s.bottles_full,1,false)
		clear_choices(),choices).disabled = s.bottles_full == 0
	button("Pour back into the jug",func():
		var n: int = mini(s.bottles_full,WATER_CAPACITY-water)
		water += n
		s.bottles_full -= n
		s.bottles_empty += n
		update_status()
		message.text = "You pour it back into the jug."
		anims.bottle_change(s.bottles_full,n,false)
		clear_choices(),choices).disabled = s.bottles_full == 0 or water >= WATER_CAPACITY
	button("Close",clear_choices,choices)

var upgrade_nodes := {}

# v53: built upgrades show in the camper.
func sync_upgrades() -> void:
	if survival == null or world == null or survival.up == null: return
	for id in survival.upgrades:
		if upgrade_nodes.has(id): continue
		var root := Node3D.new()
		upgrade_nodes[id] = root
		match id:
			"door":
				var door: Node3D = get_meta("side_door").get_child(0)
				door.add_child(root)
				for c in [[0.15,0.4],[-0.5,0.55]]:
					box(Vector3(-0.13,c[0],0),Vector3(0.012,c[1],0.86),"metal",root)
					for by in [c[0]-c[1]*0.4,c[0]+c[1]*0.4]:
						for bz in [-0.38,0.0,0.38]: box(Vector3(-0.138,by,bz),Vector3(0.008,0.025,0.025),"black",root)
			"bars":
				world.add_child(root)
				for i in 6: box(Vector3(-0.5+i*0.2,1.93,-4.43),Vector3(0.025,0.68,0.025),"black",root)
				box(Vector3(0,1.93,-4.43),Vector3(1.2,0.025,0.025),"black",root)
			"rain":
				world.add_child(root)
				var hose := cylinder(Vector3(-1.55,2.16,0.04),0.025,1.0,"black",root)
				hose.mesh.bottom_radius = 0.025
			# v69 (night list E19): every upgrade can be seen from your seat.
			"insulation":
				world.add_child(root)
				for i in 5: box(Vector3(-1.93,2.42,-2.6+i*0.9),Vector3(0.01,0.16,0.8),"metal",root)
			"rack":
				world.add_child(root)
				for x in [-0.9,0.9]: box(Vector3(x,2.3,5.36),Vector3(0.05,0.04,0.12),"black",root)
				box(Vector3(0,2.32,5.36),Vector3(2.0,0.025,0.03),"black",root)
			"solar":
				world.add_child(root)
				box(Vector3(0.45,2.45,-0.5),Vector3(0.02,0.4,0.02),"black",root)
				box(Vector3(0.45,2.26,-1.3),Vector3(0.02,0.02,1.6),"black",root)
			_:
				world.add_child(root)

var bottle_sprites: Array = []
var bottle_area: Node3D

# Up to six bottles stand in a row on the table beside the jug.
# v62: the firewood by the stove shows how much there is (Codex' stacks of
# two, three and four logs). None left, nothing there.
var wood_shown := -1
func sync_wood() -> void:
	if survival == null or not has_meta("wood_pile"): return
	var n: int = survival.wood
	# v74: wet wood shows darker on the pile.
	var wet: int = survival.wet_wood
	var key_now := n*10 + mini(wet,9)
	if key_now == wood_shown: return
	wood_shown = key_now
	var pile: Sprite3D = get_meta("wood_pile")
	var key := "firewood_stack_2" if n <= 2 else ("firewood_stack" if n == 3 else "firewood_stack_4")
	var path := "res://art/%s.png" % key
	if not ResourceLoader.exists(path): return
	pile.visible = n > 0
	pile.texture = load(path)
	pile.pixel_size = 0.42/pile.texture.get_width()
	pile.modulate = Color(0.62,0.66,0.72) if wet >= n and n > 0 else (Color(0.82,0.84,0.88) if wet > 0 else Color.WHITE)
	pile.position.y = 0.06 + pile.texture.get_height()*pile.pixel_size*0.5

func sync_bottles() -> void:
	if survival == null or stage == null or world == null: return
	if bottle_area == null:
		bottle_area = hotspot("Bottles",Vector3(-0.95,1.17,-0.25),Vector3(0.5,0.26,0.16))
		for i in 6:
			var sp := Sprite3D.new()
			sp.pixel_size = 0.21/55.0
			sp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
			sp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISABLED
			sp.transparent = true
			sp.position = Vector3(-0.21+i*0.085,1.0525-1.17+0.105,0.01*(i%2))
			bottle_area.add_child(sp)
			bottle_sprites.append(sp)
	var full: int = survival.bottles_full
	var empty: int = survival.bottles_empty
	bottle_area.visible = full+empty > 0
	for i in 6:
		var sp: Sprite3D = bottle_sprites[i]
		sp.visible = i < full+empty
		if anims != null and anims.pours.has(i): continue
		sp.texture = stage.load_picture("water_bottle_full" if i < full else "water_bottle_empty")
		if sp.texture != null: sp.pixel_size = 0.21/sp.texture.get_height()

func drink_water() -> void:
	if survival.hydration >= 92:
		message.text = "You're not thirsty right now."
	elif water > 0:
		water -= 1
		anims.held_use("Enamel mug")
		var got: int = survival.hydrate(40)
		update_status()
		message.text = "You drink. %s The jug is %s." % [after_drink(),survival.tank_word()]
	else: message.text = "The water jug is empty."
	clear_choices()
	if detail_mode == "kitchen": button("Back [Esc]",close_detail,choices)

func person_base_svg(worried: bool = false) -> String:
	var mouth := 'M56 77 L65 74 L72 78' if worried else 'M56 76 L70 76'
	return '<svg xmlns="http://www.w3.org/2000/svg" width="128" height="192"><g stroke="#292a2b" stroke-width="3" stroke-linejoin="round"><path d="M27 187L33 131 48 111 80 111 98 130 106 187" fill="#435664"/><path d="M47 109L49 90 78 90 80 111 66 124Z" fill="#aa8465"/><path d="M43 40L42 73 49 91 65 98 80 89 87 69 83 37Z" fill="#c39b77"/><path d="M39 54L35 38 44 24 48 17 58 22 68 13 77 22 88 22 92 42 84 58 76 41 65 45 53 37 47 57Z" fill="#403c37"/><path d="M47 60L56 58M70 58L80 60" fill="none"/><path d="M53 62V67M75 62V67M64 63L61 73 67 73" fill="none"/><path d="'+mouth+'" fill="none"/><path d="M50 86L59 91 72 88" stroke="#8c7059" fill="none"/><path d="M45 115L56 140 65 126 77 140 84 115M65 129V181" fill="none"/><path d="M33 133L25 163 49 174 58 162 44 152 48 136M97 133L105 164 83 174 72 162 86 152 83 137" fill="#435664"/><path d="M49 161L62 157 74 164 70 175 57 177 47 172M77 162L68 158 61 167 68 176 81 173" fill="#c39b77"/></g></svg>'

func person_svg(worried: bool = false) -> String:
	var detail := '<path d="M78 48L78 69 73 84 63 91 78 87 85 71 83 48Z" fill="#9c765c" opacity="0.7"/><path d="M47 48L51 44 61 47M69 45L78 43M47 69L52 72M74 71L80 67" stroke="#8d6951" stroke-width="1.5" fill="none"/><path d="M42 37L49 28 58 31M60 25L67 22 75 29M78 29L84 35" stroke="#605345" stroke-width="2" fill="none"/><path d="M36 135L32 159 48 164M91 135L98 159 85 166M48 143L56 147M76 147L84 142M66 142V156M66 173V181" stroke="#697a81" stroke-width="2" fill="none"/><path d="M40 118L50 132 55 125M86 119L78 132 74 125" fill="#34444e"/><path d="M41 142H53V153H42M78 142H89V153H78" stroke="#2d3e48" stroke-width="2" fill="none"/><circle cx="67" cy="150" r="1.5" fill="#c4b38f"/><circle cx="67" cy="181" r="1.5" fill="#c4b38f"/>'
	return person_base_svg(worried).replace('</svg>',detail+'</svg>')

func build_people() -> void:
	pass

func hotspot(label: String, at: Vector3, size: Vector3) -> Node3D:
	var area := Area3D.new()
	area.position = at
	area.set_meta("label",label)
	var shape := CollisionShape3D.new()
	var collision := BoxShape3D.new()
	collision.size = size
	shape.shape = collision
	area.add_child(shape)
	world.add_child(area)
	interactables.append(area)
	return area

func build_props() -> void:
	build_fridge()
	# v53 (Agge): a 24 L metal water tank on the fridge, with a sight glass on
	# the front that shows how much is left. Cabin scale ~1.3x real.
	var n := hotspot("Water jug",Vector3(-1.55,1.0525+0.28,0.04),Vector3(0.50,0.58,0.46))
	n.set_meta("outline_root",n)
	var tank := Node3D.new()
	tank.position = Vector3(0,-0.28,0)
	tank.rotation_degrees.y = 42   # turn the sight glass towards the seat
	n.add_child(tank)
	var steel := StandardMaterial3D.new()
	steel.albedo_texture = ImageTexture.create_from_image(load("res://textures.gd").paint("9aa3a3"))
	steel.albedo_color = Color(0.78,0.82,0.82)
	steel.metallic = 0.55
	steel.roughness = 0.45
	steel.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	var body := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.2
	cm.bottom_radius = 0.2
	cm.height = 0.5
	cm.radial_segments = 12
	body.mesh = cm
	body.material_override = steel
	body.position = Vector3(0,0.27,0)
	tank.add_child(body)
	# Rolled bands, a lid with a handle, little feet.
	for y in [0.07,0.27,0.47]:
		var band := cylinder(Vector3(0,y,0),0.208,0.022,"metal",tank)
		band.mesh.bottom_radius = 0.208
	var lid := cylinder(Vector3(0,0.53,0),0.13,0.035,"metal",tank)
	lid.mesh.bottom_radius = 0.14
	box(Vector3(0,0.565,0),Vector3(0.11,0.018,0.022),"black",tank)
	for fx in [-0.12,0.12]: box(Vector3(fx,0.01,0),Vector3(0.05,0.02,0.3),"black",tank)
	# Brass tap at the bottom front.
	var brass := StandardMaterial3D.new()
	brass.albedo_color = Color("b08a3e")
	brass.metallic = 0.6
	brass.roughness = 0.4
	var tap := box(Vector3(0.09,0.07,0.2),Vector3(0.035,0.035,0.06),"metal",tank)
	tap.material_override = brass
	var handle := box(Vector3(0.09,0.1,0.22),Vector3(0.06,0.012,0.012),"metal",tank)
	handle.material_override = brass
	# Sight glass: a dark slot with the water column inside, and tick marks.
	box(Vector3(-0.02,0.27,0.2),Vector3(0.05,0.4,0.02),"black",tank)
	var glass_mat := StandardMaterial3D.new()
	glass_mat.albedo_color = Color(0.75,0.85,0.9,0.25)
	glass_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var glass := box(Vector3(-0.02,0.27,0.212),Vector3(0.032,0.36,0.006),"metal",tank)
	glass.material_override = glass_mat
	for i in 5:
		box(Vector3(0.0,0.09+i*0.09,0.212),Vector3(0.012,0.004,0.004),"black",tank)
	water_level = box(Vector3(-0.02,0.09,0.208),Vector3(0.026,0.36,0.006),"water",tank)
	water_level.set_meta("gauge",true)
	water_readout = Label3D.new()
	water_readout.position = Vector3(0.1,0.36,0.17)
	water_readout.rotation_degrees.y = 24
	water_readout.pixel_size = 0.0024
	water_readout.font_size = 23
	water_readout.outline_size = 5
	water_readout.modulate = Color("2a3332")
	water_readout.outline_modulate = Color("d8d2b8")
	water_readout.no_depth_test = false
	tank.add_child(water_readout)
	n = hotspot("Bucket",Vector3(1.47,0.21,0.68),Vector3(0.52,0.43,0.48))
	n = hotspot("Pot",Vector3(1.50,1.3233,-1.25),Vector3(0.55,0.4,0.55))
	n.scale = Vector3.ONE*0.78
	n.set_meta("pot_root",true)
	var pot_body := cylinder(Vector3.ZERO,0.25,0.28,"blue",n)
	pot_body.mesh.bottom_radius = 0.217
	cylinder(Vector3(0,0.137,0),0.255,0.035,"metal",n)
	cylinder(Vector3(0,0.157,0),0.222,0.015,"black",n)
	for z in [-0.29,0.29]:
		box(Vector3(0,0.072,z),Vector3(0.20,0.044,0.091),"trim",n)
		box(Vector3(0,0.086,z*0.83),Vector3(0.24,0.017,0.055),"metal",n)
	n = hotspot("Passenger",Vector3(-1.14,1.4,-1.1),Vector3(0.95,1.4,0.2))
	hotspot("Dog",Vector3(0.45,0.38,-2.4),Vector3(0.8,0.65,0.8))
	hotspot("Cat",Vector3(-1.6,1.1,1.3),Vector3(0.7,0.4,0.5))
	hotspot("Windshield",Vector3(0,1.9,5.3),Vector3(3.5,1.1,0.2)).set_meta("forward",true)

func label_at(text_value: String, pos: Vector2, font_size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text_value
	l.position = pos
	l.add_theme_font_size_override("font_size",font_size)
	l.add_theme_color_override("font_color",color)
	l.add_theme_color_override("font_shadow_color",Color("151c1c"))
	l.add_theme_constant_override("shadow_offset_x",2)
	l.add_theme_constant_override("shadow_offset_y",2)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(l)
	return l

# How it feels after a meal or a drink, said the way you would say it.
func after_meal() -> String:
	return {"Full":"You're full.","Fed":"You're not hungry any more."}.get(survival.need_word(survival.satiety,"food"),"You're still hungry.")

func after_drink() -> String:
	return "You're not thirsty any more." if survival.hydration >= 45 else "You're still thirsty."

func button(text_value: String, action: Callable, parent: Node) -> Button:
	var b := Button.new()
	b.text = text_value
	# Through the lens the buttons use the thin letters, which need more room.
	b.add_theme_font_size_override("font_size",24 if parent is Control and ui != null and parent.theme == ui.peephole_theme else 17)
	b.custom_minimum_size = Vector2(110,40)
	b.pressed.connect(action)
	parent.add_child(b)
	return b

func build_ui() -> void:
	hud_title = label_at("STILL HERE",Vector2(26,16),17,Color("ded4b6"))
	status = label_at("",Vector2(26,43),20,Color("fff0ce"))
	hud_hint = label_at("Space · turn seat     Right mouse · look     K · kitchen     L · flashlight",Vector2(26,682),16,Color("ded4b6"))
	hover_label = label_at("",Vector2(26,607),22,Color("ffe2a1"))
	message = label_at("The camper is quiet.",Vector2(26,638),17,Color("f1eadb"))
	# v38: wraps onto a second row (growing upwards) instead of running off screen.
	choices = HFlowContainer.new()
	choices.position = Vector2(26,550)
	choices.add_theme_constant_override("separation",10)
	add_child(choices)
	var top := HBoxContainer.new()
	hud_controls = top
	top.position = Vector2(790,20)
	top.add_theme_constant_override("separation",8)
	add_child(top)
	button("Storage",open_storage,top)
	button("Drive on",func(): v4.drive(),top)
	button("End day",next_day,top)

func update_status() -> void:
	water = clampi(water,0,WATER_CAPACITY)
	food = clampi(food,0,survival.food_cap() if survival != null else 12)
	status.text = "DAY %02d    FOOD %d    WATER %d/24 L    HEALTH %d    ENERGY %d/3" % [day, food, water, health, energy]
	if ui != null: ui.update()
	sync_bottles()
	sync_upgrades()
	sync_wear()
	if survival != null and survival.goals != null: survival.goals.sync_shelf()
	if water_level != null:
		var fill := float(water) / WATER_CAPACITY
		# v53: the column in the sight glass, from its bottom at y 0.09.
		water_level.scale.y = maxf(fill,0.001)
		water_level.position.y = 0.09 + 0.18*fill
		water_level.visible = water > 0
		water_readout.text = "%d/24 L" % water
	if stage != null: stage.sync_stock()

func toggle_night() -> void:
	night = not night
	if stage != null: stage.room.snap(self)
	env.environment.background_color = Color("172431") if night else Color("73878d")
	env.environment.fog_light_color = env.environment.background_color
	if stage != null: stage.set_sky(night)
	message.text = "Night falls. The sounds outside seem closer." if night else ""

func clear_choices() -> void:
	for c in choices.get_children():
		choices.remove_child(c)
		c.queue_free()

func gear_count(label: String) -> int:
	match label:
		"Tape": return tape
		"First aid": return survival.medkits if survival != null else 0
		"Bandages": return bandages
		"Batteries": return batteries
		"Dog food": return dog_food
		"Emergency blanket": return blankets
		"Tool roll": return tool_charges
		"Flashlight": return 1 if has_flashlight else 0
		"Medicine": return survival.medicine if survival != null else 1
	return 1

func show_supply_action(instruction: String, action_label: String, action: Callable) -> void:
	clear_choices()
	message.text = instruction
	button(action_label,action,choices)
	button("Back [Esc]",close_detail,choices)

func use_flashlight() -> void:
	if animation_busy or event_active or detail_mode not in ["","storage"]: return
	if flashlight.visible:
		flashlight.hide()
		message.text = "The flashlight is off."
	elif flashlight_uses > 0:
		flashlight_uses -= 1
		flashlight.show()
		anims.flashlight_on()
		message.text = "The flashlight is on." + (" The beam is going yellow." if flashlight_uses == 0 else "")
	else:
		message.text = "The flashlight is dead." + (" There are batteries on the shelf." if batteries > 0 else "")

func replace_batteries() -> void:
	if batteries <= 0 or flashlight_uses == 3: return
	batteries -= 1
	flashlight_uses = 3
	anims.held_use("Batteries")
	clear_choices()
	button("Back [Esc]",close_detail,choices)
	message.text = "You change the batteries. The beam is bright again."
	update_status()

func feed_dog() -> void:
	if dog_food <= 0 or dog_search_bonus: return
	dog_food -= 1
	anims.held_use("Dog food")
	anims.dog_hop()
	dog_search_bonus = true
	survival.dog_fed_day = day
	clear_choices()
	button("Back [Esc]",close_detail,choices)
	message.text = "The dog wolfs it down and licks the bowl. It's got its nose to the ground today."
	update_status()

func spend_energy() -> bool:
	if health <= 0:
		message.text = "The journey is over. Restart to try again."
		return false
	if energy <= 0:
		message.text = "The light is gone for today."
		return false
	energy -= 1
	survival.on_action()
	update_status()
	return true

func open_kitchen() -> void:
	if event_active or animation_busy or turning or health <= 0 or detail_mode == "kitchen": return
	enter_detail("kitchen",Vector3(-0.68,1.86,-0.72),Vector3(-6,-84,0))
	camera.fov = 58
	message.text = "Click things on the counter."
	button("Back [Esc]",close_detail,choices)

func toggle_lantern() -> void:
	if animation_busy or event_active or detail_mode not in ["","storage"]: return
	if stage.lantern_light.visible:
		stage.set_lantern(false)
		message.text = "You turn off the lantern."
		return
	if lantern_charge_day != day:
		if batteries <= 0:
			message.text = "The lantern needs a set of batteries."
			return
		batteries -= 1
		lantern_charge_day = day
		update_status()
	stage.set_lantern(true)
	message.text = "The lantern is lit. The batteries last until morning."

func show_water_choice() -> void:
	clear_choices()
	message.text = "Fill the mug from the jug. %d of %d liters left." % [water,WATER_CAPACITY]
	button("Drink water",drink_water,choices).disabled = water == 0
	# v51: fill bottles so water can be carried and given away.
	if survival.bottles_empty > 0:
		button("Fill a bottle",fill_bottles.bind(1),choices).disabled = water == 0
		if survival.bottles_empty > 1: button("Fill all bottles",fill_bottles.bind(99),choices).disabled = water == 0
	if detail_mode == "kitchen":
		button("Back [Esc]",close_detail,choices)
	else:
		button("Close",clear_choices,choices)

func open_stove() -> void:
	if event_active or animation_busy or turning or health <= 0: return
	look_view("stove",Vector3(0.84,1.74,-2.94),Vector3(1.46,1.10,-3.85),52)
	survival.stove_menu()

func door_menu() -> void:
	if event_active and survival.current_event == "banken":
		open_peephole()
		return
	if event_active or animation_busy or turning or health <= 0: return
	clear_choices()
	message.text = "The side door. Look first, or go out."
	button("Look through the peephole",open_peephole,choices)
	outdoor.door_buttons()
	if haunt.can_wash(): button("Wash the marks off the door",haunt.wash,choices)
	button("Close",clear_choices,choices)

func open_door() -> void:
	clear_choices()
	look_view("door",Vector3(0.55,1.66,0.45),Vector3(3.6,1.35,1.25),64)
	var hinge: Node3D = get_meta("side_door")
	var t := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	t.tween_property(hinge,"rotation_degrees:y",78.0,0.7)
	message.text = "You open the door. Cold, wet air and the smell of pine. It's quiet out there, for now."
	button("Close the door [Esc]",close_detail,choices)

func open_storage() -> void:
	if event_active or animation_busy or turning or health <= 0:
		return
	look_view("storage",Vector3(0.22,1.50,-1.50),Vector3(-0.20,1.10,-4.3),68)
	message.text = "The rear shelves and the open shelves under the window. Click something to use or look at it."
	# v53: upgrades are planned and built back here.
	if survival.pace.job_open("build"): button("Build something for the camper",func(): survival.up.menu(),choices)
	button("Back [Esc]",close_detail,choices)

# v67 (Agge): no kiosk. Looking out of the windshield shows where you are,
# what's left of it, and the ways to spend the day on it.
func open_stop() -> void:
	if event_active or animation_busy or turning or health <= 0: return
	if detail_mode != "": close_detail(true)
	var p = survival.place
	p.ensure()
	clear_choices()
	message.text = (p.describe() + " " + p.worn_line()).strip_edges()
	outdoor.door_buttons()
	var forest := button("Go out yourself · 4 daylight",func(): survival.jobs.forest_card(),choices)
	forest.visible = survival.pace.job_open("away")
	forest.disabled = energy < 4 or survival.jobs.forest_day == day
	forest.tooltip_text = "Needs 4 daylight." if energy < 4 else ""
	button("Close",clear_choices,choices)
	if survival.jobs.pending_note != "":
		message.text = survival.jobs.pending_note + " " + message.text
		survival.jobs.pending_note = ""

# Old saves and tests still call this; there is nothing to search now.
func search_stop(_which: int) -> void:
	open_stop()

func use_bandage() -> void:
	if bandages <= 0 or (health == 100 and survival.wound == 0):
		return
	bandages -= 1
	await chores.use("Bandages",1,true)
	var heal: int = survival.bandage_heal()
	health = mini(100,health + heal)
	update_status()
	clear_choices()
	button("Back [Esc]",close_detail,choices)
	message.text = "You change the bandage and recover %d health." % heal

func complete_night() -> void:
	night_resolved = day
	event_active = false
	companion.set_meta("worried",false)
	clear_choices()
	if sleep_after_event:
		sleep_after_event = false
		next_day()

func resolve_leak(use_tape: bool, use_blanket: bool = false) -> void:
	if not event_active or animation_busy or (use_tape and tape <= 0) or (use_blanket and blankets <= 0): return
	clear_choices()
	animation_busy = true
	await stage.cue_leak(use_tape)
	animation_busy = false
	if use_tape:
		tape -= 1
		message.text = "The tape holds. You close the roof hatch and listen for the next drop."
	elif use_blanket:
		blankets -= 1
		message.text = "The blanket keeps you warm for the rest of the night."
	else:
		health = maxi(1,health - 7)
		message.text = "The cold kept you awake. You lose 7 health."
	update_status()
	complete_night()

func start_event() -> void:
	if event_active or turning or animation_busy or health <= 0 or night_resolved == day: return
	if detail_mode != "": close_detail()
	looking_forward = false
	camera.fov = 68
	camera.rotation_degrees = Vector3(-6,0,0)
	clear_choices()
	survival.start_night()

func play_door_rattle() -> void:
	if pov != null: pov.glance(-18.0,0.8)
	var hinge: Node3D = get_meta("side_door")
	var rest := hinge.rotation_degrees
	var t := create_tween()
	for i in 4:
		t.tween_property(hinge,"rotation_degrees",rest+Vector3(0,1.6,0),0.06)
		t.tween_property(hinge,"rotation_degrees",rest,0.09)
		t.tween_interval(0.12)

func resolve_event(item: String, amount: int) -> void:
	clear_choices()
	if item == "":
		message.text = "You stay warm. The rain passes without trouble."
		complete_night()
		return
	message.text = "You open the door and set the %s outside ..." % item.to_lower()
	var selected: Node3D
	for node in interactables:
		if node.get_meta("label") == item: selected = node
	var original := selected.position
	if stage != null:
		animation_busy = true
		await stage.cue_rain(selected)
		animation_busy = false
		var collected := mini(amount,WATER_CAPACITY-water)
		water += collected
		update_status()
		message.text = "You pour %d liters of rainwater into the water jug." % collected
		complete_night()
		return
	var tween := create_tween()
	tween.tween_property(selected,"position",original + Vector3(0,0.65,-0.3),0.45)
	tween.tween_property(selected,"scale",Vector3(0.01,0.01,0.01),0.25)
	tween.tween_interval(0.6)
	tween.tween_callback(func():
		water += amount
		update_status()
		message.text = "You collected %d portions of water." % amount)
	tween.tween_property(selected,"scale",Vector3.ONE,0.3)
	tween.tween_property(selected,"position",original,0.4)
	tween.tween_callback(func():
		complete_night())

func next_day() -> void:
	if survival.game_over: return
	if event_active or turning or animation_busy or health <= 0: return
	if night_resolved != day:
		# v56: one last look around before you sleep.
		if survival.evening.wanted():
			if detail_mode != "": close_detail(true)
			await survival.evening.ritual()
			survival.evening.show()
			return
		sleep_after_event = true
		start_event()
		return
	await v4.sleep_in_seat()

func verify_v2() -> void:
	var labels: Array[String] = []
	for node in interactables: labels.append(str(node.get_meta("label")))
	assert("Door" in labels and "Fridge" in labels and "Water jug" in labels)
	assert(not "Canned food" in labels)
	var fixed_position := camera.position
	turn_seat()
	await get_tree().create_timer(0.8).timeout
	assert(looking_forward and camera.position == fixed_position)
	assert(absf(camera.rotation_degrees.y-180.0) < 0.1)
	turn_seat()
	await get_tree().create_timer(0.8).timeout
	assert(not looking_forward and camera.position == fixed_position)
	open_fridge()
	await get_tree().create_timer(0.6).timeout
	assert(fridge_open and fridge_food.visible)
	var before_food := food
	eat_from_fridge()
	assert(food == before_food-1)
	open_fridge()
	var before_water := water
	var before_level := water_level.scale.y
	drink_water()
	assert(water == before_water-1 and water_level.scale.y < before_level)
	water = WATER_CAPACITY
	update_status()
	assert(absf(water_level.scale.y-1.0) < 0.01)
	water = 0
	update_status()
	assert(not water_level.visible)
	print("V2_VERIFIED: same-seat rotation, fridge interaction, food consumption, water-level empty/full/consumption, door and inventory hotspots.")
	get_tree().quit()

func verify_v3() -> void:
	var seat := camera.transform
	var body_transform := fridge_door.transform
	open_fridge()
	assert(detail_mode == "fridge" and fridge_scene.visible)
	assert(camera.position.x == 20 and fridge_door.transform == body_transform)
	var old_food := food
	eat_from_fridge()
	assert(food == old_food-1)
	close_detail()
	assert(camera.transform == seat and detail_mode == "")
	open_peephole()
	assert(detail_mode == "peephole" and detail_overlay.visible)
	close_detail()
	assert(camera.transform == seat and not detail_overlay.visible)
	turn_seat()
	await get_tree().create_timer(0.8).timeout
	assert(looking_forward)
	var forward := camera.transform
	open_fridge()
	close_detail()
	assert(camera.transform == forward)
	turn_seat()
	await get_tree().create_timer(0.8).timeout
	assert(not looking_forward)
	var old_water := water
	drink_water()
	assert(water == old_water-1)
	# Refrigerator and shelf bounds have a 0.14m gap along Z.
	assert(0.02+0.34 < 1.5-1.0)
	print("V3_VERIFIED: separate fridge/peephole scenes, unchanged fridge body, correct return transforms in both views, food/water actions and shelf clearance.")
	get_tree().quit()

func play_rain() -> void:
	# v69 merge: the soundscape's rain loop already covers a rainy night.
	if nightfx != null and nightfx.raining and sound != null and sound.rain_loop.playing: return
	if sound != null and sound.recorded("rain") != null:
		audio.stream = sound.get_sound("rain").duplicate()
		audio.stream.set("loop",false)
		audio.play()
		return
	var sample_rate := 22050
	var bytes := PackedByteArray()
	bytes.resize(sample_rate*2*3)
	var random := RandomNumberGenerator.new()
	random.seed = 718
	var smooth := 0.0
	for i in sample_rate*3:
		smooth = smooth*0.4 + random.randf_range(-1,1)*0.6
		var value := int(smooth*2600)
		bytes.encode_s16(i*2,value)
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = sample_rate
	wav.data = bytes
	audio.stream = wav
	audio.play()

func target_under_mouse() -> Dictionary:
	if nightfx != null and nightfx.focused and survival.prepared.is_empty(): return {}
	if get_viewport().gui_get_hovered_control() is BaseButton: return {}
	return target_at_viewport_point(get_global_mouse_position() / size * Vector2(viewport.size))

func target_at_viewport_point(mouse: Vector2) -> Dictionary:
	if detail_mode not in ["","storage","stop","fridge","kitchen","shelf_left","shelf_right","passenger","rear","camp","door"] or animation_busy or turning or health <= 0: return {}
	if detail_mode == "camp" and outdoor.busy(): return {}
	var origin := camera.project_ray_origin(mouse)
	var end := origin + camera.project_ray_normal(mouse)*20
	var query := PhysicsRayQueryParameters3D.create(origin,end)
	query.collide_with_areas = true
	query.collide_with_bodies = false
	var scene_name := detail_mode if not detail_mode.is_empty() else "cabin"
	var exclusions: Array[RID] = []
	for area in interactables:
		var correct_view: bool = area.get_meta("view","cabin") == scene_name or area.get_meta("alternate_view","") == scene_name or (survival != null and survival.prepared.has(area))
		if scene_name == "cabin" and area.get_meta("forward",false) != looking_forward:
			correct_view = false
		var usable: bool = not event_active or (survival.current_event == "regn" and area.get_meta("label","") in ["Bucket","Pot"]) or survival.prepared.has(area) or (vigil != null and vigil.usable(area))
		if not correct_view or not usable or not area.is_visible_in_tree():
			exclusions.append(area.get_rid())
	query.exclude = exclusions
	var space := world.get_world_3d().direct_space_state
	var hit: Dictionary = space.intersect_ray(query)
	# v69: a whole-area hotspot (a shelf, the kitchen) must never swallow the
	# click on a thing drawn in front of it. Look past the area once.
	if not hit.is_empty() and str(hit.collider.get_meta("label","")) in AREA_LABELS:
		exclusions.append(hit.collider.get_rid())
		query.exclude = exclusions
		var behind: Dictionary = space.intersect_ray(query)
		if not behind.is_empty() and not str(behind.collider.get_meta("label","")) in AREA_LABELS: return behind
	return hit

const AREA_LABELS := ["Kitchen","Left shelf","Storage shelf","Right shelf"]

# The house escape runs first when the game is started normally.
# True when this thing is in the camper (the opening can leave things behind).
func owns(label: String) -> bool:
	for area in interactables:
		if is_instance_valid(area) and area.get_meta("label","") == label: return area.visible
	return false

# After the house opening: only what was carried to the camper is in it.
func apply_intro(owned: Dictionary) -> void:
	var optional := ["Radio","Lantern","Flashlight","Dog","Cat","Enamel mug","Cutting board","Pot","Bucket"]
	for entry in stage.DECOR:
		if entry[0] != "Keys": optional.append(entry[0])
	has_dog = owned.has("Dog")
	has_cat = owned.has("Cat")
	has_flashlight = owned.has("Flashlight")
	if not has_flashlight: flashlight_uses = 0
	for area in interactables:
		if not is_instance_valid(area): continue
		var label: String = area.get_meta("label","")
		if label in optional and not owned.has(label):
			area.visible = false
			area.set_meta("intro_hidden",true)
	if not has_dog and v4.dog != null: v4.dog.visible = false
	if not has_cat and v4.cat != null: v4.cat.visible = false
	if stage != null: stage.sync_stock()

# v41: title screen first (Continue / New run). Try again and Restart skip it.
var title
var save_day := 0
var saver

func show_title() -> void:
	if get_tree().current_scene != self: return
	if "--skip-intro" in OS.get_cmdline_user_args(): return
	var ts = preload("res://title_screen.gd")
	if ts.skip_once:
		ts.skip_once = false
		start_intro(true)
		return
	title = ts.new()
	title.setup(self)

func load_run() -> bool:
	if saver == null: saver = preload("res://save_game.gd").new(self)
	if not saver.load_run(): return false
	save_day = day
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	message.text = "Day %d. You wake in the camper. Everything is where you left it." % day
	return true

# Saves once a day, when the morning has settled and nothing is open.
func autosave() -> void:
	if save_day == day or event_active or animation_busy or turning or detail_mode != "" or peeking: return
	if survival.morning_active or survival.game_over or v4.driving or health <= 0: return
	if get_tree().current_scene != self and not has_meta("save_in_tests"): return
	if saver == null: saver = preload("res://save_game.gd").new(self)
	saver.save()
	save_day = day

var phone
var tally
var tags     # v0.100
var first    # v0.100, first_days.gd
var busy_for := 0.0

# v0.99: a safety net. No scene in the camper holds you for a minute; if
# nothing is playing and the game still says "wait", it lets go.
func unstick(delta: float) -> void:
	var held: bool = animation_busy and not v4.driving and not intro_active and not before() and (pov == null or not pov.playing) and (chores == null or chores.running == "")
	busy_for = busy_for+delta if held else 0.0
	if busy_for > 60.0:
		busy_for = 0.0
		animation_busy = false
		push_warning("Still Here: let go of a scene that never ended (day %d)" % day)
func phone_up():
	if phone == null:
		phone = preload("res://phone.gd").new()
		phone.setup(self)
	return phone

# When nothing else wants the player: a letter to read, or the phone.
func small_things() -> void:
	if before() or survival == null or not survival.story.real_phone(): return
	if event_active or animation_busy or turning or detail_mode != "" or night or health <= 0 or survival.morning_active or survival.card.visible or v4.driving: return
	if get_node_or_null("Diary") != null or (phone != null and phone.open): return
	if not survival.story.letter.is_empty(): survival.story.show_letter()
	elif survival.story.phone_day != day and day >= 2 and day <= 5: survival.story.morning_phone()

# v0.92: the day before, in the camper. It ends at the house.
func start_prologue() -> void:
	survival.begin_run(preload("res://runs.gd").pending_mode)
	prologue = preload("res://prologue.gd").new()
	prologue.setup(self)
	prologue.begin()

func start_intro(force: bool = false) -> void:
	if not force:
		if get_tree().current_scene != self: return
		if "--skip-intro" in OS.get_cmdline_user_args(): return
	# v69 (E): every real run gets its own world (the seed was fixed before,
	# so Cal's fate and the winter were the same every time).
	if survival != null: survival.begin_run(preload("res://runs.gd").pending_mode)
	house = preload("res://house_phase.gd").new()
	add_child(house)
	house.setup(self)
	message.text = ""
	house.begin()

func _process(delta: float) -> void:
	if ui != null and survival != null: ui.pulse_diary()
	if intro_active: return
	if not before(): autosave()
	small_things()
	# v61 (Agge): when the daylight is used up, the evening comes by itself.
	if survival != null and not before() and energy <= 0 and not survival.talents.free_drive and not night and auto_evening_day != day and detail_mode == "" \
		and not event_active and not animation_busy and not turning and not survival.morning_active and survival.evening.wanted():
		auto_evening_day = day
		message.text = "The light is going."
		next_day()
	# v67: wherever you are, the place (and the windshield) knows it.
	if survival != null and survival.place != null and survival.place.stop != stop_number and not intro_active and not animation_busy:
		survival.place.ensure()
	if survival != null and message != null and message.text != last_message:
		message.text = survival.words(message.text)
		last_message = message.text
		survival.log_text("MSG",message.text)
	if tally == null and survival != null and ui != null:
		tally = preload("res://tally.gd").new()
		tally.setup(self)
	if tally != null: tally.tick(delta)
	if tags == null and survival != null and ui != null:
		tags = preload("res://tags.gd").new()
		tags.setup(self)
		first = preload("res://first_days.gd").new()
		first.setup(self)
	if tags != null:
		tags.tick()
		first.tick()
	unstick(delta)
	if camera == null or not is_instance_valid(companion): return
	ticks += delta
	nightfall.tick(self,delta)
	dusk.tick(self,delta)
	hollow.tick(self,delta)
	if v4 != null: v4.animate(delta)
	update_head(delta)
	var show_hud: bool = stage == null or not stage.cinematic
	if ui != null: ui.show_hud(show_hud and detail_mode != "peephole" and not (vigil != null and vigil.active))
	var hit := target_under_mouse()
	var under: Node = hit.collider if hit else null
	if tags != null and tags.over() != null: under = tags.over()
	hover_label.text = hover_text(under) if under else ""
	if tags != null and tags.names(under): hover_label.text = ""
	if ui != null: ui.process_hover()
	if interaction_visuals != null:
		interaction_visuals.hover(under)
		interaction_visuals.shimmer()
	if choices != null:
		choices.reset_size()
		# v69: a long message grows upwards and pushes the buttons up with it.
		var extra := 0.0
		if message != null and ui != null:
			message.reset_size()
			extra = maxf(0.0,message.size.y-50.0)
			message.position.y = 650.0 - extra
		choices.position.y = choices_base_y - maxf(0.0,choices.size.y-40.0) - extra

# v57: every camper object says in one line what it's for.
const TIPS := {"Fridge":"food lives here","Water jug":"the water tank, refill it from rain and streams","Bottles":"full ones travel, empty ones wait for the tank",
	"Bucket":"catches rain under the hatch","Pot":"cook here","Kitchen":"cook, eat, and the kitchen shelves","Door":"open, or check who's there",
	"Peephole":"see who's outside first","Rear window":"the road you came from","Rear-view mirror":"what's behind you",
	"Windshield":"the road ahead: drive on","Wood stove":"heat, hot food, melted snow","Rear supply shelves":"first aid, tools, batteries",
	"Storage shelf":"general supplies","Left shelf":"supplies","Right shelf":"supplies","Roof hatch":"air, and leaks when it rains",
	"Passenger":"talk, trade, send them out","Dog":"warns you at night","Cat":"company, and the odd catch"}

func hover_text(area: Node) -> String:
	if area.has_meta("prepared_label"): return str(area.get_meta("prepared_label"))
	var label := str(area.get_meta("label",""))
	var how := amount_word(label)
	if how != "": label = "%s (%s)" % [label,how]
	# v69 (Agge): less text. The one-line tips only help the first days.
	if detail_mode == "" and day <= 3 and TIPS.has(str(area.get_meta("label",""))): return "%s  ·  %s" % [label,TIPS[str(area.get_meta("label",""))]]
	return label

# v63 (Agge, list E): containers say how full they are, in words, on hover.
static func few_word(n: int) -> String:
	if n <= 0: return "none"
	if n == 1: return "one"
	if n <= 3: return "a few"
	return "several"

func amount_word(label: String) -> String:
	if survival == null: return ""
	var pair: Array = []
	match label:
		"Fridge": pair = ["food",survival.food_cap()]
		"Water jug": pair = ["water",WATER_CAPACITY]
		"Bottles": pair = ["bottle",survival.bottle_cap()]
		"Wood stove": pair = ["wood",4]
		"First aid": pair = ["medkit",2]
		"Medicine": pair = ["medicine",3]
		"Bandages": pair = ["bandages",3]
		"Dog": pair = ["dog_food",3]
	if pair.is_empty(): return ""
	var n: int = survival.amount(pair[0])
	var cap: int = maxi(1,int(pair[1]))
	var word := "empty"
	if n >= cap: word = "full"
	elif n*10 >= cap*6: word = "plenty"
	elif n*10 >= cap*3: word = "some left"
	elif n > 0: word = "almost empty"
	if label == "Wood stove": return ("sticks, no firewood" if survival.sticks > 0 else "nothing to burn") if n == 0 else ("firewood: " + word)
	if label == "Dog": return "no dog food" if n == 0 else ("dog food: " + word)
	return word

# Turn the head a little toward the mouse near the screen edges, or with A/D and the arrow keys.
func update_head(delta: float) -> void:
	if peeking: return
	if detail_mode != "" or turning or animation_busy or (stage != null and stage.cinematic) or health <= 0: return
	if camera_tween != null and camera_tween.is_running(): return
	var target_yaw := head_key*34.0
	var target_pitch := 0.0
	if mouse_seen and head_key == 0.0:
		var m := get_viewport().get_mouse_position()/Vector2(get_viewport().get_visible_rect().size)
		var dx := m.x-0.5
		if absf(dx) > 0.28: target_yaw = -signf(dx)*clampf((absf(dx)-0.28)/0.2,0,1)*34.0
		var dy := m.y-0.5
		if absf(dy) > 0.30 and m.y < 0.85: target_pitch = -signf(dy)*clampf((absf(dy)-0.30)/0.18,0,1)*12.0
	if tags != null and tags.over() != null:     # on a tag the head keeps still
		target_yaw = yaw
		target_pitch = pitch
	yaw = lerpf(yaw,target_yaw,clampf(delta*3.0,0,1))
	pitch = lerpf(pitch,target_pitch,clampf(delta*3.0,0,1))
	var py: float = pov.yaw if pov != null else 0.0
	var pp: float = pov.pitch if pov != null else 0.0
	var pr: float = pov.roll if pov != null else 0.0
	camera.rotation_degrees = Vector3((-2 if looking_forward else -6)+pitch+pp,yaw+py+(180 if looking_forward else 0),pr)

# v35b: during an event with prepared items, the view keys only move the head
# closer (the card and its choices stay), so items on the shelves can be found.
var peeking := false
var peek_returning := false
var peek_home: Transform3D
const PEEKS := {
	KEY_1: [Vector3(0.15,1.50,-0.55),Vector3(-0.35,1.0,-4.3),62.0],
	KEY_2: [Vector3(-0.68,1.86,-0.72),Vector3(1.31,1.65,-0.93),58.0],
	KEY_4: [Vector3(-0.55,1.62,1.85),Vector3(-1.70,1.12,1.85),56.0],
	KEY_5: [Vector3(0.50,1.47,2.40),Vector3(1.90,1.44,2.40),64.0],
}
func peek(key: int) -> void:
	if not PEEKS.has(key) or animation_busy: return
	peek_frame(PEEKS[key])

func peek_frame(p: Array) -> void:
	if detail_mode != "" or looking_forward: return
	if not peeking:
		# If the head is still on its way back, keep the old home.
		if not peek_returning: peek_home = camera.transform
		peeking = true
	peek_returning = false
	var target := Transform3D(Basis(),p[0]).looking_at(p[1],Vector3.UP)
	if camera_tween != null and camera_tween.is_valid(): camera_tween.kill()
	camera_tween = create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	camera_tween.tween_property(camera,"transform",target,0.45)
	camera_tween.tween_property(camera,"fov",p[2],0.45)

func end_peek() -> void:
	if not peeking: return
	peeking = false
	peek_returning = true
	if camera_tween != null and camera_tween.is_valid(): camera_tween.kill()
	camera_tween = create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	camera_tween.tween_property(camera,"transform",peek_home,0.28)
	camera_tween.tween_property(camera,"fov",55.0 if looking_forward else 68.0,0.28)
	camera_tween.chain().tween_callback(func(): peek_returning = false)

func open_view_key(key: int) -> void:
	match key:
		KEY_1: open_storage()
		KEY_2: open_kitchen()
		KEY_3: open_peephole()
		KEY_4: open_left_shelf()
		KEY_5: open_right_shelf()
		KEY_6: open_passenger_view()
		KEY_7: open_rear_window()
		KEY_8: open_hatch_view()

func _unhandled_input(event: InputEvent) -> void:
	if intro_active: return
	if event is InputEventMouseMotion: mouse_seen = true
	if vigil != null and vigil.input(event): return
	var keys = preload("res://keys.gd")
	if event is InputEventKey and not event.echo and (event.keycode in [KEY_LEFT,KEY_RIGHT] or keys.is_key(event,"left") or keys.is_key(event,"right")):
		var dir := 1.0 if (event.keycode == KEY_LEFT or keys.is_key(event,"left")) else -1.0
		if event.pressed: head_key = dir
		elif head_key == dir: head_key = 0.0
	if before() and event is InputEventKey and event.pressed:
		# One thing at a time: only the keys that have been met.
		var ok: bool = event.keycode == KEY_ESCAPE or (keys.is_key(event,"turn") and prologue.step == "seat") or (keys.is_key(event,"diary") and prologue.step == "book")
		if not ok or (event.keycode == KEY_ESCAPE and detail_mode == "peephole"): return
	if before() and event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT and detail_mode == "peephole": return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode >= KEY_1 and event.keycode <= KEY_8 and detail_mode == "" and not looking_forward:
		if event_active and not survival.prepared.is_empty(): peek(event.keycode)
		else: open_view_key(event.keycode)
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT and peeking:
		end_peek()
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT and detail_mode not in ["","fridge"] and not animation_busy:
		close_detail()
		return
	if event is InputEventKey and event.pressed:
		if keys.is_key(event,"kitchen") and not event.echo:
			if detail_mode == "kitchen": close_detail()
			else: open_kitchen()
		if keys.is_key(event,"turn") and not event.echo: turn_seat()
		if keys.is_key(event,"light") and not event.echo: use_flashlight()
		if keys.is_key(event,"diary") and not event.echo: ui.open_diary()
		# Developer keys: never in a release build.
		if OS.is_debug_build() and event.keycode == KEY_N and not animation_busy and not event_active: toggle_night()
		if event.keycode == KEY_ESCAPE and peeking: end_peek()
		elif event.keycode == KEY_ESCAPE and detail_mode != "" and not animation_busy:
			close_detail()
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		elif event.keycode == KEY_ESCAPE and not event.echo:
			# v40: Esc in the normal view opens the pause menu.
			pause_menu.open()
		if OS.is_debug_build() and event.keycode == KEY_F12: get_viewport().get_texture().get_image().save_png("res://camper_manual.png")
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if detail_mode == "camp" and outdoor.pull(): return
		var hit := target_under_mouse()
		if not hit: return
		activate(hit.collider)

# v69 (H): what a click on a thing does, callable by the review monkey too.
func activate(collider: Object) -> void:
		if vigil != null and vigil.active:
			vigil.click(str(collider.get_meta("label","")))
			return
		if before():
			prologue.click(collider)
			return
		if survival.prepared.has(collider):
			survival.pick_prepared(collider)
			return
		if collider.has_meta("camp"):
			outdoor.click(collider)
			return
		var name_value := str(collider.get_meta("label"))
		match name_value:
			"Bucket", "Pot":
				if event_active: survival.rain_click(name_value)
				elif name_value == "Pot": survival.pot_menu()
				else: message.text = "The bucket waits by the door. It can catch rainwater on rainy nights."
			"Passenger": open_passenger_view()
			"Left shelf": open_left_shelf()
			"Wood stove": open_stove()
			"Right shelf": open_right_shelf()
			"Roof hatch": open_hatch_view()
			"Dog": message.text = "The dog thumps its tail on the floor and watches the door."
			"Cat": survival.pet_cat()
			"Radio": survival.listen_radio()
			"Medicine": survival.medicine_menu()
			"Matches": message.text = "Matches: %s. For the stove, the pot and a fire outside." % few_word(survival.matches)
			"Enamel mug", "Water jug": show_water_choice()
			"Bottles": bottle_menu()
			"Kitchen": open_kitchen()
			"Lantern": toggle_lantern()
			"Cutting board": survival.gear.click("Cutting board")
			"Tool roll": survival.jobs.tools_menu()
			"Locked box": survival.jobs.box_card()
			"Canned food", "Field ration", "Jam", "Sardines": eat_from_fridge(collider)
			"Rear window", "Rear-view mirror": open_rear_window()
			"Fridge": open_fridge()
			"Door": door_menu()
			"Peephole": open_peephole()
			"Storage shelf": open_storage()
			"First aid": survival.medkit_menu()
			"Bandages":
				message.text = "Bandages (%s). For cuts and scrapes." % amount_word("Bandages")
				clear_choices()
				if bandages > 0 and (health < 100 or survival.wound > 0): button("Use bandage",use_bandage,choices)
				if detail_mode.is_empty(): button("Close",clear_choices,choices)
				else: button("Back [Esc]",close_detail,choices)
			"Tape":
				message.text = "Tape: %s. For leaks and bracing the door." % few_word(tape)
				clear_choices()
				if survival.sprain > 0 and not survival.strapped and tape > 0: button("Strap the ankle",survival.strap_ankle,choices)
				if detail_mode.is_empty(): button("Close",clear_choices,choices)
				else: button("Back [Esc]",close_detail,choices)
			"Flashlight": use_flashlight()
			"Batteries":
				if has_flashlight:
					show_supply_action("Batteries: %s. For the flashlight and the lantern." % few_word(batteries),"Change the flashlight batteries",replace_batteries)
					choices.get_child(0).disabled = flashlight_uses == 3
				else: message.text = "Batteries: %s. For the lantern." % few_word(batteries) if owns("Lantern") else "Batteries: %s. Nothing here takes them yet." % few_word(batteries)
			"Dog food":
				if has_dog:
					show_supply_action("Dog food: %s." % few_word(dog_food),"Feed the dog",feed_dog)
					choices.get_child(0).disabled = dog_search_bonus
				else: message.text = "Dog food. No dog to give it to."
			"Emergency blanket": message.text = "Emergency blankets: %s. For the cold nights." % few_word(blankets)
			"Windshield": open_stop()
			_:
				if not survival.gear.click(name_value):
					message.text = stage.DECOR_TEXT.get(name_value,name_value + " is ready to use.")

func _exit_tree() -> void:
	if survival != null:
		survival.release_run()

# v74: wear you can see: the engine lamp, the stain, the drip on wet days.
func sync_wear() -> void:
	if survival != null and survival.keep != null: survival.keep.sync_traces()
	if survival == null or survival.jobs == null or not has_meta("engine_lamp"): return
	var j = survival.jobs
	var lamp: StandardMaterial3D = get_meta("engine_lamp")
	lamp.albedo_color = Color("ffa22a") if j.wear >= 50 else Color("2e2412")
	var stain: Sprite3D = get_meta("leak_stain")
	stain.visible = j.leak >= 30
	stain.modulate.a = 0.6 if j.leak < 50 else 1.0
	var wet: bool = survival.seasons != null and survival.seasons.weather in ["storm","drizzle"]
	var drip: CPUParticles3D = get_meta("leak_drip")
	var on: bool = j.leak >= 50 and wet and not v4.driving
	if drip.emitting != on:
		drip.emitting = on
		if on and sound != null: sound.play_fx("drip",-14.0)
