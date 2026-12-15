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
	game.energy = 4
	s.passenger = s.person(6)
	s.set_seat()
	game.has_dog = true
	game.has_cat = true
	game.v4.dog.visible = true
	game.v4.cat.visible = true
	game.update_status()
	await shot("seat")
	assert(not game.dusk.scuffs[0].visible)
	game.day = 39
	await shot("worn")
	game.toggle_night()
	await shot("seat_night")
	game.toggle_night()
	await shot("restored")
	for area in game.interactables:
		if area.get_meta("label","")=="Radio":
			game.set_process(false)
			game.interaction_visuals.hover(area)
			await shot("hover")
			game.interaction_visuals.hover(null)
			game.set_process(true)
			break
	assert(game.dusk.scuffs[4].visible)
	s.seasons.weather = "drizzle"
	game.turn_seat()
	await shot("windshield",1.3)
	game.turn_seat()
	await create_timer(1.1).timeout
	game.open_rear_window()
	await shot("rain",1.1)
	assert(game.dusk.panes[0].visible)
	game.toggle_night()
	await shot("dark")
	game.scares().glass_strike()
	await shot("strike",0.15)
	await shot("prints",0.75)
	assert(not game.dusk.face.visible)
	game.close_detail(true)
	game.toggle_night()
	await create_timer(0.9).timeout
	var camp = game.outdoor
	camp.rng.seed = 112
	s.seasons.weather = "clear"
	for stop in [1,2,3]:
		game.stop_number = stop
		camp.force_kind = "woods"
		s.place.arrive()
		game.energy = 1
		camp.enter(true)
		camp.threat_limit = 999.0
		camp.dusk_woods.hide_watcher()
		await shot("stop"+str(stop),1.25)
		if stop == 1:
			camp.dusk_woods.timer = 1.5
			await shot("watcher",0.38)
			assert(camp.dusk_woods.watcher.visible)
			camp.look_yaw = 16
			await process_frame
			await process_frame
			assert(not camp.dusk_woods.watcher.visible)
			game.night = true
			await shot("night_woods")
			game.night = false
			await process_frame
		game.close_detail(true)
		await create_timer(0.5).timeout
	print("DUSK_OK")
	game.queue_free()
	await process_frame
	quit()
