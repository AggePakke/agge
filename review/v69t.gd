extends SceneTree
# v69t: the title scene (house and camper at dusk, menu on the left).
func _initialize() -> void:
	create_timer(60.0).timeout.connect(func(): quit(1))
	call_deferred("run")
func run() -> void:
	var g = load("res://main.tscn").instantiate()
	root.add_child(g)
	await create_timer(0.8).timeout
	var before: Vector3 = g.camera.global_position
	var ts = preload("res://title_screen.gd").new()
	ts.setup(g)
	await create_timer(1.0).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("/tmp/v69t_title.png")
	assert(ts.scene != null and not g.ui.hud.visible)
	ts.close()
	await create_timer(0.3).timeout
	assert(g.camera.global_position.distance_to(before) < 0.01 and g.ui.hud.visible)
	print("V69T_OK")
	quit(0)
