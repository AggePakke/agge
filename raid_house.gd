extends "res://house_phase.gd"
# Still Here v69 (Agge): a house on the way, found now and then on a day out.
# Thirty seconds inside. One to three of the dead are in there with you and
# they come when they hear you. You hold what you packed: a crowbar or a
# hatchet knocks one to the floor, a knife or a saw only buys a moment.
# Never the same house twice (we're running from a horde): the rooms, what's
# in them and where it lies are rolled new each time.
#
# Reuses the opening house's kit (materials, walls, windows, item sprites,
# the zombie model and its sounds) but builds a small house of its own.

const RAID_ORIGIN := Vector3(-400,0,0)
const RW := 4.2            # room size
const RAID_TIME := 42.0     # v0.95: there is time to hide, and no more than that
const BASE_SLOTS := 3

var pack: Array = []
var slots := BASE_SLOTS
var cols := 3
var rows := 2
var rooms := {}            # Vector2i -> type
var ways := {}            # "a|b" -> true (open passage between cells)
var locked := ""           # edge key of the one locked door, if any
var locked_body: StaticBody3D
var locked_leaf: MeshInstance3D
var entry := Vector2i.ZERO
var exit_at := Vector3.ZERO
var zombies: Array = []
const Dress := preload("res://house_dress.gd")
var panes: Array = []     # [middle, normal] of every window
var tale := ""            # who lived here (house_dress.STORIES)
var dim := {}              # rooms without a window: Vector2i -> true
var gmin := Vector2(-0.5,-0.5)
var gsize := Vector2i.ZERO
var held_model: Node3D
var light_model: Node3D
var weapon_label := ""
var swing := 0.0
var swing_cd := 0.0
var grabs := 0
var hurt := 0
var downed := 0
var dropped: Array = []
var lost_gear: Array = []
var wound := false
var bitten := false
var weapon_hits := 0
var dog_used := false
var result := {}
var running := false
var red: ColorRect
var saved_cull := 0
var env_saved := {}
signal finished

# ---------------------------------------------------------------- setup

func setup(host) -> void:
	h = host
	rng.randomize()
	font = load("res://fonts/PixelifySans.ttf")
	tex = load("res://textures.gd")
	view_tex = load("res://art/forrude.png") as Texture2D
	build_materials()
	build_raid_overlay()

func clear_house() -> void:
	view_tex = h.stage.load_picture("frost_forrude" if h.survival.seasons.winter else "forrude")
	if root != null and is_instance_valid(root):
		root.queue_free()
	root = Node3D.new()
	root.name = "RaidHouse"
	root.position = RAID_ORIGIN
	h.world.add_child(root)
	pickups.clear()
	held.clear()
	stowed.clear()
	zombies.clear()
	surfaces.clear()
	rooms.clear()
	ways.clear()
	locked = ""
	locked_body = null
	focus = null
	hideouts.clear()
	hidden_in = null
	hide_moving = false
	soft.clear()
	hard.clear()
	tipping.clear()
	dim.clear()
	panes.clear()
	gasp = null
	eye_now = EYE
	doors.setup(self)

# ---------------------------------------------------------------- layout

func key_of(a: Vector2i, b: Vector2i) -> String:
	var p := [a,b]
	p.sort_custom(func(x,y): return x.x*10+x.y < y.x*10+y.y)
	return "%d,%d|%d,%d" % [p[0].x,p[0].y,p[1].x,p[1].y]

func plan_rooms() -> void:
	cols = 3 if rng.randf() < 0.6 else 2
	rows = 2
	entry = Vector2i(rng.randi_range(0,cols-1),0)
	var kinds := ["kitchen","living","bedroom","bath","pantry","bedroom"]
	kinds.shuffle()
	var i := 0
	for c in cols:
		for r in rows:
			var cell := Vector2i(c,r)
			if cell == entry: rooms[cell] = "hall"
			else:
				rooms[cell] = kinds[i % kinds.size()]
				i += 1
	# A kitchen always; the house would be strange without one.
	if not "kitchen" in rooms.values():
		for cell in rooms:
			if cell != entry:
				rooms[cell] = "kitchen"
				break
	# And a bedroom: a bed to crawl under when they come.
	if not "bedroom" in rooms.values():
		for cell in rooms:
			if cell != entry and rooms[cell] != "kitchen":
				rooms[cell] = "bedroom"
				break
	# Doors: a random tree from the entry, plus one extra loop now and then.
	var seen := {entry:true}
	var edge_list := []
	var frontier := [entry]
	while seen.size() < rooms.size():
		var from: Vector2i = frontier[rng.randi_range(0,frontier.size()-1)]
		var dirs := [Vector2i(1,0),Vector2i(-1,0),Vector2i(0,1),Vector2i(0,-1)]
		dirs.shuffle()
		var grew := false
		for d in dirs:
			var to: Vector2i = from+d
			if rooms.has(to) and not seen.has(to):
				seen[to] = true
				frontier.append(to)
				ways[key_of(from,to)] = true
				edge_list.append([from,to])
				grew = true
				break
		if not grew: frontier.erase(from)
	if rng.randf() < 0.5:
		for c in cols:
			for r in rows:
				var a := Vector2i(c,r)
				for d in [Vector2i(1,0),Vector2i(0,1)]:
					var b: Vector2i = a+d
					if rooms.has(b) and not ways.has(key_of(a,b)) and rng.randf() < 0.3:
						ways[key_of(a,b)] = true
	# One room behind a locked door (a leaf room, never the hall): the
	# pantry with the good stuff. A crowbar or a hatchet opens it.
	for cell in rooms:
		if cell == entry: continue
		var links := []
		for k in ways:
			if k.contains("%d,%d" % [cell.x,cell.y]): links.append(k)
		if links.size() == 1 and rng.randf() < 0.55:
			locked = links[0]
			if rooms[cell] == "bedroom" and rooms.values().count("bedroom") < 2 or rooms[cell] == "kitchen": 
				locked = ""
				continue
			rooms[cell] = "pantry"
			break

func room_mat(kind: String) -> Material:
	match kind:
		"kitchen": return mats.kitchen
		"living": return mats.living
		"bedroom": return mats.bed
		"bath": return mats.bath
		"pantry": return mats.utility
	return mats.hall

func cell_origin(c: Vector2i) -> Vector3:
	return Vector3(c.x*RW,0,c.y*RW)

