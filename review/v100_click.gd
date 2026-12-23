extends SceneTree
# v0.100: "it said I was prepared, but there was nothing to click". Every
# night event with four kits; each thing you can use must have a tag inside
# the picture, clear of the others and of the card, and a real mouse click on
# the tag must use it. PART=1/4 splits the events.
var g
var bad := 0
var seen := 0
var used := 0
var pics := OS.get_environment("STILL_HERE_REVIEW_DIR")
func click(at: Vector2) -> void:
	for down in [true,false]:
		var move := InputEventMouseMotion.new()
		move.position = at
		move.global_position = at
		root.push_input(move)
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = down
		e.position = at
		e.global_position = at
		root.push_input(e)
		await process_frame

func kit(k: String) -> void:
	var s = g.survival
	var full := k == "full"
	g.food = 6 if k != "mug" else 1
	g.water = 12 if k != "mug" else 1
	s.bottles_full = 2 if full else 0
	g.tape = 2 if full else 0
	g.batteries = 2 if full else 0
	s.medicine = 2 if full else 0
	g.bandages = 2 if full else 0
	s.raw_meat = 2 if full else 0
	s.wood = 3 if full else 0
	var want: Array = {"full":["Bucket","Pot","Axe","Crowbar","Flashlight","Lantern","Rope","Hammer","Kitchen knife","Radio","Flare","Fishing rod","Enamel mug","Binoculars","Air horn"],
		"few":["Pot","Kitchen knife","Flashlight"],"mug":["Enamel mug"],"none":[]}[k]
	var all := ["Radio","Lantern","Flashlight","Enamel mug","Cutting board","Pot","Bucket"]
	for entry in g.stage.DECOR: if entry[0] != "Keys": all.append(entry[0])
	for name in all+want:
		var a: Node3D = s.gear.area_for(name)
		if a != null: a.visible = name in want
		if name in want and s.gear.uses.has(name): s.gear.uses[name] = 3

func _initialize() -> void:
	g = load("res://main.tscn").instantiate()
	root.add_child(g)
	await create_timer(0.8).timeout
	var s = g.survival
	s.no_cues = true
	Engine.time_scale = 3.0
	var ids: Array = s.EVENT_TITLES.keys()
	var part := OS.get_environment("PART").split("/",false)
	if part.size() == 2: ids = ids.filter(func(e): return ids.find(e) % int(part[1]) == int(part[0]) - 1)
	if OS.get_environment("ONLY") != "": ids = OS.get_environment("ONLY").split(",")
	var round := 0
	for id in ids:
		for k in ["full","few","mug","none"]:
			round += 1
			g.day = 1 if id == "regn" and k != "full" else 9
			g.health = 100
			kit(k)
			s.passenger = {}
			if id in ["skaenderi","koeleskab","mareridt","betro","forvandling"]:
				s.passenger = s.person(3)
				s.passenger.trust = 50
			if id.begins_with("r_"):
				s.rival.state = ""
				s.rival.start(s.person(5),"test")
			s.visitor = s.new_visitor() if id == "banken" else {}
			g.night_resolved = -1
			g.event_active = false
			g.animation_busy = false
			s.tonight = id
			s.monsters.stag_day = g.day - 1
			if g.looking_forward == (round % 2 == 0): g.looking_forward = not g.looking_forward
			g.start_event()
			await create_timer(0.9).timeout
			await process_frame
			check(id,k)
			if OS.get_environment("SHOTS") == "1":
				await RenderingServer.frame_post_draw
				root.get_texture().get_image().save_png("%s/%s_%s.png" % [pics,id,k])
			# One real click, on a different thing each time. What it does is
			# replaced by a mark, so that nothing of it runs into the next event.
			var areas: Array = g.tags.made.keys()
			if not areas.is_empty():
				var area = areas[round % areas.size()]
				var what := str(area.get_meta("label",""))
				var many: bool = s.prepared[area].size() > 1
				var mark := {"hit":false}
				for c in s.prepared[area]:
					c.win = func(): mark.hit = true; return null
					c.lose = c.win
				var b: Button = g.tags.made[area]
				var still := 0
				var was := Vector2.ZERO
				while still < 5:      # the head comes to rest first
					still = still+1 if is_instance_valid(b) and b.global_position == was else 0
					if not is_instance_valid(b): break
					was = b.global_position
					await process_frame
				if not is_instance_valid(b):
					fail(id,k,"the tag went away: "+what)
					continue
				await click(b.global_position+b.size*0.5)
				var over = root.gui_get_hovered_control()
				if many:
					var p: Array = s.card_choices.get_children().filter(func(c): return c.has_meta("picker") and not c.disabled)
					if p.is_empty(): fail(id,k,"no answers for "+what)
					else:
						await process_frame
						await click(p[0].global_position+p[0].size*0.5)
				var until := Time.get_ticks_msec()+6000
				while not mark.hit and Time.get_ticks_msec() < until: await process_frame
				if not mark.hit: fail(id,k,"a click on "+what+" did nothing. at=%s now=%s over=%s busy=%s phase=%s prepared=%d" % [was,g.tags.made[area].global_position if g.tags.made.has(area) else null,over,g.animation_busy,s.night_phase,s.prepared.size()])
				else: used += 1
			s.hide_card()
			g.complete_night()
			s.morning_active = false
			g.event_active = false
			await create_timer(0.75).timeout
			g.close_detail(true)
			g.animation_busy = false
	print("CLICKS tags ",seen," used ",used," bad ",bad)
	print("V100_CLICK_OK" if bad == 0 else "V100_CLICK_BAD")
	quit()

func fail(id: String, k: String, what: String) -> void:
	bad += 1
	print("FAIL ",id," (",k,"): ",what)

func check(id: String, k: String) -> void:
	var s = g.survival
	var tags: Dictionary = g.tags.made
	var usable: Array = s.prepared.keys().filter(func(a): return s.usable(a))
	if s.prepared_title.visible and s.prepared_title.text == "YOU ARE PREPARED" and tags.is_empty():
		fail(id,k,"prepared, and nothing to click. phase=%s busy=%s turning=%s cine=%s focused=%s" % [s.night_phase,g.animation_busy,g.turning,g.stage.cinematic,g.nightfx.focused])
	if tags.size() != usable.size(): fail(id,k,"%d usable, %d tags" % [usable.size(),tags.size()])
	var rects := []
	for area in tags:
		seen += 1
		var r: Rect2 = tags[area].get_global_rect()
		if not Rect2(0,0,1280,720).encloses(r): fail(id,k,"outside the picture: "+tags[area].text)
		if s.card_box.get_global_rect().intersects(r): fail(id,k,"under the card: "+tags[area].text)
		if s.sleep_pill.visible and s.sleep_pill.get_global_rect().intersects(r): fail(id,k,"over the sleep button: "+tags[area].text)
		for q in rects: if q.intersects(r): fail(id,k,"two tags on top of each other: "+tags[area].text)
		rects.append(r)
