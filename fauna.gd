extends RefCounted
# Still Here v89: the animals around the camp are alive (creatures.gd). A fox
# trots in and sits down to look at you, a moose grazes at the edge of the
# clearing, crows peck where somebody ate, and late in the day a wolf stands
# quite still between the trunks. They hear you work, and they leave before
# you know why: when something is coming out of the trees, they go first.
const Creature := preload("res://creatures.gd")
const Ground := preload("res://footing.gd")
const Verge := preload("res://verge.gd")
const SITES := {"woods":["fox","moose","crow","crow"],"lake":["moose","crow","fox","moose"],
	"mountains":["fox","crow","fox"],"house":["crow","crow","fox"],
	"roadside":["crow","crow","fox"],"campground":["fox","crow","fox"]}
const SIZE := {"fox":1.12,"moose":1.0,"crow":1.25,"wolf":1.05}
const CHANCE := 0.55
const PILE := 0.55        # half a heap of dry branches

var c                     # outdoor_stop.gd
var made := {}            # kind -> the figures built so far
var out: Array = []       # the ones that are here now
var tone := Color.WHITE
var rng := RandomNumberGenerator.new()

func setup(camp) -> void:
	c = camp
	rng.randomize()

func figure(kind: String, index := 0) -> Node3D:
	var pool: Array = made.get(kind,[])
	while pool.size() <= index:
		var one: Node3D = Creature.make(kind,SIZE[kind]*rng.randf_range(0.94,1.06))
		if one == null: return null
		one.visible = false
		c.root.add_child(one)
		pool.append(one)
	made[kind] = pool
	return pool[index]

func hide_all() -> void:
	for a in out: a.node.visible = false
	out.clear()

func expose(living: Color, night: bool) -> void:
	tone = living.lerp(Color("d9d4c2"),0.025 if night else 0.13)
	for kind in made:
		for one in made[kind]: one.shade(coat(kind),true)

# The small ones are dark against the grass; a little lift keeps them readable.
func coat(kind: String) -> Color:
	if kind == "moose": return tone*Color(1.02,0.82,0.64)   # brown, not ash
	return tone*{"fox":1.45,"wolf":1.35,"crow":1.25,"moose":1.1}[kind]

# Called when you step out, after the camp is dressed.
func arrive() -> void:
	hide_all()
	if rng.randf() >= CHANCE or not Creature.available("fox"): return
	var s = c.h.survival
	var late: bool = c.h.energy <= 2 and c.h.day >= 4 and c.kind != "house"
	var kind: String = SITES[c.kind][rng.randi() % SITES[c.kind].size()]
	if s.seasons.winter and kind == "crow" and rng.randf() < 0.5: kind = "fox"
	if late and rng.randf() < 0.45: kind = "wolf"
	# The moose is big enough to be an event. Not in the first week, and
	# never down by the water, where there is no room between you and it.
	if kind == "moose" and (c.h.day < 8 or c.kind == "lake"): kind = "crow"
	show(kind)

func show(kind: String) -> bool:
	# v0.94 (Agge): the first days nothing comes near you. They get used to
	# the camper, or they get hungry.
	var day: int = c.h.day
	var far: float = {"moose":14.5,"wolf":12.5}.get(kind,5.9 if day >= 7 else (7.6 if day >= 4 else 9.2))
	var foot := Vector3(rng.randf_range(-7,7),0,far+rng.randf_range(-1.0,1.2))
	if c.kind == "lake":
		foot.z = minf(foot.z,c.SHORE_Z-2.0)
		if foot.x > c.DOCK_X.x-1.0 and foot.x < c.DOCK_X.y+1.0: foot.x = c.DOCK_X.y+1.5
	var body: float = {"moose":[2.05,1.1],"wolf":[0.92,0.5],"fox":[0.46,0.3],"crow":[0.30,0.5]}[kind][0]
	var wide: float = {"moose":1.1,"wolf":0.5,"fox":0.62,"crow":0.5}[kind]
	var spot: Vector3 = Verge.place(c,foot,body,wide)
	if spot == Vector3.INF: return false
	for i in (rng.randi_range(2,4) if kind == "crow" else 1):
		var one := figure(kind,i)
		if one == null: return false
		var at := spot
		if i > 0: at += Vector3(cos(i*2.1)*0.55,0,sin(i*2.1)*0.40)
		at.y = Ground.surface(c,c.kind,at.x,at.z)
		one.position = at
		one.rotation.y = rng.randf()*TAU
		one.look_away()
		one.bristle = 0.0
		one.shade(coat(kind),true)
		one.visible = true
		var a := {"node":one,"kind":kind,"mode":"rest","home":at,"left":rng.randf_range(1.5,4.0),"goal":at,"wait":0.0,"drop":0.0}
		out.append(a)
		if kind == "wolf":
			one.play("Idle",0.0)
			one.watch(c.camera.global_position)
			one.rotation.y = towards(at,eye_at())+rng.randf_range(-0.9,0.9)
			a.left = rng.randf_range(5.0,8.0)
		elif kind == "fox" and i == 0:
			# It comes in from the side while you find your feet.
			var side := 1.0 if at.x > 0.0 else -1.0
			var from := at+Vector3(side*2.6,0,0.5)
			if not blocked(from,at):
				one.position = from
				a.mode = "come"
		else: one.play("Peck" if kind == "crow" else "Eat",0.0)
	return true

