extends SceneTree
# v0.97, headless: a fright waits for what you do, none comes twice in a run,
# safe habits break once, the setting turns it off, and the stories are spread.
var g
var bad := 0
func check(ok: bool, what: String) -> void:
	if ok: return
	bad += 1
	print("BAD ",what)

func clicker(yes: bool) -> void:
	while g.has_meta("clicking"):
		await create_timer(0.4).timeout
		var b: Array = g.choices.get_children().filter(func(c): return c is Button and c.visible and not c.is_queued_for_deletion())
		if b.size() == 2: b[0 if yes else 1].pressed.emit()

func _initialize() -> void:
	g = load("res://main.tscn").instantiate()
	root.add_child(g)
	await create_timer(1.0).timeout
	if g.looking_forward: g.turn_seat()
	await create_timer(0.8).timeout
	var s = g.survival
	var kit = g.scares()
	var d = g.director
	s.no_cues = true
	g.toggle_night()
	g.stage.set_lantern(true)
	s.current_event = "fred"
	g.event_active = true
	for yes in [true,false]:
		d.reset()
		g.day = 5
		g.set_meta("clicking",true)
		clicker(yes)
		var before: int = 0
		for k in 13:
			g.day += 2
			s.night_notes.clear()
			var t0: float = Time.get_ticks_msec()
			await kit.night()
			print("  night ",k," ",kit.last_way," ",int(Time.get_ticks_msec()-t0),"ms")
			check(not g.animation_busy and g.detail_mode == "" and not g.nightfall.hold and g.nightfall.snuff >= 1.0,"didn't let go")
			if d.used.size() == before: print("  day %d nothing jumped: %s" % [g.day,s.night_notes])
			before = d.used.size()
		g.remove_meta("clicking")
		print("yes " if yes else "no  ",d.used," habits ",d.habits," broken ",d.broken)
		if yes: check(d.used.size() == 12,"twelve ways, each once")
		else: check(d.used.size() <= 1,"it came although you stayed down")
		await create_timer(0.6).timeout
	# The awake night: shutting your eyes, and the match.
	for what in ["shut","match"]:
		d.reset()
		g.day = 20
		var failed := 0
		for k in 30:
			g.day += 1
			if d.habit(what): failed += 1
		check(failed == 1,"%s broke %d times" % [what,failed])
	g.pause_menu.fright = 0
	check(not d.ok("jump",9.0) and not d.ok("vigil",9.0) and not d.habit("hide"),"off is not off")
	g.pause_menu.fright = 2
	# Forty runs of forty days: how the stories lie.
	s.no_cues = false
	var nights := {}
	var close := 0
	var total := 0
	var finished := 0
	for r in 40:
		d.reset()
		g.haunt.reset()
		g.tales.reset()
		s.story.neighbour = "gave"
		s.current_event = ""
		var last := -9
		for day in range(2,41):
			g.day = day
			var e: String = s.lie_awake(["fred","stille","vandrere","ulv","regn","hjort","storm","dyr"][randi()%8])
			if e == "t_count":
				g.tales.last_night = day
				g.haunt.after(g.haunt.stage)
			elif e in g.tales.IDS:
				g.tales.last_night = day
				g.tales.after(e,g.tales.stage)
			if e.begins_with("t_"):
				nights[e] = int(nights.get(e,0))+1
				total += 1
				if day-last < 2: close += 1
				last = day
		finished += g.tales.done.size()
	print("per run: ",total/40.0," waking nights, ",finished/40.0," new stories told to the end; back to back ",close," ",nights)
	check(total/40.0 < 20.0,"too many")
	check(finished/40.0 >= 1.5,"too few stories")
	print("FRIGHTS_OK" if bad == 0 else "FRIGHTS_BAD %d" % bad)
	quit()
