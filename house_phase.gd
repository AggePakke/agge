extends Node
# The opening of Still Here: 15 seconds to look around the house, then
# 100 seconds to carry what you can out to the camper in the driveway.
# You hold up to three things. Stand in the marked loading area in front of
# the camper door and press E to put them in. Only what you load comes along.

const ORIGIN := Vector3(300,0,0)
const LOOK_TIME := 15.0
const PACK_TIME := 100.0
const HANDS := 3
const EYE := 1.70
const WALK := 3.9
const RUN := 6.0
const ZOMBIE_SPEED := 1.15
const ZOMBIE_DELAY := 2.0
const CELL := 0.25
const GRID_MIN := Vector2(-5.0,-14.0)
const GRID_MAX := Vector2(22.0,14.0)
const WALL_H := 2.9
const DOOR_H := 2.25

# Things that become supplies: label -> [art key, supply id, amount, slots, height]
const SUPPLIES := {
	"Canned food": ["Canned food","food",1,1,0.16],
	"Sardines": ["Sardines","food",1,1,0.08],
	"Jam": ["Jam","food",1,1,0.14],
	"Field ration": ["Field ration","food",1,1,0.16],
	"Peaches": ["peaches_jar","food",1,1,0.17],
	"Water can": ["vanddunk_24l","water",6,2,0.46],
	"Batteries": ["batterier","batteries",1,1,0.13],
	"Emergency blanket": ["Emergency blanket","blankets",1,1,0.15],
	"Medicine": ["Medicine","medicine",1,1,0.13],
	"Bandages": ["bandage_roll","bandages",1,1,0.12],
	"Tape": ["Tape","tape",1,1,0.09],
	"Matches": ["matches","matches",1,1,0.07],
	"Dog food": ["hundefoder","dog_food",1,2,0.40],
	"Flashlight": ["Flashlight","flashlight",3,1,0.10],
	"Water bottle": ["water_bottle_full","water",2,1,0.22],
	"First aid pouch": ["first_aid_pouch","bandages",2,1,0.18],
	"Medkit": ["First aid","medkit",1,1,0.2],
	"Antiseptic": ["antiseptic_bottle","medicine",1,1,0.14],
	"Empty bottle": ["water_bottle_empty","empty_bottle",1,1,0.2],
}
# Camper belongings you can bring: label -> [slots, height]
const BELONGINGS := {
	"Radio": [1,0.30], "Lantern": [1,0.32], "Cat": [2,0.29], "Dog": [2,0.62],
	"Enamel mug": [1,0.16], "Cutting board": [1,0.40], "Pot": [1,0.30], "Bucket": [2,0.42], "Fishing rod": [1,1.45],
}
# Small things are drawn a bit larger than life so they read at a glance.
const MIN_SHOWN := 0.15
const GROW := 1.35

var h
var root: Node3D
var body: CharacterBody3D
var camera: Camera3D
var tex
var mats := {}
var surfaces := {}
var pickups: Array = []
var held: Array = []
var stowed: Array = []
var phase := "off"
var clock := 0.0
var look_yaw := 180.0
var look_pitch := -4.0
var bob := 0.0
var focus: Area3D
var zone_center := Vector3.ZERO
var zone_material: StandardMaterial3D
var hidden_ui: Array = []
var saved_transform: Transform3D
var saved_fov := 68.0
var dog: Node3D
var dog_state := "home"
var layer: CanvasLayer
var timer_label: Label
var title_label: Label
var prompt_label: Label
var stowed_label: Label
var help_label: Label
var slot_icons: Array = []
var slot_panels: Array = []
var fade: ColorRect
var warn_label: Label
var warn_tween: Tween
var font: Font
var view_tex: Texture2D
var rng := RandomNumberGenerator.new()
var saved_env := {}
var back_door: Node3D
var back_block: StaticBody3D
var zombie: Node3D
var zparts := {}
var zstate := "waiting"
var zclock := 0.0
var zstep := 0.0
var zvariant := 0
var zreach := 0.0
var zstumble := 0.0
var zlunge := 0.0
var zgroan: AudioStreamPlayer3D
var zlook := 0.0
var grid: AStarGrid2D
var scare

func setup(host) -> void:
	h = host
	rng.seed = 7731
	font = load("res://fonts/PixelifySans.ttf")
	tex = load("res://textures.gd")
	view_tex = load("res://art/forrude.png") as Texture2D
	root = Node3D.new()
	root.name = "House"
	root.position = ORIGIN
	h.world.add_child(root)
	build_materials()
	scare = preload("res://house_scare.gd").new()
	scare.setup(self)
	build_house()
	build_garage()
	build_exterior()
	build_surroundings()
	build_yard_props()
	build_zombie()
	build_items()
	# v47 (Agge): no survivor in the garage. You start alone and meet people on the road.
	scare.pick_faulty()
	build_player()
	build_overlay()

# ---------------------------------------------------------------- materials

func m(img: Image, scale: float) -> StandardMaterial3D:
	return tex.material(img,true,scale)

func flat(hex: String) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(hex)
	mat.roughness = 0.9
	return mat

func build_materials() -> void:
	mats.floor = m(tex.planks("8a5a36"),0.7)
	mats.door = m(tex.paint("d3c9b3"),2.0)
	mats.wood = h.materials.wood
	mats.trim = h.materials.trim
	mats.metal = h.materials.metal
	mats.black = h.materials.black
	mats.ceiling = flat("d9d3c5")
	mats.counter = h.materials.counter
	mats.road = m(tex.gravel(),0.9)
	mats.grass = m(tex.grass(),0.6)
	mats.asphalt = m(tex.asphalt(),0.7)
	mats.hall = m(tex.wallpaper("b8ad90","b1a688","9d8f70"),3.0)
	mats.panel = m(tex.boards("8d6b49"),1.8)
	mats.living = m(tex.wallpaper("7f907a","788a73","a9a888"),3.0)
	mats.kitchen = m(tex.wallpaper("d2c497","cbbd90","b39468"),3.0)
	mats.bath = m(tex.tiles("c3d3d1","bccdcb","98a8a6"),2.8)
	mats.bed = m(tex.wallpaper("a7908a","a08983","c7b39f"),3.0)
	mats.utility = m(tex.boards("9b9a8e"),1.6)
	mats.outside = m(tex.boards("7c2b22"),1.0)
	mats.outside_b = m(tex.boards("c9b98f"),1.0)
	mats.outside_c = m(tex.boards("5d6e78"),1.0)
	mats.tile_floor = m(tex.tiles("4a4f4c","b7ae97","3a3d3b"),2.4)
	mats.concrete = m(tex.concrete(),0.8)
	mats.roof = m(tex.roof(),1.2)
	mats.pegboard = m(tex.pegboard(),3.0)
	mats.hedge = m(tex.hedge(),1.4)
	mats.sofa = m(tex.weave("5d6f62"),3.0)
	mats.armchair = m(tex.weave("8c4a35"),3.0)
	mats.duvet = m(tex.tiles("4f6a86","58748f","445d77"),2.0)
	mats.towel = m(tex.weave("b85b4b"),4.0)
	mats.rug = m(tex.weave("7a3b30"),2.0)
	mats.white = m(tex.paint("dcd6c8"),2.0)
	mats.enamel = m(tex.paint("e8e4da"),2.0)
	mats.cream = h.materials.cream
	mats.blue = h.materials.blue
	mats.red = h.materials.red
	mats.green = h.materials.green
	mats.tile = h.materials.kitchen_tile
	mats.glass = flat("2c3a40")
	mats.book = [h.materials.red,h.materials.blue,h.materials.green,h.materials.cream,h.materials.trim,flat("7d6a3a")]
	var picket_img: Image = tex.pickets()
	var pm := StandardMaterial3D.new()
	pm.albedo_texture = ImageTexture.create_from_image(picket_img)
	pm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	pm.alpha_scissor_threshold = 0.5
	pm.cull_mode = BaseMaterial3D.CULL_DISABLED
	pm.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	mats.pickets = pm
	zone_material = StandardMaterial3D.new()
	zone_material.albedo_color = Color(1.0,0.85,0.45,0.45)
	zone_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	zone_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

# ---------------------------------------------------------------- helpers

func bx(at: Vector3, size: Vector3, mat: Material, parent: Node3D = null) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	node.mesh = mesh
	node.material_override = mat
	node.position = at
	(parent if parent != null else root).add_child(node)
	return node

func blocker(at: Vector3, size: Vector3) -> void:
	var static_body := StaticBody3D.new()
	static_body.collision_layer = 2
	static_body.collision_mask = 0
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	static_body.position = at
	static_body.add_child(shape)
	root.add_child(static_body)

func solid(at: Vector3, size: Vector3, mat: Material) -> MeshInstance3D:
	blocker(at,size)
	return bx(at,size,mat)

func cyl(at: Vector3, radius: float, height: float, mat: Material, rot: Vector3 = Vector3.ZERO, top: float = -1.0) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius if top < 0 else top
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = 14
	node.mesh = mesh
	node.material_override = mat
	node.position = at
	node.rotation_degrees = rot
	root.add_child(node)
	return node

func prism(at: Vector3, size: Vector3, mat: Material, yaw: float) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var mesh := PrismMesh.new()
	mesh.size = size
	node.mesh = mesh
	node.material_override = mat
	node.position = at
	node.rotation_degrees.y = yaw
	root.add_child(node)
	return node

# Remember a flat top so items can be set exactly on it.
func surface(name_value: String, center_top: Vector3, size_x: float, size_z: float) -> void:
	surfaces[name_value] = [center_top,size_x,size_z]

func sprite_at(texture: Texture2D, foot: Vector3, height: float, parent: Node3D = null) -> Sprite3D:
	var s := Sprite3D.new()
	s.texture = texture
	s.pixel_size = height/texture.get_height()
	s.position = foot+Vector3(0,height*0.5,0)
	s.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	s.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	s.alpha_scissor_threshold = 0.46
	s.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	s.shaded = true
	(parent if parent != null else root).add_child(s)
	return s

# A framed piece of the landscape plate, used for windows and paintings.
func picture(at: Vector3, size: Vector2, yaw: float, region: Rect2, tint: Color) -> void:
	if view_tex == null: return
	var s := Sprite3D.new()
	s.texture = view_tex
	s.region_enabled = true
	var tw := float(view_tex.get_width())
	var th := float(view_tex.get_height())
	s.region_rect = Rect2(region.position.x*tw,region.position.y*th,region.size.x*tw,region.size.y*th)
	s.pixel_size = size.x/(region.size.x*tw)
	s.scale.y = size.y/(region.size.y*th*s.pixel_size)
	s.shaded = false
	s.modulate = tint
	s.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	s.position = at
	s.rotation_degrees.y = yaw
	root.add_child(s)

# ---------------------------------------------------------------- walls

func jambs_x(z: float, g: Array, thick: float) -> void:
	bx(Vector3((g[0]+g[1])*0.5,DOOR_H+0.03,z),Vector3(g[1]-g[0]+0.16,0.08,thick+0.05),mats.white)
	for x in [g[0]-0.04,g[1]+0.04]: bx(Vector3(x,DOOR_H*0.5,z),Vector3(0.08,DOOR_H,thick+0.05),mats.white)

func jambs_z(x: float, g: Array, thick: float) -> void:
	bx(Vector3(x,DOOR_H+0.03,(g[0]+g[1])*0.5),Vector3(thick+0.05,0.08,g[1]-g[0]+0.16),mats.white)
	for z in [g[0]-0.04,g[1]+0.04]: bx(Vector3(x,DOOR_H*0.5,z),Vector3(thick+0.05,DOOR_H,0.08),mats.white)

func wall_x(z: float, x1: float, x2: float, gaps: Array, mat: Material, thick: float = 0.14, h_top: float = WALL_H) -> void:
	var cuts := [x1]
	for g in gaps: cuts += [g[0],g[1]]
	cuts.append(x2)
	for i in range(0,cuts.size(),2):
		if cuts[i+1]-cuts[i] > 0.01:
			solid(Vector3((cuts[i]+cuts[i+1])*0.5,h_top*0.5,z),Vector3(cuts[i+1]-cuts[i],h_top,thick),mat)
	for g in gaps:
		bx(Vector3((g[0]+g[1])*0.5,(h_top+DOOR_H)*0.5,z),Vector3(g[1]-g[0],h_top-DOOR_H,thick),mat)

func wall_z(x: float, z1: float, z2: float, gaps: Array, mat: Material, thick: float = 0.14, h_top: float = WALL_H) -> void:
	var cuts := [z1]
	for g in gaps: cuts += [g[0],g[1]]
	cuts.append(z2)
	for i in range(0,cuts.size(),2):
		if cuts[i+1]-cuts[i] > 0.01:
			solid(Vector3(x,h_top*0.5,(cuts[i]+cuts[i+1])*0.5),Vector3(thick,h_top,cuts[i+1]-cuts[i]),mat)
	for g in gaps:
		bx(Vector3(x,(h_top+DOOR_H)*0.5,(g[0]+g[1])*0.5),Vector3(thick,h_top-DOOR_H,g[1]-g[0]),mat)

# Interior wall with a different finish on each side.
func split_x(z: float, x1: float, x2: float, gaps: Array, south: Material, north: Material) -> void:
	wall_x(z-0.035,x1,x2,gaps,south,0.07)
	wall_x(z+0.035,x1,x2,gaps,north,0.07)
	for g in gaps: jambs_x(z,g,0.14)

func split_z(x: float, z1: float, z2: float, gaps: Array, west: Material, east: Material) -> void:
	wall_z(x-0.035,z1,z2,gaps,west,0.07)
	wall_z(x+0.035,z1,z2,gaps,east,0.07)
	for g in gaps: jambs_z(x,g,0.14)

var pane_tint := Color(0.26,0.31,0.46)   # what the glass lets through: night at home
# Window on an outer wall: a view of the outside, sill, frame, curtains.
# normal points into the room.
func window(at: Vector3, normal: Vector3, width: float = 1.1, curtains: Material = null) -> void:
	var along_x := absf(normal.z) > 0.5
	var yaw := 0.0
	if normal.z > 0.5: yaw = 0.0
	elif normal.z < -0.5: yaw = 180.0
	elif normal.x > 0.5: yaw = 90.0
	else: yaw = -90.0
	var region := Rect2(rng.randf_range(0.0,0.55),0.18,0.4,0.42)
	picture(at+normal*0.004,Vector2(width,1.0),yaw,region,pane_tint)
	var side := Vector3(1,0,0) if along_x else Vector3(0,0,1)
	var depth := Vector3(0,0,1) if along_x else Vector3(1,0,0)
	var f := 0.07
	bx(at+normal*0.02+Vector3(0,0.54,0),side*(width+0.16)+Vector3(0,f,0)+depth*0.06,mats.white)
	bx(at+normal*0.05+Vector3(0,-0.54,0),side*(width+0.24)+Vector3(0,0.05,0)+depth*0.16,mats.white)
	for s in [-1,1]: bx(at+normal*0.02+side*s*(width*0.5+0.04),side*f+Vector3(0,1.14,0)+depth*0.06,mats.white)
	bx(at+normal*0.02,side*0.05+Vector3(0,1.0,0)+depth*0.06,mats.white)
	bx(at+normal*0.02,side*width+Vector3(0,0.05,0)+depth*0.06,mats.white)
	if curtains != null:
		bx(at+normal*0.10+Vector3(0,0.66,0),side*(width+0.7)+Vector3(0,0.03,0)+depth*0.03,mats.metal)
		for s in [-1,1]:
			bx(at+normal*0.11+side*s*(width*0.5+0.18)+Vector3(0,-0.05,0),side*0.30+Vector3(0,1.38,0)+depth*0.05,curtains)
	# Outside face: dark glass and a white frame on the façade.
	var out := at-normal*0.15
	bx(out-normal*0.005,side*width+Vector3(0,1.0,0)+depth*0.01,mats.glass)
	bx(out-normal*0.02+Vector3(0,0.55,0),side*(width+0.2)+Vector3(0,0.08,0)+depth*0.06,mats.white)
	bx(out-normal*0.04+Vector3(0,-0.56,0),side*(width+0.26)+Vector3(0,0.06,0)+depth*0.12,mats.white)
	for s in [-1,1]: bx(out-normal*0.02+side*s*(width*0.5+0.06),side*0.08+Vector3(0,1.16,0)+depth*0.06,mats.white)
	bx(out-normal*0.02,side*0.05+Vector3(0,1.0,0)+depth*0.06,mats.white)

func skirting(x1: float, z1: float, x2: float, z2: float) -> void:
	bx(Vector3((x1+x2)*0.5,0.05,z1+0.01),Vector3(x2-x1,0.1,0.02),mats.white)
	bx(Vector3((x1+x2)*0.5,0.05,z2-0.01),Vector3(x2-x1,0.1,0.02),mats.white)
	bx(Vector3(x1+0.01,0.05,(z1+z2)*0.5),Vector3(0.02,0.1,z2-z1),mats.white)
	bx(Vector3(x2-0.01,0.05,(z1+z2)*0.5),Vector3(0.02,0.1,z2-z1),mats.white)

func lamp(at: Vector3, color: String, energy: float) -> void:
	var l := OmniLight3D.new()
	l.position = at
	# v34: dimmer, yellower bulbs; some of them flicker (house_scare.gd).
	l.light_color = Color(color).lerp(Color("b9b884"),0.7)
	l.light_energy = energy*1.1
	l.omni_range = 4.6
	l.omni_attenuation = 1.6
	l.shadow_enabled = true
	root.add_child(l)
	if scare != null: scare.add_light(l)

# ---------------------------------------------------------------- house

