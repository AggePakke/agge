extends SceneTree
# v0.95: hundreds of walks through rolled houses. The dead must never stand in
# a wall or a table, never get stuck, and always get where they are going.
# HOUSES=12 TRIPS=14 SEED=1  HOME=1 for the opening house.  BOT=1 plays raids.
var g
var r
var bad := 0
var trips := 0
var snaps := 0
var worst := 0.0
func fail(t: String) -> void:
	bad += 1
	if bad < 14: print("FAIL ",t)

func num(k: String, d: int) -> int: return int(OS.get_environment(k)) if OS.get_environment(k) != "" else d

func _initialize() -> void:
	g = load("res://main.tscn").instantiate()
	root.add_child(g)
	await create_timer(0.3).timeout
	g.day = 14
	if OS.get_environment("HOME") == "1":
		g.start_intro(true)
		r = g.house
		r.phase = "test"
		await physics_frame
		await physics_frame
		r.build_grid()
		await walks("home",num("TRIPS",80))
	else:
		r = load("res://raid_house.gd").new()
		g.add_child(r)
		r.setup(g)
		for n in num("HOUSES",12):
			await roll(num("SEED",1)*100+n)
			reach_all(n)
			if OS.get_environment("BOT") == "1": play(n)
			else: await walks("house %d" % n,num("TRIPS",14))
	if OS.get_environment("BOT") == "1": sums()
	print("trips ",trips,", slowest ",snappedf(worst,0.1)," s, put back on the floor ",snaps)
	print("PATHS_OK" if bad == 0 else "PATHS_BAD %d" % bad)
	quit(0 if bad == 0 else 1)

func roll(s: int) -> void:
	r.rng.seed = s
	seed(s)
	r.phase = "test"
	r.pack = []
	r.clear_house()
	r.plan_rooms()
	r.build_raid_house()
	r.build_player()
	r.body.position = r.cell_origin(r.entry)+Vector3(2.1,0.02,0.7)
	r.camera = g.camera
	await physics_frame
	await physics_frame
	r.build_grid()
	r.spread_items()
	r.spawn_zombies()

# Every room that isn't locked can be walked to, and so can every hiding place.
func reach_all(n: int) -> void:
	r.doors.prepare(true)
	var from: Vector2i = r.free_cell(Vector2(r.exit_at.x,r.exit_at.z+0.7))
	for cell in r.rooms:
		if r.locked != "" and r.locked.contains("%d,%d" % [cell.x,cell.y]) and r.rooms[cell] == "pantry": continue
		var o: Vector3 = r.cell_origin(cell)
		if r.grid.get_id_path(from,r.free_cell(Vector2(o.x+2.1,o.z+2.1))).is_empty(): fail("house %d: no way to the %s" % [n,r.rooms[cell]])
	for spot in r.hideouts:
		var id: Vector2i = r.free_cell(spot.front)
		if r.cell_pos(id).distance_to(spot.front) > 0.45: fail("house %d: %s is blocked" % [n,spot.name])
		elif r.grid.get_id_path(from,id).is_empty() and r.locked == "": fail("house %d: no way to %s" % [n,spot.name])
	if r.hideouts.is_empty(): fail("house %d: nowhere to hide" % n)
	if OS.get_environment("MAP") == "1": map(n)
	r.doors.prepare(false)

func map(n: int) -> void:
	print("MAP ",n," locked ",r.locked," ways ",r.ways.keys()," ",r.rooms)
	for y in r.gsize.y:
		var line := ""
		for x in r.gsize.x: line += "#" if r.grid.is_point_solid(Vector2i(x,y)) else ("+" if r.grid.get_point_weight_scale(Vector2i(x,y)) > 2.0 else ".")
		print(line)

func free_spot() -> Vector2:
	for i in 60:
		var p := Vector2(randf()*(r.cols*r.RW if "cols" in r else 12.0),randf()*(r.rows*r.RW if "rows" in r else 9.0))
		if r.indoors(p) and r.free_at(p): return p
	return r.me()