# Where you stand, in the camp's own measure. (The camera is top level.)
func eye_at() -> Vector3:
	return c.camera.global_position-c.ORIGIN

func towards(from: Vector3, to: Vector3) -> float:
	return atan2(to.x-from.x,to.z-from.z)

# How many trunks and stones stand in the way.
func blocked(from: Vector3, to: Vector3, wide := 0.25) -> int:
	var hits := 0
	for item in c.grove.sprites:
		if not item.visible or c.kind_of(item.get_parent()) != c.kind: continue
		var p := Vector2(item.position.x,item.position.z)
		var near := Geometry2D.get_closest_point_to_segment(p,Vector2(from.x,from.z),Vector2(to.x,to.z))
		if near.distance_to(p) < Ground.radius(item)+wide: hits += 1
	# The firewood, the chair, the log and the dock are not plants.
	for area in c.branch_areas:
		if area.get_meta("kind") != c.kind or not area.visible: continue
		var at: Vector3 = area.global_position-c.ORIGIN
		var p := Vector2(at.x,at.z)
		var near := Geometry2D.get_closest_point_to_segment(p,Vector2(from.x,from.z),Vector2(to.x,to.z))
		if near.distance_to(p) < PILE+wide: hits += 1
	var steps := int(from.distance_to(to)/0.3)
	for i in steps:
		var on: Vector3 = from.lerp(to,(i+1.0)/steps)
		if not Ground.clear(c,c.kind,Vector2(on.x,on.z),wide*0.5,[]):
			hits += 1
			break
	return hits

# Out of sight by the clearest way there is.
func way_out(a: Dictionary) -> Vector3:
	var from: Vector3 = a.node.position
	var best := Vector3.ZERO
	var least := 999.0
	for side in [-1.0,1.0]:
		for deeper in [0.0,1.5,3.0,5.0,-1.0]:
			var to := Vector3(side*(from.z*1.0+7.0),0,from.z+deeper)
			if c.kind == "lake": to.z = minf(to.z,c.SHORE_Z-1.2)
			if c.kind == "mountains" and absf(to.z-10.2) < 2.0 and absf(from.z-10.2) > 2.0: continue
			var cost := blocked(from,to,0.35)*4.0+from.distance_to(to)*0.1
			if cost < least:
				least = cost
				best = to
	return best

# Something was heard. hard = they don't come back.
func spook(hard := false) -> void:
	for a in out:
		if a.mode in ["leave","fly"]: continue
		if not hard and a.kind == "moose" and rng.randf() < 0.6:
			# It lifts its head and thinks about it.
			a.node.perform("Listen","Idle")
			a.node.watch(c.camera.global_position)
			a.left = rng.randf_range(3.0,6.0)
			continue
		a.wait = rng.randf_range(0.0,0.45)
		a.goal = way_out(a)
		a.mode = "fly" if a.kind == "crow" else "leave"
	if hard and not out.is_empty() and out[0].kind == "crow" and c.h.sound != null: c.h.sound.play_fx("caw",-9.0)

