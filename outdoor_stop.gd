extends Node
# Still Here v35: setting up camp outside. From the door you can spend 1 energy
# to set up camp; then you step out into a fixed outdoor view (no walking, as
# in DSWTF) with a fire ring in the middle and a background that changes from
# stop to stop: a lake with a dock, mountains with a creek, an abandoned
# farmhouse, or deep woods. Click things to use them: dry branches become
# firewood, the fire cooks raw meat, boils lake water and warms you, the lake
# and the creek give water, the dock is for fishing (the rod from the house
# makes it much better). Every action makes noise or smoke, and sooner or
# later something comes out of the trees.
# Art from the ChatGPT list (art/bg_lake_dusk.png, fire_flames_sheet.png,
# fishing_rod.png, fish_*.png ...) is used automatically when the file exists.

const ORIGIN := Vector3(-300,0,0)
const EYE := Vector3(0,1.62,0)
const FIRE := Vector3(0,0,4.4)
const SHORE_Z := 11.0
const WATER_Y := -0.12
const DOCK_X := Vector2(2.6,3.7)
const DOCK_END := 17.5
const DOCK_Y := 0.26
const KINDS := ["lake","mountains","house","woods","roadside","campground"]
const KIND_TEXT := {
	"lake":"Cold air. Water lapping somewhere.",
	"mountains":"Cold air. Running water, close.",
	"house":"Cold air. A door creaks in the wind.",
	"woods":"Cold air. Only the wind in the spruce.",
	"roadside":"Cold air. Wind along an empty road.",
	"campground":"Cold air. A tent flap, slapping.",
}

var h
const HousePhase = preload("res://house_phase.gd")
var hp: HousePhase   # used only for its block helpers and the zombie model
var tex
var font: Font
var rng := RandomNumberGenerator.new()
var root: Node3D
var kind_roots := {}
var kind := "lake"
var fauna := preload("res://fauna.gd").new()   # v89: the animals around the camp
var built := false
var active := false
var camera: Camera3D

var camp_day := -1
var camp_stop := -99
var closed_day := -1   # chased in: no more camp today
var fire_lit := false
var fire_day := -1
var sat_day := -1
var searched_house := -99
var snare_set_day := -1   # checked the next morning
var report: Array = []

var spots: Array = []     # hotspot areas in the camp (cleared per kind)
var branch_areas: Array = []
var last_stock_stop := -999
var threat := 0.0
var threat_limit := 4.0
var look_yaw := 0.0

var zombie: Node3D
var zparts := {}
var zstate := "hidden"
var zclock := 0.0
var zgroan: AudioStreamPlayer3D
var ztarget := Vector3.ZERO

var fire_node: Node3D
# Agge 2026-12-17: each camp is a little different. Same fire, same stations,
# but who sat here before left different seats and leftovers.
var camp_variants: Array = []   # [[nodes...], ...]
var camp_variant := 0
var fire_light: OmniLight3D
var fire_sprite: Sprite3D
var flames: CPUParticles3D
var embers: CPUParticles3D
var smoke: CPUParticles3D
var wood_pile: Node3D
var crackle: AudioStreamPlayer3D
var lapping: AudioStreamPlayer
var splash: AudioStreamPlayer
var fire_frame := 0.0

var rod: Node3D
var line: MeshInstance3D
var bobber: Node3D
var fishing := false
var casting := false       # the line is in the air, or a catch is being shown
var float_y := WATER_Y
const ROD_TIP := Vector3(0,0,-1.85)
var returning := false

# No hover or clicks on camp spots while fishing or walking back.
func busy() -> bool:
	return fishing or returning
var fish_clock := 0.0
var bite_at := -1.0
var bite_window := 0.0
var bites_left := 0

var water_mat: ShaderMaterial
var creek_mat: ShaderMaterial
var bank_materials := []
var mounds := []
var shore := []
var cover_materials := []
var approach
var terrain := preload("res://terrain.gd").new()   # v0.94: the lie of the land
var rig: Node3D          # v0.94: the camper, seen from outside
var snow_tops := []
var summer_cover := []
var grass_mat: StandardMaterial3D
var saved := {}
var fade_layer: CanvasLayer
var fade: ColorRect
var bite_label: Label

func setup(host) -> void:
	h = host
	rng.seed = 5501
	tex = load("res://textures.gd")
	font = load("res://fonts/PixelifySans.ttf")

# ---------------------------------------------------------------- art

func art(key: String) -> Texture2D:
	if h.stage != null:
		var t: Texture2D = h.stage.load_picture(key)
		if t != null: return t
	return null

# Placeholder rod until art/fishing_rod.png exists: a fibreglass rod with a cork
# grip and a reel, 12 x 96 pixels, drawn in the camper palette.
static func rod_placeholder() -> Texture2D:
	var img := Image.create(16,96,false,Image.FORMAT_RGBA8)
	img.fill(Color(0,0,0,0))
	for y in 96:
		var x := 7 if y > 18 else 6+int(y/20.0)
		img.set_pixel(x,y,Color("3c3a35"))
		img.set_pixel(x+1,y,Color("57534a") if y > 30 else Color("4a4741"))
		if y > 50: img.set_pixel(x-1,y,Color("2a2825"))
		if y % 13 == 4 and y < 70:
			img.set_pixel(x-1,y,Color("b9bcb6"))
			img.set_pixel(x+2,y,Color("b9bcb6"))
	for y in range(76,94):
		for x in range(5,11): img.set_pixel(x,y,Color("a8804e") if (x+y) % 3 else Color("8a653a"))
	for y in range(64,74):
		for x in range(1,7): img.set_pixel(x,y,Color("6f7a7c") if y in [64,73] or x in [1,6] else Color("9aa3a1"))
	img.set_pixel(3,68,Color("2a2825"))
	img.set_pixel(4,68,Color("2a2825"))
	for y in range(94,96):
		for x in range(6,10): img.set_pixel(x,y,Color("2a2825"))
	return ImageTexture.create_from_image(img)

# ---------------------------------------------------------------- build

func build() -> void:
	built = true
	terrain.setup(self)
	root = Node3D.new()
	root.name = "Camp"
	root.position = ORIGIN
	h.world.add_child(root)
	hp = preload("res://house_phase.gd").new()
	hp.h = h
	hp.tex = tex
	hp.root = root
	hp.font = font
	add_child(hp)
	hp.build_materials()
	build_common()
	# v71: the road you came along and the track you turned in on.
	approach = preload("res://approach_road.gd").new()
	approach.build(self)
	# Continue the treeline around the cabin's nose beyond the existing clearing.
	var border_rng:=RandomNumberGenerator.new()
	border_rng.seed=291
	for row in 2:
		for j in 9:
			var at:=Vector3(-15-row*6+border_rng.randf_range(-1,1),0,-8+j*2.15)
			# Thin the border in the windshield sightline.
			if j>=5: at.x-=1.8*(j-4)
			plant(TREE_TYPES[(j+row*3)%TREE_TYPES.size()],at,border_rng.randf_range(7,12))
	build_rig()
	build_fire_ring()
	wreck = more.wreck(self)
	wreck_spot = spot("Wreck",Vector3(9,0.7,3),Vector3(3.4,1.3,3.4),"Look it over")
	var fire_spot := spot("Campfire",FIRE+Vector3(0,0.35,0),Vector3(1.7,0.8,1.7),"Fire")
	fire_spot.set_meta("outline_root",fire_node)
	for k in KINDS:
		var r := Node3D.new()
		r.name = k
		root.add_child(r)
		kind_roots[k] = r
		hp.root = r
		call("build_" + k)
		dusk_woods.dress(self,k,r)
		preload("res://verge.gd").dress(self,k)
	hp.root = root
	# v0.93: what this stop has on the horizon and right behind the camper.
	outlook = preload("res://outlook.gd").new()
	outlook.build(self)
	grove.flock(root)
	fauna.setup(self)
	build_zombie()
	build_rod()
	root.add_child(line)
	root.add_child(bobber)
	build_sounds()
	build_overlay()
	root.visible = false
	for area in spots: area.visible = false

# The same spot, lifted to where the ground is there.
func on_ground(k: String, at: Vector3) -> Vector3:
	return at+Vector3(0,terrain.height(k,at.x,at.z),0)

# v0.94: the camper you came out of, the same one that stood on the gravel at
# home, parked exactly where the inside says it is. Only there when you are
# outside; from the inside you are in it.
func build_rig() -> void:
	rig = Node3D.new()
	rig.name = "Rig"
	root.add_child(rig)
	hp.root = rig
	hp.build_camper(Vector3.ZERO)
	hp.root = root
	var pose := parking_pose()
	var hinge: Node3D = h.get_meta("side_door")
	var threshold: Vector3 = hinge.position+hinge.get_child(0).position
	# The model's cab points along -x and its door is on +z, 0.7 ahead of the
	# middle; the inside has the cab on +z and the door on +x.
	var middle := Vector3(threshold.x-1.15,-STEP_HEIGHT,threshold.z-0.7)
	rig.transform = Transform3D(pose.basis*Basis(Vector3(0,0,-1),Vector3.UP,Vector3(1,0,0)),pose*middle-ORIGIN)
	for body in rig.find_children("*","StaticBody3D",true,false): body.queue_free()
	# The door stands folded back against the side, and the light is on inside.
	for n in rig.get_children():
		if absf(n.position.x+1.12) < 0.01 and absf(n.position.z-1.18) < 0.01: n.rotation_degrees.y = -84
	var warm := func(hex: String) -> StandardMaterial3D:
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(hex)
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		return m
	var face := 1.15+0.03
	for spec in [[Vector3(-0.7,1.4,face),Vector3(0.78,1.94,0.02),"3a2114"],[Vector3(-0.7,1.92,face+0.004),Vector3(0.78,0.9,0.02),"4b2b18"],
			[Vector3(-0.92,1.75,face+0.008),Vector3(0.30,0.66,0.02),"6e1f1c"],[Vector3(-0.55,2.18,face+0.008),Vector3(0.44,0.05,0.02),"f0c27a"],
			[Vector3(-0.55,1.16,face+0.008),Vector3(0.46,0.05,0.02),"59705f"],[Vector3(-0.7,0.62,face+0.008),Vector3(0.78,0.36,0.02),"2a170e"]]:
		hp.bx(spec[0],spec[1],warm.call(spec[2]),rig)
	var glow := OmniLight3D.new()
	glow.light_color = Color("ffcf8f")
	glow.light_energy = 0.9
	glow.omni_range = 4.0
	glow.position = Vector3(-0.7,2.3,1.75)
	rig.add_child(glow)
	rig.visible = false

func plant(key: String, foot: Vector3, height: float, tint: Color = Color.WHITE) -> Sprite3D:
	var t := art(key)
	if t == null: return null
	var s: Sprite3D = hp.sprite_at(t,foot,height)
	grove.register(s,key,tint)
	return s

var dusk_woods := preload("res://dusk_woods.gd").new()
var grove := preload("res://grove.gd").new()
var light_weather := ""
var light_winter := false
var light_night := false
const TREE_TYPES := ["forest_tree_spruce_dense", "forest_tree_birch_cluster",
	"forest_tree_spruce_dense", "forest_tree_spruce_tall", "forest_tree_pine_bent",
	"forest_tree_spruce_dense", "forest_tree_balsam_sapling", "forest_tree_spruce_dense"]

func trees_at(points: Array, lo: float, hi: float) -> void:
	for i in points.size():
		var p: Vector2 = points[i]
		var key: String = TREE_TYPES[i % TREE_TYPES.size()]
		var height := rng.randf_range(lo,hi)
		if key.ends_with("sapling"): height *= 0.53
		elif key.ends_with("cluster"): height *= 0.83
		var tree := plant(key,Vector3(p.x,0,p.y),height)
		if tree == null: continue
		# The source art already contains branch shading. Billboard normals
		# follow the viewer, so direct lighting would change as the player turns.
		tree.shaded = false
		tree.flip_h = i % 3 == 2

func scatter(keys: Array, count: int, area: Rect2, scale_lo: float = 0.8, scale_hi: float = 1.2) -> void:
	# v64: tall grass from Codex' set mixed into every scatter.
	if art("forest_grass_tall") != null and not "forest_grass_tall" in keys: keys = keys + ["forest_grass_tall"]
	var heights := {"forest_grass_tall":0.55,"fern":0.7,"dry_grass":0.45,"brown_mushrooms":0.14,"white_flowers":0.2,"gray_rock":0.35,"mossy_rock":0.4,"pine_boughs":0.25,"amanita_mushrooms":0.18,"reeds":1.0}
	for i in count:
		var key: String = keys[i % keys.size()]
		var at := Vector3(rng.randf_range(area.position.x,area.end.x),0,rng.randf_range(area.position.y,area.end.y))
		if absf(at.x) < 1.6 and at.z < 7.5: continue   # keep the fire clear
		plant(key,at,heights.get(key,0.5)*rng.randf_range(scale_lo,scale_hi))

func build_common() -> void:
	var grass := mat(tex.grass(),0.55)
	grass.albedo_color = Color(0.78,0.82,0.74)
	grass_mat = grass
	cover_materials.append(grass)
	var ash := hp.cyl(FIRE+Vector3(0,0.006,0),0.42,0.012,hp.flat("2b2724"))
	(ash.mesh as CylinderMesh).radial_segments = 12
	var r := RandomNumberGenerator.new()
	r.seed = 66
	var pebble := hp.flat("77746c")
	for i in 18:
		var pb := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = r.randf_range(0.025,0.06)
		sm.height = sm.radius*1.2
		sm.radial_segments = 5
		sm.rings = 3
		pb.mesh = sm
		pb.material_override = pebble if i % 3 else hp.flat("5e5b54")
		pb.position = Vector3(r.randf_range(-3,3),0.0,r.randf_range(0.2,3.5))
		hp.root.add_child(pb)

func water_plane(z0: float, depth: float, width: float) -> void:
	if water_mat == null:
		water_mat = ShaderMaterial.new()
		water_mat.shader = preload("res://water.gdshader")
		water_mat.set_shader_parameter("shore_z",SHORE_Z)
	var plane := MeshInstance3D.new()
	var mesh := PlaneMesh.new()
	mesh.size = Vector2(width,depth)
	mesh.subdivide_width = int(width*0.5)
	mesh.subdivide_depth = int(depth*0.5)
	plane.mesh = mesh
	plane.material_override = water_mat
	plane.position = Vector3(0,WATER_Y,z0+depth*0.5)
	hp.root.add_child(plane)

# Running water: faster ripples, flowing one way, with foam streaks.
func creek_material() -> ShaderMaterial:
	if creek_mat == null:
		creek_mat = ShaderMaterial.new()
		creek_mat.shader = preload("res://water.gdshader")
		creek_mat.set_shader_parameter("flow",Vector2(-0.9,0.0))
		creek_mat.set_shader_parameter("creek",1.0)
		creek_mat.set_shader_parameter("chop",1.5)
		creek_mat.set_shader_parameter("ripple_scale",1.6)
		creek_mat.set_shader_parameter("swell",0.35)
		creek_mat.set_shader_parameter("chop",1.1)
		creek_mat.set_shader_parameter("shallow",Color(0.24,0.33,0.31))
	return creek_mat

