extends SceneTree
# v69g: Agge's gameplay ideas. Road hazards, the dead man's map, the mother
# and boy, a trade by the shape of the bag, the fever, food on the road for
# the horde, storm and fog, pasts, mutations, this week's road, the rival's
# note, condensation on the rear window.
var out := ""
func _initialize() -> void:
	out = OS.get_environment("STILL_HERE_REVIEW_DIR")
	if out.is_empty(): out = "/tmp/v69g"
	DirAccess.make_dir_recursive_absolute(out)
	create_timer(120.0).timeout.connect(func(): quit(1))
	call_deferred("run")

func shot(g, name: String) -> void:
	await create_timer(0.5).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join(name))

func run() -> void:
	var g = load("res://main.tscn").instantiate()
	root.add_child(g)
	await create_timer(0.8).timeout
	var s = g.survival
	var side = s.ev.side
	s.no_cues = true
	# Hazard: every answer resolves.
	for k in side.HAZARDS:
		for f in ["brake","swerve","through"]:
			g.health = 100
			var r: String = side.call(f,k)
			assert(r != "")
	side.hazard()
	assert(s.live_choices.size() == 3)
	await shot(g,"g01_hazard.png")
	s.hide_card()
	# The dead man's map.
	side.dead_map()
	var r1 = await s.live_choices[0].win.call()
	assert(side.map_lead)
	s.hide_card()
	var went := false
	s.place.fork_card(func(): went = true)
	assert(s.card.visible)
	var body: String = s.card_body.text if "card_body" in s else ""
	await shot(g,"g02_map_fork.png")
	var picked := -1
	for i in 2:
		s.live_choices[i].win.call()
		if side.map_road: picked = i
		break
	side.map_road = true
	s.place.arrive()
	assert(not side.map_road)
	# The mother and the boy.
	g.water = 10
	side.mother()
	await shot(g,"g03_mother.png")
	s.live_choices[0].win.call()
	assert(side.owed_day > g.day)
	g.day = side.owed_day
	var lines := []
	for i in 10:
		side.owed_day = g.day
		side.morning(lines)
	assert(not lines.is_empty())
	s.hide_card()
	# A trade by the shape of the bag.
	g.food = 5
	side.bag_trade()
	assert(s.live_choices.size() == 2)
	await shot(g,"g04_bag.png")
	s.live_choices[0].win.call()
	s.hide_card()
	# The fever.
	var p: Dictionary = s.person(1)
	p.aboard = 5
	p.trust = 50
	s.passenger = p
	s.give("medicine",1)
	var pool := []
	side.sick_seen = -99
	side.camp_pool(pool)
	assert("sick_p" in pool)
	side.sick_passenger()
	await shot(g,"g05_fever.png")
	var med: int = s.amount("medicine")
	s.live_choices[0].win.call()
	assert(int(s.passenger.trust) > 50)
	s.hide_card()
	# Food on the road behind.
	s.horde.active = true
	s.horde.dist = 2
	g.food = 3
	assert(side.lure_ok())
	side.lure()
	assert(s.horde.dist == 3 and g.food == 2)
	assert(not side.lure_ok())
	# Storm and fog.
	s.seasons.weather = "storm"
	var c0: int = s.jobs.drive_cost()
	s.seasons.weather = "clear"
	assert(c0 > s.jobs.drive_cost())
	# Pasts, mutations, this week.
	var runs = preload("res://runs.gd")
	var seen := {}
	var mut := 0
	for i in 400:
		seen[runs.past_for(i)[0]] = true
		if not runs.mutation_for(i).is_empty(): mut += 1
	assert(seen.size() == 3)
	assert(mut > 15 and mut < 80)
	s.mode = "weekly"
	s.passenger = {}
	s.visitor = s.new_visitor()
	if str(runs.week_rule()[0]) == "alone":
		s.invite()
		assert(s.passenger.is_empty())
	s.mode = "normal"
	s.past = "nurse"
	s.mutation = "no_radio"
	var line: String = s.apply_start()
	assert(line.contains("nurse") and line.contains("static"))
	assert(s.keep.stations() == 0)
	s.mutation = ""
	# The rival's page under the wiper.
	s.rival.state = "active"
	s.rival.who = {"name":"Dale"}
	s.rival.next_day = g.day
	var rl := []
	s.rival.morning(rl)
	assert(s.rival.note_node != null and not rl.is_empty())
	g.peek_frame([Vector3(0.1,1.72,2.72),Vector3(-0.2,1.5,5.4),62.0])
	await shot(g,"g06_rival_note.png")
	g.end_peek()
	# Condensation.
	s.seasons.winter = true
	for i in 20:
		g.ambience.condensation()
		if g.ambience.mist_day == g.day: break
	assert(g.ambience.mist_day == g.day)
	g.energy = s.day_len
	await create_timer(0.3).timeout
	assert(g.ambience.mist.visible)
	g.peek_frame(g.nightfx.FOCUS["rear"])
	await shot(g,"g07_mist.png")
	g.end_peek()
	print("V69G_OK")
	quit(0)
