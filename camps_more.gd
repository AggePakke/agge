extends RefCounted
# Still Here v0.94: two more kinds of place, and the car somebody left. The
# lay-by lies against the old highway: a ditch, a guardrail with a hole in it
# and the car that made the hole. The campground is what is left of a summer:
# two pitches, a hand pump, a table and a washing line.
# Everything stands on terrain.height(), so nothing hangs in the air.

static func foot(c, k: String, x: float, z: float, up := 0.0) -> Vector3:
	return Vector3(x,c.terrain.height(k,x,z)+up,z)

static func box(c, k: String, x: float, z: float, up: float, size: Vector3, m: Material, turn := Vector3.ZERO, parent: Node3D = null) -> MeshInstance3D:
	var b: MeshInstance3D = c.hp.bx(foot(c,k,x,z,up) if parent == null else Vector3(x,up,z),size,m,parent)
	b.rotation_degrees = turn
	return b

static func words(text: String, size: float, colour: String, parent: Node3D, at: Vector3, turn: float) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font = load("res://fonts/PixelifySans.ttf")
	l.font_size = 40
	l.pixel_size = size
	l.outline_size = 0
	l.modulate = Color(colour)
	l.double_sided = false
	l.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	l.position = at
	l.rotation_degrees.y = turn
	parent.add_child(l)
	return l

# ---------- the lay-by ----------

static func roadside(c) -> void:
	var hp = c.hp
	var k := "roadside"
	var r := RandomNumberGenerator.new()
	r.seed = 7710
	var top: float = c.terrain.ROAD_TOP
	var mid: float = c.terrain.ROAD_Z
	var asphalt: StandardMaterial3D = c.mat(c.approach.asphalt_image(),0.25)
	c.approach.road_mats.append(asphalt)
	hp.bx(Vector3(0,top-0.03,mid),Vector3(92,0.1,5.8),asphalt)
	var yellow: Material = hp.flat("9b8440")
	var pale: Material = hp.flat("8d8d85")
	var x := -44.0
	while x < 44.0:
		# The paint has worn off in places.
		if r.randf() < 0.8: hp.bx(Vector3(x,top+0.024,mid),Vector3(2.6,0.01,0.12),yellow)
		x += 6.0
	for side in [-1,1]: hp.bx(Vector3(0,top+0.023,mid+side*2.6),Vector3(92,0.01,0.1),pale)
	# Grass has come up through the cracks.
	for i in 12: c.plant("dry_grass",Vector3(r.randf_range(-13,13),0,mid+r.randf_range(-2.4,2.4)),r.randf_range(0.18,0.34))
	# The guardrail, and the hole in it.
	var steel: StandardMaterial3D = hp.flat("858a86")
	var dull: Material = hp.flat("5c605d")
	c.snow_tops.append(steel)
	x = -23.0
	while x < 23.0:
		var gone: bool = x > -6.4 and x < -2.2
		if not gone:
			box(c,k,x,12.0,0.36,Vector3(0.13,0.9,0.13),dull)
			box(c,k,x+1.0,11.93,0.66,Vector3(2.02,0.2,0.05),steel)
			box(c,k,x+1.0,11.89,0.66,Vector3(2.02,0.06,0.05),dull)
		x += 2.0
	box(c,k,-5.9,11.5,0.42,Vector3(1.9,0.2,0.05),steel,Vector3(0,52,-14))
	box(c,k,-2.1,11.45,0.34,Vector3(1.5,0.2,0.05),steel,Vector3(0,-46,16))
	box(c,k,-3.4,11.1,0.14,Vector3(0.13,0.8,0.13),dull,Vector3(74,20,0))
	# What people throw out of windows, and what they leave when they hurry.
	var bag: Material = hp.flat("25282a")
	for spec in [[2.6,9.0,0.44],[3.3,9.3,0.36],[2.9,9.8,0.32]]:
		var b := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = spec[2]*0.75
		sm.height = spec[2]*1.15
		sm.radial_segments = 7
		sm.rings = 4
		b.mesh = sm
		b.material_override = bag
		b.position = foot(c,k,spec[0],spec[1],spec[2]*0.42)
		b.rotation_degrees.y = spec[0]*90.0
		hp.root.add_child(b)
	for spec in [[4.7,9.2,14.0],[5.2,9.7,70.0]]:
		var tyre := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = 0.19
		tm.outer_radius = 0.34
		tm.rings = 12
		tm.ring_segments = 6
		tyre.mesh = tm
		tyre.material_override = hp.flat("1c1d1d")
		tyre.position = foot(c,k,spec[0],spec[1],0.12)
		tyre.rotation_degrees = Vector3(spec[2]*0.2,spec[2],6)
		hp.root.add_child(tyre)
	box(c,k,6.6,8.8,0.16,Vector3(0.95,0.2,1.9),hp.flat("7f7a6c"),Vector3(12,24,3))
	for i in 16:
		var litter: MeshInstance3D = box(c,k,r.randf_range(1.2,8.0),r.randf_range(8.2,10.4),0.03,Vector3(r.randf_range(0.06,0.2),0.03,r.randf_range(0.06,0.16)),hp.flat(["b8b09a","8f3b32","5f7f8a","c9c4b4"][i%4]))
		litter.rotation_degrees.y = r.randf_range(0,180)
	# The sign for the turn-off, seen from behind the rail.
	var sign := Node3D.new()
	sign.position = foot(c,k,5.6,18.6)
	sign.rotation_degrees = Vector3(0,186,2)
	hp.root.add_child(sign)
	for sx in [-0.9,0.9]: hp.bx(Vector3(sx,1.1,0),Vector3(0.1,2.2,0.1),dull,sign)
	hp.bx(Vector3(0,2.1,0.05),Vector3(2.6,1.15,0.06),hp.flat("35594a"),sign)
	words("REST AREA\nCLOSED",0.0072,"cfd3c3",sign,Vector3(0,2.1,0.1),0)
	var trees: Array = []
	for i in 13: trees.append(Vector2(-25.0+i*4.2+r.randf_range(-1.2,1.2),r.randf_range(23,31)))
	trees.append_array([Vector2(-11.5,4),Vector2(-13,8),Vector2(11.5,4.5),Vector2(13.5,8.5),Vector2(-15,2)])
	c.trees_at(trees,6,9)
	c.scatter(["dry_grass","forest_grass_tall","gray_rock","dry_grass"],20,Rect2(-9,3,18,8))
	c.backdrop(preload("res://backdrops.gd").make("roadside",23),96)
	c.branch(Vector3(-6.6,0,6.4)); c.branch(Vector3(5.6,0,6.6)); c.branch(Vector3(-7.4,0,8.0))

