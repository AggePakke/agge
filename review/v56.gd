extends SceneTree
# v56 review: evening card, winter, sound before sight, a glimpse, memory, clues.
var g
func shot(name: String, wait: float = 0.6) -> void:
	await create_timer(wait).timeout
	await RenderingServer.frame_post_draw
	g.get_viewport().get_texture().get_image().save_png(OS.get_environment("STILL_HERE_REVIEW_DIR") + "/" + name + ".png")
func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(OS.get_environment("STILL_HERE_REVIEW_DIR"))
	g = load("res://main.tscn").instantiate()
	root.add_child(g)
	await create_timer(0.8).timeout
	var s = g.survival
	g.day = 6
	# Evening card.
	s.passenger = s.person(3)
	s.passenger.trust = 45
	s.set_seat()
	g.tape = 2
	g.stage.set_lantern(true)
	g.lantern_charge_day = g.day
	s.evening.enabled = true
	g.next_day()
	await shot("e01_aftenkort",0.5)
	print("EVENING ", s.card_body.text)
	var labels := []
	for c in s.live_choices: labels.append(c.label)
	print("EVENING CHOICES ", labels)
	for c in s.live_choices:
		if c.label == "Turn the lantern off":
			await s.pick(c)
			break
	assert(not g.stage.lantern_light.visible)
	for c in s.live_choices:
		if str(c.label).begins_with("Ask"):
			await s.pick(c)
			break
	assert(s.watch_night == g.day)
	await shot("e02_aftenkort_efter",0.3)
	s.evening.done_day = g.day
	s.hide_card()
	s.morning_active = false
	g.event_active = false
	# Sound before sight.
	s.no_cues = false
	s.tonight = "vandrere"
	g.start_event()
	await shot("e03_lyd_foer_syn",0.8)
	print("CUE ", g.message.text, " card visible=", s.card.visible)
	assert(not s.card.visible)
	await create_timer(10.5).timeout
	assert(s.card.visible)
	s.hide_card()
	g.complete_night()
	s.no_cues = true
	await create_timer(5.0).timeout
	# Winter.
	s.seasons.winter_day = g.day + 1
	var lines := []
	g.day += 1
	s.seasons.morning(lines)
	assert(s.seasons.winter)
	print("WINTER lines ", lines)
	g.toggle_night()
	g.toggle_night()
	g.event_active = false
	s.morning_event()
	await shot("e04_vinter_kort",0.5)
	print("WINTER ", s.card_body.text)
	s.continue_night()
	g.event_active = false
	g.turn_seat()
	await shot("e05_vinter_forrude",1.0)
	g.turn_seat()
	await create_timer(0.8).timeout
	var w := {"kulde":8,"regn":15}
	s.seasons.cold_weight(w)
	print("WINTER weights ", w)
	# Glimpse.
	if not g.night: g.toggle_night()
	g.scares().glimpse()
	await create_timer(0.15).timeout
	await shot("e06_syn",0.0)
	await create_timer(1.0).timeout
	# Memory.
	s.visitor = s.person(5)
	s.visitor.asked_who = true
	s.visitor.clue = false
	s.refuse()
	print("MEMORY ", s.passenger.get("memory",[]), " trust ", s.passenger.trust)
	assert(s.passenger.get("memory",[]).size() == 1)
	var got_recall := false
	for k in 60:
		var l2 := []
		s.overnight_passenger(l2)
		if s.passenger.is_empty(): break
		for l in l2:
			if "turned away" in l: got_recall = true
		s.passenger.trust = 30
	print("RECALL ", got_recall)
	# Clues.
	var c1: String = s.goals.find_clue()
	print("CLUE ", c1, " lead ", s.goals.lead)
	assert(s.goals.lead == 3 and s.goals.lead_boost() > 2.0)
	print("V56_OK")
	quit()
