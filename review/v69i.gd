extends SceneTree
# v69 (I): settings, controls with changeable keys, credits, the demo end.
var out := ""
func _initialize() -> void:
	out = OS.get_environment("STILL_HERE_REVIEW_DIR")
	if out.is_empty(): out = "/tmp/v69i"
	DirAccess.make_dir_recursive_absolute(out)
	create_timer(60.0).timeout.connect(func(): quit(1))
	call_deferred("run")

func shot(name: String) -> void:
	await create_timer(0.4).timeout
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join(name))

func run() -> void:
	var keys = preload("res://keys.gd")
	keys.reset()
	var g = load("res://main.tscn").instantiate()
	root.add_child(g)
	await create_timer(0.6).timeout
	var pm = g.pause_menu
	pm.open()
	pm.show_page("settings")
	await shot("i01_settings.png")
	pm.show_page("controls")
	# Change the kitchen key to G; the key that had G (none) is untouched.
	pm.waiting_action = "kitchen"
	var ev := InputEventKey.new()
	ev.keycode = KEY_G
	ev.pressed = true
	pm._input(ev)
	assert(keys.code("kitchen") == KEY_G and pm.key_buttons["kitchen"].text == "G")
	# Swapping: give "use" the key L, and the flashlight gets E.
	keys.set_key("use",KEY_L)
	assert(keys.code("light") == KEY_E)
	pm.refresh_keys()
	await shot("i02_controls.png")
	keys.load_keys()
	assert(keys.code("kitchen") == KEY_G, "keys are saved")
	keys.reset()
	pm.show_page("credits")
	await shot("i03_credits.png")
	pm.close()
	# The demo ends after the first week.
	g.survival.demo_end()
	await create_timer(2.0).timeout
	await shot("i04_demo_end.png")
	assert(g.survival.game_over)
	print("V69I_OK")
	quit(0)
