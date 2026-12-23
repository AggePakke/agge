extends SceneTree
# v0.94: every job as a scene. Fails if a thing a scene has promised to keep is
# gone, hidden, shrunk away or out of the picture before it is let go of.
# ONLY=chop,water,...  WINTER=1  NOPICS=1
var g
var n := 0
var bad := 0
var watching := ""
var pics := OS.get_environment("STILL_HERE_REVIEW_DIR")
var last := {}
var away := {}
var frames := 0
var began := 0

func fail(why: String) -> void:
	bad += 1
	print("FAIL ",watching,": ",why)

func watch() -> void:
	if g == null or g.chores == null or g.chores.running == "": return
	frames += 1
	for k in g.chores.kept:
		var it = g.chores.kept[k]
		if it == null or not is_instance_valid(it): fail("%s was freed in '%s'" % [k,g.chores.step]); continue
		if it.is_queued_for_deletion(): fail("%s is being freed in '%s'" % [k,g.chores.step])
		if not it.is_visible_in_tree(): fail("%s is hidden in '%s'" % [k,g.chores.step])
		if it.global_basis.get_scale().length() < 0.2: fail("%s shrank to nothing" % k)
		# At work it has to be somewhere you can see it.
		if g.chores.step == "work" and not k.begins_with("stick ") and not k.begins_with("half") and not k.begins_with("log") and not k.begins_with("wood") and not k in ["club","round 1"]:
			if g.camera.is_position_in_frustum(it.global_position): away[k] = 0
			else:
				away[k] = int(away.get(k,0))+1
				if away[k] == 14: fail("%s is out of the picture while it works" % k)

func shot(name: String) -> void:
	if OS.get_environment("NOPICS") == "1": return
	n += 1
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%02d_%s.png" % [pics,n,name])

# Runs one scene, a picture every `every` seconds.
func play(name: String, what: Callable, every := 0.75) -> void:
	watching = name
	away.clear()
	frames = 0
	var done := [false]
	var go := func():
		await what.call()
		done[0] = true
	go.call()
	var t := 0.0
	var since := every*0.6
	while not done[0]:
		var d := root.get_process_delta_time()
		t += d
		since += d
		if since >= every and g.chores.running != "":
			since = 0.0
			await shot(name)
		else: await process_frame
		if t > 40.0:
			fail("never ended")
			break
	if frames < 5: fail("no scene was seen")
	if g.animation_busy: fail("left the game busy")
	if Engine.time_scale != 1.0: fail("left the clock at %s" % Engine.time_scale)
	print("%s: %.1f s, played %s" % [name,t,g.chores.played])
	await shot(name+"_after")

func camp(kind: String) -> void:
	g.close_detail(true)
	g.stop_number += 1
	g.survival.place.stop = -1
	g.outdoor.force_kind = kind
	g.survival.place.ensure()
	g.v4.highway.snapshot = ""
	g.energy = 6
	g.outdoor.closed_day = -1
	g.outdoor.set_up()
	await create_timer(2.2).timeout
	g.outdoor.threat = -50.0

func stand(label: String) -> void:
	g.outdoor.walk_to(label)
	while g.outdoor.walking: await process_frame

func want(k: String) -> bool:
	var only := OS.get_environment("ONLY").split(",",false)
	return only.is_empty() or k in only