func build_raid_house() -> void:
	Dress.colours(self)
	tale = Dress.STORIES[rng.randi()%Dress.STORIES.size()]
	pane_tint = Color(0.92,0.96,1.0) if not h.night else Color(0.26,0.31,0.46)
	var w := cols*RW
	var d := rows*RW
	bx(Vector3(w*0.5,-0.05,d*0.5),Vector3(w+0.4,0.1,d+0.4),mats.floor)
	bx(Vector3(w*0.5,WALL_H+0.05,d*0.5),Vector3(w+0.4,0.1,d+0.4),mats.ceiling)
	for cell in rooms:
		var o := cell_origin(cell)
		var kind: String = rooms[cell]
		var mat := room_mat(kind)
		dim[cell] = true
		if kind == "bath" or kind == "pantry":
			bx(o+Vector3(RW*0.5,-0.04,RW*0.5),Vector3(RW-0.1,0.1,RW-0.1),mats.tile_floor if kind == "bath" else mats.concrete)
		# Each room builds its own face of every wall; shared walls end up
		# with a finish on both sides.
		for side in ["s","n","w","e"]:
			var nb: Vector2i = cell + {"s":Vector2i(0,-1),"n":Vector2i(0,1),"w":Vector2i(-1,0),"e":Vector2i(1,0)}[side]
			var outer := not rooms.has(nb)
			var gaps := []
			if not outer and ways.has(key_of(cell,nb)): gaps = [[1.6,2.6]]
			if outer and side == "s" and cell == entry: gaps = [[1.6,2.6]]
			var t := 0.14 if outer else 0.07
			var inset := t*0.5 if not outer else -0.0
			match side:
				"s": wall_x(o.z+inset,o.x,o.x+RW,gaps.map(func(g): return [o.x+g[0],o.x+g[1]]),mat,t)
				"n": wall_x(o.z+RW-inset,o.x,o.x+RW,gaps.map(func(g): return [o.x+g[0],o.x+g[1]]),mat,t)
				"w": wall_z(o.x+inset,o.z,o.z+RW,gaps.map(func(g): return [o.z+g[0],o.z+g[1]]),mat,t)
				"e": wall_z(o.x+RW-inset,o.z,o.z+RW,gaps.map(func(g): return [o.z+g[0],o.z+g[1]]),mat,t)
			if not gaps.is_empty() and (side == "s" or side == "w"):
				if side == "s": jambs_x(o.z,[o.x+1.6,o.x+2.6],0.14)
				else: jambs_z(o.x,[o.z+1.6,o.z+2.6],0.14)
			# A window on outer walls, except the bath and the pantry.
			if outer and kind != "bath" and kind != "pantry" and gaps.is_empty() and rng.randf() < 0.85:
				var wspec: Array = {"n":[Vector3(o.x+RW*0.5,1.45,o.z+RW-0.08),Vector3(0,0,-1)],"w":[Vector3(o.x+0.08,1.45,o.z+RW*0.5),Vector3(1,0,0)],"e":[Vector3(o.x+RW-0.08,1.45,o.z+RW*0.5),Vector3(-1,0,0)]}.get(side,[])
				if not wspec.is_empty():
					window(wspec[0],wspec[1],1.1,mats.towel)
					light_shaft(wspec[0],wspec[1])
					dim.erase(cell)
					panes.append(wspec)
		skirting(o.x+0.07,o.z+0.07,o.x+RW-0.07,o.z+RW-0.07)
		furnish(cell,kind)
		clutter(cell,kind)
		Dress.room(self,cell,kind)
		room_life(cell,kind)
		# Gray daylight through dirty glass; no power.
		var l := OmniLight3D.new()
		l.position = o+Vector3(RW*0.5,2.3,RW*0.5)
		l.light_color = Color("c2c4b8") if not dim.has(cell) else Color("7f8aa0")
		l.light_energy = 0.42 if dim.has(cell) else 1.15
		l.omni_range = 4.4
		l.shadow_enabled = false
		root.add_child(l)
	# The front door stands open behind you; daylight in the frame.
	var eo := cell_origin(entry)
	exit_at = eo+Vector3(2.1,0,0.0)
	var glow := StandardMaterial3D.new()
	glow.albedo_color = Color("d8dccf")
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bx(eo+Vector3(2.1,DOOR_H*0.5,-0.12),Vector3(1.0,DOOR_H,0.02),glow)
	door_leaf_open(eo+Vector3(1.6,0,0.0))
	if locked != "": build_locked_door()
	hang_doors()
	Dress.story(self,tale)

# v0.95: most ways between the rooms have a door, and some of them are shut.
# The leaf always opens towards the empty side of the wall.
func hang_doors() -> void:
	for k in ways:
		if k == locked or rng.randf() < 0.2: continue
		var two: PackedStringArray = k.split("|")
		var a := Vector2i(int(two[0].split(",")[0]),int(two[0].split(",")[1]))
		var b := Vector2i(int(two[1].split(",")[0]),int(two[1].split(",")[1]))
		var open: bool = rng.randf() < 0.6
		if a.x != b.x: doors.add(Vector3(maxi(a.x,b.x)*RW,0,a.y*RW+1.6),Vector3(0,0,1),Vector3(1,0,0) if rooms[Vector2i(maxi(a.x,b.x),a.y)] != "pantry" else Vector3(-1,0,0),1.0,open)
		else: doors.add(Vector3(a.x*RW+1.6,0,maxi(a.y,b.y)*RW),Vector3(1,0,0),Vector3(0,0,1),1.0,open)

func has_way(cell: Vector2i, to: Vector2i) -> bool: return ways.has(key_of(cell,cell+to))

# v69 (Agge: Codex' look in the new scenes too). Cold light falls through the
# dirty glass as a pale shaft with dust turning in it, a dead lamp hangs from
# the ceiling, and the walls keep the family's pictures. Nothing here moves
# except the dust.
func light_shaft(at: Vector3, normal: Vector3) -> void:
	var spot := SpotLight3D.new()
	spot.light_color = Color("d9dccb")
	spot.light_energy = 4.2
	spot.spot_range = 5.5
	spot.spot_angle = 40.0
	spot.shadow_enabled = false
	root.add_child(spot)
	spot.global_position = at + normal*0.1 + Vector3(0,0.35,0)
	spot.look_at(at + normal*2.4 + Vector3(0,-1.45,0),Vector3.UP)
	# The shaft itself: two crossed, faint, unshaded planes.
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.albedo_color = Color(0.80,0.80,0.68,0.10)
	var holder := Node3D.new()
	root.add_child(holder)
	holder.global_position = at + normal*1.0 + Vector3(0,-0.55,0)
	holder.look_at(holder.global_position + normal,Vector3.UP)
	holder.rotate_object_local(Vector3.RIGHT,deg_to_rad(-38))
	for r in [0.0,90.0]:
		var q := MeshInstance3D.new()
		var pm := QuadMesh.new()
		pm.size = Vector2(1.0,2.2)
		q.mesh = pm
		q.material_override = mat
		q.rotation_degrees = Vector3(90,0,r)
		holder.add_child(q)
	var dust := CPUParticles3D.new()
	dust.amount = 40
	dust.lifetime = 6.0
	dust.preprocess = 6.0
	dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	dust.emission_box_extents = Vector3(0.5,0.6,0.5)
	dust.direction = Vector3(0,1,0)
	dust.spread = 180.0
	dust.gravity = Vector3(0,-0.01,0)
	dust.initial_velocity_min = 0.01
	dust.initial_velocity_max = 0.04
	dust.scale_amount_min = 0.6
	dust.scale_amount_max = 1.0
	var dm := QuadMesh.new()
	dm.size = Vector2(0.012,0.012)
	var dmat := StandardMaterial3D.new()
	dmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dmat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	dmat.albedo_color = Color(0.85,0.88,0.95,0.55)
	dmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	dm.material = dmat
	dust.mesh = dm
	root.add_child(dust)
	dust.global_position = at + normal*0.9 + Vector3(0,-0.5,0)

