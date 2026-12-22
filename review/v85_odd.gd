extends SceneTree
# v85: what the strange passengers do. Every deed can be told and costs what it
# says; every one who stands in the aisle at night is really there, and is back
# on the bench afterwards. Pictures in STILL_HERE_REVIEW_DIR. ONLY=id,id.
var g
var dir := OS.get_environment("STILL_HERE_REVIEW_DIR")
var ok := true
func bad(t: String) -> void:
	print("V85 ",t)
	ok = false
func _initialize() -> void:
	create_timer(280.0).timeout.connect(func(): print("V85_TIMEOUT"); quit(1))
	call_deferred("run")
func shot(n: String) -> void:
	if dir == "": return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(dir.path_join(n+".png"))
func board(id: String) -> void:
	var s = g.survival
	for i in s.ROSTER.size():
		if s.ROSTER[i].id != id: continue
		var p: Dictionary = s.person(i)
		p.merge({"bitten":false,"wound":"","liar":false,"trust":60,"infection":0,"aboard":3},true)
		s.passenger = p
	s.set_seat()
func run() -> void:
	if dir != "": DirAccess.make_dir_recursive_absolute(dir)
	g = load("res://main.tscn").instantiate()
	root.add_child(g)
	await create_timer(1.0).timeout
	var s = g.survival
	var o = g.odd
	if g.looking_forward: g.turn_seat()
	await create_timer(0.9).timeout
	for id in o.DEEDS:
		board(id)
		if s.passenger.get("id","") != id: bad("not aboard "+id)
		if not o.DARK.has(id): bad("no dark deed: "+id)
		for d in o.DEEDS[id] + [o.DARK[id]]:
			if str(d[0]).count("\"") % 2: bad("quotes: "+d[0])
			for k in d[1]:
				if not k in ["mood","trust","health"] and not s.ITEM_NAMES.has(k): bad("unknown thing "+k)
			for k in ["food","water","batteries","tape","medicine","scrap"]:
				if s.amount(k) < 2: s.give(k,2)
			g.health = 60
			s.mood = 60
			var before := {}
			for k in d[1]:
				before[k] = s.amount(k) if s.ITEM_NAMES.has(k) else 0
			o.apply(d[1])
			for k in d[1]:
				if s.ITEM_NAMES.has(k) and int(d[1][k]) < 0 and s.amount(k) != before[k] + int(d[1][k]): bad("%s %s wrong" % [id,k])
			if d[1].has("health") and g.health != 60 + int(d[1].health): bad("health "+id)
		g.health = 20
		s.passenger.trust = 10
		for k in 6:
			o.last_deed = ""
			var said: String = o.deed(id,true)
			if g.health < 20: bad("too hard: "+said)
	g.health = 80
	board("raven")
	for e in ["vandrere","fred"]:
		o.saw_day = -9
		s.tonight = e
		if o.sees() == "": bad("Raven is silent about "+e)
	# The real night, from lying down to the morning line.
	var only := OS.get_environment("ONLY").split(",",false)
	var n := 0
	for id in o.STANDS:
		if not only.is_empty() and not id in only: continue
		if g.night: g.toggle_night()
		s.hide_card()
		g.clear_choices()
		g.event_active = false
		s.night_phase = ""
		board(id)
		n += 1
		g.day = 6 + n*9
		s.horde.active = false
		s.tonight = "fred"
		s.noise = 0
		s.stay_nights = 0
		s.last_stop = -1
		s.passenger.trust = 5
		s.no_cues = false
		var found := false
		for k in 60:
			g.director.reset(); g.director.rng.seed = k
			if o.stands_tonight("fred"):
				g.director.reset(); g.director.rng.seed = k
				found = true
				break
		if not found: bad("never stands: "+id)
		if OS.get_environment("WAY") != "": o.way = (o.WAYS.find(OS.get_environment("WAY"))+o.WAYS.size()-1) % o.WAYS.size()
		s.start_night()
		var there := false
		var near := false
		for k in 80:
			await create_timer(0.25).timeout
			var at: Vector3 = s.cast.node.global_position
			if g.nightfall.hold and at.y > -1.0 and absf(at.x - s.cast.SOFA_EDGE.x) > 0.05: there = true
			if there and at.z > 1.0: near = true
			if g.nightfall.hold and k%2 == 0: await shot("%s_%02d" % [id,k])
			if there and s.night_phase == "choose" and s.card.visible: break
		await create_timer(1.0).timeout
		await shot(id+"_after")
		if not there or not near: bad("not standing: %s %s" % [id,s.current_event])
		if absf(s.cast.node.global_position.x - s.cast.SOFA_EDGE.x) > 0.05: bad("not back: "+id)
		if g.pov.playing or g.nightfall.hold: bad("the night didn't let go: "+id)
		print("V85 way ",o.WAYS[o.way])
		var lines := []
		o.overnight(lines)
		if lines.size() != 1 or not str(s.passenger.name) in str(lines[0]): bad("no morning line: "+id)
	print("V85_ODD_OK" if ok else "V85_ODD_FAIL")
	quit(0 if ok else 1)
