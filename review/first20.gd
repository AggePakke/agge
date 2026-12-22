extends SceneTree
# v69 B: the first twenty minutes as a new player sees them. Title, the
# house (look, then grab), the camper on day 1, Cal's voicemail, stepping
# outside, the evening, night 1 (always rain) and the morning of day 2.
# Every card and message is printed so it can be read for confusion.
var g
var out := ""
var n := 0
func shot(label: String, wait: float = 0.5) -> void:
	await create_timer(wait).timeout
	await RenderingServer.frame_post_draw
	n += 1
	root.get_texture().get_image().save_png(out.path_join("%02d_%s.png" % [n,label]))
	var s = g.survival if g != null else null
	if s != null:
		print("[%s] CARD=%s | %s" % [label,s.card_title.text if s.card.visible else "-",s.card_body.text.replace("\n"," ") if s.card.visible else ""])
		var ls := []
		for c in s.live_choices: ls.append(str(c.label))
		if s.card.visible: print("      choices: ",ls)
		print("      MSG=",g.message.text.replace("\n"," "))
		if g.guide != null: print("      GUIDE showing=",g.guide.showing," live=",g.guide.live," out=",g.outdoor.active if g.outdoor else null," busy=",g.animation_busy," turning=",g.turning)

func choose(prefix: String) -> bool:
	var s = g.survival
	for c in s.live_choices:
		if str(c.label).begins_with(prefix):
			await s.pick(c)
			return true
	print("NO CHOICE ",prefix)
	return false

func _initialize() -> void:
	out = OS.get_environment("STILL_HERE_REVIEW_DIR")
	DirAccess.make_dir_recursive_absolute(out)
	create_timer(240.0).timeout.connect(func(): quit(1))
	call_deferred("run")

func run() -> void:
	g = load("res://main.tscn").instantiate()
	root.add_child(g)
	await create_timer(0.6).timeout
	g.start_intro(true)
	var house = g.house
	if house.film != null and is_instance_valid(house.film):
		await create_timer(1.0).timeout
		await shot("tv_bulletin",0.2)
		house.film.finish()
		await create_timer(0.5).timeout
	house.immortal = true
	await shot("house_look",1.0)
	house.look_yaw = 90.0
	await shot("house_look_left",0.4)
	# Skip to the grab.
	house.clock = 0.05
	await create_timer(0.4).timeout
	await shot("house_grab",0.3)
	# Take food and water first, like a careful player would.
	var want := ["Canned food","Water can","Peaches","Medicine","Bandages","Dog","Pot","Bucket","Hatchet","Crowbar","Flashlight"]
	var loaded := 0
	for label in want:
		for a in house.pickups:
			if is_instance_valid(a) and a.get_meta("label","") == label:
				if house.slots_used() + int(a.get_meta("slots")) > house.HANDS:
					house.body.position = house.zone_center
					house.interact()
				house.focus = a
				house.interact()
				loaded += 1
				break
	house.body.position = house.zone_center
	house.interact()
	print("LOADED ",house.stowed)
	await shot("house_loaded",0.3)
	house.zombie.visible = false
	house.finish(true)
	await create_timer(4.0).timeout
	var s = g.survival
	s.no_cues = true
	await shot("day1_camper",0.4)
	# Cal's voicemail (the prologue card).
	await shot("day1_voicemail",0.6)
	await choose("Start the engine")
	await shot("day1_driving",1.6)
	await shot("day1_stop_menu",3.0)
	await shot("day1_stop_menu_b",4.0)
	g.close_detail(true)
	g.turn_seat()
	await create_timer(0.8).timeout
	# Step outside, once she has stopped.
	while g.v4.driving or g.animation_busy or g.turning: await create_timer(0.2).timeout
	await shot("day1_arrived",0.6)
	if g.outdoor != null:
		g.outdoor.step_outside()
		await shot("day1_outside",1.6)
		await shot("day1_outside_b",3.0)
		g.close_detail()
		await create_timer(1.5).timeout
	# Spend the light and end the day.
	g.energy = 0
	await create_timer(0.6).timeout
	await shot("day1_evening",0.6)
	if s.card.visible:
		var first: String = str(s.live_choices[0].label) if not s.live_choices.is_empty() else ""
		for c in s.live_choices:
			if str(c.label).begins_with("Sleep") or str(c.label).begins_with("Go to sleep") or str(c.label).begins_with("Nothing"):
				first = str(c.label)
		await choose(first)
	await create_timer(0.5).timeout
	if s.card.visible: s.continue_night()
	g.next_day()
	await shot("night1_a",2.5)
	await shot("night1_b",2.5)
	for i in 6:
		if s.card.visible:
			if not s.live_choices.is_empty():
				var c = null
				for x in s.live_choices:
					if not x.get("_hidden",false): c = x
				if c != null: await s.pick(c)
				else: s.continue_night()
			else: s.continue_night()
			await shot("night1_step%d" % i,1.2)
		else:
			await create_timer(1.0).timeout
	await shot("day2_morning",2.0)
	print("DAY ",g.day," energy ",g.energy," food ",g.food," water ",g.water)
	print("FIRST20_DONE")
	quit(0)
