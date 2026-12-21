extends SceneTree
# v74d: passengers part 2. A disagreement, the packed bag and the one day you
# get to change their mind, and trip stories told through trait and weakness.
var g
var dir := ""
func shot(n):
	await RenderingServer.frame_post_draw
	if dir != "": root.get_texture().get_image().save_png(dir.path_join(n+".png"))
func _initialize():
	create_timer(180.0).timeout.connect(func(): print("V74D_TIMEOUT"); quit(1))
	call_deferred("run")
func labels() -> Array:
	var out := []
	for b in g.choices.get_children(): if b is Button: out.append(b.text)
	return out
func press(t: String) -> bool:
	for b in g.choices.get_children():
		if b is Button and b.text.begins_with(t) and not b.disabled:
			b.pressed.emit(); return true
	return false
func fresh(i: int, trust: int):
	var s = g.survival
	s.passenger = s.person(i)
	s.passenger.trust = trust
	s.passenger.aboard = 3
	s.passenger.liar = false
	s.passenger.infection = 0
	s.passenger.bitten = false
	s.set_seat()
func run():
	dir = OS.get_environment("STILL_HERE_REVIEW_DIR")
	if dir != "": DirAccess.make_dir_recursive_absolute(dir)
	g = load("res://main.tscn").instantiate(); root.add_child(g)
	await create_timer(1.0).timeout
	var s = g.survival
	var c = g.company
	c.s = s
	var ok := true
	g.water = 10; g.food = 5; g.energy = 4
	# 1. A disagreement.
	fresh(3,45)  # Jun, short fuse
	g.clear_choices()
	c.conflict()
	print("V74D conflict: ",g.message.text," ",labels())
	if labels().size() != 2: ok = false
	await create_timer(0.3).timeout
	await shot("conflict")
	var t0: int = s.passenger.trust
	press("Say no")
	print("V74D said no: ",g.message.text," trust ",t0,"->",s.passenger.trust)
	if s.passenger.trust != t0-8: ok = false
	# 2. The packed bag.
	fresh(1,0)
	g.day = 12
	var lines := []
	s.overnight_passenger(lines)
	print("V74D night: ",lines)
	if s.passenger.is_empty() or not c.leaving(): print("V74D no last chance"); ok = false
	g.message.text = "\n".join(lines)
	await create_timer(0.3).timeout
	await shot("bag_by_door")
	s.passenger_menu()
	print("V74D menu: ",g.message.text," ",labels())
	await create_timer(0.3).timeout
	await shot("last_chance")
	press("Give them your share")
	print("V74D stayed: ",g.message.text," trust ",s.passenger.trust)
	if c.leaving() or s.passenger.trust < 20: ok = false
	# ...and if you ignore it, they go.
	fresh(2,0)
	g.day = 20
	lines = []; s.overnight_passenger(lines)
	g.day = 21
	lines = []; s.overnight_passenger(lines)
	print("V74D ignored: ",lines)
	if not s.passenger.is_empty(): print("V74D still here"); ok = false
	# 3. Trip stories for every person.
	for i in s.ROSTER.size():
		fresh(i,60)
		var st: String = ""
		for k in 8:
			st = c.trip_story(s.passenger)
			if st != "": break
		print("V74D trip ",s.passenger.name,": ",st)
		if st == "": ok = false
	print("V74D_OK" if ok else "V74D_FAIL")
	quit(0 if ok else 1)
