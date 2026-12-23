extends SceneTree
# v0.92: plays the whole beginning the way a new player does: title, the day
# before, the gravel, the key, the television. Fails if a step never comes,
# if too much is on the screen, or if the choice about the tape is lost.
# FROM=gravel starts at the house. ANSWER=lied for the other choice. QUICK=1 skips the pauses (no pictures).
# FILM=1 with --write-movie: walks instead of jumping, and stays long enough to read.
var g
var n := 0
var bad := []
var quick := OS.get_environment("QUICK") == "1"
var film := OS.get_environment("FILM") == "1"
var pics := OS.get_environment("STILL_HERE_REVIEW_DIR")
func shot(name: String, wait := 0.0) -> void:
	if film and wait > 0.0: wait = maxf(wait,1.5)
	if wait > 0.0: await create_timer(wait).timeout
	if quick or film or DisplayServer.get_name() == "headless": return
	await RenderingServer.frame_post_draw
	n += 1
	root.get_texture().get_image().save_png("%s/%02d_%s.png" % [pics,n,name])
func fail(t: String) -> void:
	bad.append(t)
	print("FAIL ",t)
func until(what: String, test: Callable, limit := 40.0) -> void:
	print("%6.1f %s" % [Time.get_ticks_msec()/1000.0,what])
	# The game's own clock, so a slow machine or a recording doesn't run out of time.
	var spent := 0.0
	while not test.call():
		await process_frame
		# v0.100: the lines that matter wait for a click.
		if is_instance_valid(g) and g.choices != null:
			for b in g.choices.get_children():
				if b is Button and b.text == "Go on" and not b.is_queued_for_deletion():
					await shot("read_"+g.message.text.substr(0,14).to_lower().replace(" ","_").replace(".","").replace("'",""),0.5)
					if is_instance_valid(b) and not b.is_queued_for_deletion(): b.pressed.emit()
					break
		spent += root.get_process_delta_time()
		if spent > limit:
			fail("never: "+what)
			print("STEP ",g.prologue.step if is_instance_valid(g) and g.prologue != null else "?")
			await shot("stuck")
			quit(1)
			await create_timer(5).timeout
			return
func count(where: String) -> void:
	var w := Array(g.message.text.replace("\n"," ").split(" ",false)).size()
	var b := 0
	for c in g.choices.get_children(): if c is Button and c.visible and not c.is_queued_for_deletion(): b += 1
	if w > 26 or b > 4: fail("%s: %d words, %d buttons: %s" % [where,w,b,g.message.text])
func go(hp, to: Vector3, yaw: float, pitch: float, time := 1.1) -> void:
	if film:
		var t := create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
		var turn: float = hp.look_yaw+wrapf(yaw-hp.look_yaw,-180.0,180.0)
		t.tween_property(hp.body,"position",to,time)
		t.tween_property(hp,"look_yaw",turn,time)
		t.tween_property(hp,"look_pitch",pitch,time)
		await t.finished
	hp.body.position = to
	hp.look_yaw = yaw
	hp.look_pitch = pitch
	if not film: await process_frame
func click(label: String) -> void:
	for a in g.interactables:
		if is_instance_valid(a) and a.get_meta("label","") == label and a.is_visible_in_tree():
			g.activate(a)
			return
	fail("nothing to click: "+label)
func press(text: String) -> void:
	for box in [g.choices,g.phone.frame if g.phone != null else null,root]:
		if box == null: continue
		for b in box.find_children("*","Button",true,false):
			if b.text.begins_with(text) and not b.is_queued_for_deletion() and b.is_visible_in_tree():
				b.pressed.emit()
				return
	fail("no button: "+text)
func key(code: int) -> void:
	for down in [true,false]:
		var e := InputEventKey.new()
		e.keycode = code
		e.pressed = down
		root.push_input(e)
		await process_frame
