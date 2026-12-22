extends SceneTree
# v0.90: can you actually click everything the awake night offers, with the
# mouse, and does the story survive a save?
var g
func _initialize() -> void: call_deferred("run")
func run() -> void:
	g = load("res://main.tscn").instantiate()
	root.add_child(g)
	await create_timer(0.6).timeout
	var v = g.vigil
	var ok := true
	if g.looking_forward: g.turn_seat()
	await create_timer(0.9).timeout
	g.survival.current_event = "t_vigil"
	g.event_active = true
	g.camera.rotation_degrees = Vector3(-6,0,0)
	for on in [false,true]:
		v.active = on
		v.curtain_spot.visible = on
		await create_timer(0.2).timeout
		var hits := {}
		var others := {}
		for x in range(4,640,8):
			for y in range(4,360,8):
				var hit: Dictionary = g.target_at_viewport_point(Vector2(x,y))
				if hit.is_empty(): continue
				var label := str(hit.collider.get_meta("label",""))
				if label in v.LOOKS: hits[label] = int(hits.get(label,0))+1
				else: others[label] = int(others.get(label,0))+1
		print("CLICK awake=",on," ",hits," anything else: ",others)
		if on: ok = ok and hits.has("Curtain") and hits.has("Rear window") and hits.has("Peephole") and hits.has("Door") and others.is_empty()
		else: ok = ok and hits.is_empty()
	# The keys.
	for pair in [[KEY_3,"lens"],[KEY_7,"rear"]]:
		var e := InputEventKey.new()
		e.keycode = pair[0]
		e.pressed = true
		g._unhandled_input(e)
		await create_timer(0.5).timeout
		ok = ok and v.view == pair[1]
		e.keycode = KEY_ESCAPE
		g._unhandled_input(e)
		await create_timer(0.5).timeout
		ok = ok and v.view == "" and g.detail_mode == "" and not g.pause_menu.is_open
	var sp := InputEventKey.new()
	sp.keycode = KEY_SPACE
	sp.pressed = true
	g._unhandled_input(sp)
	await create_timer(0.5).timeout
	var closed: bool = v.shut and g.nightfx.black.color.a > 0.9
	g._unhandled_input(sp)
	await create_timer(0.6).timeout
	print("CLICK eyes ",closed," ",not v.shut and g.nightfx.black.color.a < 0.1," seat still faces back ",not g.looking_forward)
	ok = ok and closed and not v.shut and not g.looking_forward
	v.active = false
	# A save in the middle of the story.
	g.haunt.stage = 3; g.haunt.due = 17; g.haunt.heat = 2; g.haunt.marks = 4; g.haunt.inside = true; g.haunt.dog_silent = true
	var d: Dictionary = str_to_var(var_to_str(g.haunt.save_data()))
	g.haunt.reset()
	g.haunt.load_data(d)
	ok = ok and g.haunt.stage == 3 and g.haunt.due == 17 and g.haunt.heat == 2 and g.haunt.marks == 4 and g.haunt.quads.size() == 4 and g.haunt.dog_silent
	g.haunt.load_data({})
	ok = ok and g.haunt.stage == 3
	print("CLICK_OK" if ok else "CLICK_FAIL")
	quit()
