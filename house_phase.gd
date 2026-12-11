extends Node
# The opening of Still Here: 15 seconds to look around the house, then
# 100 seconds to carry what you can out to the camper in the driveway.
# Items are dropped by standing in the marked loading area and pressing E.

const ORIGIN := Vector3(300,0,0)
const LOOK_TIME := 15.0
const PACK_TIME := 100.0
const HANDS := 2
const EYE := 1.70
const WALK := 3.0
const RUN := 4.6
const WALL_H := 2.9

# label, art file, resource id, amount, hand slots, height in metres
const ITEMS := {
	"Sardines": ["sardine_tin","food",1,1,0.10],
	"Peaches": ["peaches_jar","food",1,1,0.18],
	"Field ration": ["ration_pouch","food",1,1,0.18],
	"Jam": ["syltetoej","food",1,1,0.16],
	"Water bottles": ["","water",4,2,0.36],
	"Batteries": ["batterier","batteries",1,1,0.12],
	"Emergency blanket": ["noedtaeppe","blankets",1,1,0.16],
	"Medicine": ["medicine_bottle","medicine",1,1,0.14],
	"Bandages": ["bandage_roll","bandages",1,1,0.12],
	"Tape": ["medical_tape","tape",1,1,0.10],
	"Matches": ["matches","matches",1,1,0.08],
	"Dog food": ["hundefoder","dog_food",1,2,0.42],
}

const WATER_SVG := '<svg xmlns="http://www.w3.org/2000/svg" width="48" height="44"><g stroke="#20343a" stroke-width="2"><rect x="3" y="10" width="12" height="31" rx="3" fill="#9fd0dc"/><rect x="18" y="10" width="12" height="31" rx="3" fill="#8cc4d2"/><rect x="33" y="10" width="12" height="31" rx="3" fill="#9fd0dc"/><rect x="6" y="4" width="6" height="7" fill="#2f6f8a"/><rect x="21" y="4" width="6" height="7" fill="#2f6f8a"/><rect x="36" y="4" width="6" height="7" fill="#2f6f8a"/></g><rect x="2" y="20" width="44" height="10" fill="#d9d2b8" stroke="#20343a" stroke-width="2"/></svg>'

var h
var root: Node3D
var body: CharacterBody3D
var camera: Camera3D
var mats := {}
var pickups: Array = []
var held: Array = []
var stowed: Array = []
var phase := "off"
var clock := 0.0
var look_yaw := 0.0
var look_pitch := 0.0
var bob := 0.0
var focus: Area3D
var zone_center := Vector3.ZERO
var zone_mesh: MeshInstance3D
var hidden_ui: Array = []
var saved_transform: Transform3D
var saved_fov := 68.0
var layer: CanvasLayer
var timer_label: Label
var title_label: Label
var prompt_label: Label
var hands_label: Label
var stowed_label: Label
var fade: ColorRect
var font: Font

func setup(host) -> void:
	h = host
	font = load("res://fonts/PixelifySans.ttf")
	root = Node3D.new()
	root.name = "House"
	root.position = ORIGIN
	h.world.add_child(root)
	build_materials()
	build_house()
	build_driveway()
	build_items()
	build_player()
	build_overlay()

# ---------------------------------------------------------------- building

func build_materials() -> void:
	var paint = func(hex: String, seed_value: int) -> StandardMaterial3D:
		return h.painted(Color(hex),seed_value)
	mats.floor = h.materials.floor
	mats.wood = h.materials.wood
	mats.trim = h.materials.trim
	mats.metal = h.materials.metal
	mats.black = h.materials.black
	mats.fabric = h.materials.fabric
	mats.ceiling = h.materials.ceiling
	var tex = load("res://textures.gd")
	mats.road = tex.material(tex.gravel(),true,0.9)
	mats.grass = tex.material(tex.grass(),true,0.6)
	mats.wall_hall = tex.material(tex.boards("a88d66"),true,1.6)
	mats.wall_living = tex.material(tex.wallpaper("7f907a","788a73","a9a888"),true,3.0)
	mats.wall_kitchen = tex.material(tex.wallpaper("cdbf92","c6b88b","a98a62"),true,3.0)
	mats.wall_bath = tex.material(tex.tiles("b9cdcc","b3c7c6","8fa1a0"),true,2.8)
	mats.wall_bed = tex.material(tex.wallpaper("a38c84","9c867e","c2ae98"),true,3.0)
	mats.wall_utility = tex.material(tex.boards("8a8a80"),true,1.6)
	mats.outside = tex.material(tex.boards("7c2b22"),true,1.0)
	mats.kitchen_floor = tex.material(tex.tiles("4a4f4c","b7ae97","3a3d3b"),true,2.4)
	mats.white = paint.call("d8d2c2",68)
	mats.book = [h.materials.red,h.materials.blue,h.materials.green,h.materials.cream,h.materials.trim]
	mats.cream = h.materials.cream
	mats.tile = h.materials.kitchen_tile
	mats.blue = h.materials.blue
	mats.red = h.materials.red
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color("aebfc2")
	glass.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mats.window = glass
	var zone := StandardMaterial3D.new()
	zone.albedo_color = Color(1.0,0.85,0.45,0.55)
	zone.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	zone.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mats.zone = zone

func mesh_box(at: Vector3, size: Vector3, mat: Material, parent: Node3D = null) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	node.mesh = mesh
	node.material_override = mat
	node.position = at
	(parent if parent != null else root).add_child(node)
	return node

# A box the player cannot walk through.
func solid(at: Vector3, size: Vector3, mat: Material) -> MeshInstance3D:
	var node := mesh_box(at,size,mat)
	var static_body := StaticBody3D.new()
	static_body.collision_layer = 2
	static_body.collision_mask = 0
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	static_body.add_child(shape)
	node.add_child(static_body)
	return node

