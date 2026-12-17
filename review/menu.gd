extends SceneTree
# Still Here v40 review: the Esc menu in the camper and in the house.
var game
var out := ""

func _initialize() -> void:
	out = OS.get_environment("STILL_HERE_REVIEW_DIR")
	if out.is_empty(): out = ProjectSettings.globalize_path("user://review-menu")
	DirAccess.make_dir_recursive_absolute(out)
	create_timer(60.0).timeout.connect(func(): quit(1))
	call_deferred("run")

func shot(label: String) -> void:
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join(label + ".png"))

func esc() -> void:
	var e := InputEventKey.new()
	e.keycode = KEY_ESCAPE
	e.pressed = true
	Input.parse_input_event(e)
	await process_frame
	await process_frame
	var r := InputEventKey.new()
	r.keycode = KEY_ESCAPE
	r.pressed = false
	Input.parse_input_event(r)
	await process_frame

func run() -> void:
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	await create_timer(0.6).timeout
	var m = game.pause_menu
	await esc()
	assert(m.is_open and paused)
	await shot("m01_menu_camper")
	m.show_page("settings")
	await create_timer(0.2).timeout
	await shot("m02_settings")
	m.show_page("controls")
	await create_timer(0.2).timeout
	await shot("m03_controls")
	m.show_page("main")
	await esc()
	assert(not m.is_open and not paused)
	# In the house: the timer must stop while the menu is open.
	game.start_intro(true)
	await create_timer(0.5).timeout
	await esc()
	# Codex' prologue: Esc first skips the TV bulletin, then opens the menu.
	for i in 6:
		if m.is_open: break
		await create_timer(1.0).timeout
		await esc()
	assert(m.is_open)
	var c: float = game.house.clock
	await create_timer(1.0).timeout
	assert(is_equal_approx(c,game.house.clock))
	await shot("m04_menu_hus")
	await esc()
	assert(not m.is_open)
	print("MENU_OK")
	quit(0)
