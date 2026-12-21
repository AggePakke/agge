extends SceneTree
# v66 review: Codex' HUD icons, medicine/bandages/medkit each for its own
# thing, tracks at the camp after a bad night, the first night is rain.
var g
var ok := true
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
	# Medicine only for sickness.
	s.medicine = 2
	s.wound = 2
	s.sick = 0
	s.medicine_menu()
	var take: Button = null
	for b in g.choices.get_children():
		if b is Button and b.text.begins_with("Take"): take = b
	print("MED with wound only disabled=", take.disabled)
	if take == null or not take.disabled: ok = false
	s.sick = 2
	s.medicine_menu()
	for b in g.choices.get_children():
		if b is Button and b.text.begins_with("Take"): take = b
	take.pressed.emit()
	print("MED sick after=", s.sick, " wound=", s.wound)
	if s.sick != 0 or s.wound == 0: ok = false
	# Medkit both.
	s.give("medkit",1)
	s.sick = 2
	s.medkit_menu()
	for b in g.choices.get_children():
		if b is Button and b.text.begins_with("Open"): b.pressed.emit()
	print("MEDKIT after sick=", s.sick, " wound=", s.wound, " kits=", s.medkits)
	if s.sick != 0 or s.wound != 0 or s.medkits != 0: ok = false
	g.clear_choices()
	# Shelf with bandages, medicine, medkit.
	s.give("medkit",1)
	g.bandages = 2
	g.stage.sync_stock()
	g.open_storage()
	await shot("m01_shelf",1.0)
	g.close_detail(true)
	# HUD.
	g.health = 45
	s.satiety = 30
	s.hydration = 70
	s.warmth = 20
	g.update_status()
	await shot("m02_hud",0.5)
	# Tracks at the camp after walkers.
	s.trace = {"day":g.day,"kind":"feet"}
	var o = g.outdoor
	o.force_kind = "lake"
	o.threat_limit = 999.0
	o.enter(true)
	await create_timer(1.0).timeout
	print("TRACES ", o.trace_root != null and o.trace_root.get_child_count())
	if o.trace_root == null: ok = false
	g.camera.rotation_degrees = Vector3(-38,180,0)
	await shot("m03_tracks_feet",0.4)
	o.on_close()
	await create_timer(0.8).timeout
	s.trace = {"day":g.day,"kind":"paws"}
	o.enter(true)
	await create_timer(1.0).timeout
	g.camera.rotation_degrees = Vector3(-38,180,0)
	await shot("m04_tracks_paws",0.4)
	print("V66_OK" if ok else "V66_FAIL")
	quit()
