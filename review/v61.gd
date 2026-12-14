extends SceneTree
# v61 review: daylight arc, step outside, the evening with "Work into the dark", gentle horde.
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
	var ok := true
	print("START energy ", g.energy, " part ", s.part_now())
	if g.energy != 4 or s.part_now() != "Midday": ok = false
	await shot("x01_daylight_midday",0.5)
	# Slept late and winter.
	s.satiety = 10; s.warmth = 20
	g.energy = s.morning_energy([])
	g.update_status()
	print("LATE energy ", g.energy, " part ", s.part_now(), " slept ", s.slept_late)
	await shot("x02_daylight_slept_late",0.5)
	s.satiety = 80; s.warmth = 70
	s.seasons.winter = true
	s.seasons.winter_day = 1
	g.day = 20
	g.energy = s.morning_energy([])
	print("WINTER len ", s.day_len, " energy ", g.energy)
	if s.day_len != 4: ok = false
	await shot("x03_daylight_deep_winter",0.5)
	s.seasons.winter = false
	g.day = 1
	g.energy = s.morning_energy([])
	# Step outside: black, then the camp.
	g.outdoor.force_kind = "lake"
	g.door_menu()
	await shot("x04_door_menu",0.4)
	g.outdoor.step_outside()
	await shot("x05_black",0.45)
	await create_timer(1.6).timeout
	print("OUTSIDE ", g.detail_mode, " energy ", g.energy)
	if g.detail_mode != "camp": ok = false
	await shot("x06_outside_lake",0.4)
	g.close_detail(true)
	# Daylight used: the evening card, with work into the dark.
	s.evening.enabled = true
	g.energy = 0
	g.update_status()
	await create_timer(0.6).timeout
	var labels := []
	for c in s.live_choices: labels.append(str(c.label))
	print("EVENING ", labels)
	if not "Work into the dark" in labels: ok = false
	await shot("x07_evening_dark",0.4)
	for c in s.live_choices:
		if str(c.label) == "Work into the dark":
			s.pick(c)
			break
	await create_timer(0.4).timeout
	print("DARK energy ", g.energy, " msg ", g.message.text)
	if g.energy != 1: ok = false
	await shot("x08_after_dark_work",0.4)
	# The horde: nights until it arrives without driving.
	var nights := []
	for run in 200:
		s.horde.active = true
		s.horde.dist = 4
		var n := 0
		while s.horde.dist > 0 and n < 40:
			s.horde.morning([])
			n += 1
		nights.append(n)
	nights.sort()
	print("HORDE nights to arrive median ", nights[100], " p10 ", nights[20])
	if nights[20] < 4: ok = false
	print("V61_OK" if ok else "V61_FAIL")
	quit()
