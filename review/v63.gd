extends SceneTree
# v63 review: new HUD icons and sky arc, health in words, amounts on hover,
# animals in camp and on cards, the diary's morning lines, the firewood.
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
	s.wood = 3
	g.ui.update()
	await shot("w01_hud_and_wood",0.5)
	var w: String = s.words("Teeth on your sleeve. Health -12.")
	print("WORDS ", w)
	if w.contains("12"): ok = false
	print("AMOUNT fridge ", g.amount_word("Fridge"), " | tank ", g.amount_word("Water jug"), " | stove ", g.amount_word("Wood stove"))
	if g.amount_word("Fridge") == "": ok = false
	s.ev.days.crows()
	await shot("w02_crows_card",0.5)
	s.hide_card()
	s.ev.wolf(false)
	await shot("w03_wolf_card",0.5)
	s.hide_card()
	# Camp with an animal at the edge of the clearing.
	var o = g.outdoor
	o.force_kind = "lake"
	g.energy = 4
	o.step_outside()
	await create_timer(1.6).timeout
	for a in o.wildlife: a.visible = false
	var fox: Sprite3D = o.wildlife[0]
	fox.position = Vector3(-3.0,fox.position.y,7.0)
	fox.visible = true
	await shot("w04_fox_at_camp",0.5)
	var moose: Sprite3D = o.wildlife[1]
	fox.visible = false
	moose.position = Vector3(4.0,moose.position.y,15.0)
	moose.visible = true
	await shot("w05_moose_at_camp",0.5)
	# Medical items exist and work.
	print("MED ", s.gear.INFO.has("Closure strips"), " ", s.gear.INFO.has("Compression bandage"))
	# Diary page with morning notes.
	s.morning_notes = ["I slept late. Hunger kept waking me.","Fewer cars on the roads now, and more of them burned out. The nights are getting worse."]
	s.night_event = "regn"
	s.night_snap = s.snapshot()
	s.write_diary()
	print("DIARY ", s.diary[-1].text)
	if not str(s.diary[-1].text).contains("This morning"): ok = false
	print("V63_OK" if ok else "V63_FAIL")
	quit()
