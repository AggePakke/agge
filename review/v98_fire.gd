extends SceneTree
# v0.98: the passenger by the campfire, and the evening card with and without
# high contrast. KINDS=lake,woods
var g
var n := 0
var pics := OS.get_environment("STILL_HERE_REVIEW_DIR")
func shot(name: String, wait := 0.4) -> void:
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
	for k in ["water","homes","daylight","look","turn","needs","end_day","prepared","door","drive","light","outside","day2","day3"]: g.guide.seen[k] = true
	g.day = 7
	var i := 0
	for k in (OS.get_environment("KINDS") if OS.has_environment("KINDS") else "lake,woods,house").split(","):
		s.passenger = s.person([0,3,6,8][i % 4])
		s.passenger.merge({"trust":60},true)
		print(s.passenger.name," ",preload("res://person.gd").key_of(s.passenger))
		g.close_detail(true)
		g.stop_number = 3+i
		s.place.stop = -1
		g.outdoor.force_kind = k
		s.place.ensure()
		g.outdoor.enter()
		g.outdoor.fire_lit = true
		g.outdoor.fire_day = g.day
		g.outdoor.update_fire_visual()
		await shot(k,2.0)
		i += 1
	g.outdoor.on_close()
	g.close_detail(true)
	g.has_dog = true
	g.dog_food = 2
	g.tape = 2
	await create_timer(1.0).timeout
	s.evening.show()
	await shot("evening")
	g.pause_menu.contrast = true
	g.pause_menu.apply_text()
	await shot("evening_contrast")
	s.hide_card()
	s.morning_active = false
	g.event_active = false
	s.passenger_menu()
	await shot("menu")
	print("FIRE_OK")
	quit()