func _initialize() -> void:
	OS.set_environment("STILL_HERE_GUIDE_FRESH","1")
	g = load("res://main.tscn").instantiate()
	root.add_child(g)
	current_scene = g
	if OS.get_environment("FROM") == "gravel": load("res://prologue.gd")
	await until("the title",func(): return g.title != null)
	await create_timer(1.0).timeout
	if OS.get_environment("FROM") == "gravel":
		load("res://prologue.gd").carry = {"neighbour":"gave","phone":[[0,"Cal","cal","Hi"],[0,"Cal","me","Hi"],[0,"Cal","cal","a"],[0,"Cal","cal","b"]]}
		load("res://title_screen.gd").skip_once = true
		load("res://house_phase.gd").arriving = true
		g.queue_free()
		g = load("res://main.tscn").instantiate()
		root.add_child(g)
		current_scene = g
		await home(false)
		return
	g.title.new_run("normal")
	if load("res://prologue.gd").played():
		await shot("where",0.3)
		press("From the beginning")
	await until("the day before",func(): return g.prologue != null)
	var p = g.prologue
	p.quick = quick
	await until("black",func(): return p.line.text != "")
	await shot("black",0.4)
	await until("eyes open",func(): return p.step == "look")
	await shot("awake",1.2)
	await until("thirst",func(): return p.need == "Water jug")
	await shot("thirsty",0.8)
	count("thirsty")
	click("Fridge")
	await process_frame
	if g.detail_mode != "": fail("the fridge opened too early")
	await shot("not_now",0.3)
	click("Water jug")
	await shot("drinks",0.8)
	await until("hunger",func(): return p.need == "Fridge")
	await shot("hungry",0.6)
	click("Fridge")
	await shot("fridge",1.0)
	press("Eat")
	await create_timer(0.1 if quick else 2.6).timeout
	g.close_detail()
	await until("the drip",func(): return p.need == "Bucket")
	await shot("drip",0.8)
	click("Bucket")
	await shot("bucket",1.8)
	await until("cold",func(): return p.need == "Wood stove")
	await shot("cold",0.6)
	click("Wood stove")
	await until("door",func(): return p.need == "Door")
	click("Door")
	await until("step outside",func(): return g.choices.get_child_count() > 0)
	press("Step outside")
	await until("outside",func(): return p.step == "sticks" and g.outdoor.active and not g.outdoor.walking)
	await shot("outside",0.8)
	count("outside")
	g.activate(g.outdoor.branch_areas.filter(func(a): return a.visible)[0])
	await until("the price",func(): return g.choices.get_child_count() > 0)
	await shot("price",0.5)
	press("Gather sticks")
	await create_timer(0.3).timeout
	if g.energy != 5: fail("sticks cost %d" % (6-g.energy))
	await shot("sticks",0.4)
	g.close_detail()
	await until("stove",func(): return p.step == "stove" and p.need == "Wood stove")
	click("Wood stove")
	await shot("stove",0.7)
	press("Light")
	await shot("lit",1.6)
	await until("phone",func(): return p.phone.open)
	await shot("phone",1.5)
	while g.phone.column.get_child_count() < 2:
		g.phone.next_click = true
		await process_frame
	await shot("phone_choice",0.7)
	await until("answers",func(): return not g.phone.frame.find_children("*","Button",true,false).is_empty())
	press("Are there")
	await shot("phone_reply",2.6)
	while p.step == "phone" and g.phone.open:
		g.phone.next_click = true
		await create_timer(0.15).timeout
	await until("knock",func(): return p.need == "Peephole")
	await shot("knock",0.5)
	click("Peephole")
	await shot("earl",1.4)
	press("Who are you")
	await create_timer(0.5).timeout
	press("What do you need")
	await shot("earl_asks",2.4)
	var lied := OS.get_environment("ANSWER") == "lied"
	press("Say you" if lied else "Give Earl")
	await shot("earl_after",1.8)
	await until("book",func(): return p.step == "book",20)
	await shot("book_glow",0.8)
	await key(KEY_J)
	await until("the book",func(): return g.has_node("Diary"))
	var b = g.get_node("Diary")
	await shot("book",0.7)
	for i in 5:
		b.go(i)
		await shot("book_"+str(b.TABS[i]).to_lower().replace(" ","_"),0.6)
	b.close()
	await until("seat",func(): return p.step == "seat",20)
	await shot("late",0.6)
	await key(KEY_SPACE)
	await until("windshield",func(): return p.need == "Windshield")
	await shot("windshield",0.5)
	click("Windshield")
	await until("drive",func(): return g.choices.get_child_count() > 0)
	press("Drive home")
	await until("driving",func(): return p.step == "drive" and g.v4.driving)
	for t in [4.0,10.0,24.2,25.6,27.2,33.0]:
		if quick: break
		await until("on the road",func(): return g.v4.drive_clock >= t,60)
		await shot("drive_%02d" % int(t))
	var old = g.get_instance_id()
	await until("home",func(): return current_scene != null and current_scene.get_instance_id() != old,60)
	g = current_scene
	await home(lied)
