extends SceneTree
var game
var out: String

func shot(label: String, wait := 0.6) -> void:
	await create_timer(wait).timeout
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	assert(img.save_png(out.path_join(label+".png")) == OK)

func _initialize() -> void:
	out = OS.get_environment("STILL_HERE_REVIEW_DIR")
	seed(154)
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	await create_timer(1.0).timeout
	var s = game.survival
	s.no_cues = true
	s.day_len = 6
	game.energy = 6
	game.update_status()
	assert(game.stage.grove.sprites.size()>50)
	game.open_hatch_view()
	await shot("hatch",1.3)
	game.close_detail(true)
	await create_timer(0.7).timeout
	game.open_rear_window()
	await shot("rear",1.1)
	game.close_detail(true)
	await create_timer(0.7).timeout
	var camp = game.outdoor
	camp.rng.seed = 112
	camp.force_kind = "woods"
	game.stop_number += 1
	s.place.arrive()
	s.seasons.weather = "clear"
	var before: Color = game.stage.sky.sky_top_color
	camp.enter(true)
	camp.threat_limit = 999.0
	for i in range(6,0,-1):
		game.energy = i
		await shot("phase"+str(7-i),1.2 if i==6 else 0.4)
		for tree in camp.grove.sprites:
			assert(not tree.shaded)
			if i in [1,6]: assert(tree.modulate.v<0.7)
	s.seasons.weather = "drizzle"
	await shot("drizzle")
	assert(camp.light_weather == "drizzle")
	s.seasons.winter = true
	s.seasons.weather = "fog"
	await shot("winter_fog")
	assert(camp.light_winter and camp.light_weather == "fog")
	game.close_detail(true)
	assert(game.stage.sky.sky_top_color.is_equal_approx(before))
	print("GROVE_OK camp=",camp.grove.sprites.size()," exterior=",game.stage.grove.sprites.size())
	game.queue_free()
	await process_frame
	quit()
