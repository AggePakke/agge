extends SceneTree
# v65 review: nights as in Don't Sleep with the Fishes. It happens, no text
# says what or what you could do: YOU ARE PREPARED (click the thing) or YOU
# ARE NOT PREPARED, and you go back to sleep. Using an item is animated.
var g
var ok := true
func shot(name: String, wait: float = 0.6) -> void:
	await create_timer(wait).timeout
	await RenderingServer.frame_post_draw
	g.get_viewport().get_texture().get_image().save_png(OS.get_environment("STILL_HERE_REVIEW_DIR") + "/" + name + ".png")

func visible_buttons(s) -> int:
	var n := 0
	for c in s.card_choices.get_children():
		if c is Button and c.visible: n += 1
	return n

func night(id: String) -> void:
	var s = g.survival
	s.hide_card()
	s.continue_night()
	g.night_resolved = -1
	g.event_active = false
	g.animation_busy = false
	s.tonight = id
	s.noise = 0
	g.stop_number += 1
	g.start_event()
	await create_timer(0.4).timeout
	print("NIGHT ", id, " body='", s.card_body.text, "' prepared=", s.prepared.size(), " title=", s.prepared_title.text if s.prepared_title.visible else "-", " buttons=", visible_buttons(s), " pill=", s.sleep_pill.text if s.sleep_pill.visible else "-")
	var labels := []
	for a in s.prepared: labels.append(str(a.get_meta("label","")) + ":" + str(a.get_meta("prepared_label","")))
	print("   ", labels)
	if s.card_body.text != "" or visible_buttons(s) != 0 or not s.sleep_pill.visible: ok = false

func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(OS.get_environment("STILL_HERE_REVIEW_DIR"))
	g = load("res://main.tscn").instantiate()
	root.add_child(g)
	await create_timer(0.8).timeout
	var s = g.survival
	s.no_cues = true
	g.day = 6
	g.food = 3
	# 1. A wolf, and food in the fridge: prepared.
	await night("ulv")
	if not s.prepared_title.text.begins_with("YOU ARE PREPARED"): ok = false
	await shot("n01_wolf_prepared",1.2)
	var fridge: Node3D = s.gear.area_for("Fridge")
	if s.prepared.has(fridge):
		s.pick_prepared(fridge)
		await shot("n02_food_out_the_door",0.45)
		await create_timer(1.5).timeout
		print("RESULT '", s.card_body.text, "'  full='", s.night_choice.get("text",""), "'")
		await shot("n03_result",0.1)
	# 2. Walkers, nothing to hand: not prepared, go back to sleep.
	g.food = 0
	for w in ["Crowbar","Hatchet","Pocketknife","Flare","Whistle","Hand saw","Disposable camera"]:
		var a: Node3D = s.gear.area_for(w)
		if a != null: a.visible = false
	await night("vandrere")
	if s.prepared.size() > 0 and s.prepared_title.text == "YOU ARE NOT PREPARED": ok = false
	await shot("n04_walkers",1.6)
	s.sleep_pill.pressed.emit()
	await shot("n05_walkers_result",0.25)
	await create_timer(1.0).timeout
	print("RESULT '", s.card_body.text, "'")
	print("DIARY ", s.diary_voice(s.words(str(s.night_choice.get("text","")))))
	# 3. Seen and heard.
	for id in ["kulde","ugle","laek","taage","lys"]:
		await night(id)
		await shot("n06_" + id,1.4)
	# 4. A flare, used: it comes up and burns red.
	var flare: Node3D = s.gear.area_for("Flare")
	if flare != null:
		flare.visible = true
		s.gear.uses["Flare"] = 2
		await night("under")
		print("FLARE prepared ", s.prepared.has(flare))
		if s.prepared.has(flare):
			s.pick_prepared(flare)
			await shot("n07_flare_up",0.42)
			await shot("n08_flare_burns",0.35)
			await create_timer(4.0).timeout
			print("RESULT '", s.card_body.text, "'")
	# 5. A calm night: no PREPARED line at all.
	await night("fred")
	await shot("n09_calm",0.5)
	print("V65_OK" if ok else "V65_FAIL")
	quit()
