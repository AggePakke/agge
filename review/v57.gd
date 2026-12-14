extends SceneTree
# v57 review: Cal's story, consequences, scars, the rival.
var g
func shot(name: String, wait: float = 0.6) -> void:
	await create_timer(wait).timeout
	await RenderingServer.frame_post_draw
	g.get_viewport().get_texture().get_image().save_png(OS.get_environment("STILL_HERE_REVIEW_DIR") + "/" + name + ".png")
func choose(label: String) -> void:
	for c in g.survival.live_choices:
		if str(c.label).begins_with(label):
			await g.survival.pick(c)
			return
	print("NO CHOICE ", label)
func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(OS.get_environment("STILL_HERE_REVIEW_DIR"))
	g = load("res://main.tscn").instantiate()
	root.add_child(g)
	await create_timer(0.8).timeout
	var s = g.survival
	var st = s.story
	# Prologue.
	st.prologue()
	await shot("s01_voicemail",0.4)
	await choose("Play it again")
	s.continue_night()
	assert(s.diary.size() == 1)
	# Every beat, forced.
	for i in st.BEATS.size():
		g.day = int(st.BEATS[i][1])
		st.next_day = 0
		s.jobs.pending_note = ""
		var card: bool = st.on_drive()
		print("BEAT ", i, " card=", card, " note=", s.jobs.pending_note)
		if card:
			await shot("s02_cals_bil",0.4)
			await choose("Search the car")
			print("   ", s.card_body.text)
			s.continue_night()
		if i == 2:
			var r: String = st.radio_line()
			print("RADIO ", r)
			assert(r != "")
	assert(st.step == st.BEATS.size())
	for f in ["alive","turned","gone"]:
		st.fate = f
		print("END ", f, ": ", st.ending_line("island"))
	# Consequences: a hostile night with the lantern on.
	g.day = 8
	s.no_cues = true
	g.stage.set_lantern(true)
	g.night_resolved = -1
	g.event_active = false
	s.tonight = "vandrere"
	g.start_event()
	await create_timer(0.5).timeout
	print("COND ", s.night_cond)
	for c in s.live_choices:
		if c.has("pct") and int(c.pct) >= 0:
			await s.pick(c)
			print("PICK ", s.card_body.text)
			break
	s.hide_card()
	g.complete_night()
	await create_timer(5.0).timeout
	g.health = maxi(1,g.health - 15)
	var morning: String = s.overnight()
	print("MORNING ", morning)
	# Scars.
	print("MODE before scars: ", g.detail_mode)
	g.close_detail(true)
	g.camera.position = Vector3(0.1,1.72,2.72)
	g.camera.rotation_degrees = Vector3(-14,0,0)
	g.looking_forward = false
	for k in ["blood","claws","crack","mud"]: s.scars.add(k)
	g.stage.set_lantern(true)
	await shot("s03_arr_kabine",0.5)
	g.open_rear_window()
	await shot("s04_arr_bagrude",0.8)
	g.close_detail(true)
	# Death report.
	s.note_turn(3,"the fridge ran empty")
	print("DEATH ", s.death_chain())
	# Rival.
	var v: Dictionary = s.person(2)
	v.asked_who = true
	s.rival.start(v,"you left them outside")
	assert(s.rival.active())
	g.day = s.rival.next_day
	s.rival.on_drive()
	print("RIVAL drive note=", s.jobs.pending_note, " looted=", s.rival.stop_looted())
	var lines := []
	s.rival.next_day = g.day
	for k in 10:
		s.rival.morning(lines)
		s.rival.next_day = g.day
	print("RIVAL morning ", lines)
	s.passenger = {}
	s.set_seat()
	s.rival.next_day = g.day
	s.rival.meets = 1
	g.night_resolved = -1
	g.event_active = false
	s.tonight = "r_door"
	g.start_event()
	await shot("s05_rival_doer",0.6)
	print("RIVAL door ", s.card_body.text)
	await choose("Pass them food")
	print("   ", s.card_body.text, " state=", s.rival.state)
	s.hide_card()
	g.complete_night()
	await create_timer(5.0).timeout
	s.rival.state = "active"
	s.rival.meets = 3
	g.night_resolved = -1
	g.event_active = false
	s.tonight = "r_final"
	g.start_event()
	await shot("s06_rival_opgoer",0.6)
	for c in s.live_choices.duplicate():
		print("   FINAL ", c.label, ": ", await c.win.call())
		if c.has("lose"): print("   FINAL lose ", c.label, ": ", await c.lose.call())
	s.hide_card()
	g.complete_night()
	await create_timer(4.0).timeout
	print("V57_OK")
	quit()
