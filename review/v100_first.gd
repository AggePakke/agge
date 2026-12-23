extends SceneTree
# v0.100: the first day of a new player, piece by piece: the page, the list,
# the camp, the sky, and the first night with every sound and look on, with
# only the mug (the night nothing could be clicked). PART=day or PART=night.
var g
var n := 0
var bad := 0
var pics := OS.get_environment("STILL_HERE_REVIEW_DIR")
func shot(name: String, wait := 0.4) -> void:
	await create_timer(wait).timeout
	await RenderingServer.frame_post_draw
	n += 1
	root.get_texture().get_image().save_png("%s/%02d_%s.png" % [pics,n,name])
func fail(t: String) -> void:
	bad += 1
	print("FAIL ",t)
func _initialize() -> void:
	for k in [["STILL_HERE_PHONE","1"],["STILL_HERE_PACE","1"],["STILL_HERE_GUIDE","1"],["STILL_HERE_GUIDE_FRESH","1"]]: OS.set_environment(k[0],k[1])
	g = load("res://main.tscn").instantiate()
	root.add_child(g)
	await create_timer(0.8).timeout
	var s = g.survival
	g.apply_intro({"Enamel mug":true,"Pocketknife":true,"Cat":true})
	g.day = 1
	g.energy = 6
	s.sticks = 0
	s.wood = 0
	if g.looking_forward: g.turn_seat()
	await create_timer(1.0).timeout
	if OS.get_environment("PART") != "night":
		g.first.page()
		await shot("page",1.0)
		for c in g.get_children(): if c.get_script() == load("res://letter.gd"): c.away()
		await create_timer(0.6).timeout
		g.open_stop()
		await shot("stop",0.6)
		g.clear_choices()
		for k in g.guide.cards: g.guide.seen[k] = true
		g.guide.dismiss()
		await shot("list",1.2)
		g.outdoor.force_kind = "lake"
		g.outdoor.enter()
		await shot("camp",2.4)
		for a in g.outdoor.branch_areas:
			if a.visible:
				g.activate(a)
				break
		await shot("branches",0.6)
		g.close_detail(true)
		g.open_hatch_view()
		await shot("sky",1.2)
		g.close_detail(true)
		s.sticks = 2
		await shot("list_done",1.0)
		g.open_storage()
		await shot("shelves",1.2)
		g.close_detail(true)
	else:
		s.no_cues = false
		s.evening.enabled = false
		s.tonight = "regn"
		s.night_history.clear()
		g.start_event()
		var until := Time.get_ticks_msec()+60000
		while not s.card.visible and Time.get_ticks_msec() < until: await process_frame
		await shot("card",0.5)
		await shot("later",6.0)
		if s.prepared.is_empty(): fail("nothing prepared")
		if g.tags.made.is_empty(): fail("no tag")
		var area = s.prepared.keys()[0]
		g.tags.made[area].pressed.emit()
		await shot("used",1.4)
		await shot("result",4.0)
		if s.night_phase == "choose": fail("the click did nothing")
	print("FIRST_OK" if bad == 0 else "FIRST_BAD")
	quit()
