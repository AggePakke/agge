extends SceneTree
# v0.100: the pale woman in the farmhouse window: seen from the camp, then gone.
var g
func shot(n: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OS.get_environment("STILL_HERE_REVIEW_DIR")+"/"+n+".png")
func _initialize() -> void:
	g = load("res://main.tscn").instantiate()
	root.add_child(g)
	await create_timer(0.8).timeout
	g.survival.story.phone_day = 99
	for k in ["water","homes","daylight","look","turn","needs","end_day","prepared","door","drive","light","outside","day2","day3"]: g.guide.seen[k] = true
	g.stop_number = 3
	g.day = 6
	g.energy = 2
	g.survival.place.stop = -1
	g.outdoor.force_kind = "house"
	g.survival.place.ensure()
	g.outdoor.enter()
	await create_timer(3.0).timeout
	var w = g.outdoor.dusk_woods
	w.window_time = 2.7
	var t := 0
	while w.window_time > 1.2 and t < 600:
		t += 1
		await process_frame
	var ok: bool = w.visitor.visible
	var at: Vector3 = w.visitor.global_position
	print("WINDOW visible ",ok," in tree ",w.visitor.is_visible_in_tree()," at ",at," on screen ",g.camera.unproject_position(at)*2.0," layers ",w.visitor.layers," cull ",g.camera.cull_mask)
	await shot("window")
	while w.window_time > 0.0 and t < 1200:
		t += 1
		await process_frame
	ok = ok and not w.visitor.visible
	print("WINDOW_OK" if ok else "WINDOW_BAD")
	quit()
