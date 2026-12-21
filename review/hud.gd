extends SceneTree
# v57 review: the status bar: warmth, words not numbers, red marks.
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
	g.ui.update()
	await shot("h01_normal",0.4)
	print("TIPS ", g.ui.tip_rects.keys())
	for k in g.ui.tip_rects.keys(): assert(not "%" in k)
	g.health = 22
	s.satiety = 10
	s.hydration = 12
	s.warmth = 12
	s.jobs.fuel = 8
	g.update_status()
	await shot("h02_kritisk",0.4)
	print("TIPS ", g.ui.tip_rects.keys())
	# Thirst: three nights from full, no drinking, a couple of actions a day.
	s.hydration = 100
	s.satiety = 100
	s.warmth = 70
	var t := []
	for n in 7:
		s.on_action(); s.on_action()
		var m: String = s.overnight()
		t.append("night %d: thirst %d hunger %d warmth %d health %d" % [n+1,s.hydration,s.satiety,s.warmth,g.health])
	for l in t: print(l)
	# Winter cold without a stove, then with.
	s.seasons.winter = true
	s.warmth = 70
	for n in 3: s.overnight()
	print("WINTER no stove warmth ", s.warmth, " ", s.warmth_word())
	s.stove_day = g.day
	g.blankets = 2
	s.overnight()
	print("WINTER stove+blankets warmth ", s.warmth, " ", s.warmth_word())
	print("HUD_OK")
	quit()
