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
		if not gone: c.fit(hp.root,"rail",foot(c,k,x,12.0),180.0).position.x = x+2.0
		x += 2.0
	box(c,k,-5.9,11.5,0.42,Vector3(1.9,0.2,0.05),steel,Vector3(0,52,-14))
	box(c,k,-2.1,11.45,0.34,Vector3(1.5,0.2,0.05),steel,Vector3(0,-46,16))
	box(c,k,-3.4,11.1,0.14,Vector3(0.13,0.8,0.13),dull,Vector3(74,20,0))
	# What people throw out of windows, and what they leave when they hurry.
	var bag: Material = hp.flat("25282a")
	for spec in [[2.6,9.0,0.44],[3.3,9.3,0.36],[2.9,9.8,0.32]]:
		c.fit(hp.root,"bag",foot(c,k,spec[0],spec[1]),spec[0]*90.0,spec[2]*2.1)
	c.fit(hp.root,"tyres",foot(c,k,4.9,9.4),14.0,0.95)
	c.fit(hp.root,"sofa2",foot(c,k,6.6,8.9),200.0,1.0,{"cloth":"7f7a6c"}).rotation_degrees.z = 4.0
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
	c.fit(hp.root,"tent",foot(c,k,-6.2,10.9),158.0,0.95,{"canvas":"6f8892"})
	c.fit(hp.root,"tent_down",foot(c,k,-3.7,11.7),150.0,0.95,{"canvas":"b9743f","canvas2":"b9743f"})
	# Things that were being carried out.
	c.fit(hp.root,"suitcase",foot(c,k,-4.9,9.5),24.0)
	c.fit(hp.root,"cooler",foot(c,k,-6.9,9.2),162.0)
	c.fit(hp.root,"bedroll",foot(c,k,-5.5,8.9,0.01),64.0,0.95,{"cloth":"6d7a5a"})
	c.fit(hp.root,"heap",foot(c,k,-4.1,9.1),10.0)
	for i in 5: box(c,k,-5.2+r.randf_range(-1.4,1.2),9.0+r.randf_range(-0.6,0.9),0.05,Vector3(0.07,0.1,0.07),hp.flat(["8f3b32","c1b9a2","6f8791"][i%3]),Vector3(90 if i%2 else 0,r.randf_range(0,180),0))
	# A table with benches, a pot still on it.
	var table: Node3D = c.fit(hp.root,"picnic",foot(c,k,-0.6,9.4),14.0)
	c.fit(table,"pot",Vector3(0.3,0.76,-0.12),70.0)
	# The hand pump on its slab.
	var pump := Node3D.new()
	pump.position = foot(c,k,5.0,11.4)
	pump.rotation_degrees.y = 200
	hp.root.add_child(pump)
	c.fit(pump,"pump",Vector3.ZERO)
	var handle := Node3D.new()
	handle.name = "PumpHandle"
	handle.position = Vector3(0,1.16,0)
	handle.rotation_degrees.x = -24
	pump.add_child(handle)
	c.fit(handle,"pump_handle",Vector3.ZERO)
	c.set_meta("pump_handle",handle)
	c.spot("Water pump",foot(c,k,5.0,11.4,0.65),Vector3(1.0,1.3,1.0),"Fill water")
	c.spot("Tents",foot(c,k,-5.3,10.7,0.5),Vector3(3.6,1.2,2.6),"Search")
	# Site numbers, the board by the way in, a washing line.
	for spec in [["12",-3.2,7.3,-14.0],["14",7.2,8.7,18.0]]:
		var post := Node3D.new()
		post.position = foot(c,k,spec[1],spec[2])
		post.rotation_degrees.y = 180+spec[3]
		hp.root.add_child(post)
		c.fit(post,"site_post",Vector3.ZERO)
		words(spec[0],0.0056,"d8cfae",post,Vector3(0,0.72,0.092),0)
	var board := Node3D.new()
	board.position = foot(c,k,9.4,13.2)
	board.rotation_degrees.y = 206
	hp.root.add_child(board)
	c.fit(board,"board",Vector3.ZERO)
	words("PINE CAMP\nQUIET AFTER 10",0.0055,"d8cfae",board,Vector3(-0.1,1.42,0.075),0)
	c.fit(hp.root,"washing",foot(c,k,8.1,10.0),0.0)
	# Somebody else's fire, long cold.
	c.fit(hp.root,"fire_ring",foot(c,k,7.4,7.0),50.0)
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