func build_lake() -> void:
	# Mud at the waterline, the water, a dock to the right, the far shore.
	water_plane(SHORE_Z-1.6,81.6,160)
	var boards := mat(tex.boards("6e5a44"),1.4)
	snow_tops.append(boards)
	var posts := hp.flat("3a3128")
	var z := SHORE_Z-0.8
	while z < DOCK_END:
		var board := hp.bx(Vector3((DOCK_X.x+DOCK_X.y)*0.5,DOCK_Y-0.03,z+0.2),Vector3(DOCK_X.y-DOCK_X.x,0.06,0.34),boards)
		board.rotation_degrees.y = rng.randf_range(-2,2)
		z += 0.4
		if absf(z-15.2) < 0.2: z += 0.4
	# Beams support the planks across the broken section.
	for x in [DOCK_X.x+0.17,DOCK_X.y-0.17]:
		hp.bx(Vector3(x,DOCK_Y-0.13,13.98),Vector3(0.1,0.14,7.56),posts)
	for zz in [SHORE_Z,13.5,15.6,DOCK_END-0.1]:
		for x in [DOCK_X.x-0.085,DOCK_X.y+0.085]:
			hp.bx(Vector3(x,-0.095,zz),Vector3(0.14,1.11,0.14),posts)
		hp.bx(Vector3(3.15,0.012,zz),Vector3(1.13,0.096,0.13),posts)
	# Dock ladder on the water side, away from the fishing spot.
	var zinc:=hp.flat("696e65")
	var cord:=hp.flat("81684b")
	for zz in [14.25,14.83]:
		hp.bx(Vector3(3.84,.04,zz),Vector3(.05,1.26,.05),zinc)
		hp.bx(Vector3(3.69,.67,zz),Vector3(.35,.05,.05),zinc)
		hp.bx(Vector3(3.54,.46,zz),Vector3(.05,.4,.05),zinc)
	for i in 4:
		hp.bx(Vector3(3.84,.18-i*.23,14.54),Vector3(.065,.045,.58),zinc)
	for zz in [13.5,15.6,DOCK_END-.1]:
		for i in 3: hp.bx(Vector3(2.515,.35+.029*i,zz),Vector3(.17,.022,.17),cord)
	for j in 2:
		var start:float=[13.5,15.6][j]
		var span:float=[2.1,1.8][j]
		for i in 6:
			var t:float=(i+.5)/6.
			var rope:=hp.bx(Vector3(2.515,.391-.178*sin(t*PI),start+t*span),Vector3(.031,.031,span/6.+.019),cord)
			rope.rotation.x=atan(.178*PI*cos(t*PI)/span)
	# v67: the far shore is a painted plate: low peaks, two wooded ridges.
	var shore := preload("res://backdrops.gd").make("lake",11)
	backdrop(shore,95)
	grove.lake(hp.root,shore,WATER_Y)
	for i in 16:
		var x := -16.0+i*2.0+rng.randf_range(-0.5,0.5)
		if x > DOCK_X.x-0.8 and x < DOCK_X.y+0.8: continue
		if x > -2.6 and x < -0.6: continue   # the filling spot stays open
		plant("shore_reeds_tall" if art("shore_reeds_tall") != null else "reeds",Vector3(x,0,SHORE_Z+0.2),rng.randf_range(0.8,1.25))
	for spec in [[Vector3(-2.2,0,SHORE_Z+0.05),0.32],[Vector3(-0.9,0,SHORE_Z+0.1),0.26]]: plant("mossy_rock",spec[0],spec[1])
	var pad_mat := hp.flat("3f5a3a")
	for i in 10:
		var at := Vector3(rng.randf_range(-12,12),WATER_Y+0.015,SHORE_Z+rng.randf_range(1.5,6))
		if at.x > DOCK_X.x-1 and at.x < DOCK_X.y+1: continue
		var pad := hp.cyl(at,rng.randf_range(0.15,0.28),0.01,pad_mat)
		(pad.mesh as CylinderMesh).radial_segments = 7
		summer_cover.append(pad)
	# An upside-down rowboat on the bank.
	# v64: an upside-down rowboat on the bank: a painted hump with a keel.
	var hull := hp.flat("6a3b2c")
	snow_tops.append(hull)
	var boat := hp.prism(Vector3(-6.6,0.22,SHORE_Z-1.3),Vector3(1.05,0.44,3.0),hull,14)
	for side in [-1,1]:
		for i in 2:
			var offset := Vector3(side*(0.37-i*0.15),0.157+i*0.123,0).rotated(Vector3.UP,deg_to_rad(14))
			var rib := hp.bx(Vector3(-6.6,0,SHORE_Z-1.3)+offset,Vector3(0.049,0.036,2.99),hp.flat("454e44"))
			rib.rotation_degrees.y = 14
	var keel := hp.bx(Vector3(-6.6,0.45,SHORE_Z-1.3),Vector3(0.06,0.04,3.0),hp.flat("2c3a33"))
	keel.rotation_degrees.y = 14
	hp.bx(Vector3(-6.6,0.02,SHORE_Z-1.3),Vector3(1.12,0.05,3.05),hp.flat("6b5d48")).rotation_degrees.y = 14
	trees_at([Vector2(-13,2),Vector2(-16,4.5),Vector2(-14.6,7.3),Vector2(9.5,2.5),Vector2(11.5,6.5),Vector2(8.6,9.4),Vector2(-14,0),Vector2(14,0.5)],6,9)
	scatter(["fern","dry_grass","gray_rock","white_flowers"],14,Rect2(-9,1,18,9))
	# v64: Codex' cattails and round stones along the waterline.
	for i in 6:
		var x := -12.0+i*4.6+rng.randf_range(-0.8,0.8)
		if x > DOCK_X.x-1.0 and x < DOCK_X.y+1.0: continue
		if x > -3.0 and x < -0.2: continue
		plant("forest_cattails_clump",Vector3(x,0,SHORE_Z-0.1),rng.randf_range(0.9,1.3))
	for i in 4: plant("forest_rocks_round",Vector3(rng.randf_range(-10,10),0,SHORE_Z-0.9+rng.randf_range(-0.4,0.2)),rng.randf_range(0.25,0.4))
	spot("Lake shore",Vector3(-1.6,0.3,SHORE_Z+0.3),Vector3(2.0,0.7,1.2),"Fill water")
	berries()
	spot("Dock",Vector3((DOCK_X.x+DOCK_X.y)*0.5,0.4,15.0),Vector3(1.2,0.6,5.0),"Fish")
	branch(Vector3(-4.6,0,6.6)); branch(Vector3(5.4,0,7.6)); branch(Vector3(-4.9,0,8.65))

func build_mountains() -> void:
	# Peaks far off, a creek across the clearing, scrubby spruce.
	# v67 (Agge): real mountains, painted as pixel art: snow, lit and shaded
	# faces, haze at their feet, a forested foothill line in front.
	backdrop(preload("res://backdrops.gd").make("mountains",7),120)
	# The creek: a band of water with stones along both banks.
	var creek := MeshInstance3D.new()
	var mesh := PlaneMesh.new()
	mesh.size = Vector2(70,3.4)
	mesh.subdivide_width = 140
	mesh.subdivide_depth = 4
	creek.mesh = mesh
	creek.material_override = creek_material()
	creek.position = Vector3(0,terrain.CREEK_Y,10.2)
	hp.root.add_child(creek)
	# v62: Codex' creek stones in among the plain rocks.
	if art("creek_rocks") != null:
		for i in 7: plant("creek_rocks" if i % 2 else ("creek_rocks_alt" if art("creek_rocks_alt") != null else "creek_rocks"),Vector3(-9.0+i*3.0+rng.randf_range(-0.6,0.6),0,10.2+(1.25 if i % 2 else -1.25)),rng.randf_range(0.3,0.45))
	# Shelves of stone along the banks. Leave the water collection spot open.
	var banks := [-10.2,-7.2,-4.6,-2.8,3.8,5.1,8.2,10.1]
	for i in 26:
		var group := i % banks.size()
		var x := float(banks[group])+rng.randf_range(-0.65,0.65)
		var z := 10.2+(1.1 if group % 2 else -1.1)+rng.randf_range(-0.38,0.41)
		var size := rng.randf_range(0.16,0.38)
		plant("gray_rock" if i % 3 else "mossy_rock",Vector3(x,0,z),size if i<8 else size*0.49)
		if i<8:
			plant("forest_cattails_clump" if i%3 else "forest_grass_tall",Vector3(x+0.32,0,z+0.14),0.38+size)
	var tree_points: Array = []
	for i in 14: tree_points.append(Vector2(-22.0+i*3.4+rng.randf_range(-1,1),rng.randf_range(15,26)))
	tree_points.append_array([Vector2(-9,3),Vector2(-11.5,7),Vector2(10,4),Vector2(12,8)])
	trees_at(tree_points,5,8)
	scatter(["dry_grass","gray_rock","dry_grass","pine_boughs"],16,Rect2(-9,1,18,8))
	# Agge 2026-12-17: the creek gets a fallen log across it and stepping stones,
	# so it reads as moving water and not a lake edge.
	var wet := hp.flat("4a4740")
	bank_materials.append(wet)
	for i in 5:
		var st := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = rng.randf_range(0.17,0.24)
		sm.height = sm.radius*1.1
		sm.radial_segments = 7
		sm.rings = 3
		st.mesh = sm
		st.material_override = wet
		st.position = Vector3(-0.5+rng.randf_range(-0.15,0.15),terrain.CREEK_Y+0.02,9.05+i*0.55)
		st.scale = Vector3(1.3,0.7,1.0)
		hp.root.add_child(st)
	var trunk := hp.cyl(Vector3(-2.8,0.16,10.2),0.22,5.2,hp.flat("4e3f2e"),Vector3(90,12,0))
	trunk.name = "creek_log"
	spot("Creek",Vector3(1.2,-0.05,10.2),Vector3(3.0,0.5,1.6),"Fill water")
	branch(Vector3(-4.2,0,7.4)); branch(Vector3(5.0,0,6.2)); branch(Vector3(3.4,0,7.8))
	footbridge()

# Four planks on two logs, one plank gone and the rail hanging.
func footbridge() -> void:
	var plank := mat(tex.boards("6a5743"),1.3)
	snow_tops.append(plank)
	var beam := hp.flat("41362b")
	var at := Vector3(5.6,0,terrain.creek_mid(5.6))
	for side in [-0.42,0.42]: hp.bx(at+Vector3(side,0.0,0),Vector3(0.14,0.16,4.6),beam)
	for i in 14:
		if i in [5,6,10]: continue
		var b := hp.bx(at+Vector3(0,0.10,-2.1+i*0.32),Vector3(1.12,0.05,0.27),plank)
		b.rotation_degrees = Vector3(0,rng.randf_range(-3,3),rng.randf_range(-1.5,1.5))
	for z in [-2.0,-0.2,1.9]: hp.bx(at+Vector3(-0.56,0.5,z),Vector3(0.08,0.9,0.08),beam)
	hp.bx(at+Vector3(-0.56,0.9,-1.1),Vector3(0.06,0.07,1.9),plank)
	hp.bx(at+Vector3(-0.56,0.55,0.85),Vector3(0.06,0.07,2.1),plank).rotation_degrees.x = 19
	plant("shore_reeds_tall",at+Vector3(1.6,0,-1.1),0.8)
	plant("forest_cattails_clump",at+Vector3(-1.7,0,1.0),0.7)

func farmhouse_details() -> void:
	var porch := Node3D.new()
	porch.position = Vector3(-4.5,0,17)
	porch.rotation_degrees.y = 8
	hp.root.add_child(porch)
	dusk_woods.window(self,porch)
	# A broken louver and a peeling fascia. Keep the watcher window clear.
	var faded:=hp.flat("726051")
	var coal:=hp.flat("393932")
	for x in [-3.08,-1.36,1.41,3.12]:
		var shutter:=Node3D.new()
		porch.add_child(shutter)
		shutter.position=Vector3(x,1.49,-3.102)
		if x==3.12: shutter.rotation.z=.24
		hp.bx(Vector3.ZERO,Vector3(.32,1.43,.052),coal,shutter)
		for j in 8:
			if j==2 and x==3.12: continue
			hp.bx(Vector3(0,.6-j*.17,-.04),Vector3(.30,.135,.05),faded,shutter).rotation.x=.24
	for x in [-3.46,3.46]:
		hp.bx(Vector3(x,1.5,-3.045),Vector3(.1,2.96,.07),faded,porch)
	# Door casing, recessed panels and an old brass latch.
	for x in [-.5,.5]:
		hp.bx(Vector3(x,1.,-3.065),Vector3(.075,2.,.09),faded,porch)
	for y in [.65,1.58]:
		hp.bx(Vector3(0,y,-3.044),Vector3(.72,.67,.018),coal,porch)
		hp.bx(Vector3(0,y,-3.058),Vector3(.66,.61,.018),hp.flat("54483b"),porch)
	hp.bx(Vector3(-.391,1.13,-3.083),Vector3(.081,.24,.086),coal,porch)
	hp.bx(Vector3(-.32,1.16,-3.137),Vector3(.19,.035,.04),hp.flat("ab8758"),porch)
	for j in 6:
		hp.bx(Vector3(0,.204,-3.075-j*.159),Vector3(2.14,.017,.15),hp.flat("725e4c" if j%2==0 else "695744"),porch)
	for x in [-3.08,-1.36,1.41,3.12]:
		for y in [1.01,1.98]:
			hp.bx(Vector3(x,y,-3.182),Vector3(.235,.046,.026),coal,porch)
	var oak := hp.flat("675443")
	var trim := hp.flat("413c33")
	var zinc := hp.flat("485356")
	var brick := hp.flat("814e3d")
	hp.bx(Vector3(0,0.10,-3.50),Vector3(2.15,0.2,1.0),oak,porch)
	hp.bx(Vector3(0,0.05,-4.16),Vector3(1.58,0.1,0.32),trim,porch)
	for x in [-0.95,0.95]:
		hp.bx(Vector3(x,1.24,-3.89),Vector3(0.115,2.1,0.115),oak,porch)
		var brace := hp.bx(Vector3(x*0.81,2.02,-3.89),Vector3(0.08,0.57,0.09),trim,porch)
		brace.rotation_degrees.z = x*45
	hp.bx(Vector3(0,2.24,-3.9),Vector3(2.32,0.15,0.15),trim,porch)
	for side in [-1,1]:
		hp.bx(Vector3(side*0.96,1.0,-3.48),Vector3(0.11,0.075,0.86),trim,porch)
		for j in 4:
			if side==1 and j==2: continue
			hp.bx(Vector3(side*0.96,0.59,-3.2-j*0.17),Vector3(0.05,0.79,0.05),oak,porch)
	var hood := hp.bx(Vector3(0,2.43,-3.55),Vector3(2.5,0.12,1.37),hp.mats.roof,porch)
	hood.rotation_degrees.x = -12
	for i in 3:
		var plank := hp.bx(Vector3(-2.24,1.22+i*0.28,-3.10-i*0.05),Vector3(1.55,0.165,0.05),trim if i == 1 else oak,porch)
		plank.rotation_degrees.z = [7,-21,5][i]
	hp.bx(Vector3(2.15,4.52,-0.72),Vector3(0.55,1.82,0.54),brick,porch)
	hp.bx(Vector3(2.15,5.36,-0.72),Vector3(0.68,0.13,0.66),trim,porch)
	hp.bx(Vector3(0,3,-3.17),Vector3(7.6,0.10,0.13),zinc,porch)
	hp.bx(Vector3(3.41,2.13,-3.17),Vector3(0.11,1.78,0.11),zinc,porch)
	var spout := hp.bx(Vector3(3.92,1.16,-3.18),Vector3(1.14,0.11,0.11),zinc,porch)
	spout.rotation_degrees.z = -10

func build_house() -> void:
	# An abandoned farmhouse behind a broken fence, a dead tree, the woods.
	var wall: Material = hp.mats.outside_c
	hp.neighbour(Vector3(-4.5,0,17.0),Vector3(7,3.0,6),wall,8)
	farmhouse_details()
	var shed: Material = hp.mats.outside
	hp.neighbour(Vector3(7.5,0,20.0),Vector3(3.5,2.4,3.5),shed,-14)
	var rail := mat(tex.boards("6a5a48"),1.2)
	snow_tops.append(rail)
	for i in 9:
		var x := -12.0+i*3.0
		if i == 3: continue   # open the view to the porch and barrel
		hp.bx(Vector3(x,0.5,11.5),Vector3(0.1,1.0,0.1),rail)
		var tilt := rng.randf_range(-4,4) if i%3 and i!=4 else 3.0
		if i in [2,8]: continue
		var bar := hp.bx(Vector3(x+1.5,0.7,11.42),Vector3(3.04,0.08,0.06),rail)
		bar.rotation_degrees.z = tilt
	plant("fallen_moss_log",Vector3(5.2,0,9.0),0.45)
	var tree_points: Array = []
	for i in 12: tree_points.append(Vector2(-24.0+i*4.4+rng.randf_range(-1,1),rng.randf_range(25,32)))
	tree_points.append_array([Vector2(-10,4),Vector2(10.5,5),Vector2(13,10)])
	trees_at(tree_points,6,9)
	scatter(["dry_grass","dry_grass","white_flowers","gray_rock"],18,Rect2(-9,1,18,10))
	backdrop(preload("res://backdrops.gd").make("house",5),110)
	spot("Farmhouse",Vector3(-4.0,1.3,13.9),Vector3(1.6,2.4,0.6),"Search")
	# v67: a rain barrel under the gutter. A few fills, then it's dry.
	var blue := hp.flat("3d5a6e")
	var barrel := hp.cyl(Vector3(-0.6,0.45,13.2),0.32,0.9,blue)
	(barrel.mesh as CylinderMesh).radial_segments = 10
	for y in [0.18,0.72]:
		var hoop := hp.cyl(Vector3(-0.6,y,13.2),0.335,0.05,hp.flat("2c3e4a"))
		(hoop.mesh as CylinderMesh).radial_segments = 10
	hp.cyl(Vector3(-0.6,0.905,13.2),0.28,0.01,hp.flat("26363d"))
	spot("Rain barrel",Vector3(-0.6,0.45,13.2),Vector3(0.8,1.0,0.8),"Fill water")
	branch(Vector3(-5.0,0,6.0)); branch(Vector3(4.2,0,6.8))

func build_woods() -> void:
	# Close spruce on every side, deadfall, a game trail.
	var tree_points: Array = []
	for row in 4:
		for i in 9:
			var x := -16.0+i*4.0+rng.randf_range(-1.2,1.2)+row*1.3
			var z := 10.0+row*4.5+rng.randf_range(-1,1)
			if absf(x-1.0) < 1.4 and row < 2: continue   # the game trail
			tree_points.append(Vector2(x,z))
	tree_points.append_array([Vector2(-10,2),Vector2(-11,6.5),Vector2(7.8,2.5),Vector2(8.6,7)])
	trees_at(tree_points,6,10)
	plant("fallen_moss_log",Vector3(-3.8,0,8.8),0.5)
	plant("fallen_moss_log",Vector3(4.5,0,10.4),0.45)
	scatter(["fern","fern","brown_mushrooms","amanita_mushrooms","pine_boughs","mossy_rock"],22,Rect2(-9,1,18,11))
	# v62: a few of Codex' forest props, different each stop.
	var extra := ["forest_stump_rooted","forest_deadfall_branches","forest_bush_blueberry","forest_boulder_large","forest_fern_low","forest_tree_dead_snag"]
	var heights := {"forest_stump_rooted":0.55,"forest_deadfall_branches":0.45,"forest_bush_blueberry":0.5,"forest_boulder_large":0.8,"forest_fern_low":0.4,"forest_tree_dead_snag":4.5}
	extra.shuffle()
	for i in 4:
		var key: String = extra[i]
		if art(key) == null: continue
		var at := Vector3(rng.randf_range(-8,8),0,rng.randf_range(4,12))
		if absf(at.x) < 2.0 and at.z < 8.0: at.x += 3.0*signf(at.x+0.01)
		plant(key,at,heights[key]*rng.randf_range(0.85,1.15))
	backdrop(preload("res://backdrops.gd").make("woods",3),80)
	# Agge 2026-12-17: the game trail is a trodden line of bare earth with
	# hoof prints and a bent sapling, so you can see why the snare goes here.
	var hoof := hp.flat("2f281e")
	for k in 7:
		for side in [-0.04,0.04]:
			hp.bx(on_ground("woods",Vector3(1.0+sin(k*0.7)*0.12+side+(0.12 if k%2 else -0.12),0.02,7.8+k*0.75)),Vector3(0.035,0.004,0.07),hoof)
	var sapling := hp.cyl(on_ground("woods",Vector3(2.0,0.45,10.8)),0.025,1.0,hp.flat("5a4a33"),Vector3(0,0,-35))
	sapling.name = "bent_sapling"
	spot("Game trail",Vector3(1.0,0.3,10.5),Vector3(1.6,0.6,2.0),"Snare")
	berries()
	branch(Vector3(-4.4,0,6.2)); branch(Vector3(4.8,0,6.0)); branch(Vector3(-6.2,0,9.2)); branch(Vector3(2.8,0,8.4))

