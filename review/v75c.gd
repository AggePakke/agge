extends SceneTree
# v75c: the storm is seen two days ahead, can be prepared for, and each thing
# left undone costs its own thing. Also: the passenger's watch offer and the
# right shelf saying what is really on it.
var g
var dir := ""
var ok := true
func shot(n):
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	if dir != "": root.get_texture().get_image().save_png(dir.path_join(n+".png"))
func _initialize():
	create_timer(300.0).timeout.connect(func(): print("V75C_TIMEOUT"); quit(1))
	call_deferred("run")
func night(g, prep: bool) -> String:
	var s = g.survival
	var ga = s.gale
	ga.reset()
	g.day = 9
	var lines := []
	OS.set_environment("STILL_HERE_GALE","2")
	ga.morning(lines)
	OS.set_environment("STILL_HERE_GALE","")
	if ga.day != 11: print("V75C day ",ga.day); ok = false
	if lines.is_empty(): print("V75C no sign two days out"); ok = false
	g.day = 10
	lines = []
	ga.morning(lines)
	if lines.is_empty() or not "west" in " ".join(lines): print("V75C no sign the day before ",lines); ok = false
	if not "tomorrow night" in ga.radio_line(): print("V75C radio ",ga.radio_line()); ok = false
	g.day = 11
	lines = []
	ga.morning(lines)
	if s.seasons.weather != "storm": print("V75C weather ",s.seasons.weather); ok = false
	g.energy = 4
	g.tape = 2
	s.reinforced_night = -1
	s.place.kind = "lake"
	if prep:
		g.clear_choices()
		s.jobs.tools_menu()
		var labels := []
		for b in g.choices.get_children(): labels.append(b.text)
		if not "Tie the camper down · 1 daylight" in labels: print("V75C no tie ",labels); ok = false
		ga.tie()
		ga.tape_hatch()
		g.tape = 1
		s.jobs.reinforce()
	var water_before: int = g.water
	s.tonight = "fred"
	await s.start_night()
	await create_timer(0.4).timeout
	if s.current_event != "gale": print("V75C event ",s.current_event); ok = false
	await shot("c_storm_card" + ("_prep" if prep else ""))
	var hold = null
	for c in s.live_choices: if c.get("label","") == "Hold on": hold = c
	if hold == null: print("V75C no hold"); ok = false; return ""
	await s.pick(hold)
	await create_timer(0.3).timeout
	var txt: String = s.card_body.text if s.get("card_body") != null else g.message.text
	await shot("c_storm_after" + ("_prep" if prep else ""))
	if not prep and g.water >= water_before: print("V75C water not lost"); ok = false
	s.continue_night()
	await create_timer(0.3).timeout
	return txt
func run():
	dir = OS.get_environment("STILL_HERE_REVIEW_DIR")
	if dir != "": DirAccess.make_dir_recursive_absolute(dir)
	g = load("res://main.tscn").instantiate(); root.add_child(g)
	await create_timer(1.0).timeout
	var s = g.survival
	g.water = 12
	var a := await night(g,true)
	print("V75C prepared: ",a)
	g.health = 100
	g.water = 12
	g.event_active = false
	s.card.visible = false
	var b := await night(g,false)
	print("V75C bare: ",b)
	# The watch offer: never without trust, often after a day spent together.
	s.passenger = {"name":"Ruth","trust":60}
	var offers := 0
	for i in 200:
		g.day = 100 + i
		s.talk_paid_day = g.day
		if s.evening.offer_watch(): offers += 1
	var lone := 0
	for i in 200:
		g.day = 400 + i
		if s.evening.offer_watch(): lone += 1
	print("V75C watch offers after talk ",offers,"/200, without ",lone,"/200")
	if offers < 90 or lone > 50 or lone < 5: ok = false
	s.passenger = {"name":"Ruth","trust":10}
	g.day = 900
	if s.evening.offer_watch(): print("V75C offer at low trust"); ok = false
	s.passenger = {}
	print("V75C shelf: ",g.right_shelf_words())
	print("V75C_OK" if ok else "V75C_FAIL")
	quit(0)
