extends SceneTree
# v53 review: the metal water tank, scrap and the upgrades menu.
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
	g.water = 14
	s.give("scrap",8)
	s.give("tape",2)
	g.energy = 3
	g.update_status()
	await shot("u01_tank")
	g.open_storage()
	await create_timer(0.8).timeout
	s.up.menu()
	await shot("u02_upgrades")
	var labels := []
	for c in s.live_choices: labels.append(c.label)
	print("UPGRADES ", labels)
	for id in ["door","bars","rain","rack"]:
		s.upgrades[id] = true
	g.update_status()
	s.continue_night()
	g.close_detail(true)
	await create_timer(0.6).timeout
	assert(s.food_cap() == 16)
	var mods: Array = s.guard_mods(false)
	assert(mods.size() > 5)
	var lines := []
	s.up.morning(lines,"regn")
	print("MORNING ", lines)
	g.open_rear_window()
	await shot("u03_bars",0.8)
	g.close_detail(true)
	print("UPGRADES_OK")
	quit()
