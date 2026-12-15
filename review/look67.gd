extends SceneTree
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
	g.survival.no_cues = true
	await shot("a_cabin",0.5)
	g.turn_seat()
	await shot("b_driver",1.2)
	g.open_stop()
	await shot("c_stop",1.0)
	g.close_detail(true)
	g.open_right_shelf()
	await shot("d_rshelf",1.0)
	g.close_detail(true)
	var o = g.outdoor
	o.threat_limit = 999.0
	for k in ["lake","mountains","house","woods"]:
		o.force_kind = k
		o.enter(true)
		await create_timer(1.0).timeout
		await shot("e_" + k,0.4)
		o.on_close()
		await create_timer(0.8).timeout
	quit()