# v0.94: the lay-by and the old campground (camps_more.gd).
const more := preload("res://camps_more.gd")
var wreck: Node3D
var wreck_spot: Node3D
func build_roadside() -> void: more.roadside(self)
func build_campground() -> void: more.campground(self)

# v67: a wide quad that ignores the fog (the haze is painted in), so the
# far range stays readable instead of dissolving into grey.
var outlook
var ridges: Array[StandardMaterial3D] = []
var last_light := -1

func backdrop(plate: Texture2D, z: float) -> void:
	var height := z*0.42
	var width := height*plate.get_width()/plate.get_height()
	var q := MeshInstance3D.new()
	var mesh := QuadMesh.new()
	mesh.size = Vector2(width,height)
	q.mesh = mesh
	var m := StandardMaterial3D.new()
	m.albedo_texture = plate
	ridges.append(m)
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	m.alpha_scissor_threshold = 0.5
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	m.disable_fog = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	q.material_override = m
	q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	q.position = Vector3(0,height*0.5 - z*0.03,z)
	q.rotation_degrees.y = 180
	hp.root.add_child(q)
	# Mirrored wings follow the horizon past the edges during the turn out of the doorway.
	for sign_x in [-1,1]:
		var wing:=MeshInstance3D.new()
		wing.mesh=mesh
		wing.material_override=m
		wing.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		wing.rotation_degrees.y=180+sign_x*90
		wing.scale.x=-1
		wing.position=Vector3(sign_x*(width*.5-.025),q.position.y,z-width*.5)
		hp.root.add_child(wing)

# A clickable thing in the camp. The label drives the click; the hint is the
# verb shown on hover.
func spot(label: String, at: Vector3, size: Vector3, hint: String) -> Node3D:
	var area: Node3D = h.hotspot(label,ORIGIN+at,size)
	area.set_meta("view","camp")
	area.set_meta("camp",true)
	area.set_meta("hint",hint)
	area.set_meta("kind",kind_of(hp.root))
	spots.append(area)
	return area

# v68: picked clean (or winter) looks picked clean: two sets of bushes,
# shown by what the place still has.
var berry_full: Array = []
var berry_bare: Array = []
func berries() -> void:
	var key := "forest_bush_blueberry" if art("forest_bush_blueberry") != null else "fern"
	for off in [Vector3(0,0,0),Vector3(0.7,0,0.4),Vector3(-0.6,0,0.5)]:
		berry_full.append(plant(key,Vector3(-3.0,0,7.6)+off,0.72 + off.x*0.08))
		var bare: Sprite3D = plant("pine_boughs" if art("pine_boughs") != null else "fern",Vector3(-3.0,0,7.6)+off,0.45,Color(0.62,0.55,0.45))
		if bare != null:
			bare.visible = false
			berry_bare.append(bare)
	spot("Berry bushes",Vector3(-3.0,0.3,7.8),Vector3(1.9,0.7,1.2),"Pick")

func sync_berries() -> void:
	var full: bool = h.survival == null or h.survival.place == null or h.survival.place.left("forage") > 0
	for sp in berry_full: if is_instance_valid(sp): sp.visible = full
	for sp in berry_bare: if is_instance_valid(sp): sp.visible = not full

func kind_of(r: Node3D) -> String:
	for k in kind_roots:
		if kind_roots[k] == r: return k
	return ""

func branch(at: Vector3) -> void:
	var t := art("branch_pile")
	if t == null: return
	var w := 0.42*float(t.get_width())/t.get_height()
	var area := spot("Dry branches",at+Vector3(0,0.21,0),Vector3(maxf(w,0.6),0.5,0.4),"Take firewood")
	var s: Sprite3D = hp.sprite_at(t,Vector3(0,-0.21,0),0.42,area)
	s.shaded = false
	area.set_meta("sprite",s)
	branch_areas.append(area)

func mat(img: Image, scale: float) -> StandardMaterial3D:
	return tex.material(img,true,scale)

func water_image() -> Image:
	var img := Image.create(64,64,false,Image.FORMAT_RGB8)
	var base := Color("2b3a40")
	for y in 64:
		for x in 64:
			var n := sin(x*0.35+y*0.09)*0.5+sin(x*0.11-y*0.27)*0.5
			var c := base
			if n > 0.72: c = Color("4d6168")
			elif n > 0.45: c = Color("37484f")
			elif n < -0.8: c = Color("223036")
			img.set_pixel(x,y,c)
	return img

func build_fire_ring() -> void:
	fire_node = Node3D.new()
	fire_node.position = FIRE
	root.add_child(fire_node)
	var ring_art := art("fire_ring")
	if ring_art != null:
		hp.sprite_at(ring_art,Vector3.ZERO,0.45,fire_node)
	else:
		var stone := hp.flat("6c6a63")
		var dark_stone := hp.flat("4d4b46")
		# v64: rounded field stones instead of cubes.
		for i in 12:
			var a := TAU*i/12.0 + rng.randf_range(-0.024,0.024)
			var r := 0.642 + rng.randf_range(-0.012,0.012)
			var rock := MeshInstance3D.new()
			var sm := SphereMesh.new()
			var rad := rng.randf_range(0.104,0.117)
			sm.radius = rad
			sm.height = rad*rng.randf_range(1.1,1.5)
			sm.radial_segments = 7
			sm.rings = 4
			rock.mesh = sm
			var shade := hp.flat(["6c6a63","5f5d57","74716a","4d4b46"][i % 4])
			rock.material_override = shade
			rock.position = Vector3(cos(a)*r,sm.height*0.50,sin(a)*r)
			rock.scale = Vector3(rng.randf_range(1.0,1.19),1.0,rng.randf_range(0.9,1.2))
			rock.rotation_degrees.y = rng.randf_range(0,360)
			fire_node.add_child(rock)
		hp.cyl(Vector3(0,0.01,0),0.5,0.02,hp.flat("26221e")).reparent(fire_node,false)
	# Two log seats. v66: round logs with bark, a sawn end showing rings,
	# and a stub where a branch was.
	var bark := StandardMaterial3D.new()
	bark.albedo_texture = ImageTexture.create_from_image(bark_image())
	bark.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	bark.uv1_scale = Vector3(3,2,1)
	snow_tops.append(bark)
	var cut := StandardMaterial3D.new()
	snow_tops.append(cut)
	cut.albedo_texture = ImageTexture.create_from_image(rings_image())
	cut.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	var seats := []
	for spec in [[Vector3(0,0.2,1.55),0.0,1.3],[Vector3(-1.5,0.2,-0.3),80.0,1.2]]:
		var seat := Node3D.new()
		seats.append(seat)
		fire_node.add_child(seat)
		seat.position = spec[0]
		seat.rotation_degrees = Vector3(0,spec[1],0)
		var log_seat := hp.cyl(Vector3.ZERO,0.2,spec[2],bark,Vector3(0,0,90))
		(log_seat.mesh as CylinderMesh).radial_segments = 10
		log_seat.reparent(seat,false)
		log_seat.position = Vector3.ZERO
		log_seat.rotation_degrees = Vector3(0,0,90)
		for end in [-1,1]:
			var cap := hp.cyl(Vector3.ZERO,0.19,0.012,cut,Vector3(0,0,90))
			(cap.mesh as CylinderMesh).radial_segments = 10
			cap.reparent(seat,false)
			cap.position = Vector3(end*spec[2]*0.5,0,0)
			cap.rotation_degrees = Vector3(0,0,90)
		var stub := hp.cyl(Vector3.ZERO,0.035,0.16,bark)
		stub.reparent(seat,false)
		stub.position = Vector3(0.3,0.2,0.05)
		stub.rotation_degrees = Vector3(20,0,-25)
	build_camp_variants(seats,bark,cut)
	# The wood you stack in it.
	wood_pile = Node3D.new()
	fire_node.add_child(wood_pile)
	var stick := hp.flat("5e4a35")
	for i in 6:
		var b := hp.cyl(Vector3.ZERO,0.04,0.70,stick,Vector3.ZERO)
		(b.mesh as CylinderMesh).radial_segments = 6
		b.reparent(wood_pile,false)
		b.position = Vector3(0,0.06+0.08*(i/2),0)
		var row_yaw := float(i/2)*90.0
		b.position += Vector3(0,0,0.15 if i%2 else -0.15).rotated(Vector3.UP,deg_to_rad(row_yaw))
		b.rotation_degrees = Vector3(0,row_yaw+rng.randf_range(-2,2),90)
		b.visible = false
	# v66: a chopping stump with split wood beside it, off to the right.
	var stump_at := Vector3(2.5,0,-0.6)
	var stump := hp.cyl(stump_at+Vector3(0,0.22,0),0.3,0.44,bark)
	stump.reparent(fire_node,false)
	stump.position = stump_at+Vector3(0,0.22,0)
	var top := hp.cyl(Vector3.ZERO,0.29,0.012,cut)
	top.reparent(fire_node,false)
	top.position = stump_at+Vector3(0,0.445,0)
	for i in 4:
		var split := hp.prism(Vector3.ZERO,Vector3(0.16,0.13,0.42),cut,0)
		split.reparent(fire_node,false)
		split.position = stump_at+Vector3(0.63+0.045*(i%2),0.065,-0.39+i*0.265)
		split.rotation_degrees = Vector3(0,90+rng.randf_range(-6,6),180 if i % 2 else 0)
		split.material_override = bark if i % 2 else cut
	# Flames: the sprite sheet if it exists, otherwise pixel particles.
	var hearth := preload("res://hearth.gd")
	hearth.build()
	var sheet: Texture2D = hearth.camp_sheet
	if sheet != null:
		fire_sprite = Sprite3D.new()
		fire_sprite.texture = sheet
		fire_sprite.hframes = 12
		fire_sprite.pixel_size = 0.9/sheet.get_height()
		fire_sprite.position = Vector3(0,0.45,0)
		fire_sprite.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
		fire_sprite.shaded = false
		fire_sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		fire_sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
		fire_sprite.visible = false
		fire_node.add_child(fire_sprite)
	flames = particles(Vector3(0,0.12,0),48,0.7,0.09,Vector3(0,0.9,0),[Color("fff1a0"),Color("ffb347"),Color("e0552a"),Color(0.5,0.1,0.05,0)])
	flames.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	flames.emission_sphere_radius = 0.2
	embers = particles(Vector3(0,0.2,0),14,1.8,0.025,Vector3(0,0.7,0),[Color("ffd27a"),Color("ff7a3a"),Color(0.6,0.15,0.05,0)])
	embers.initial_velocity_min = 0.5
	embers.initial_velocity_max = 1.1
	embers.spread = 35.0
	smoke = particles(Vector3(0,0.8,0),18,4.5,0.35,Vector3(0.12,0.35,0.05),[Color(0.45,0.45,0.45,0.0),Color(0.5,0.5,0.5,0.35),Color(0.55,0.55,0.55,0)])
	smoke.scale_amount_max = 2.6
	# Vertex colour turned the smoke into a black square in GL compatibility; plain grey instead.
	var smoke_mat: StandardMaterial3D = (smoke.mesh as QuadMesh).material
	smoke_mat.vertex_color_use_as_albedo = false
	smoke_mat.albedo_color = Color(0.61,0.59,0.56,0.19)
	var puff := Image.create(16,16,false,Image.FORMAT_RGBA8)
	for y in 16:
		for x in 16:
			var radius := Vector2(x-7.5,y-7.5).length()+0.75*sin(x*1.6+y*0.9)
			puff.set_pixel(x,y,Color(1,1,1,clampf(floorf(7.5-radius)/6.0,0.0,1.0)))
	smoke_mat.albedo_texture = ImageTexture.create_from_image(puff)
	smoke_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	smoke.color_ramp = null
	if fire_sprite != null: flames.amount = 16
	fire_light = OmniLight3D.new()
	fire_light.position = Vector3(0,0.7,0)
	fire_light.light_color = Color("ffa04a")
	fire_light.omni_range = 7.5
	fire_light.light_energy = 0.0
	fire_light.shadow_enabled = false
	fire_node.add_child(fire_light)

# Three camps: two logs; a log and a flat stone with an old tarp shelter;
# a log and an upturned crate with a rusted grate and cans someone left.
func build_camp_variants(seats: Array, bark: Material, cut: Material) -> void:
	var stone := hp.flat("55524b")
	snow_tops.append(stone)
	# Variant 1: a flat boulder in place of the side log, and a sagging tarp lean-to.
	var boulder := MeshInstance3D.new()
	var bm := SphereMesh.new()
	bm.radius = 0.42
	bm.height = 0.5
	bm.radial_segments = 8
	bm.rings = 4
	boulder.mesh = bm
	boulder.material_override = stone
	boulder.position = Vector3(-1.5,0.16,-0.3)
	boulder.scale = Vector3(1.1,0.75,0.9)
	boulder.rotation_degrees = Vector3(6,25,-4)
	fire_node.add_child(boulder)
	var pebble := MeshInstance3D.new()
	var pm := SphereMesh.new()
	pm.radius = 0.16
	pm.height = 0.2
	pm.radial_segments = 6
	pm.rings = 3
	pebble.mesh = pm
	pebble.material_override = hp.flat("4a4741")
	pebble.position = Vector3(0.48,-0.08,0.3)
	boulder.add_child(pebble)
	var shelter := Node3D.new()
	# Off to the stump side, clear of the berry bushes and the paths to the water.
	shelter.position = Vector3(3.6,0,2.3)
	shelter.rotation_degrees.y = 20
	fire_node.add_child(shelter)
	# A low tarp tent: a ridge pole, the tarp over it, a pole at each end.
	var pole_mat := hp.flat("4f4130")
	var tarp_mat := mat(tex.grass(),1.7)
	tarp_mat.albedo_color=Color("aba687")
	snow_tops.append(tarp_mat)
	var tent := MeshInstance3D.new()
	var tm := PrismMesh.new()
	tm.size = Vector3(1.5,0.95,1.9)
	tent.mesh = tm
	tent.material_override = tarp_mat
	tent.position = Vector3(0,0.475,0)
	shelter.add_child(tent)
	var mouth := hp.flat("1d211a")
	var gap := MeshInstance3D.new()
	var gm2 := PrismMesh.new()
	gm2.size = Vector3(0.7,0.55,0.02)
	gap.mesh = gm2
	gap.material_override = mouth
	gap.position = Vector3(0,0.28,-0.955)
	shelter.add_child(gap)
	for side in [-1,1]:
		var rope:=hp.bx(Vector3(side*.59,.49,-.974),Vector3(.016,1.55,.016),hp.flat("907752"),shelter)
		rope.rotation.z=side*.884
		hp.bx(Vector3(side*1.19,.07,-.974),Vector3(.035,.18,.035),pole_mat,shelter)
	for z in [-0.98,0.98]:
		var pole := hp.cyl(Vector3.ZERO,0.03,1.1,pole_mat)
		pole.reparent(shelter,false)
		pole.position = Vector3(0,0.55,z)
	# Variant 2: an upturned crate on the far side, a rusted grate on the ring, two cans.
	var crate := MeshInstance3D.new()
	var cm := BoxMesh.new()
	cm.size = Vector3(0.55,0.42,0.42)
	crate.mesh = cm
	var crate_mat := mat(tex.boards("65503b"),2.4)
	snow_tops.append(crate_mat)
	crate.material_override = crate_mat
	crate.position = Vector3(0.1,0.21,1.6)
	crate.rotation_degrees.y = 8
	fire_node.add_child(crate)
	var strip:=hp.flat("937453")
	var strap:=hp.flat("433e37")
	for x in [-.225,.225]:
		hp.bx(Vector3(x,0,-.221),Vector3(.05,.42,.025),strip,crate)
		for y in [-.155,.155]:
			hp.bx(Vector3(x,y,-.236),Vector3(.022,.022,.009),strap,crate)
	for y in [-.175,.175]:
		hp.bx(Vector3(0,y,-.215),Vector3(.4,.055,.018),strip,crate)
	hp.bx(Vector3(0,.064,-.214),Vector3(.155,.043,.012),hp.flat("302923"),crate)
	# v71: an old oven rack laid across the ring, its ends resting on the
	# stones: two rails and a row of thin bars, rusted dark.
	var grate := Node3D.new()
	grate.position = Vector3(0.0,0.165,0.05)
	grate.rotation_degrees = Vector3(0,22,1.5)
	fire_node.add_child(grate)
	var rust := hp.flat("4a3328")
	for z in [-0.24,0.24]:
		var rail := hp.bx(Vector3(0,0,z),Vector3(1.4,0.022,0.022),rust,grate)
		rail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	for i in 10:
		var x := -0.6 + i*0.1333
		hp.bx(Vector3(x,0.004,0),Vector3(0.012,0.012,0.5),rust,grate)
	var cans := Node3D.new()
	fire_node.add_child(cans)
	var tin := hp.flat("8a8378")
	for spec in [[Vector3(-0.95,0.06,0.9),Vector3.ZERO],[Vector3(-1.1,0.05,1.1),Vector3(90,30,0)]]:
		var can := hp.cyl(Vector3.ZERO,0.045,0.12,tin)
		can.reparent(cans,false)
		can.position = spec[0]
		can.rotation_degrees = spec[1]
	# Abandoned folding chair, torn webbing and an empty enamel mug.
	var chair:=Node3D.new()
	fire_node.add_child(chair)
	chair.position=Vector3(-1.5,0,-.3)
	chair.rotation.y=-1.85
	var tube:=hp.flat("686a61")
	var cloth:=hp.flat("694136")
	for x in [-.31,.31]:
		for side in [-1,1]:
			var leg:=hp.bx(Vector3(x,.247,0),Vector3(.036,.72,.036),tube,chair)
			leg.rotation.x=side*.82
		var stay:=hp.bx(Vector3(x,.765,.298),Vector3(.035,.65,.035),tube,chair)
		stay.rotation.x=.18
		hp.bx(Vector3(x,.26,0),Vector3(.052,.052,.059),rust,chair)
	for j in 5:
		hp.bx(Vector3(0,.485,-.204+.102*j),Vector3(.64,.025,.096),cloth,chair)
		if j!=2:
			var slat:=hp.bx(Vector3(0,.67+j*.084,.282+j*.015),Vector3(.64,.078,.023),cloth,chair)
			slat.rotation.x=.18
	var rim:=hp.cyl(Vector3.ZERO,.075,.137,hp.flat("b1a68d"))
	rim.reparent(chair,false)
	rim.position=Vector3(-.04,.569,-.095)
	var inside:=hp.cyl(Vector3.ZERO,.064,.006,hp.flat("33291e"))
	inside.reparent(chair,false)
	inside.position=Vector3(-.04,.64,-.095)
	hp.bx(Vector3(.047,.573,-.095),Vector3(.048,.059,.019),tube,chair)
	camp_variants = [
		[seats[0],seats[1]],
		[seats[0],boulder,shelter],
		[seats[1],crate,grate,cans],
		[chair,crate,cans],
		[chair,seats[0],grate],
	]
	pick_camp_variant()

