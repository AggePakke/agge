extends SceneTree
# v0.99: the man on the road must be seen from the driver's seat (needs a screen).
# KIND=camp, STEP=0 walking, 4 waiting, 3 only his pack.
var g
var pics := OS.get_environment("STILL_HERE_REVIEW_DIR")
func _initialize() -> void:
	root.size = Vector2i(1280,720)
	g = load("res://main.tscn").instantiate()
	root.add_child(g)
	await create_timer(1.0).timeout
	var s = g.survival
	s.story.phone_day = 99
	g.day = 24
	s.no_cues = false
	s.seasons.weather = "clear"
	var kinds: Array = Array(OS.get_environment("KIND").split(",")) if OS.has_environment("KIND") else ["house","lake","woods"]
	for kind in kinds:
		s.place.stop = -1
		g.outdoor.force_kind = kind
		s.place.ensure()
		g.v4.highway.snapshot = ""
		g.v4.highway.park(g,kind)
		if not g.looking_forward: g.turn_seat()
		await create_timer(1.6).timeout
		s.walker.choose()
		s.morning_active = true
		g.event_active = true
		match int(OS.get_environment("STEP")):
			0: s.walker.walking()
			3: s.walker.pack()
			4: s.walker.alive()
		if s.sight == null: print("FAIL nobody there: ",kind)
		for i in 5:
			await create_timer(1.1).timeout
			root.get_texture().get_image().save_png("%s/%s_%d.png" % [pics,kind,i])
		s.hide_card()
		s.morning_active = false
		g.event_active = false
	print("WALKER_OK")
	quit()
