extends SceneTree
# v0.91 pictures: everything the game writes, on paper, cardboard and tape.
# OUT=dir, PART=1..3.
var g
var part := OS.get_environment("PART")
func _initialize() -> void: call_deferred("run")
func shot(n: String, wait := 0.3) -> void:
	await create_timer(wait).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s.png" % [OS.get_environment("OUT"),n])
func hover(b: Control) -> void:
	var e := InputEventMouseMotion.new()
	e.position = b.get_global_rect().get_center()
	e.global_position = e.position
	Input.warp_mouse(e.position)
	root.push_input(e)
func find(prefix: String) -> Button:
	for b in g.choices.get_children() + g.survival.card_choices.get_children():
		if b is Button and b.text.begins_with(prefix): return b
	return null
func run() -> void:
	g = load("res://main.tscn").instantiate()
	root.add_child(g)
	await create_timer(0.8).timeout
	var s = g.survival
	s.no_cues = true
	for lab in ["Hatchet","Pocketknife","Bucket","Pot","Tool roll","Radio","Flashlight","Rope"]:
		var a = s.gear.area_for(lab)
		if a != null: a.visible = true
	g.day = 7
	g.energy = 6
	s.jobs.wear = 27
	g.tape = 2
	g.update_status()
	if OS.get_environment("BIG") == "1":
		g.pause_menu.big_text = true
		g.pause_menu.apply_text()
	match part:
		"1":
			await shot("arrival")
			if not g.looking_forward: g.turn_seat()
			await create_timer(0.9).timeout
			s.place.ensure()
			s.place.stock.wreck = 20
			g.open_stop()
			await shot("stop")
			var b := find("Take the wreck")
			if b != null: hover(b)
			await shot("price",0.35)
			await shot("price_b",0.2)
			g.energy = 2
			await shot("two_left",1.0)
			g.clear_choices()
			s.jobs.wear = 82
			g.turn_seat()
			await create_timer(0.9).timeout
			g.energy = 5
			s.jobs.tools_menu()
			await shot("tools")
			s.jobs.repair_card()
			await shot("repair")
			s.hide_card()
			g.event_active = false
			s.morning_active = false
			g.pause_menu.open()
			g.pause_menu.show_page("settings")
			await process_frame
			await process_frame
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("%s/settings.png" % OS.get_environment("OUT"))
			g.pause_menu.close()
			g.pause_menu.suns = false
			g.ui.update()
			await shot("arc")
		"2":
			if g.looking_forward: g.turn_seat()
			await create_timer(0.9).timeout
			var p: Dictionary = s.person(5)
			p.merge({"bitten":false,"wound":"","liar":false,"trust":60,"infection":0,"aboard":1},true)
			s.passenger = p
			s.set_seat()
			s.passenger_menu()
			await shot("passenger")
			g.clear_choices()
			s.tonight = "vandrere"
			s.last_stop = -1
			s.start_night()
			await shot("night",1.2)
			for c in s.live_choices.duplicate():
				if not c.get("_hidden",false):
					await s.pick(c)
					break
			await shot("night_result",0.6)
			s.continue_night()
			if g.night: g.toggle_night()
			g.event_active = false
			g.animation_busy = false
			s.jobs.open_card("Winter","Snow on the hood. Our tracks are filling in.")
			g.pines.picture(s,"snow")
			s.jobs.back_choice("Go on")
			await shot("diary_page",0.6)
			s.show_card("After the diary","The paper comes back as it was. The road splits. To the left, a faded sign with a fish on it. To the right, power lines running along it.")
			s.jobs.back_choice("Not yet")
			await shot("after_page")
			s.hide_card()
			g.event_active = false
			s.visitor = s.person(2)
			g.open_peephole()
			await shot("peephole",1.6)
		"3":
			g.outdoor.force_kind = "woods"
			s.place.arrive()
			s.place.stock.merge({"wood":7,"game":2,"forage":2},true)
			g.outdoor.step_outside()
			await shot("camp",2.6)
			g.outdoor.take_branch(g.outdoor.branch_areas[0])
			await shot("wood")
			g.outdoor.walk_to("Game trail")
			await create_timer(1.6).timeout
			g.outdoor.snare_menu()
			await shot("trail")
	print("UI_OK")
	quit()