func _initialize() -> void:
	g = load("res://main.tscn").instantiate()
	root.add_child(g)
	process_frame.connect(watch)
	await create_timer(0.8).timeout
	var s = g.survival
	var o = g.outdoor
	s.story.phone_day = 99
	for k in ["water","homes","daylight","look","turn","needs","end_day","prepared","door","drive","light","outside","day2","day3"]: g.guide.seen[k] = true
	g.day = 7
	if OS.get_environment("WINTER") == "1":
		s.seasons.winter = true
		s.seasons.winter_day = 1
	for t in ["Hatchet","Hand saw","Pocketknife","Pot","Bucket","Fishing rod","Tool roll","Snare","Water bladder","Enamel mug"]: if not s.gear.has(t): s.gear.area_for(t).visible = true
	s.matches = 4; g.tape = 3; g.bandages = 2; s.medicine = 2; g.food = 6; g.water = 12; s.wood = 2; s.sticks = 2
	g.update_status()
	# ---- inside
	if want("cook"): await play("cook",func(): await s.cook_meal())
	if want("meat"):
		s.raw_meat = 2
		if s.gear.area_for("Storm lighter") != null: s.gear.area_for("Storm lighter").visible = true
		await play("meat",func(): await s.gear.cook_meat())
		s.matches = 4
	if want("stove"):
		await play("stove",func(): await s.light_stove())
		if s.stove_day != g.day: fail("the stove isn't lit")
	if want("bandage"):
		g.health = 50; s.wound = 1
		await play("bandage",func(): await g.use_bandage())
	if want("boards"):
		g.energy = 4
		await play("boards",func(): await s.jobs.reinforce())
		if g.anims.door_tape.size() < 6: fail("the boards didn't stay")
		g.anims.clear_door_tape()
	if want("repair"):
		s.jobs.wear = 60
		await play("repair",func(): await s.jobs.repaired(s.jobs.REPAIRS[1],true))
		if g.detail_mode != "": fail("still outside")
	if want("repair_bad"): await play("repair_bad",func(): await s.jobs.repaired(s.jobs.REPAIRS[0],false),1.0)
	# ---- outside
	if want("sticks") or want("chop") or want("knife") or want("saw") or want("fire"):
		await camp("woods")
		s.sticks = 0; s.wood = 0
		var area: Node3D = null
		for a in o.branch_areas: if a.visible: area = a
		if want("sticks"): await play("sticks",func(): await o.gather_sticks(area),0.6)
		if want("chop"):
			g.energy = 6
			await play("chop",func(): await o.cut_wood(area,"Hatchet"),0.45)
			if g.chores.split_pile.size() < 2: fail("no pile")
		if want("saw"):
			g.energy = 6; s.wood = 0
			await play("saw",func(): await o.cut_wood(area,"Hand saw"),0.6)
		if want("knife"):
			g.energy = 6; s.wood = 0
			await play("knife",func(): await o.cut_wood(area,"Pocketknife"),0.5)
		if want("fire"):
			await stand("Campfire")
			g.energy = 6; s.sticks = 2; s.wood = 2; s.raw_meat = 2; s.matches = 3
			await play("fire",func(): await o.light_fire(),0.5)
			if not o.fire_lit: fail("no fire")
			await play("roast",func(): await o.roast())
	if want("water"):
		await camp("lake")
		await stand("Lake shore")
		await play("water",func(): await o.fill("Lake shore",["Water bladder","the folding bladder",5]),0.5)
		s.jobs.water_day = -1
		await camp("mountains")
		await stand("Creek")
		await play("creek",func(): await o.fill("Creek",["Bucket","the bucket",4]),0.6)
		s.jobs.water_day = -1
	if want("pump") and OS.get_environment("WINTER") != "1":
		await camp("campground")
		await stand("Water pump")
		await play("pump",func(): await o.fill("Water pump",["Bucket","the bucket",4]),0.6)
		s.jobs.water_day = -1
		await camp("house")
		await stand("Rain barrel")
		await play("barrel",func(): await o.fill("Rain barrel",["Pot","the pot",3]),0.7)
	if want("small"):
		await camp("woods")
		if OS.get_environment("WINTER") != "1":
			await stand("Berry bushes")
			await play("berries",func(): await g.chores.berries())
		await stand("Game trail")
		await play("snare",func(): await g.chores.snare())
	if want("wreck"):
		await camp("roadside")
		await stand("Wreck")
		await play("siphon",func(): await g.chores.siphon())
		await play("strip",func(): await g.chores.strip())
	if want("fish"):
		await camp("lake")
		await stand("Dock")
		g.energy = 6
		watching = "fish"
		o.start_fishing()
		for k in 16:
			await create_timer(0.35).timeout
			await shot("cast")
			if o.line.visible and not o.casting: break
		if OS.get_environment("WINTER") == "1": while g.chores.running != "" or o.casting or not o.line.visible: await create_timer(0.4).timeout; await shot("ice")
		for t in ["The line snags on a sunken backpack. Inside: rope.","A big pike, heavy."]:
			o.rod.visible = true; o.line.visible = true; o.bobber.visible = true
			o.fishing = true; o.casting = true
			o.show_catch(t)
			for k in 7:
				await create_timer(0.4).timeout
				await shot("catch")
			await create_timer(1.6).timeout
		o.finish_fishing("done")
		await create_timer(2.4).timeout
	print("CHORES_OK" if bad == 0 else "CHORES_BAD %d" % bad)
	quit(0 if bad == 0 else 1)
