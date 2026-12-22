extends SceneTree
# v0.91 clip, about 45 seconds: what a day looks like on paper, cardboard and
# tape. Run with --write-movie and --fixed-fps 20.
var g
func _initialize() -> void: call_deferred("run")
func wait(t: float) -> void: await create_timer(t).timeout
func hover(b: Control) -> void:
	var e := InputEventMouseMotion.new()
	e.position = b.get_global_rect().get_center()
	e.global_position = e.position
	root.push_input(e)
func away() -> void:
	var e := InputEventMouseMotion.new()
	e.position = Vector2(640,330)
	e.global_position = e.position
	root.push_input(e)
func press(prefix: String, look := 1.6) -> void:
	for b in g.choices.get_children() + g.survival.card_choices.get_children():
		if b is Button and b.is_visible_in_tree() and not b.disabled and b.text.begins_with(prefix):
			hover(b)
			await wait(look)
			b.pressed.emit()
			await wait(0.2)
			away()
			return
	print("FILM no button ",prefix)
func run() -> void:
	g = load("res://main.tscn").instantiate()
	root.add_child(g)
	var s = g.survival
	s.no_cues = true
	for lab in ["Hatchet","Pocketknife","Bucket","Pot","Tool roll","Crowbar","Dog","Cat"]:
		var a = s.gear.area_for(lab)
		if a != null: a.visible = true
	g.day = 9
	g.energy = 6
	s.jobs.wear = 66
	var p: Dictionary = s.person(3)
	p.merge({"bitten":false,"wound":"","liar":false,"trust":60,"infection":0,"aboard":3},true)
	s.passenger = p
	s.set_seat()
	g.outdoor.force_kind = "woods"
	s.place.arrive()
	s.place.stock.merge({"wood":7,"game":2,"forage":2,"wreck":20},true)
	g.update_status()
	if g.looking_forward: g.turn_seat()
	await wait(2.5)
	s.passenger_menu()
	await wait(1.8)
	await press("Time together",1.0)
	await wait(1.6)
	g.clear_choices()
	g.message.text = ""
	await wait(0.4)
	s.jobs.tools_menu()
	await wait(1.4)
	await press("Repair the camper",0.8)
	await wait(1.2)
	await press("A proper repair",2.6)
	await wait(4.0)
	s.hide_card()
	s.morning_active = false
	g.event_active = false
	g.clear_choices()
	g.outdoor.step_outside()
	await wait(3.2)
	g.outdoor.take_branch(g.outdoor.branch_areas[0])
	await wait(1.2)
	await press("Chop firewood",2.4)
	await wait(5.0)
	g.close_detail()
	await wait(2.0)
	g.clear_choices()
	g.message.text = ""
	s.tonight = "vandrere"
	s.last_stop = -1
	s.start_night()
	await wait(7.0)
	for c in s.live_choices.duplicate():
		if c.has("item") and not c.get("_hidden",false):
			await s.pick(c)
			break
	await wait(4.0)
	print("FILM_OK")
	quit()