func build_house() -> void:
	# Footprint x 0..12, z 0..9. The front door faces the driveway at z = 0.
	var ground := StaticBody3D.new()
	ground.collision_layer = 2
	var gs := CollisionShape3D.new()
	var gb := BoxShape3D.new()
	gb.size = Vector3(120,0.2,120)
	gs.shape = gb
	ground.position = Vector3(6,-0.1,0)
	ground.add_child(gs)
	root.add_child(ground)
	bx(Vector3(6,-0.03,4.5),Vector3(12,0.06,9),mats.floor)
	bx(Vector3(9.75,0.004,2.5),Vector3(4.5,0.01,5),mats.tile_floor)
	bx(Vector3(6.0,0.004,7.0),Vector3(3.0,0.01,4),mats.tile_floor)
	bx(Vector3(9.75,0.004,7.0),Vector3(4.5,0.01,4),mats.concrete)
	bx(Vector3(6,WALL_H-0.02,4.5),Vector3(12.2,0.08,9.2),mats.ceiling)
	# Outer walls: boards outside, the room finish inside.
	wall_x(-0.04,0,12,[[5.45,6.55]],mats.outside,0.08)
	wall_x(9.04,0,12,[[9.6,10.4],[10.75,11.65]],mats.outside,0.08)
	wall_z(-0.04,0,9,[],mats.outside,0.08)
	wall_z(12.04,0,9,[[6.0,6.95]],mats.outside,0.08)
	wall_x(0.03,0,4.5,[],mats.living,0.06)
	wall_x(0.03,4.5,7.5,[[5.45,6.55]],mats.hall,0.06)
	wall_x(0.03,7.5,12,[],mats.kitchen,0.06)
	jambs_x(0.0,[5.45,6.55],0.14)
	wall_x(8.97,0,4.5,[],mats.bed,0.06)
	wall_x(8.97,4.5,7.5,[],mats.bath,0.06)
	wall_x(8.97,7.5,12,[[9.6,10.4],[10.75,11.65]],mats.utility,0.06)
	jambs_x(9.0,[10.75,11.65],0.14)
	build_back_door()
	scare.build_window()
	wall_z(0.03,0,5,[],mats.living,0.06)
	wall_z(0.03,5,9,[],mats.bed,0.06)
	wall_z(11.97,0,5,[],mats.kitchen,0.06)
	wall_z(11.97,5,9,[[6.0,6.95]],mats.utility,0.06)
	jambs_z(12.0,[6.0,6.95],0.14)
	# Inner walls, finished per room on each side. Every doorway is 1.1 m.
	split_z(4.5,0,5,[[1.6,2.7]],mats.living,mats.hall)
	split_z(7.5,0,5,[[1.6,2.7]],mats.hall,mats.kitchen)
	split_x(5.0,0,4.5,[[1.6,2.7]],mats.living,mats.bed)
	split_x(5.0,4.5,7.5,[[5.5,6.5]],mats.hall,mats.bath)
	split_x(5.0,7.5,12,[[9.4,10.5]],mats.kitchen,mats.utility)
	split_z(4.5,5,9,[[5.3,6.3]],mats.bed,mats.bath)
	split_z(7.5,5,9,[],mats.bath,mats.utility)
	# Hall wainscot.
	for x in [4.57,7.43]: bx(Vector3(x,0.5,3.85),Vector3(0.02,1.0,2.3),mats.panel)
	for r in [[0.06,0.06,4.47,4.97],[4.57,0.06,7.43,4.97],[7.57,0.06,11.94,4.97],[0.06,5.03,4.47,8.94],[4.57,5.03,7.43,8.94],[7.57,5.03,11.94,8.94]]:
		skirting(r[0],r[1],r[2],r[3])
	# Windows.
	window(Vector3(2.0,1.5,0.06),Vector3(0,0,1),1.2,mats.armchair)
	window(Vector3(0.06,1.5,2.4),Vector3(1,0,0),1.0,mats.armchair)
	window(Vector3(9.4,1.5,0.06),Vector3(0,0,1),1.2,mats.towel)
	window(Vector3(0.06,1.5,7.0),Vector3(1,0,0),1.0,mats.duvet)
	window(Vector3(6.0,1.8,8.94),Vector3(0,0,-1),0.7)
	# v34: the utility window is a real one now (house_scare.build_window).
	# The front door stands open into the hall.
	front_leaf = [bx(Vector3(5.50,1.1,0.55),Vector3(0.05,2.2,1.0),mats.outside_c),
		bx(Vector3(5.53,1.6,0.55),Vector3(0.02,0.5,0.6),mats.glass),
		bx(Vector3(5.54,1.0,0.92),Vector3(0.05,0.05,0.14),mats.metal)]
	# Interior doors stand open against the wall.
	# v0.95: and they can be shut.
	doors.setup(self)
	doors.add(Vector3(1.62,0,5.0),Vector3(1,0,0),Vector3(0,0,1),1.06,true)
	doors.add(Vector3(5.52,0,5.0),Vector3(1,0,0),Vector3(0,0,1),0.96,true)
	doors.add(Vector3(9.42,0,5.0),Vector3(1,0,0),Vector3(0,0,1),1.06,true)
	doors.add(Vector3(12.0,0,6.02),Vector3(0,0,1),Vector3(1,0,0),0.91,true)
	doors.add(Vector3(4.5,0,5.32),Vector3(0,0,1),Vector3(-1,0,0),0.96,true)
	hiding_place(Vector3(3.4,0,7.5),Vector3(3.95,1.42,7.5),90.0,"the wardrobe")
	hiding_place(Vector3(8.6,0,4.1),Vector3(8.02,1.42,4.1),-90.0,"the pantry cupboard")
	soft = [Rect2(5.5,0.7,1.0,3.6),Rect2(1.0,1.1,2.0,2.6),Rect2(2.2,5.7,1.4,1.0),Rect2(5.6,7.65,0.8,0.5)]
	hard = [Rect2(7.5,0,4.5,9),Rect2(4.5,5,3,4),Rect2(12,0,5,7)]
	build_hall()
	build_living()
	build_kitchen()
	build_bathroom()
	build_bedroom()
	build_utility()
	build_details()
	preload("res://house_dress.gd").home(self)
	stand_bottles(Vector3(8.35,0.01,1.35))
	stand_bottles(Vector3(3.25,0.01,1.35),true)
	# v40: not every room is lit. The living room, bedroom and bathroom are dark;
	# only the TV, the moon through the windows and a night light show them.
	for spot in [[Vector3(2.25,2.55,2.5),"ead2ae",0.0],[Vector3(6,2.55,2.5),"ead2ae",0.32],[Vector3(9.75,2.55,2.5),"e8dcc4",0.34],[Vector3(2.25,2.55,7),"ead2ae",0.0],[Vector3(6,2.55,7),"dfe6e6",0.0],[Vector3(9.75,2.55,7),"dfe6e6",0.42]]:
		if spot[2] > 0.0: lamp(spot[0],spot[1],spot[2])
		cyl(spot[0]+Vector3(0,0.30,0),0.16,0.08,mats.white,Vector3.ZERO,0.10)
	scare.build_mood()

# v32: smaller details so the rooms read as lived-in homes, not boxes.
func build_details() -> void:
	# Living room: cushions, a blanket over the arm, a wall clock, magazines.
	for spec in [[Vector3(0.40,0.68,1.55),15.0,mats.red],[Vector3(0.40,0.68,3.2),-12.0,mats.cream],[Vector3(0.44,0.66,2.45),8.0,mats.blue]]:
		var pillow := bx(spec[0],Vector3(0.12,0.30,0.30),spec[2])
		pillow.rotation_degrees = Vector3(0,0,spec[1])
	bx(Vector3(0.60,0.735,3.47),Vector3(0.72,0.03,0.22),mats.duvet)
	bx(Vector3(0.60,0.56,3.585),Vector3(0.72,0.34,0.03),mats.duvet)
	cyl(Vector3(0.075,1.95,3.75),0.17,0.04,mats.cream,Vector3(0,0,90))
	cyl(Vector3(0.07,1.95,3.75),0.19,0.03,mats.trim,Vector3(0,0,90))
	bx(Vector3(0.10,1.98,3.75),Vector3(0.01,0.09,0.015),mats.black)
	bx(Vector3(0.10,1.95,3.79),Vector3(0.01,0.015,0.08),mats.black)
	for i in 3: bx(Vector3(2.0+i*0.03,0.165+i*0.022,2.3-i*0.04),Vector3(0.3,0.02,0.22),mats.book[i])
	# Armchair cushion and a reading lamp table beside it.
	bx(Vector3(0.50,0.72,4.3),Vector3(0.1,0.28,0.3),mats.cream).rotation_degrees.z = 10
	# Hall: shoes under the rack, an umbrella stand and a coat on the bench.
	for pair in [[Vector3(7.18,0.035,3.55),mats.black],[Vector3(7.30,0.035,3.40),flat("6b4a2e")]]:
		for d in [-0.06,0.06]: bx(pair[0]+Vector3(0,0,d),Vector3(0.26,0.07,0.09),pair[1])
	cyl(Vector3(7.25,0.25,4.86),0.1,0.5,mats.metal,Vector3.ZERO,0.09)
	for t in [[0.03,mats.blue],[-0.03,mats.black]]:
		var u := cyl(Vector3(7.25+t[0],0.6,4.86),0.012,0.85,mats.black)
		u.rotation_degrees.z = t[0]*200
		cyl(Vector3(7.25+t[0]*2.6,1.02,4.86),0.03,0.06,t[1])
	# Bathroom: shower rail and curtain, taps, a proper toilet seat and paper.
	bx(Vector3(6.0,2.0,8.19),Vector3(2.7,0.03,0.03),mats.metal)
	for i in 6: bx(Vector3(7.02+i*0.055,1.35,8.19+(0.02 if i%2 == 0 else -0.02)),Vector3(0.06,1.3,0.02),mats.duvet)
	cyl(Vector3(7.2,0.80,8.86),0.025,0.12,mats.metal,Vector3(90,0,0))
	cyl(Vector3(7.2,0.86,8.86),0.03,0.03,mats.metal)
	cyl(Vector3(7.2,1.85,8.84),0.06,0.03,mats.metal,Vector3(80,0,0))
	cyl(Vector3(7.2,1.35,8.9),0.012,1.0,mats.metal)
	cyl(Vector3(4.95,0.43,6.75),0.17,0.025,mats.white,Vector3.ZERO,0.17)
	cyl(Vector3(4.95,0.435,6.75),0.11,0.03,mats.glass,Vector3.ZERO,0.11)
	bx(Vector3(4.79,0.66,6.75),Vector3(0.03,0.42,0.34),mats.white).rotation_degrees.z = -8
	cyl(Vector3(4.66,0.72,7.15),0.055,0.1,mats.white,Vector3(90,0,0))
	bx(Vector3(4.62,0.79,7.15),Vector3(0.04,0.01,0.14),mats.metal)
	cyl(Vector3(7.38,0.97,6.55),0.012,0.12,mats.metal)
	bx(Vector3(7.33,1.02,6.55),Vector3(0.1,0.015,0.015),mats.metal)
	cyl(Vector3(7.4,0.94,6.80),0.03,0.09,mats.blue)
	# Bedroom: folded blanket at the foot of the bed, slippers, a chair with clothes.
	bx(Vector3(1.4,0.62,6.55),Vector3(1.5,0.06,0.3),mats.armchair)
	for d in [-0.07,0.07]: bx(Vector3(1.05+d,0.025,6.15),Vector3(0.1,0.05,0.24),mats.towel)
	var chair := Vector3(3.35,0,8.45)
	bx(chair+Vector3(0,0.45,0),Vector3(0.42,0.04,0.42),mats.wood)
	for sx in [-0.18,0.18]:
		for sz in [-0.18,0.18]: bx(chair+Vector3(sx,0.22,sz),Vector3(0.04,0.44,0.04),mats.wood)
	bx(chair+Vector3(0,0.78,0.2),Vector3(0.42,0.6,0.04),mats.wood)
	bx(chair+Vector3(0,0.5,0.02),Vector3(0.44,0.06,0.36),mats.blue)
	bx(chair+Vector3(0.02,0.95,0.23),Vector3(0.46,0.18,0.06),mats.armchair)
	bx(chair+Vector3(0.02,0.7,0.26),Vector3(0.40,0.4,0.03),mats.armchair)
	blocker(chair+Vector3(0,0.4,0),Vector3(0.44,0.8,0.44))
	# Kitchen: a wall clock and a tea towel on the oven.
	cyl(Vector3(9.75,2.0,0.07),0.15,0.04,mats.cream,Vector3(90,0,0))
	cyl(Vector3(9.75,2.0,0.06),0.17,0.03,mats.red,Vector3(90,0,0))
	bx(Vector3(9.75,2.03,0.10),Vector3(0.012,0.08,0.01),mats.black)
	# Utility: a water heater, a laundry line with clothes, a mop and a broom.
	cyl(Vector3(11.7,1.75,5.33),0.22,0.8,mats.white)
	cyl(Vector3(11.7,1.3,5.33),0.02,0.2,mats.metal)
	bx(Vector3(9.9,2.25,7.6),Vector3(3.2,0.012,0.012),mats.white)
	# v34: nothing hangs in front of the window beside the back door.
	for c in [[8.3,mats.blue,0.36],[8.75,mats.towel,0.3],[9.2,mats.white,0.4],[11.05,mats.green,0.32],[11.45,mats.duvet,0.28]]:
		bx(Vector3(c[0],2.25-c[2]*0.5,7.6),Vector3(0.36,c[2],0.02),c[1])
		for d in [-0.15,0.15]: bx(Vector3(c[0]+d,2.26,7.6),Vector3(0.02,0.04,0.025),mats.wood)
	for t in [[Vector3(11.86,0.7,8.6),mats.wood,-6.0],[Vector3(11.80,0.7,8.78),mats.trim,5.0]]:
		var stick := bx(t[0],Vector3(0.03,1.4,0.03),t[1])
		stick.rotation_degrees.x = t[2]
	bx(Vector3(11.80,0.06,8.86),Vector3(0.28,0.1,0.1),mats.blue)
	# Garage: real tools on the pegboard, a bicycle, a lawnmower, paint tins.
	for tool in [[1.45,2.3,0.30,mats.wood,0.12],[1.62,2.75,0.22,mats.red,0.0],[1.55,3.55,0.26,mats.blue,0.0],[1.50,3.85,0.28,mats.wood,0.1]]:
		bx(Vector3(16.89,tool[0],tool[1]),Vector3(0.02,tool[2],0.03),tool[3])
		if tool[4] > 0.0: bx(Vector3(16.89,tool[0]+tool[2]*0.5,tool[1]),Vector3(0.03,0.05,tool[4]),mats.metal)
	bx(Vector3(16.89,1.88,3.15),Vector3(0.01,0.12,0.42),mats.metal)
	bx(Vector3(16.89,1.86,2.88),Vector3(0.025,0.09,0.12),mats.wood)
	for i in 4: bx(Vector3(16.89,1.38,2.95+i*0.07),Vector3(0.02,0.12,0.02),[mats.red,mats.blue,mats.green,mats.cream][i])
	var bike := Vector3(12.28,0,1.45)
	for dz in [-0.5,0.5]:
		cyl(bike+Vector3(0,0.33,dz),0.33,0.03,mats.black,Vector3(0,0,90))
		cyl(bike+Vector3(0,0.33,dz),0.27,0.035,mats.glass,Vector3(0,0,90))
		cyl(bike+Vector3(0,0.33,dz),0.04,0.05,mats.metal,Vector3(0,0,90))
	var bar := bx(bike+Vector3(0,0.58,0),Vector3(0.03,0.03,0.82),mats.red)
	bar.rotation_degrees.x = 4
	var down := bx(bike+Vector3(0,0.46,-0.05),Vector3(0.03,0.03,0.7),mats.red)
	down.rotation_degrees.x = -32
	bx(bike+Vector3(0,0.55,0.38),Vector3(0.03,0.5,0.03),mats.red)
	bx(bike+Vector3(0,0.84,0.34),Vector3(0.08,0.04,0.2),mats.black)
	bx(bike+Vector3(0,0.62,-0.42),Vector3(0.03,0.6,0.03),mats.metal)
	bx(bike+Vector3(0,0.92,-0.42),Vector3(0.44,0.03,0.03),mats.metal)
	blocker(bike+Vector3(0,0.45,0),Vector3(0.2,0.9,1.4))
	var mower := Vector3(15.3,0,5.3)
	bx(mower+Vector3(0,0.2,0),Vector3(0.48,0.16,0.56),mats.green)
	cyl(mower+Vector3(0,0.32,0),0.1,0.1,mats.black)
	for sx in [-0.24,0.24]:
		for sz in [-0.22,0.22]: cyl(mower+Vector3(sx,0.09,sz),0.09,0.04,mats.black,Vector3(0,0,90))
	for sx in [-0.18,0.18]:
		var h_bar := bx(mower+Vector3(sx,0.55,-0.42),Vector3(0.025,0.75,0.025),mats.metal)
		h_bar.rotation_degrees.x = -35
	bx(mower+Vector3(0,0.86,-0.63),Vector3(0.4,0.03,0.03),mats.black)
	blocker(mower+Vector3(0,0.25,-0.1),Vector3(0.52,0.5,0.8))
	for i in 3: cyl(Vector3(12.9+i*0.2,0.12,6.7),0.085,0.24,[mats.metal,mats.red,mats.blue][i])

func build_hall() -> void:
	# Runner, bench, coat hooks, mirror, shoe rack and a small chest.
	bx(Vector3(6,0.012,2.5),Vector3(1.0,0.02,3.6),mats.rug)
	bx(Vector3(4.80,0.45,3.6),Vector3(0.44,0.05,1.2),mats.wood)
	for z in [3.05,4.15]: bx(Vector3(4.80,0.22,z),Vector3(0.40,0.44,0.05),mats.wood)
	bx(Vector3(4.80,0.10,3.6),Vector3(0.40,0.03,1.1),mats.wood)
	blocker(Vector3(4.80,0.24,3.6),Vector3(0.44,0.48,1.2))
	surface("hall_bench",Vector3(4.80,0.475,3.6),0.4,1.1)
	bx(Vector3(4.62,1.78,3.6),Vector3(0.04,0.10,1.4),mats.wood)
	for z in [3.05,3.45,3.85,4.2]: bx(Vector3(4.66,1.74,z),Vector3(0.07,0.03,0.03),mats.metal)
	for pair in [[3.05,mats.blue],[3.45,mats.armchair],[4.2,mats.trim]]:
		bx(Vector3(4.72,1.32,pair[0]),Vector3(0.16,0.82,0.34),pair[1])
	bx(Vector3(7.42,1.5,3.7),Vector3(0.03,0.95,0.6),mats.wood)
	picture(Vector3(7.40,1.5,3.7),Vector2(0.5,0.85),-90,Rect2(0.6,0.1,0.25,0.5),Color(0.55,0.62,0.62))
	solid(Vector3(7.2,0.40,1.0),Vector3(0.5,0.8,0.9),mats.wood)
	bx(Vector3(6.94,0.55,1.0),Vector3(0.02,0.3,0.8),mats.trim)
	bx(Vector3(6.93,0.55,1.0),Vector3(0.03,0.04,0.2),mats.metal)
	surface("hall_chest",Vector3(7.2,0.80,1.0),0.42,0.8)
	solid(Vector3(7.25,0.20,4.2),Vector3(0.36,0.4,0.9),mats.trim)
	surface("hall_shoes",Vector3(7.25,0.40,4.2),0.3,0.8)

func sofa(x: float, z: float, length: float) -> void:
	# Sofa against the west wall, facing +x, with three seat and back cushions.
	solid(Vector3(x,0.24,z),Vector3(0.9,0.32,length),mats.sofa)
	for i in 3:
		var cz := z-length*0.5+0.12+(length-0.24)*(float(i)+0.5)/3.0
		bx(Vector3(x+0.05,0.47,cz),Vector3(0.76,0.14,(length-0.24)/3.0-0.03),mats.sofa)
		var back := bx(Vector3(x-0.27,0.80,cz),Vector3(0.20,0.52,(length-0.24)/3.0-0.03),mats.sofa)
		back.rotation_degrees.z = 8
	solid(Vector3(x-0.38,0.55,z),Vector3(0.16,0.86,length),mats.sofa)
	for s in [-1,1]: solid(Vector3(x,0.48,z+s*(length*0.5-0.08)),Vector3(0.9,0.48,0.16),mats.sofa)
	for s in [-1,1]:
		for t in [-1,1]: bx(Vector3(x+s*0.38,0.04,z+t*(length*0.5-0.1)),Vector3(0.06,0.08,0.06),mats.trim)
	surface("sofa",Vector3(x+0.08,0.54,z),0.5,length-0.5)

func build_living() -> void:
	bx(Vector3(2.0,0.012,2.4),Vector3(2.0,0.02,2.6),mats.rug)
	bx(Vector3(2.0,0.014,2.4),Vector3(1.8,0.02,2.4),mats.armchair)
	sofa(0.55,2.4,2.3)
	# Coffee table.
	solid(Vector3(2.0,0.44,2.4),Vector3(0.75,0.05,1.25),mats.wood)
	bx(Vector3(2.0,0.14,2.4),Vector3(0.65,0.03,1.1),mats.wood)
	for x in [1.68,2.32]:
		for z in [1.84,2.96]: bx(Vector3(x,0.22,z),Vector3(0.05,0.44,0.05),mats.trim)
	blocker(Vector3(2.0,0.22,2.4),Vector3(0.75,0.44,1.25))
	surface("coffee_table",Vector3(2.0,0.465,2.4),0.62,1.1)
	# Armchair in the north-west corner.
	solid(Vector3(0.62,0.24,4.3),Vector3(0.8,0.32,0.8),mats.armchair)
	bx(Vector3(0.66,0.46,4.3),Vector3(0.6,0.12,0.6),mats.armchair)
	solid(Vector3(0.28,0.62,4.3),Vector3(0.14,0.80,0.8),mats.armchair)
	for s in [-1,1]: solid(Vector3(0.62,0.45,4.3+s*0.33),Vector3(0.8,0.4,0.14),mats.armchair)
	# Bookshelf on the south wall, east of the window.
	solid(Vector3(3.75,1.0,0.28),Vector3(1.1,2.0,0.36),mats.trim)
	for y in [0.06,0.52,0.98,1.44,1.92]:
		bx(Vector3(3.75,y,0.30),Vector3(1.06,0.04,0.38),mats.wood)
	for s in [-1,1]: bx(Vector3(3.75+s*0.54,1.0,0.30),Vector3(0.04,2.0,0.38),mats.wood)
	books_x(Vector3(3.75,0.08,0.30),1.0,[0.0,0.46,0.92])
	surface("bookshelf_top",Vector3(3.75,2.0,0.30),0.9,0.26)
	surface("bookshelf_mid",Vector3(3.75,1.46,0.34),0.9,0.2)
	# TV unit on the east wall, well north of the hall doorway.
	solid(Vector3(4.18,0.28,3.9),Vector3(0.48,0.56,1.4),mats.wood)
	for z in [3.55,4.25]:
		bx(Vector3(3.93,0.28,z),Vector3(0.02,0.44,0.62),mats.trim)
		bx(Vector3(3.92,0.40,z),Vector3(0.03,0.03,0.12),mats.metal)
	solid(Vector3(4.20,0.78,3.6),Vector3(0.46,0.44,0.58),mats.black)
	bx(Vector3(3.96,0.80,3.6),Vector3(0.02,0.34,0.46),mats.glass)
	surface("tv_unit",Vector3(4.18,0.56,4.25),0.36,0.5)
	# Floor lamp, a plant and a painting.
	cyl(Vector3(0.35,0.75,0.4),0.02,1.5,mats.metal)
	cyl(Vector3(0.35,0.02,0.4),0.15,0.04,mats.metal)
	cyl(Vector3(0.35,1.58,0.4),0.22,0.26,mats.cream,Vector3.ZERO,0.13)
	plant(Vector3(3.5,0,4.6),"fern",0.6)
	picture(Vector3(3.4,1.75,4.92),Vector2(0.8,0.5),180,Rect2(0.3,0.2,0.3,0.3),Color(0.8,0.78,0.7))
	bx(Vector3(3.4,1.75,4.945),Vector3(0.9,0.6,0.02),mats.wood)