# Invisible collision only, for open furniture the player can see into.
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

func cyl(at: Vector3, radius: float, height: float, mat: Material, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = 12
	node.mesh = mesh
	node.material_override = mat
	node.position = at
	node.rotation_degrees = rot
	root.add_child(node)
	return node

# Open shelf unit: side posts, boards and a few books or boxes on each board.
func shelf_unit(at: Vector3, size: Vector3, along_x: bool, boards: Array, fill: bool, mat: Material) -> void:
	blocker(at+Vector3(0,size.y*0.5,0),size)
	var w := size.x if along_x else size.z
	var d := size.z if along_x else size.x
	for side in [-1,1]:
		var off := Vector3(side*(w*0.5-0.02),size.y*0.5,0) if along_x else Vector3(0,size.y*0.5,side*(w*0.5-0.02))
		mesh_box(at+off,Vector3(0.04,size.y,d) if along_x else Vector3(d,size.y,0.04),mat)
	var back := Vector3(0,size.y*0.5,d*0.5-0.01) if along_x else Vector3(d*0.5-0.01,size.y*0.5,0)
	mesh_box(at+back,Vector3(w,size.y,0.02) if along_x else Vector3(0.02,size.y,w),mats.trim)
	var rng := RandomNumberGenerator.new()
	rng.seed = int(at.x*13+at.z*7)
	for y in boards:
		mesh_box(at+Vector3(0,y,0),Vector3(w,0.035,d) if along_x else Vector3(d,0.035,w),mat)
		if not fill: continue
		var t := -w*0.5+0.08
		while t < w*0.5-0.12:
			var bw := rng.randf_range(0.03,0.07)
			var bh := rng.randf_range(0.18,0.26)
			if rng.randf() < 0.3:
				t += 0.12
				continue
			var p := Vector3(t,y+bh*0.5+0.02,0.02) if along_x else Vector3(0.02,y+bh*0.5+0.02,t)
			mesh_box(at+p,Vector3(bw,bh,d*0.7) if along_x else Vector3(d*0.7,bh,bw),mats.book[rng.randi()%mats.book.size()])
			t += bw+0.005

# Wall along x at a fixed z, with door gaps [from, to].
func wall_x(z: float, x1: float, x2: float, gaps: Array, mat: Material, thick: float = 0.14) -> void:
	var cuts := [x1]
	for g in gaps: cuts += [g[0],g[1]]
	cuts.append(x2)
	for i in range(0,cuts.size(),2):
		if cuts[i+1]-cuts[i] > 0.01:
			solid(Vector3((cuts[i]+cuts[i+1])*0.5,WALL_H*0.5,z),Vector3(cuts[i+1]-cuts[i],WALL_H,thick),mat)
	for g in gaps:
		mesh_box(Vector3((g[0]+g[1])*0.5,(WALL_H+2.25)*0.5,z),Vector3(g[1]-g[0],WALL_H-2.25,thick),mat)
		mesh_box(Vector3((g[0]+g[1])*0.5,2.25,z),Vector3(g[1]-g[0]+0.12,0.06,thick+0.04),mats.trim)

func wall_z(x: float, z1: float, z2: float, gaps: Array, mat: Material, thick: float = 0.14) -> void:
	var cuts := [z1]
	for g in gaps: cuts += [g[0],g[1]]
	cuts.append(z2)
	for i in range(0,cuts.size(),2):
		if cuts[i+1]-cuts[i] > 0.01:
			solid(Vector3(x,WALL_H*0.5,(cuts[i]+cuts[i+1])*0.5),Vector3(thick,WALL_H,cuts[i+1]-cuts[i]),mat)
	for g in gaps:
		mesh_box(Vector3(x,(WALL_H+2.25)*0.5,(g[0]+g[1])*0.5),Vector3(thick,WALL_H-2.25,g[1]-g[0]),mat)
		mesh_box(Vector3(x,2.25,(g[0]+g[1])*0.5),Vector3(thick+0.04,0.06,g[1]-g[0]+0.12),mats.trim)

func window(at: Vector3, along_x: bool) -> void:
	var size := Vector3(1.10,1.00,0.03) if along_x else Vector3(0.03,1.00,1.10)
	mesh_box(at,size,mats.window)
	var frame := Vector3(1.22,0.08,0.06) if along_x else Vector3(0.06,0.08,1.22)
	mesh_box(at+Vector3(0,0.54,0),frame,mats.white)
	mesh_box(at+Vector3(0,-0.54,0),frame+Vector3(0,0,0.10) if along_x else frame+Vector3(0.10,0,0),mats.white)
	var bar := Vector3(0.05,1.00,0.05)
	mesh_box(at,bar,mats.white)
	var side := Vector3(0.58,0,0) if along_x else Vector3(0,0,0.58)
	mesh_box(at+side,Vector3(0.06,1.08,0.06),mats.white)
	mesh_box(at-side,Vector3(0.06,1.08,0.06),mats.white)

func build_house() -> void:
	# Footprint x 0..12, z 0..9. The front door faces the driveway at z = 0.
	mesh_box(Vector3(6,-0.05,4.5),Vector3(12.4,0.1,9.4),mats.floor)
	var floor_body := StaticBody3D.new()
	floor_body.collision_layer = 2
	var floor_shape := CollisionShape3D.new()
	var floor_box := BoxShape3D.new()
	floor_box.size = Vector3(60,0.2,60)
	floor_shape.shape = floor_box
	floor_body.position = Vector3(6,-0.1,0)
	floor_body.add_child(floor_shape)
	root.add_child(floor_body)
	mesh_box(Vector3(6,WALL_H+0.05,4.5),Vector3(12.4,0.1,9.4),mats.ceiling)
	mesh_box(Vector3(9.75,0.004,2.5),Vector3(4.4,0.01,4.9),mats.kitchen_floor)
	mesh_box(Vector3(6.0,0.004,7.0),Vector3(2.9,0.01,3.9),mats.kitchen_floor)
	# Outer walls: red boards outside, painted rooms inside.
	wall_x(-0.02,0,12,[[5.45,6.55]],mats.outside,0.12)
	wall_x(0.08,0,12,[[5.45,6.55]],mats.wall_hall,0.04)
	wall_x(9.0,0,12,[],mats.outside,0.2)
	wall_z(0.0,0,9,[],mats.outside,0.2)
	wall_z(12.0,0,9,[],mats.outside,0.2)
	# Inner walls.
	wall_z(4.5,0,5,[[1.6,2.7]],mats.wall_living)
	wall_z(7.5,0,5,[[1.6,2.7]],mats.wall_kitchen)
	wall_x(5.0,0,4.5,[[1.6,2.7]],mats.wall_bed)
	wall_x(5.0,4.5,7.5,[[5.5,6.5]],mats.wall_bath)
	wall_x(5.0,7.5,12,[[9.4,10.5]],mats.wall_utility)
	wall_z(4.5,5,9,[],mats.wall_bed)
	wall_z(7.5,5,9,[],mats.wall_bath)
	# Room colours on the inside faces.
	for spec in [[Vector3(0.11,1.45,2.5),Vector3(0.02,2.9,5),"wall_living"],[Vector3(11.89,1.45,2.5),Vector3(0.02,2.9,5),"wall_kitchen"],[Vector3(0.11,1.45,7),Vector3(0.02,2.9,4),"wall_bed"],[Vector3(11.89,1.45,7),Vector3(0.02,2.9,4),"wall_utility"],[Vector3(2.25,1.45,8.89),Vector3(4.5,2.9,0.02),"wall_bed"],[Vector3(6.0,1.45,8.89),Vector3(3.0,2.9,0.02),"wall_bath"],[Vector3(9.75,1.45,8.89),Vector3(4.5,2.9,0.02),"wall_utility"]]:
		mesh_box(spec[0],spec[1],mats[spec[2]])
	# Skirting along the floor.
	for spec in [[Vector3(6,0.05,0.11),Vector3(12,0.1,0.02)],[Vector3(6,0.05,8.88),Vector3(12,0.1,0.02)]]:
		mesh_box(spec[0],spec[1],mats.trim)
	# Windows.
	window(Vector3(2.2,1.45,0.10),true)
	window(Vector3(9.6,1.45,0.10),true)
	window(Vector3(0.12,1.45,7.0),false)
	window(Vector3(11.88,1.45,7.2),false)
	window(Vector3(6.0,1.75,8.88),true)
	# Front door, swung open into the hall.
	var door := mesh_box(Vector3(5.47,1.1,0.6),Vector3(0.06,2.2,1.06),mats.wood)
	door.rotation_degrees.y = 0
	mesh_box(Vector3(5.52,1.0,0.95),Vector3(0.05,0.05,0.14),mats.metal)
	build_hall()
	build_living()
	build_kitchen()
	build_bathroom()
	build_bedroom()
	build_utility()
	# Ceiling lights: daylight comes through the windows, lamps are off.
	for spot in [Vector3(2.2,2.5,2.5),Vector3(6,2.5,2.5),Vector3(9.7,2.5,2.5),Vector3(2.2,2.5,7),Vector3(6,2.5,7),Vector3(9.7,2.5,7)]:
		var lamp := OmniLight3D.new()
		lamp.position = spot
		lamp.light_color = Color("e9d2ae")
		lamp.light_energy = 0.6
		lamp.omni_range = 5.0
		root.add_child(lamp)
		mesh_box(spot+Vector3(0,0.33,0),Vector3(0.36,0.06,0.36),mats.white)

func build_hall() -> void:
	# Bench, coat hooks with coats and a mirror.
	solid(Vector3(4.80,0.42,3.6),Vector3(0.42,0.06,1.2),mats.wood)
	for z in [3.05,4.15]: mesh_box(Vector3(4.80,0.2,z),Vector3(0.40,0.40,0.05),mats.wood)
	blocker(Vector3(4.80,0.22,3.6),Vector3(0.42,0.44,1.2))
	mesh_box(Vector3(4.62,1.75,1.0),Vector3(0.04,0.08,1.3),mats.wood)
	for z in [0.55,0.95,1.35]: mesh_box(Vector3(4.66,1.72,z),Vector3(0.06,0.03,0.03),mats.metal)
	for pair in [[0.55,mats.blue],[1.0,mats.red],[1.35,mats.trim]]:
		var coat := mesh_box(Vector3(4.70,1.30,pair[0]),Vector3(0.14,0.80,0.30),pair[1])
		coat.rotation_degrees.x = 3
	mesh_box(Vector3(7.42,1.45,3.6),Vector3(0.03,0.9,0.55),mats.trim)
	mesh_box(Vector3(7.40,1.45,3.6),Vector3(0.02,0.8,0.45),mats.window)
	mesh_box(Vector3(6,0.012,2.4),Vector3(1.0,0.02,3.4),h.materials.get("curtain",mats.red))

func build_living() -> void:
	# Sofa with arms and cushions against the west wall.
	solid(Vector3(0.62,0.22,2.6),Vector3(0.86,0.44,2.2),mats.wood)
	for z in [2.08,3.12]: mesh_box(Vector3(0.66,0.52,z),Vector3(0.80,0.16,1.0),mats.wall_bed)
	solid(Vector3(0.28,0.80,2.6),Vector3(0.18,0.80,2.2),mats.wall_bed)
	for z in [1.42,3.78]: solid(Vector3(0.62,0.55,z),Vector3(0.86,0.38,0.16),mats.wall_bed)
	# Coffee table on a rug.
	mesh_box(Vector3(2.0,0.012,2.6),Vector3(2.0,0.02,2.4),h.materials.get("curtain",mats.red))
	solid(Vector3(2.0,0.46,2.6),Vector3(0.80,0.05,1.30),mats.wood)
	for x in [1.66,2.34]:
		for z in [2.0,3.2]: mesh_box(Vector3(x,0.22,z),Vector3(0.05,0.44,0.05),mats.trim)
	# Bookshelf by the hall wall, a CRT on a low stand, a floor lamp.
	shelf_unit(Vector3(4.18,0,3.8),Vector3(0.42,1.95,1.5),false,[0.05,0.5,0.95,1.4,1.85],true,mats.wood)
	solid(Vector3(2.2,0.28,4.62),Vector3(1.6,0.56,0.46),mats.wood)
	mesh_box(Vector3(2.2,0.28,4.38),Vector3(1.5,0.4,0.02),mats.trim)
	mesh_box(Vector3(2.2,0.80,4.68),Vector3(0.62,0.48,0.42),mats.trim)
	mesh_box(Vector3(2.2,0.82,4.46),Vector3(0.46,0.34,0.02),mats.black)
	cyl(Vector3(0.45,0.80,4.5),0.02,1.6,mats.metal)
	cyl(Vector3(0.45,1.66,4.5),0.18,0.22,mats.cream)
	for spec in [[Vector3(0.13,1.6,2.6),Vector3(0.03,0.5,0.7)],[Vector3(2.0,1.7,0.13),Vector3(0.5,0.38,0.03)]]:
		mesh_box(spec[0],spec[1],mats.trim)
		mesh_box(spec[0]+(Vector3(0.015,0,0) if spec[1].x < 0.1 else Vector3(0,0,0.015)),spec[1]*Vector3(0.8,0.8,0.8),mats.wall_kitchen)

func build_kitchen() -> void:
	# Base cabinets with doors and handles, worktop, tiles, upper cabinets.
	solid(Vector3(11.55,0.45,2.4),Vector3(0.7,0.9,3.8),mats.white)
	for i in 6:
		var z := 0.8+i*0.64
		mesh_box(Vector3(11.19,0.45,z),Vector3(0.02,0.78,0.58),mats.cream)
		mesh_box(Vector3(11.17,0.72,z+0.2),Vector3(0.03,0.12,0.03),mats.metal)
	mesh_box(Vector3(11.53,0.93,2.4),Vector3(0.76,0.06,3.84),h.materials.counter)
	mesh_box(Vector3(11.87,1.25,2.4),Vector3(0.02,0.6,3.8),mats.tile)
	solid(Vector3(11.68,2.05,2.4),Vector3(0.44,0.7,3.8),mats.white)
	for i in 6:
		var z := 0.8+i*0.64
		mesh_box(Vector3(11.45,2.05,z),Vector3(0.02,0.62,0.58),mats.cream)
		mesh_box(Vector3(11.43,1.82,z+0.2),Vector3(0.03,0.1,0.03),mats.metal)
	# Sink and hob in the worktop.
	mesh_box(Vector3(11.5,0.965,1.6),Vector3(0.5,0.01,0.6),mats.metal)
	mesh_box(Vector3(11.5,0.968,1.6),Vector3(0.4,0.01,0.48),mats.black)
	cyl(Vector3(11.78,1.08,1.6),0.02,0.24,mats.metal)
	mesh_box(Vector3(11.68,1.19,1.6),Vector3(0.22,0.03,0.03),mats.metal)
	mesh_box(Vector3(11.5,0.965,3.4),Vector3(0.55,0.01,0.6),mats.black)
	for z in [3.25,3.55]:
		for x in [11.38,11.62]: cyl(Vector3(x,0.975,z),0.08,0.01,mats.metal)
	# Fridge.
	solid(Vector3(11.5,0.95,4.6),Vector3(0.74,1.9,0.66),mats.cream)
	mesh_box(Vector3(11.12,1.25,4.6),Vector3(0.02,1.25,0.62),mats.white)
	mesh_box(Vector3(11.10,1.25,4.38),Vector3(0.04,0.45,0.04),mats.metal)
	# Table with four legs and two chairs.
	solid(Vector3(9.3,0.76,2.4),Vector3(1.3,0.05,0.9),mats.wood)
	for x in [8.72,9.88]:
		for z in [2.02,2.78]: mesh_box(Vector3(x,0.37,z),Vector3(0.05,0.74,0.05),mats.trim)
	blocker(Vector3(9.3,0.38,2.4),Vector3(1.3,0.76,0.9))
	for z in [1.62,3.18]:
		var dir := 1.0 if z < 2.4 else -1.0
		solid(Vector3(9.3,0.46,z),Vector3(0.44,0.04,0.42),mats.wood)
		mesh_box(Vector3(9.3,0.78,z-dir*0.2),Vector3(0.44,0.6,0.04),mats.wood)
		for x in [9.12,9.48]:
			for dz in [-0.18,0.18]: mesh_box(Vector3(x,0.22,z+dz),Vector3(0.04,0.44,0.04),mats.trim)

func build_bathroom() -> void:
	# Tub, toilet, sink with mirror, a small wall cabinet.
	solid(Vector3(6.0,0.30,8.45),Vector3(2.6,0.6,0.8),mats.white)
	mesh_box(Vector3(6.0,0.59,8.45),Vector3(2.4,0.03,0.6),mats.window)
	solid(Vector3(4.98,0.22,6.0),Vector3(0.5,0.44,0.40),mats.white)
	mesh_box(Vector3(4.78,0.62,6.0),Vector3(0.14,0.4,0.42),mats.white)
	mesh_box(Vector3(5.00,0.45,6.0),Vector3(0.44,0.03,0.38),mats.cream)
	solid(Vector3(7.25,0.85,6.3),Vector3(0.45,0.10,0.6),mats.white)
	cyl(Vector3(7.25,0.42,6.3),0.06,0.8,mats.white)
	mesh_box(Vector3(7.42,1.55,6.3),Vector3(0.02,0.6,0.5),mats.window)
	solid(Vector3(7.30,1.20,7.4),Vector3(0.36,0.5,0.5),mats.cream)
	mesh_box(Vector3(7.12,1.20,7.4),Vector3(0.02,0.46,0.46),mats.white)
	blocker(Vector3(7.2,0.25,7.4),Vector3(0.5,0.5,0.5))
	mesh_box(Vector3(7.2,0.25,7.4),Vector3(0.5,0.5,0.5),mats.white)

func build_bedroom() -> void:
	# Bed with headboard, duvet and pillow; nightstand; wardrobe; rug.
	solid(Vector3(1.25,0.22,7.4),Vector3(1.6,0.44,2.4),mats.wood)
	mesh_box(Vector3(1.25,0.52,7.4),Vector3(1.5,0.16,2.3),mats.white)
	mesh_box(Vector3(1.25,0.63,7.0),Vector3(1.56,0.10,1.6),mats.blue)
	mesh_box(Vector3(1.25,0.66,8.25),Vector3(1.1,0.12,0.4),mats.white)
	solid(Vector3(1.25,0.65,8.62),Vector3(1.7,1.3,0.08),mats.wood)
	solid(Vector3(2.55,0.30,8.5),Vector3(0.48,0.60,0.44),mats.wood)
	mesh_box(Vector3(2.55,0.42,8.27),Vector3(0.40,0.16,0.02),mats.trim)
	solid(Vector3(4.10,1.05,7.4),Vector3(0.56,2.1,1.4),mats.wood)
	mesh_box(Vector3(3.81,1.05,7.4),Vector3(0.02,2.0,0.02),mats.trim)
	for z in [7.3,7.5]: mesh_box(Vector3(3.80,1.10,z),Vector3(0.03,0.16,0.03),mats.metal)
	mesh_box(Vector3(2.6,0.012,6.6),Vector3(1.6,0.02,1.2),h.materials.get("curtain",mats.red))

func build_utility() -> void:
	# Open metal shelving with boxes, a washing machine, a mop bucket.
	shelf_unit(Vector3(8.0,0,7.0),Vector3(0.55,2.0,2.6),false,[0.12,0.95,1.5,1.95],false,mats.metal)
	shelf_unit(Vector3(11.55,0,7.0),Vector3(0.55,2.0,2.6),false,[0.12,0.95,1.5,1.95],false,mats.metal)
	for spec in [[Vector3(8.0,1.12,7.9),Vector3(0.4,0.3,0.5)],[Vector3(11.55,0.29,6.2),Vector3(0.45,0.33,0.6)],[Vector3(11.55,1.67,7.9),Vector3(0.4,0.3,0.5)],[Vector3(8.0,0.29,6.0),Vector3(0.45,0.3,0.5)]]:
		mesh_box(spec[0],spec[1],h.materials.get("cream",mats.white))
		mesh_box(spec[0]+Vector3(0,spec[1].y*0.5,0),Vector3(spec[1].x+0.01,0.01,0.06),mats.trim)
	solid(Vector3(9.75,0.45,8.55),Vector3(0.62,0.9,0.6),mats.white)
	var porthole := cyl(Vector3(9.75,0.42,8.24),0.2,0.02,mats.window,Vector3(90,0,0))
	porthole.name = "Porthole"
	cyl(Vector3(10.4,0.15,8.5),0.16,0.3,mats.blue)

# The camper seen from outside: two-tone body, cab at the -x end, side door
# facing the house and standing open, wheels in arches, roof rack.
func build_camper(c: Vector3) -> void:
	var cream: Material = h.materials.cream
	var band: Material = h.materials.blue
	var L := 7.0
	var W := 2.5
	# Rounded vertical edges: two boxes and four corner posts.
	solid(c+Vector3(0,1.65,0),Vector3(L-0.5,2.5,W),cream)
	mesh_box(c+Vector3(0,1.65,0),Vector3(L,2.5,W-0.5),cream)
	for x in [-1,1]:
		for z in [-1,1]:
			cyl(c+Vector3(x*(L*0.5-0.25),1.65,z*(W*0.5-0.25)),0.25,2.5,cream)
	# Lower band and pinstripe on the door side.
	mesh_box(c+Vector3(0,0.75,W*0.5+0.01),Vector3(L-0.5,0.7,0.02),band)
	mesh_box(c+Vector3(0,1.16,W*0.5+0.012),Vector3(L-0.5,0.06,0.02),h.materials.red)
	mesh_box(c+Vector3(0,0.42,0),Vector3(L-0.2,0.2,W-0.1),mats.black)
	# Roof: cap, rack rails and a hatch.
	mesh_box(c+Vector3(0,2.93,0),Vector3(L-0.4,0.06,W-0.4),mats.white)
	for z in [-0.9,0.9]: mesh_box(c+Vector3(0.6,3.08,z),Vector3(4.6,0.04,0.04),mats.metal)
	for x in [-1.6,0.6,2.8]: mesh_box(c+Vector3(x,3.03,0),Vector3(0.04,0.1,1.84),mats.metal)
	mesh_box(c+Vector3(0.2,3.0,0),Vector3(0.7,0.12,0.7),mats.white)
	# Cab end: windscreen, grille, lamps, bumper.
	var front := c.x-L*0.5-0.01
	mesh_box(Vector3(front,2.05,c.z),Vector3(0.02,0.9,W-0.4),mats.window)
	mesh_box(Vector3(front-0.01,2.05,c.z),Vector3(0.02,0.06,W-0.3),mats.black)
	mesh_box(Vector3(front-0.01,0.95,c.z),Vector3(0.03,0.35,1.0),mats.black)
	for z in [-0.85,0.85]: cyl(Vector3(front-0.02,1.0,c.z+z),0.13,0.04,mats.white,Vector3(0,0,90))
	mesh_box(Vector3(front-0.08,0.55,c.z),Vector3(0.14,0.16,W),mats.metal)
	# Side windows with dark frames and a cab door outline.
	var side := c.z+W*0.5+0.012
	for x in [-2.85,1.4,2.7]:
		mesh_box(Vector3(c.x+x,2.0,side),Vector3(1.0,0.62,0.02),mats.black)
		mesh_box(Vector3(c.x+x,2.0,side+0.005),Vector3(0.9,0.52,0.02),mats.window)
	mesh_box(Vector3(c.x-2.3,1.5,side),Vector3(0.03,1.8,0.02),mats.black)
	# Side door opening (dark inside) and the door swung open toward the cab.
	var door_x := c.x-0.7
	mesh_box(Vector3(door_x,1.4,side),Vector3(0.92,2.1,0.03),mats.black)
	mesh_box(Vector3(door_x,1.4,side-0.02),Vector3(0.86,2.0,0.02),h.materials.wood)
	var hinge := Node3D.new()
	hinge.position = Vector3(door_x-0.46,0,side+0.02)
	root.add_child(hinge)
	mesh_box(Vector3(0.03,1.4,0.45),Vector3(0.05,2.05,0.9),cream,hinge)
	mesh_box(Vector3(0.06,1.75,0.45),Vector3(0.02,0.45,0.55),mats.window,hinge)
	mesh_box(Vector3(0.07,0.75,0.45),Vector3(0.02,0.5,0.9),band,hinge)
	mesh_box(Vector3(0.07,1.25,0.78),Vector3(0.03,0.04,0.14),mats.metal,hinge)
	hinge.rotation_degrees.y = 0
	mesh_box(Vector3(door_x,0.22,side+0.22),Vector3(0.9,0.06,0.4),mats.metal)
	mesh_box(Vector3(door_x,0.11,side+0.22),Vector3(0.06,0.2,0.06),mats.metal)
	# Wheels with hubcaps in dark arches.
	for x in [-2.3,2.1]:
		mesh_box(Vector3(c.x+x,0.62,side-0.005),Vector3(1.15,0.55,0.02),mats.black)
		cyl(Vector3(c.x+x,0.42,c.z),0.42,W-0.1,mats.black,Vector3(90,0,0))
		cyl(Vector3(c.x+x,0.42,side+0.0),0.2,0.04,mats.metal,Vector3(90,0,0))
	# Ladder at the back.
	var back := c.x+L*0.5+0.06
	for z in [-0.25,0.25]: mesh_box(Vector3(back,1.8,c.z+z),Vector3(0.04,2.2,0.04),mats.metal)
	for i in 7: mesh_box(Vector3(back,0.9+i*0.3,c.z),Vector3(0.04,0.03,0.5),mats.metal)

func build_driveway() -> void:
	# Gravel driveway with the camper parked side-on to the house.
	mesh_box(Vector3(6,-0.04,-7.5),Vector3(16,0.06,12),mats.road)
	mesh_box(Vector3(6,-0.06,4),Vector3(60,0.05,60),mats.grass)
	# Stone step at the front door and a path to the drive.
	mesh_box(Vector3(6,0.04,-0.5),Vector3(1.6,0.12,0.9),h.materials.metal)
	mesh_box(Vector3(6,-0.01,-1.2),Vector3(1.2,0.02,1.4),mats.road)
	build_camper(Vector3(6.2,0,-9.6))
	# Loading area on the ground right in front of the camper door.
	zone_center = Vector3(5.5,0,-7.25)
	var quad := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(2.2,1.6)
	quad.mesh = plane
	quad.material_override = mats.zone
	quad.position = zone_center+Vector3(0,0.02,0)
	root.add_child(quad)
	zone_mesh = quad
	for e in [[Vector3(0,0.03,-0.8),Vector3(2.2,0.02,0.06)],[Vector3(0,0.03,0.8),Vector3(2.2,0.02,0.06)],[Vector3(-1.1,0.03,0),Vector3(0.06,0.02,1.6)],[Vector3(1.1,0.03,0),Vector3(0.06,0.02,1.6)]]:
		var m := StandardMaterial3D.new()
		m.albedo_color = Color("ffd66b")
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mesh_box(zone_center+e[0],e[1],m)
	var sign := Label3D.new()
	sign.text = "LOAD HERE"
	sign.font = font
	sign.font_size = 48
	sign.pixel_size = 0.004
	sign.modulate = Color("ffe08a")
	sign.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sign.no_depth_test = false
	sign.position = zone_center+Vector3(0,1.6,0)
	root.add_child(sign)
	# Trees around the plot.
	var spruce := load("res://art/spruce.png") as Texture2D
	if spruce != null:
		for spot in [Vector3(-4,0,-6),Vector3(-6,0,2),Vector3(16,0,-4),Vector3(18,0,3),Vector3(-3,0,-14),Vector3(13,0,-15),Vector3(4,0,-17),Vector3(20,0,10),Vector3(-7,0,10)]:
			var tree := Sprite3D.new()
			tree.texture = spruce
			tree.pixel_size = 6.5/spruce.get_height()
			tree.position = spot+Vector3(0,3.25,0)
			tree.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
			tree.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
			tree.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
			tree.shaded = true
			root.add_child(tree)
	var sun := OmniLight3D.new()
	sun.position = Vector3(6,4,-5)
	sun.light_color = Color("d9e0e0")
	sun.light_energy = 1.2
	sun.omni_range = 14
	root.add_child(sun)

# ---------------------------------------------------------------- items

func build_items() -> void:
	var spots := [
		["Sardines",Vector3(11.55,0.98,1.2)], ["Peaches",Vector3(11.55,0.98,3.6)], ["Jam",Vector3(9.1,0.41,2.3)],
		["Field ration",Vector3(9.5,0.41,2.6)], ["Water bottles",Vector3(10.6,0.0,0.6)], ["Matches",Vector3(11.5,0.98,2.4)],
		["Batteries",Vector3(2.2,0.6,4.5)], ["Emergency blanket",Vector3(0.75,0.84,2.0)], ["Matches",Vector3(2.0,0.48,2.4)],
		["Medicine",Vector3(4.95,0.9,6.0)], ["Bandages",Vector3(7.2,0.5,7.3)], ["Tape",Vector3(7.25,1.25,6.0)],
		["Emergency blanket",Vector3(1.2,0.76,7.9)], ["Batteries",Vector3(2.65,0.6,8.4)], ["Sardines",Vector3(4.0,0.0,8.2)],
		["Dog food",Vector3(10.9,0.0,8.4)], ["Water bottles",Vector3(9.3,0.9,8.55)], ["Tape",Vector3(8.0,0.97,6.4)],
		["Peaches",Vector3(11.5,0.97,7.6)], ["Field ration",Vector3(11.5,1.52,6.6)], ["Batteries",Vector3(8.0,1.52,7.4)],
		["Medicine",Vector3(4.85,1.82,4.3)], ["Jam",Vector3(4.1,1.82,3.6)],
	]
	for spot in spots: add_pickup(spot[0],spot[1])

func add_pickup(label: String, foot: Vector3) -> void:
	var info: Array = ITEMS[label]
	var texture: Texture2D
	if info[0] == "":
		var img := Image.new()
		img.load_svg_from_string(WATER_SVG,4.0)
		texture = ImageTexture.create_from_image(img)
	else:
		texture = load("res://art/%s.png" % info[0]) as Texture2D
	if texture == null: return
	var area := Area3D.new()
	area.collision_layer = 8
	area.collision_mask = 0
	area.position = foot
	area.set_meta("label",label)
	root.add_child(area)
	var sprite := Sprite3D.new()
	sprite.texture = texture
	var height: float = info[4]*1.3
	sprite.pixel_size = height/texture.get_height()
	sprite.position = Vector3(0,height*0.5,0)
	sprite.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	sprite.shaded = true
	sprite.name = "Sprite"
	area.add_child(sprite)
	var width := maxf(height*float(texture.get_width())/texture.get_height(),0.16)
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(width,maxf(height,0.16),width)
	shape.shape = box
	shape.position = Vector3(0,height*0.5,0)
	area.add_child(shape)
	area.set_meta("texture",texture)
	pickups.append(area)

# ---------------------------------------------------------------- player

func build_player() -> void:
	body = CharacterBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 2
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.28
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
	layer.add_child(l)
	return l

func build_overlay() -> void:
	layer = CanvasLayer.new()
	layer.layer = 5
	layer.visible = false
	h.add_child(layer)
	timer_label = make_label("",34,Color("f2e6c4"))
	timer_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	timer_label.position = Vector2(540,18)
	timer_label.size = Vector2(200,44)
	title_label = make_label("",24,Color("f2e6c4"))
	title_label.position = Vector2(140,70)
	title_label.size = Vector2(1000,40)
	prompt_label = make_label("",20,Color("ffe08a"))
	prompt_label.position = Vector2(240,590)
	prompt_label.size = Vector2(800,30)
	hands_label = make_label("",18,Color("e8dcc0"))
	hands_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	hands_label.position = Vector2(26,640)
	hands_label.size = Vector2(600,60)
	stowed_label = make_label("",18,Color("e8dcc0"))
	stowed_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	stowed_label.position = Vector2(700,640)
	stowed_label.size = Vector2(550,60)
	var dot := ColorRect.new()
	dot.color = Color(1,0.95,0.8,0.8)
	dot.size = Vector2(4,4)
	dot.position = Vector2(638,358)
	layer.add_child(dot)
	fade = ColorRect.new()
	fade.color = Color(0,0,0,0)
	fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(fade)

# ---------------------------------------------------------------- flow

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
	# Start with almost nothing: what you carry out is what you have.
	h.food = 1
	h.water = 2
	h.tape = 0
	h.bandages = 0
	h.batteries = 0
	h.dog_food = 0
	h.blankets = 0
	h.survival.medicine = 0
	h.survival.matches = 1
	look_yaw = 180.0
	look_pitch = -4.0
	phase = "look"
	clock = LOOK_TIME
	title_label.text = "Look around. You'll have to move fast soon."
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	update_hud()

func _process(delta: float) -> void:
	if phase == "off" or phase == "done": return
	if phase in ["look","pack"]:
		clock -= delta
		if phase == "look" and clock <= 0.0:
			phase = "pack"
			clock = PACK_TIME
			title_label.text = "Go. Carry what you can to the camper."
			get_tree().create_timer(3.0).timeout.connect(clear_title.bind("Go."))
		elif phase == "pack" and clock <= 0.0:
			finish(false)
			return
	move(delta)
	update_focus()
	update_hud()
	if zone_mesh != null:
		mats.zone.albedo_color.a = 0.35+0.2*sin(Time.get_ticks_msec()*0.005)

func move(delta: float) -> void:
	if phase == "leaving": return
	var input := Vector2.ZERO
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP): input.y -= 1
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN): input.y += 1
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT): input.x -= 1
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT): input.x += 1
	var speed := RUN if Input.is_key_pressed(KEY_SHIFT) else WALK
	if slots_used() >= HANDS: speed *= 0.85
	var basis := Basis(Vector3.UP,deg_to_rad(look_yaw))
	var dir := (basis * Vector3(input.x,0,input.y))
	if dir.length() > 0.01: dir = dir.normalized()
	body.velocity.x = dir.x*speed
	body.velocity.z = dir.z*speed
	body.velocity.y = 0.0
	body.move_and_slide()
	if dir.length() > 0.01: bob += delta*speed*2.6
	var eye := body.global_position+Vector3(0,EYE+sin(bob)*0.025,0)
	camera.global_position = eye
	camera.rotation_degrees = Vector3(look_pitch,look_yaw,0)

