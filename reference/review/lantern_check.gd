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
	s.passenger.trust = 50
	s.passenger.infection = 0
	s.passenger.bitten = false
	s.set_seat()
	game.has_dog = true
	game.has_cat = true
	game.v4.dog.visible = true
	game.v4.cat.visible = true
	game.update_status()
	await shot("seat")
	game.day = 8
	s.tonight = OS.get_environment("NF_EVENT")
	if s.tonight=="": s.tonight = "banken"
	game.night_resolved = -1
	var real := OS.get_environment("NF_REAL")=="1"
	if real:
		s.no_cues = false
		game.sleep_after_event = true
		game.hollow.quiet = 90.0
	game.start_event()
	if real:
		while not game.night: await process_frame
	await shot("wake",1.94 if real else 0.48)
	assert(game.nightfall.active and not game.lamp.visible)
	await shot("night",3.65)
	assert(game.nightfall.adjust>0.99)
	game.stage.lantern.show()
	game.stage.set_lantern(true)
	await shot("lantern")
	var n = game.nightfall
	var origin: Vector3 = game.stage.lantern_light.global_position
	assert(n.subject(game,origin).r > n.subject(game,origin+Vector3(0,0,5)).r+0.35)
	game.stage.set_lantern(false)
	game.flashlight.show()
	await shot("beam")
	var beam = game.flashlight
	var centre: Vector3 = beam.global_position-beam.global_basis.z*3
	assert(n.subject(game,centre).b>n.subject(game,centre+beam.global_basis.x*2).b+0.2)
	beam.light_energy = 0.0
	assert(n.subject(game,centre).is_equal_approx(n.subject(game,centre+beam.global_basis.x*2)))
	beam.light_energy = 2.45
	game.flashlight.hide()
	var interaction = game.interaction_visuals
	var tested := false
	for area in game.interactables:
		if area.get_meta("label","")!="Radio": continue
		interaction.hover(area)
		var spr: Sprite3D = interaction.highlighted_sprite
		if not spr: continue
		var prev := spr.modulate
		var tint := Color("516377")
		spr.set_meta("dusk_base",tint)
		interaction.hover(area)
		assert(not spr.modulate.is_equal_approx(prev))
		var once := spr.modulate
		interaction.hover(area)
		assert(spr.modulate.is_equal_approx(once))
		interaction.hover(null)
		assert(spr.modulate.is_equal_approx(tint))
		tested = true
		break
	assert(tested)
	var old_shadows: Array = game.nightfx.curtain_shadows.duplicate()
	s.continue_night()
	assert(not game.event_active)
	if real:
		while game.night or game.animation_busy: await process_frame
		assert(game.day==9)
	else: game.toggle_night()
	await shot("morning")
	assert(game.lamp.visible and not game.nightfall.active and game.nightfall.rear.light_energy==0.0)
	for shadow in old_shadows: assert(not is_instance_valid(shadow))
	print("LANTERN_OK ",OS.get_environment("NF_EVENT"))
	game.queue_free()
	await process_frame
	quit()