func walks(where: String, many: int) -> void:
	var node := Node3D.new()
	r.root.add_child(node)
	var probe := BoxShape3D.new()
	probe.size = Vector3(0.22,0.8,0.22)
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = probe
	q.collision_mask = 2
	var not_these: Array[RID] = []
	for d in r.doors.all: not_these.append(d.body.get_rid())
	q.exclude = not_these
	if "zombies" in r: r.zombies.clear()
	for t in many:
		var hunting := t%2 == 0
		var a := free_spot()
		var b := free_spot()
		node.position = Vector3(a.x,0,a.y)
		node.rotation.y = randf()*TAU
		var z = r.Stalker.new()
		z.setup(r,node,0)
		for d in r.doors.all:
			if d.broken: continue
			d.open = randf() < 0.5
			d.hits = 6
		r.doors.prepare(hunting)
		var way: Array = r.grid.get_id_path(r.free_cell(a),r.free_cell(b))
		r.doors.prepare(false)
		if way.is_empty(): continue
		r.body.position = Vector3(b.x,0.02,b.y) if hunting else Vector3(-60,0.02,-60)
		z.go("chase" if hunting else "investigate")
		z.known = b
		trips += 1
		var time := 0.0
		var there := false
		while time < 60.0:
			z.known = b
			if hunting: z.unseen = 0.0
			z.recover = 0.0
			var before: Vector2 = z.at()
			z.update(0.05)
			time += 0.05
			if before.distance_to(z.at()) > 0.4: fail("%s: jumped %s" % [where,z.at()])
			q.transform = Transform3D(Basis.IDENTITY,r.root.global_position+node.position+Vector3(0,0.6,0))
			if not r.root.get_world_3d().direct_space_state.intersect_shape(q,1).is_empty():
				fail("%s: stands in something at %s" % [where,z.at()])
				break
			if z.at().distance_to(b) < 0.75 or (not hunting and z.state != "investigate"):
				there = z.at().distance_to(b) < 1.0
				break
		snaps += z.snaps
		worst = maxf(worst,time)
		if not there: fail("%s: never got there, %s from %s to %s, stands %s, %s" % [where,"hunting" if hunting else "walking",a,b,z.at(),z.state])
	node.queue_free()

# ---------------------------------------------------------------- a player
# Walks to the nearest thing it has not taken, slows down when one of them is
# close, hides or runs for the door when it is seen. KIND=calm | hasty
var runs := []
class Bot extends RefCounted:
	var hurt := 0