func books_x(base: Vector3, width: float, levels: Array) -> void:
	for y in levels:
		var t := -width*0.5+0.04
		while t < width*0.5-0.06:
			var bw := rng.randf_range(0.03,0.06)
			var bh := rng.randf_range(0.22,0.34)
			if rng.randf() < 0.18:
				t += 0.14
				continue
			bx(base+Vector3(t,y+bh*0.5,0),Vector3(bw,bh,0.22),mats.book[rng.randi()%mats.book.size()])
			t += bw+0.006

func plant(foot: Vector3, art: String, height: float) -> void:
	cyl(foot+Vector3(0,0.16,0),0.15,0.32,mats.armchair,Vector3.ZERO,0.18)
	var t := load("res://art/%s.png" % art) as Texture2D
	if t != null: sprite_at(t,foot+Vector3(0,0.3,0),height)
	blocker(foot+Vector3(0,0.3,0),Vector3(0.36,0.6,0.36))

func build_kitchen() -> void:
	# Base cabinets along the east wall with doors, drawers and a plinth.
	solid(Vector3(11.6,0.45,2.25),Vector3(0.66,0.9,3.7),mats.white)
	bx(Vector3(11.28,0.05,2.25),Vector3(0.02,0.1,3.7),mats.trim)
	for i in 6:
		var z := 0.62+i*0.62
		bx(Vector3(11.265,0.42,z),Vector3(0.02,0.56,0.58),mats.enamel)
		bx(Vector3(11.265,0.80,z),Vector3(0.02,0.14,0.58),mats.enamel)
		bx(Vector3(11.245,0.80,z),Vector3(0.02,0.02,0.16),mats.metal)
		bx(Vector3(11.245,0.62,z+0.22),Vector3(0.02,0.1,0.02),mats.metal)
	bx(Vector3(11.58,0.92,2.25),Vector3(0.74,0.05,3.74),mats.counter)
	bx(Vector3(11.92,1.25,2.25),Vector3(0.02,0.6,3.7),mats.tile)
	surface("counter_south",Vector3(11.55,0.945,0.9),0.5,0.9)
	surface("counter_mid",Vector3(11.55,0.945,2.3),0.5,0.6)
	# Sink with a tap and a hob with rings.
	bx(Vector3(11.55,0.944,1.6),Vector3(0.5,0.01,0.6),mats.metal)
	bx(Vector3(11.55,0.946,1.6),Vector3(0.4,0.01,0.46),mats.black)
	cyl(Vector3(11.84,1.06,1.6),0.02,0.24,mats.metal)
	bx(Vector3(11.74,1.17,1.6),Vector3(0.22,0.03,0.03),mats.metal)
	bx(Vector3(11.55,0.946,3.3),Vector3(0.56,0.01,0.6),mats.black)
	for z in [3.15,3.45]:
		for x in [11.42,11.68]: cyl(Vector3(x,0.955,z),0.08,0.01,mats.metal)
	bx(Vector3(11.265,0.45,3.3),Vector3(0.02,0.5,0.56),mats.glass)
	# Upper cabinets.
	solid(Vector3(11.75,2.15,2.25),Vector3(0.36,0.72,3.7),mats.white)
	for i in 6:
		var z := 0.62+i*0.62
		bx(Vector3(11.565,2.15,z),Vector3(0.02,0.66,0.58),mats.enamel)
		bx(Vector3(11.55,1.88,z+0.22),Vector3(0.02,0.1,0.02),mats.metal)
	# Fridge in the north-east corner, clear of the utility doorway.
	solid(Vector3(11.6,0.95,4.55),Vector3(0.66,1.9,0.66),mats.enamel)
	bx(Vector3(11.265,1.32,4.55),Vector3(0.02,1.1,0.62),mats.white)
	bx(Vector3(11.265,0.38,4.55),Vector3(0.02,0.68,0.62),mats.white)
	bx(Vector3(11.24,1.30,4.3),Vector3(0.04,0.5,0.04),mats.metal)
	surface("fridge_top",Vector3(11.6,1.90,4.55),0.5,0.5)
	# Dining table with four legs and two chairs.
	bx(Vector3(9.3,0.76,2.6),Vector3(0.9,0.05,1.3),mats.wood)
	for x in [8.92,9.68]:
		for z in [2.02,3.18]: bx(Vector3(x,0.37,z),Vector3(0.05,0.74,0.05),mats.trim)
	blocker(Vector3(9.3,0.39,2.6),Vector3(0.9,0.78,1.3))
	bx(Vector3(9.3,0.787,2.6),Vector3(0.5,0.01,0.5),mats.towel)
	surface("kitchen_table",Vector3(9.3,0.785,2.6),0.7,1.1)
	for x in [8.62,9.98]:
		var dir := -1.0 if x < 9.3 else 1.0
		solid(Vector3(x,0.46,2.6),Vector3(0.42,0.04,0.42),mats.wood)
		bx(Vector3(x+dir*0.19,0.78,2.6),Vector3(0.04,0.6,0.42),mats.wood)
		for dx in [-0.17,0.17]:
			for dz in [-0.17,0.17]: bx(Vector3(x+dx,0.22,2.6+dz),Vector3(0.04,0.44,0.04),mats.trim)
	# Pantry cupboard on the west wall, north of the hall doorway.
	solid(Vector3(7.85,1.0,4.1),Vector3(0.56,2.0,1.1),mats.white)
	bx(Vector3(8.135,1.0,4.1),Vector3(0.02,1.9,0.02),mats.trim)
	for z in [4.0,4.2]: bx(Vector3(8.15,1.05,z),Vector3(0.03,0.12,0.03),mats.metal)
	surface("pantry_top",Vector3(7.85,2.0,4.1),0.42,0.9)
	# Open plate shelves on the south wall.
	bx(Vector3(10.8,1.6,0.2),Vector3(1.1,0.04,0.26),mats.wood)
	bx(Vector3(10.8,1.95,0.2),Vector3(1.1,0.04,0.26),mats.wood)
	for x in [10.3,11.3]: bx(Vector3(x,1.75,0.2),Vector3(0.03,0.4,0.24),mats.wood)
	surface("plate_shelf",Vector3(10.8,1.62,0.2),0.9,0.18)
	surface("plate_shelf_top",Vector3(10.8,1.97,0.2),0.9,0.18)

func build_bathroom() -> void:
	# Bathtub along the north wall.
	solid(Vector3(6.0,0.29,8.55),Vector3(2.7,0.58,0.74),mats.enamel)
	bx(Vector3(6.0,0.50,8.55),Vector3(2.5,0.17,0.56),mats.white)
	bx(Vector3(6.0,0.42,8.55),Vector3(2.46,0.01,0.52),mats.glass)
	surface("tub_rim",Vector3(4.82,0.58,8.55),0.12,0.5)
	cyl(Vector3(6.0,1.2,8.9),0.02,0.5,mats.metal,Vector3(90,0,0))
	# Toilet on the west wall.
	cyl(Vector3(4.9,0.2,6.75),0.18,0.4,mats.enamel,Vector3.ZERO,0.2)
	bx(Vector3(4.92,0.41,6.75),Vector3(0.42,0.03,0.36),mats.enamel)
	solid(Vector3(4.68,0.65,6.75),Vector3(0.18,0.44,0.44),mats.enamel)
	blocker(Vector3(4.9,0.2,6.75),Vector3(0.4,0.4,0.36))
	surface("cistern",Vector3(4.68,0.87,6.75),0.14,0.36)
	# Sink and mirror cabinet on the east wall.
	cyl(Vector3(7.2,0.40,6.55),0.07,0.8,mats.enamel)
	solid(Vector3(7.22,0.84,6.55),Vector3(0.44,0.10,0.56),mats.enamel)
	bx(Vector3(7.2,0.895,6.55),Vector3(0.32,0.01,0.40),mats.glass)
	surface("sink_edge",Vector3(7.38,0.89,6.55),0.06,0.46)
	solid(Vector3(7.33,1.55,6.55),Vector3(0.20,0.62,0.56),mats.white)
	bx(Vector3(7.225,1.55,6.55),Vector3(0.01,0.54,0.46),mats.glass)
	surface("mirror_cabinet",Vector3(7.33,1.86,6.55),0.16,0.5)
	# Towel rail, laundry basket and a bath mat.
	bx(Vector3(7.4,1.15,7.55),Vector3(0.06,0.03,0.6),mats.metal)
	bx(Vector3(7.36,0.95,7.55),Vector3(0.04,0.42,0.5),mats.towel)
	solid(Vector3(5.2,0.26,7.95),Vector3(0.4,0.52,0.3),mats.wood)
	surface("basket",Vector3(5.2,0.52,7.95),0.3,0.2)
	bx(Vector3(6.0,0.012,7.9),Vector3(0.8,0.02,0.5),mats.towel)

func build_bedroom() -> void:
	# Double bed against the north wall.
	solid(Vector3(1.4,0.20,7.6),Vector3(1.6,0.34,2.5),mats.wood)
	bx(Vector3(1.4,0.44,7.6),Vector3(1.52,0.16,2.42),mats.white)
	bx(Vector3(1.4,0.55,7.2),Vector3(1.58,0.08,1.66),mats.duvet)
	bx(Vector3(1.4,0.51,6.36),Vector3(1.6,0.12,0.04),mats.duvet)
	for x in [1.0,1.8]: bx(Vector3(x,0.58,8.45),Vector3(0.62,0.14,0.36),mats.white)
	solid(Vector3(1.4,0.65,8.9),Vector3(1.7,1.3,0.06),mats.wood)
	surface("bed",Vector3(1.4,0.59,7.0),1.2,1.0)
	# Nightstands, one with a lamp.
	for x in [0.32,2.48]:
		solid(Vector3(x,0.28,8.6),Vector3(0.44,0.56,0.40),mats.wood)
		bx(Vector3(x,0.40,8.39),Vector3(0.36,0.14,0.02),mats.trim)
	cyl(Vector3(2.48,0.68,8.65),0.03,0.24,mats.metal)
	cyl(Vector3(2.48,0.86,8.65),0.13,0.16,mats.cream,Vector3.ZERO,0.08)
	surface("nightstand_w",Vector3(0.32,0.56,8.55),0.3,0.28)
	surface("nightstand_e",Vector3(2.36,0.56,8.48),0.12,0.16)
	# Wardrobe on the east wall.
	solid(Vector3(4.15,1.05,7.5),Vector3(0.56,2.1,1.4),mats.wood)
	bx(Vector3(3.86,1.05,7.5),Vector3(0.02,1.96,0.02),mats.trim)
	for z in [7.4,7.6]: bx(Vector3(3.85,1.10,z),Vector3(0.03,0.16,0.03),mats.metal)
	bx(Vector3(4.15,2.12,7.5),Vector3(0.6,0.04,1.44),mats.trim)
	surface("wardrobe_top",Vector3(4.15,2.14,7.5),0.4,1.2)
	# Chest of drawers by the window.
	solid(Vector3(0.32,0.45,5.75),Vector3(0.48,0.9,0.9),mats.wood)
	for y in [0.18,0.45,0.72]:
		bx(Vector3(0.565,y,5.75),Vector3(0.02,0.22,0.84),mats.trim)
		bx(Vector3(0.58,y,5.75),Vector3(0.02,0.03,0.16),mats.metal)
	surface("drawers",Vector3(0.32,0.90,5.75),0.36,0.8)
	bx(Vector3(2.9,0.012,6.2),Vector3(1.4,0.02,1.0),mats.rug)
	picture(Vector3(3.2,1.6,8.92),Vector2(0.6,0.45),180,Rect2(0.05,0.3,0.25,0.3),Color(0.85,0.8,0.7))
	bx(Vector3(3.2,1.6,8.945),Vector3(0.7,0.55,0.02),mats.wood)

func build_utility() -> void:
	# Metal shelving on the west wall.
	metal_shelf(Vector3(7.88,0,7.0),2.4,[0.12,0.70,1.28,1.86])
	surface("ushelf_1",Vector3(7.88,0.14,7.0),0.36,2.2)
	surface("ushelf_2",Vector3(7.88,0.72,7.0),0.36,2.2)
	surface("ushelf_3",Vector3(7.88,1.30,7.0),0.36,2.2)
	surface("ushelf_4",Vector3(7.88,1.88,7.0),0.36,2.2)
	# Washing machine and dryer on the north wall.
	for x in [9.2,9.9]:
		solid(Vector3(x,0.45,8.6),Vector3(0.64,0.9,0.6),mats.enamel)
		cyl(Vector3(x,0.42,8.295),0.2,0.02,mats.metal,Vector3(90,0,0))
		cyl(Vector3(x,0.42,8.285),0.15,0.02,mats.glass,Vector3(90,0,0))
		bx(Vector3(x,0.82,8.30),Vector3(0.6,0.1,0.02),mats.white)
	surface("washer",Vector3(9.55,0.90,8.6),1.1,0.4)

func metal_shelf(at: Vector3, length: float, levels: Array) -> void:
	var top: float = levels[levels.size()-1]+0.1
	blocker(at+Vector3(0,top*0.5,0),Vector3(0.42,top,length))
	for s in [-1,1]:
		for t in [-1,1]: bx(at+Vector3(s*0.18,top*0.5,t*(length*0.5-0.02)),Vector3(0.03,top,0.03),mats.metal)
	for y in levels: bx(at+Vector3(0,y,0),Vector3(0.40,0.03,length),mats.metal)

# ---------------------------------------------------------------- garage

func build_garage() -> void:
	# Garage x 12..17, z 0..7 on the east side, with a wide door to the drive
	# and a door in from the utility room.
	bx(Vector3(14.54,-0.02,3.5),Vector3(4.92,0.04,7),mats.concrete)
	wall_x(-0.04,12.08,17,[[12.6,16.4]],mats.outside,0.08,2.7)
	wall_x(7.0,12.08,17,[],mats.outside,0.14,2.7)
	wall_z(17.0,-0.08,7.07,[],mats.outside,0.14,2.7)
	bx(Vector3(14.5,2.75,3.5),Vector3(5.2,0.1,7.3),mats.trim)
	for x in [13.2,14.5,15.8]: bx(Vector3(x,2.62,3.5),Vector3(0.12,0.16,7.0),mats.wood)
	# Roll door, mostly open.
	bx(Vector3(14.5,2.45,0.05),Vector3(3.8,0.4,0.08),mats.metal)
	for i in 3: bx(Vector3(14.5,2.32+i*0.1,0.09),Vector3(3.8,0.02,0.01),mats.trim)
	# Workbench with a vice and a pegboard of tools on the east wall.
	bx(Vector3(16.6,0.88,3.0),Vector3(0.7,0.08,2.4),mats.wood)
	for z in [1.9,4.1]:
		for x in [16.32,16.88]: bx(Vector3(x,0.44,z),Vector3(0.06,0.88,0.06),mats.trim)
	bx(Vector3(16.6,0.25,3.0),Vector3(0.6,0.03,2.3),mats.wood)
	blocker(Vector3(16.6,0.46,3.0),Vector3(0.7,0.92,2.4))
	bx(Vector3(16.32,0.98,2.0),Vector3(0.16,0.14,0.14),mats.blue)
	surface("workbench",Vector3(16.62,0.92,3.2),0.44,1.6)
	surface("bench_shelf",Vector3(16.6,0.265,3.0),0.5,2.0)
	bx(Vector3(16.92,1.6,3.0),Vector3(0.02,1.1,2.2),mats.pegboard)
	for spec in [[Vector3(16.9,1.75,2.3),Vector3(0.03,0.5,0.06)],[Vector3(16.9,1.6,2.7),Vector3(0.03,0.32,0.12)],[Vector3(16.9,1.8,3.2),Vector3(0.03,0.08,0.4)],[Vector3(16.9,1.45,3.7),Vector3(0.03,0.3,0.05)]]:
		bx(spec[0],spec[1],mats.metal)
	# Shelving on the north wall.
	metal_shelf_x(Vector3(14.6,0,6.65),2.4,[0.12,0.75,1.38,2.0])
	surface("gshelf_1",Vector3(14.6,0.14,6.65),2.2,0.3)
	surface("gshelf_2",Vector3(14.6,0.77,6.65),2.2,0.3)
	surface("gshelf_3",Vector3(14.6,1.40,6.65),2.2,0.3)
	# Stacked tyres, an oil drum, jerry cans and a ladder on the wall.
	for i in 3: cyl(Vector3(12.55,0.11+i*0.22,4.4),0.34,0.2,mats.black)
	for i in 3: cyl(Vector3(12.55,0.11+i*0.22,4.4),0.16,0.21,mats.metal)
	surface("tires",Vector3(12.55,0.66,4.4),0.24,0.24)
	blocker(Vector3(12.55,0.35,4.4),Vector3(0.7,0.7,0.7))
	cyl(Vector3(16.5,0.45,6.4),0.3,0.9,mats.blue)
	blocker(Vector3(16.5,0.45,6.4),Vector3(0.6,0.9,0.6))
	surface("drum",Vector3(16.5,0.90,6.4),0.3,0.3)
	for z in [5.0,5.4]: solid(Vector3(16.75,0.25,z),Vector3(0.18,0.5,0.34),mats.red)
	for y in [0.6,1.1,1.6,2.1]: bx(Vector3(12.14,y,2.5),Vector3(0.04,0.04,0.5),mats.metal)
	for z in [2.25,2.75]: bx(Vector3(12.14,1.35,z),Vector3(0.04,2.2,0.04),mats.metal)
	bx(Vector3(14.5,0.005,3.0),Vector3(1.2,0.01,0.8),mats.black)
	lamp(Vector3(14.5,2.4,3.5),"dfe8e4",0.8)
	bx(Vector3(14.5,2.66,3.5),Vector3(1.2,0.05,0.12),mats.white)

func metal_shelf_x(at: Vector3, length: float, levels: Array) -> void:
	var top: float = levels[levels.size()-1]+0.1
	blocker(at+Vector3(0,top*0.5,0),Vector3(length,top,0.42))
	for s in [-1,1]:
		for t in [-1,1]: bx(at+Vector3(s*(length*0.5-0.02),top*0.5,t*0.18),Vector3(0.03,top,0.03),mats.metal)
	for y in levels: bx(at+Vector3(0,y,0),Vector3(length,0.03,0.40),mats.metal)

# ---------------------------------------------------------------- outside