func tick(delta: float) -> void:
	for a in out.duplicate():
		var one: Node3D = a.node
		if a.wait > 0.0:
			a.wait -= delta
			continue
		match a.mode:
			"rest": rest(a,delta)
			"come","stroll": travel(a,a.goal,(1.5 if a.mode == "come" else 1.0)*Creature.PACE[a.kind][0]*one.scale.y,delta,func():
				a.mode = "rest"
				a.left = rng.randf_range(4.0,8.0)
				if a.kind == "fox":
					one.settle("Sit")
					one.watch(c.camera.global_position)
				else: one.play("Eat" if a.kind != "crow" else "Peck",0.4))
			"leave":
				one.look_away()
				var run: float = Creature.PACE[a.kind][1]*one.scale.y*(0.62 if a.kind == "moose" else 0.9)
				if a.kind == "wolf": run = 0.55*one.scale.y
				travel(a,a.goal,run,delta,func(): gone(a),a.kind == "wolf")
			"fly":
				one.play("Fly",0.08,1.15)
				var to: Vector3 = a.goal-one.position
				one.rotation.y = lerp_angle(one.rotation.y,atan2(to.x,to.z),minf(1.0,delta*6.0))
				a.drop = minf(a.drop+delta*2.6,3.4)
				one.position += Vector3(to.x,0,to.z).normalized()*(1.5+a.drop)*delta+Vector3(0,a.drop*0.8*delta,0)
				if one.position.y > 9.0: gone(a)

func gone(a: Dictionary) -> void:
	a.node.visible = false
	out.erase(a)

func rest(a: Dictionary, delta: float) -> void:
	var one: Node3D = a.node
	var gap: float = Vector2(one.position.x-eye_at().x,one.position.z-eye_at().z).length()
	if a.kind in ["fox","crow"] and gap < 2.6:
		spook(true)
		return
	a.left -= delta
	if a.left > 0.0: return
	a.left = rng.randf_range(3.0,8.0)
	var roll := rng.randf()
	match a.kind:
		"wolf":
			if not a.get("stood",false):
				# It is not afraid of you. It wants you to know that.
				a["stood"] = true
				one.play("Growl",0.4)
				a.left = rng.randf_range(2.5,4.0)
				if c.h.sound != null: c.h.sound.play_fx("growl",-16.0,0.9)
				return
			# It has seen enough. It doesn't hurry.
			a.goal = way_out(a)
			a.mode = "leave"
		"crow":
			one.look_away()
			if roll < 0.45: one.play("Peck",0.2)
			elif roll < 0.62:
				one.play("Caw",0.2)
				a.left = 1.6
				if c.h.sound != null: c.h.sound.play_fx("caw",-19.0,rng.randf_range(0.92,1.08))
			elif roll < 0.8: one.play("Idle",0.2)
			else: stroll(a,0.6)
		_:
			# v0.97: listening, or something behind it.
			if roll < 0.14:
				one.look_away()
				one.perform("Listen" if roll < 0.08 else "LookBack","Idle")
			elif a.kind == "fox" and roll < 0.18: one.perform("Shake" if roll < 0.16 else "Stretch","Sit")
			elif roll < 0.42:
				one.look_away()
				one.play("Eat",0.4) if a.kind == "moose" else one.rise("Eat")
			elif roll < 0.7:
				one.rise("Idle") if a.kind == "moose" else one.settle("Sit")
				one.watch(c.camera.global_position)
			else: stroll(a,1.6 if a.kind == "moose" else 1.0)

func stroll(a: Dictionary, reach: float) -> void:
	for i in 8:
		var to: Vector3 = a.home+Vector3(rng.randf_range(-reach,reach),0,rng.randf_range(-reach,reach)*0.4)
		if to.distance_to(a.node.position) < reach*0.4 or blocked(a.node.position,to): continue
		if c.kind == "lake" and to.z > c.SHORE_Z-1.0: continue
		a.goal = to
		a.mode = "stroll"
		a.node.look_away()
		return

func travel(a: Dictionary, goal: Vector3, speed: float, delta: float, done: Callable, low := false) -> void:
	var one: Node3D = a.node
	var to := Vector3(goal.x-one.position.x,0,goal.z-one.position.z)
	if to.length() < 0.08:
		done.call()
		return
	if one.clip in ["Lie","Sit"] or one.queued != "":
		if one.queued == "": one.rise("Idle")
		return
	var want := atan2(to.x,to.z)
	one.rotation.y = lerp_angle(one.rotation.y,want,minf(1.0,delta*(3.0 if a.kind == "moose" else 6.0)))
	var on_way := maxf(0.15,cos(angle_difference(one.rotation.y,want)))
	one.position += to.normalized()*minf(speed*on_way*delta,to.length())
	one.position.y = lerpf(one.position.y,Ground.surface(c,c.kind,one.position.x,one.position.z),minf(1.0,delta*8.0))
	one.drive(speed*on_way,low)
