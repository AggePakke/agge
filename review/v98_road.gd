extends SceneTree
# v0.98: one drive, looked at every STEP seconds (needs a screen). The road must
# be the same road all the way, and no camp may appear or vanish in sight.
# SALT=run, STOP=stop number, FROM/TO=kind, SIDE=1 also the other windows.
var g
var pics := OS.get_environment("STILL_HERE_REVIEW_DIR")
func num(name: String, other: float) -> float:
	return float(OS.get_environment(name)) if OS.has_environment(name) else other
func _initialize() -> void:
	root.size = Vector2i(1280,720)
	g = load("res://main.tscn").instantiate()
	root.add_child(g)
	await create_timer(1.0).timeout
	var s = g.survival
	s.story.phone_day = 99
	s.run_salt = int(num("SALT",4711))
	g.stop_number = int(num("STOP",3))
	g.day = 6
	s.seasons.weather = OS.get_environment("SKY") if OS.has_environment("SKY") else "clear"
	var from := OS.get_environment("FROM") if OS.has_environment("FROM") else "lake"
	s.next_kind = OS.get_environment("GOAL") if OS.has_environment("GOAL") else "woods"
	s.place.stop = -1
	s.place.kind = from
	g.outdoor.force_kind = from
	s.place.ensure()
	g.outdoor.force_kind = ""
	var road = g.v4.highway
	road.snapshot = ""
	road.park(g,from)
	if not g.looking_forward: g.turn_seat()
	await create_timer(1.2).timeout
	g.message.text = ""
	g.animation_busy = true
	g.v4.driving = true
	g.v4.block_kind = "test"
	g.v4.holding = true
	road.start(g,28.0,OS.has_environment("OPENING"))
	g.camera.position = Vector3(0.1,1.72,2.72)
	print("ROAD kinds ",road.kinds," slot ",road.slot)
	print("ROAD from ",road.from_camp," cruise ",road.cruise()," type ",road.surfaces.x," block at d ",road.road_d(12.8))
	var step := num("STEP",1.0)
	var t := num("T0",0.0)
	var last := -999.0
	while t <= num("T1",28.0):
		g.v4.drive_clock = t
		road.tick(t)
		if road.travelled < last-2.0 and t > 6.0: print("BAD back ",t," ",last," ",road.travelled)
		last = road.travelled
		if OS.has_environment("SAY"):
			var seen := 0
			for q in road.grove.sprites: if q.is_visible_in_tree() and q.get_parent()==road.land: seen += 1
			print("ROADT %.2f at %.1f trees %d swapped %s eye %s" % [t,road.travelled,seen,road.swapped,road.eye.global_position-g.outdoor.ORIGIN])
		for k in 3: await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s/r_%05.1f.png" % [pics,t])
		if OS.has_environment("SIDE"):
			road.window.get_texture().get_image().save_png("%s/w_%05.1f.png" % [pics,t])
			road.side_view.get_texture().get_image().save_png("%s/s_%05.1f.png" % [pics,t])
			road.rear_view.get_texture().get_image().save_png("%s/b_%05.1f.png" % [pics,t])
		t += step
	road.stop()
	g.v4.driving = false
	road.park(g,road.kinds[road.slot])
	print("ROAD_OK")
	quit()