func pick_camp_variant(stop := -1) -> void:
	if camp_variants.is_empty(): return
	var salt := 0
	if h != null and h.survival != null: salt = int(h.survival.run_salt)
	var arrived := stop < 0
	if stop < 0: stop = int(h.stop_number) if h != null else 0
	if approach != null: approach.mark(stop,arrived)
	if outlook != null: outlook.show(kind,stop)
	if wreck != null:
		var pl = h.survival.place if h.survival != null else null
		var car: bool = pl != null and pl.stop == stop and (bool(pl.stock.get("car",false)) or pl.left("wreck") > 0)
		more.park_wreck(self,wreck,kind,car,stop)
		wreck_spot.position = ORIGIN+wreck.position+Vector3(0,0.6,0)
	camp_variant = posmod(salt*13 + stop*7 + 3, camp_variants.size())
	var shown := {}
	for node in camp_variants[camp_variant]: shown[node] = true
	for group in camp_variants:
		for node in group: node.visible = shown.has(node)

# v66: bark in pixel stripes, and the rings of a sawn end.
func bark_image() -> Image:
	var img := Image.create(16,16,false,Image.FORMAT_RGBA8)
	var r := RandomNumberGenerator.new()
	r.seed = 7
	for x in 16:
		var base := Color("4e3d2c") if x % 4 == 0 else (Color("5f4a35") if x % 3 else Color("6a543c"))
		for y in 16:
			var c := base.darkened(0.25) if r.randf() < 0.18 else base
			img.set_pixel(x,y,c)
	return img

func rings_image() -> Image:
	var img := Image.create(16,16,false,Image.FORMAT_RGBA8)
	for y in 16:
		for x in 16:
			var d := Vector2(x-7.5,y-7.5).length()
			var c := Color("c9a273") if int(d) % 3 else Color("9c7a52")
			if d > 7.0: c = Color("5a4632")
			img.set_pixel(x,y,c)
	return img

func particles(at: Vector3, amount: int, life: float, size: float, gravity: Vector3, colors: Array) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.position = at
	p.amount = amount
	p.lifetime = life
	p.direction = Vector3.UP
	p.spread = 14.0
	p.initial_velocity_min = 0.15
	p.initial_velocity_max = 0.4
	p.gravity = gravity
	p.scale_amount_min = 0.7
	p.scale_amount_max = 1.4
	var mesh := QuadMesh.new()
	mesh.size = Vector2(size,size)
	var m := StandardMaterial3D.new()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.vertex_color_use_as_albedo = true
	mesh.material = m
	p.mesh = mesh
	var g := Gradient.new()
	var offs := PackedFloat32Array()
	var cols := PackedColorArray()
	for i in colors.size():
		offs.append(float(i)/(colors.size()-1))
		cols.append(colors[i])
	g.offsets = offs
	g.colors = cols
	p.color_ramp = g
	p.emitting = false
	fire_node.add_child(p)
	return p

func build_zombie() -> void:
	# v87: a real figure out here too (undead.gd). The angular model is the fallback.
	var undead = preload("res://undead.gd")
	var real: bool = undead.available()
	var parts: Dictionary = undead.make(rng,0.9) if real else preload("res://zombie_model.gd").new(hp).build(rng.randi_range(0,2))
	zombie = parts.root
	parts.erase("root")
	zombie.visible = false
	root.add_child(zombie)
	zparts = parts
	hp.zparts = parts
	zgroan = AudioStreamPlayer3D.new()
	zgroan.stream = hp.recorded_or("groan",hp.groan_stream())
	zgroan.unit_size = 4.0
	zgroan.max_distance = 30.0
	zgroan.position = Vector3(0,1.6,0)
	zombie.add_child(zgroan)

# The rod held out over the water: no hands, just the rod coming in from the
# lower right of the view, a reel, the line and a red-and-white bobber.
func build_rod() -> void:
	rod = Node3D.new()
	root.add_child(rod)
	rod.visible = false
	var cast_art := art("fishing_rod_cast")
	if cast_art != null:
		var s := Sprite3D.new()
		s.texture = cast_art
		s.pixel_size = 1.1/cast_art.get_width()
		s.position = Vector3(0.35,-0.25,-1.0)
		s.shaded = false
		s.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		s.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
		rod.add_child(s)
	else:
		var blank := hp.flat("2f2c27")
		var pole := hp.bx(Vector3(0,0,-0.9),Vector3(0.022,0.022,1.9),blank,rod)
		pole.name = "Pole"
		hp.bx(Vector3(0,0,0.0),Vector3(0.05,0.05,0.32),hp.flat("a8804e"),rod)
		var reel := hp.cyl(Vector3.ZERO,0.055,0.04,hp.flat("8e9796"),Vector3(0,0,90))
		reel.reparent(rod,false)
		reel.position = Vector3(-0.05,-0.06,-0.18)
		for i in 5: hp.bx(Vector3(0,-0.018,-0.35-i*0.33),Vector3(0.012,0.02,0.012),hp.flat("b9bcb6"),rod)
	rod.position = Vector3(0.36,-0.42,-0.35)
	rod.rotation_degrees = Vector3(24,8,0)
	line = MeshInstance3D.new()
	var lm := BoxMesh.new()
	lm.size = Vector3(0.006,0.006,1.0)
	line.mesh = lm
	line.material_override = hp.flat("d9d6cc")
	line.visible = false
	bobber = Node3D.new()
	var bob_art := art("bobber")
	if bob_art != null:
		hp.sprite_at(bob_art,Vector3(0,-0.03,0),0.12,bobber).shaded = false
	else:
		var red := hp.flat("c33a2c")
		red.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		var white := hp.flat("eee8da")
		white.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		hp.bx(Vector3(0,0.035,0),Vector3(0.07,0.06,0.07),red,bobber)
		hp.bx(Vector3(0,-0.01,0),Vector3(0.075,0.04,0.075),white,bobber)
		hp.bx(Vector3(0,0.09,0),Vector3(0.012,0.06,0.012),hp.flat("2f2c27"),bobber)
	bobber.visible = false

func noise_stream(seconds: float, seed_value: int, shape: Callable, loop: bool = false) -> AudioStreamWAV:
	var rate := 22050
	var n := int(rate*seconds)
	var data := PackedByteArray()
	data.resize(n*2)
	var noise := RandomNumberGenerator.new()
	noise.seed = seed_value
	var lp := 0.0
	for i in n:
		var t := float(i)/rate
		var params: Vector2 = shape.call(t,noise)
		lp += (noise.randf_range(-1,1)-lp)*params.y
		data.encode_s16(i*2,int(clampf(lp*params.x,-1,1)*28000))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.data = data
	if loop:
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_end = n
	return wav

func build_sounds() -> void:
	# Fire: soft roar with random pops.
	crackle = AudioStreamPlayer3D.new()
	var pops := {}
	crackle.stream = noise_stream(3.0,77,func(t: float, r: RandomNumberGenerator) -> Vector2:
		var k := int(t*40)
		if not pops.has(k): pops[k] = r.randf() < 0.18
		var pop := 2.6 if pops[k] and fmod(t*40,1.0) < 0.12 else 0.0
		return Vector2(0.55+pop,0.12+0.5*float(pop > 0)),true)
	# v89: recordings when they are there.
	if h.sound != null and h.sound.recorded("fire") != null: crackle.stream = h.sound.get_sound("fire")
	crackle.unit_size = 3.0
	crackle.max_distance = 18.0
	crackle.position = Vector3(0,0.4,0)
	fire_node.add_child(crackle)
	# Water lapping on the shore: slow swells of filtered noise.
	lapping = AudioStreamPlayer.new()
	lapping.stream = noise_stream(6.0,31,func(t: float, _r: RandomNumberGenerator) -> Vector2:
		var swell := 0.35+0.65*pow(maxf(0.0,sin(t*TAU/3.0)),3.0)
		return Vector2(1.4*swell*minf(1.0,minf(t,6.0-t)*4.0),0.05),true)
	lapping.volume_db = -14.0
	add_child(lapping)
	splash = AudioStreamPlayer.new()
	splash.stream = noise_stream(0.7,12,func(t: float, _r: RandomNumberGenerator) -> Vector2:
		return Vector2(2.2*exp(-t*7.0),0.35))
	splash.stream = hp.recorded_or("splash",splash.stream)
	splash.volume_db = -6.0
	add_child(splash)

func build_overlay() -> void:
	fade_layer = CanvasLayer.new()
	fade_layer.layer = 6
	h.add_child(fade_layer)
	fade = ColorRect.new()
	fade.color = Color(0,0,0,0)
	fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fade_layer.add_child(fade)
	bite_label = Label.new()
	bite_label.add_theme_font_override("font",font)
	bite_label.add_theme_font_size_override("font_size",44)
	bite_label.add_theme_color_override("font_color",Color("ff6a4a"))
	bite_label.add_theme_color_override("font_shadow_color",Color(0,0,0,0.9))
	bite_label.add_theme_constant_override("shadow_offset_x",3)
	bite_label.add_theme_constant_override("shadow_offset_y",3)
	bite_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	bite_label.position = Vector2(340,250)
	bite_label.size = Vector2(600,60)
	bite_label.text = "PULL!  [click]"
	bite_label.visible = false
	bite_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fade_layer.add_child(bite_label)

# ---------------------------------------------------------------- door menu

# v58 (Agge): not every stop has water. Which kind a stop is depends on the
# run and the stop, so it's random but the same if you look twice.
var force_kind := ""   # tests only
func kind_for_stop() -> String:
	if force_kind != "": return force_kind
	# v68: the place decides (a tip can have chosen it).
	if h.survival != null and h.survival.place != null and h.survival.place.stop == h.stop_number: return h.survival.place.kind
	return roll_kind()

func roll_kind() -> String:
	if force_kind != "": return force_kind
	if h.survival != null and h.survival.place != null: return h.survival.place.roll_kind()
	return "lake"

func has_water() -> bool:
	if h.survival != null and h.survival.place != null and h.survival.place.stop == h.stop_number: return h.survival.place.has_water()
	return kind_for_stop() in ["lake","mountains"]

func camp_ready() -> bool:
	return camp_day == h.day and camp_stop == h.stop_number

# v61 (Agge): no more peeking. You step outside to see what this place is:
# a door sound, a moment of black, and you're standing in it. Free; the work
# out there is what takes daylight.
func door_buttons() -> void:
	var b: Button = h.button("Step outside",func(): step_outside(),h.choices)
	b.disabled = h.night or closed_day == h.day
	if closed_day == h.day: b.tooltip_text = "Something is still out there."
	elif h.night: b.tooltip_text = "Not in the dark."

func door_sound() -> void:
	if h.sound == null: return
	var p := AudioStreamPlayer.new()
	p.stream = h.sound.get_sound("creak")
	p.volume_db = -4.0
	h.add_child(p)
	p.play()
	p.finished.connect(p.queue_free)

func step_outside() -> void:
	if h.night or closed_day == h.day or active: return
	if not built: build()
	h.clear_choices()
	door_sound()
	var t := create_tween()
	t.tween_property(fade,"color:a",1.0,0.35)
	await t.finished
	await get_tree().create_timer(0.5).timeout
	if camp_ready():
		enter()
	else:
		set_up()

func set_up() -> void:
	if h.night or closed_day == h.day: return
	camp_day = h.day
	camp_stop = h.stop_number
	fire_lit = false
	report.clear()
	threat = 0.0
	threat_limit = rng.randf_range(3.5,5.5)
	enter(true)

# ---------------------------------------------------------------- enter / leave

# In the interior +Z points through the windshield, +X through the side door.
# The path beyond the door ends at the original camp viewpoint.
const PARK_YAW:=-36.0
const STEP_HEIGHT:=.34
# v0.94: you stand a few steps out and to the side, so the camper is always in
# the corner of your eye, with the fire in the middle and the place behind it.
const CAMP_EYE:=Vector3(2.7,1.62,-1.7)
const CAMP_LOOK:=Vector3(-1.15,0.62,4.6)
const CAMP_FOV:=66.0

func parking_pose()->Transform3D:
	var hinge:Node3D=h.get_meta("side_door")
	var threshold:Vector3=hinge.position+hinge.get_child(0).position
	var basis:=Basis(Vector3.UP,deg_to_rad(PARK_YAW))
	var foot:=Vector3(threshold.x+1.68,0,threshold.z)
	return Transform3D(basis,ORIGIN+Vector3.UP*STEP_HEIGHT-basis*foot)

func camp_layers(mask:int):
	for item in root.find_children("*","GeometryInstance3D",true,false):
		item.layers=mask
	for area in branch_areas: area.get_meta("sprite").layers=mask

func prepare_preview(k:String,stop_number:int,e:Environment,sky:ProceduralSkyMaterial,sun:DirectionalLight3D):
	# No calls to enter, set_up, arrival events or survival RNG.
	kind=k
	terrain.ensure(k)
	for name_key in kind_roots: kind_roots[name_key].visible=name_key==kind
	sync_berries()
	fauna.hide_all()
	dusk_woods.select_variant(self,stop_number)
	pick_camp_variant(stop_number)
	var shown:=0
	for area in branch_areas:
		var same:bool=last_stock_stop==stop_number
		var available:bool=not same or not area.get_meta("taken",false)
		var present:bool=area.get_meta("kind")==kind and available and shown*2<h.survival.place.left("wood") and h.stop_number==stop_number
		area.visible=present
		area.get_meta("sprite").visible=present
		if present: shown+=1
	var old_fire:=fire_lit
	fire_lit=old_fire and camp_stop==stop_number and camp_day==h.day
	update_fire_visual()
	fire_lit=old_fire
	light_camp(e,sky,sun)
	var w=h.hollow.wild
	if not w.made:
		w.made=true
		w.seed_local.seed=318
		w.build(h,self,e,sky,sun)
	w.tracks.visible=h.day>=4 and posmod(h.day+2*stop_number,7)==0
	for m in w.specks+w.leaves: m.visible=false
	for m in w.haze: m.material_override.albedo_color.a=.03
	for m in w.water: m.material_override.albedo_color.a=.1
	# v74: the morning's prints show from the door and the windows too.
	if stop_number==h.stop_number: show_traces()
	camp_layers(8)


func enter(fresh: bool = false) -> void:
	if not built: build()
	if active: return
	h.clear_choices()
	# v0.93: a new stop repaints the windows, and that puts the camp on the
	# windows' own layer. First that, then the layer you can stand in. (The
	# other way round the camp could be an empty field.)
	h.survival.place.ensure()
	h.v4.highway.sunlight.visible=false
	h.v4.highway.snapshot=""
	camp_layers(1)
	for area in branch_areas: area.get_meta("sprite").show()
	kind = kind_for_stop()
	for k in kind_roots: kind_roots[k].visible = k == kind
	terrain.ensure(kind)
	pick_camp_variant()
	sync_berries()
	for area in spots:
		var k: String = area.get_meta("kind","")
		area.visible = k == "" or k == kind
	wreck_spot.visible = wreck.visible
	# v67: the dead wood you see is the dead wood this place has left.
	var place = h.survival.place
	place.ensure()
	if place.stop != last_stock_stop:
		last_stock_stop = place.stop
		h.chores.clear_pile()
		for area in branch_areas: area.set_meta("taken",false)
	var wood_left: int = place.left("wood")
	var shown := 0
	for area in branch_areas:
		if area.get_meta("kind") != kind: continue
		var show: bool = not area.get_meta("taken",false) and shown < maxi((wood_left+1)/2,place.left("sticks"))
		area.visible = show
		if show: shown += 1
	update_fire_visual()
	zstate = "hidden"
	zombie.visible = false
	beast_kind = ""
	if beast != null: beast.visible = false
	active = true
	company_at_fire()
	camera = h.camera
	var e: Environment = h.env.environment
	saved = {"amb":e.ambient_light_color,"amb_e":e.ambient_light_energy,"fog":e.fog_light_color,"fog_d":e.fog_density,
		"sun_e":h.sun.light_energy,"sun_c":h.sun.light_color,"sun_r":h.sun.rotation_degrees}
	fade.color.a = 1.0
	h.enter_detail("camp",ORIGIN+EYE,Vector3(-9,0,0))
	camera.global_transform = station_transform("camp")
	camera.fov = CAMP_FOV
	look_yaw = 0.0
	station = "camp"
	base_rot = camera.rotation_degrees
	walking = false
	var sky: ProceduralSkyMaterial = h.stage.sky
	saved.sky_top = sky.sky_top_color
	saved.cover = sky.sky_cover
	saved.cover_mod = sky.sky_cover_modulate
	saved.sky_horizon = sky.sky_horizon_color
	saved.ground_horizon = sky.ground_horizon_color
	light_camp()
	dusk_woods.arrive(self)
	fauna.arrive()
	root.visible = true
	rig.visible = true
	# Clear the sill facing out along the actual door normal, then face the fire.
	var pose:=parking_pose()
	var finish:=camera.global_transform
	var door_axis:=pose.basis.x
	var start_at:=ORIGIN+EYE-door_axis*1.25+Vector3.UP*STEP_HEIGHT
	camera.global_transform=Transform3D(Basis(),start_at).looking_at(start_at+door_axis-Vector3.UP*.13,Vector3.UP)
	walking=true
	entry_tween=create_tween().set_parallel()
	entry_tween.tween_property(fade,"color:a",0.0,.38)
	var turn:=Quaternion(camera.global_basis)
	entry_tween.tween_method(func(k:float):
		camera.global_position=start_at.lerp(finish.origin,k)+Vector3.DOWN*.05*sin(k*PI*3.0)*(1.0-k)
		camera.global_basis=Basis(turn.slerp(Quaternion(finish.basis),smoothstep(.12,1.,k))),0.,1.,1.7).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	entry_tween.chain().tween_callback(func(): walking=false)
	if kind == "mountains" or (kind == "lake" and not h.survival.seasons.winter): lapping.play()
	if fire_lit: crackle.play()
	h.message.text = ("Cold air. The ice creaks, far out." if kind == "lake" and h.survival.seasons.winter else KIND_TEXT[kind]) if fresh else "Back out at the camp."
	show_traces()
	if fresh and kind == "woods" and h.survival.gear.has("Snare") and snare_set_day == h.day-1:
		h.message.text += " " + check_snare()
	camp_buttons()

