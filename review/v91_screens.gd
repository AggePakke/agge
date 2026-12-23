extends SceneTree
# v0.91: at most four choices and about 25 words at a time. Goes through every
# night event, thirty mornings and the menus, and lists what is over.
# PART=1/2 for the nights.
var g
var over := {}
func words_in(t: String) -> int:
	return Array(t.replace("\n"," ").split(" ",false)).size()
func note(where: String, text: String, buttons: int) -> void:
	var w := words_in(text)
	if w > 30 or buttons > 4:
		if not over.has(where) or over[where][0] < w or over[where][1] < buttons: over[where] = [w,buttons,text]
func card(where: String) -> void:
	var s = g.survival
	var n := 0
	for b in s.card_choices.get_children():
		if b is Button and b.visible and not b.is_queued_for_deletion(): n += 1
	note(where,s.card_body.text,n)
func menu(where: String) -> void:
	var n := 0
	for b in g.choices.get_children():
		if b is Button and b.visible and not b.is_queued_for_deletion(): n += 1
	note(where,g.message.text,n)
func _initialize() -> void:
	g = load("res://main.tscn").instantiate()
	root.add_child(g)
	await create_timer(0.8).timeout
	var s = g.survival
	s.no_cues = true
	for id in s.EVENT_TITLES:
		g.day = 12
		g.health = 100
		g.food = 6
		g.water = 12
		s.passenger = s.person(3)
		s.passenger.merge({"trust":60,"bitten":id == "forvandling","infection":2 if id == "forvandling" else 0},true)
		if id.begins_with("r_"):
			s.rival.state = ""
			s.rival.start(s.person(5),"test")
		s.visitor = s.new_visitor() if id == "banken" else {}
		g.night_resolved = -1
		g.event_active = false
		g.animation_busy = false
		s.tonight = id
		g.start_event()
		await create_timer(0.2).timeout
		card("night "+id)
		for c in s.live_choices.duplicate():
			if c.get("item","") in ["Flare"]: continue
			var w = await c.win.call()
			if w is String: note("result "+id,s.first_sentence(s.words(w)) if s.night_short else w,0)
		s.hide_card()
		g.complete_night()
		s.morning_active = false
		g.event_active = false
		await create_timer(1.0).timeout
		g.close_detail(true)
	# v0.98: what you wake up to.
	for k in 40:
		g.day = 4 + k
		g.health = 100
		s.game_over = false
		g.food = k % 3
		g.water = k % 4
		s.satiety = [90,50,20,4][k % 4]
		s.hydration = [80,20,50,3][(k/2) % 4]
		s.warmth = 30 if k % 5 == 0 else 80
		s.wound = 1 if k % 6 == 0 else 0
		s.passenger = s.person(k % 9) if k % 2 == 0 else {}
		if not s.passenger.is_empty(): s.passenger.merge({"trust":60},true)
		s.night_event = "regn"
		var t: String = s.words(s.overnight())
		if k % 8 == 0: print("WAKE ",t)
		note("waking",t,0)
	s.passenger = {}
	s.visitor = {}
	g.health = 100
	# v0.98: the card before you sleep, in every kind of evening.
	for k in 80:
		g.day = 3 + k % 30
		g.energy = k % 3
		g.tape = k % 2
		s.satiety = 30 if k % 5 == 0 else 80
		s.hydration = 30 if k % 7 == 0 else 80
		s.noise = 3 if k % 4 == 0 else 0
		g.has_dog = k % 3 == 0
		g.dog_food = 2
		s.passenger = s.person(k % 9) if k % 2 == 0 else {}
		if not s.passenger.is_empty(): s.passenger.merge({"trust":60},true)
		s.horde.active = k % 6 < 2
		s.horde.dist = k % 3
		s.watch_night = -1
		s.evening.show()
		card("evening %d" % k)
		s.hide_card()
	s.horde.active = false
	for k in 60:
		g.day = 5 + k % 30
		g.event_active = false
		s.morning_event()
		await create_timer(0.1).timeout
		card("morning "+s.card_title.text)
		for c in s.live_choices.duplicate():
			var w = await c.win.call()
			if w is String: note("result "+s.card_title.text,w,0)
			if c.has("lose"):
				w = await c.lose.call()
				if w is String: note("lost "+s.card_title.text,w,0)
			break
		s.continue_night()
	s.hide_card()
	g.event_active = false
	g.day = 9
	g.energy = 6
	s.passenger = s.person(5)
	s.passenger.trust = 60
	s.passenger_menu(); menu("passenger")
	s.talk_menu(); menu("talk")
	s.jobs.tools_menu(); menu("tools")
	s.jobs.repair_card(); card("repair")
	s.hide_card()
	s.place.ensure()
	s.place.stock.merge({"wood":7,"game":2,"wreck":20,"forage":2,"rooms":["barn"]},true)
	g.open_stop(); menu("stop")
	var keys := over.keys()
	keys.sort_custom(func(a,b): return over[a][0] > over[b][0])
	for k in keys: print("OVER %3d words %d choices  %s: %s" % [over[k][0],over[k][1],k,str(over[k][2]).replace("\n"," ").left(400)])
	print("SCREENS_OK over=%d" % over.size())
	quit()
