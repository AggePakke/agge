extends SceneTree
# Still Here v43 review: the three camper jumpscares and the soundscape.
var game
var out := ""

func _initialize() -> void:
	out = OS.get_environment("STILL_HERE_REVIEW_DIR")
	if out.is_empty(): out = ProjectSettings.globalize_path("user://review-scares")
	DirAccess.make_dir_recursive_absolute(out)
	create_timer(60.0).timeout.connect(func(): quit(1))
	call_deferred("run")

func shot(label: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join(label + ".png"))

func wait_sting() -> bool:
	var end := Time.get_ticks_msec() + 4000
	while Time.get_ticks_msec() < end:
		await process_frame
		if game.sound.hit.stream == game.sound.get_sound("sting") and game.sound.hit.playing: return true
	return false

func run() -> void:
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	await create_timer(0.6).timeout
	assert(game.sound.wind.playing)
	for k in ["wind","crickets","birds","creak","heart","drone","sting"]: assert(game.sound.get_sound(k).data.size() > 0)
	game.toggle_night()
	game.day = 5
	game.open_rear_window()
	game.jump_rear()
	assert(await wait_sting())
	await create_timer(0.05).timeout
	await shot("j01_bagrude")
	await create_timer(1.2).timeout
	game.close_detail(true)
	await create_timer(0.5).timeout
	game.survival.visitor = {}
	game.open_peephole()
	game.sound.hit.stop()
	game.jump_peephole()
	assert(await wait_sting())
	await create_timer(0.04).timeout
	await shot("j02_kighul")
	await create_timer(1.0).timeout
	game.close_detail(true)
	await create_timer(0.6).timeout
	game.sound.hit.stop()
	game.sound.last_scare_day = -10
	game.sound.rng.seed = 1
	# Force the windshield face while falling asleep.
	game.v4.windshield_face()
	game.turn_seat()
	game.camera.position = Vector3(0.1,1.6,2.84)
	game.camera.rotation_degrees = Vector3(-14,180,-5)
	assert(await wait_sting())
	await create_timer(0.1).timeout
	await shot("j03_forrude")
	print("SCARES_OK")
	quit(0)