# v66 (Agge): the night shows in the morning. Prints come out of the trees,
# circle the camper and go back; nothing says what made them.
var trace_root: Node3D
func show_traces() -> void:
	if trace_root != null and is_instance_valid(trace_root): trace_root.queue_free()
	trace_root = null
	var t: Dictionary = h.survival.trace
	if t.is_empty() or int(t.get("day",-1)) != h.day or str(t.get("kind","")) == "": return
	var k: String = t.kind
	trace_root = Node3D.new()
	root.add_child(trace_root)
	if light_winter: trace_root.position.y = 0.012
	var mud := hp.flat("394653" if light_winter else "2e271f")
	var r := RandomNumberGenerator.new()
	r.seed = h.day*31 + h.stop_number
	var side := -1.0 if r.randf() < 0.5 else 1.0
	# From the tree line, past the fire, to just behind where you stand.
	var pts := [Vector3(side*9.0,0,9.5),Vector3(side*4.5,0,7.0),Vector3(side*1.9,0,4.6),Vector3(side*1.2,0,1.6),Vector3(side*0.4,0,-0.6)]
	# v74: or all the way round the camper and off again, on a night nothing came.
	if t.get("circle",false):
		var pose := parking_pose()
		var mid: Vector3 = pose.origin - ORIGIN
		mid.y = 0.0
		var fwd: Vector3 = pose.basis.z
		var across: Vector3 = pose.basis.x
		pts = [mid + across*10.0 + fwd*3.0]
		for i in 15:
			var a := TAU*float(i)/14.0
			pts.append(mid + across*cos(a)*2.9 + fwd*sin(a)*6.4)
		pts.append(mid - across*9.0 - fwd*4.0)
	# v76: the man from the road slept across the clearing: a cold fire ring,
	# and one line of prints that goes past it and on north, not to you.
	if t.get("walker",false):
		var pose := parking_pose()
		var mid: Vector3 = pose.origin - ORIGIN
		mid.y = 0.0
		var fwd: Vector3 = pose.basis.z
		var across: Vector3 = pose.basis.x
		var ring: Vector3 = mid + fwd*15.0 + across*2.2
		var stone := hp.flat("6d6a63")
		var ash := hp.flat("8b8780")
		var coal := hp.flat("201c19")
		hp.cyl(ring+Vector3(0,0.005,0),0.42,0.012,ash).reparent(trace_root,false)
		for i in 8:
			var a := TAU*i/8.0 + r.randf_range(-0.12,0.12)
			var sb := hp.bx(ring+Vector3(cos(a)*0.62,0.09,sin(a)*0.62),Vector3(0.3,0.19,0.24),stone,trace_root)
			sb.rotation.y = a + r.randf_range(-0.4,0.4)
		for i in 3:
			var st := hp.bx(ring+Vector3(r.randf_range(-0.2,0.2),0.03,r.randf_range(-0.2,0.2)),Vector3(0.42,0.05,0.05),coal,trace_root)
			st.rotation.y = r.randf_range(0,TAU)
		pts = [mid - across*10.0 + fwd*8.0, ring - across*0.9, ring + fwd*1.2 + across*0.6, mid + across*6.0 + fwd*15.0]
	var step := 0.55 if k == "feet" else (0.4 if k == "paws" else 0.5)
	var n := 0
	for i in pts.size()-1:
		var a: Vector3 = pts[i]
		var b: Vector3 = pts[i+1]
		var dist := a.distance_to(b)
		var dir := (b-a).normalized()
		var yaw := atan2(dir.x,dir.z)
		var d := 0.0
		while d < dist:
			var p: Vector3 = a + dir*d
			var off := Vector3(dir.z,0,-dir.x)*(0.11 if n % 2 == 0 else -0.11)
			match k:
				"feet":
					foot_print(on_ground(kind,p+off),yaw + r.randf_range(-0.15,0.15),mud)
				"paws":
					for toe in 4:
						var tp := on_ground(kind,p) + off*0.6 + Vector3(r.randf_range(-0.03,0.03),0.004,r.randf_range(-0.03,0.03)) + dir*(0.06 if toe > 0 else -0.02) + Vector3(dir.z,0,-dir.x)*(toe-1.5)*0.035*(1 if toe > 0 else 0)
						var c := hp.cyl(tp,0.045 if toe == 0 else 0.022,0.006,mud)
						c.reparent(trace_root,false)
				"hooves":
					for half in [-1,1]:
						var hm := hp.bx(on_ground(kind,p)+off*0.7+Vector3(dir.z,0,-dir.x)*half*0.025+Vector3(0,0.004,0),Vector3(0.035,0.006,0.09),mud,trace_root)
						hm.rotation.y = yaw
				"drag":
					var dm := hp.bx(on_ground(kind,p)+Vector3(0,0.012,0),Vector3(0.32,0.006,step*0.9),mud,trace_root)
					dm.rotation.y = yaw + r.randf_range(-0.08,0.08)
			d += step
			n += 1
	# Feet stop by the camper and mill about there.
	if k == "feet" and not t.get("circle",false) and not t.get("walker",false):
		for i in 7:
			foot_print(Vector3(r.randf_range(-1.2,1.2),0,r.randf_range(-1.4,-0.3)),r.randf_range(0,TAU),mud)

func foot_print(at: Vector3, yaw: float, mud: Material) -> void:
	var fwd := Vector3(sin(yaw),0,cos(yaw))
	var sole := hp.bx(at+fwd*0.04+Vector3(0,0.004,0),Vector3(0.1,0.006,0.16),mud,trace_root)
	sole.rotation.y = yaw
	var heel := hp.cyl(at-fwd*0.09+Vector3(0,0.004,0),0.045,0.006,mud)
	heel.reparent(trace_root,false)

func camp_buttons() -> void:
	h.clear_choices()
	if station != "camp":
		h.button("Step back",func(): walk_to("camp"),h.choices)
	else: h.button("Back inside [Esc]",go_in,h.choices)

# ---------------------------------------------------------------- stations
# v64 (Agge): no free roaming, but you can go where you click. Each place
# has one fixed spot to stand; going there is a short fade with footsteps,
# like the door. [where you stand, what you look at]
const STATIONS := {
	"camp":[CAMP_EYE,CAMP_LOOK],
	"Campfire":[Vector3(0.55,1.45,FIRE.z-1.55),Vector3(0,0.15,FIRE.z)],
	"Lake shore":[Vector3(-1.6,1.62,SHORE_Z-1.7),Vector3(-1.6,0.1,SHORE_Z+3.5)],
	"Dock":[Vector3(3.15,DOCK_Y+1.6,SHORE_Z-0.3),Vector3(3.15,0.5,DOCK_END+3.0)],
	"Creek":[Vector3(1.2,1.6,10.2-2.1),Vector3(1.2,0.0,10.4)],
	"Farmhouse":[Vector3(-3.6,1.62,13.9-3.2),Vector3(-4.0,1.3,13.9)],
	"Game trail":[Vector3(1.0,1.62,10.5-2.8),Vector3(1.0,0.2,12.5)],
	"Rain barrel":[Vector3(-0.92,1.62,11.8),Vector3(-0.6,0.56,13.2)],
	"Berry bushes":[Vector3(-1.9,1.62,5.3),Vector3(-3.0,0.3,7.6)],
	"Water pump":[Vector3(3.9,1.62,9.2),Vector3(5.0,0.75,11.4)],
	"Tents":[Vector3(-3.6,1.62,8.0),Vector3(-5.7,0.45,10.9)],
}
var station := "camp"
var base_rot := Vector3(-9,180,0)
var walking := false
var entry_tween:Tween

func station_transform(name: String) -> Transform3D:
	if name == "Wreck":
		# Two steps short of it, on the side you come from.
		var car := wreck.position
		var side := Vector2(0,4.4)-Vector2(car.x,car.z)
		var at := Vector2(car.x,car.z)+side.normalized()*3.3
		var eye := Vector3(at.x,1.62+terrain.stand(kind,at.x,at.y),at.y)
		return Transform3D(Basis(),ORIGIN+eye).looking_at(ORIGIN+car+Vector3(0,0.55,0),Vector3.UP)
	var st: Array = STATIONS[name]
	var stand: Vector3 = st[0]
	if name != "Dock": stand.y += terrain.stand(kind,stand.x,stand.z)
	return Transform3D(Basis(),ORIGIN+stand).looking_at(ORIGIN+st[1],Vector3.UP)

# v0.94 (Agge): you walk there. One movement, round the fire and the stump,
# over the ground as it lies, with the camper behind you.
func in_the_way() -> Array:
	var out := [[Vector2(0,4.4),1.25],[Vector2(2.5,3.8),0.75]]
	match camp_variant:
		0: out.append_array([[Vector2(0,5.95),0.95],[Vector2(-1.5,4.1),0.9]])
		1: out.append_array([[Vector2(0,5.95),0.95],[Vector2(-1.5,4.1),0.8],[Vector2(3.6,6.7),1.35]])
		_: out.append_array([[Vector2(-1.5,4.1),0.9],[Vector2(0.1,6.0),0.75]])
	if kind == "lake": out.append([Vector2(-6.6,9.7),1.4])
	for s in grove.sprites:
		if s.texture == null or not s.visible or kind_of(s.get_parent()) != kind: continue
		if s.texture.get_height()*s.pixel_size < 0.6: continue
		out.append([Vector2(s.position.x,s.position.z),footing.radius(s)+0.45])
	return out
const footing := preload("res://footing.gd")

func way(from: Vector2, to: Vector2) -> PackedVector2Array:
	var pts := PackedVector2Array()
	var steps := maxi(6,int(from.distance_to(to)/0.4))
	for i in steps+1: pts.append(from.lerp(to,float(i)/steps))
	var round_it := in_the_way()
	for pass_no in 14:
		for i in range(1,steps):
			for o in round_it:
				var off: Vector2 = pts[i]-o[0]
				if off.length() < o[1]:
					# Dead centre: step to the left of it.
					if off.length() < 0.05: off = (to-from).orthogonal().normalized()*0.05
					pts[i] = o[0]+off.normalized()*o[1]
		for i in range(1,steps): pts[i] = pts[i].lerp((pts[i-1]+pts[i+1])*0.5,0.5)
	return pts

func walk_to(name: String) -> void:
	if walking or not (STATIONS.has(name) or name == "Wreck") or name == station: return
	walking = true
	h.clear_choices()
	var goal := station_transform(name)
	await stroll(goal,name == "Dock")
	if not active: return
	base_rot = camera.rotation_degrees
	look_yaw = 0.0
	station = name
	# v76: on a bad ankle the last steps in show.
	if h.get("pov") != null and int(h.survival.sprain) > 0: await h.pov.limp(camera,2)
	walking = false
	camp_buttons()

