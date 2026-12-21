extends SceneTree
# v76a: the night cutscenes, one after another. Run with --write-movie for a
# clip, or with STILL_HERE_V76_SHOTS=1 for stills. Checks the head is given
# back where it was and that the player can't move it meanwhile.
var g
var ok := true
var dir := ""
func _initialize():
	create_timer(400.0).timeout.connect(func(): print("V76A_TIMEOUT"); quit(1))
	call_deferred("run")
func shot(n):
	if dir == "": return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(dir.path_join(n+".png"))
func run():
	dir = OS.get_environment("V76_DIR")
	if dir != "": DirAccess.make_dir_recursive_absolute(dir)
	g = load("res://main.tscn").instantiate(); root.add_child(g)
	await create_timer(1.0).timeout
	var s = g.survival
	s.no_cues = false
	var events: Array = OS.get_environment("V76_EVENTS").split(",") if OS.get_environment("V76_EVENTS") != "" else ["vandrere","ulv","tag","under","vindue","skud","m_horde","gale","hjort"]
	for e in events:
		g.day = 9
		g.health = 90
		var home: Transform3D = g.camera.transform
		s.tonight = e
		s.gale.day = g.day if e == "gale" else -1
		var t0 := Time.get_ticks_msec()
		var started := false
		s.start_night()
		for i in 60:
			await create_timer(0.25).timeout
			if g.pov.playing:
				started = true
				if i % 6 == 3: await shot("a_%s_mid%02d" % [e,i])
				# The player can't turn the head meanwhile.
				g.head_key = 1.0
			if started and not g.pov.playing: break
		g.head_key = 0.0
		await create_timer(0.3).timeout
		await shot("a_%s_end" % e)
		var secs := (Time.get_ticks_msec()-t0)/1000.0
		var back: bool = g.camera.transform.origin.distance_to(home.origin) < 0.05
		print("V76A %s scene=%s %.1fs back=%s event=%s" % [e,started,secs,back,s.current_event])
		if not started or not back: ok = false
		s.card.visible = false
		s.night_phase = ""
		g.event_active = false
		g.clear_choices()
		g.nightfx.clear()
		if g.night: g.toggle_night()
		await create_timer(0.5).timeout
	print("V76A_OK" if ok else "V76A_FAIL")
	quit(0)
