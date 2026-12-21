extends SceneTree
# v57 review: wounds in the peephole, liars, hard choices about people.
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
	s.no_cues = true
	g.bandages = 2
	# Wounds: one bitten, one not, on different spots.
	var n := 0
	for spot in ["arm","shoulder","neck","face"]:
		var v: Dictionary = s.person(n % s.ROSTER.size())
		v.bitten = spot in ["arm","neck"]
		v.wound = spot
		v.wound_style = "bandage" if n % 2 == 0 else "blood"
		v.pose = "stand"
		s.visitor = v
		g.open_peephole()
		await shot("p0%d_wound_%s" % [n+1,spot],0.6)
		s.look_closer()
		print("LOOK ", spot, " bitten=", v.bitten, ": ", g.message.text)
		s.ask_bite()
		print("ASK  ", g.message.text)
		var has_check := false
		for b in g.choices.get_children():
			if b is Button and b.text.begins_with("Check the wound"): has_check = true
		assert(has_check)
		s.people.check_wound()
		print("CHECK ", g.message.text, " confessed=", v.confessed)
		if n == 0: await shot("p05_wound_checked",0.4)
		g.close_detail(true)
		s.visitor = {}
		n += 1
	# Liars: tell at the door, exposed once aboard.
	var liar: Dictionary = s.person(0)
	liar.liar = true
	liar.bitten = false
	liar.asked_who = true
	var tells := 0
	for i in 20:
		if s.people.liar_tell(liar) != "": tells += 1
	print("LIAR tells ", tells, "/20")
	assert(tells > 0)
	s.visitor = liar
	s.invite()
	assert(not s.has_trait("nurse"))
	s.passenger.aboard = 3
	var lines := []
	for i in 10:
		s.people.overnight(lines)
	print("LIAR ", lines)
	assert(s.passenger.liar_known)
	# Hard choices.
	for id in ["p_mother","p_hoard","p_fever","p_arc"]:
		for k in 3:
			g.food = 6
			g.water = 10
			s.medicine = 1
			if s.passenger.is_empty():
				var p: Dictionary = s.person(2)
				p.bitten = false
				s.visitor = p
				s.invite()
			s.passenger.hoarded = false
			s.passenger.fevered = false
			s.result_title = ""
			g.event_active = true
			s.people.start(id,false)
			if k == 0: await shot("p06_%s" % id,0.4)
			var c = s.live_choices[k]
			print("EV ", id, " -> ", c.label)
			await s.pick(c)
			print("   ", s.card_body.text)
			s.continue_night()
	print("PEOPLE_OK")
	quit()