func update_focus() -> void:
	var from := camera.global_position
	var to := from + (-camera.global_transform.basis.z)*2.4
	var query := PhysicsRayQueryParameters3D.create(from,to,2|8)
	query.collide_with_areas = true
	query.collide_with_bodies = true
	var hit := camera.get_world_3d().direct_space_state.intersect_ray(query)
	var target: Area3D = null
	if hit and hit.collider is Area3D and hit.collider in pickups: target = hit.collider
	if target != focus:
		if focus != null and is_instance_valid(focus): focus.get_node("Sprite").modulate = Color.WHITE
		focus = target
		if focus != null: focus.get_node("Sprite").modulate = Color(1.45,1.3,0.95)

func in_zone() -> bool:
	var p := body.position
	return absf(p.x-zone_center.x) < 1.3 and absf(p.z-zone_center.z) < 1.0

func slots_used() -> int:
	var n := 0
	for item in held: n += ITEMS[item][3]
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
		if held.size() > 0: prompt = "[E] Put it in the camper"
		else: prompt = "[F] Drive away now"
	elif focus != null:
		var name_value: String = focus.get_meta("label")
		if phase == "look": prompt = name_value
		elif slots_used() + ITEMS[name_value][3] > HANDS: prompt = name_value + " - hands full"
		else: prompt = "[E] Take " + name_value.to_lower()
	prompt_label.text = prompt
	var hands := "Hands: "
	if held.is_empty(): hands += "empty"
	else: hands += ", ".join(held)
	hands_label.text = hands + "\nWASD move, Shift run, mouse look"
	stowed_label.text = "In the camper: %d" % stowed.size()

