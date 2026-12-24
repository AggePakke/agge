extends SceneTree
# v0.92: the book when a run has lasted a while, the phone on days two to five,
# a letter, the news and Earl's second visit.
var g
var n := 0
var bad := []
var pics := OS.get_environment("STILL_HERE_REVIEW_DIR")
func shot(name: String, wait := 0.35) -> void:
	await create_timer(wait).timeout
	if DisplayServer.get_name() == "headless": return
	await RenderingServer.frame_post_draw
	n += 1
	root.get_texture().get_image().save_png("%s/%02d_%s.png" % [pics,n,name])
func fail(t: String) -> void:
	bad.append(t)
	print("FAIL ",t)
func phone_through(limit := 12.0) -> void:
	var since := Time.get_ticks_msec()
	while g.phone != null and g.phone.open and Time.get_ticks_msec()-since < limit*1000:
		g.phone.next_click = true
		await create_timer(0.1).timeout
func _initialize() -> void:
	OS.set_environment("STILL_HERE_PHONE","1")
	g = load("res://main.tscn").instantiate()
	root.add_child(g)
	await create_timer(0.8).timeout
	var s = g.survival
	var st = s.story
	var Signs = load("res://signs.gd")
	st.phone_day = 99
	load("res://prologue.gd").carry = {"neighbour":"gave","phone":[[0,"Cal","cal","Whitefish this weekend? Island's empty."],[0,"Cal","me","I'll be there."]],"folk":[]}
	s.begin_run("normal")
	if st.neighbour != "gave" or st.phone.size() != 2: fail("the day before is lost")
	st.phone_day = 99
	# Twenty drives: how often the world says something about Cal.
	st.step = 1
	var said := 0
	var letters := 0
	var heard := 0
	for d in range(3,23):
		g.day = d
		s.place.kind = ["lake","woods","house","mountains"][d%4]
		var line: String = Signs.on_drive(st)
		if line != "": said += 1
		if not st.letter.is_empty():
			letters += 1
			if letters == 1:
				st.show_letter()
				await shot("letter",0.9)
				for c in g.get_children(): if c is CanvasLayer and c.has_method("away"): c.away()
				await create_timer(0.5).timeout
			st.letter.clear()
		if d % 3 == 0 and Signs.radio(st) != "": heard += 1     # news, or an answer to something you did
	print("SIGNS ",said," letters ",letters," radio ",heard," clips ",st.clips.size())
	if said < 7 or letters < 2 or heard < 5: fail("the goal is too quiet")
	st.step = 5
	if Signs.on_drive(st) != "": fail("signs after the shore")
	# Everyone at the door ends up in the book.
	g.day = 5
	st.neighbour_met = false
	var earl := {}
	for i in 40:
		earl = s.neighbour_again()
		if not earl.is_empty(): break
	if earl.is_empty(): fail("Earl never comes back")
	else:
		s.visitor = earl
		var tape: int = g.tape
		g.open_peephole()
		await shot("earl_again",1.6)
		s.ask_who()
		await shot("earl_tape",1.6)
		if g.tape != tape+1: fail("no tape back")
		s.invite()
		if int(s.passenger.trust) < 70: fail("Earl doesn't trust you: %d" % int(s.passenger.trust))
		await create_timer(0.6).timeout
	var v: Dictionary = s.person(3)
	s.visitor = v
	g.open_peephole()
	await create_timer(0.4).timeout
	s.ask_who()
	s.refuse()
	await create_timer(1.2).timeout
	g.close_detail(true)
	for d in 4:
		g.day = 6+d
		st.add_page(["Quiet","Rain","A knock","Lights"][d],"I was awake in the night. "+" ".join(s.diary_hints(d)))
	s.diary.back()["delta"] = {"health":-8,"food":-1,"water":3}
	s.satiety = 20
	g.food = 3
	s.wood = 1
	s.warmth = 20
	for k in ["water","homes","daylight","look","turn","needs","end_day","prepared","door","drive","light","outside","day2","day3"]: g.guide.seen[k] = true
	g.message.text = ""
	g.ui.open_diary()
	await create_timer(0.4).timeout
	var b = g.get_node_or_null("Diary")
	if b == null:
		fail("the book does not open")
		quit(1)
		return
	for i in 5:
		b.go(i)
		await shot(str(b.TABS[i]).to_lower().replace(" ","_"),0.45)
		if i == 2:
			b.turn(1)
			await shot("people_2",0.45)
	# Turning on past the end goes to the next tab, and back again.
	b.go(0)
	await create_timer(0.4).timeout
	var steps := 0
	while (b.tab < 4 or b.spread < b.last_spread()) and steps < 60:
		b.turn(1)
		steps += 1
		await create_timer(0.33).timeout
	if b.tab != 4: fail("cannot leaf to the end")
	print("SPREADS ",steps+1)
	b.close()
	await create_timer(0.3).timeout
	# Mornings with the phone.
	for d in [2,3,4]:
		g.day = d
		g.close_detail(true)
		st.phone_day = d-1
		var before: int = st.phone.size()
		await create_timer(1.9).timeout
		if g.phone == null or not g.phone.open: fail("no phone on day %d" % d)
		await shot("phone_day%d" % d,2.6)
		await phone_through()
		if st.phone.size() == before: fail("nothing kept on day %d" % d)
	g.day = 5
	st.phone_day = 4
	await create_timer(0.5).timeout
	if g.phone.open: fail("the phone lives on day 5")
	if st.clips.back().title != "Dead": fail("day 5 is not in the book")
	# It all comes back from a save.
	var data: Dictionary = load("res://save_game.gd").new(g).grab(st,[])
	for k in ["phone","neighbour","neighbour_met","clips","traces","folk","letters_used","phone_day"]:
		if not data.has(k): fail("not saved: "+k)
	print("BOOK_OK" if bad.is_empty() else "BOOK_BAD %d" % bad.size())
	quit(0 if bad.is_empty() else 1)
