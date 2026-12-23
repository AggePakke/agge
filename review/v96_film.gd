extends "res://review/v96_views.gd"
# v0.96 film: the door, one evening on board, and a night with something held out.
# PART=door,day,night  (for --write-movie)
func wait(t: float) -> void:
	await create_timer(t).timeout

func _initialize() -> void:
	g = load("res://main.tscn").instantiate()
	root.add_child(g)
	await wait(1.0)
	s = g.survival
	g.day = 11
	s.no_cues = false
	match OS.get_environment("PART"):
		"door": await film_door()
		"day": await film_day()
		_: await film_night()
	print("FILM_OK")
	quit()

func film_door() -> void:
	for one in [["mira","arm"],["hank","breath"]]:
		s.passenger = {}
		s.visitor = s.person(index(one[0]))
		s.visitor.signs = [one[1]]
		s.visitor.liar = false
		s.visitor.bitten = false
		s.visitor.pose = "stand"
		g.open_peephole()
		await wait(4.0)
		s.look_closer()
		await wait(4.0)
		if one[0] == "hank":
			seed(4)
			s.invite()
			await wait(6.5)
		g.close_detail(true)
		await wait(0.4)

func film_day() -> void:
	board("smiley")
	await wait(1.0)
	g.open_passenger_view()
	await wait(3.0)
	g.close_detail(true)
	g.clear_choices()
	s.talents.use()
	await wait(8.0)
	g.clear_choices()
	g.detail_mode = ""
	board("dale")
	await wait(3.0)
	print("READY ",s.talents.ready()," ",s.talents.useful()," ",g.animation_busy," ",g.turning," ",g.event_active)
	s.place.forks_enabled = false
	g.energy = 0
	s.talents.use()
	await wait(11.0)

func film_night() -> void:
	s.no_cues = true
	board("mortimer")
	s.passenger.talent_day = g.day
	g.health = 90
	s.tonight = "vandrere"
	for k in 40:
		g.start_event()
		await process_frame
		await process_frame
		if s.cast.held != null: break
		s.hide_card()
		g.event_active = false
		g.night_resolved = -1
	await wait(1.2)
	g.nightfx.release()
	await wait(4.5)
	if s.cast.held != null: s.pick_prepared(s.cast.held)
	await wait(8.0)
