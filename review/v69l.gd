extends SceneTree
# v69b: the late, frozen road has its own nights. Every choice runs.
var out := ""
func _initialize() -> void:
	out = OS.get_environment("STILL_HERE_REVIEW_DIR")
	if out.is_empty(): out = "/tmp/v69l"
	DirAccess.make_dir_recursive_absolute(out)
	create_timer(120.0).timeout.connect(func(): quit(1))
	call_deferred("run")

func run() -> void:
	var g = load("res://main.tscn").instantiate()
	root.add_child(g)
	await create_timer(0.8).timeout
	g.apply_intro({"Dog":true,"Lantern":true,"Flashlight":true,"Hatchet":true})
	var s = g.survival
	s.no_cues = true
	var w := {}
	g.day = 10
	s.seasons.winter = false
	s.late.add_weights(w)
	assert(w.is_empty(), "not early")
	s.seasons.winter = true
	s.seasons.winter_day = 20
	g.day = 26
	s.late.add_weights(w)
	assert(w.has("l_herd"), "late nights")
	for id in ["l_ice","l_herd","l_drift"]:
		for rep in 2:
			g.health = 100
			g.night_resolved = -1
			g.event_active = false
			g.animation_busy = false
			s.tonight = id
			g.start_event()
			await create_timer(0.4).timeout
			if rep == 0:
				await process_frame
				await RenderingServer.frame_post_draw
				root.get_texture().get_image().save_png(out.path_join("l_%s.png" % id))
			var labels := []
			for c in s.live_choices.duplicate():
				labels.append(c.label)
				var r = await c.win.call()
				assert(r == null or str(r) != "")
				if c.has("lose"): await c.lose.call()
			print("EV ",id," ",labels)
			assert(labels.size() >= 1)
			s.hide_card()
			g.complete_night()
			s.morning_active = false
			g.event_active = false
			await create_timer(3.0).timeout
			g.close_detail(true)
	print("V69L_OK")
	quit(0)