func play(n: int) -> void:
	var calm := OS.get_environment("KIND") != "hasty"
	r.phase = "bot"
	r.hurt = 0
	r.grabs = 0
	r.bitten = false
	r.held.clear()
	r.slots = 3
	r.hidden_in = null
	var log := {"loot":0,"grabs":0,"out":0.0,"seen":0,"hid":0}
	var time: float = r.RAID_TIME
	var way: Array = []
	var home := Vector2(r.exit_at.x,r.exit_at.z+0.7)
	var plan := "loot"
	var think := 0.0
	var step := 0.0
	var hidden_for := 0.0
	var skip := []
	while time > 0.0 and r.grabs < 3 and r.hurt < 22 and not r.bitten:
		time -= 0.05
		think -= 0.05
		var at: Vector2 = r.me()
		var near := 99.0
		var hunted := false
		for z in r.zombies:
			near = minf(near,z.brain.at().distance_to(at))
			if z.brain.state == "chase" and z.stun <= 0.0: hunted = true
		var speed := 3.9
		if hunted: speed = 6.0
		elif calm and near < 5.0: speed = 1.9
		if r.hidden_in != null:
			speed = 0.0
			hidden_for += 0.05
			if hidden_for > 7.0 and near > 2.4 or time < 9.0:
				r.body.position = Vector3(r.hidden_in.front.x,0.02,r.hidden_in.front.y)
				r.hidden_in = null
		elif think <= 0.0:
			think = 0.5
			r.doors.prepare(true)
			var from: Vector2i = r.free_cell(at)
			var road := func(to: Vector2) -> Array:
				return r.grid.get_id_path(from,r.free_cell(to),true)
			var back: Array = road.call(home)
			plan = "loot"
			if r.held.size() >= r.slots or time < back.size()*0.25/3.4+(6.0 if calm else 3.0): plan = "home"
			if hunted and calm:
				plan = "home"
				for spot in r.hideouts:
					if near > 3.4 and spot.front.distance_to(at) < 4.0 and time > 14.0: plan = "hide"; way = road.call(spot.front)
			if plan == "home": way = back
			elif plan == "loot":
				var best := 1e9
				way = []
				for p in r.pickups:
					if not is_instance_valid(p) or p in skip: continue
					var w: Array = road.call(Vector2(p.position.x,p.position.z))
					if w.is_empty() or r.cell_pos(w[-1]).distance_to(Vector2(p.position.x,p.position.z)) > 1.5: continue
					if w.size() < best:
						best = w.size()
						way = w
				if way.is_empty(): way = back; plan = "home"
			r.doors.prepare(false)
		r.sneaking = speed < 2.0
		var left := speed*0.05
		while left > 0.0 and not way.is_empty() and r.hidden_in == null:
			var to: Vector2 = r.cell_pos(way[0])
			var d = r.doors.between(at,to)
			if d != null: r.doors.toggle(d,false); r.make_noise(4.0)
			var gap := at.distance_to(to)
			if gap <= left:
				at = to
				left -= gap
				way.pop_front()
			else:
				at += (to-at).normalized()*left
				left = 0.0
		if r.hidden_in == null:
			r.body.velocity = Vector3(speed,0,0)
			r.body.position = Vector3(at.x,0.02,at.y)
			r.footsteps(speed,0.05)
			if way.is_empty() or plan == "home":
				if plan == "home" and at.distance_to(home) < 0.5: break
				if plan == "hide" and way.is_empty():
					for spot in r.hideouts:
						if spot.front.distance_to(at) < 0.6:
							for z in r.stalkers():
								if z.sees or (z.state == "chase" and z.unseen < 1.0): z.knows_hide = spot
							r.hidden_in = spot
							hidden_for = 0.0
							log.hid += 1
							break
				if plan == "loot":
					for p in r.pickups.duplicate():
						if is_instance_valid(p) and Vector2(p.position.x,p.position.z).distance_to(at) < 1.5 and r.held.size() < r.slots:
							r.held.append([p.get_meta("label"),1,null])
							r.pickups.erase(p)
							p.queue_free()
							r.make_noise(1.0 if r.sneaking else 3.0)
							think = 0.7
							time -= 0.4
							break
		var was := 0
		for z in r.zombies: if z.brain.state == "chase": was += 1
		r.update_zombies(0.05)
		for z in r.zombies: if z.brain.fresh: z.brain.fresh = false; log.seen += 1
	log.loot = r.held.size()
	log.grabs = r.grabs
	log.out = r.RAID_TIME-time
	log.how = "caught" if r.grabs >= 3 or r.hurt >= 22 or r.bitten else ("time" if time <= 0.0 else "door")
	if log.how != "door": log.loot = log.loot/2 if log.how == "time" else 0
	log.many = r.zombies.size()
	runs.append(log)
	r.phase = "test"

func sums() -> void:
	var t := {"loot":0.0,"grabs":0.0,"seen":0.0,"hid":0.0,"out":0.0}
	var how := {}
	for l in runs:
		for k in t: t[k] += float(l[k])/runs.size()
		how[l.how] = how.get(l.how,0)+1
	print("RUNS ",runs.size()," ",t," ",how)
