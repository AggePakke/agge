extends SceneTree
# v64 review: resources and items are clicked where they live, no picture over
# the text, faint green on usable things, walking to places at the camp.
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
	var ok := true
	s.matches = 2
	g.event_active = true
	s.ev.wolf(false)
	var fridge: Node3D = s.gear.area_for("Fridge")
	print("FRIDGE prepared ", s.prepared.has(fridge), " label ", fridge.get_meta("prepared_label","") if fridge != null else "none")
	if fridge == null or not s.prepared.has(fridge): ok = false
	for c in s.card_choices.get_children():
		if c is Button and c.visible: print("BUTTON ", c.text)
	print("PIC ", s.card_pic.visible)
	if s.card_pic.visible: ok = false
	g.interaction_visuals.hover(fridge)
	await shot("p01_wolf_fridge_hover",0.6)
	g.interaction_visuals.hover(null)
	s.hide_card()
	s.clear_prepared()
	g.event_active = false
	# Walk at the camp.
	var o = g.outdoor
	o.force_kind = "lake"
	o.threat_limit = 999.0
	o.enter(true)
	await create_timer(1.0).timeout
	o.click(o.spots.filter(func(a): return a.get_meta("label") == "Lake shore")[0])
	await create_timer(1.5).timeout
	print("STATION ", o.station)
	if o.station != "Lake shore": ok = false
	await shot("p02_walked_to_shore",0.3)
	print("V64_OK" if ok else "V64_FAIL")
	quit()
