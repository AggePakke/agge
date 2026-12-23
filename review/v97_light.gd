extends SceneTree
# v0.97: the same room through a day, and in every kind of weather.
# SET=day|weather|night|front
var g
var dir := OS.get_environment("STILL_HERE_REVIEW_DIR")
var n := 0

func shot(what: String) -> void:
	await create_timer(0.5).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%02d_%s.png" % [dir,n,what])
	n += 1

func _initialize() -> void:
	root.size = Vector2i(1280,720)
	g = load("res://main.tscn").instantiate()
	root.add_child(g)
	await create_timer(1.0).timeout
	var s = g.survival
	var which := OS.get_environment("SET")
	if g.looking_forward != (which == "front"): g.turn_seat()
	await create_timer(1.2).timeout
	g.has_cat = true
	g.has_dog = true
	g.food = 6
	g.water = 14
	g.day = 5
	for i in s.ROSTER.size():
		if str(s.ROSTER[i].id) == "pearl": s.passenger = s.person(i)
	s.passenger["trust"] = 55
	s.keep.letters = 1
	s.keep.repairs = 3
	s.set_seat()
	s.gear.sync()
	g.update_status()
	s.seasons.weather = "clear"
	match which:
		"weather":
			for w in ["clear","wind","fog","drizzle","storm"]:
				s.seasons.weather = w
				g.energy = 4
				g.stage.rain_mesh.emitting = w in ["drizzle","storm"]
				g.update_status()
				await shot(w)
			g.stage.rain_mesh.emitting = false
			s.seasons.weather = "clear"
			s.seasons.winter = true
			await shot("winter")
		"night":
			g.toggle_night()
			await shot("night")
			g.stage.lantern_light.visible = true
			await shot("lantern")
		_:
			for e in [6,5,4,3,2,1,0]:
				g.energy = e
				g.update_status()
				await shot("sun%d" % e)
	print("LIGHT_OK")
	quit()
