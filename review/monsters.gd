extends SceneTree
# v36 review: every monster night, shown in the camper. Set STILL_HERE_REVIEW_DIR.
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
	var m = s.monsters
	s.give("raw_meat",2)
	g.day = 5
	var order := ["m_stag1","m_stag2"] if OS.get_environment("ONLY_STAG") != "" else ["m_deer","m_wolf","m_bear","m_woman","m_woman2","m_stag1","m_stag2","m_stag3","m_pointer","m_horde","m_child","m_freeze"]
	var waits := {"m_deer":3.0,"m_woman":3.0,"m_woman2":3.0,"m_stag2":3.0,"m_stag3":3.0,"m_pointer":3.0,"m_wolf":2.5,"m_bear":3.5,"m_stag1":5.0,"m_horde":4.0}
	var i := 0
	for id in order:
		if id == "m_stag2":
			m.stag_day = g.day - 1
		g.health = 100
		s.mood = 60
		g.night_resolved = -1
		g.event_active = false
		s.tonight = id
		g.start_event()
		await shot("m%02d_%s" % [i,id], waits.get(id,1.2))
		if id in ["m_deer","m_woman"]: await shot("m%02d_%s_after" % [i,id],3.0)
		var labels := []
		for c in s.live_choices: labels.append(c.label + (" [item: %s]" % c.item if c.has("item") else ""))
		print("EVENT ", id, " title=", s.card_title.text, " choices=", labels)
		# Run every outcome once to catch script errors.
		for c in s.live_choices.duplicate():
			if c.get("item","") in ["Flare","Disposable camera"]: continue
			var w = c.win.call()
			print("   win  ", c.label, ": ", w)
			if c.has("lose"):
				print("   lose ", c.label, ": ", c.lose.call())
		s.hide_card()
		g.complete_night()
		await create_timer(5.5).timeout
		i += 1
	# A morning after: claw marks.
	m.bear_marks = true
	s.morning_event()
	await shot("m90_morning_claw_marks",0.8)
	print("MON_OK")
	quit()