func build_exterior() -> void:
	# Foundation, pitched roof with an overhang, a chimney and gutters.
	bx(Vector3(6,0.12,-0.10),Vector3(12.2,0.24,0.04),mats.concrete)
	bx(Vector3(6,0.12,9.10),Vector3(12.2,0.24,0.04),mats.concrete)
	var ridge := 1.9
	prism(Vector3(6,WALL_H+0.03+ridge*0.5,4.5),Vector3(9.16,ridge,12.16),mats.outside,90)
	var slope := sqrt(4.8*4.8+ridge*ridge)
	var angle := rad_to_deg(atan2(ridge,4.8))
	for s in [-1,1]:
		var plane := bx(Vector3(6,WALL_H+ridge*0.5+0.06,4.5+s*2.4),Vector3(12.8,0.12,slope+0.3),mats.roof)
		plane.rotation_degrees.x = s*angle
	bx(Vector3(6,WALL_H+ridge+0.08,4.5),Vector3(12.8,0.12,0.24),mats.trim)
	bx(Vector3(3.0,WALL_H+ridge,6.0),Vector3(0.6,1.6,0.6),mats.red)
	bx(Vector3(3.0,WALL_H+ridge+0.82,6.0),Vector3(0.7,0.06,0.7),mats.trim)
	for z in [-0.42,9.42]: bx(Vector3(6,WALL_H-0.1,z),Vector3(12.8,0.1,0.12),mats.metal)
	bx(Vector3(-0.3,1.4,-0.42),Vector3(0.08,2.8,0.08),mats.metal)
	for x in [-0.09,12.09]:
		for z in [-0.09,9.09]: bx(Vector3(x,WALL_H*0.5,z),Vector3(0.12,WALL_H,0.12),mats.white)
	# Porch with a roof, posts, lamp, house number and a step.
	# Low deck, no collision, so you can run straight out with your arms full.
	bx(Vector3(6,0.03,-0.8),Vector3(2.2,0.06,1.4),mats.wood)
	for x in [5.0,7.0]: bx(Vector3(x,1.25,-1.4),Vector3(0.1,2.3,0.1),mats.white)
	var porch_roof := bx(Vector3(6,2.48,-0.75),Vector3(2.5,0.08,1.6),mats.roof)
	porch_roof.rotation_degrees.x = -10
	var porch_lamp := OmniLight3D.new()
	porch_lamp.position = Vector3(6,2.1,-0.6)
	porch_lamp.light_color = Color("f3c98a")
	porch_lamp.light_energy = 1.4
	porch_lamp.omni_range = 7
	root.add_child(porch_lamp)
	cyl(Vector3(6.75,2.0,-0.12),0.07,0.16,mats.cream)
	bx(Vector3(7.3,1.25,-0.1),Vector3(0.3,0.15,0.04),mats.trim)
	# Garage façade trim and a flat roof edge.
	bx(Vector3(14.5,2.78,-0.12),Vector3(5.2,0.18,0.1),mats.white)
	for x in [12.15,16.95]: bx(Vector3(x,1.35,-0.09),Vector3(0.12,2.7,0.12),mats.white)
	# Driveway, path, the camper and the loading area.
	bx(Vector3(9.5,-0.04,-7.5),Vector3(17,0.06,13),mats.road)
	bx(Vector3(6,-0.01,-2.2),Vector3(1.2,0.02,1.4),mats.concrete)
	build_camper(Vector3(6.2,0,-9.6))
	zone_center = Vector3(5.5,0,-7.25)
	var quad := MeshInstance3D.new()
	var plane_mesh := PlaneMesh.new()
	plane_mesh.size = Vector2(2.2,1.6)
	quad.mesh = plane_mesh
	quad.material_override = zone_material
	quad.position = zone_center+Vector3(0,0.02,0)
	root.add_child(quad)
	var line_mat := StandardMaterial3D.new()
	line_mat.albedo_color = Color("ffd66b")
	line_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	for e in [[Vector3(0,0.03,-0.8),Vector3(2.2,0.02,0.06)],[Vector3(0,0.03,0.8),Vector3(2.2,0.02,0.06)],[Vector3(-1.1,0.03,0),Vector3(0.06,0.02,1.6)],[Vector3(1.1,0.03,0),Vector3(0.06,0.02,1.6)]]:
		bx(zone_center+e[0],e[1],line_mat)
	var camper_lamp := OmniLight3D.new()
	camper_lamp.position = zone_center+Vector3(0,2.6,-0.6)
	camper_lamp.light_color = Color("ffd38a")
	camper_lamp.light_energy = 1.6
	camper_lamp.omni_range = 5
	root.add_child(camper_lamp)
	var sign := Label3D.new()
	sign.text = "LOAD HERE"
	sign.font = font
	sign.font_size = 40
	sign.pixel_size = 0.004
	sign.modulate = Color("ffe08a")
	sign.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sign.position = zone_center+Vector3(0.9,2.3,-0.3)
	root.add_child(sign)

# The camper seen from outside: a coachbuilt motorhome on a van chassis.
# Cab and bonnet at the -x end, a luton bed over the cab, the entry door on
# the side facing the house, standing open.
func build_camper(c: Vector3) -> void:
	var cream: Material = m(tex.paint("e6dcc4"),2.0)
	var band: Material = h.materials.blue
	var stripe: Material = h.materials.red
	var dark: Material = flat("23272a")
	var chrome: Material = flat("b9bcb6")
	var W := 2.3
	var side := c.z+W*0.5
	# Living box with rounded rear corners.
	solid(c+Vector3(0.85,1.78,0),Vector3(5.1,2.46,W),cream)
	for z in [-1,1]: cyl(c+Vector3(3.4,1.78,z*(W*0.5-0.18)),0.18,2.46,cream)
	bx(c+Vector3(3.4,1.78,0),Vector3(0.36,2.46,W-0.36),cream)
	bx(c+Vector3(0.95,3.03,0),Vector3(5.3,0.06,W-0.1),mats.white)
	# Luton over the cab, its nose sloping down.
	solid(c+Vector3(-2.15,2.62,0),Vector3(1.0,0.78,W),cream)
	var nose := bx(c+Vector3(-2.72,2.55,0),Vector3(0.36,0.62,W-0.04),cream)
	nose.rotation_degrees.z = 22
	bx(c+Vector3(-2.80,2.62,0),Vector3(0.04,0.2,1.2),dark)
	# Cab: doors, sloping windscreen, bonnet, grille, lights, bumper.
	solid(c+Vector3(-2.35,1.45,0),Vector3(1.4,1.75,W-0.2),flat("e9e4d6"))
	var screen := bx(c+Vector3(-3.06,1.88,0),Vector3(0.05,0.85,W-0.36),mats.glass)
	screen.rotation_degrees.z = -18
	var frame := bx(c+Vector3(-3.07,1.88,0),Vector3(0.04,0.93,W-0.26),dark)
	frame.rotation_degrees.z = -18
	solid(c+Vector3(-3.3,0.95,0),Vector3(0.7,0.75,W-0.3),flat("e9e4d6"))
	var bonnet := bx(c+Vector3(-3.25,1.35,0),Vector3(0.75,0.06,W-0.32),flat("e9e4d6"))
	bonnet.rotation_degrees.z = -8
	bx(c+Vector3(-3.66,0.95,0),Vector3(0.03,0.32,1.0),dark)
	for i in 4: bx(c+Vector3(-3.675,0.84+i*0.075,0),Vector3(0.02,0.02,0.94),chrome)
	for z in [-0.82,0.82]:
		bx(c+Vector3(-3.66,1.08,z),Vector3(0.04,0.16,0.34),flat("f3efd8"))
		bx(c+Vector3(-3.66,0.88,z),Vector3(0.04,0.06,0.2),flat("d98a3a"))
	bx(c+Vector3(-3.72,0.58,0),Vector3(0.16,0.2,W+0.04),dark)
	bx(c+Vector3(-3.69,0.55,0.8),Vector3(0.06,0.12,0.36),flat("e2d9b0"))
	for z in [-1,1]:
		var cz: float = c.z+z*(W*0.5-0.08)
		bx(Vector3(c.x-2.5,1.85,cz+z*0.02),Vector3(0.75,0.55,0.02),mats.glass)
		bx(Vector3(c.x-2.5,1.2,cz+z*0.02),Vector3(0.9,0.02,0.02),dark)
		bx(Vector3(c.x-2.06,1.45,cz+z*0.02),Vector3(0.02,1.3,0.02),dark)
		bx(Vector3(c.x-2.35,1.33,cz+z*0.025),Vector3(0.14,0.03,0.03),chrome)
		bx(Vector3(c.x-2.95,1.95,cz+z*0.2),Vector3(0.04,0.28,0.18),dark)
		bx(Vector3(c.x-2.95,1.95,cz+z*0.11),Vector3(0.04,0.03,0.18),dark)
	# Stripes along the side.
	for z in [-1,1]:
		var face: float = c.z+z*(W*0.5+0.008)
		bx(Vector3(c.x+0.6,1.02,face),Vector3(5.5,0.16,0.012),band)
		bx(Vector3(c.x+0.6,1.15,face),Vector3(5.5,0.05,0.012),stripe)
		bx(Vector3(c.x+0.6,2.9,face),Vector3(5.5,0.06,0.012),band)
	# Skirt, chassis, step and wheels in arches.
	bx(c+Vector3(0.4,0.42,0),Vector3(6.4,0.18,W-0.1),dark)
	for spec in [[-2.85,false],[2.05,true]]:
		var wx: float = c.x+spec[0]
		for z in [-1,1]:
			var face: float = c.z+z*(W*0.5-0.02)
			bx(Vector3(wx,0.72,face),Vector3(1.05,0.36,0.03),dark)
			var tyre := cyl(Vector3(wx,0.40,c.z+z*(W*0.5-0.16)),0.40,0.28,mats.black,Vector3(90,0,0))
			(tyre.mesh as CylinderMesh).radial_segments = 18
			cyl(Vector3(wx,0.40,c.z+z*(W*0.5-0.01)),0.22,0.03,chrome,Vector3(90,0,0))
			cyl(Vector3(wx,0.40,c.z+z*(W*0.5+0.005)),0.06,0.03,dark,Vector3(90,0,0))
			if spec[1]: cyl(Vector3(wx,0.40,c.z+z*(W*0.5-0.38)),0.40,0.2,mats.black,Vector3(90,0,0))
	# Windows on the house side and the far side, with frames and blinds.
	for spec in [[-1.15,1.0,0.6],[1.55,1.2,0.62],[2.95,0.7,0.5]]:
		for z in [-1,1]:
			var face: float = c.z+z*(W*0.5+0.01)
			bx(Vector3(c.x+spec[0],2.12,face),Vector3(spec[1]+0.1,spec[2]+0.1,0.02),dark)
			bx(Vector3(c.x+spec[0],2.12,face+z*0.006),Vector3(spec[1],spec[2],0.02),mats.glass)
			bx(Vector3(c.x+spec[0],2.12+spec[2]*0.3,face+z*0.008),Vector3(spec[1],spec[2]*0.35,0.012),flat("c9b98f"))
	# Entry door, open, with a step and a light above it.
	var door_x := c.x-0.7
	bx(Vector3(door_x,1.4,side+0.01),Vector3(0.84,2.0,0.03),dark)
	bx(Vector3(door_x,1.4,side-0.04),Vector3(0.78,1.94,0.02),h.materials.wood)
	var hinge := Node3D.new()
	hinge.position = Vector3(door_x-0.42,0,side+0.03)
	root.add_child(hinge)
	bx(Vector3(0.03,1.4,0.42),Vector3(0.05,1.94,0.84),cream,hinge)
	bx(Vector3(0.06,1.85,0.42),Vector3(0.02,0.42,0.5),mats.glass,hinge)
	bx(Vector3(0.06,1.02,0.42),Vector3(0.012,0.16,0.84),band,hinge)
	bx(Vector3(0.07,1.3,0.74),Vector3(0.03,0.04,0.14),chrome,hinge)
	hinge.rotation_degrees.y = -20
	bx(Vector3(door_x,0.32,side+0.22),Vector3(0.8,0.05,0.36),mats.metal)
	bx(Vector3(door_x,2.5,side+0.03),Vector3(0.22,0.07,0.06),flat("fff0c8"))
	# Awning cassette, service hatches, gas locker, filler cap.
	bx(Vector3(c.x+1.3,2.82,side+0.08),Vector3(4.0,0.14,0.12),mats.white)
	bx(Vector3(c.x+1.3,2.76,side+0.14),Vector3(4.0,0.03,0.02),dark)
	for spec in [[0.6,0.7,0.5,0.6],[2.45,1.45,0.6,0.45],[3.15,0.75,0.35,0.3]]:
		bx(Vector3(c.x+spec[0],spec[1],side+0.012),Vector3(spec[2],spec[3],0.01),dark)
		bx(Vector3(c.x+spec[0],spec[1],side+0.016),Vector3(spec[2]-0.05,spec[3]-0.05,0.01),cream)
		bx(Vector3(c.x+spec[0]+spec[2]*0.3,spec[1],side+0.022),Vector3(0.05,0.03,0.01),dark)
	cyl(Vector3(c.x-1.7,1.0,side+0.01),0.06,0.02,dark,Vector3(90,0,0))
	# Rear: lights, bumper, ladder and a spare wheel cover.
	var back := c.x+3.58
	for z in [-0.95,0.95]:
		bx(Vector3(back,1.1,c.z+z),Vector3(0.04,0.45,0.16),flat("a8302a"))
		bx(Vector3(back,0.92,c.z+z),Vector3(0.045,0.1,0.16),flat("e0a35a"))
	bx(Vector3(back+0.05,0.55,c.z),Vector3(0.12,0.18,W),dark)
	bx(Vector3(back+0.02,1.6,c.z),Vector3(0.03,0.5,0.6),mats.glass)
	for z in [-0.75,-0.35]: bx(Vector3(back+0.08,1.95,c.z+z),Vector3(0.04,2.0,0.04),chrome)
	for i in 7: bx(Vector3(back+0.08,1.1+i*0.27,c.z-0.55),Vector3(0.04,0.03,0.4),chrome)
	cyl(Vector3(back+0.1,1.2,c.z+0.55),0.34,0.14,flat("3a4f5a"),Vector3(0,0,90))
	# Roof: vents, solar panel, rack, aerial.
	bx(c+Vector3(1.6,3.1,0),Vector3(1.2,0.04,0.8),flat("1c2a3a"))
	for i in 4: bx(c+Vector3(1.6,3.125,-0.3+i*0.2),Vector3(1.18,0.01,0.01),mats.metal)
	for x in [-0.4,2.9]:
		bx(c+Vector3(x,3.12,0),Vector3(0.5,0.12,0.5),mats.white)
		bx(c+Vector3(x,3.19,0),Vector3(0.42,0.03,0.42),mats.glass)
	cyl(c+Vector3(-1.8,3.25,0.6),0.012,0.5,mats.metal)
	blocker(c+Vector3(-0.2,1.5,0),Vector3(7.5,3.0,W))

# A neighbour's house: boards, roof, windows and a door. Not enterable.
func neighbour(c: Vector3, size: Vector3, wall: Material, yaw: float) -> void:
	var n := Node3D.new()
	n.position = c
	n.rotation_degrees.y = yaw
	root.add_child(n)
	bx(Vector3(0,size.y*0.5,0),size,wall,n)
	var ridge := minf(1.7,size.z*0.4)
	var pr := MeshInstance3D.new()
	var pm := PrismMesh.new()
	pm.size = Vector3(size.z,ridge,size.x)
	pr.mesh = pm
	pr.material_override = wall
	pr.position = Vector3(0,size.y+ridge*0.5,0)
	pr.rotation_degrees.y = 90
	n.add_child(pr)
	var slope := sqrt(pow(size.z*0.5,2)+ridge*ridge)
	var angle := rad_to_deg(atan2(ridge,size.z*0.5))
	for s in [-1,1]:
		var p := bx(Vector3(0,size.y+ridge*0.5+0.06,s*size.z*0.25),Vector3(size.x+0.6,0.12,slope+0.3),mats.roof,n)
		p.rotation_degrees.x = s*angle
	var front := -size.z*0.5-0.02
	if size.x > 4.0:
		for x in [-size.x*0.32,size.x*0.32]:
			bx(Vector3(x,1.5,front),Vector3(1.1,1.0,0.02),mats.glass,n)
			bx(Vector3(x,2.04,front-0.01),Vector3(1.25,0.08,0.03),mats.white,n)
			bx(Vector3(x,0.98,front-0.02),Vector3(1.3,0.06,0.08),mats.white,n)
			bx(Vector3(x,1.5,front-0.01),Vector3(0.05,1.0,0.03),mats.white,n)
	bx(Vector3(0,1.0,front),Vector3(0.95,2.0,0.03),mats.trim,n)
	bx(Vector3(0,2.04,front-0.02),Vector3(1.15,0.08,0.06),mats.white,n)
	var s2 := StaticBody3D.new()
	s2.collision_layer = 2
	var cs := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = size
	cs.shape = b
	cs.position = Vector3(0,size.y*0.5,0)
	s2.add_child(cs)
	n.add_child(s2)

func fence(a: Vector3, b: Vector3) -> void:
	var length := a.distance_to(b)
	var mid := (a+b)*0.5
	var q := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(length,1.1)
	q.mesh = qm
	var mat: StandardMaterial3D = mats.pickets.duplicate()
	mat.uv1_scale = Vector3(length,1,1)
	q.material_override = mat
	q.position = mid+Vector3(0,0.55,0)
	q.rotation_degrees.y = rad_to_deg(atan2(b.x-a.x,b.z-a.z))-90
	root.add_child(q)
	var posts := int(length/2.0)
	for i in posts+1:
		var p := a.lerp(b,float(i)/maxf(posts,1))
		bx(p+Vector3(0,0.6,0),Vector3(0.1,1.2,0.1),mats.white)
	blocker(mid+Vector3(0,1.0,0),Vector3(absf(b.x-a.x)+0.2,2.0,absf(b.z-a.z)+0.2))

func build_surroundings() -> void:
	# Lawn, the plot fence with a closed gate, hedges, the road and neighbours.
	bx(Vector3(8,-0.06,0),Vector3(140,0.05,140),mats.grass)
	fence(Vector3(-5,0,-14),Vector3(4,0,-14))
	fence(Vector3(11,0,-14),Vector3(22,0,-14))
	fence(Vector3(-5,0,-14),Vector3(-5,0,14))
	fence(Vector3(22,0,-14),Vector3(22,0,14))
	fence(Vector3(-5,0,14),Vector3(22,0,14))
	# Gate across the drive, chained shut.
	for x in [4.0,11.0]: bx(Vector3(x,0.7,-14),Vector3(0.16,1.4,0.16),mats.white)
	for y in [0.4,0.9,1.25]: bx(Vector3(7.5,y,-14),Vector3(7.0,0.08,0.06),mats.white)
	for i in 8:
		var brace := bx(Vector3(4.4+i*0.88,0.8,-14),Vector3(0.06,0.9,0.05),mats.white)
		brace.rotation_degrees.z = 40 if i%2 == 0 else -40
	bx(Vector3(7.5,0.85,-14.04),Vector3(0.1,0.3,0.02),mats.metal)
	blocker(Vector3(7.5,1.0,-14),Vector3(7.2,2.0,0.3))
	# Hedges inside the side and back fences.
	for spec in [[Vector3(-4.3,0.8,0),Vector3(1.0,1.6,26)],[Vector3(21.3,0.8,-2),Vector3(1.0,1.6,22)],[Vector3(8,0.8,13.3),Vector3(26,1.6,1.0)]]:
		bx(spec[0],spec[1],mats.hedge)
	# Mailbox by the gate and a garden shed behind the house.
	bx(Vector3(3.3,0.6,-13.6),Vector3(0.08,1.2,0.08),mats.trim)
	bx(Vector3(3.3,1.3,-13.6),Vector3(0.28,0.22,0.4),mats.red)
	neighbour(Vector3(-1.5,0,10.8),Vector3(2.6,2.2,2.2),mats.outside_c,180)
	# Road with a centre line, kerb and streetlights.
	bx(Vector3(8,-0.03,-19),Vector3(140,0.05,6.5),mats.asphalt)
	for z in [-15.7,-22.3]: bx(Vector3(8,0.02,z),Vector3(140,0.1,0.2),mats.concrete)
	for i in 40: bx(Vector3(-60+i*3.4,0.0,-19),Vector3(1.6,0.01,0.12),mats.white)
	for x in [-6.0,14.0,34.0]:
		cyl(Vector3(x,2.5,-15.4),0.06,5.0,mats.metal)
		bx(Vector3(x,4.95,-15.9),Vector3(0.2,0.08,1.0),mats.metal)
		bx(Vector3(x,4.88,-16.3),Vector3(0.24,0.06,0.3),mats.cream)
		var street := OmniLight3D.new()
		street.position = Vector3(x,4.6,-16.3)
		street.light_color = Color("f0a75a")
		street.light_energy = 2.2
		street.omni_range = 11
		root.add_child(street)
	# An abandoned car on the road, door open.
	var car := Node3D.new()
	car.position = Vector3(17,0,-19.5)
	car.rotation_degrees.y = 18
	root.add_child(car)
	bx(Vector3(0,0.6,0),Vector3(4.2,0.7,1.8),mats.outside_c,car)
	bx(Vector3(-0.2,1.2,0),Vector3(2.2,0.55,1.6),mats.outside_c,car)
	bx(Vector3(-0.2,1.2,0),Vector3(2.0,0.45,1.62),mats.glass,car)
	for x in [-1.3,1.3]:
		for z in [-0.85,0.85]:
			var wheel := MeshInstance3D.new()
			var wm := CylinderMesh.new()
			wm.top_radius = 0.34
			wm.bottom_radius = 0.34
			wm.height = 0.24
			wheel.mesh = wm
			wheel.material_override = mats.black
			wheel.rotation_degrees.x = 90
			wheel.position = Vector3(x,0.34,z)
			car.add_child(wheel)
	var cdoor := bx(Vector3(0.1,0.85,-1.3),Vector3(1.0,0.9,0.05),mats.outside_c,car)
	cdoor.rotation_degrees.y = 35
	# Houses across the road and their fences.
	neighbour(Vector3(0,0,-28),Vector3(9,2.9,7),mats.outside_b,0)
	neighbour(Vector3(15,0,-29),Vector3(8,2.9,7),mats.outside,0)
	neighbour(Vector3(29,0,-27),Vector3(9,2.9,7),mats.outside_c,0)
	neighbour(Vector3(-16,0,-27),Vector3(8,2.9,7),mats.outside,0)
	neighbour(Vector3(-14,0,2),Vector3(8,2.9,7),mats.outside_b,90)
	for spec in [[Vector3(-4,0,-23.5),Vector3(4.5,0,-23.5)],[Vector3(10,0,-23.5),Vector3(20,0,-23.5)],[Vector3(24,0,-23.5),Vector3(34,0,-23.5)]]:
		fence(spec[0],spec[1])
	# Woods all around and behind.
	var spruce := load("res://art/forest_tree_spruce_dense.png") as Texture2D
	var birch := load("res://art/forest_tree_birch_cluster.png") as Texture2D
	var yard := preload("res://grove.gd").new()
	if spruce != null:
		for i in 80:
			var ang := float(i)/80.0*TAU
			var r := 30.0+rng.randf_range(0,14)
			var spot := Vector3(8+cos(ang)*r*1.1,0,2+sin(ang)*r)
			if spot.z < -14 and spot.z > -36: spot.z -= 16
			yard.register(sprite_at(spruce,spot,rng.randf_range(6.5,10.5)),"spruce")
		for spot in [Vector3(-3,0,8),Vector3(19.5,0,9),Vector3(20,0,-8),Vector3(-3,0,-10),Vector3(16,0,11.5),Vector3(25,0,4),Vector3(27,0,-6),Vector3(-8,0,12)]:
			yard.register(sprite_at(spruce,spot,rng.randf_range(6,8)),"spruce")
	if birch != null:
		for spot in [Vector3(-2,0,-4),Vector3(19,0,1),Vector3(2,0,12)]:
			yard.register(sprite_at(birch,spot,5.5),"birch")
	yard.expose(0.0,false,"clear",false,true)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-38,152,0)
	sun.light_color = Color("9fb3d9")
	sun.light_energy = 0.38
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 40.0
	root.add_child(sun)
	var daylight := OmniLight3D.new()
	daylight.position = Vector3(8,6,-6)
	daylight.light_color = Color("7f93b8")
	daylight.light_energy = 0.35
	daylight.omni_range = 18
	root.add_child(daylight)

