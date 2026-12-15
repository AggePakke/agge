extends SceneTree
# Continuity audit: bare camper (nothing carried from the house), no dog,
# no cat, no passenger, no matches/tape/batteries/medicine. Prints every
# card and every choice that is still offered. Does not run the choices.
var g
func bare(s) -> void:
	g.health = 100; g.food = 2; g.water = 4
	s.bottles_full = 0; g.tape = 0; g.batteries = 0; s.medicine = 0
	s.raw_meat = 0; s.matches = 0; s.passenger = {}
	g.has_dog = false; g.has_cat = false
func dump(s, tag: String) -> void:
	print("== ", tag, " | ", s.card_title.text, " | ", s.card_body.text.replace("\n"," "))
	for c in s.live_choices:
		print("   - ", c.label, "  item=", c.get("item",""), " cost=", c.get("cost",{}), (" HIDDEN" if c.get("_hidden",false) else ""))
	if not s.gear.missing.is_empty(): print("   missing: ", s.gear.missing)
func _initialize() -> void:
	g = load("res://main.tscn").instantiate()
	root.add_child(g)
	await create_timer(0.8).timeout
	g.apply_intro({})
	var s = g.survival
	s.no_cues = true
	for id in s.EVENT_TITLES.keys():
		g.day = 9
		bare(s)
		if id.begins_with("r_"):
			s.rival.state = ""
			s.rival.start(s.person(5),"test")
		s.visitor = s.new_visitor() if id == "banken" else {}
		g.night_resolved = -1; g.event_active = false; g.animation_busy = false
		s.tonight = id
		s.monsters.stag_day = g.day - 1
		g.start_event()
		await create_timer(0.25).timeout
		dump(s, "NIGHT " + id)
		s.hide_card(); g.complete_night(); s.morning_active = false; g.event_active = false
		await create_timer(3.5).timeout
		g.close_detail(true)
	for k in 40:
		g.day = 5 + k
		bare(s)
		g.event_active = false
		s.morning_event()
		await create_timer(0.15).timeout
		dump(s, "MORNING d" + str(g.day))
		s.continue_night()
	print("AUDIT_DONE")
	quit()