func room_life(cell: Vector2i, kind: String) -> void:
	var o := cell_origin(cell)
	# A dead ceiling lamp: cord, shade.
	bx(o+Vector3(RW*0.5,WALL_H-0.1,RW*0.5),Vector3(0.02,0.2,0.02),mats.metal)
	var shade := cyl(o+Vector3(RW*0.5,WALL_H-0.24,RW*0.5),0.15,0.12,flat_mat(Color("8f8672")))
	(shade.mesh as CylinderMesh).top_radius = 0.06
	if kind in ["bath","pantry","kitchen"]: return
	var corner := func() -> float: return rng.randf_range(0.45,1.15) if rng.randf() < 0.5 else rng.randf_range(3.0,3.6)
	# Pictures on the walls, crooked, some fallen.
	for i in rng.randi_range(1,2):
		var wall := rng.randi_range(0,1)
		var pos := o + (Vector3(corner.call(),1.6,RW-0.09) if wall == 0 else Vector3(0.09,1.6,corner.call()))
		var fw := rng.randf_range(0.28,0.5)
		var fh := rng.randf_range(0.3,0.45)
		var size := Vector3(fw,fh,0.03) if wall == 0 else Vector3(0.03,fh,fw)
		var frame := bx(pos,size,mats.trim if rng.randf() < 0.5 else mats.wood)
		frame.rotation_degrees.z = rng.randf_range(-6,6) if wall == 0 else 0.0
		frame.rotation_degrees.x = rng.randf_range(-6,6) if wall == 1 else 0.0
		var inner := size*0.8
		if wall == 0: inner.z = 0.01
		else: inner.x = 0.01
		var canvas := bx(pos + (Vector3(0,0,-0.02) if wall == 0 else Vector3(0.02,0,0)),inner,flat_mat(Color.from_hsv(rng.randf(),0.25,rng.randf_range(0.25,0.45))))
		canvas.rotation_degrees = frame.rotation_degrees

func door_leaf_open(hinge: Vector3) -> void:
	var leaf := bx(hinge+Vector3(0.05,DOOR_H*0.5,0.45),Vector3(0.05,DOOR_H-0.02,0.92),mats.door)
	leaf.rotation_degrees.y = 0

# v69b: no two houses alike. Things people left behind in a hurry: a chair on
# its side, boxes half packed, papers, a rug. Nothing here blocks the way.
func flat_mat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.95
	return m

func clutter(cell: Vector2i, kind: String) -> void:
	var o := cell_origin(cell)
	var mid := o + Vector3(RW*0.5,0,RW*0.5)
	var off := func() -> Vector3: return Vector3(rng.randf_range(-0.9,0.9),0,rng.randf_range(-0.9,0.9))
	# A rug, any colour the seventies allowed.
	if kind in ["living","bedroom","hall"] and rng.randf() < 0.6:
		var rug := bx(mid+off.call()*0.4+Vector3(0,0.006,0),Vector3(rng.randf_range(1.1,1.6),0.01,rng.randf_range(0.8,1.2)),flat_mat([Color("6b3b2e"),Color("3f5446"),Color("5a4a6a"),Color("7a6440")][rng.randi()%4]))
		rug.rotation.y = rng.randf_range(-0.3,0.3)
		soft.append(Rect2(rug.position.x-0.6,rug.position.z-0.45,1.2,0.9))
	# A chair knocked over.
	if kind in ["kitchen","living","hall"] and rng.randf() < 0.55:
		var chair := Node3D.new()
		chair.position = mid + off.call() + Vector3(0,0.22,0)
		chair.rotation = Vector3(0,rng.randf()*TAU,PI*0.5)
		root.add_child(chair)
		bx(Vector3.ZERO,Vector3(0.42,0.04,0.42),mats.wood,chair)
		bx(Vector3(0,0.24,-0.19),Vector3(0.42,0.48,0.04),mats.wood,chair)
		for p in [Vector2(-0.18,-0.18),Vector2(0.18,-0.18),Vector2(-0.18,0.18),Vector2(0.18,0.18)]:
			bx(Vector3(p.x,-0.2,p.y),Vector3(0.04,0.4,0.04),mats.wood,chair)
	# Boxes, half packed and left.
	if rng.randf() < 0.45:
		var at: Vector3 = mid + off.call()
		var card := flat_mat(Color("9c7a52"))
		var n := rng.randi_range(1,3)
		for i in n:
			var b := bx(at+Vector3(rng.randf_range(-0.08,0.08),0.16+i*0.3,rng.randf_range(-0.08,0.08)),Vector3(0.45,0.3,0.36),card)
			b.rotation.y = rng.randf_range(-0.4,0.4)
	if kind in ["bath","pantry","kitchen"]: hard.append(Rect2(o.x,o.z,RW,RW))
	# Bottles and tins on the floor, just where you would rather walk.
	if kind != "hall" and rng.randf() < 0.42: stand_bottles(mid+off.call()*0.8+Vector3(0,0.01,0),rng.randf() < 0.5)
	# Papers on the floor.
	if rng.randf() < 0.7:
		var paper := flat_mat(Color("d8d2c0"))
		for i in rng.randi_range(2,5):
			var s := bx(mid+off.call()+Vector3(0,0.004,0),Vector3(0.21,0.003,0.29),paper)
			s.rotation.y = rng.randf()*TAU

func build_locked_door() -> void:
	var parts := locked.split("|")
	var a := Vector2i(int(parts[0].split(",")[0]),int(parts[0].split(",")[1]))
	var b := Vector2i(int(parts[1].split(",")[0]),int(parts[1].split(",")[1]))
	var at: Vector3
	var size: Vector3
	if a.x != b.x:
		at = Vector3(maxi(a.x,b.x)*RW,DOOR_H*0.5,a.y*RW+2.1)
		size = Vector3(0.06,DOOR_H-0.02,1.0)
	else:
		at = Vector3(a.x*RW+2.1,DOOR_H*0.5,maxi(a.y,b.y)*RW)
		size = Vector3(1.0,DOOR_H-0.02,0.06)
	locked_leaf = bx(at,size,mats.door)
	bx(at+Vector3(0.0,-0.05,0.0)+(Vector3(0.05,0,0.3) if a.x != b.x else Vector3(0.3,0,0.05)),Vector3(0.05,0.05,0.05),mats.metal)
	# v69b: you can see it's locked before you try it: a chain across the
	# door and a padlock.
	var chain := flat_mat(Color("6d6a64"))
	chain.metallic = 0.6
	var out_n := Vector3(1,0,0) if a.x != b.x else Vector3(0,0,1)
	for side in [-1.0,1.0]:
		var c := bx(at+out_n*0.045*side+Vector3(0,-0.1,0),Vector3(0.02,0.02,0.95) if a.x != b.x else Vector3(0.95,0.02,0.02),chain)
		c.rotation = Vector3(0.35 if a.x != b.x else 0,0,0.35 if a.x == b.x else 0)
		var c2 := bx(at+out_n*0.045*side+Vector3(0,-0.1,0),Vector3(0.02,0.02,0.95) if a.x != b.x else Vector3(0.95,0.02,0.02),chain)
		c2.rotation = Vector3(-0.35 if a.x != b.x else 0,0,-0.35 if a.x == b.x else 0)
		bx(at+out_n*0.06*side+Vector3(0,-0.1,0),Vector3(0.07,0.09,0.07),flat_mat(Color("b08a3a")))
	locked_body = StaticBody3D.new()
	locked_body.collision_layer = 2
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	locked_body.position = at
	locked_body.add_child(shape)
	root.add_child(locked_body)