# ---------------------------------------------------------------- back door, yard props

func build_back_door() -> void:
	back_door = Node3D.new()
	back_door.position = Vector3(10.75,0,9.0)
	root.add_child(back_door)
	bx(Vector3(0.45,1.1,0),Vector3(0.9,2.2,0.05),mats.door,back_door)
	for y in [0.6,1.55]: bx(Vector3(0.45,y,0),Vector3(0.62,0.7,0.06),mats.door,back_door)
	bx(Vector3(0.80,1.0,-0.05),Vector3(0.12,0.04,0.04),mats.metal,back_door)
	bx(Vector3(0.45,1.75,0.0),Vector3(0.3,0.25,0.07),mats.glass,back_door)
	back_block = StaticBody3D.new()
	back_block.collision_layer = 2
	var bs := CollisionShape3D.new()
	var bb := BoxShape3D.new()
	bb.size = Vector3(0.9,2.2,0.2)
	bs.shape = bb
	back_block.position = Vector3(11.2,1.1,9.0)
	back_block.add_child(bs)
	root.add_child(back_block)
	# Back step and a lamp outside, so the door reads from inside the house.
	bx(Vector3(11.2,0.05,9.5),Vector3(1.2,0.1,0.8),mats.concrete)
	var back_lamp := OmniLight3D.new()
	back_lamp.position = Vector3(11.2,2.3,9.7)
	back_lamp.light_color = Color("a8b8d8")
	back_lamp.light_energy = 0.8
	back_lamp.omni_range = 4.5
	root.add_child(back_lamp)

func open_back_door() -> void:
	if back_block != null: back_block.queue_free()
	var t := create_tween()
	t.tween_property(back_door,"rotation_degrees:y",100.0,0.7).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func build_yard_props() -> void:
	# A pallet behind the garage, a bin by the camper, a crate at the shed.
	for i in 5: bx(Vector3(19.2,0.13,1.1+i*0.2),Vector3(1.2,0.025,0.12),mats.wood)
	for z in [1.1,1.5,1.9]: bx(Vector3(19.2,0.06,z),Vector3(1.2,0.1,0.1),mats.wood)
	blocker(Vector3(19.2,0.08,1.5),Vector3(1.2,0.16,1.0))
	surface("pallet",Vector3(19.2,0.145,1.5),1.0,0.8)
	var bin := Vector3(10.4,0,-7.6)
	solid(bin+Vector3(0,0.5,0),Vector3(0.6,1.0,0.7),mats.green)
	bx(bin+Vector3(0,0.995,0),Vector3(0.52,0.01,0.62),mats.black)
	var lid := bx(bin+Vector3(0.0,1.28,0.38),Vector3(0.62,0.04,0.66),mats.green)
	lid.rotation_degrees.x = -70
	for z in [-0.36,0.36]: cyl(bin+Vector3(-0.2,0.08,z),0.08,0.04,mats.black,Vector3(90,0,0))
	surface("bin",bin+Vector3(0,0.98,0),0.4,0.5)
	solid(Vector3(0.6,0.3,9.6),Vector3(0.7,0.6,0.6),mats.wood)
	for y in [0.15,0.45]: bx(Vector3(0.6,y,9.29),Vector3(0.72,0.06,0.02),mats.trim)
	surface("crate",Vector3(0.6,0.6,9.6),0.5,0.4)
	# A garden table and bench on the lawn west of the drive.
	var gt := Vector3(-2.6,0,-7.6)
	bx(gt+Vector3(0,0.74,0),Vector3(1.4,0.05,0.8),mats.wood)
	for dx in [-0.6,0.6]: bx(gt+Vector3(dx,0.37,0),Vector3(0.06,0.74,0.7),mats.wood)
	for dz in [-0.62,0.62]: bx(gt+Vector3(0,0.42,dz),Vector3(1.4,0.04,0.28),mats.wood)
	blocker(gt+Vector3(0,0.4,0),Vector3(1.4,0.8,1.5))
	surface("garden_table",gt+Vector3(0,0.765,0),1.1,0.6)

# ---------------------------------------------------------------- the zombie

# Pixel texture with blotches, for skin and rags.
func blotched(base: String, spot: String, dark: String, seed_value: int) -> StandardMaterial3D:
	var img := Image.create(16,16,false,Image.FORMAT_RGB8)
	var b := Color(base)
	for y in 16:
		for x in 16:
			var n := float((x*73856093 ^ y*19349663 ^ seed_value*83492791) & 1023)/1023.0
			var c := b.darkened(n*0.12)
			if n > 0.95: c = Color(spot)
			elif n < 0.04: c = Color(dark)
			img.set_pixel(x,y,c)
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = ImageTexture.create_from_image(img)
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	mat.uv1_triplanar = true
	mat.uv1_scale = Vector3.ONE*9.0
	mat.roughness = 1.0
	return mat

# A joint with a box hanging from it: angular low-poly limbs that fit the
# blocky look of the house.
func segment(parent: Node3D, pivot: Vector3, size: Vector3, mat: Material) -> Node3D:
	var joint := Node3D.new()
	joint.position = pivot
	parent.add_child(joint)
	bx(Vector3(0,-size.y*0.5,0),size,mat,joint)
	return joint

func build_zombie() -> void:
	# Three kinds of dead: a farm worker, a hospital patient and a hiker.
	# v33: the model itself lives in zombie_model.gd.
	zvariant = rng.randi_range(0,2)
	# v87: one of the fourteen dead (undead.gd), life size like the house.
	var undead = preload("res://undead.gd")
	var parts: Dictionary = undead.make(rng,undead.LIFE) if undead.available() else preload("res://zombie_model.gd").new(self).build(zvariant)
	zombie = parts.root
	parts.erase("root")
	zombie.position = Vector3(11.2,0,10.2)
	zombie.visible = false
	root.add_child(zombie)
	zparts = parts
	zgroan = AudioStreamPlayer3D.new()
	zgroan.stream = recorded_or("groan",groan_stream())
	zgroan.unit_size = 3.0
	zgroan.max_distance = 22.0
	zgroan.volume_db = -4.0
	zgroan.position = Vector3(0,1.6,0)
	zombie.add_child(zgroan)
	zscrape = AudioStreamPlayer3D.new()
	zscrape.stream = recorded_or("drag",scrape_stream())
	zscrape.unit_size = 2.5
	zscrape.max_distance = 16.0
	zscrape.volume_db = -8.0
	zscrape.position = Vector3(0.1,0.05,0)
	zombie.add_child(zscrape)

# A low, wet groan built from a wobbling sawtooth and noise (no audio files).
func groan_stream() -> AudioStreamWAV:
	var rate := 22050
	var n := int(rate*1.5)
	var data := PackedByteArray()
	data.resize(n*2)
	var phase_value := 0.0
	var lp := 0.0
	var noise := RandomNumberGenerator.new()
	noise.seed = 913
	for i in n:
		var t := float(i)/rate
		var env := minf(1.0,t*5.0)*minf(1.0,(1.5-t)*2.2)
		var f := 78.0 + 22.0*sin(t*3.1) + 9.0*sin(t*17.0) - 14.0*t
		phase_value = fmod(phase_value + f/rate,1.0)
		var raw := (phase_value*2.0-1.0)*0.55 + noise.randf_range(-1.0,1.0)*0.45*(0.6+0.4*sin(t*23.0))
		lp += (raw-lp)*0.09
		var v := clampf(lp*env*1.6,-1.0,1.0)
		data.encode_s16(i*2,int(v*30000))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.stereo = false
	wav.data = data
	return wav

var anim_hold := 0.0
var ztwitch := 0.0          # > 0 while the head jerks to one side
var ztwitch_dir := 1.0
var znext_twitch := 3.0
var zlast_s := 0.0
var zscrape: AudioStreamPlayer3D
var zwas := Vector3.ZERO    # where it stood last frame
var zpace := 0.0            # metres a second, evened out

# A foot dragged over floorboards: a soft thud, then a long dry scrape.
func scrape_stream() -> AudioStreamWAV:
	var rate := 22050
	var n := int(rate*0.7)
	var data := PackedByteArray()
	data.resize(n*2)
	var noise := RandomNumberGenerator.new()
	noise.seed = 377
	var lp := 0.0
	var hp_prev := 0.0
	for i in n:
		var t := float(i)/rate
		var thud := sin(t*TAU*62.0)*exp(-t*28.0)*0.9
		var raw := noise.randf_range(-1.0,1.0)
		lp += (raw-lp)*0.35
		var hiss := (lp-hp_prev)*0.5
		hp_prev = lp
		var scrape_env := clampf((t-0.06)*12.0,0.0,1.0)*clampf((0.7-t)*3.0,0.0,1.0)*(0.7+0.3*sin(t*90.0))
		var v := clampf(thud + (lp*0.35+hiss)*scrape_env*0.55,-1.0,1.0)
		data.encode_s16(i*2,int(v*26000))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.stereo = false
	wav.data = data
	return wav

# v39: a stiff walk where the left leg steps and the right one is dragged
# behind with its foot turned in, the hip hitching up to pull it along.
# Now and then the head jerks sideways. Poses update at 12 fps so the
# motion stays choppy like the rest of the pixel look.
func animate_zombie(delta: float, moving: bool) -> void:
	zstep += delta*(3.2 if moving else 1.0)
	var s := sin(zstep)
	# One scrape per stride, heard through walls: you can follow it by ear.
	if moving and zlast_s < 0.0 and s >= 0.0 and zscrape != null:
		zscrape.pitch_scale = rng.randf_range(0.85,1.1)
		zscrape.play()
	zlast_s = s
	if zparts.has("body"):
		var it: Node3D = zparts.body
		var went := Vector2(it.position.x-zwas.x,it.position.z-zwas.z).length()
		zwas = it.position
		zpace = lerpf(zpace,minf(went/maxf(delta,0.001),4.0) if moving else 0.0,minf(1.0,delta*8.0))
		if zlunge > 0.0: it.lunge()
		it.mood = brain.mood() if brain != null else ""
		it.lift = brain != null and brain.seated and brain.signed
		it.drive(delta,zpace,zreach,clampf(zlook,-50.0,50.0))
		return
	znext_twitch -= delta
	if znext_twitch <= 0.0:
		ztwitch = 0.18
		ztwitch_dir = -1.0 if rng.randf() < 0.5 else 1.0
		znext_twitch = rng.randf_range(2.5,6.0)
	ztwitch = maxf(0.0,ztwitch-delta)
	anim_hold -= delta
	if anim_hold > 0.0: return
	anim_hold = 1.0/12.0
	var c := cos(zstep)
	var w := 1.0 if moving else 0.0
	# Left leg forward on s>0; the dragged right leg makes the body hitch.
	var hitch := maxf(0.0,-s)
	var hips: Node3D = zparts.hips
	hips.position.y = 0.92-absf(s)*0.03*w-0.02*hitch*w
	hips.rotation_degrees = Vector3(0,10*s*w,(3+7*hitch)*w+2)
	var torso: Node3D = zparts.torso
	torso.rotation_degrees = Vector3(-22-3*absf(s)*w,-6*s*w,-5*s*w-6-4*hitch*w)
	var head: Node3D = zparts.head
	head.rotation_degrees = Vector3(18+4*sin(zstep*0.6),10*sin(zstep*0.31),-16+6*s)
	var jaw: Node3D = zparts.jaw
	# The jaw hangs loose and swings with each step.
	jaw.rotation_degrees.x = -10-10*absf(sin(zstep*0.8))-6*hitch*w
	head.rotation_degrees.y += clampf(zlook,-40.0,40.0)
	if ztwitch > 0.0:
		head.rotation_degrees.z += 28.0*ztwitch_dir
		head.rotation_degrees.x -= 12.0
	if zstumble > 0.0:
		torso.rotation_degrees.x = -40
		head.rotation_degrees.x = 34
		hips.position.y = 0.86
	(zparts.leg_l as Node3D).rotation_degrees.x = -34*s*w
	(zparts.shin_l as Node3D).rotation_degrees.x = -maxf(0.0,45*s)*w-4
	# Right leg: trails behind, turned in, knee locked; slides forward a little.
	(zparts.leg_r as Node3D).rotation_degrees = Vector3(14+12*s*w,-14,6)
	(zparts.shin_r as Node3D).rotation_degrees = Vector3(-18-6*hitch*w,0,-8)
	# Left arm reaches forward, right arm hangs and swings.
	# Close to you, both arms come up and grab, out of step with each other.
	var r := zreach
	(zparts.arm_l as Node3D).rotation_degrees = Vector3(lerpf(70+8*c,92+7*s,r),0,lerpf(-6.0,4.0,r))
	(zparts.fore_l as Node3D).rotation_degrees.x = lerpf(18+6*s,4+14*absf(c),r)
	(zparts.arm_r as Node3D).rotation_degrees = Vector3(lerpf(14+16*s*w,76-10*sin(zstep*1.7),r),0,lerpf(10.0,-4.0,r))
	(zparts.fore_r as Node3D).rotation_degrees.x = lerpf(25+10*c*w,14+12*absf(sin(zstep*1.3)),r)
	if r > 0.5: jaw.rotation_degrees.x = -12-24*absf(sin(zstep*2.4))

func cell_of(p: Vector3) -> Vector2i:
	return Vector2i(clampi(int((p.x-GRID_MIN.x)/CELL),0,grid.region.size.x-1),clampi(int((p.z-GRID_MIN.y)/CELL),0,grid.region.size.y-1))

func cell_pos(c: Vector2i) -> Vector2:
	return Vector2(GRID_MIN.x+(c.x+0.5)*CELL,GRID_MIN.y+(c.y+0.5)*CELL)

# Mark every cell blocked by a wall or furniture, so the zombie walks around them.
func build_grid() -> void:
	grid = AStarGrid2D.new()
	var size := Vector2i(int((GRID_MAX.x-GRID_MIN.x)/CELL),int((GRID_MAX.y-GRID_MIN.y)/CELL))
	grid.region = Rect2i(Vector2i.ZERO,size)
	grid.cell_size = Vector2.ONE
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	var space := root.get_world_3d().direct_space_state
	var probe := BoxShape3D.new()
	probe.size = Vector3(0.46,0.8,0.46)
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = probe
	q.collision_mask = 2
	q.collide_with_areas = false
	var not_these: Array[RID] = []
	if back_block != null and is_instance_valid(back_block): not_these.append(back_block.get_rid())
	for d in doors.all: not_these.append(d.body.get_rid())
	q.exclude = not_these
	for x in size.x:
		for y in size.y:
			var c := cell_pos(Vector2i(x,y))
			q.transform = Transform3D(Basis.IDENTITY,root.global_position+Vector3(c.x,0.6,c.y))
			if not space.intersect_shape(q,1).is_empty(): grid.set_point_solid(Vector2i(x,y),true)
	doors.learn_cells()

func release_zombie() -> void:
	# v34: it was at the window beside the door; now it comes through the door.
	zombie.position = Vector3(11.2,0,10.2)
	zombie.rotation_degrees.y = 0.0
	zombie.visible = true
	zstate = "entering"
	zclock = ZOMBIE_DELAY
	if grid == null: build_grid()

# v0.95 (Agge): the head sits in stalker.gd now, one for every zombie in every
# house. This is what the house tells it, and what it does to you.
const Stalker := preload("res://stalker.gd")
var brain
var doors = preload("res://house_doors.gd").new()
var hideouts: Array = []        # {front, at, eye, yaw, name}: a cupboard, under a bed
var hidden_in = null
var hide_veil: Control
var hide_moving := false
var soft: Array = []            # rugs: Rect2 on the floor plan, no footsteps there
var hard: Array = []            # tiles and concrete, louder
var tipping: Array = []         # things on the floor that fall over when you walk into them
var eye_now := EYE
var walked := 0.0
var sneaking := false

func stalkers() -> Array: return [brain] if brain != null and zombie != null and zombie.visible else []
func crowd() -> Array: return stalkers().map(func(z): return z.node.position)
func me() -> Vector2: return Vector2(body.position.x,body.position.z)

# How loud the floor is under you.
func floor_at(p: Vector2) -> float:
	for r in soft:
		if r.has_point(p): return 0.5
	for r in hard:
		if r.has_point(p): return 1.25
	return 1.0

# How well you can be seen where you stand, 0 to 1.
func light_at(p: Vector2) -> float:
	var total := 0.12
	for e in scare.lights:
		var l: OmniLight3D = e[0]
		if not is_instance_valid(l): continue
		var far := Vector2(l.position.x,l.position.z).distance_to(p)
		if far < l.omni_range: total += (1.0-far/l.omni_range)*l.light_energy*2.6
	return clampf(total,0.0,1.0)

# Standing still or sneaking gives you away later than running does.
func showing() -> float:
	var v := Vector2(body.velocity.x,body.velocity.z).length()
	return 0.55 if v < 0.3 else (0.65 if sneaking else (1.35 if v > WALK+0.4 else 1.0))

func clear_sight(from: Vector3, to: Vector3) -> bool:
	var base := root.global_position
	return root.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(base+from,base+to,2)).is_empty()

# Free floor all the way between two points.
func clear_line(a: Vector2, b: Vector2) -> bool:
	var n := int(ceil(a.distance_to(b)/0.1))
	for i in range(1,n):
		if not free_at(a.lerp(b,float(i)/n)): return false
	return true

func free_at(p: Vector2) -> bool: return not grid.is_point_solid(cell_of(Vector3(p.x,0,p.y)))

func free_cell(p: Vector2) -> Vector2i:
	var id := cell_of(Vector3(p.x,0,p.y))
	if not grid.is_point_solid(id): return id
	var best := id
	var near := 1e9
	for r in range(1,9):
		for x in range(-r,r+1):
			for y in range(-r,r+1):
				if maxi(absi(x),absi(y)) != r: continue
				var other := id+Vector2i(x,y)
				if not grid.is_in_boundsv(other) or grid.is_point_solid(other): continue
				var gap := cell_pos(other).distance_to(p)
				if gap < near:
					near = gap
					best = other
		if near < 1e8: return best
	return best

func random_spot_near(p: Vector2, r: float) -> Vector2:
	for i in 24:
		var q := p+Vector2(rng.randf_range(-r,r),rng.randf_range(-r,r))
		var id := cell_of(Vector3(q.x,0,q.y))
		if indoors(q) and grid.is_in_boundsv(id) and not grid.is_point_solid(id): return cell_pos(id)
	return cell_pos(free_cell(p))

