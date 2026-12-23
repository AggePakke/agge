extends "res://review/v95_dead.gd"
# v0.95 film: your own house, a rolled one, and the dead in it.
# PART=home,raid  (for --write-movie)
var eye_at := Vector3.ZERO
var eye_to := Vector3.ZERO

func _initialize() -> void:
	g = load("res://main.tscn").instantiate()
	root.add_child(g)
	await create_timer(0.8).timeout
	if OS.get_environment("PART") == "home": await film_home()
	else: await film_raid()
	print("FILM_OK")
	quit()

# The camera walks through points: [where, looking at, seconds].
func ride(stops: Array, act := false) -> void:
	for s in stops:
		var a := eye_at
		var b := eye_to
		var t := 0.0
		while t < s[2]:
			await process_frame
			var d := minf(root.get_process_delta_time(),0.05)
			t += d
			var k := smoothstep(0.0,1.0,minf(1.0,t/s[2]))
			eye_at = a.lerp(s[0],k)
			eye_to = b.lerp(s[1],k)
			look(eye_at+Vector3(0,0.018*sin(t*7.5)*float(a.distance_to(s[0]) > 0.3),0),eye_to)
			if act: r.update_zombies(d)

func cut(from: Vector3, to: Vector3) -> void:
	eye_at = from
	eye_to = to
	look(from,to)

func film_home() -> void:
	g.start_intro(true)
	r = g.house
	r.immortal = true
	if r.film != null: r.film.queue_free()
	r.cuts = false
	r.start_clock()
	await create_timer(0.3).timeout
	r.phase = "still"
	r.fade.color.a = 0.0
	for c in r.layer.get_children(): if c != r.fade: c.visible = false
	cut(Vector3(6,1.6,0.7),Vector3(5.6,1.4,3))
	await ride([[Vector3(5.9,1.6,1.6),Vector3(4.5,1.65,0.75),1.6],[Vector3(5.2,1.6,1.5),Vector3(4.5,1.65,0.75),1.0],[Vector3(5.6,1.6,2.4),Vector3(3.0,1.2,2.4),1.4],
		[Vector3(3.6,1.6,2.4),Vector3(0.6,1.0,2.8),1.6],[Vector3(2.8,1.6,2.2),Vector3(1.8,0.9,4.6),1.6]])
	cut(Vector3(7.9,1.6,0.9),Vector3(9.4,1.0,2.6))
	await ride([[Vector3(8.2,1.6,1.3),Vector3(9.4,0.9,2.7),1.6],[Vector3(9.9,1.6,3.9),Vector3(11.25,1.25,4.62),1.8]])
	cut(Vector3(3.9,1.6,5.5),Vector3(1.6,0.8,7.6))
	await ride([[Vector3(3.3,1.6,6.2),Vector3(2.0,0.8,8.0),2.2]])

func film_raid() -> void:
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
	await create_timer(0.5).timeout
	r.phase = "still"
	for c in r.layer.get_children(): if c != r.fade: c.visible = false
	if r.held_model != null: r.held_model.hide()
	z = r.zombies[0]
	for i in range(r.zombies.size()-1,0,-1):
		r.zombies[i].node.hide()
		r.zombies.remove_at(i)
	z.node.hide()
	var up := Vector3(0,1.6,0)
	for kind in ["hall","kitchen","living","bath"]:
		for c in r.rooms:
			if r.rooms[c] != kind: continue
			var q: Vector3 = r.cell_origin(c)
			cut(q+Vector3(3.5,1.6,2.0),q+Vector3(0.6,1.0,2.8))
			await ride([[q+Vector3(2.9,1.6,2.1),q+Vector3(1.0,1.0,0.9),1.7]])
			break
	z.node.show()
	var cell: Vector2i = r.entry
	for c in r.rooms: if r.rooms[c] == "bedroom": cell = c
	var o: Vector3 = r.cell_origin(cell)
	# Asleep on its feet; you back off.
	reset(o,Vector2(2.6,3.0),2.4)
	cut(o+Vector3(1.5,1.6,0.7),o+Vector3(2.6,1.2,3.0))
	z.brain.notice = -9.0
	await ride([[o+Vector3(1.8,1.6,1.2),o+Vector3(2.6,1.3,3.0),2.6]],true)
	# Sitting; it lifts its head; it gets up; it comes.
	reset(o,Vector2(2.6,2.9),0.0)
	r.sit_down(z,cell)
	var seat: Vector3 = z.node.position
	var way: Vector3 = -z.node.global_basis.z
	cut(seat+way*2.3+up+way.cross(Vector3.UP)*0.3,seat+Vector3(0,0.7,0))
	z.brain.notice = -0.6
	await ride([[seat+way*1.9+up,seat+Vector3(0,0.6,0),1.6]],true)
	var t := 0.0
	while z.brain.state != "chase" and t < 6.0:
		await go(0.05); t += 0.05
	await ride([[seat+way*2.4+up,seat+Vector3(0,1.1,0),1.4],[seat+way*2.7+up,seat+Vector3(0,1.3,0)+way*0.8,0.8]],true)
	# A door between you.
	if not r.doors.all.is_empty():
		var d: Dictionary = r.doors.all[0]
		r.doors.swing(d,false,0.1)
		reset(o,Vector2.ZERO,0.0)
		z.node.position = d.mid-d.into*0.75
		z.node.position.y = 0
		cut(d.mid+d.into*1.7+Vector3(0,1.6,0),d.mid+Vector3(0,1.2,0))
		await create_timer(0.3).timeout
		z.brain.go("chase")
		t = 0.0
		while not d.broken and t < 6.0:
			z.brain.known = r.me()
			z.brain.unseen = 0.6
			await go(0.1); t += 0.1
		await ride([[d.mid+d.into*2.1+Vector3(0,1.6,0),d.mid+Vector3(0,1.4,0),0.9]],true)
	# In the cupboard, with it outside.
	for spot in r.hideouts:
		if spot.low: continue
		reset(o,Vector2.ZERO,0.0)
		var out := Vector3(spot.front.x-spot.at.x,0,spot.front.y-spot.at.y).normalized()
		z.node.position = Vector3(spot.front.x,0,spot.front.y)+out*1.5
		z.node.rotation.y = atan2(out.x,out.z)
		z.brain.go("search")
		z.brain.sees = false
		z.brain.notice = 0.0
		r.go_in(spot)
		z.brain.knows_hide = null
		await create_timer(0.55).timeout
		r.in_hiding()
		z.brain.notice = 0.0
		z.brain.known = spot.front
		z.brain.begin_search()
		z.brain.hide = spot
		z.brain.target = spot.front
		z.brain.wait = 0.0
		z.brain.stops = 0
		t = 0.0
		while t < 4.4:
			await go(0.1); t += 0.1
		break
