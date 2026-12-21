extends SceneTree
# v72: the passenger's day. Every trait gift, every weakness, the bond and
# the road thread run without errors and never put a number in the text.
var g
var dir := ""
func shot(n):
	await RenderingServer.frame_post_draw
	if dir != "": root.get_texture().get_image().save_png(dir.path_join(n+".png"))
func _initialize():
	create_timer(240.0).timeout.connect(func(): print("V72_TIMEOUT"); quit(1))
	call_deferred("run")
func digits(t: String) -> bool:
	for ch in t: if ch >= "0" and ch <= "9": return true
	return false
func run():
	dir = OS.get_environment("STILL_HERE_REVIEW_DIR")
	if dir != "": DirAccess.make_dir_recursive_absolute(dir)
	g = load("res://main.tscn").instantiate(); root.add_child(g)
	await create_timer(1.0).timeout
	var s = g.survival
	var c = g.company
	c.s = s
	var ok := true
	var lines := 0
	for i in s.ROSTER.size():
		s.passenger = s.person(i)
		s.passenger.trust = 60
		s.passenger.aboard = 2
		s.passenger.story_step = 3
		s.passenger.liar = false
		s.passenger.infection = 0
		s.passenger.bitten = false
		s.set_seat()
		g.food = 6; g.water = 10; g.health = 70
		for f in [c.gift, c.flaw, c.mood_line, c.strain]:
			s.passenger.gift_day = -9; s.passenger.flaw_day = -9
			var t: String = f.call()
			lines += 1
			if t == "" or digits(t): print("V72 bad line ",s.passenger.name,": ",t); ok = false
		for b in 3:
			s.passenger.thread_day = -9
			s.passenger.trust = 90
			var t2: String = ""
			for k in 20:
				t2 = c.on_drive()
				if t2 != "": break
			if c.THREAD.has(str(s.passenger.id)) and t2 == "": print("V72 no thread beat ",s.passenger.name," ",b); ok = false
			if digits(t2): ok = false
		for ev in ["vandrere","stille","m_deer","fred"]:
			var ml := []
			c.morning(ml,ev)
			for l in ml:
				if digits(l): print("V72 digits ",l); ok = false
		var al: String = c.on_arrive()
		if digits(al): ok = false
		s.passenger.aboard = 5
		s.passenger.trust = 80
		s.passenger.bonded = false
		var bt: String = c.moment()
		if not s.passenger.get("bonded",false) or digits(bt): print("V72 bond failed ",s.passenger.name," ",bt); ok = false
	print("V72 lines checked ",lines)
	# The real thing: Frank on board, a calm afternoon, a moment arrives.
	s.passenger = s.person(8)
	s.passenger.trust = 55
	s.passenger.aboard = 1
	s.passenger.infection = 0
	s.passenger.bitten = false
	s.set_seat()
	g.clear_choices()
	c.enabled = true; c.checked = true
	c.clock = 0.0; c.next_at = 0.5
	await create_timer(1.5).timeout
	print("V72 moment: ",g.message.text)
	await shot("moment")
	print("V72_OK" if ok else "V72_FAIL")
	quit(0 if ok else 1)