func indoors(p: Vector2) -> bool: return p.x > 0.2 and p.x < 16.8 and p.y > 0.2 and p.y < (8.8 if p.x < 12.0 else 6.8)

func taken_ways(asking) -> Array:
	var out := []
	for z in stalkers():
		if z == asking or z.state != "chase" or z.order > asking.order: continue
		for p in z.path: out.append(cell_of(Vector3(p.x,0,p.y)))
	return out

# The house calls this for anything loud. Everybody in reach hears it.
func noise_at(p: Vector2, radius: float) -> void:
	for z in stalkers(): z.hear(p,radius)

func make_noise(radius: float) -> void:
	if body != null: noise_at(me(),radius)

# Your own feet: on a rug hardly at all, on tiles far, and running further.
func footsteps(speed: float, delta: float) -> void:
	if speed < 0.4: return
	walked += speed*delta
	if walked < 0.72: return
	walked = 0.0
	var carries := (0.7 if sneaking else (8.0 if speed > WALK+0.4 else 3.0))*floor_at(me())
	make_noise(carries)
	for t in tipping:
		if t.done or sneaking or t.at.distance_to(me()) > 0.42: continue
		t.done = true
		tip_over(t)

# Bottles and tins somebody left on the floor.
func stand_bottles(at_floor: Vector3, tins := false) -> void:
	var group := Node3D.new()
	group.position = at_floor
	root.add_child(group)
	for i in 3:
		var p := Vector3(rng.randf_range(-0.03,0.03)+(i-1)*0.11,0,rng.randf_range(-0.05,0.05))
		var one := Node3D.new()
		one.position = p
		group.add_child(one)
		var tall := 0.13 if tins else 0.25
		var c := MeshInstance3D.new()
		var m := CylinderMesh.new()
		m.top_radius = 0.042 if tins else 0.014
		m.bottom_radius = 0.042
		m.height = tall
		m.radial_segments = 8
		c.mesh = m
		c.position.y = tall*0.5
		c.material_override = mats.metal if tins else [flat("5a7a4a"),flat("8a5a2c"),flat("a8b4a8")][i]
		one.add_child(c)
	tipping.append({"node":group,"at":Vector2(at_floor.x,at_floor.z),"done":false,"tins":tins})

func tip_over(t: Dictionary) -> void:
	for one in t.node.get_children():
		var way := rng.randf()*TAU
		var fall := create_tween()
		fall.tween_property(one,"rotation",Vector3(cos(way)*1.5,0,sin(way)*1.5),0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		fall.parallel().tween_property(one,"position",one.position+Vector3(sin(way)*-0.16,0.04,cos(way)*0.16),0.4)
	if h.sound != null: h.sound.yours("glass" if not t.tins else "hit",-12.0,1.3)
	noise_at(t.at,7.0)

# ---------------------------------------------------------------- what they say back

func groan_of(z) -> AudioStreamPlayer3D: return zgroan

func voice(z, what: String) -> void:
	var g := groan_of(z)
	if g == null: return
	match what:
		"lunge": g.pitch_scale = 1.22
		"wake","found": g.pitch_scale = rng.randf_range(1.0,1.12)
		"doze": g.pitch_scale = rng.randf_range(0.66,0.74)
		_: g.pitch_scale = rng.randf_range(0.8,1.02)
	g.volume_db = -14.0 if what == "doze" else -5.0
	g.play()

var gasp: AudioStreamPlayer3D
# It has not seen you yet, but it is about to: a breath drawn in.
func sign_of(z) -> void: near_sound(z,"breath",0.8)
# Nails on the door of the cupboard it is standing at.
func scratches(z) -> void: near_sound(z,"m_scratch",1.0)

func near_sound(z, kind: String, pitch: float) -> void:
	if gasp == null or not is_instance_valid(gasp):
		gasp = AudioStreamPlayer3D.new()
		gasp.unit_size = 5.0
		gasp.max_distance = 16.0
		root.add_child(gasp)
	gasp.position = z.node.position+Vector3(0,1.5,0)
	gasp.stream = recorded_or(kind,groan_stream())
	gasp.pitch_scale = pitch
	gasp.volume_db = 2.0
	gasp.play()

func found(z) -> void:
	if h.sound != null: h.sound.sting(-7.0)
	voice(z,"found")

# One of them was sitting. Seconds until it stands.
func gets_up(z) -> float:
	voice(z,"wake")
	return zparts.body.rise() if zparts.has("body") else 0.0

func bangs(z) -> void:
	if zparts.has("body") and z == brain: 
		zparts.body.pane = true
		zparts.body.wood = true
		zparts.body.bang()

func caught(_z) -> void: die()

func dragged_out(z) -> void:
	come_out(true)
	caught(z)

# ---------------------------------------------------------------- hiding

func hiding_place(front: Vector3, eye: Vector3, yaw: float, name_value: String) -> void:
	hideouts.append({"front":Vector2(front.x,front.z),"at":Vector2(eye.x,eye.z),"eye":eye,"yaw":yaw,"name":name_value,"low":name_value.contains("bed")})

func near_hideout():
	var way := -camera.global_basis.z
	for spot in hideouts:
		if spot.front.distance_to(me()) > 1.15: continue
		if absf(rad_to_deg(Vector2(way.x,way.z).angle_to(spot.at-me()))) < 50.0: return spot
	return null

func go_in(spot: Dictionary) -> void:
	if hide_moving or hidden_in != null: return
	hide_moving = true
	# Whoever sees you crawl in knows where to look.
	for z in stalkers():
		if z.sees or (z.state == "chase" and z.unseen < 1.0): z.knows_hide = spot
	hidden_in = spot
	body.velocity = Vector3.ZERO
	if h.sound != null: h.sound.yours("creak",-15.0,1.2)
	make_noise(2.2)
	var t := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t.tween_property(camera,"global_transform",Transform3D(Basis(Vector3.UP,deg_to_rad(spot.yaw)),root.global_position+spot.eye),0.45)
	t.tween_callback(func():
		look_yaw = spot.yaw
		look_pitch = 0.0
		hide_moving = false
		show_veil(spot))

func come_out(pulled := false) -> void:
	if hidden_in == null: return
	var spot: Dictionary = hidden_in
	body.position = Vector3(spot.front.x,0.02,spot.front.y)
	hidden_in = null
	hide_moving = false
	if hide_veil != null: hide_veil.hide()
	look_yaw = spot.yaw
	if not pulled:
		make_noise(1.8)
		if h.sound != null: h.sound.yours("creak",-17.0,1.1)

# What you see out through: the slats of a cupboard door, or the gap below a bed.
func show_veil(spot: Dictionary) -> void:
	if hide_veil == null:
		hide_veil = Control.new()
		hide_veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
		layer.add_child(hide_veil)
		layer.move_child(hide_veil,0)
	for old in hide_veil.get_children(): old.queue_free()
	var bars := []
	if spot.name == "under the bed": bars = [[0.0,250.0],[560.0,160.0]]
	else: bars = [[0.0,170.0],[226.0,62.0],[344.0,62.0],[462.0,258.0]]
	for b in bars:
		var bar := ColorRect.new()
		bar.color = Color(0.035,0.028,0.022,1.0)
		bar.position = Vector2(-20,b[0])
		bar.size = Vector2(1320,b[1])
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hide_veil.add_child(bar)
		for edge in [b[0],b[0]+b[1]-4.0]:
			var line := ColorRect.new()
			line.color = Color(0.16,0.12,0.08,1.0)
			line.position = Vector2(-20,edge)
			line.size = Vector2(1320,4)
			line.mouse_filter = Control.MOUSE_FILTER_IGNORE
			hide_veil.add_child(line)
	hide_veil.show()

# Your eyes while you are in there. Says whether you are.
func in_hiding() -> bool:
	if hidden_in == null: return false
	if not hide_moving:
		look_yaw = clampf(look_yaw,hidden_in.yaw-26.0,hidden_in.yaw+26.0)
		look_pitch = clampf(look_pitch,-9.0,9.0)
		camera.global_position = root.global_position+hidden_in.eye+Vector3(0,0.006*sin(Time.get_ticks_msec()*0.0019),0)
		camera.rotation_degrees = Vector3(look_pitch,look_yaw,0)
	return true

# What the use key does with the house itself, if anything.
func house_prompt() -> String:
	if hidden_in != null: return "Climb out"
	var spot = near_hideout()
	if spot != null and focus == null: return "Hide "+("under the bed" if spot.name == "under the bed" else "in "+spot.name)
	if focus != null: return ""
	var d = doors.looked_at(camera.global_position-root.global_position,-camera.global_basis.z)
	if d != null: return "Close the door" if d.open else "Open the door"
	return ""

func house_use() -> bool:
	if hide_moving: return true
	if hidden_in != null:
		come_out()
		return true
	if focus != null: return false
	var spot = near_hideout()
	if spot != null:
		go_in(spot)
		return true
	var d = doors.looked_at(camera.global_position-root.global_position,-camera.global_basis.z)
	if d == null: return false
	if doors.toggle(d,sneaking): make_noise(1.5 if sneaking else 4.0)
	return true

# What you let go of flies a few steps and lands with a sound. They go and look.
func toss() -> Vector3:
	var way := -Basis(Vector3.UP,deg_to_rad(look_yaw)).z
	var from := body.position+Vector3(0,1.1,0)
	var far := 3.4 if look_pitch > -32.0 else 0.8
	var base := root.global_position
	var hit := root.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(base+from,base+from+way*(far+0.25),2))
	if not hit.is_empty(): far = maxf(0.25,(hit.position-(base+from)).length()-0.3)
	var spot := body.position+way*far
	var free := cell_pos(free_cell(Vector2(spot.x,spot.z)))
	if far > 1.0: spot = Vector3(free.x,0,free.y)
	spot.y = 0.0
	get_tree().create_timer(0.35).timeout.connect(func():
		if root != null and is_instance_valid(root) and body != null:
			if h.sound != null: h.sound.yours("thump",-14.0,1.3)
			noise_at(Vector2(spot.x,spot.z),7.0 if far > 1.0 else 3.0))
	return spot

func fly_in(area: Area3D) -> void:
	var to := area.position
	area.position = body.position+Vector3(0,1.1,0)
	var t := create_tween()
	t.tween_method(func(k: float):
		if is_instance_valid(area): area.position = (body.position+Vector3(0,1.1,0)).lerp(to,k)+Vector3(0,sin(k*PI)*0.35,0),0.0,1.0,0.35)

func night_on() -> bool: return not saved_env.is_empty()

func update_zombie(delta: float) -> void:
	if zombie == null or not zombie.visible: return
	var moving := false
	if zstate == "entering":
		zclock -= delta
		zlook = 25.0*sin(zclock*7.0)*(1.0 if fmod(zclock,0.6) < 0.3 else 0.0)
		if zclock <= 0.0:
			if grid == null: build_grid()
			brain = Stalker.new()
			brain.setup(self,zombie,0,"doze")
			brain.known = Vector2(9.9,6.6)
			brain.go("investigate")   # it heard the door; it knows someone is home
			zstate = "investigate"
			voice(brain,"wake")
	elif brain != null and phase == "pack":
		brain.update(delta)
		zstate = brain.state
		zlook = brain.look
		zreach = brain.reach
		zlunge = brain.lunge
		moving = brain.speed > 0.05
	animate_zombie(delta,moving)

var immortal := false   # review scripts only

func die() -> void:
	if phase != "pack" or immortal: return
	phase = "dead"
	held.clear()
	title_label.text = ""
	prompt_label.text = ""
	warn_label.text = ""
	fade.color = Color(0.35,0.0,0.0,0.0)
	if h.sound != null: h.sound.sting(1.0)
	var big := make_label("IT GOT YOU",64,Color("e23b30"))
	big.position = Vector2(240,280)
	big.size = Vector2(800,90)
	var small := make_label("Starting over...",22,Color("e8d8c0"))
	small.position = Vector2(240,370)
	small.size = Vector2(800,40)
	if zgroan != null:
		zgroan.pitch_scale = 0.7
		zgroan.volume_db = 4.0
		zgroan.play()
	# Snap the view to its face before everything goes red.
	var face := zombie.global_position + Vector3(0,1.4,0)
	if zparts.has("body"):
		face = zparts.body.eye()
		zparts.body.lunge()
	var look := camera.global_transform.looking_at(face,Vector3.UP)
	var t := create_tween()
	t.tween_property(camera,"global_transform",look,0.18)
	t.tween_property(camera,"rotation_degrees:z",-16.0,0.5)
	t.parallel().tween_property(fade,"color:a",0.75,0.5)
	t.tween_interval(2.0)
	t.tween_property(fade,"color",Color(0,0,0,1),0.6)
	t.tween_callback(restart)

func restart() -> void:
	set_night(false)
	if get_tree().current_scene == h:
		get_tree().reload_current_scene()

# ---------------------------------------------------------------- items

func art_for(key: String) -> Texture2D:
	if h.stage != null and h.stage.art.has(key) and h.stage.art[key] != null: return h.stage.art[key]
	var path := "res://art/%s.png" % key
	if ResourceLoader.exists(path): return load(path) as Texture2D
	return preload("res://art_fallback.gd").make(key)

func decor_height(label: String) -> float:
	for entry in h.stage.DECOR:
		if entry[0] == label: return entry[3]
	return 0.15

# v48 (Agge): things lie more at random each run, but still roughly where
# they belong. An item can move to another spot in its own room, or now and
# then to a room next door (the pot might be on the garage shelf).
const ROOMS := {
	"kitchen":["counter_south","counter_mid","kitchen_table","plate_shelf","plate_shelf_top","pantry_top","fridge_top"],
	"hall":["hall_chest","hall_bench","hall_shoes"],
	"living":["coffee_table","sofa","tv_unit","bookshelf_mid","bookshelf_top"],
	"bath":["mirror_cabinet","sink_edge","tub_rim","cistern","basket"],
	"bedroom":["bed","nightstand_w","nightstand_e","wardrobe_top","drawers"],
	"utility":["ushelf_1","ushelf_2","ushelf_3","ushelf_4","washer"],
	"garage":["gshelf_1","gshelf_2","gshelf_3","workbench","bench_shelf","drum"],
	"yard":["pallet","bin","crate","garden_table"],
}
const NEXT_DOOR := {"kitchen":["utility","garage","hall"],"hall":["living","kitchen"],"living":["hall","bedroom"],
	"bath":["bedroom","utility"],"bedroom":["bath","living"],"utility":["kitchen","garage"],
	"garage":["utility","yard"],"yard":["garage"]}
const STAY_PUT := ["Cat","Dog","Tool roll","Gravity filter","Water bladder"]
const SCATTER := 0.55
const NEIGHBOUR := 0.25
const GAP := 0.24
var place_rng := RandomNumberGenerator.new()
var queued: Array = []
var taken: Array = []
var collecting := false

func room_of(surface_name: String) -> String:
	for room in ROOMS:
		if surface_name in ROOMS[room]: return room
	return ""

func spot(surface_name: String, u: float, v: float) -> Vector3:
	var s: Array = surfaces[surface_name]
	return s[0]+Vector3(u*s[1],0,v*s[2])

func is_free(foot: Vector3) -> bool:
	for t in taken:
		if absf(t.y-foot.y) < 0.3 and Vector2(t.x-foot.x,t.z-foot.z).length() < GAP: return false
	return true

# Put an item on a named surface at fractions u, v (-0.5..0.5) of its size.
func put(label: String, surface_name: String, u: float = 0.0, v: float = 0.0) -> void:
	if not surfaces.has(surface_name): return
	if label in preload("res://gear.gd").REMOVED: return
	if collecting:
		queued.append([label,surface_name,u,v])
		return
	add_pickup(label,spot(surface_name,u,v))

func place_queued() -> void:
	collecting = false
	place_rng.randomize()
	var moving := []
	for q in queued:
		var room := room_of(q[1])
		if q[0] in STAY_PUT or room == "" or place_rng.randf() > SCATTER:
			taken.append(spot(q[1],q[2],q[3]))
			q.append(true)
		else:
			moving.append(q)
			q.append(false)
	for q in queued:
		if q[4]:
			add_pickup(q[0],spot(q[1],q[2],q[3]))
			continue
		var foot = scatter_spot(q[1])
		if foot == null: foot = spot(q[1],q[2],q[3])
		taken.append(foot)
		add_pickup(q[0],foot)
	queued.clear()

func scatter_spot(home: String):
	var room := room_of(home)
	if place_rng.randf() < NEIGHBOUR:
		var near: Array = NEXT_DOOR.get(room,[])
		if not near.is_empty(): room = near[place_rng.randi() % near.size()]
	var options: Array = ROOMS[room].filter(func(n): return surfaces.has(n))
	for attempt in 12:
		var name_value: String = options[place_rng.randi() % options.size()]
		var foot := spot(name_value,place_rng.randf_range(-0.38,0.38),place_rng.randf_range(-0.38,0.38))
		if is_free(foot): return foot
	return null

func build_items() -> void:
	collecting = true
	# Few, basic things, each where you would look for it.
	# Kitchen: food and water.
	put("Canned food","counter_south",0.05,-0.3); put("Canned food","counter_south",-0.05,0.05)
	put("Peaches","plate_shelf",-0.2); put("Sardines","kitchen_table",-0.15,-0.25)
	put("Matches","counter_mid",0.0,0.25)
	# v51: empty bottles to carry water in.
	put("Empty bottle","counter_south",0.2,0.4); put("Empty bottle","ushelf_2",0,0.6); put("Empty bottle","bin",0.2,0.1)
	# The pot is usually on the stove, but sometimes it was put away.
	var pot_spots := [Vector3(11.55,0.955,3.3),Vector3(11.55,0.955,3.3),Vector3(11.55,0.955,3.3),Vector3(14.1,0.77,6.65),Vector3(7.88,0.72,6.4),Vector3(9.5,0.785,2.9)]
	var pot_at: Vector3 = pot_spots[randi() % pot_spots.size()]
	add_pickup("Pot",pot_at)
	taken.append(pot_at)
	add_pickup("Water can",Vector3(8.0,0,0.5))
	# Hall: the flashlight by the door.
	put("Flashlight","hall_chest",0,0.0)
	# Living room: radio, batteries, a blanket and the dog.
	put("Radio","coffee_table",0.0,0.25); put("Batteries","coffee_table",-0.1,-0.25)
	put("Emergency blanket","sofa",0,0.3)
	add_pickup("Dog",Vector3(2.6,0,3.9))
	# Bathroom: medicine and bandages.
	put("Medicine","mirror_cabinet",0,0.0); put("Bandages","sink_edge",0,0.2)
	# Bedroom: the cat on the bed.
	put("Cat","bed",0.1,0.2)
	# Utility room: bucket, dog food, tape, a second water can, more food.
	add_pickup("Bucket",Vector3(8.6,0,5.6))
	add_pickup("Water can",Vector3(11.0,0,5.6))
	put("Dog food","ushelf_1",0,-0.25); put("Canned food","ushelf_2",0,0.25)
	put("Tape","ushelf_3",0,-0.1)
	# Outside, worth the risk: pallet behind the garage, the bin, the shed.
	put("Batteries","pallet",-0.2,0); put("Sardines","pallet",0.25,0.1)
	put("Field ration","bin",0,0)
	put("Canned food","crate",0,0); add_pickup("Water can",Vector3(1.3,0,9.7))
	# A few more useful things.
	put("Jam","pantry_top",0,0.2); put("Water bottle","hall_bench",0,0.3)
	put("First aid pouch","tub_rim",0,-0.2); put("Medkit","cistern",0,-0.25); put("Antiseptic","cistern",0,0.1)
	put("Matches","nightstand_w",0,0); put("Emergency blanket","wardrobe_top",0,-0.2)
	put("Batteries","gshelf_2",-0.2); put("Tape","gshelf_1",0.3)
	put("Peaches","garden_table",-0.2,0); put("Water bottle","garden_table",0.25,0.1)
	# Garage: the tool roll.
	# v31: tools that each have a real use in the camper (see gear.gd).
	put("Cassette player","tv_unit",0,0.1); put("Binoculars","bookshelf_mid",-0.3); put("Notebook","bookshelf_mid",0.25)
	put("Whistle","hall_chest",0,-0.35); put("Compass","hall_chest",0,0.35); put("Headlamp","hall_bench",0,-0.3)
	put("Wool socks","hall_shoes",0,0.25)
	put("Enamel bowl","plate_shelf",0.25); put("Water tablets","plate_shelf_top",-0.1); put("Storm lighter","counter_mid",0,-0.25)
	put("Enamel mug","kitchen_table",0.2,0.25); put("Cutting board","counter_south",0,0.38)
	put("Soap","sink_edge",0,-0.25); put("Sewing kit","basket",0,0); put("Rehydration salts","mirror_cabinet",0,0.35); put("Closure strips","mirror_cabinet",0,-0.35)
	put("Pocket watch","nightstand_e",0,0); put("Lightsticks","drawers",0,-0.25)
	put("Rope","ushelf_4",0,0.1); put("Paracord","ushelf_2",0,-0.3); put("Water filter","ushelf_3",0,0.3)
	put("Gravity filter","washer",-0.3,0); put("Water bladder","washer",0.3,0)
	put("Crowbar","workbench",0,-0.05); put("Hatchet","gshelf_2",-0.3)
	put("Hand saw","workbench",0,0.35); put("Pocketknife","workbench",0,-0.42); put("Fire steel","drum",0,0)
	put("Flare","gshelf_2",0.3); put("Jumper cables","gshelf_3",-0.3); put("Walkie-talkie","gshelf_3",0.3)
	put("Patch kit","bench_shelf",0,0.3); put("Pressure gauge","gshelf_1",-0.3); put("Snare","tires",0,0)
	put("Solar charger","gshelf_1",0.3); put("Disposable camera","tv_unit",0,-0.25); put("Splint","ushelf_1",0,0.25)
	put("Tourniquet","cistern",0,-0.25); put("Water test strips","plate_shelf_top",0.3); put("Tinder","bench_shelf",0,-0.3)
	put("Inhaler","drawers",0,0.25)
	# v35: the fishing rod leans in the garage corner by the tyres.
	add_pickup("Fishing rod",Vector3(12.45,0,5.4))
	place_queued()