# Furniture in the corners (door gaps are always mid-wall), with flat tops
# remembered as surfaces for things to lie on.
func furnish(cell: Vector2i, kind: String) -> void:
	var o := cell_origin(cell)
	var tag := "%d_%d" % [cell.x,cell.y]
	match kind:
		"kitchen":
			solid(o+Vector3(0.75,0.45,RW-0.38),Vector3(1.4,0.9,0.6),mats.white)
			bx(o+Vector3(0.75,0.92,RW-0.38),Vector3(1.44,0.04,0.64),mats.counter)
			surface(tag+"_counter",o+Vector3(0.75,0.94,RW-0.38),1.3,0.5)
			solid(o+Vector3(RW-0.45,0.9,RW-0.42),Vector3(0.72,1.8,0.66),mats.enamel)
			surface(tag+"_fridge",o+Vector3(RW-0.45,1.81,RW-0.42),0.6,0.5)
			solid(o+Vector3(0.45,0.74,0.75),Vector3(0.8,0.04,0.8),mats.wood)
			blocker(o+Vector3(0.45,0.37,0.75),Vector3(0.8,0.74,0.8))
			for p in [Vector2(0.12,0.42),Vector2(0.78,0.42),Vector2(0.12,1.08),Vector2(0.78,1.08)]:
				bx(o+Vector3(p.x,0.36,p.y),Vector3(0.05,0.72,0.05),mats.wood)
			surface(tag+"_table",o+Vector3(0.45,0.765,0.75),0.7,0.7)
		"living":
			# Along the wall without a door, so nothing stands in a doorway.
			var up := not has_way(cell,Vector2i(0,1))
			var sz := RW-0.5 if up else 0.5
			var fw := -1.0 if up else 1.0
			solid(o+Vector3(1.0,0.25,sz),Vector3(1.7,0.5,0.8),mats.sofa)
			bx(o+Vector3(1.0,0.60,sz-0.30*fw),Vector3(1.7,0.7,0.2),mats.sofa)
			for ax in [0.22,1.78]: bx(o+Vector3(ax,0.40,sz),Vector3(0.16,0.72,0.8),mats.sofa)
			for cx in [0.66,1.34]: bx(o+Vector3(cx,0.53,sz+0.06*fw),Vector3(0.64,0.10,0.6),mats.armchair)
			surface(tag+"_sofa",o+Vector3(1.0,0.59,sz+0.06*fw),1.2,0.4)
			solid(o+Vector3(RW-0.28,0.9,0.85),Vector3(0.4,1.8,1.3),mats.wood)
			for y in [0.45,1.05,1.6]:
				bx(o+Vector3(RW-0.28,y,0.85),Vector3(0.42,0.03,1.32),mats.trim)
				surface(tag+"_shelf%d" % int(y*10),o+Vector3(RW-0.48,y+0.02,0.85),0.12,1.1)
			solid(o+Vector3(RW-1.2,0.2,RW-1.1),Vector3(0.9,0.4,0.6),mats.wood)
			surface(tag+"_coffee",o+Vector3(RW-1.2,0.41,RW-1.1),0.8,0.5)
		"bedroom":
			# The bed stands along the wall without a door, on legs: there is
			# room for you under it.
			var north := not has_way(cell,Vector2i(0,1))
			var bz := RW-0.78 if north else 0.78
			var face := -1.0 if north else 1.0
			blocker(o+Vector3(1.1,0.3,bz),Vector3(2.0,0.6,1.36))
			bx(o+Vector3(1.1,0.40,bz),Vector3(2.0,0.10,1.36),mats.wood)
			bx(o+Vector3(1.1,0.53,bz),Vector3(1.94,0.18,1.30),mats.white)
			bx(o+Vector3(1.35,0.60,bz+0.02*face),Vector3(1.4,0.10,1.36),mats.duvet)
			bx(o+Vector3(0.38,0.66,bz),Vector3(0.36,0.10,0.9),mats.white)
			bx(o+Vector3(0.11,0.62,bz),Vector3(0.07,0.9,1.36),mats.wood)
			for lx in [0.2,2.0]:
				for lz in [-0.6,0.6]: bx(o+Vector3(lx,0.18,bz+lz),Vector3(0.08,0.36,0.08),mats.wood)
			surface(tag+"_bed",o+Vector3(1.4,0.66,bz),1.1,0.9)
			hiding_place(o+Vector3(1.2,0,bz+1.03*face),o+Vector3(1.2,0.20,bz+0.1*face),0.0 if north else 180.0,"under the bed")
			solid(o+Vector3(2.36,0.28,RW-0.3 if north else 0.3),Vector3(0.4,0.56,0.4),mats.wood)
			surface(tag+"_stand",o+Vector3(2.36,0.57,RW-0.3 if north else 0.3),0.3,0.3)
			solid(o+Vector3(RW-0.35,0.45,0.75),Vector3(0.5,0.9,1.1),mats.wood)
			surface(tag+"_dresser",o+Vector3(RW-0.35,0.91,0.75),0.4,1.0)
		"bath":
			var far := not has_way(cell,Vector2i(0,1))
			solid(o+Vector3(0.96,0.3,RW-0.46 if far else 0.46),Vector3(1.7,0.6,0.75),mats.enamel)
			bx(o+Vector3(0.96,0.605,RW-0.46 if far else 0.46),Vector3(1.5,0.01,0.55),mats.black)
			solid(o+Vector3(RW-0.35,0.42,RW-0.6),Vector3(0.5,0.84,0.8),mats.white)
			surface(tag+"_sink",o+Vector3(RW-0.35,0.85,RW-0.6),0.4,0.7)
			solid(o+Vector3(RW-0.25,1.5,0.7),Vector3(0.18,0.6,0.6),mats.white)
			surface(tag+"_cabinet",o+Vector3(RW-0.25,1.81,0.7),0.14,0.5)
		"pantry":
			for side in [0.3,RW-0.3]:
				solid(o+Vector3(side,1.0,1.0),Vector3(0.45,0.04,1.4),mats.metal)
				solid(o+Vector3(side,0.45,1.0),Vector3(0.45,0.04,1.4),mats.metal)
				for z in [0.32,1.68]: bx(o+Vector3(side,0.75,z),Vector3(0.04,1.5,0.04),mats.metal)
				surface(tag+"_rack%d_hi" % int(side*10),o+Vector3(side,1.03,1.0),0.35,1.25)
				surface(tag+"_rack%d_lo" % int(side*10),o+Vector3(side,0.48,1.0),0.35,1.25)
			solid(o+Vector3(RW-0.4,0.45,RW-0.45),Vector3(0.6,0.9,0.6),mats.wood)
			surface(tag+"_crate",o+Vector3(RW-0.4,0.91,RW-0.45),0.5,0.5)
		_:
			solid(o+Vector3(0.35,0.4,RW-0.7),Vector3(0.45,0.8,0.9),mats.wood)
			surface(tag+"_bench",o+Vector3(0.35,0.81,RW-0.7),0.35,0.8)
			bx(o+Vector3(RW-0.2,1.6,RW-0.6),Vector3(0.06,0.06,0.8),mats.metal)
			# The coat cupboard by the front door: slats, and room for one.
			solid(o+Vector3(RW-0.38,1.05,0.72),Vector3(0.6,2.1,1.0),mats.wood)
			bx(o+Vector3(RW-0.69,1.05,0.72),Vector3(0.02,1.96,0.02),mats.trim)
			for y in 9: bx(o+Vector3(RW-0.69,0.4+y*0.19,0.72),Vector3(0.015,0.03,0.84),mats.trim)
			hiding_place(o+Vector3(RW-1.1,0,0.72),o+Vector3(RW-0.5,1.42,0.72),90.0,"the coat cupboard")

# ---------------------------------------------------------------- what lies around

const ROOM_LOOT := {
	"kitchen":["Canned food","Sardines","Jam","Peaches","Matches","Water can","Empty bottle"],
	"pantry":["Canned food","Field ration","Peaches","Water can","Water can","Batteries","Tape","Canned food"],
	"bath":["Medicine","Bandages","Medkit","Medicine"],
	"bedroom":["Emergency blanket","Batteries","Medicine","Water bottle"],
	"living":["Batteries","Tape","Matches","Jam","Emergency blanket"],
	"hall":["Tape","Batteries","Empty bottle"],
}
const FINDABLE_GEAR := ["Hatchet","Crowbar","Rope","Pocketknife","Water filter","Binoculars","Snare","Hand saw","Water bladder","Pot","Bucket"]