func home(lied: bool) -> void:
	await until("gravel",func(): return g.house != null and g.house.phase == "gravel")
	var hp = g.house
	await shot("gravel",2.2)
	# The key doesn't work before the things are in.
	await go(hp,Vector3(6.0,0.02,-1.6),180.0,0.0)
	hp.interact()
	if hp.phase != "gravel": fail("went in with things on the gravel")
	for one in hp.FALLEN:
		for a in hp.pickups:
			if is_instance_valid(a) and a.get_meta("label","") == one[0] and a.position.distance_to(one[1]) < 0.6:
				await go(hp,one[1]+Vector3(0,0.02,1.7),0.0,-40.0)
				if one == hp.FALLEN[0]: await shot("gravel_take",0.7)
				hp.focus = a
				hp.interact()
				break
	await shot("gravel_full",0.3)
	await go(hp,hp.zone_center,0.0,-8.0)
	await shot("gravel_load",0.4)
	hp.interact()
	if hp.stowed.size() != 3: fail("loaded %s" % str(hp.stowed))
	await go(hp,Vector3(6.0,0.02,-2.0),180.0,-4.0,1.6)
	await shot("front_door",0.5)
	hp.interact()
	if hp.phase != "walkin": fail("the door did not open")
	for i in 14:
		if OS.get_environment("DAYONE") == "1": break
		if quick or hp.phase != "walkin": break
		await shot("walk_%d" % i,0.45)
	await until("television",func(): return hp.phase == "broadcast",20)
	await shot("tv",3.0)
	if g.survival.story.neighbour != ("lied" if lied else "gave"): fail("Earl forgotten: "+g.survival.story.neighbour)
	if g.survival.story.phone.size() < 4: fail("the messages are gone")
	hp.film.finish()
	await until("clock",func(): return hp.phase in ["look","pack"])
	hp.finish(true)
	await until("the voicemail",func(): return g.phone != null and g.phone.open,20)
	await shot("voicemail",1.0)
	while g.phone.frame.find_children("*","Button",true,false).is_empty():
		g.phone.next_click = true
		await create_timer(1.6 if film else 0.1).timeout
	await shot("voicemail_end",0.5)
	press("Start the engine")
	await until("the road",func(): return g.v4.driving,20)
	if g.survival.matches < 1: fail("the things from the gravel are not in the camper")
	if OS.get_environment("DAYONE") == "1":
		await until("the page",func(): return g.get_children().any(func(c): return c.get_script() == load("res://letter.gd")),60)
		await shot("page",1.2)
		for c in g.get_children(): if c.get_script() == load("res://letter.gd"): c.away()
		await until("the first stop",func(): return g.choices.get_child_count() > 0,20)
		await shot("first_stop",0.8)
		await key(KEY_SPACE)
		await shot("cabin",2.0)
		await shot("cabin2",4.0)
	print("START_OK" if bad.is_empty() else "START_BAD %d" % bad.size())
	quit(0 if bad.is_empty() else 1)