# ---------- the campground ----------

static func tent(c, k: String, x: float, z: float, turn: float, size: Vector3, colour: String, lean := Vector3.ZERO) -> Node3D:
	var hp = c.hp
	var n := Node3D.new()
	n.position = foot(c,k,x,z)
	n.rotation_degrees = Vector3(0,turn,0)
	hp.root.add_child(n)
	var cloth: StandardMaterial3D = c.mat(c.tex.weave(colour),1.3)
	c.snow_tops.append(cloth)
	var body := MeshInstance3D.new()
	var pm := PrismMesh.new()
	pm.size = size
	body.mesh = pm
	body.material_override = cloth
	body.position = Vector3(0,size.y*0.5,0)
	body.rotation_degrees = lean
	n.add_child(body)
	if size.y > 0.7:
		var mouth := MeshInstance3D.new()
		var mm := PrismMesh.new()
		mm.size = Vector3(size.x*0.44,size.y*0.7,0.02)
		mouth.mesh = mm
		mouth.material_override = hp.flat("14161a")
		mouth.position = Vector3(0.06,size.y*0.35,-size.z*0.5-0.012)
		n.add_child(mouth)
		# A flap, thrown open.
		var flap: MeshInstance3D = hp.bx(Vector3(-size.x*0.26,size.y*0.27,-size.z*0.5-0.16),Vector3(size.x*0.2,size.y*0.5,0.02),cloth,n)
		flap.rotation_degrees = Vector3(0,-48,16)
	return n