func spread_items() -> void:
	var rich: float = 1.0
	if h.survival != null and h.survival.place != null: rich = clampf(h.survival.place.richness(),0.5,1.3)
	for cell in rooms:
		var kind: String = rooms[cell]
		var pool: Array = ROOM_LOOT.get(kind,[])
		var tops := []
		for name in surfaces:
			if name.begins_with("%d_%d_" % [cell.x,cell.y]): tops.append(name)
		if tops.is_empty() or pool.is_empty(): continue
		var n := int(round(rng.randf_range(1.0,2.6)*rich)) + (2 if kind == "pantry" else 0)
		for i in n:
			put_on(tops[rng.randi_range(0,tops.size()-1)],pool[rng.randi_range(0,pool.size()-1)])
	# Now and then a tool you don't have, somewhere in the house.
	if h.survival != null and rng.randf() < 0.45:
		var options := FINDABLE_GEAR.filter(func(l): return not h.survival.gear.has(l) and h.survival.gear.area_for(l) != null)
		if not options.is_empty():
			var names := surfaces.keys()
			put_on(names[rng.randi_range(0,names.size()-1)],options[rng.randi_range(0,options.size()-1)])

func put_on(surface_name: String, label: String) -> void:
	var s: Array = surfaces[surface_name]
	for tries in 8:
		var foot: Vector3 = s[0]+Vector3(rng.randf_range(-s[1]*0.45,s[1]*0.45),0,rng.randf_range(-s[2]*0.45,s[2]*0.45))
		var free := true
		for a in pickups:
			if is_instance_valid(a) and (a.position as Vector3).distance_to(foot) < 0.22: free = false
		if free:
			add_pickup(label,foot)
			return

# Items are seen by the gray light of the house, no lamp math here.
func measure_light(area: Area3D) -> void:
	area.set_meta("lit",0.86)

# ---------------------------------------------------------------- the dead in the house

func cell_of(p: Vector3) -> Vector2i:
	return Vector2i(clampi(int((p.x-gmin.x)/CELL),0,gsize.x-1),clampi(int((p.z-gmin.y)/CELL),0,gsize.y-1))

func cell_pos(c: Vector2i) -> Vector2:
	return Vector2(gmin.x+(c.x+0.5)*CELL,gmin.y+(c.y+0.5)*CELL)

func indoors(p: Vector2) -> bool: return p.x > 0.1 and p.y > 0.1 and p.x < cols*RW-0.1 and p.y < rows*RW-0.1

func build_grid() -> void:
	grid = AStarGrid2D.new()
	gsize = Vector2i(int((cols*RW+1.0)/CELL),int((rows*RW+1.0)/CELL))
	grid.region = Rect2i(Vector2i.ZERO,gsize)
	grid.cell_size = Vector2.ONE
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	var space := root.get_world_3d().direct_space_state
	var probe := BoxShape3D.new()
	probe.size = Vector3(0.4,0.8,0.4)
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = probe
	q.collision_mask = 2
	var not_these: Array[RID] = []
	for d in doors.all:
		if is_instance_valid(d.body): not_these.append(d.body.get_rid())
	q.exclude = not_these
	for x in gsize.x:
		for y in gsize.y:
			var c := cell_pos(Vector2i(x,y))
			q.transform = Transform3D(Basis.IDENTITY,root.global_position+Vector3(c.x,0.6,c.y))
			if not indoors(c) or not space.intersect_shape(q,1).is_empty(): grid.set_point_solid(Vector2i(x,y),true)
	doors.learn_cells()

func spawn_zombies() -> void:
	var n := 1
	var day: int = h.day
	if rng.randf() < 0.45 + day*0.01: n += 1
	if day >= 12 and rng.randf() < 0.3 + day*0.008: n += 1
	if h.survival.hard(): n += 1
	n = mini(n,3)
	var far: Array = rooms.keys().filter(func(c): return c != entry)
	far.sort_custom(func(a,b): return (a-entry).length() > (b-entry).length())
	# v87: the fourteen dead from undead.gd, never the same one twice in a house.
	var undead = preload("res://undead.gd")
	for i in n:
		var cell: Vector2i = far[mini(i,far.size()-1)] if i < far.size() else far[0]
		# Not behind the locked door; nothing in there has moved for weeks.
		if locked != "" and locked.contains("%d,%d" % [cell.x,cell.y]) and rooms[cell] == "pantry":
			cell = far[(i+1) % far.size()]
		var parts: Dictionary = undead.make(rng,undead.LIFE) if undead.available() else preload("res://zombie_model.gd").new(self).build(rng.randi_range(0,2))
		var node: Node3D = parts.root
		parts.erase("root")
		var spot := cell_origin(cell)+Vector3(rng.randf_range(1.4,2.8),0,rng.randf_range(1.4,2.8))
		var c := cell_pos(free_cell(Vector2(spot.x,spot.z)))
		node.position = Vector3(c.x,0,c.y)
		node.rotation.y = rng.randf()*TAU
		root.add_child(node)
		var groan := AudioStreamPlayer3D.new()
		groan.stream = recorded_or("groan",groan_stream())
		groan.unit_size = 3.0
		groan.max_distance = 18.0
		groan.volume_db = -6.0
		groan.position = Vector3(0,1.6,0)
		node.add_child(groan)
		var z := {"node":node,"parts":parts,"stun":0.0,"down":false,"lunge":0.0,"recover":0.0,"step":rng.randf()*TAU,"groan":groan,"reach":0.0}
		z.brain = Stalker.new()
		# Most of them only stand there. One in three walks about.
		z.brain.setup(self,node,i,"wary" if rng.randf() < 0.34 else "doze")
		zombies.append(z)
		if z.brain.state == "doze" and parts.has("body") and rng.randf() < 0.45: sit_down(z,cell)
		elif parts.has("body") and i > 0 and day >= 8 and rng.randf() < 0.35:
			# v0.97: this one has only its arms left to walk with.
			parts.body.low = true
			z.brain.pace *= 0.62
			groan.position.y = 0.4

# Against a wall, in a corner where there is room for the legs.
func sit_down(z: Dictionary, cell: Vector2i) -> void:
	var o := cell_origin(cell)
	var tries := []
	for along in [0.7,1.0,3.2,3.5]:
		tries.append([Vector2(o.x+along,o.z+0.42),0.0])
		tries.append([Vector2(o.x+along,o.z+RW-0.42),PI])
		tries.append([Vector2(o.x+0.42,o.z+along),PI*0.5])
		tries.append([Vector2(o.x+RW-0.42,o.z+along),-PI*0.5])
	while not tries.is_empty():
		var one: Array = tries.pop_at(rng.randi()%tries.size())
		var ahead := Vector2(sin(one[1]),cos(one[1]))
		var room_ := true
		for k in [0.0,0.3,0.6,0.9]:
			for side in [-0.2,0.2]:
				if not free_at(one[0]+ahead*k+ahead.orthogonal()*side): room_ = false
		if not room_: continue
		z.node.position = Vector3(one[0].x,0,one[0].y)
		z.node.rotation.y = one[1]+PI
		z.brain.seated = true
		z.brain.was = one[0]
		z.brain.known = one[0]
		return

func stalkers() -> Array:
	return zombies.filter(func(z): return z.stun <= 0.0).map(func(z): return z.brain)

func crowd() -> Array: return zombies.map(func(z): return z.node.position)

func of(brain_value) -> Dictionary:
	for z in zombies:
		if z.brain == brain_value: return z
	return {}

