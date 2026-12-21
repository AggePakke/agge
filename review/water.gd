extends SceneTree
# v59 review: water stops, vessels, treatment, energy costs. Set STILL_HERE_REVIEW_DIR.
var g
func shot(name: String, wait: float = 0.6) -> void:
	await create_timer(wait).timeout
	await RenderingServer.frame_post_draw
	g.get_viewport().get_texture().get_image().save_png(OS.get_environment("STILL_HERE_REVIEW_DIR") + "/" + name + ".png")
func choice_named(s, part: String):
	for c in s.live_choices:
		if str(c.label).contains(part): return c
	return null
func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(OS.get_environment("STILL_HERE_REVIEW_DIR"))
	g = load("res://main.tscn").instantiate()
	root.add_child(g)
	await create_timer(0.8).timeout
	var s = g.survival
	var ok := true
	g.outdoor.force_kind = "lake"
	s.give("matches",2)
	s.bottles_empty = 2
	g.energy = 4
	g.water = 6
	g.update_status()
	g.open_stop()
	await shot("w01_stop_menu",0.8)
	var labels := []
	for b in g.choices.get_children(): if b is Button: labels.append(b.text)
	print("STOP ", labels)
	if "Water" in labels or not "Go out yourself · 4 daylight" in labels: ok = false
	g.close_detail(true)
	g.door_menu()
	var dl := []
	for b in g.choices.get_children(): if b is Button: dl.append(b.text)
	print("DOOR ", dl)
	if not "Step outside" in dl: ok = false
	g.close_detail(true)
	s.jobs.water_card()
	await shot("w02_water_card",0.8)
	var bucket = s.gear.area_for("Bucket")
	g.interaction_visuals.hover(bucket)
	g.message.text = g.hover_text(bucket)
	await shot("w02b_bucket_hover",0.5)
	var names := []
	for c in s.live_choices: names.append(str(c.label) + (" [tile %s]" % c.item if c.has("item") else ""))
	print("WATER ", names)
	var fill = choice_named(s,"Fill the bucket")
	if fill == null: fill = choice_named(s,"Fill")
	if fill == null:
		print("NO FILL CHOICE"); ok = false
	else:
		var e0: int = g.energy
		fill.erase("item")
		s.pick(fill)
		await create_timer(0.3).timeout
		if g.energy != e0 - 1: print("ENERGY WRONG ", e0, " -> ", g.energy); ok = false
		await shot("w03_treat_card",0.6)
		var t := []
		for c in s.live_choices: t.append(str(c.label))
		print("TREAT ", t)
		var boil = choice_named(s,"Boil it in the pot")
		boil.erase("item")
		var w0: int = g.water
		s.pick(boil)
		await shot("w04_boiled",0.8)
		print("BOILED water ", w0, " -> ", g.water, " energy ", g.energy)
		if g.water <= w0 or g.energy != e0 - 2: ok = false
	# A second trip the same day is refused.
	g.close_detail(true)
	s.hide_card()
	s.jobs.water_card()
	var again := []
	for c in s.live_choices: again.append(str(c.label))
	print("AGAIN ", again)
	if not str(again).contains("carried all"): ok = false
	s.hide_card()
	# v67: going out yourself is 4 of the day's 6 parts.
	g.energy = 5
	g.open_stop()
	s.jobs.forest_card()
	await shot("w05_forest",0.6)
	var food = choice_named(s,"Food")
	print("FOREST ", food.label if food != null else "none")
	if food == null: ok = false
	await s.pick(food)
	await create_timer(0.2).timeout
	# v69: then what you take along, and "Set out · 4 daylight".
	s.outing.raids_enabled = false
	var go = choice_named(s,"Set out")
	if go == null or not str(go.label).contains("4 daylight"): ok = false
	s.pick(go)
	await create_timer(4.5).timeout
	print("FOREST energy left ", g.energy)
	if g.energy != 1: ok = false
	s.hide_card()
	g.close_detail(true)
	# Morning energy: sickness costs a stone.
	s.satiety = 80; s.hydration = 80; g.health = 90; s.warmth = 70; s.energy_debt = 0
	s.sick = 0
	var well: int = s.morning_energy([])
	s.sick = 1
	var lines := []
	var ill: int = s.morning_energy(lines)
	print("MORNING well ", well, " sick ", ill, " ", lines)
	s.sick = 0; s.satiety = 10; s.warmth = 20
	var late: int = s.morning_energy(lines)
	print("MORNING hungry+cold ", late, " ", lines)
	if late != well - 2: ok = false
	s.satiety = 80; s.warmth = 70
	# Camp outside: free to set up, same vessels.
	s.sick = 0
	g.energy = 3
	g.door_menu()
	var e1: int = g.energy
	g.outdoor.set_up()
	await create_timer(0.8).timeout
	print("CAMP energy ", e1, " -> ", g.energy)
	if g.energy != e1: ok = false
	g.survival.jobs.water_day = -1
	g.outdoor.water_menu("Lake shore")
	await shot("w06_camp_water",0.6)
	var cb := []
	for b in g.choices.get_children(): if b is Button: cb.append(b.text)
	print("CAMP ", cb)
	print("WATER_OK" if ok else "WATER_FAIL")
	quit()