static func campground(c) -> void:
	var hp = c.hp
	var k := "campground"
	var r := RandomNumberGenerator.new()
	r.seed = 8812
	var wood: StandardMaterial3D = c.mat(c.tex.boards("65523d"),1.3)
	c.snow_tops.append(wood)
	var dark: Material = hp.flat("3d3228")
	var grey: Material = hp.flat("77796f")
	# Two tents: one stands, one has given up.
	tent(c,k,-6.2,10.9,22,Vector3(2.0,1.25,2.4),"4f6a72",Vector3(0,0,-3))
	tent(c,k,-3.9,11.6,150,Vector3(2.3,0.34,2.5),"8a5a34",Vector3(0,0,4))
	box(c,k,-3.7,11.2,0.36,Vector3(0.05,0.05,1.8),grey,Vector3(12,40,0))
	# Things that were being carried out.
	box(c,k,-4.9,9.5,0.13,Vector3(0.8,0.24,0.34),hp.flat("6c3a31"),Vector3(0,24,0))
	box(c,k,-6.9,9.2,0.17,Vector3(0.56,0.34,0.36),hp.flat("b9c0bd"),Vector3(0,-18,0))
	box(c,k,-6.9,9.2,0.36,Vector3(0.58,0.05,0.38),hp.flat("5c86a0"),Vector3(0,-30,9))
	box(c,k,-5.5,9.0,0.02,Vector3(0.62,0.03,1.5),hp.flat("4d5540"),Vector3(0,64,0))
	for i in 5: box(c,k,-5.2+r.randf_range(-1.4,1.2),9.0+r.randf_range(-0.6,0.9),0.05,Vector3(0.07,0.1,0.07),hp.flat(["8f3b32","c1b9a2","6f8791"][i%3]),Vector3(90 if i%2 else 0,r.randf_range(0,180),0))
	# A table with benches, a plate still on it.
	var table := Node3D.new()
	table.position = foot(c,k,-0.6,9.4)
	table.rotation_degrees.y = 14
	hp.root.add_child(table)
	hp.bx(Vector3(0,0.74,0),Vector3(1.9,0.06,0.8),wood,table)
	for side in [-1,1]:
		hp.bx(Vector3(0,0.44,side*0.72),Vector3(1.9,0.05,0.26),wood,table)
		for sx in [-0.7,0.7]:
			hp.bx(Vector3(sx,0.37,side*0.42),Vector3(0.08,0.86,0.08),dark,table).rotation_degrees.x = side*-32
	hp.bx(Vector3(0.3,0.78,-0.12),Vector3(0.26,0.02,0.26),hp.flat("c9c4b2"),table)
	hp.bx(Vector3(-0.35,0.83,0.1),Vector3(0.09,0.12,0.09),hp.flat("8f3b32"),table)
	# The hand pump on its slab.
	var pump := Node3D.new()
	pump.position = foot(c,k,5.0,11.4)
	pump.rotation_degrees.y = 200
	hp.root.add_child(pump)
	var iron: Material = hp.flat("3f5a4b")
	hp.bx(Vector3(0,0.05,0),Vector3(1.7,0.12,1.4),hp.flat("8b897f"),pump)
	hp.bx(Vector3(0,0.55,0),Vector3(0.16,1.0,0.16),iron,pump)
	hp.bx(Vector3(0,1.1,0),Vector3(0.24,0.22,0.24),iron,pump)
	hp.bx(Vector3(0,0.96,0.24),Vector3(0.09,0.09,0.36),iron,pump)
	hp.bx(Vector3(0,0.86,0.40),Vector3(0.09,0.14,0.07),iron,pump)
	var handle := Node3D.new()
	handle.name = "PumpHandle"
	handle.position = Vector3(0,1.16,0)
	handle.rotation_degrees.x = -24
	pump.add_child(handle)
	hp.bx(Vector3(0,0,-0.42),Vector3(0.05,0.05,0.86),iron,handle)
	hp.bx(Vector3(0,0.2,0.56),Vector3(0.5,0.26,0.4),hp.flat("6b6f6c"),pump)
	c.set_meta("pump_handle",handle)
	c.spot("Water pump",foot(c,k,5.0,11.4,0.65),Vector3(1.0,1.3,1.0),"Fill water")
	c.spot("Tents",foot(c,k,-5.3,10.7,0.5),Vector3(3.6,1.2,2.6),"Search")
	# Site numbers, the board by the way in, a washing line.
	for spec in [["12",-3.2,7.3,-14.0],["14",7.2,8.7,18.0]]:
		var post := Node3D.new()
		post.position = foot(c,k,spec[1],spec[2])
		post.rotation_degrees.y = 180+spec[3]
		hp.root.add_child(post)
		hp.bx(Vector3(0,0.4,0),Vector3(0.12,0.8,0.12),dark,post)
		hp.bx(Vector3(0,0.72,0.07),Vector3(0.36,0.26,0.03),wood,post)
		words(spec[0],0.0056,"d8cfae",post,Vector3(0,0.72,0.092),0)
	var board := Node3D.new()
	board.position = foot(c,k,9.4,13.2)
	board.rotation_degrees.y = 206
	hp.root.add_child(board)
	for sx in [-0.8,0.8]: hp.bx(Vector3(sx,0.9,0),Vector3(0.12,1.8,0.12),dark,board)
	hp.bx(Vector3(0,1.4,0.03),Vector3(1.9,0.9,0.07),wood,board)
	hp.bx(Vector3(0,1.95,0),Vector3(2.3,0.1,0.5),dark,board)
	words("PINE CAMP\nQUIET AFTER 10",0.0055,"d8cfae",board,Vector3(-0.1,1.42,0.075),0)
	for sx in [6.6,9.6]: box(c,k,sx,10.0,0.85,Vector3(0.08,1.7,0.08),dark)
	var line: MeshInstance3D = hp.bx((foot(c,k,6.6,10.0,1.6)+foot(c,k,9.6,10.0,1.6))*0.5,Vector3(3.0,0.015,0.015),hp.flat("b7ae98"))
	line.rotation_degrees.z = rad_to_deg(atan2(c.terrain.height(k,9.6,10.0)-c.terrain.height(k,6.6,10.0),3.0))
	for spec in [[7.3,"8c5a55",0.62,0.7],[8.2,"5b6f7c",0.5,0.86],[8.95,"b3ab96",0.36,0.4]]:
		var shirt: MeshInstance3D = hp.bx(line.position+Vector3(spec[0]-8.1,-spec[3]*0.5,0),Vector3(spec[2],spec[3],0.02),hp.flat(spec[1]))
		shirt.rotation_degrees = Vector3(4,0,1.5)
	# Somebody else's fire, long cold.
	for i in 9:
		var a := TAU*i/9.0
		var st := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.12
		sm.height = 0.17
		sm.radial_segments = 6
		sm.rings = 3
		st.mesh = sm
		st.material_override = hp.flat(["6c6a63","5f5d57"][i%2])
		st.position = foot(c,k,7.4+cos(a)*0.55,7.0+sin(a)*0.55,0.05)
		hp.root.add_child(st)
	box(c,k,7.4,7.0,0.03,Vector3(0.5,0.05,0.08),hp.flat("231f1b"),Vector3(0,30,0))
	box(c,k,7.5,7.05,0.05,Vector3(0.44,0.05,0.07),hp.flat("2a2520"),Vector3(0,110,0))
	var trees: Array = []
	for row in 2:
		for i in 9: trees.append(Vector2(-19.0+i*4.7+r.randf_range(-1.1,1.1)+row*2.1,16.5+row*6.0+r.randf_range(-1.2,1.2)))
	trees.append_array([Vector2(-10.6,3.4),Vector2(-9.6,8.2),Vector2(11.4,5.4),Vector2(1.7,14.0),Vector2(-9.0,13.0)])
	c.trees_at(trees,7,11)
	c.scatter(["pine_boughs","fern","brown_mushrooms","dry_grass"],16,Rect2(-9,3,18,8))
	c.backdrop(preload("res://backdrops.gd").make("woods",9),80)
	c.branch(Vector3(-7.6,0,6.6)); c.branch(Vector3(5.2,0,8.2)); c.branch(Vector3(2.0,0,12.0))

