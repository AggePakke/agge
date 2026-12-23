extends "res://review/v95_house.gd"
# v0.95: the dead when they doze, sit, give themselves away, get up, come for
# you, scratch at the cupboard you are in and break down a door. Real brains,
# real clock; only the player is put in place. FILM=1 is for --write-movie.
var film := OS.get_environment("FILM") == "1"
var z: Dictionary
var trail := []

func _initialize() -> void:
	g = load("res://main.tscn").instantiate()
	root.add_child(g)
	await create_timer(0.8).timeout
	g.day = 14
	r = load("res://raid_house.gd").new()
	g.add_child(r)
	r.setup(g)
	var s := int(OS.get_environment("SEED")) if OS.get_environment("SEED") != "" else 3
	r.rng.seed = s
	seed(s)
	r.run(["Crowbar"])
	r.rng.seed = s
	while r.phase != "raid": await process_frame
	await create_timer(0.8).timeout
	r.phase = "still"
	if r.held_model != null: r.held_model.hide()
	for i in range(r.zombies.size()-1,0,-1):
		r.zombies[i].node.hide()
		r.zombies.remove_at(i)
	z = r.zombies[0]
	var cell: Vector2i = r.entry
	for c in r.rooms: if r.rooms[c] == "bedroom": cell = c
	var o: Vector3 = r.cell_origin(cell)
	# 1. standing asleep
	reset(o,Vector2(2.6,2.9),0.0)
	put(o+Vector3(1.6,0,0.9),z.node.position)
	await go(1.0)
	await shot("doze")
	# 2. sitting, and the sign
	reset(o,Vector2(2.6,2.9),0.0)
	r.sit_down(z,cell)
	var seat: Vector3 = z.node.position
	var front: Vector3 = -z.node.global_basis.z
	put(seat+front*1.9+front.cross(Vector3.UP)*0.3,seat+Vector3(0,-0.7,0))
	await go(0.35)
	await shot("sit")
	var t := 0.0
	while z.brain.state != "chase" and t < 9.0:
		await go(0.05); t += 0.05
		if z.brain.signed and not "sign" in trail:
			trail.append("sign")
			await go(0.3); t += 0.3
			await shot("sit_sign")
	print("sits, sees you after %.1f s, sign first: %s" % [t,"sign" in trail])
	for i in 3:
		await go(0.4); await shot("rise%d" % i)
	# 3. coming for you
	reset(o,Vector2(2.6,3.0),0.0)
	put(o+Vector3(2.4,0,0.6),o+Vector3(2.5,0,3.0))
	z.brain.notice = 1.0
	z.brain.known = r.me()
	z.brain.go("chase")
	await go(0.5); await shot("chase0")
	await go(0.35); await shot("chase1")
	# 4. you in the cupboard
	for spot in r.hideouts:
		if spot.low: continue
		reset(o,Vector2.ZERO,0.0)
		z.node.position = Vector3(spot.front.x,0,spot.front.y)
		r.go_in(spot)
		await create_timer(0.6).timeout
		r.in_hiding()
		z.brain.known = spot.front
		z.brain.begin_search()
		z.brain.hide = spot
		z.brain.target = spot.front
		z.brain.wait = 1.9
		await go(1.0); await shot("scratch_inside")
		r.come_out()
		z.brain.notice = 0.0
		z.brain.begin_search()
		z.brain.hide = spot
		z.brain.wait = 1.9
		z.brain.knows_hide = null
		r.hidden_in = spot
		var away := Vector2(spot.front-spot.at).normalized()
		var side := away.orthogonal()
		r.hidden_in = null
		put(Vector3(spot.front.x+away.x*1.1+side.x*0.5,0,spot.front.y+away.y*1.1+side.y*0.5),Vector3(spot.at.x,0,spot.at.y))
		r.hidden_in = spot
		await go(0.9); await shot("scratch_outside")
		await go(0.35); await shot("scratch_outside2")
		r.hidden_in = null
		break
	# 5. a door between you
	if not r.doors.all.is_empty():
		var d: Dictionary = r.doors.all[0]
		r.doors.swing(d,false,0.1)
		reset(o,Vector2.ZERO,0.0)
		z.node.position = d.mid-d.into*0.75
		z.node.position.y = 0
		put(d.mid+d.into*1.5,d.mid)
		await create_timer(0.3).timeout
		z.brain.go("chase")
		z.brain.unseen = 0.6
		t = 0.0
		while not d.broken and t < 8.0:
			z.brain.known = r.me()
			z.brain.unseen = 0.6
			await go(0.1); t += 0.1
			if absf(t-1.5) < 0.05: await shot("door_shut")
		print("door broken %s after %.1f s" % [d.broken,t])
		await go(0.5); await shot("door_in")
		await go(0.5); await shot("door_in2")
	print("DEAD_OK")
	quit()

func reset(o: Vector3, p: Vector2, yaw: float) -> void:
	z.node.position = o+Vector3(p.x,0,p.y)
	z.node.rotation.y = yaw
	var b = z.brain
	b.go("doze")
	b.notice = 0.0; b.signed = false; b.seated = false; b.rising = 0.0; b.lunge = 0.0; b.recover = 0.0; b.look = 0.0; b.reach = 0.0
	b.known = b.at(); b.was = b.at(); b.stuck = 0.0
	z.parts.body.busy = 0.0
	z.stun = 0.0

func put(from: Vector3, to: Vector3) -> void:
	look(Vector3(from.x,1.6,from.z),Vector3(to.x,1.1,to.z))

func go(sec: float) -> void:
	var t := 0.0
	while t < sec:
		await process_frame
		var d := minf(root.get_process_delta_time(),0.05)
		t += d
		r.update_zombies(d)
