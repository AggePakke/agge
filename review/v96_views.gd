extends SceneTree
# v0.96 pictures. ONLY=hold,door,card,out
var g
var s
var dir := OS.get_environment("STILL_HERE_REVIEW_DIR")

func shot(name: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s.png" % [dir,name])
	print("STEP ",name)

func index(id: String) -> int:
	for i in s.ROSTER.size():
		if str(s.ROSTER[i].id) == id: return i
	return -1

func board(id: String) -> void:
	s.passenger = {}
	s.visitor = s.person(index(id))
	s.visitor.liar = false
	s.visitor.bitten = false
	s.invite()
	s.passenger.trust = 62

func _initialize() -> void:
	root.size = Vector2i(1280,720)
	g = load("res://main.tscn").instantiate()
	root.add_child(g)
	await create_timer(1.0).timeout
	s = g.survival
	g.day = 11
	var only := OS.get_environment("ONLY").split(",",false)
	var who := OS.get_environment("WHO").split(",",false)
	if "hold" in only:
		for id in who:
			board(id)
			s.no_cues = true
			g.health = 90
			g.night_resolved = -1
			g.event_active = false
			g.animation_busy = false
			s.tonight = OS.get_environment("EVENT") if OS.has_environment("EVENT") else "vandrere"
			if OS.get_environment("SPENT") == "1": s.passenger.talent_day = g.day
			for k in 40:
				g.start_event()
				await process_frame
				await process_frame
				if s.cast.held != null or s.prepared.has(s.gear.area_for("Passenger")): break
				s.hide_card()
				g.event_active = false
				g.night_resolved = -1
			await create_timer(1.3).timeout
			g.nightfx.release()
			await create_timer(0.8).timeout
			await shot("hold_"+id)
			s.hide_card()
			g.complete_night()
			s.morning_active = false
			g.event_active = false
			g.close_detail(true)
	if "door" in only:
		s.passenger = {}
		var signs := [[],["breath"],["arm"],["light"],["sway"]]
		for i in signs.size():
			s.visitor = s.person(index(who[i % who.size()]))
			s.visitor.signs = signs[i]
			s.visitor.pose = "stand"
			g.open_peephole()
			for k in 3:
				await create_timer(0.8).timeout
				await shot("door_%s_%d" % ["none" if signs[i].is_empty() else signs[i][0],k])
			if i == 1:
				s.look_closer()
				await shot("door_watch")
				s.ask_who()
				await shot("door_who")
			g.close_detail(true)
			await create_timer(0.3).timeout
	if "card" in only:
		for id in who:
			board(id)
			s.jobs.wear = 60
			g.health = 60
			await create_timer(0.6).timeout
			g.open_passenger_view()
			await create_timer(1.2).timeout
			await shot("card_"+id)
			s.talk_menu()
			s.talk_story()
			await shot("talk_"+id)
			g.close_detail(true)
			await create_timer(0.8).timeout
			g.clear_choices()
			s.talents.asked_day = -1
			s.talents.bring_up()
			await shot("ask_"+id)
	if "out" in only:
		s.no_cues = false
		board(who[0])
		g.clear_choices()
		s.talents.use()
		for k in 14:
			await create_timer(0.35).timeout
			await shot("out_%02d" % k)
	if "drive" in only:
		board("dale")
		g.clear_choices()
		s.place.forks_enabled = false
		g.energy = 0
		s.talents.use()
		for k in 9:
			await create_timer(1.6).timeout
			await shot("drive_%02d" % k)
	print("VIEWS_OK")
	quit()