func groan_of(who) -> AudioStreamPlayer3D: return of(who).get("groan")
func bangs(who) -> void:
	var z := of(who)
	if z.is_empty(): return
	if z.parts.has("body"):
		z.parts.body.pane = true
		z.parts.body.wood = true
		z.parts.body.bang()
func gets_up(who) -> float:
	voice(who,"wake")
	var z := of(who)
	return z.parts.body.rise() if z.parts.has("body") else 0.0
func caught(who) -> void:
	if not of(who).is_empty(): grabbed(of(who))
func found(who) -> void:
	if h.sound != null: h.sound.sting(-9.0)
	voice(who,"found")

func light_at(p: Vector2) -> float:
	var cell := Vector2i(clampi(int(p.x/RW),0,cols-1),clampi(int(p.y/RW),0,rows-1))
	return (0.32 if dim.has(cell) else 0.74)+(0.2 if "Flashlight" in pack else 0.0)

# Knocked back, but never into a wall or a table.
func shove(node: Node3D, way: Vector3, far: float) -> void:
	for i in int(far/0.1):
		var p: Vector3 = node.position+way*0.1
		if not free_at(Vector2(p.x,p.z)): return
		node.position = p

func update_zombies(delta: float) -> void:
	for z in zombies:
		var node: Node3D = z.node
		if z.stun > 0.0:
			z.stun -= delta
			z.brain.seated = false
			z.brain.rising = 0.0
			if z.parts.has("body"):
				var it = z.parts.body
				if z.down and not it.down: it.fall()
				elif z.down and z.stun <= 0.0:
					z.down = false
					z.stun = it.get_up()
				else: it.drive(delta,0.0)
			else:
				node.rotation_degrees.x = lerpf(node.rotation_degrees.x,-82.0 if z.down else -12.0,minf(1.0,delta*9.0))
				if z.stun <= 0.0: z.down = false
				animate(z,delta,false)
			if z.stun <= 0.0:
				# On its feet again, and it goes to where you were.
				z.brain.was = z.brain.at()
				z.brain.lunge = 0.0
				z.brain.recover = 0.0
				if hidden_in == null: z.brain.known = me()
				z.brain.go("investigate")
			continue
		node.rotation_degrees.x = lerpf(node.rotation_degrees.x,0.0,minf(1.0,delta*5.0))
		z.brain.update(delta)
		if phase == "leaving": return
		z.lunge = z.brain.lunge
		z.recover = z.brain.recover
		z.reach = z.brain.reach
		animate(z,delta,z.brain.speed > 0.05)

func animate(z: Dictionary, delta: float, moving: bool) -> void:
	z.step += delta*(3.4 if moving else 0.9)
	var s := sin(z.step)
	var c := cos(z.step)
	var w := 1.0 if moving else 0.0
	var p: Dictionary = z.parts
	if p.has("body"):
		if z.lunge > 0.0: p.body.lunge()
		p.body.mood = z.brain.mood()
		p.body.lift = z.brain.seated and z.brain.signed
		p.body.drive(delta,z.brain.speed if moving else 0.0,z.reach,z.brain.look)
		return
	(p.hips as Node3D).position.y = 0.92-absf(s)*0.03*w
	(p.torso as Node3D).rotation_degrees = Vector3(-20-3*absf(s)*w,-6*s*w,-6)
	(p.head as Node3D).rotation_degrees = Vector3(16+4*sin(z.step*0.6),8*sin(z.step*0.31),-14+6*s)
	(p.jaw as Node3D).rotation_degrees.x = -10-12*absf(sin(z.step*0.8))
	(p.leg_l as Node3D).rotation_degrees.x = -32*s*w
	(p.shin_l as Node3D).rotation_degrees.x = -maxf(0.0,42*s)*w-4
	(p.leg_r as Node3D).rotation_degrees = Vector3(14+12*s*w,-12,6)
	(p.shin_r as Node3D).rotation_degrees = Vector3(-16,0,-8)
	var r: float = z.reach
	(p.arm_l as Node3D).rotation_degrees = Vector3(lerpf(70+8*c,94+7*s,r),0,-4)
	(p.fore_l as Node3D).rotation_degrees.x = lerpf(18+6*s,6+14*absf(c),r)
	(p.arm_r as Node3D).rotation_degrees = Vector3(lerpf(14+16*s*w,78-10*sin(z.step*1.7),r),0,6)
	(p.fore_r as Node3D).rotation_degrees.x = lerpf(25+10*c*w,14+12*absf(sin(z.step*1.3)),r)

# It has you. It hurts, you lose what's in your hands, and you tear free.
# Rarely, it bites.
func grabbed(z: Dictionary) -> void:
	z.stun = 1.4
	z.down = false
	if z.parts.has("body"): z.parts.body.stagger()
	z.lunge = 0.0
	var back := (z.node.position as Vector3)-body.position
	back.y = 0
	if back.length() > 0.01: shove(z.node,back.normalized(),0.9)
	grabs += 1
	hurt += rng.randi_range(5,9)
	if rng.randf() < 0.35: wound = true
	if rng.randf() < 0.015: bitten = true
	if h.sound != null: h.sound.play_fx("sting",-4.0,1.0)
	flash_red()
	if not held.is_empty():
		var item: Array = held.pop_back()
		dropped.append(item[0])
	update_slots()
	if bitten or grabs >= 3 or hurt >= 22:
		leave("caught")

# The dog goes for the first one that comes, once.
func dog_guard() -> void:
	if dog_used or not "Dog" in pack: return
	for z in zombies:
		if z.brain.state == "chase" and (z.node.position as Vector3).distance_to(body.position) < 5.0:
			dog_used = true
			z.stun = 3.5
			if h.sound != null: h.sound.play_fx("growl",-2.0,1.15)
			return

# ---------------------------------------------------------------- what you hold

func pick_weapon() -> void:
	weapon_label = ""
	var best := 0
	for label in pack:
		var f: int = int(h.survival.outing.PACK.get(label,{}).get("fight",0)) if h.survival != null else 0
		if f > best and preload("res://weapon_models.gd").WEAPONS.has(label):
			best = f
			weapon_label = label
	if held_model != null and is_instance_valid(held_model): held_model.queue_free()
	if light_model != null and is_instance_valid(light_model): light_model.queue_free()
	held_model = null
	light_model = null
	var wm = preload("res://weapon_models.gd")
	if weapon_label != "":
		held_model = wm.model_for(weapon_label)
		camera.add_child(held_model)
		held_model.position = Vector3(0.30,-0.34,-0.55)
		held_model.rotation_degrees = Vector3(-28,-12,-14)
	if "Flashlight" in pack:
		light_model = wm.model_for("Flashlight")
		camera.add_child(light_model)
		light_model.position = Vector3(-0.26,-0.30,-0.48)
		# Aimed a little in, so the beam lands where you look.
		light_model.rotation_degrees = Vector3(-84,-14,0)
		var beam := SpotLight3D.new()
		beam.light_color = Color("fff0c8")
		beam.light_energy = 3.2
		beam.spot_range = 9.0
		beam.spot_angle = 24.0
		beam.shadow_enabled = true
		beam.position = Vector3(0,0.21,0)
		beam.rotation_degrees = Vector3(90,0,0)
		light_model.add_child(beam)

