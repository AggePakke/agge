extends SceneTree
# v0.93: the same stop through every pane: windshield, peephole, rear window
# and the open door. STOP=first stop number, KINDS=lake,woods,... picks places.
var g
var n := 0
var pics := OS.get_environment("STILL_HERE_REVIEW_DIR")
func shot(name: String, wait := 0.5) -> void:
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
	if kinds.is_empty(): kinds = ["lake","woods","house","mountains"]
	var stop := maxi(1,int(OS.get_environment("STOP")))
	for k in ["water","homes","daylight","look","turn","needs","end_day","prepared","door","drive","light","outside","day2","day3"]: g.guide.seen[k] = true
	for i in kinds.size():
		g.close_detail(true)
		g.stop_number = stop+i
		g.day = 5+i
		s.place.stop = -1
		g.outdoor.force_kind = kinds[i]
		s.place.kind = kinds[i]
		s.place.ensure()
		var road = g.v4.highway
		road.snapshot = ""
		road.park(g,kinds[i])
		if not g.looking_forward: g.turn_seat()
		await shot(kinds[i]+"_windshield",1.4)
		g.turn_seat()
		await create_timer(1.0).timeout
		s.visitor = s.new_visitor()
		g.open_peephole()
		await shot(kinds[i]+"_peephole",0.9)
		g.close_detail(true)
		s.visitor = {}
		g.open_rear_window()
		await shot(kinds[i]+"_rear",0.9)
		g.close_detail(true)
		s.visitor = {}
		g.outdoor.enter()
		print(kinds[i]," ",g.outdoor.outlook.far_now," ",g.outdoor.outlook.behind_now)
		await shot(kinds[i]+"_camp",1.0)
		g.close_detail(true)
		await create_timer(0.3).timeout
	print("VIEWS_OK")
	quit()