# Carries the camera to a place on foot. Also used by the scenes in chores.gd.
func stroll(goal: Transform3D, high := false, pace := 2.7) -> void:
	var from := camera.global_position-ORIGIN
	var to := goal.origin-ORIGIN
	var pts := way(Vector2(from.x,from.z),Vector2(to.x,to.z))
	var marks := PackedFloat32Array([0.0])
	for i in range(1,pts.size()): marks.append(marks[i-1]+pts[i].distance_to(pts[i-1]))
	var length := marks[marks.size()-1]
	if length < 0.25:
		var t := create_tween()
		t.tween_property(camera,"global_transform",goal,0.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		await t.finished
		return
	var time := clampf(length/pace,0.9,4.4)
	var start := Quaternion(camera.global_basis.orthonormalized())
	var finish := Quaternion(goal.basis.orthonormalized())
	var from_lift := from.y-terrain.stand(kind,from.x,from.z)
	var to_lift := to.y-terrain.stand(kind,to.x,to.z)
	var said := [0.0]
	var step_sound = h.sound.get_sound("steps") if h.sound != null else null
	if step_sound != null: h.sound.sfx("powder" if h.survival.seasons.winter else "steps",-11.0)
	# Which way you face while you walk: where you are going, a little down.
	var ahead := func(d: float) -> Quaternion:
		var i := 1
		while i < marks.size()-1 and marks[i] < d+1.2: i += 1
		var j := maxi(0,i-3)
		var dir := (pts[i]-pts[j]).normalized()
		return Quaternion(Basis.looking_at(Vector3(dir.x,-0.16,dir.y),Vector3.UP))
	var step := func(k: float):
		if not active: return
		var d := k*length
		var i := 1
		while i < marks.size()-1 and marks[i] < d: i += 1
		var f := (d-marks[i-1])/maxf(0.001,marks[i]-marks[i-1])
		var p := pts[i-1].lerp(pts[i],f)
		var y: float = terrain.stand(kind,p.x,p.y)
		if high: y = maxf(y,lerpf(y,DOCK_Y,smoothstep(0.86,1.0,k)))
		var bob := absf(sin(d*PI/0.78))*0.045*sin(k*PI)
		camera.global_position = ORIGIN+Vector3(p.x,y+lerpf(from_lift,to_lift if not high else to.y-DOCK_Y,k)+bob,p.y)
		var gaze := start.slerp(ahead.call(d),smoothstep(0.0,minf(0.35,0.9/time),k))
		camera.global_basis = Basis(gaze.slerp(finish,smoothstep(0.55,1.0,k)))
		camera.rotation.z = sin(d*PI/0.78)*0.006*sin(k*PI)
		if d-said[0] > 2.6 and k < 0.8:
			said[0] = d
			if step_sound != null: h.sound.sfx("powder" if h.survival.seasons.winter else "steps",-13.0)
	var walk := create_tween()
	walk.tween_method(step,0.0,1.0,time).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await walk.finished
	if active: camera.global_transform = goal

# Back to the step and in through the door.
func go_in() -> void:
	if walking or not active: return
	walking = true
	h.clear_choices()
	var pose := parking_pose()
	var door := ORIGIN+EYE-pose.basis.x*0.35
	door.y = ORIGIN.y+1.7
	await stroll(Transform3D(Basis.looking_at(-pose.basis.x+Vector3.UP*0.02,Vector3.UP),door),false,3.4)
	walking = false
	if active: h.close_detail()

# Called from main.close_detail when the camp view closes.
# A short winter day still reaches dusk before the last action.
# Sample around a cylinder so the cloud bank wraps at the panorama seam.
static var cloud_bank:Texture2D
static func cloud_map()->Texture2D:
	if cloud_bank: return cloud_bank
	var noise:=FastNoiseLite.new()
	noise.seed=218
	noise.frequency=.021
	noise.fractal_octaves=5
	var im:=Image.create(1024,512,false,Image.FORMAT_RGBA8)
	for x in 1024:
		var a:=TAU*x/1024.
		var u:=163.*cos(a)
		var v:=163.*sin(a)
		for y in range(145,246):
			var t:=float(246-y)
			var n:=noise.get_noise_3d(u,v,3.*y)+.18*smoothstep(0.,38.,t)
			if n<.11: continue
			var col:=Color("afa6a0") if n<.14 else (Color("9899a0") if n<.26 else Color("626d80"))
			col.a=.84*smoothstep(0.,23.,t)*smoothstep(145.,187.,y)
			im.set_pixel(x,y,col)
	cloud_bank=ImageTexture.create_from_image(im)
	return cloud_bank

func light_camp(e:Environment=null,sky:ProceduralSkyMaterial=null,sun:DirectionalLight3D=null) -> void:
	if not e: e=h.env.environment
	if not sky: sky=h.stage.sky
	if not sun: sun=h.sun
	last_light = h.energy
	var length := maxi(2,h.survival.day_len)
	var phase := clampf(float(length - last_light)/(length - 1),0.0,1.0)
	var daylight := sin(phase * PI)
	var dawn := phase < 0.5
	var foggy: bool = h.survival.seasons.weather == "fog"
	var wet: bool = h.survival.seasons.weather in ["drizzle","storm"]
	var winter: bool = h.survival.seasons.winter
	var cloud := 0.72 if foggy or wet else 0.0
	var horizon := Color("e2b598") if dawn else Color("ed9968")
	var zenith := Color("445a75") if dawn else Color("383d62")
	var sun_color := Color("f8ce9a") if dawn else Color("ffad70")
	if winter: horizon = horizon.lerp(Color("b1b8c5"),0.36)
	var mist := Color("99a6aa")
	sky.sky_top_color = zenith.lerp(Color("405f76"),daylight).lerp(mist,cloud)
	sky.sky_horizon_color = horizon.lerp(Color("b6c3c4"),daylight).lerp(mist,cloud)
	sky.ground_horizon_color = sky.sky_horizon_color

	e.ambient_light_color = Color("8397b3").lerp(Color("a0b6c4"),daylight)
	e.ambient_light_energy = 0.53 - 0.01 * daylight
	e.fog_light_color = Color("59697a").lerp(Color("829497"),daylight)
	e.fog_density = 0.004 + 0.002 * (1.0 - daylight)
	if foggy:
		e.fog_density = 0.024
		e.fog_light_color = Color("89989d")
	elif wet:
		e.fog_density = .019 if h.survival.seasons.weather=="storm" else .012
		sky.sky_horizon_color=sky.sky_horizon_color.darkened(.24 if h.survival.seasons.weather=="storm" else .08)
		sky.ground_horizon_color=sky.sky_horizon_color
	light_weather = h.survival.seasons.weather
	light_winter = winter
	light_night = h.night
	grove.expose(daylight,dawn,light_weather,winter,light_night)
	var living:=grove.palette(daylight,dawn,light_weather,winter,light_night)
	if zombie.has_method("unlit"): zombie.unlit(living)
	for child in zombie.get_children():
		if child is Sprite3D:
			child.shaded=false
			child.modulate=living
	fauna.expose(living,light_night)
	for holder in [rod,bobber,fire_node]:
		for child in holder.get_children():
			if child is Sprite3D and child != fire_sprite:
				child.shaded = false
				child.modulate = grove.palette(daylight,dawn,light_weather,winter,light_night)
	for area in branch_areas:
		var pile: Sprite3D = area.get_meta("sprite")
		pile.modulate = grove.palette(daylight,dawn,light_weather,winter,light_night)
		pile.set_meta("shade",pile.modulate)
		pile.set_meta("dusk_base",pile.modulate)
	sun.light_energy = (0.50 + 0.29 * daylight) * (1.0 - cloud * 0.75)
	sun.light_color = sun_color.lerp(Color("fff3dc"),daylight).lerp(mist,cloud)
	sun.rotation_degrees = Vector3(-12.0 - 26.0 * daylight,119.0 + phase*116.0,0)
	# v76: a quiet day is warm and clear: more sun, golden, less haze.
	if h.survival.quiet != null and h.survival.quiet.today() and not h.night:
		sun.light_energy += 0.2
		sun.light_color = sun.light_color.lerp(Color("ffd08e"),0.5)
		e.fog_density *= 0.45
		e.ambient_light_color = e.ambient_light_color.lerp(Color("f2d6a6"),0.35)
	var ridge_tint := (Color("a3aabc") if dawn else Color("ad94a3")).lerp(Color("dae3e1"),daylight)
	if light_night:
		sky.sky_top_color = Color("10192c")
		sky.sky_horizon_color = Color("354354") if not foggy else Color("465563")
		sky.ground_horizon_color = sky.sky_horizon_color
		e.fog_light_color = Color("2c3949")
		e.ambient_light_color = Color("93a8cb")
		e.ambient_light_energy = 0.29
		sun.light_energy = 0.14
		sun.light_color = Color("acc7ea")
		ridge_tint = Color("586c85")
	sky.sky_cover=cloud_map()
	var tint:= (Color("e9b9af") if dawn else Color("eda189")).lerp(Color("b2c9d6"),daylight)
	if light_night: tint=Color("314560")
	if wet: tint=tint.darkened(.27)
	tint.a=.18 if foggy else .79
	sky.sky_cover_modulate=tint
	for material in ridges:
		material.albedo_color = ridge_tint.lightened(0.20) if foggy else ridge_tint
		material.disable_fog = not foggy and not wet
	if outlook != null: outlook.light(ridge_tint,foggy)
	# The water shows the sky it is under, and lies still under winter ice.
	for wm in [water_mat,creek_mat]:
		if wm == null: continue
		var s_col: Color = sky.sky_horizon_color
		wm.set_shader_parameter("sky",s_col.lerp(Color("c9d3d6"),0.15))
		wm.set_shader_parameter("deep",Color("17262b").lerp(s_col,0.12).darkened(0.25 if h.night else 0.0))
		wm.set_shader_parameter("rainfall",.95 if h.survival.seasons.weather=="storm" else (.36 if h.survival.seasons.weather=="drizzle" else 0.))
		wm.set_shader_parameter("ice",1.0 if winter and wm == water_mat else 0.0)
	h.stage.frost.camp_light(self,e,sky,sun)
	preload("res://footing.gd").settle(self)
	for patch in summer_cover: patch.visible = not winter

func on_close() -> void:
	if not active: return
	active = false
	if carrying > 0:
		h.survival.jobs.pour(carrying,"raw",false,h.survival.roll(25))
		carrying = 0
	company_at_fire()
	if entry_tween and entry_tween.is_valid(): entry_tween.kill()
	walking=false
	fade.color.a=0
	dusk_woods.hide_watcher()
	door_sound()
	end_fishing()
	returning = false
	lapping.stop()
	crackle.stop()
	if zgroan.playing: zgroan.stop()
	zombie.visible = false
	if beast != null: beast.visible = false
	zstate = "hidden"
	root.visible = false
	rig.visible = false
	for area in spots: area.visible = false
	var e: Environment = h.env.environment
	# v69 merge: closing a view that never opened the stop has nothing to restore.
	if saved.has("sky_top"):
		h.stage.sky.sky_top_color = saved.sky_top
		h.stage.sky.sky_cover = saved.cover
		h.stage.sky.sky_cover_modulate = saved.cover_mod
		h.stage.sky.sky_horizon_color = saved.sky_horizon
		h.stage.sky.ground_horizon_color = saved.ground_horizon
		e.ambient_light_color = saved.amb
		e.ambient_light_energy = saved.amb_e
		e.fog_light_color = saved.fog
		e.fog_density = saved.fog_d
		h.sun.light_energy = saved.sun_e
		h.sun.light_color = saved.sun_c
		h.sun.rotation_degrees = saved.sun_r
	bite_label.visible = false
	if not report.is_empty():
		h.message.text = "Back in the camper. " + " ".join(report.slice(maxi(0,report.size()-3)))
		report.clear()

# ---------------------------------------------------------------- per frame

func _process(delta: float) -> void:
	if not active: return
	if last_light != h.energy or light_weather != h.survival.seasons.weather or light_winter != h.survival.seasons.winter or light_night != h.night: light_camp()
	grove.tick(delta,kind if h.detail_mode=="camp" and not h.event_active and h.ambience.quiet_day!=h.day else "")
	dusk_woods.tick(self,delta)
	if h.detail_mode=="camp": fauna.tick(delta)
	animate_fire(delta)

	update_zombie(delta)
	if fishing: update_fishing(delta)
	elif h.detail_mode == "camp" and not h.animation_busy:
		# Look a little left and right with the mouse near the edges, like inside.
		var target: float = h.head_key*30.0
		if h.mouse_seen and h.head_key == 0.0:
			var m: Vector2 = h.get_viewport().get_mouse_position()/Vector2(h.get_viewport().get_visible_rect().size)
			var dx: float = m.x-0.5
			if absf(dx) > 0.3 and m.y < 0.82: target = -signf(dx)*clampf((absf(dx)-0.3)/0.18,0,1)*30.0
		look_yaw = lerpf(look_yaw,target,clampf(delta*3.0,0,1))
		if not walking: camera.rotation_degrees = Vector3(base_rot.x,base_rot.y+look_yaw,base_rot.z)

# Branches twinkle softly so you can tell what can be taken.
func shimmer() -> void:
	var t := Time.get_ticks_msec()*0.001
	for i in branch_areas.size():
		var area: Node3D = branch_areas[i]
		if not area.visible or h.interaction_visuals.current == area: continue
		var s: Sprite3D = area.get_meta("sprite")
		var p := 0.5+0.5*sin(t*2.4+i*1.7)
		var base: Color = s.get_meta("shade",Color.WHITE)
		s.modulate = base * Color.WHITE.lerp(Color(1.20,1.15,1.05),p*p*p)
		s.set_meta("dusk_base",base)

# ---------------------------------------------------------------- clicks

func click(area: Node3D) -> void:
	if not active or fishing or walking or h.animation_busy or zstate == "coming": return
	var label := str(area.get_meta("label"))
	if (STATIONS.has(label) or label == "Wreck") and station != label:
		await walk_to(label)
		if not active: return
	match label:
		"Dry branches": take_branch(area)
		"Campfire": fire_menu()
		"Lake shore", "Creek", "Rain barrel", "Water pump": water_menu(str(area.get_meta("label")))
		"Berry bushes": forage_menu()
		"Dock": fish_menu()
		"Farmhouse": house_menu()
		"Tents": tents_menu()
		"Wreck": wreck_menu()
		"Game trail": snare_menu()

# v67 (Agge): firewood is work. Dead branches are too thick to snap by hand:
# it takes the hatchet, the saw or at least a knife, and a part of the day.
func cutting_tool() -> String:
	var g = h.survival.gear
	for t in ["Hatchet","Hand saw","Pocketknife"]:
		if g.has(t): return t
	return ""

func take_branch(area: Node3D) -> void:
	camp_buttons()
	var tool := cutting_tool()
	if not h.survival.pace.job_open("wood"):
		h.message.text = "Dead branches, gray and dry. " + h.survival.pace.NOT_YET
		return
	if h.survival.wood >= 6 and h.survival.sticks >= h.survival.STICK_CAP:
		h.message.text = "Dry branches. You already have all the wood you can store."
		return
	h.message.text = "Dead branches, gray and dry. The thin ones snap by hand. The thick ones don't."
	# v0.91 (Agge): anybody can gather sticks. Chopping is the bigger job.
	# v0.94: sticks light a fire, firewood keeps it. Two things, two jobs.
	var st: Button = h.button("Gather sticks · 1 daylight",func(): gather_sticks(area),h.choices)
	st.disabled = h.energy <= 0 or h.survival.sticks >= h.survival.STICK_CAP
	if tool == "" or h.survival.wood >= 6 or h.survival.place.left("wood") <= 0: return
	var b: Button = h.button("Chop firewood with the %s · 2 daylight" % tool.to_lower(),func(): cut_wood(area,tool),h.choices)
	b.disabled = h.energy < 2

func gather_sticks(area: Node3D) -> void:
	if not h.spend_energy(): return
	h.survival.place.take("sticks")
	var got: int = h.survival.give("sticks",2)
	if h.chores.on(): await h.chores.gather_sticks(area,got)
	else: h.survival.sfx("branch")
	if not active: return
	noise(0.2)
	h.message.text = "An armful of dry sticks. They catch fast and they're gone fast."
	report.append("Gathered sticks.")
	if h.survival.place.left("wood") <= 0 and h.survival.place.left("sticks") <= 0:
		area.set_meta("taken",true)
		area.visible = false
		h.interaction_visuals.hover(null)
	camp_buttons()

func cut_wood(area: Node3D, tool: String) -> void:
	if h.energy < 2: return
	h.survival.jobs.spend(2)
	var want := 4 if tool == "Hatchet" else (3 if tool == "Hand saw" else 2)
	var got: int = h.survival.place.take("wood",want)
	got = h.survival.give("wood",got)
	area.set_meta("taken",true)
	area.visible = false
	h.interaction_visuals.hover(null)
	# v0.94 (Agge): on the block, with the axe, and the pile stays.
	if h.chores.on(): await h.chores.chop(got,tool)
	else:
		h.survival.sfx("chop")
		h.chores.add_to_pile(got)
	if not active: return
	noise(0.4)
	var text := "You cut and stack it by the door. " + "%s" % ("Plenty for tonight." if got >= 3 else ("Enough for the stove." if got >= 2 else "Not much, but it'll burn."))
	var worn: String = h.survival.gear.wear(tool)
	if worn != "": text += " " + worn
	h.message.text = text
	report.append("Cut firewood.")
	camp_buttons()

# v67: berries along the edge, while they last. Not all of them are kind.
func forage_menu() -> void:
	camp_buttons()
	var place = h.survival.place
	if place.left("forage") <= 0:
		h.message.text = "Bare twigs. Whatever grew here has been picked, by you or by something else."
		return
	h.message.text = "Low bushes heavy with dark berries. Some of them you know. Some of them you don't."
	var b: Button = h.button("Pick berries · 1 daylight",func():
		if not h.spend_energy(): return
		await h.chores.berries()
		if not active: return
		place.take("forage")
		sync_berries()
		var s = h.survival
		var got: int = s.give("food",1 if s.roll(60) else 2)
		var text := "Your fingers go purple. A bag of berries for the fridge."
		if s.roll(18):
			s.sick = maxi(s.sick,1)
			text += " A few tasted wrong. Your stomach has opinions about it later."
		report.append("Picked berries.")
		h.message.text = text
		camp_buttons(),h.choices)
	b.disabled = h.energy <= 0

func fire_menu(just_lit := "") -> void:
	var g = h.survival.gear
	camp_buttons()
	if not fire_lit:
		h.message.text = "A ring of blackened stones. Sticks to catch, firewood to last. Smoke carries a long way."
		if not enough_to_burn() or not g.can_light(): return
		var b: Button = h.button("Build and light a fire · 1 daylight",light_fire,h.choices)
		b.visible = h.survival.pace.job_open("fire")
		b.disabled = h.energy <= 0
		return
	h.message.text = just_lit if just_lit != "" else "The fire crackles. Warmth on your face, cold at your back."
	if h.survival.raw_meat > 0:
		h.button("Roast the raw meat (%d)" % h.survival.raw_meat,roast,h.choices)
	var sit: Button = h.button("Sit by the fire",sit_by_fire,h.choices)
	sit.disabled = sat_day == h.day
	if sit.disabled: sit.tooltip_text = "You've already rested by the fire today."

# Sticks and a log, or two armfuls of sticks: that burns, but not for long.
func enough_to_burn() -> bool:
	var s = h.survival
	return s.sticks >= 2 or (s.sticks >= 1 and s.wood >= 1) or s.wood >= 2

func light_fire() -> void:
	var g = h.survival.gear
	if not enough_to_burn() or not g.can_light() or h.energy <= 0: return
	if not g.light_fire():
		h.spend_energy()
		h.message.text = "The fire steel only throws sparks into the damp wood. Try again."
		return
	var s = h.survival
	var lasting: bool = s.wood >= 1
	if s.sticks >= 1:
		s.give("sticks",-1 if lasting else -2)
		if lasting: s.give("wood",-1)
	else: s.give("wood",-2)
	h.spend_energy()
	await h.chores.light_fire(g.last_fire)
	if not active: return
	fire_lit = true
	fire_day = h.day
	h.survival.noise += 1
	update_fire_visual()
	crackle.play()
	noise(1.2)
	h.survival.change_mood(3)
	# v67: a fire that matters. Animals keep away from it tonight, you go to
	# bed warm, and meat cooks on it without the pot. Things that walk on
	# two legs see the smoke, though.
	if lasting: h.survival.camp_fire_day = h.day
	h.message.text = "The sticks catch, and the log after them. A real fire. The smoke will carry, though." if lasting else "The sticks catch. It won't last the evening, but it's a fire."
	report.append("You lit a fire.")
	fire_menu.call_deferred(h.message.text)

func roast() -> void:
	var n: int = h.survival.raw_meat
	if n <= 0: return
	h.survival.give("raw_meat",-n)
	await h.chores.roast(n)
	if not active: return
	var per := 2 + (1 if h.survival.gear.has("Pocketknife") else 0)
	var got: int = h.survival.give("food",n*per)
	h.survival.change_mood(4)
	steam_puff()
	noise(0.8)
	h.message.text = "You roast the meat on sticks over the flames. Food +%d. Mood +4. The smell drifts into the trees." % got
	report.append("Roasted meat: food +%d." % got)
	camp_buttons()

func sit_by_fire() -> void:
	sat_day = h.day
	h.survival.change_mood(6)
	h.survival.warmth = mini(100,h.survival.warmth+20)
	h.survival.fire_warm_day = h.day
	h.update_status()
	h.message.text = "You sit on the log and let the heat into your hands, your feet, your back. You'll go to bed warm."
	report.append("Rested by the fire.")
	camp_buttons()

# v59: same rule as the stop menu. 1 energy to carry it, in whatever you
# have; boiling, filtering or drinking it raw is a free choice after.
func water_menu(label: String) -> void:
	camp_buttons()
	var j = h.survival.jobs
	h.message.text = "Cold water over stones. You can't see what's upstream." if label == "Creek" else "Brown-gray lake water. It smells of weeds."
	if label == "Rain barrel":
		if h.survival.place.left("barrel") <= 0:
			h.message.text = "The barrel is down to sludge and drowned leaves."
			return
		h.message.text = "Rainwater, dark under a skin of leaves."
	if label == "Water pump":
		if h.survival.place.left("barrel") <= 0:
			h.message.text = "You work the handle. Air, a cough of rust, and nothing more."
			return
		h.message.text = "The handle is stiff. Deep down, something gurgles."
	if j.water_day == h.day:
		h.message.text += " You've carried all the water you can today."
		return
	var own: Array = j.owned_vessels()
	if own.is_empty(): h.message.text += " You have nothing to carry water in."
	if not own.is_empty():
		var b: Button = h.button("Fetch water · 1 daylight",func(): fill(label,own[0]),h.choices)
		b.disabled = h.energy <= 0
	h.button("Drink from your hands",func():
		var text: String = j.drink_raw(h.survival.roll(40))
		h.message.text = text
		report.append(text)
		camp_buttons(),h.choices)

func fill(label: String, v: Array) -> void:
	var j = h.survival.jobs
	if j.water_day == h.day or not h.spend_energy(): return
	j.water_day = h.day
	if label in ["Rain barrel","Water pump"]: h.survival.place.take("barrel")
	await h.chores.fetch(label,str(v[0]))
	if not active: return
	noise(0.5)
	var n: int = j.carry_all()
	# v0.98: only what you can do with it. Leave now, and it goes in as it is.
	h.clear_choices()
	carrying = n
	var filled: Array = [str(v[1])]
	for w in j.owned_vessels():
		if filled.size() < 2 and str(w[1]) != filled[0]: filled.append(str(w[1]))
	h.message.text = "You fill %s. Now what?" % " and ".join(filled)
	var g = h.survival.gear
	# v67 (Agge): boiling needs the pot, wherever the flame is.
	if not g.has("Pot"): pass
	elif fire_lit and fire_day == h.day:
		var bf: Button = h.button("Boil it over the fire",func(): treated(n,"fire"),h.choices)
		bf.disabled = false
	elif g.can_light():
		var bs: Button = h.button("Boil it on the stove",func(): treated(n,"boil"),h.choices)
		bs.disabled = false
	if g.has("Gravity filter") or g.has("Water filter"):
		h.button("Run it through the filter",func(): treated(n,"filter"),h.choices)
	if g.has("Water tablets"):
		h.button("Drop in a tablet",func(): treated(n,"tablet"),h.choices)
	h.button("Drink your fill, keep the rest as it is",func(): treated(n,"raw",true),h.choices)
	h.button("Keep it as it is",func(): treated(n,"raw"),h.choices)

var carrying := 0
func treated(n: int, how: String, drink: bool = false) -> void:
	var j = h.survival.jobs
	carrying = 0
	if how == "fire":
		steam_puff()
	# v81: the filter, the tablet or the drink itself is seen.
	if h.anims != null:
		if how == "tablet": h.anims.held_use("Water tablets")
		elif how == "filter" and h.survival.gear.has("Water filter"): h.anims.held_use("Water filter")
		elif drink and h.survival.gear.has("Canteen"): h.anims.held_use("Canteen")
	var sick: bool = how == "raw" and h.survival.roll(25)
	var text: String = j.pour(n,how,drink,sick)
	h.message.text = text
	report.append(text)
	camp_buttons()

# v67 (Agge): the farm is searched room by room. Each room is a part of the
# day and some noise; what's in it depends on the room and on how many
# people came before you.
const ROOM_WORDS := {"kitchen":"the kitchen","cellar":"the cellar","barn":"the barn"}
func house_menu() -> void:
	camp_buttons()
	var place = h.survival.place
	var rooms: Array = place.stock.get("rooms",[])
	if rooms.is_empty():
		h.message.text = "You've been through every room that's still standing. You don't want to go back in."
		return
	h.message.text = "The door hangs open. Dark inside. Something could be there, or something useful."
	for room in rooms:
		var b: Button = h.button("Search %s · 2 daylight" % ROOM_WORDS[room],search_room.bind(room),h.choices)
		b.disabled = h.energy < 2

func search_room(room: String) -> void:
	if h.energy < 2: return
	var s = h.survival
	s.jobs.spend(2)
	var place = s.place
	(place.stock.rooms as Array).erase(room)
	searched_house = h.stop_number
	var lamp: bool = h.has_flashlight and h.flashlight_uses > 0
	var odds: Dictionary = s.chance(70,[[lamp,10,"a light"],[s.has_trait("scout"),10,"a scout"]])
	noise(1.0)
	if not s.roll(odds.pct):
		var dmg := rng.randi_range(9,18)
		h.health = maxi(1,h.health-dmg)
		h.update_status()
		var bad := ["The floor gives way under you. You climb out bruised, with nothing.",
			"Something was living in there. It comes at you out of the dark and you get out, scratched and shaking.",
			"A shelf comes down on you. Nothing on it worth the bruise."]
		h.message.text = bad[["cellar","kitchen","barn"].find(room) % bad.size()] + " Health -%d." % dmg
		report.append("Hurt in the farmhouse.")
		camp_buttons()
		return
	var rich: float = place.richness()
	var found := []
	var extra := ""
	match room:
		"kitchen":
			if s.give("food",maxi(1,int(round(rng.randi_range(2,5)*rich)))) > 0: found.append("tins at the back of a cupboard")
			if s.roll(50) and s.give("matches",1) > 0: found.append("a box of matches")
		"cellar":
			if s.give("water",maxi(1,int(round(rng.randi_range(4,7)*rich)))) > 0: found.append("sealed jugs of water")
			if s.pharmacy_keys:
				s.pharmacy_keys = false
				if s.give("medicine",2) > 0: found.append("a locked steel cabinet the pharmacy keys open, pills inside")
			elif s.roll(45) and s.give("medicine",1) > 0: found.append("a bottle of pills")
			if s.roll(45) and s.give("food",1) > 0: found.append("a jar of preserves")
		"barn":
			if s.roll(80) and s.give("scrap",rng.randi_range(2,3)) > 0: found.append("scrap metal")
			if s.roll(55):
				s.jobs.add_fuel(rng.randi_range(10,20))
				found.append("a can with fuel in it")
			if s.roll(45):
				var tool: String = s.jobs.find_gear()
				if tool != "": found.append("a %s on a nail" % tool.to_lower())
			if h.day >= 4 and s.roll(12):
				var part: String = s.goals.find_part()
				if part != "": extra = " " + part
	# v69 (night list B6): now and then, a room nobody touched. It's never quiet.
	if s.roll(3 + (3 if rich >= 0.9 else 0)):
		s.noise += 1
		s.ach("untouched")
		match room:
			"kitchen":
				if s.give("food",5) > 0: found.append("a whole pantry nobody touched")
			"cellar":
				if s.give("water",8) > 0: found.append("a cistern, clean and full")
			"barn":
				s.jobs.add_fuel(40)
				found.append("two full jerrycans under a tarp")
	if found.is_empty(): h.message.text = "Someone got here first. %s is stripped bare." % ROOM_WORDS[room].capitalize()
	else: h.message.text = "In %s: %s." % [ROOM_WORDS[room],", ".join(found)]
	h.message.text += extra
	report.append("Searched %s." % ROOM_WORDS[room])
	camp_buttons()

# v0.94: two tents, and whatever the people in them could not carry.
func tents_menu() -> void:
	camp_buttons()
	if h.survival.place.left("tents") <= 0:
		h.message.text = "Wet canvas and empty sleeping bags. You've been through both of them."
		return
	h.message.text = "Two tents. One has its flap open. The other lies flat, and there's a shape under it."
	var b: Button = h.button("Search the tents · 1 daylight",search_tents,h.choices)
	b.disabled = h.energy <= 0

func search_tents() -> void:
	if h.survival.place.left("tents") <= 0 or not h.spend_energy(): return
	var s = h.survival
	var second: bool = s.place.left("tents") == 1
	s.place.take("tents")
	noise(0.5)
	if second and s.roll(30):
		var dmg := rng.randi_range(6,13)
		h.health = maxi(1,h.health-dmg)
		h.update_status()
		h.message.text = "You lift the flat tent, and the shape under it gets up inside the canvas. You run before it finds the way out. Health -%d." % dmg
		report.append("Hurt at the tents.")
		camp_buttons()
		return
	var found := []
	if s.roll(65) and s.give("food",rng.randi_range(1,2)) > 0: found.append("a tin and a spoon")
	if s.roll(40) and s.give("matches",1) > 0: found.append("dry matches in a jar")
	if s.roll(30) and s.give("batteries",1) > 0: found.append("a dead lamp with good batteries")
	if s.roll(24) and s.give("bandages",1) > 0: found.append("bandages in a wash bag")
	if s.roll(20) and s.give("blankets",1) > 0: found.append("a blanket that's only wet on one side")
	if s.roll(20):
		var tool: String = s.jobs.find_gear()
		if tool != "": found.append("a %s in a side pocket" % tool.to_lower())
	if found.is_empty(): h.message.text = "A child's drawing, a wet book, a phone with a cracked face. Nothing you can use."
	else: h.message.text = ("Under the flat canvas it's only bags: " if second else "In the open tent: ") + ", ".join(found) + "."
	report.append("Searched the tents.")
	camp_buttons()

# v0.94: the car is out here, so what you do with it is out here too.
func wreck_menu() -> void:
	camp_buttons()
	var s = h.survival
	if s.place.left("wreck") <= 0:
		h.message.text = "A shell on four flat tires. There's nothing left in it that you could use."
		return
	h.message.text = "The doors stand open and the keys are gone. The tank isn't dry."
	var w: Button = h.button("Siphon the tank · 1 daylight",func():
		await h.chores.siphon()
		if not active: return
		s.jobs.siphon()
		noise(0.4)
		report.append("Siphoned a wreck.")
		camp_buttons(),h.choices)
	w.disabled = h.energy <= 0
	if s.pace.job_open("strip"):
		var strip: Button = h.button("Take the car apart · 3 daylight",func():
			await h.chores.strip()
			if not active: return
			s.jobs.strip_wreck()
			noise(1.4)
			report.append("Took a wreck apart.")
			camp_buttons(),h.choices)
		strip.disabled = h.energy < 3

func snare_menu() -> void:
	camp_buttons()
	var jobs = h.survival.jobs
	# v0.91 (Agge): the trail is for hunting too, if you have a weapon.
	if h.survival.pace.job_open("hunt") and jobs.hunting_tool() != "" and h.survival.place.left("game") > 0 and jobs.hunt_day != h.day:
		var hb: Button = h.button("Hunt with the %s · 3 daylight" % jobs.hunting_tool().to_lower(),func():
			var text: String = jobs.hunt()
			if text == "": return
			noise(0.6)
			report.append("Went hunting.")
			h.message.text = text
			camp_buttons(),h.choices)
		hb.disabled = h.energy < 3
	if not h.survival.gear.has("Snare"):
		h.message.text = "A narrow game trail through the spruce. Rabbit droppings. A snare would work here."
		return
	if snare_set_day == h.day:
		h.message.text = "The snare is set. Check it tomorrow morning, if you camp here again."
		return
	h.message.text = "A narrow game trail. Set the snare tonight and check it in the morning. You'll have to stay here."
	var b: Button = h.button("Set the snare · 1 daylight",func():
		if not h.spend_energy(): return
		snare_set_day = h.day
		await h.chores.snare()
		if not active: return
		h.message.text = "You set the snare across the trail and cover it with needles. Camp here again tomorrow to check it."
		var worn: String = h.survival.gear.wear("Snare")
		if worn != "": h.message.text += " " + worn
		report.append("Snare set on the game trail.")
		camp_buttons(),h.choices)
	b.disabled = h.energy <= 0

# Next day, same stop: something might be in the snare.
func check_snare() -> String:
	snare_set_day = -1
	if h.stop_number != camp_stop: return ""
	if h.survival.place.left("game") > 0 and h.survival.roll(60):
		h.survival.place.take("game")
		var got: int = h.survival.give("raw_meat",2)
		return "The snare has a rabbit in it. Raw meat +%d." % got
	if h.survival.roll(30): return "The snare is torn apart. Something bigger found it first."
	return "The snare is empty."

func fish_menu() -> void:
	camp_buttons()
	var g = h.survival.gear
	if h.survival.seasons.winter and g.has("Fishing rod") and not g.has("Hand saw"):
		h.message.text = "The dock creaks. The lake is white and thick with ice. A rod alone won't get through it."
	elif not h.survival.pace.job_open("fish"):
		h.message.text = "The dock creaks. " + h.survival.pace.NOT_YET
	elif h.survival.jobs.can_fish():
		h.message.text = "The dock creaks. Out past the reeds, something rises now and then." if h.survival.place.left("fish") > 0 else "The dock creaks. The water lies flat and still. You've had what this lake had to give."
		var b: Button = h.button("Fish with the rod · 1 daylight",start_fishing,h.choices)
		b.disabled = h.energy <= 0
	else:
		h.message.text = "The dock creaks. Something rises out past the reeds. Without a rod, all you can do is watch."

# ---------------------------------------------------------------- fire visuals

func update_fire_visual() -> void:
	if wood_pile == null: return
	for i in wood_pile.get_child_count(): wood_pile.get_child(i).visible = fire_lit or i < 2
	# Hidden when out: an idle CPUParticles3D draws its empty quads at the emitter in GL compatibility.
	for p in [flames,embers,smoke]:
		p.emitting = fire_lit
		p.visible = fire_lit
	if fire_sprite != null: fire_sprite.visible = fire_lit
	if not fire_lit: fire_light.light_energy = 0.0
	company_at_fire()

# v0.98: a lit fire brings whoever rides with you outside. They stand on the far
# side of it and warm their hands, and look up when you come back.
const BY_FIRE := Vector3(-1.05,0,1.15)
var warming: Node3D
var warming_who := ""
func company_at_fire() -> void:
	var s = h.survival
	var p: Dictionary = s.passenger if s != null and s.passenger is Dictionary else {}
	var who := ""
	if active and fire_lit and not p.is_empty() and not s.away() and not h.night: who = preload("res://person.gd").key_of(p)
	if who == warming_who and (who == "" or is_instance_valid(warming)): return
	if is_instance_valid(warming): warming.queue_free()
	warming = null
	warming_who = who
	if who == "": return
	warming = preload("res://person.gd").from(p,0.86)
	if warming == null: return
	root.add_child(warming)
	warming.position = FIRE+BY_FIRE
	warming.position.y = terrain.height(kind,warming.position.x,warming.position.z) if terrain != null else 0.0
	warming.rotation.y = atan2(-BY_FIRE.x,-BY_FIRE.z)
	warming.play("WarmHands",0.0)

func animate_fire(delta: float) -> void:
	if not fire_lit: return
	var t := Time.get_ticks_msec()*0.001
	fire_light.light_energy = 2.2+0.5*sin(t*11.0)+0.35*sin(t*23.0+1.3)+rng.randf_range(-0.15,0.15)
	if fire_sprite != null:
		fire_frame += delta*8.0
		fire_sprite.frame = int(fire_frame) % fire_sprite.hframes

# ---------------------------------------------------------------- fishing

func start_fishing() -> void:
	if not h.spend_energy(): return
	fishing = true
	h.clear_choices()
	# Walk out to the end of the dock and cast.
	var t := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t.tween_property(camera,"global_position",ORIGIN+Vector3(3.15,DOCK_Y+1.6,DOCK_END-0.6),0.9)
	t.parallel().tween_property(camera,"rotation_degrees",Vector3(-42 if h.survival.seasons.winter else -12,180,0),0.9)   # down at the hole
	rod.reparent(camera,false)
	if h.survival.seasons.winter: rod.visible = false
	else: rod.visible = true
	await t.finished
	if not fishing: return
	var lands := Vector3(3.15+rng.randf_range(-0.8,0.8),WATER_Y,DOCK_END+5.0)
	if h.survival.seasons.winter:
		# v0.94: the hole first, a rod's length out, then the line goes down it.
		lands = Vector3(3.15,WATER_Y+0.02,DOCK_END+1.15)
		await h.chores.ice(ORIGIN+lands)
		if not fishing: return
		rod.visible = true
	# Back over the shoulder and out; the float sails, and lands where it lands.
	casting = true
	var rest := rod.rotation_degrees.x
	var throw_it := create_tween()
	throw_it.tween_property(rod,"rotation_degrees:x",rest+46.0,0.42).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN_OUT)
	throw_it.tween_callback(func(): h.anims.fx("swing",-12.0,1.5))
	throw_it.tween_property(rod,"rotation_degrees:x",rest-24.0,0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await throw_it.finished
	if not fishing: return
	line.visible = true
	bobber.visible = true
	var tip: Vector3 = root.to_local(rod.global_transform*ROD_TIP)
	var sail := create_tween()
	sail.tween_method(func(k: float): bobber.position = h.anims.bezier(tip,tip.lerp(lands,0.55)+Vector3(0,1.5,0),lands,k),0.0,1.0,0.75 if not h.survival.seasons.winter else 0.45)
	sail.parallel().tween_property(rod,"rotation_degrees:x",rest,0.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await sail.finished
	casting = false
	if not fishing: return
	float_y = lands.y
	splash.pitch_scale = 1.3
	splash.play()
	ripple(bobber.position,0.9)
	noise(0.6)
	fish_clock = 0.0
	var s = h.survival
	var jobs = h.survival.jobs
	var odds: Dictionary = s.chance(76-jobs.fished_today*8,[[s.gear.has("Paracord"),4,"good line"],[s.has_trait("trapper"),10,"trapper"]])
	bites_left = 2 if s.roll(odds.pct) and s.place.left("fish") > 0 else 0
	bite_at = rng.randf_range(3.0,6.0) if bites_left > 0 else -1.0
	bite_window = 0.0
	h.message.text = "You cast out past the reeds. Watch the bobber. Click when it goes under." if not h.survival.seasons.winter else "The line goes down into the black. Watch the bobber. Click when it goes under."
	h.button("Reel in",func(): finish_fishing("You reel in before anything bites."),h.choices)

func update_fishing(delta: float) -> void:
	if not line.visible: return
	fish_clock += delta
	var tip: Vector3 = rod.global_transform*ROD_TIP
	var line_end := root.global_transform*(bobber.position+Vector3(0,0.09,0))
	line.global_position = (tip+line_end)*0.5
	line.look_at(line_end,Vector3.UP)
	line.scale = Vector3(1,1,tip.distance_to(line_end))
	if casting: return
	var rest_y := float_y+0.01*sin(fish_clock*2.2)
	if bite_window > 0.0:
		bite_window -= delta
		bobber.position.y = float_y-0.09+0.02*sin(fish_clock*30.0)
		# The tip of the rod nods with it.
		rod.rotation_degrees.x = 24.0-5.0*absf(sin(fish_clock*17.0))
		if bite_window <= 0.0:
			bite_label.visible = false
			bobber.position.y = rest_y
			bites_left -= 1
			if bites_left > 0:
				bite_at = fish_clock+rng.randf_range(2.5,4.0)
				h.message.text = "It let go. The bobber settles... wait for it."
			else:
				finish_fishing("Something took the bait and was gone. An empty hook.")
		return
	var twitch := 0.0
	if bite_at > 0 and bite_at-fish_clock < 1.6: twitch = 0.025*sin(fish_clock*40.0)*float(fmod(fish_clock,0.5) < 0.2)
	bobber.position.y = rest_y-absf(twitch)
	if bite_at > 0 and fish_clock >= bite_at:
		bite_at = -1.0
		bite_window = 2.2
		bite_label.visible = true
		splash.pitch_scale = 1.6
		splash.play()
		ripple(bobber.position,0.7)
	elif bites_left == 0 and fish_clock > 8.0:
		finish_fishing(h.survival.jobs.miss())

# Any click while fishing pulls.
func pull() -> bool:
	if not fishing or not line.visible or casting: return false
	if bite_window > 0.0:
		bite_window = 0.0
		bite_label.visible = false
		var text_value: String = h.survival.jobs.catch(true)
		h.message.text = text_value
		h.clear_choices()
		casting = true
		await show_catch(text_value)
		casting = false
		finish_fishing(text_value)
	elif fish_clock > 0.6:
		h.message.text = "Too early. Wait for the bobber to go under."
	return true

# The catch: it comes up on the line, swinging, then you land it on the dock
# boards and look down at it. Uses Agge's fish sprites.
func show_catch(text_value: String) -> void:
	# The rod bends, holds, and comes up.
	h.anims.fx("squeak",-14.0,1.5)
	var heave := create_tween()
	for k in 3:
		heave.tween_property(rod,"rotation_degrees:x",10.0,0.14).set_trans(Tween.TRANS_SINE)
		heave.tween_property(rod,"rotation_degrees:x",22.0,0.14).set_trans(Tween.TRANS_SINE)
	heave.tween_property(rod,"rotation_degrees:x",52.0,0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await heave.finished
	if not active: return
	if "backpack" in text_value:
		await show_pack()
		return
	var key := "fish_perch"
	if "pike" in text_value: key = "fish_pike"
	elif "trout" in text_value: key = "fish_trout"
	var fwd := -camera.global_transform.basis.z
	fwd.y = 0
	fwd = fwd.normalized()
	var hang := art("fish_on_line")
	if hang != null:
		var f: Sprite3D = hp.sprite_at(hang,Vector3.ZERO,0.55,root)
		f.shaded = false
		f.modulate = grove.palette(sin(PI*h.energy/maxi(2,h.survival.day_len)),false,light_weather,light_winter,light_night)
		f.global_position = camera.global_position+fwd*1.25+Vector3(0.15,-0.05,0)
		var tw := create_tween()
		for i in 5: tw.tween_property(f,"rotation_degrees:z",10.0 if i % 2 else -10.0,0.18)
		await tw.finished
		f.queue_free()
	if not active: return
	rod.visible = false
	line.visible = false
	bobber.visible = false
	var t := art(key)
	if t == null: return
	var fish := Sprite3D.new()
	fish.texture = t
	var length: float = {"fish_perch":0.28,"fish_trout":0.42,"fish_pike":0.7}[key]
	fish.pixel_size = length*1.7/t.get_width()
	fish.rotation_degrees = Vector3(-90,camera.global_rotation_degrees.y,0)
	fish.shaded = false
	fish.modulate = grove.palette(sin(PI*h.energy/maxi(2,h.survival.day_len)),false,light_weather,light_winter,light_night)
	fish.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	fish.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	root.add_child(fish)
	fish.global_position = camera.global_position+fwd*0.4+Vector3(0,-1.58,0)
	var look := create_tween().set_trans(Tween.TRANS_SINE)
	look.tween_property(camera,"rotation_degrees:x",-76.0,0.5)
	# A couple of flops on the boards.
	for i in 3:
		look.tween_property(fish,"position:y",fish.position.y+0.04,0.08)
		look.tween_property(fish,"position:y",fish.position.y,0.1)
	look.tween_interval(1.4)
	await look.finished
	fish.queue_free()

# v0.94: when the line brings up a bag, a bag is what you see.
func show_pack() -> void:
	var fwd := -camera.global_transform.basis.z
	fwd.y = 0
	fwd = fwd.normalized()
	var pack: Node3D = h.chores.stand_in("Wet pack")
	root.add_child(pack)
	pack.global_position = camera.global_position+fwd*1.3+Vector3(0.12,-0.62,0)
	pack.global_rotation.y = camera.global_rotation.y
	var swing := create_tween()
	for i in 4: swing.tween_property(pack,"rotation_degrees:z",7.0 if i%2 else -7.0,0.24).set_trans(Tween.TRANS_SINE)
	swing.tween_callback(func(): line.visible = false; bobber.visible = false; rod.visible = false)
	swing.tween_property(pack,"global_position",camera.global_position+fwd*0.36+Vector3(0,-1.58,0),0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	swing.parallel().tween_property(camera,"rotation_degrees:x",-72.0,0.4).set_trans(Tween.TRANS_SINE)
	swing.tween_callback(func(): h.anims.thud(); splash.pitch_scale = 1.6; splash.play())
	swing.tween_interval(1.3)
	await swing.finished
	pack.queue_free()

func finish_fishing(text_value: String) -> void:
	var worn: String = h.survival.gear.wear("Fishing rod")
	if worn != "": text_value += " " + worn
	text_value += h.survival.jobs.ice_wear()
	h.message.text = text_value
	report.append(text_value)
	end_fishing()
	if not active: return
	var t := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t.tween_interval(1.2)
	var back := station_transform(station)
	t.tween_property(camera,"global_position",back.origin,0.9)
	t.parallel().tween_property(camera,"rotation_degrees",back.basis.get_euler()*180.0/PI,0.9)
	returning = true
	t.finished.connect(func(): returning = false)
	camp_buttons()

func end_fishing() -> void:
	fishing = false
	casting = false
	bite_window = 0.0
	if bite_label != null: bite_label.visible = false
	if rod != null:
		rod.visible = false
		if rod.get_parent()==camera: rod.reparent(root,false)
	if line != null: line.visible = false
	if bobber != null: bobber.visible = false

# ---------------------------------------------------------------- danger

# Every action adds noise; past a hidden limit something comes out of the trees.
func noise(amount: float) -> void:
	threat += amount*(1.4 if fire_lit else 1.0)
	fauna.spook()
	if threat >= threat_limit and zstate == "hidden" and active: release_zombie.call_deferred()

# v37: sometimes it isn't a person. Agge's sick wolf or bear comes instead,
# more often as the days go on.
# v89: the wolf is a figure; the bear is still painted.
var beast: Node3D
var painted_bear: Sprite3D
var wolf: Node3D
var beast_kind := ""

func actor() -> Node3D:
	return beast if beast_kind != "" else zombie

var force_beast := ""   # review scripts only

func pick_beast() -> String:
	var tier: int = h.survival.danger_tier()
	var kind := "bear" if tier >= 1 and rng.randf() < 0.4 else "wolf"
	if force_beast != "": kind = force_beast
	elif rng.randf() > 0.25 + 0.12*tier: return ""
	if kind == "wolf":
		if wolf == null:
			wolf = preload("res://creatures.gd").make("wolf",1.06)
			if wolf == null: return ""
			root.add_child(wolf)
		beast = wolf
		return kind
	var tex := art("monster_bear")
	if tex == null: return ""
	if painted_bear == null:
		painted_bear = Sprite3D.new()
		painted_bear.shaded = false
		painted_bear.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
		painted_bear.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		painted_bear.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
		root.add_child(painted_bear)
	beast = painted_bear
	painted_bear.texture = tex
	painted_bear.pixel_size = 1.25/tex.get_height()
	painted_bear.offset = Vector2(0,tex.get_height()*0.5)
	return kind

func release_zombie() -> void:
	if not active or zstate != "hidden": return
	if fishing: finish_fishing("You hear something behind you and get off the dock, fast.")
	var side := -1.0 if rng.randf() < 0.5 else 1.0
	# Whatever stood in the clearing is gone before you see why.
	fauna.spook(true)
	if beast != null: beast.visible = false
	beast_kind = pick_beast()
	zombie.visible = false
	var who := actor()
	# v0.94: from the trees at the side, never out of the water or the ditch.
	who.position = Vector3(side*rng.randf_range(8.5,10.5),0,rng.randf_range(6.0,8.2))
	who.position.y = terrain.stand(kind,who.position.x,who.position.z)
	# v0.94: it comes for you, wherever you stand: round the fire and the logs,
	# and stops a few steps away.
	var me := Vector2(camera.global_position.x-ORIGIN.x,camera.global_position.z-ORIGIN.z)
	var there := Vector2(who.position.x,who.position.z)
	var near := me+(there-me).normalized()*(2.0 if beast_kind == "wolf" else 2.8)
	for pass_no in 6:
		for o in in_the_way():
			var off: Vector2 = near-o[0]
			if off.length() < o[1]: near = o[0]+off.normalized()*o[1]
	if terrain.wet(kind,near.x,near.y): near = near.lerp(there,0.4)
	zpath = Array(way(there,near)).slice(1)
	ztarget = Vector3(near.x,0,near.y)
	who.visible = true
	zstate = "coming"
	zclock = 0.0
	zgroan.play()
	h.survival.threat_card(self)

var zpath: Array = []
# The next step on its way round the logs, and then the last one.
func next_step(at: Vector3) -> Vector3:
	while not zpath.is_empty() and Vector2(at.x,at.z).distance_to(zpath[0]) < 0.3: zpath.pop_front()
	return ztarget if zpath.is_empty() else Vector3(zpath[0].x,0,zpath[0].y)

# You turn towards what comes out of the trees, and keep your eyes on it.
func face_it(delta: float) -> void:
	if walking or fishing or returning or station == "" or h.animation_busy: return
	var goal := base_rot
	if zstate == "coming":
		var tall: float = 1.35 if beast_kind == "" else 0.7
		var to := actor().global_position+Vector3(0,tall,0)-camera.global_position
		goal = Basis.looking_at(to,Vector3.UP).get_euler()*180.0/PI
	else: goal = station_transform(station).basis.get_euler()*180.0/PI
	var k := minf(1.0,delta*3.2)
	base_rot.x = lerpf(base_rot.x,clampf(goal.x,-24.0,8.0) if zstate == "coming" else goal.x,k)
	base_rot.y = rad_to_deg(lerp_angle(deg_to_rad(base_rot.y),deg_to_rad(goal.y),k))
	look_yaw = lerpf(look_yaw,0.0,k)

func update_zombie(delta: float) -> void:
	if zstate == "hidden": return
	face_it(delta)
	if beast_kind != "":
		update_beast(delta)
		return
	var goal := next_step(zombie.position) if zstate == "coming" else zombie.position+(zombie.position-ztarget).normalized()*3.0
	var dir := Vector2(goal.x-zombie.position.x,goal.z-zombie.position.z)
	var dist := dir.length()
	hp.zreach = move_toward(hp.zreach,1.0 if zstate == "coming" and zpath.size() < 5 else 0.0,delta*2.0)
	hp.zlook = 0.0
	var moving := dist > 0.1
	if moving:
		var speed := 0.7 if zstate == "coming" else 1.1
		var step := dir.normalized()*minf(speed*delta,dist)
		zombie.position += Vector3(step.x,0,step.y)
		zombie.position.y = terrain.stand(kind,zombie.position.x,zombie.position.z)
		if zstate == "leaving" and terrain.wet(kind,zombie.position.x,zombie.position.z+0.8): ztarget = zombie.position+Vector3(-signf(zombie.position.x)*3.0,0,3.0)
		zombie.rotation.y = lerp_angle(zombie.rotation.y,atan2(-dir.x,-dir.y),minf(1.0,delta*4.0))
	hp.animate_zombie(delta,moving)
	zclock -= delta
	if zclock <= 0.0 and zstate == "coming":
		zclock = rng.randf_range(3.0,6.0)
		zgroan.pitch_scale = rng.randf_range(0.8,1.05)
		zgroan.play()
	if zstate == "leaving" and Vector2(zombie.position.x,zombie.position.z).length() > 20.0:
		zombie.visible = false
		zstate = "hidden"

func update_beast(delta: float) -> void:
	var living := grove.palette(sin(PI*h.energy/maxi(2,h.survival.day_len)),false,light_weather,light_winter,light_night).lerp(Color.WHITE,0.13)
	if beast == wolf: wolf.shade(living*1.35,true)
	else: painted_bear.modulate = living
	var goal := next_step(beast.position) if zstate == "coming" else beast.position+(beast.position-ztarget).normalized()*3.0
	var dir := Vector2(goal.x-beast.position.x,goal.z-beast.position.z)
	var dist := dir.length()
	if dist > 0.1:
		var speed := (1.5 if beast_kind == "wolf" else 0.9)*(1.0 if zstate == "coming" else 1.6)
		var step := dir.normalized()*minf(speed*delta,dist)
		beast.position += Vector3(step.x,0,step.y)
		beast.position.y = terrain.stand(kind,beast.position.x,beast.position.z)
		if zstate == "leaving" and terrain.wet(kind,beast.position.x,beast.position.z+0.8): ztarget = beast.position+Vector3(-signf(beast.position.x)*3.0,0,3.0)
		if beast == wolf:
			wolf.rotation.y = lerp_angle(wolf.rotation.y,atan2(dir.x,dir.y),minf(1.0,delta*5.0))
			wolf.watch(camera.global_position) if zstate == "coming" else wolf.look_away()
			wolf.player.speed_scale = 1.0
			wolf.drive(speed,zstate == "coming" and dist < 7.0)
		else:
			# The art faces right; seen from the fire, +x is screen left.
			painted_bear.flip_h = step.x > 0.0
			beast.position.y += absf(sin(Time.get_ticks_msec()*0.012))*0.03
		zombie.position = beast.position   # the growl comes from where it is
	elif beast == wolf and zstate == "coming":
		# Right in front of you, low, and shaking with it.
		wolf.rotation.y = lerp_angle(wolf.rotation.y,atan2(camera.global_position.x-wolf.global_position.x,camera.global_position.z-wolf.global_position.z),minf(1.0,delta*4.0))
		wolf.bristle = 1.0
		wolf.play("Prowl",0.2,0.0)
	zclock -= delta
	if zclock <= 0.0 and zstate == "coming":
		zclock = rng.randf_range(2.5,5.0)
		zgroan.pitch_scale = rng.randf_range(0.55,0.7)
		zgroan.play()
	if zstate == "leaving" and Vector2(beast.position.x,beast.position.z).length() > 20.0:
		beast.visible = false
		zstate = "hidden"

# The card's outcome: it backs off, or you're driven inside.
func threat_over(driven_in: bool) -> void:
	if driven_in:
		closed_day = h.day
		zstate = "hidden"
		zombie.visible = false
		if beast != null: beast.visible = false
		if active: h.close_detail(true)
	else:
		zstate = "leaving"
		ztarget = Vector3(0,0,4)
		threat = 0.0
		threat_limit = rng.randf_range(3.5,5.5)
		if active: camp_buttons()

func steam_puff() -> void:
	var p := particles(Vector3(0,0.9,0),20,1.6,0.12,Vector3(0,0.3,0),[Color(0.9,0.9,0.88,0.0),Color(0.9,0.9,0.88,0.4),Color(0.9,0.9,0.88,0)])
	var steam_mat: StandardMaterial3D = (p.mesh as QuadMesh).material
	steam_mat.vertex_color_use_as_albedo = false
	steam_mat.albedo_color = Color(0.92,0.92,0.9,0.3)
	p.color_ramp = null
	p.emitting = true
	get_tree().create_timer(3.0).timeout.connect(func(): p.emitting = false)
	get_tree().create_timer(5.0).timeout.connect(p.queue_free)

var ripple_mat: StandardMaterial3D

func ripple(at: Vector3, size: float, high := WATER_Y+0.02) -> void:
	var sheet := art("water_ripples_sheet")
	if sheet != null:
		var r := Sprite3D.new()
		r.texture = sheet
		r.hframes = 4
		r.pixel_size = size*1.3/(sheet.get_width()/4.0)
		r.rotation_degrees.x = -90
		r.shaded = false
		r.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		r.alpha_cut = SpriteBase3D.ALPHA_CUT_DISABLED
		r.transparent = true
		r.position = Vector3(at.x,high,at.z)
		root.add_child(r)
		var tw := create_tween()
		for i in 4: tw.tween_callback(func(): r.frame = i).set_delay(0.0 if i == 0 else 0.3)
		tw.tween_property(r,"modulate:a",0.0,0.4)
		tw.tween_callback(r.queue_free)
		return
	if ripple_mat == null:
		var img := Image.create(32,32,false,Image.FORMAT_RGBA8)
		for y in 32:
			for x in 32:
				var d := Vector2(x-15.5,y-15.5).length()
				var a := 0.8 if absf(d-13.5) < 1.2 else (0.4 if absf(d-9.0) < 0.9 else 0.0)
				img.set_pixel(x,y,Color(0.75,0.82,0.85,a))
		ripple_mat = StandardMaterial3D.new()
		ripple_mat.albedo_texture = ImageTexture.create_from_image(img)
		ripple_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		ripple_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		ripple_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	var q := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(1,1)
	q.mesh = pm
	var m: StandardMaterial3D = ripple_mat.duplicate()
	q.material_override = m
	q.position = Vector3(at.x,high,at.z)
	q.scale = Vector3.ONE*0.2
	root.add_child(q)
	var t := create_tween()
	t.tween_property(q,"scale",Vector3.ONE*size,1.4)
	t.parallel().tween_property(m,"albedo_color:a",0.0,1.4)
	t.tween_callback(q.queue_free)