func strike() -> void:
	if swing_cd > 0.0 or phase != "raid" or hidden_in != null: return
	swing_cd = 0.75
	swing = 0.32
	make_noise(6.0)
	var info: Dictionary = preload("res://weapon_models.gd").WEAPONS.get(weapon_label,{"knock":0.7,"reach":1.25,"down":false})
	var forward := -camera.global_transform.basis.z
	forward.y = 0
	forward = forward.normalized()
	var best = null
	var best_d := 99.0
	for z in zombies:
		var to := (z.node.global_position as Vector3)-body.global_position
		to.y = 0
		var d := to.length()
		if d > float(info.reach) or d < 0.01: continue
		if rad_to_deg(forward.angle_to(to/d)) > 50.0: continue
		if d < best_d:
			best_d = d
			best = z
	if best == null:
		if h.sound != null: h.sound.play_fx("swing",-16.0,2.2 if h.sound.recorded("swing") == null else 1.0)
		return
	if h.sound != null: h.sound.play_fx("hit",-2.0,0.8 if info.down else 1.1)
	best.stun = float(info.knock)
	best.down = bool(info.down)
	best.lunge = 0.0
	if best.parts.has("body"):
		if best.down:
			best.parts.body.down = false
			best.parts.body.fall()
		else: best.parts.body.stagger()
	var back := (best.node.position as Vector3)-body.position
	back.y = 0
	if back.length() > 0.01: shove(best.node,back.normalized(),0.7 if info.down else 0.45)
	if info.down: downed += 1
	if weapon_label != "": weapon_hits += 1

# ---------------------------------------------------------------- HUD

var slot_row: HBoxContainer
func build_raid_overlay() -> void:
	layer = CanvasLayer.new()
	layer.layer = 7
	layer.visible = false
	h.add_child(layer)
	var g := Gradient.new()
	g.set_color(0,Color(0,0,0,0))
	g.set_color(1,Color(0.01,0.0,0.02,0.8))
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
	red = ColorRect.new()
	red.color = Color(0.6,0.0,0.0,0.0)
	red.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	red.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(red)
	timer_label = make_label("",34,Color("f2e6c4"))
	timer_label.position = Vector2(540,16)
	timer_label.size = Vector2(200,44)
	title_label = make_label("",24,Color("f2e6c4"))
	title_label.position = Vector2(140,66)
	title_label.size = Vector2(1000,40)
	prompt_label = make_label("",20,Color("ffe08a"))
	prompt_label.position = Vector2(240,540)
	prompt_label.size = Vector2(800,30)
	warn_label = make_label("",36,Color("ff4b3e"))
	warn_label.position = Vector2(340,392)
	warn_label.size = Vector2(600,36)
	warn_label.modulate.a = 0.0
	help_label = make_label(raid_help(),14,Color(0.9,0.86,0.75,0.75))
	help_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	help_label.position = Vector2(24,676)
	help_label.size = Vector2(700,24)
	slot_row = HBoxContainer.new()
	slot_row.position = Vector2(470,592)
	slot_row.size = Vector2(340,56)
	slot_row.alignment = BoxContainer.ALIGNMENT_CENTER
	slot_row.add_theme_constant_override("separation",6)
	slot_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(slot_row)
	var dot := ColorRect.new()
	dot.color = Color(1,0.95,0.8,0.8)
	dot.size = Vector2(4,4)
	dot.position = Vector2(638,358)
	dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(dot)
	fade = ColorRect.new()
	fade.color = Color(0,0,0,1)
	fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(fade)

