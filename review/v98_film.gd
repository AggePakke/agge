extends SceneTree
# v0.98: the film. PART=drive,fire,evening,strand,end, with --write-movie.
# FROM and GOAL pick the camps of the drive, FPS must match --fixed-fps.
var g

func wait(t: float) -> void: await create_timer(t).timeout

func at_camp(s, kind: String, stop: int) -> void:
	g.stop_number = stop
	s.place.stop = -1
	g.outdoor.force_kind = kind
	s.place.ensure()

func drive(s) -> void:
	var from := OS.get_environment("FROM") if OS.has_environment("FROM") else "lake"
	s.run_salt = int(OS.get_environment("SALT")) if OS.has_environment("SALT") else 4711
	at_camp(s,from,int(OS.get_environment("STOP")) if OS.has_environment("STOP") else 3)
	s.next_kind = OS.get_environment("GOAL") if OS.has_environment("GOAL") else "woods"
	g.outdoor.force_kind = ""
	var road = g.v4.highway
	road.snapshot = ""
	road.park(g,from)
	if not g.looking_forward: g.turn_seat()
	await wait(1.2)
	g.message.text = ""
	g.animation_busy = true
	g.v4.driving = true
	g.v4.block_kind = "test"
	g.v4.holding = true
	road.start(g,28.0,false)
	g.camera.position = Vector3(0.1,1.72,2.72)
	var fps := float(OS.get_environment("FPS")) if OS.has_environment("FPS") else 15.0
	var t := 0.0
	while t <= 28.0:
		g.v4.drive_clock = t
		road.tick(t)
		await process_frame
		t += 1.0/fps
	road.stop()

func fire(s) -> void:
	s.passenger = s.person(0)
	s.passenger.merge({"trust":60},true)
	at_camp(s,"woods",4)
	g.outdoor.enter()
	g.outdoor.fire_lit = true
	g.outdoor.fire_day = g.day
	g.outdoor.update_fire_visual()
	await wait(7.0)

func _initialize() -> void:
	root.size = Vector2i(1280,720)
	g = load("res://main.tscn").instantiate()
	root.add_child(g)
	await wait(1.0)
	var s = g.survival
	s.story.phone_day = 99
	for k in ["water","homes","daylight","look","turn","needs","end_day","prepared","door","drive","light","outside","day2","day3"]: g.guide.seen[k] = true
	g.day = 8
	g.has_dog = true
	g.dog_food = 2
	g.tape = 2
	match OS.get_environment("PART"):
		"drive": await drive(s)
		"fire": await fire(s)
		"evening":
			if g.looking_forward: g.turn_seat()
			await wait(1.0)
			s.evening.show()
			await wait(6.0)
		"strand":
			if g.looking_forward: g.turn_seat()
			s.no_cues = false
			await wait(1.0)
			for one in ["fox:1","leak:1"]:
				s.strands.live = {}
				s.strands.forced = one
				s.strands.card()
				await wait(6.0)
				if not s.live_choices.is_empty(): s.pick(s.live_choices[0])
				await wait(5.0)
				s.hide_card()
				g.event_active = false
	print("FILM_OK")
	quit()