func _unhandled_input(event: InputEvent) -> void:
	if phase in ["off","done","leaving"]: return
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		look_yaw -= event.relative.x*0.18
		look_pitch = clampf(look_pitch-event.relative.y*0.18,-70,70)
	if event is InputEventMouseButton and event.pressed:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_E: interact()
			KEY_F:
				if phase == "pack" and in_zone(): finish(true)
			KEY_ESCAPE: Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_viewport().set_input_as_handled()

func interact() -> void:
	if phase == "look":
		title_label.text = "Not yet. Look first, then grab."
		return
	if in_zone() and not held.is_empty():
		for item in held: stowed.append(item)
		title_label.text = "Stowed: " + ", ".join(held)
		held.clear()
		get_tree().create_timer(2.0).timeout.connect(clear_title.bind("Stowed"))
		return
	if focus == null: return
	var name_value: String = focus.get_meta("label")
	if slots_used() + ITEMS[name_value][3] > HANDS:
		title_label.text = "Your hands are full. Take it to the camper first."
		return
	held.append(name_value)
	pickups.erase(focus)
	focus.queue_free()
	focus = null

func clear_title(prefix: String) -> void:
	if phase == "pack" and title_label.text.begins_with(prefix): title_label.text = ""

func finish(early: bool) -> void:
	phase = "leaving"
	var lost := held.duplicate()
	held.clear()
	title_label.text = "You pull the door shut and drive." if early else "Time's up. Something is moving between the trees. You drive."
	prompt_label.text = ""
	var t := create_tween()
	t.tween_interval(1.4)
	t.tween_property(fade,"color:a",1.0,1.2)
	t.tween_callback(func(): hand_over(lost))
	t.tween_interval(0.4)
	t.tween_property(fade,"color:a",0.0,0.8)
	t.tween_callback(func(): layer.visible = false)

func hand_over(lost: Array) -> void:
	var totals := {}
	for item in stowed:
		var info: Array = ITEMS[item]
		totals[info[1]] = totals.get(info[1],0) + info[2]
	for id in totals: h.survival.give(id,totals[id])
	phase = "done"
	root.visible = false
	root.process_mode = Node.PROCESS_MODE_DISABLED
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	camera.transform = saved_transform
	camera.fov = saved_fov
	camera.cull_mask = h.CABIN_LAYER
	for child in hidden_ui: child.visible = true
	hidden_ui.clear()
	timer_label.text = ""
	title_label.text = ""
	hands_label.text = ""
	stowed_label.text = ""
	h.intro_active = false
	h.update_status()
	var summary := "Day 1. You got %d things into the camper." % stowed.size()
	if stowed.is_empty(): summary = "Day 1. You got away with nothing but the camper."
	if not lost.is_empty(): summary += " You dropped %s on the way." % ", ".join(lost).to_lower()
	h.message.text = summary + " The dog is watching the door. Someone is standing outside."
