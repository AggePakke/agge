extends SceneTree
# v57 bug hunt: start every night event and run every choice, win and lose.
# Any SCRIPT ERROR in the output is a bug. Prints ALL_OK at the end.
var g
func _initialize() -> void:
	g = load("res://main.tscn").instantiate()
	root.add_child(g)
	await create_timer(0.8).timeout
	var s = g.survival
	s.no_cues = true
	var ids: Array = s.EVENT_TITLES.keys()
	# PART=1/3 runs every third event, so the parts can run side by side.
	var part := OS.get_environment("PART").split("/",false)
	if part.size() == 2: ids = ids.filter(func(e): return ids.find(e) % int(part[1]) == int(part[0]) - 1)
	var n := 0
	for id in ids:
		for rep in 2:
			g.day = 9 + rep
			g.health = 100
			g.food = 6
			g.water = 12
			s.bottles_full = 2
			g.tape = 2
			g.batteries = 2
			s.medicine = 2
			s.raw_meat = 2
			if id in ["skaenderi","koeleskab","mareridt","betro","forvandling"] or rep == 1:
				if s.passenger.is_empty():
					s.passenger = s.person(3)
					s.passenger.trust = 30 if id == "skaenderi" else 60
					s.passenger.bitten = id == "forvandling"
					s.passenger.infection = 2 if id == "forvandling" else 0
			else:
				s.passenger = {}
			if id.begins_with("r_"):
				s.rival.state = ""
				s.rival.start(s.person(5),"test")
			s.visitor = s.new_visitor() if id == "banken" else {}
			g.night_resolved = -1
			g.event_active = false
			g.animation_busy = false
			s.tonight = id
			s.monsters.stag_day = g.day - 1
			g.start_event()
			await create_timer(0.3).timeout
			var labels := []
			for c in s.live_choices.duplicate():
				labels.append(c.label)
				if c.get("item","") in ["Flare","Disposable camera"]: continue
				var w = await c.win.call()
				if c.has("lose"): await c.lose.call()
				n += 1
			print("EV ", id, " ", labels)
			s.hide_card()
			g.complete_night()
			s.morning_active = false
			g.event_active = false
			await create_timer(4.0).timeout
			g.close_detail(true)
	# Mornings and day events.
	for k in 30:
		g.day = 5 + k
		g.event_active = false
		s.morning_event()
		await create_timer(0.2).timeout
		for c in s.live_choices.duplicate():
			await c.win.call()
			if c.has("lose"): await c.lose.call()
			n += 1
		s.continue_night()
	print("ALL_OK choices=", n)
	quit()
