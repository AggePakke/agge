extends SceneTree
# v55 review: risk and reward nights, the dog, gifts, expeditions you run yourself.
var g
var fails := 0
func shot(name: String, wait: float = 0.6) -> void:
	await create_timer(wait).timeout
	await RenderingServer.frame_post_draw
	g.get_viewport().get_texture().get_image().save_png(OS.get_environment("STILL_HERE_REVIEW_DIR") + "/" + name + ".png")
func choose(label: String) -> void:
	for c in g.survival.live_choices:
		if str(c.label).begins_with(label):
			await g.survival.pick(c)
			return
	print("NO CHOICE ", label)
	fails += 1
func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(OS.get_environment("STILL_HERE_REVIEW_DIR"))
	g = load("res://main.tscn").instantiate()
	root.add_child(g)
	await create_timer(0.8).timeout
	var s = g.survival
	var f = s.fortune
	g.day = 5
	# Every fortune night once: print each outcome.
	var i := 0
	for id in ["f_rustle","f_crate","f_stranger","f_roadkill","f_cat","f_barrel","f_farm"]:
		g.health = 100
		g.night_resolved = -1
		g.event_active = false
		s.tonight = id
		g.start_event()
		await shot("f%02d_%s" % [i,id],1.2)
		var labels := []
		for c in s.live_choices: labels.append(c.label)
		print("EVENT ", id, " title=", s.card_title.text, " choices=", labels)
		for c in s.live_choices.duplicate():
			if str(c.label).begins_with("Open the door") or str(c.label).begins_with("Look through"): continue
			print("   win  ", c.label, ": ", await c.win.call())
			if c.has("lose"): print("   lose ", c.label, ": ", await c.lose.call())
		s.hide_card()
		g.complete_night()
		await create_timer(5.0).timeout
		i += 1
	# The rustle, both ways.
	for want in ["tins","bite"]:
		g.health = 100
		g.night_resolved = -1
		g.event_active = false
		s.tonight = "f_rustle"
		g.start_event()
		await create_timer(1.0).timeout
		f.fate = want
		g.food = 2
		var food0: int = g.food
		var hp0: int = g.health
		for c in s.live_choices:
			if c.label == "Open the door":
				if want == "bite":
					create_timer(0.95).timeout.connect(func(): shot("f20_doer_jumpscare",0.0))
					await s.pick(c)
				else:
					await s.pick(c)
		await shot("f21_doer_%s" % want,0.4)
		print("RUSTLE ", want, " food ", food0, "->", g.food, " hp ", hp0, "->", g.health, " :: ", s.card_body.text)
		if want == "tins": assert(g.food > food0)
		else: assert(g.health < hp0)
		s.continue_night()
		await create_timer(5.0).timeout
	# A gift when someone climbs aboard.
	s.passenger = {}
	s.visitor = s.person(8)
	s.visitor.asked_who = true
	var before := [g.food,s.raw_meat,s.medicine,s.bottles_full,g.tape,s.scrap,g.batteries,s.wood,g.blankets,s.matches,g.bandages]
	s.invite()
	var after := [g.food,s.raw_meat,s.medicine,s.bottles_full,g.tape,s.scrap,g.batteries,s.wood,g.blankets,s.matches,g.bandages]
	print("GIFT ", g.message.text)
	await shot("f30_gave", 0.5)
	# Send them out with the dog.
	g.close_detail(true)
	s.passenger.trust = 70
	s.give("food",4)
	s.bottles_full = 4
	g.has_dog = true
	s.dog_hurt = 0
	s.expedition_card()
	await create_timer(0.3).timeout
	await choose("Food")
	await create_timer(0.3).timeout
	await shot("f31_hunden_med",0.2)
	# v69: the dog is packed like a thing, then "Send them".
	await choose("The dog comes along")
	await create_timer(0.1).timeout
	await choose("Send them")
	assert(s.dog_with == "passenger" and not g.has_dog)
	s.continue_night()
	var meat := 0
	var food := 0
	# Bring them back many times to see what the skill does.
	for k in 40:
		s.passenger.away = 1
		s.passenger.away_days = 2
		s.passenger.away_stop = g.stop_number
		s.passenger.away_target = "food"
		s.dog_with = "passenger"
		s.dog_hurt = 0
		g.food = 0
		s.raw_meat = 0
		var lines := []
		s.expedition_return(lines)
		if s.passenger.is_empty():
			s.passenger = s.person(8)
			s.passenger.trust = 70
			continue
		food += g.food
		meat += s.raw_meat
	print("EXPEDITION butcher+dog 2 days x40: food ", food, " meat ", meat)
	# Going out yourself, for food, with the dog.
	s.passenger = {}
	s.set_seat()
	g.has_dog = true
	s.dog_with = ""
	g.energy = 3
	g.open_stop()
	await create_timer(0.3).timeout
	s.jobs.forest_card()
	await shot("f40_selv_ud",0.4)
	var lbl := []
	for c in s.live_choices: lbl.append(c.label)
	print("SELF ", lbl)
	await choose("Food")
	s.outing.raids_enabled = false
	await choose("Set out")
	await create_timer(4.5).timeout
	await shot("f41_selv_resultat",0.4)
	print("SELF RESULT ", s.card_body.text)
	print("FORTUNE_OK fails=", fails)
	quit()
