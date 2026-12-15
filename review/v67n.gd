extends SceneTree
# v67 review: nights you can see. Night one is rain; eyes at the rear window
# turn your head to them.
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
	if not g.night: g.toggle_night()
	g.nightfx.play("regn")
	await shot("n_rain_a",1.2)
	await shot("n_rain_b",1.5)
	g.nightfx.clear()
	await create_timer(1.0).timeout
	g.nightfx.play("ugle")
	await shot("n_eyes",1.7)
	g.nightfx.clear()
	await create_timer(1.0).timeout
	g.nightfx.play("vandrere")
	await shot("n_walkers",1.6)
	g.nightfx.clear()
	await create_timer(1.0).timeout
	g.nightfx.play("f_rustle")
	await shot("n_rustle",1.3)
	print("V67N_DONE")
	quit()