# ---------- the car ----------

# One car per stop, if the place has one. In the lay-by it is the one that
# went through the rail; anywhere else it stands off to the side.
const WRECK := {
	"roadside":[-4.2,9.75,172.0,Vector3(9,0,-5),0.12],
	"lake":[9.2,3.4,38.0,Vector3(0,0,3),0.0],
	"mountains":[9.0,3.0,52.0,Vector3(0,0,-3),0.0],
	"house":[9.6,8.4,118.0,Vector3(0,0,2),0.0],
	"woods":[8.6,3.2,36.0,Vector3(2,0,4),0.0],
	"campground":[10.4,3.0,64.0,Vector3(0,0,-2),0.0]}
const PAINT := ["6b5a48","4c5d66","6f4038","5c6450","77715f"]

static func wreck(c) -> Node3D:
	var n := Node3D.new()
	n.name = "Wreck"
	c.root.add_child(n)
	n.hide()
	return n

static func park_wreck(c, n: Node3D, k: String, there: bool, stop: int) -> void:
	n.visible = there
	if not there: return
	var colour: String = PAINT[posmod(int(c.h.survival.run_salt)+stop*3,PAINT.size())]
	if n.get_meta("paint","") != colour:
		for old in n.get_children(): old.queue_free()
		var car: Node3D = c.h.v4.highway.car(colour,false)
		n.add_child(car)
		n.set_meta("paint",colour)
	var w: Array = WRECK.get(k,WRECK.woods)
	n.position = foot(c,k,w[0],w[1],w[4])
	n.rotation_degrees = Vector3(0,w[2],0)
	(n.get_child(n.get_child_count()-1) as Node3D).rotation_degrees = w[3]