func make_label(text_value: String, size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text_value
	l.add_theme_font_override("font",font)
	l.add_theme_font_size_override("font_size",size)
	l.add_theme_color_override("font_color",color)
	l.add_theme_color_override("font_outline_color",Color(0,0,0,0.9))
	l.add_theme_constant_override("outline_size",6)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(l)
	return l

func build_slots() -> void:
	for c in slot_row.get_children(): c.queue_free()
	slot_panels.clear()
	slot_icons.clear()
	for i in slots:
		var panel := Panel.new()
		var style := StyleBoxFlat.new()
		style.bg_color = Color(0.08,0.07,0.06,0.72)
		style.border_color = Color("cdb98a")
		style.set_border_width_all(2)
		panel.add_theme_stylebox_override("panel",style)
		panel.custom_minimum_size = Vector2(54,54)
		panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slot_row.add_child(panel)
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

func update_slots() -> void:
	var i := 0
	for item in held:
		for k in int(item[1]):
			if i < slot_icons.size():
				slot_icons[i].texture = item[2] if k == 0 else null
				slot_icons[i].modulate = Color(1,1,1,1) if k == 0 else Color(1,1,1,0.4)
			i += 1
	while i < slot_icons.size():
		slot_icons[i].texture = null
		i += 1

func flash_red() -> void:
	var calm: bool = h != null and h.pause_menu != null and not h.pause_menu.flashes
	red.color.a = 0.15 if calm else 0.45
	var t := create_tween()
	t.tween_property(red,"color:a",0.0,0.6)

# ---------------------------------------------------------------- flow

func run(packed_items: Array) -> Dictionary:
	pack = packed_items.duplicate()
	slots = BASE_SLOTS + (h.survival.outing.bonus_of(pack,"carry") if h.survival != null else 0)
	grabs = 0
	hurt = 0
	downed = 0
	weapon_hits = 0
	dropped.clear()
	lost_gear.clear()
	wound = false
	bitten = false
	dog_used = false
	result = {}
	clear_house()
	plan_rooms()
	build_raid_house()
	build_player()
	body.position = cell_origin(entry)+Vector3(2.1,0.02,0.7)
	await get_tree().physics_frame
	await get_tree().physics_frame
	build_grid()
	spread_items()
	spawn_zombies()
	build_slots()
	update_slots()
	enter_view()
	phase = "raid"
	clock = RAID_TIME
	look_yaw = 180.0
	look_pitch = -6.0
	title_label.text = ""
	running = true
	var t := create_tween()
	t.tween_property(fade,"color:a",0.0,0.6)
	await finished
	return result

func enter_view() -> void:
	h.intro_active = true
	camera = h.camera
	saved_transform = camera.transform
	saved_fov = camera.fov
	saved_cull = camera.cull_mask
	camera.fov = 72
	camera.cull_mask = 0xFFFFF
	hidden_ui.clear()
	for child in h.get_children():
		if child is CanvasItem and child.visible and not child is SubViewportContainer:
			child.visible = false
			hidden_ui.append(child)
	for child in h.get_children():
		if child is CanvasLayer and child != layer and child.visible and child.layer < 7:
			child.visible = false
			hidden_ui.append(child)
	layer.visible = true
	fade.color.a = 1.0
	var e: Environment = h.env.environment
	env_saved = {"amb":e.ambient_light_color,"amb_e":e.ambient_light_energy,"fog":e.fog_light_color,"fog_d":e.fog_density,"bg":e.background_color,"sun":h.sun.visible}
	e.ambient_light_color = Color("6a7280")
	e.ambient_light_energy = 0.62 if not "Flashlight" in pack else 0.5
	e.fog_light_color = Color("1a1e24")
	e.fog_density = 0.02
	e.background_color = Color("101418")
	h.sun.visible = false
	pick_weapon()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func leave(how: String) -> void:
	if phase != "raid": return
	phase = "leaving"
	running = false
	if how == "time":
		# Out of time: you run, and some of it falls.
		var keep := held.size()/2
		while held.size() > keep: dropped.append(held.pop_back()[0])
	if how == "caught":
		while not held.is_empty(): dropped.append(held.pop_back()[0])
	var carried: Array = stowed.duplicate()
	for item in held: carried.append(item[0])
	held.clear()
	prompt_label.text = ""
	title_label.text = ""
	# Each hit wears the weapon; the house may keep it if you were caught.
	if weapon_label != "" and how == "caught" and rng.randf() < 0.3: lost_gear.append(weapon_label)
	result = {"carried":carried,"dropped":dropped.duplicate(),"hurt":hurt,"wound":wound,"bitten":bitten,
		"downed":downed,"weapon":weapon_label if weapon_label != "" else "hands","lost":lost_gear.duplicate(),
		"how":how,"hits":weapon_hits,"dog_hurt":dog_used and rng.randf() < 0.25}
	var t := create_tween()
	t.tween_property(fade,"color:a",1.0,0.5)
	t.tween_callback(restore)

func restore() -> void:
	phase = "done"
	if held_model != null and is_instance_valid(held_model): held_model.queue_free()
	if light_model != null and is_instance_valid(light_model): light_model.queue_free()
	held_model = null
	light_model = null
	if root != null and is_instance_valid(root): root.queue_free()
	root = null
	body = null
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	camera.transform = saved_transform
	camera.fov = saved_fov
	camera.cull_mask = saved_cull
	var e: Environment = h.env.environment
	if not env_saved.is_empty():
		e.ambient_light_color = env_saved.amb
		e.ambient_light_energy = env_saved.amb_e
		e.fog_light_color = env_saved.fog
		e.fog_density = env_saved.fog_d
		e.background_color = env_saved.bg
		h.sun.visible = env_saved.sun
	for child in hidden_ui:
		if is_instance_valid(child): child.visible = true
	hidden_ui.clear()
	layer.visible = false
	h.intro_active = false
	finished.emit()

func _process(delta: float) -> void:
	if phase != "raid": return
	clock -= delta
	swing_cd = maxf(0.0,swing_cd-delta)
	if clock <= 0.0:
		leave("time")
		return
	move(delta)
	update_zombies(delta)
	if phase != "raid": return
	dog_guard()
	update_focus()
	pulse_items()
	timer_label.text = "%d" % ceili(clock)
	timer_label.add_theme_color_override("font_color",Color("ff6a5a") if clock < 8.0 else Color("f2e6c4"))
	var near_exit := Vector2(body.position.x-exit_at.x,body.position.z-exit_at.z).length() < 1.1
	var near_lock := locked_body != null and is_instance_valid(locked_body) and body.position.distance_to(locked_body.position) < 1.4
	if near_exit and hidden_in == null: prompt_label.text = preload("res://keys.gd").name_of("use") + "  leave"
	elif near_lock: prompt_label.text = preload("res://keys.gd").name_of("use") + "  pry it open" if can_pry() else "Locked"
	elif hidden_in != null: prompt_label.text = preload("res://keys.gd").name_of("use") + "  climb out"
	elif focus != null: prompt_label.text = preload("res://keys.gd").name_of("use") + "  " + str(focus.get_meta("label")).to_lower()
	else:
		var what := house_prompt()
		prompt_label.text = preload("res://keys.gd").name_of("use")+"  "+what.to_lower() if what != "" else ""
	# The swing.
	if held_model != null and not prying:
		if swing > 0.0:
			swing -= delta
			var k := 1.0-absf(swing-0.16)/0.16
			held_model.rotation_degrees = Vector3(-28-70*k,-12+20*k,-14)
			held_model.position = Vector3(0.30-0.12*k,-0.34+0.06*k,-0.55-0.1*k)
		else:
			var b := sin(bob)*0.012
			held_model.rotation_degrees = Vector3(-28,-12,-14)
			held_model.position = Vector3(0.30,-0.34+b,-0.55)

# v70c (Agge): the crowbar (or hatchet) goes into the gap by the lock and
# heaves in jerks until the door gives. Same held tool, no hands.
var prying := false
func pry_open() -> void:
	prying = true
	swing = 0.0
	make_noise(6.0)
	if held_model != null and is_instance_valid(held_model):
		var m: Node3D = held_model
		var t: Tween = h.create_tween()
		t.tween_property(m,"position",Vector3(0.12,-0.22,-0.72),0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		t.parallel().tween_property(m,"rotation_degrees",Vector3(-95,-25,-30),0.25)
		for k in 3:
			t.tween_property(m,"rotation_degrees",Vector3(-95+14*(k+1),-25,-30+(12 if k%2==0 else -6)),0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			t.parallel().tween_property(m,"position",Vector3(0.12+0.02*(k+1),-0.22+0.015*(k+1),-0.7),0.14)
			t.tween_callback(func():
				if h.sound != null: h.sound.play_fx("creak",-8.0,1.2+0.2*k)
				if h.anims != null: h.anims.rattle(0.02))
			t.tween_interval(0.08)
		await t.finished
	make_noise(12.0)
	if h.sound != null: h.sound.play_fx("slam",-4.0,0.9)
	if h.anims != null: h.anims.rattle(0.05)
	if locked_body != null and is_instance_valid(locked_body): locked_body.queue_free()
	locked_body = null
	if locked_leaf != null:
		var d: Tween = h.create_tween()
		d.tween_property(locked_leaf,"rotation_degrees:y",70.0,0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	# They can get in there now, too.
	await get_tree().physics_frame
	await get_tree().physics_frame
	if root != null and phase == "raid": build_grid()
	prying = false

func can_pry() -> bool:
	return "Crowbar" in pack or "Hatchet" in pack

func _input(event: InputEvent) -> void:
	if phase != "raid": return
	if event is InputEventMouseMotion:
		if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED: Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		var sens: float = 0.16*(h.pause_menu.sensitivity if h.pause_menu != null else 1.0)
		look_yaw -= event.relative.x*sens
		look_pitch = clampf(look_pitch-event.relative.y*sens,-75,75)
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.pressed:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		if event.button_index == MOUSE_BUTTON_LEFT: strike()
		get_viewport().set_input_as_handled()
	elif event is InputEventKey and event.pressed and not event.echo:
		var keys = preload("res://keys.gd")
		if keys.is_key(event,"use"): raid_interact()
		elif keys.is_key(event,"drop"): raid_drop()
		elif event.keycode == KEY_ESCAPE:
			if h.pause_menu != null: h.pause_menu.open()
		get_viewport().set_input_as_handled()

func raid_help() -> String:
	var k = preload("res://keys.gd")
	return "%s move   %s run   %s sneak   %s take   Click strike   %s throw" % [k.move_words(),k.name_of("run"),k.name_of("sneak"),k.name_of("use"),k.name_of("drop")]

func raid_interact() -> void:
	if hidden_in != null:
		house_use()
		return
	if Vector2(body.position.x-exit_at.x,body.position.z-exit_at.z).length() < 1.1:
		leave("door")
		return
	if locked_body != null and is_instance_valid(locked_body) and body.position.distance_to(locked_body.position) < 1.4:
		if can_pry():
			if prying: return
			pry_open()
		else:
			warn("LOCKED")
		return
	if house_use(): return
	if focus == null: return
	var slots_needed: int = focus.get_meta("slots")
	if slots_used() + slots_needed > slots:
		warn("NO MORE SPACE")
		return
	held.append([focus.get_meta("label"),slots_needed,focus.get_meta("texture")])
	make_noise(1.0 if sneaking else 3.0)
	pickups.erase(focus)
	focus.queue_free()
	focus = null
	update_slots()

func raid_drop() -> void:
	if held.is_empty() or hidden_in != null: return
	var item: Array = held.pop_back()
	add_pickup(item[0],toss())
	fly_in(pickups.back())
	update_slots()

func warn(text_value: String) -> void:
	warn_label.text = text_value
	if warn_tween != null: warn_tween.kill()
	warn_label.modulate.a = 1.0
	warn_tween = create_tween()
	warn_tween.tween_interval(0.9)
	warn_tween.tween_property(warn_label,"modulate:a",0.0,0.4)
