extends SceneTree
# v0.93 clip: a drive from a lake to a farm, then the back window, the
# peephole and the door at the new stop. Run with --write-movie.
var g
func hold(t: float) -> void: await create_timer(t).timeout
func _initialize() -> void:
	g = load("res://main.tscn").instantiate()
	root.add_child(g)
	await hold(0.8)
	var s = g.survival
	s.story.phone_day = 99
	s.place.forks_enabled = false
	g.day = 7
	for k in ["water","homes","daylight","look","turn","needs","end_day","prepared","door","drive","light","outside","day2","day3","rear","peephole"]: g.guide.seen[k] = true
	var O = load("res://outlook.gd")
	for salt in range(1,3000):
		if O.far_for(2,salt,7) == "farm" and O.pick(O.BEHIND,2,salt,11) == "car" and O.far_for(1,salt,7) == "steeple":
			s.run_salt = salt
			break
	g.stop_number = 1
	s.place.stop = -1
	g.outdoor.force_kind = "lake"
	s.place.ensure()
	g.v4.highway.snapshot = ""
	g.turn_seat()
	await hold(2.2)
	s.next_kind = "mountains"
	g.outdoor.force_kind = "mountains"
	g.v4.drive_now()
	await hold(1.0)
	while g.v4.driving: await process_frame
	await hold(2.4)
	for c in g.choices.get_children(): c.queue_free()
	g.close_detail(true)
	g.event_active = false
	g.turn_seat()
	await hold(1.4)
	g.open_rear_window()
	await hold(3.4)
	g.close_detail()
	await hold(0.6)
	s.visitor = s.person(3)
	g.open_peephole()
	await hold(4.0)
	g.close_detail(true)
	s.visitor = {}
	g.outdoor.enter()
	await hold(3.5)
	print("FILM_OK")
	quit()
