extends SceneTree
# v69b: every passenger has a night of their own; both answers run.
func _initialize() -> void:
	create_timer(90.0).timeout.connect(func(): quit(1))
	call_deferred("run")

func run() -> void:
	var g = load("res://main.tscn").instantiate()
	root.add_child(g)
	await create_timer(0.8).timeout
	var s = g.survival
	s.no_cues = true
	for i in s.ROSTER.size():
		var p: Dictionary = s.person(i)
		p.bitten = false
		p.trust = 50
		p.aboard = 3
		s.passenger = p
		var w := {}
		s.people.add_weights(w)
		assert(w.has("p_own"), "own night for " + str(p.id))
		s.people.own()
		assert(s.live_choices.size() == 2)
		if i < 2:
			var out := OS.get_environment("STILL_HERE_REVIEW_DIR")
			if out.is_empty(): out = "/tmp/v69o"
			DirAccess.make_dir_recursive_absolute(out)
			await create_timer(0.3).timeout
			await process_frame
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png(out.path_join("o_%s.png" % p.id))
		var a = await s.live_choices[0].win.call()
		var b = await s.live_choices[1].win.call()
		assert(str(a) != "" and str(b) != "")
		s.hide_card()
		w = {}
		s.people.add_weights(w)
		assert(not w.has("p_own"), "only once")
	print("V69O_OK")
	quit(0)