var glint_texture: Texture2D

# A small twinkle above every item so you can tell what can be taken.
func add_glint(area: Area3D, height: float) -> void:
	if glint_texture == null:
		var img := Image.create(9,9,false,Image.FORMAT_RGBA8)
		for i in 9:
			var a := 1.0 - absf(i-4)/5.0
			img.set_pixel(i,4,Color(1,0.93,0.62,a))
			img.set_pixel(4,i,Color(1,0.93,0.62,a))
		img.set_pixel(4,4,Color(1,1,0.9,1))
		for d in [Vector2i(3,3),Vector2i(5,5),Vector2i(3,5),Vector2i(5,3)]: img.set_pixelv(d,Color(1,0.9,0.55,0.55))
		glint_texture = ImageTexture.create_from_image(img)
	var g := Sprite3D.new()
	g.texture = glint_texture
	g.pixel_size = 0.011
	g.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	g.shaded = false
	g.transparent = true
	g.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	g.position = Vector3(0,height+0.09,0)
	g.name = "Glint"
	area.add_child(g)
	area.set_meta("glint",g)
	area.set_meta("phase",rng.randf()*TAU)

# How much lamp light reaches an item, from 0.55 (dark room) to 0.94.
func measure_light(area: Area3D) -> void:
	var total := 0.0
	var best: Light3D = null
	var best_c := 0.0
	var all: Array = []
	for e in scare.lights: all.append([e[0],e[1]])
	if scare.tv != null: all.append([scare.tv,0.8])
	var best_base := 1.0
	for pair in all:
		var o: OmniLight3D = pair[0]
		if not is_instance_valid(o): continue
		var d := o.global_position.distance_to(area.global_position+Vector3(0,0.2,0))
		var c: float = pair[1]*pow(clampf(1.0-d/o.omni_range,0.0,1.0),1.4)
		# Walls between the bulb and the item block it.
		if c > 0.0:
			var q := PhysicsRayQueryParameters3D.create(o.global_position,area.global_position+Vector3(0,0.15,0),2)
			if not root.get_world_3d().direct_space_state.intersect_ray(q).is_empty(): c *= 0.15
		total += c
		if c > best_c:
			best_c = c
			best = o
			best_base = pair[1]
	area.set_meta("lit",clampf(0.55+total*1.0,0.55,0.94))
	if best != null:
		area.set_meta("lamp",best)
		area.set_meta("lamp_e",best_base)

func pulse_items() -> void:
	var t := Time.get_ticks_msec()*0.001
	for area in pickups:
		if not is_instance_valid(area): continue
		var p: float = area.get_meta("phase",0.0)
		var w := 0.5+0.5*sin(t*3.2+p)
		if area.has_meta("glint"):
			var g: Sprite3D = area.get_meta("glint")
			g.modulate.a = 0.22+0.5*w
			var sc := 0.75+0.45*w
			g.scale = Vector3(sc,sc,sc)
			g.visible = area != focus
		if area != focus:
			var sprite: Sprite3D = area.get_meta("sprite")
			# v40b: items follow the room's light, so they stop glowing in the
			# dark. Dark rooms leave them dim and a little blue; a flickering
			# or dead bulb takes them with it. Only a faint pulse remains.
			if not area.has_meta("lit"): measure_light(area)
			var lit: float = area.get_meta("lit")
			var lamp = area.get_meta("lamp") if area.has_meta("lamp") else null
			if lamp != null and is_instance_valid(lamp):
				var base_e: float = area.get_meta("lamp_e",1.0)
				var ratio := clampf((lamp as Light3D).light_energy/maxf(base_e,0.01),0.0,1.2)
				lit *= 0.72+0.28*ratio
			var lift := clampf(lit*(0.94+0.08*w),0.38,1.0)
			var tint := Color(0.78,0.84,1.0).lerp(Color(1.0,0.97,0.9),clampf((lit-0.55)/0.35,0.0,1.0))
			sprite.modulate = Color(lift*tint.r,lift*tint.g,lift*tint.b)

func item_info(label: String) -> Array:
	# Returns [texture key, slots, height].
	if SUPPLIES.has(label): return [SUPPLIES[label][0],SUPPLIES[label][3],SUPPLIES[label][4]]
	if BELONGINGS.has(label): return [label,BELONGINGS[label][0],BELONGINGS[label][1]]
	return [label,1,decor_height(label)]

# A living figure in the place of a painted one. It takes the sprite's tint.
func stand_in(area: Area3D, s: Sprite3D, one: Node3D) -> void:
	if one == null: return
	s.visible = false
	area.add_child(one)
	one.rotation.y = rng.randf()*TAU
	area.set_meta("figure",one)
	if one.has_method("settle"): one.settle("Sit" if one.kind == "dog" else "Lie")

# They look at you when you come near; the dog stands up.
func animate_figures(delta: float) -> void:
	for area in pickups+([survivor] if survivor != null and is_instance_valid(survivor) else []):
		if not is_instance_valid(area) or not area.has_meta("figure"): continue
		var one: Node3D = area.get_meta("figure")
		if not is_instance_valid(one) or not area.visible: continue
		one.shade(area.get_meta("sprite").modulate)
		var gap: float = area.global_position.distance_to(body.global_position)
		var moved: float = area.get_meta("was",area.global_position).distance_to(area.global_position)/maxf(delta,0.001)
		var way: Vector3 = area.global_position-area.get_meta("was",area.global_position)
		area.set_meta("was",area.global_position)
		if moved > 0.1:
			one.rotation.y = lerp_angle(one.rotation.y,atan2(way.x,way.z),minf(1.0,delta*8.0))
			if one.has_method("drive"): one.drive(moved)
			continue
		if one.has_method("drive"): one.drive(0.0)
		var near := gap < 4.5
		if near == bool(area.get_meta("near",false)): continue
		area.set_meta("near",near)
		if one.has_method("settle"):
			if near:
				one.watch(camera.global_position)
				one.rise("Idle") if one.kind == "dog" else one.settle("Sit")
			else:
				one.look_away()
				one.settle("Sit" if one.kind == "dog" else "Lie")
		else: one.watch(camera.global_position if near else Vector3.INF,0.8)

func add_pickup(label: String, foot: Vector3) -> void:
	var info := item_info(label)
	var texture := art_for(info[0])
	if texture == null:
		push_warning("House item without art: " + label)
		return
	# v47: the size is the item's longest side, so long flat things (a saw, a
	# flare) don't grow sideways. Real sizes win where we know them.
	var height: float = info[2]
	if h.stage != null and h.stage.REAL_SIZE.has(label) and not SUPPLIES.has(label) and not BELONGINGS.has(label):
		var size: float = float(h.stage.REAL_SIZE[label])*1.15
		if size < 0.2: size = minf(maxf(size*GROW,MIN_SHOWN),0.22)
		var aspect := float(texture.get_height())/texture.get_width()
		height = size if aspect >= 1.0 else size*aspect
	elif height < 0.22: height = minf(maxf(height*GROW,MIN_SHOWN),0.24)
	var area := Area3D.new()
	area.collision_layer = 8
	area.collision_mask = 0
	area.position = foot
	area.set_meta("label",label)
	area.set_meta("slots",info[1])
	area.set_meta("texture",texture)
	root.add_child(area)
	var s := sprite_at(texture,Vector3.ZERO,height,area)
	# Items are lit on their own so they stand out from the room, even in shadow.
	s.shaded = false
	s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var width := height*float(texture.get_width())/texture.get_height()
	s.name = "Sprite"
	area.set_meta("sprite",s)
	# v89: the dog and the cat are figures; the sprite only carries the light.
	if label in ["Dog","Cat"]: stand_in(area,s,preload("res://creatures.gd").make(label.to_lower(),1.0))
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(maxf(width,0.2),maxf(height,0.2),maxf(width,0.2))
	shape.shape = box
	shape.position = Vector3(0,maxf(height,0.2)*0.5,0)
	area.add_child(shape)
	# A soft contact shadow so it sits on the surface.
	var shadow := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(width*0.9,minf(width*0.5,0.12))
	shadow.mesh = q
	shadow.rotation_degrees.x = -90
	shadow.position = Vector3(0,0.004,0)
	var sm := StandardMaterial3D.new()
	sm.albedo_color = Color(0,0,0,0.3)
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	shadow.material_override = sm
	area.add_child(shadow)
	add_glint(area,height)
	pickups.append(area)

# ---------------------------------------------------------------- player

func build_player() -> void:
	body = CharacterBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 2
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.26
	capsule.height = 1.6
	shape.shape = capsule
	shape.position = Vector3(0,0.8,0)
	body.add_child(shape)
	body.position = Vector3(6.0,0.02,1.2)
	root.add_child(body)

func make_label(text_value: String, size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text_value
	l.add_theme_font_override("font",font)
	l.add_theme_font_size_override("font_size",size)
	l.add_theme_color_override("font_color",color)
	l.add_theme_color_override("font_shadow_color",Color(0,0,0,0.85))
	l.add_theme_constant_override("shadow_offset_x",2)
	l.add_theme_constant_override("shadow_offset_y",2)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(l)
	return l

func build_overlay() -> void:
	layer = CanvasLayer.new()
	layer.layer = 5
	layer.visible = false
	h.add_child(layer)
	# v40: dark corners close in around the view.
	var g := Gradient.new()
	g.set_color(0,Color(0,0,0,0))
	g.set_color(1,Color(0.01,0.0,0.02,0.82))
	g.add_point(0.55,Color(0,0,0,0.0))
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5,0.5)
	gt.fill_to = Vector2(1.08,0.5)
	gt.width = 256
	gt.height = 144
	var vig := TextureRect.new()
	vig.texture = gt
	vig.stretch_mode = TextureRect.STRETCH_SCALE
	vig.size = Vector2(1280,720)
	vig.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(vig)
	timer_label = make_label("",34,Color("f2e6c4"))
	timer_label.position = Vector2(540,16)
	timer_label.size = Vector2(200,44)
	title_label = make_label("",24,Color("f2e6c4"))
	title_label.position = Vector2(140,66)
	title_label.size = Vector2(1000,40)
	prompt_label = make_label("",20,Color("ffe08a"))
	prompt_label.position = Vector2(240,540)
	prompt_label.size = Vector2(800,30)
	stowed_label = make_label("",18,Color("e8dcc0"))
	stowed_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	stowed_label.position = Vector2(950,660)
	stowed_label.size = Vector2(300,30)
	warn_label = make_label("",36,Color("ff4b3e"))
	warn_label.position = Vector2(340,392)
	warn_label.size = Vector2(600,36)
	warn_label.modulate.a = 0.0
	help_label = make_label(help_words(),14,Color(0.9,0.86,0.75,0.75))
	help_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	help_label.position = Vector2(24,676)
	help_label.size = Vector2(600,24)
	# Three hand slots at the bottom.
	for i in HANDS:
		var panel := Panel.new()
		var style := StyleBoxFlat.new()
		style.bg_color = Color(0.08,0.07,0.06,0.72)
		style.border_color = Color("cdb98a")
		style.set_border_width_all(2)
		panel.add_theme_stylebox_override("panel",style)
		panel.position = Vector2(553+i*60,592)
		panel.size = Vector2(54,54)
		panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
		layer.add_child(panel)
		var icon := TextureRect.new()
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		icon.position = Vector2(5,5)
		icon.size = Vector2(44,44)
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		panel.add_child(icon)
		slot_panels.append(panel)
		slot_icons.append(icon)
	var dot := ColorRect.new()
	dot.color = Color(1,0.95,0.8,0.8)
	dot.size = Vector2(4,4)
	dot.position = Vector2(638,358)
	dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(dot)
	fade = ColorRect.new()
	fade.color = Color(0,0,0,0)
	fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(fade)

# ---------------------------------------------------------------- flow

var film
var cuts := false
# v0.92 (Agge): you come home from the campsite the evening before. A few
# things fell out on the gravel: pick them up and load them, the way it works
# in the house later. Then the key, the hall, the sofa and the television.
static var arriving := false
const FALLEN := [["Canned food",Vector3(7.3,0,-5.6)],["Matches",Vector3(4.3,0,-4.6)],["Water bottle",Vector3(7.7,0,-4.0)]]
const YARD := Rect2(2.0,-8.3,8.6,7.6)
var front_leaf: Array = []
var shut_door: Node3D

var shot_time := 0.0
var return_view: Transform3D

func begin() -> void:
	h.intro_active = true
	camera = h.camera
	saved_transform = camera.transform
	saved_fov = camera.fov
	camera.fov = 72
	camera.cull_mask = 0xFFFFF
	for child in h.get_children():
		if child is CanvasItem and child.visible and not child is SubViewportContainer:
			child.visible = false
			hidden_ui.append(child)
	layer.visible = true
	set_night(true)
	# The camper starts empty: what you carry out is what you have.
	h.food = 0
	h.water = 0
	h.tape = 0
	h.bandages = 0
	h.batteries = 0
	h.dog_food = 0
	h.blankets = 0
	h.flashlight_uses = 0
	h.survival.medicine = 0
	h.survival.matches = 0
	look_yaw = 180.0
	look_pitch = -4.0
	cuts = "--skip-intro" not in OS.get_cmdline_user_args() or "--test-film" in OS.get_cmdline_user_args()
	if cuts and arriving: start_gravel()
	elif cuts: start_film()
	else: start_clock()
	arriving = false

func start_film() -> void:
	phase = "broadcast"
	film = preload("res://bulletin.gd").new()
	film.start(self)

func start_gravel() -> void:
	phase = "gravel"
	for leaf in front_leaf: leaf.hide()
	# The dog and the cat were with you; they come in when you do.
	for a in pickups:
		if a.get_meta("label","") in ["Dog","Cat"]: a.hide()
	shut_door = Node3D.new()
	shut_door.position = Vector3(5.46,0,0.0)
	root.add_child(shut_door)
	bx(Vector3(0.54,1.1,0),Vector3(1.08,2.2,0.05),mats.outside_c,shut_door)
	for side in [-0.03,0.03]:
		bx(Vector3(0.54,1.62,side),Vector3(0.6,0.5,0.02),mats.glass,shut_door)
		bx(Vector3(0.95,1.0,side*1.5),Vector3(0.14,0.05,0.05),mats.metal,shut_door)
	for one in FALLEN:
		add_pickup(one[0],one[1])
		# The lamp in the camper door reaches them, just.
		var spill := OmniLight3D.new()
		spill.light_color = Color("ffd9a0")
		spill.light_energy = 0.9
		spill.omni_range = 1.3
		spill.position = Vector3(0,0.7,0)
		pickups.back().add_child(spill)
	body.position = Vector3(7.2,0.02,-7.4)
	look_yaw = 150.0
	look_pitch = -14.0
	fade.color.a = 1.0
	title_label.text = "Home. The back locker came open on the last bend."
	h.sound.play_fx("engine",-16.0,0.7)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	create_tween().tween_property(fade,"color:a",0.0,1.4)
	get_tree().create_timer(4.0).timeout.connect(func():
		if phase == "gravel" and stowed.is_empty() and held.is_empty(): title_label.text = "Pick your things up off the gravel.")

# How many of the fallen things are not in the camper yet.
func on_gravel() -> int:
	var n := 0
	for one in FALLEN:
		if not one[0] in stowed: n += 1
	return n

func at_front_door() -> bool:
	return phase == "gravel" and body.position.z > -2.4 and absf(body.position.x-6.0) < 1.3

# The key, the hall, the living room, the sofa. Nobody's hands in the picture.
func walk_in() -> void:
	phase = "walkin"
	focus = null
	for control in layer.get_children():
		if control is CanvasItem and control != fade: control.hide()
	zone_material.albedo_color.a = 0.0
	var base := root.global_position
	var look_from := func(from: Vector3, to: Vector3) -> Transform3D:
		return Transform3D(Basis(),base+from).looking_at(base+to,Vector3.UP)
	var go := func(from: Vector3, to: Vector3, time: float) -> void:
		var t := create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		t.tween_property(camera,"global_transform",look_from.call(from,to),time)
		t.tween_property(camera,"fov",62.0,time)
		await t.finished
	var step := func(n: int) -> void:
		for i in n: get_tree().create_timer(i*0.46).timeout.connect(func(): h.sound.yours("step",-13.0,randf_range(0.9,1.05)))
	step.call(2)
	await go.call(Vector3(6.05,1.62,-0.95),Vector3(6.4,1.02,0.0),0.9)
	h.sound.yours("lock",-5.0)
	await get_tree().create_timer(0.9).timeout
	h.sound.yours("creak",-9.0)
	var swing := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	swing.tween_property(shut_door,"rotation_degrees:y",-94.0,1.1)
	await go.call(Vector3(6.05,1.66,-0.85),Vector3(6.0,1.5,3.0),0.8)
	step.call(5)
	await go.call(Vector3(6.0,1.66,1.5),Vector3(5.4,1.5,3.2),1.4)
	await go.call(Vector3(5.3,1.66,2.1),Vector3(2.0,1.3,2.3),0.9)
	for leaf in front_leaf: leaf.show()
	shut_door.hide()
	h.sound.yours("door",-16.0,0.8)
	step.call(5)
	await go.call(Vector3(3.3,1.64,1.75),Vector3(0.9,1.0,1.9),1.2)
	await go.call(Vector3(1.25,1.60,1.40),Vector3(1.0,0.8,3.2),1.1)
	h.sound.yours("thump",-18.0,0.8)
	await go.call(Vector3(0.75,1.14,2.48),Vector3(3.4,0.59,3.26),0.9)
	await get_tree().create_timer(0.5).timeout
	h.sound.yours("shutter",-13.0,0.8)
	body.position = Vector3(6.0,0.02,1.2)
	look_yaw = 180.0
	look_pitch = -4.0
	title_label.text = ""
	for control in layer.get_children():
		if control is CanvasItem: control.show()
	start_film()

func start_clock():
	for a in pickups:
		if is_instance_valid(a) and a.get_meta("label","") in ["Dog","Cat"]: a.show()
	layer.visible = true
	camera.fov = 72.0
	camera.global_position = body.global_position+Vector3.UP*EYE
	camera.rotation_degrees = Vector3(look_pitch,look_yaw,0)
	phase = "look"
	clock = LOOK_TIME
	title_label.text = "Look around. Soon you'll have to move fast."
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	update_hud()

# Night outside while you pack; the camper scene gets its own light back after.
func set_night(on: bool) -> void:
	var e: Environment = h.env.environment
	if on:
		saved_env = {"amb":e.ambient_light_color,"amb_e":e.ambient_light_energy,"fog":e.fog_light_color,"fog_d":e.fog_density,"bg":e.background_color,"sun":h.sun.visible}
		e.ambient_light_color = Color("3a4660")
		e.ambient_light_energy = 0.16
		e.fog_light_color = Color("0c1018")
		e.fog_density = 0.05
		e.background_color = Color("0d1320")
		h.sun.visible = false
		if h.stage != null: h.stage.set_sky(true)
	elif not saved_env.is_empty():
		e.ambient_light_color = saved_env.amb
		e.ambient_light_energy = saved_env.amb_e
		e.fog_light_color = saved_env.fog
		e.fog_density = saved_env.fog_d
		e.background_color = saved_env.bg
		h.sun.visible = saved_env.sun
		if h.stage != null: h.stage.set_sky(false)

