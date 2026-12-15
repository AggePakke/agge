extends SceneTree
# v69q: accessibility settings. Flashes off stops the screen flashes; larger
# text grows the card body, the message line and the buttons.
func _initialize() -> void:
	create_timer(60.0).timeout.connect(func(): quit(1))
	call_deferred("run")

func run() -> void:
	var g = load("res://main.tscn").instantiate()
	root.add_child(g)
	await create_timer(0.8).timeout
	var pm = g.pause_menu
	var keep_f: bool = pm.flashes
	var keep_t: bool = pm.big_text
	pm.flashes = false
	var before: int = g.get_child_count()
	g.anims.screen_flash(Color.WHITE,0.5,0.2)
	assert(g.get_child_count() == before, "no flash layer")
	pm.flashes = true
	g.anims.screen_flash(Color.WHITE,0.5,0.2)
	assert(g.get_child_count() == before + 1, "flash layer")
	pm.big_text = true
	pm.apply_text()
	assert(g.survival.card_body.get_theme_font_size("font_size") == 26)
	assert(g.ui.base_theme.default_font_size == 21)
	pm.big_text = false
	pm.apply_text()
	assert(g.survival.card_body.get_theme_font_size("font_size") == 22)
	var out := OS.get_environment("STILL_HERE_REVIEW_DIR")
	if out.is_empty(): out = "/tmp/v69q"
	DirAccess.make_dir_recursive_absolute(out)
	pm.open_settings()
	await create_timer(0.3).timeout
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join("q_settings.png"))
	pm.close()
	pm.flashes = keep_f
	pm.big_text = keep_t
	print("V69Q_OK")
	quit(0)
