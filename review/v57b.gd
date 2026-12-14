extends SceneTree
# v57 review: morning chips, hover tips, weather lines, end summary.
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
	s.no_cues = true
	g.day = 6
	s.diary.append({"day":5,"title":"Rain","text":"x","delta":{"food":-2,"water":3,"health":-6,"mood":4},"lost":["Flashlight"],"found":[]})
	var lines := []
	for i in 30: s.seasons.roll_weather(lines)
	print("WEATHER ", lines.slice(0,5))
	var horde_lines := []
	s.horde.active = true
	for d in [3,2,1,0]:
		s.horde.dist = d + 1
		s.horde.morning(horde_lines)
	print("HORDE ", horde_lines)
	g.message.text = "Fog this morning, thick enough to lose the hood in. Things out there won't see you either."
	g.ui.morning_chips()
	for a in g.interactables:
		if is_instance_valid(a) and str(a.get_meta("label","")) == "Fridge":
			print("TIP ", g.hover_text(a))
	await shot("b01_morgen_chips",0.8)
	g.set_process(false)
	for a in g.interactables:
		if is_instance_valid(a) and str(a.get_meta("label","")) == "Fridge": g.hover_label.text = g.hover_text(a)
	await shot("b02_tooltip",0.3)
	g.set_process(true)
	s.run_stats = {"met":5,"rode":["Asha","Tess"],"lost":0,"bad_nights":9,"quiet_nights":7}
	s.end_run("The cold got you in the end.")
	await shot("b03_slut",3.5)
	print("V57B_OK")
	quit()
