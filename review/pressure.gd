extends SceneTree
# v37 review: fuel, danger over the days, staying put, beasts at the camp.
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
	var j = s.jobs
	await shot("p00_hud_fuel")
	g.turn_seat()
	await shot("p01_dash_fuel_60",1.2)
	j.fuel = 6
	g.update_fuel_gauge()
	g.update_status()
	await shot("p02_dash_fuel_empty",0.4)
	g.energy = 3
	g.v4.drive()
	await create_timer(0.3).timeout
	print("DRIVE_EMPTY ", g.message.text)
	assert("dry" in g.message.text)
	g.searched_stop = false
	g.open_stop()
	await shot("p03_stop_menu_empty",0.6)
	var labels := []
	for c in g.choices.get_children(): labels.append(c.text)
	print("STOP ", labels)
	# v67: fuel comes from a wreck at the place (or from going out yourself).
	s.place.stock.wreck = 20
	g.open_stop()
	labels = []
	for c in g.choices.get_children(): labels.append(c.text)
	assert("Siphon the wreck · 1 daylight" in labels and "Go out yourself · 4 daylight" in labels)
	j.siphon()
	print("SIPHON ", g.message.text, " fuel=", j.fuel)
	assert(j.fuel > 6)
	await shot("p04_after_siphon",0.6)
	# Danger tiers
	for d in [1,6,11,16]:
		g.day = d
		print("TIER day ", d, " = ", s.danger_tier())
	g.day = 1
	var counts := {"calm":0,"hostile":0}
	for i in 400:
		var e: String = s.pick_tonight()
		if e in s.CALM_EVENTS: counts.calm += 1
		elif e in s.HOSTILE_EVENTS: counts.hostile += 1
	print("DAY1 ", counts)
	g.day = 16
	counts = {"calm":0,"hostile":0}
	for i in 400:
		var e: String = s.pick_tonight()
		if e in s.CALM_EVENTS: counts.calm += 1
		elif e in s.HOSTILE_EVENTS: counts.hostile += 1
	print("DAY16 ", counts)
	# Staying put: same stop three nights.
	g.day = 4
	s.last_stop = g.stop_number
	s.stay_nights = 1
	print("MORNING ", s.overnight())
	# Beast at the camp
	g.day = 12
	g.energy = 3
	var o = g.outdoor
	o.set_up()
	await create_timer(0.8).timeout
	o.force_beast = "wolf"
	o.release_zombie()
	await shot("p05_camp_wolf",4.5)
	print("CAMP ", s.card_title.text, " / ", s.card_body.text if "card_body" in s else "")
	g.close_detail(true)
	s.hide_card()
	g.event_active = false
	await create_timer(0.5).timeout
	g.day = 13
	o.closed_day = -1
	o.set_up()
	await create_timer(0.8).timeout
	o.force_beast = "bear"
	o.release_zombie()
	await shot("p06_camp_bear",5.0)
	print("PRESSURE_OK")
	quit()
