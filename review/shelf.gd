extends SceneTree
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
	s.goals.parts = ["motor","prop","fuel_line","plugs"]
	s.goals.pages = ["a","b","c"]
	g.update_status()
	g.open_storage()
	await shot("k01_hylde",0.8)
	# Lake water card at a stop.
	g.close_detail(true)
	s.jobs.fish_card()
	await shot("k02_soe",0.5)
	var labels := []
	for c in s.live_choices: labels.append(c.label)
	print("LAKE ", labels)
	g.water = 4
	print(s.jobs.lake_water(true,false))
	print(s.jobs.lake_water(false,true))
	print("SHELF_OK")
	quit()
