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
	await create_timer(0.9).timeout
	game.rng.seed = 1873
	var s = game.survival
	s.no_cues = true
	s.day_len = 6
	game.energy = 4
	var camp = game.outdoor
	camp.rng.seed = 112
	camp.threat_limit = 999.0
	for kind in ["lake","mountains","woods","house"]:
		camp.force_kind = kind
		game.stop_number += 1
		s.place.arrive()
		s.seasons.weather = "clear"
		game.energy = 6
		camp.enter(true)
		for animal in camp.wildlife: animal.visible = false
		await shot(kind+"_dawn",1.3)
		game.energy = 4
		await shot(kind+"_noon")
		game.energy = 1
		await shot(kind+"_dusk")
		if kind == "lake":
			camp.fire_lit = true
			camp.update_fire_visual()
			await shot("campfire",1.3)
			camp.fire_lit = false
			camp.update_fire_visual()
		game.close_detail(true)
		await create_timer(0.5).timeout
	game.energy = 4
	camp.force_kind = "lake"
	game.stop_number += 1
	s.place.arrive()
	s.seasons.weather = "fog"
	camp.enter(true)
	await shot("fog",1.3)
	game.close_detail(true)
	await create_timer(0.8).timeout
	game.open_stove()
	game.set_stove(true)
	await shot("fire")
	await shot("fire2",0.35)
	game.set_stove(false)
	await shot("cold")
	game.close_detail(true)
	await create_timer(0.6).timeout
	game.open_view_key(KEY_2)
	await shot("kitchen")
	s.listen_radio()
	await shot("radio",0.45)
	game.close_detail(true)
	await create_timer(0.8).timeout
	s.bottles_empty = 3
	s.bottles_full = 0
	game.water = 10
	game.update_status()
	game.enter_detail("storage",Vector3(-1.0,1.34,0.68),Vector3(-10,0,0))
	await shot("empty")
	game.fill_bottles(2)
	await shot("filling",0.25)
	await shot("full",1.4)
	assert(game.water == 8 and s.bottles_full == 2)
	assert(game.anims.pours.is_empty())
	assert(game.bottle_sprites[1].texture == game.stage.load_picture("water_bottle_full"))
	assert(game.bottle_sprites[2].texture == game.stage.load_picture("water_bottle_empty"))
	print("VISUAL_OK")
	game.queue_free()
	await process_frame
	quit()
