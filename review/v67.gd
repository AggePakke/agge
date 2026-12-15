extends SceneTree
# v67 review: continuity (no water without a vessel, no boiling without the
# pot, the dog needs no food), night one is rain, nights are seen, fewer
# items, places with their own stock instead of the kiosk, new mountains.
var g
var ok := true
func shot(name: String, wait: float = 0.6) -> void:
	await create_timer(wait).timeout
	await RenderingServer.frame_post_draw
	g.get_viewport().get_texture().get_image().save_png(OS.get_environment("STILL_HERE_REVIEW_DIR") + "/" + name + ".png")

func fail(why: String) -> void:
	ok = false
	print("FAIL ", why)

func hide_label(label: String) -> void:
	for a in g.interactables:
		if is_instance_valid(a) and a.get_meta("label","") == label: a.visible = false

func labels() -> Array:
	var out := []
	for c in g.survival.live_choices: out.append(str(c.get("label","")))
	return out

func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(OS.get_environment("STILL_HERE_REVIEW_DIR"))
	g = load("res://main.tscn").instantiate()
	root.add_child(g)
	await create_timer(0.8).timeout
	var s = g.survival
	s.no_cues = true
	# Removed items are gone from the camper.
	for a in g.interactables:
		if is_instance_valid(a) and a.visible and a.get_meta("label","") in preload("res://gear.gd").REMOVED: fail("removed item visible: " + a.get_meta("label",""))
	# No vessel: the stream gives no water to carry.
	for l in ["Bucket","Pot","Water bladder","Canteen","Enamel mug"]: hide_label(l)
	s.bottles_empty = 0
	print("CARRY none=", s.jobs.carry())
	if s.jobs.carry() != 0: fail("carry should be 0")
	s.ev.stream()
	print("STREAM choices ", labels())
	for l in labels():
		if l.begins_with("Fill"): fail("stream offers fill without a vessel")
	s.hide_card()
	# Words, not numbers.
	print("WORDS ", s.words("Clean water. Water +4. Food +1, mood +3."))
	if s.words("Water +4.").contains("4"): fail("number left in text")
	# The dog: no hunger lines.
	g.has_dog = true
	s.evening.show()
	print("EVENING ", g.message.text)
	if g.message.text.containsn("hungry. It might"): fail("dog hunger line")
	s.hide_card()
	g.clear_choices()
	g.event_active = false
	s.morning_active = false
	# Places: a new place has stock; nothing is free on arrival.
	var food_before: int = g.food
	g.stop_number += 1
	s.place.arrive()
	print("PLACE ", s.place.kind, " ", s.place.stock, " :: ", s.place.describe())
	if g.food != food_before: fail("arriving gave food")
	g.open_stop()
	var btns := []
	for b in g.choices.get_children(): if b is Button: btns.append(b.text)
	print("STOP buttons ", btns)
	for t in btns:
		if t.containsn("kiosk") or t.containsn("cabinet"): fail("kiosk button")
	var has_exp := false
	for t in btns: if t.begins_with("Go out yourself · 4"): has_exp = true
	if not has_exp: fail("no 4-daylight expedition")
	g.clear_choices()
	# Windshield for each kind, and the camp with its new backdrop.
	var o = g.outdoor
	o.threat_limit = 999.0
	for k in ["lake","mountains","house","woods"]:
		o.force_kind = k
		g.stop_number += 1
		s.place.arrive()
		g.turn_seat()
		await create_timer(1.0).timeout
		await shot("w_" + k,0.3)
		g.turn_seat()
		await create_timer(1.0).timeout
		o.enter(true)
		await create_timer(1.0).timeout
		await shot("c_" + k,0.3)
		g.close_detail(true)
		await create_timer(0.8).timeout
	# Wood: cutting takes it from the place, and needs a tool.
	o.force_kind = "woods"
	g.stop_number += 1
	s.place.arrive()
	var wood0: int = s.place.left("wood")
	s.wood = 0
	g.energy = 6
	o.cut_wood(o.branch_areas[0],"Hatchet")
	print("WOOD place ", wood0, " -> ", s.place.left("wood"), " camper ", s.wood)
	if s.place.left("wood") >= wood0 or s.wood <= 0: fail("wood not taken from place")
	# Night one is rain, even with no bucket and no pot.
	g.day = 1
	s.night_history.clear()
	await s.start_night()
	print("NIGHT1 ", s.current_event)
	if s.current_event != "regn": fail("night one not rain")
	s.no_cues = false
	await create_timer(1.2).timeout
	await shot("n_rain",0.2)
	s.hide_card()
	s.continue_night()
	g.nightfx.clear()
	await create_timer(1.0).timeout
	# Eyes at the rear window: the head turns to them.
	g.nightfx.play("ugle")
	await create_timer(1.6).timeout
	await shot("n_eyes",0.1)
	g.nightfx.clear()
	print("V67_OK" if ok else "V67_FAIL")
	quit()