func _process(delta: float) -> void:
	if phase=="broadcast": return
	if phase=="breach":
		shot_time += delta
		camera.fov = lerpf(65,49,smoothstep(0,1.5,shot_time))
		if shot_time>=1.55:
			camera.global_transform = return_view
			camera.fov = 72
			layer.visible = true
			phase = "pack"
			clock = PACK_TIME
			release_zombie()
			get_tree().create_timer(3.5).timeout.connect(clear_title.bind("The back door"))
		return
	if phase=="leaving" and cuts: return
	if phase=="walkin": return
	if phase=="gravel":
		move(delta)
		body.position.x = clampf(body.position.x,YARD.position.x,YARD.end.x)
		body.position.z = clampf(body.position.z,YARD.position.y,YARD.end.y)
		animate_figures(delta)
		update_focus()
		pulse_items()
		update_hud()
		zone_material.albedo_color.a = (0.30+0.18*sin(Time.get_ticks_msec()*0.005)) if not held.is_empty() else 0.06
		return
	if phase == "off" or phase == "done" or phase == "dead": return
	if phase in ["look","pack"]:
		clock -= delta
		if phase == "look" and clock <= 0.0:
			phase = "pack"
			clock = PACK_TIME
			title_label.text = "The back door! Grab what you can and get to the camper."
			open_back_door()
			if cuts:
				phase = "breach"
				shot_time = 0.0
				return_view = camera.global_transform
				layer.visible = false
				camera.global_position = root.global_position+Vector3(11.0,1.48,7.44)
				camera.look_at(root.global_position+Vector3(11.2,1.24,9.0))
				h.sound.play_fx("slam",-8)
				return
			release_zombie()
			get_tree().create_timer(3.5).timeout.connect(clear_title.bind("The back door"))
		elif phase == "pack" and clock <= 0.0:
			finish(false)
			return
	move(delta)
	move_dog(delta)
	animate_figures(delta)
	move_survivor(delta)
	update_zombie(delta)
	scare.update(delta,phase,clock)
	update_focus()
	pulse_items()
	update_hud()
	zone_material.albedo_color.a = 0.30+0.18*sin(Time.get_ticks_msec()*0.005)

func move(delta: float) -> void:
	if phase == "leaving": return
	var input := Vector2.ZERO
	var keys = preload("res://keys.gd")
	if keys.down("forward") or Input.is_key_pressed(KEY_UP): input.y -= 1
	if keys.down("back") or Input.is_key_pressed(KEY_DOWN): input.y += 1
	if keys.down("left") or Input.is_key_pressed(KEY_LEFT): input.x -= 1
	if keys.down("right") or Input.is_key_pressed(KEY_RIGHT): input.x += 1
	if in_hiding(): return
	sneaking = keys.down("sneak")
	var speed := 1.9 if sneaking else (RUN if keys.down("run") else WALK)
	if slots_used() >= HANDS: speed *= 0.85
	var dir := Basis(Vector3.UP,deg_to_rad(look_yaw)) * Vector3(input.x,0,input.y)
	if dir.length() > 0.01: dir = dir.normalized()
	body.velocity = Vector3(dir.x*speed,0,dir.z*speed)
	body.move_and_slide()
	if dir.length() > 0.01: bob += delta*speed*2.6
	eye_now = move_toward(eye_now,EYE-(0.42 if sneaking else 0.0),delta*2.2)
	if phase in ["pack","raid"]: footsteps(Vector2(body.velocity.x,body.velocity.z).length(),delta)
	camera.global_position = body.global_position+Vector3(0,eye_now+sin(bob)*0.022,0)
	camera.rotation_degrees = Vector3(look_pitch,look_yaw,0)

# ---------------------------------------------------------------- survivor
# v44: like the crewmate in DSWTF, someone is hiding in the garage. Ask them
# to come and they follow you (no hands needed) to the camper, where they
# become your first passenger. If the zombie reaches them, they're gone.
var survivor: Area3D
var survivor_state := "hiding"
var survivor_person := {}
var survivor_called := false

func build_survivor() -> void:
	if h.survival == null: return
	var index := rng.randi_range(0,h.survival.ROSTER.size()-1)
	while not h.survival.roster_ok(index): index = rng.randi_range(0,h.survival.ROSTER.size()-1)
	survivor_person = h.survival.person(index)
	survivor_person.bitten = rng.randf() < 0.2
	survivor_person.trust = 45
	var tex: Texture2D = h.survival.visitor_texture(survivor_person)
	if tex == null: return
	survivor = Area3D.new()
	survivor.collision_layer = 8
	survivor.collision_mask = 0
	survivor.position = Vector3(16.1,0,5.9)
	survivor.set_meta("label","Survivor")
	survivor.set_meta("slots",0)
	survivor.set_meta("texture",tex)
	root.add_child(survivor)
	var s := sprite_at(tex,Vector3.ZERO,1.68,survivor)
	s.shaded = false
	s.name = "Sprite"
	survivor.set_meta("sprite",s)
	var alive: Node3D = preload("res://person.gd").from(survivor_person,0.82)
	if alive != null:
		stand_in(survivor,s,alive)
		alive.pose = "cross"
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(0.6,1.7,0.6)
	shape.shape = box
	shape.position = Vector3(0,0.85,0)
	survivor.add_child(shape)
	pickups.append(survivor)

func call_survivor() -> void:
	survivor_state = "following"
	pickups.erase(survivor)
	focus = null
	title_label.text = "%s: \"Okay. Okay. I'm right behind you.\"" % survivor_person.name
	get_tree().create_timer(2.5).timeout.connect(clear_title.bind(survivor_person.name))

func move_survivor(delta: float) -> void:
	if survivor == null or not is_instance_valid(survivor): return
	if survivor_state == "hiding":
		if not survivor_called and body.position.distance_to(survivor.position) < 4.5:
			survivor_called = true
			title_label.text = "A whisper from the corner: \"Is someone there? Please. Take me with you.\""
			get_tree().create_timer(3.0).timeout.connect(clear_title.bind("A whisper"))
		return
	if survivor_state != "following": return
	var target := body.position+Basis(Vector3.UP,deg_to_rad(look_yaw)).z*1.3
	target.y = 0
	var d := survivor.position.distance_to(target)
	if d > 0.3: survivor.position = survivor.position.move_toward(target,minf(d*2.2,RUN*1.02)*delta)
	if zombie != null and zombie.visible and phase == "pack" and zombie.position.distance_to(survivor.position) < 0.75:
		survivor_state = "taken"
		survivor.visible = false
		if h.sound != null: h.sound.sting(-2.0)
		title_label.text = "Behind you, %s screams. Then nothing." % survivor_person.name
		get_tree().create_timer(3.0).timeout.connect(clear_title.bind("Behind you"))
		return
	if in_zone_point(survivor.position) and in_zone():
		survivor_state = "loaded"
		survivor.visible = false
		stowed.append("Survivor")
		title_label.text = "%s climbs into the passenger seat." % survivor_person.name
		get_tree().create_timer(2.0).timeout.connect(clear_title.bind(survivor_person.name))

func move_dog(delta: float) -> void:
	if dog == null or dog_state != "following": return
	var target := body.position+Basis(Vector3.UP,deg_to_rad(look_yaw)).z*1.1
	target.y = 0
	var d := dog.position.distance_to(target)
	if d > 0.25: dog.position = dog.position.move_toward(target,minf(d*2.0,RUN*1.05)*delta)
	if in_zone_point(dog.position) and in_zone():
		dog_state = "loaded"
		dog.visible = false
		stowed.append("Dog")
		title_label.text = "The dog jumps into the camper."
		get_tree().create_timer(2.0).timeout.connect(clear_title.bind("The dog"))

func update_focus() -> void:
	var from := camera.global_position
	var to := from + (-camera.global_transform.basis.z)*2.8
	var query := PhysicsRayQueryParameters3D.create(from,to,2|8)
	query.collide_with_areas = true
	query.collide_with_bodies = true
	query.exclude = [body.get_rid()]
	var hit := camera.get_world_3d().direct_space_state.intersect_ray(query)
	var target: Area3D = null
	if hit and hit.collider is Area3D and hit.collider in pickups: target = hit.collider
	if target == null: target = nearest_in_view(from,hit.position if hit else to)
	if target != focus:
		if focus != null and is_instance_valid(focus): focus.get_meta("sprite").modulate = Color.WHITE
		focus = target
		if focus != null: focus.get_meta("sprite").modulate = Color(1.06,1.04,0.94)

# Forgiving aim: the closest pickup near the centre of the view, not hidden by a wall.
# v33: items low in a shelf or on top of tall furniture sit behind the board the ray
# hits first, so each candidate gets its own sight line that ignores the last 0.5 m.
func nearest_in_view(from: Vector3, _blocked_at: Vector3) -> Area3D:
	var forward := -camera.global_transform.basis.z
	var space := camera.get_world_3d().direct_space_state
	var best: Area3D = null
	var best_score := 1e9
	for area in pickups:
		if not is_instance_valid(area) or not area.visible: continue
		var sprite: Sprite3D = area.get_meta("sprite")
		var half := 0.1
		if sprite != null and sprite.texture != null: half = sprite.pixel_size*sprite.texture.get_height()*0.5
		var centre: Vector3 = area.global_position+Vector3(0,half,0)
		var to_item := centre-from
		var dist := to_item.length()
		if dist > 2.8 or dist < 0.05: continue
		var angle := rad_to_deg(forward.angle_to(to_item/dist))
		# Wider cone when the item is far above or below eye height.
		var limit := 10.0 + 6.0*clampf(absf(to_item.y)/1.2,0.0,1.0)
		if angle > limit: continue
		var query := PhysicsRayQueryParameters3D.create(from,centre,2)
		query.exclude = [body.get_rid()]
		var wall := space.intersect_ray(query)
		if wall and from.distance_to(wall.position) < dist-0.05:
			# A full-height wall always blocks; furniture only when well in front of the item.
			if is_wall(wall.collider) or from.distance_to(wall.position) < dist-0.75: continue
		var score := angle+dist*1.5
		if score < best_score:
			best_score = score
			best = area
	return best

func is_wall(c: Object) -> bool:
	if not c is StaticBody3D or c.get_child_count() == 0: return false
	var shape = c.get_child(0)
	return shape is CollisionShape3D and shape.shape is BoxShape3D and shape.shape.size.y >= WALL_H-0.05

func in_zone_point(p: Vector3) -> bool:
	return absf(p.x-zone_center.x) < 1.4 and absf(p.z-zone_center.z) < 1.1

func in_zone() -> bool:
	return in_zone_point(body.position)

func slots_used() -> int:
	var n := 0
	for item in held: n += int(item[1])
	return n

func update_hud() -> void:
	if phase == "look":
		timer_label.text = "%d" % ceili(clock)
		timer_label.add_theme_color_override("font_color",Color("cfd8d6"))
	elif phase == "pack":
		var secs := ceili(clock)
		timer_label.text = "%d:%02d" % [secs/60,secs%60]
		timer_label.add_theme_color_override("font_color",Color("ff6a4a") if clock < 15 else Color("f2e6c4"))
	var prompt := ""
	if phase == "pack" and in_zone():
		if held.size() > 0: prompt = "[%s] Put it in the camper" % preload("res://keys.gd").name_of("use")
		else: prompt = "[%s] Drive away now" % preload("res://keys.gd").name_of("drive")
	elif phase == "gravel" and in_zone() and not held.is_empty():
		prompt = "[%s] Put it in the camper" % preload("res://keys.gd").name_of("use")
	elif at_front_door() and focus == null:
		prompt = "[%s] Unlock the front door" % preload("res://keys.gd").name_of("use") if on_gravel() == 0 and held.is_empty() else "The camper first"
	elif focus != null:
		var name_value: String = focus.get_meta("label")
		if name_value == "Survivor": prompt = survivor_person.name if phase == "look" else "[%s] \"Come with me.\"" % preload("res://keys.gd").name_of("use")
		elif phase == "look": prompt = name_value
		elif slots_used() + int(focus.get_meta("slots")) > HANDS: prompt = name_value + "  -  no space"
		else: prompt = "[%s] Take " % preload("res://keys.gd").name_of("use") + ("the " if name_value in ["Dog","Cat","Radio"] else "") + name_value.to_lower()
	if phase == "pack" and prompt == "":
		var what := house_prompt()
		if what != "": prompt = "[%s] %s" % [preload("res://keys.gd").name_of("use"),what]
	prompt_label.text = prompt
	prompt_label.add_theme_color_override("font_color",Color("ff6a5a") if prompt.ends_with("no space") else Color("ffe08a"))
	for i in HANDS:
		slot_icons[i].texture = null
		slot_icons[i].modulate = Color.WHITE
	var slot := 0
	for item in held:
		if slot >= HANDS: break
		slot_icons[slot].texture = item[2]
		for extra in range(1,int(item[1])):
			if slot+extra < HANDS:
				slot_icons[slot+extra].texture = item[2]
				slot_icons[slot+extra].modulate = Color(1,1,1,0.3)
		slot += int(item[1])
	stowed_label.text = "In the camper: %d" % stowed.size()

# Mouse look is read in _input so nothing in the UI can swallow it.
func _input(event: InputEvent) -> void:
	if phase in ["off","done","leaving","dead","broadcast","breach","walkin"]: return
	if event is InputEventMouseMotion:
		if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED: Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		var sens: float = 0.16*(h.pause_menu.sensitivity if h.pause_menu != null else 1.0)
		look_yaw -= event.relative.x*sens
		look_pitch = clampf(look_pitch-event.relative.y*sens,-75,75)
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.pressed:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		get_viewport().set_input_as_handled()
	elif event is InputEventKey and event.pressed and not event.echo:
		var keys = preload("res://keys.gd")
		if keys.is_key(event,"use"): interact()
		elif keys.is_key(event,"drop"): drop()
		elif keys.is_key(event,"drive"):
			if phase == "pack" and in_zone(): finish(true)
		elif event.keycode == KEY_ESCAPE:
			if h.pause_menu != null: h.pause_menu.open()
			else: Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		get_viewport().set_input_as_handled()

# v69 (G): a recording in sounds/ wins over the synthesised one.
func recorded_or(kind: String, synth: AudioStream) -> AudioStream:
	var real: Array = preload("res://soundscape.gd").takes(kind)
	if real.is_empty(): return synth
	# v89: a new take every time it plays.
	var mixed := AudioStreamRandomizer.new()
	mixed.playback_mode = AudioStreamRandomizer.PLAYBACK_RANDOM_NO_REPEATS
	for take in real: mixed.add_stream(-1,take)
	return mixed

func help_words() -> String:
	var k = preload("res://keys.gd")
	return "%s move   %s run   %s sneak   Mouse look   %s take / load   %s throw" % [k.move_words(),k.name_of("run"),k.name_of("sneak"),k.name_of("use"),k.name_of("drop")]

func interact() -> void:
	if phase == "look":
		title_label.text = "Not yet. Look first, then grab."
		return
	if at_front_door() and focus == null:
		if on_gravel() == 0 and held.is_empty(): walk_in()
		else: warn("YOUR THINGS ARE STILL OUT HERE")
		return
	if in_zone() and not held.is_empty():
		var names: Array = []
		for item in held:
			stowed.append(item[0])
			names.append(item[0])
		title_label.text = "Loaded: " + ", ".join(names)
		held.clear()
		if phase == "gravel": title_label.text = "That's all of it. The key is in your pocket." if on_gravel() == 0 else "In the camper. There's more on the ground."
		get_tree().create_timer(2.0).timeout.connect(clear_title.bind("Loaded"))
		return
	if phase == "pack" and house_use(): return
	if focus == null: return
	var name_value: String = focus.get_meta("label")
	if name_value == "Survivor":
		call_survivor()
		return
	var slots: int = focus.get_meta("slots")
	if slots_used() + slots > HANDS:
		warn("NO MORE SPACE" if slots_used() >= HANDS else "NOT ENOUGH SPACE  (needs %d slots)" % slots)
		return
	held.append([name_value,slots,focus.get_meta("texture")])
	if phase == "gravel": title_label.text = "You can carry three things. The marked spot by the camper takes them." if held.size() == 1 else title_label.text
	make_noise(1.2 if sneaking else 3.5)
	pickups.erase(focus)
	focus.queue_free()
	focus = null

func warn(text_value: String) -> void:
	warn_label.text = text_value
	if warn_tween != null: warn_tween.kill()
	warn_label.modulate.a = 1.0
	warn_label.scale = Vector2(1.08,1.08)
	warn_label.pivot_offset = warn_label.size*0.5
	warn_tween = create_tween()
	warn_tween.tween_property(warn_label,"scale",Vector2.ONE,0.12)
	warn_tween.tween_interval(1.1)
	warn_tween.tween_property(warn_label,"modulate:a",0.0,0.4)
	for i in HANDS:
		var style: StyleBoxFlat = slot_panels[i].get_theme_stylebox("panel")
		style.border_color = Color("ff4b3e")
	get_tree().create_timer(0.6).timeout.connect(func():
		for i in HANDS:
			var style: StyleBoxFlat = slot_panels[i].get_theme_stylebox("panel")
			style.border_color = Color("cdb98a"))

# Put the last thing you picked up back down in front of you.
func drop() -> void:
	if held.is_empty() or hidden_in != null or not phase in ["pack","gravel"]: return
	var item: Array = held.pop_back()
	if phase == "pack":
		add_pickup(item[0],toss())
		fly_in(pickups.back())
		return
	var forward := -Basis(Vector3.UP,deg_to_rad(look_yaw)).z
	var spot := body.position+forward*0.7
	spot.y = 0.0
	add_pickup(item[0],spot)

func clear_title(prefix: String) -> void:
	if phase == "pack" and title_label.text.begins_with(prefix): title_label.text = ""

func finish(early: bool) -> void:
	phase = "leaving"
	var lost: Array = []
	for item in held: lost.append(item[0])
	held.clear()
	title_label.text = "You pull the door shut and drive." if early else "Time's up. Something is moving between the trees. You drive."
	prompt_label.text = ""
	var t := create_tween()
	if cuts:
		for control in layer.get_children():
			if control is CanvasItem and control != fade: control.hide()
		camera.global_position = root.global_position+Vector3(9.8,2.4,-5.7)
		camera.look_at(root.global_position+Vector3(6,1.25,0))
		camera.fov = 55
		zone_material.albedo_color.a = 0.0
		h.sound.play_fx("engine",-12)
		t.tween_property(camera,"global_position:z",camera.global_position.z-2.6,1.75).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	else: t.tween_interval(1.4)
	t.tween_property(fade,"color:a",1.0,1.2)
	t.tween_callback(func(): hand_over(lost))
	t.tween_interval(0.4)
	t.tween_property(fade,"color:a",0.0,0.8)
	t.tween_callback(func(): layer.visible = false)

func hand_over(lost: Array) -> void:
	var totals := {}
	var owned := {}
	for label in stowed:
		owned[label] = true
		if SUPPLIES.has(label):
			var info: Array = SUPPLIES[label]
			totals[info[1]] = totals.get(info[1],0) + int(info[2])
	if owned.has("Water can"): owned["Water jug"] = true
	for id in totals: h.survival.give(id,totals[id])
	h.apply_intro(owned)
	# v57: then Cal's voicemail.
	h.survival.story.prologue.call_deferred()
	if owned.has("Survivor") and not survivor_person.is_empty():
		h.survival.passenger = survivor_person
		h.survival.set_seat()
	phase = "done"
	root.visible = false
	root.process_mode = Node.PROCESS_MODE_DISABLED
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	camera.transform = saved_transform
	camera.fov = saved_fov
	camera.cull_mask = h.CABIN_LAYER
	set_night(false)
	for child in hidden_ui: child.visible = true
	hidden_ui.clear()
	h.intro_active = false
	h.update_status()
	var things := stowed.filter(func(x): return x != "Survivor").size()
	var summary := "Day 1. You got %d %s into the camper." % [things,"thing" if things == 1 else "things"]
	if things == 0: summary = "Day 1. You got away with nothing but the camper."
	if not lost.is_empty(): summary += " You dropped %s on the way." % ", ".join(lost).to_lower()
	if owned.has("Dog"): summary += " The dog is watching the door."
	if owned.has("Survivor"): summary += " %s sits in the passenger seat, shaking." % survivor_person.name
	h.message.text = summary
