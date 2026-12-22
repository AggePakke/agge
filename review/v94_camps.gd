extends SceneTree
# v0.94: every kind of camp: the first view, both sides, and every station.
# KINDS=lake,woods,...  WINTER=1  ONLYVIEW=1  WALK=1 films the walk in steps.
var g
var n := 0
var pics := OS.get_environment("STILL_HERE_REVIEW_DIR")
func shot(name: String, wait := 0.3) -> void:
	await create_timer(wait).timeout
	await RenderingServer.frame_post_draw
	n += 1
	root.get_texture().get_image().save_png("%s/%02d_%s.png" % [pics,n,name])
func _initialize() -> void:
	g = load("res://main.tscn").instantiate()
	root.add_child(g)
	await create_timer(0.8).timeout
	var s = g.survival
	s.story.phone_day = 99
	var kinds := OS.get_environment("KINDS").split(",",false)
	if kinds.is_empty(): kinds = g.outdoor.KINDS
	for k in ["water","homes","daylight","look","turn","needs","end_day","prepared","door","drive","light","outside","day2","day3"]: g.guide.seen[k] = true
	if OS.get_environment("WINTER") == "1":
		s.seasons.winter = true
		s.seasons.winter_day = 1
	for i in kinds.size():
		g.close_detail(true)
		g.stop_number = 3+i
		g.day = 5+i
		s.place.stop = -1
		g.outdoor.force_kind = kinds[i]
		s.place.ensure()
		g.v4.highway.snapshot = ""
		var t0 := Time.get_ticks_msec()
		g.outdoor.enter()
		print(kinds[i]," built in ",Time.get_ticks_msec()-t0," ms")
		if i == 0: await shot("step_out",0.5)
		await shot(kinds[i]+"_camp",2.2)
		if OS.get_environment("ONLYVIEW") == "1": continue
		g.head_key = -1.0
		await shot(kinds[i]+"_right",1.6)
		g.head_key = 1.0
		await shot(kinds[i]+"_left",2.0)
		g.head_key = 0.0
		var labels := []
		for a in g.outdoor.spots:
			var l := str(a.get_meta("label"))
			if a.visible and g.outdoor.STATIONS.has(l) and not l in labels: labels.append(l)
		for l in labels:
			g.outdoor.walk_to(l)
			if OS.get_environment("WALK") == "1":
				while g.outdoor.walking: await shot(kinds[i]+"_walk",0.35)
			else:
				while g.outdoor.walking: await process_frame
			if g.outdoor.station != l: print("FAIL did not get to ",l)
			await shot(kinds[i]+"_"+l.to_lower().replace(" ","_"),0.4)
		g.outdoor.walk_to("camp")
		await create_timer(0.8).timeout
		await shot(kinds[i]+"_home")
		while g.outdoor.walking: await process_frame
	print("CAMPS_OK")
	quit()
