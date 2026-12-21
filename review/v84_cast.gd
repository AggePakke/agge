extends SceneTree
# v84: the twelve new people. Texts complete, voices made, everyone knocks,
# sits and talks. Pictures go to STILL_HERE_REVIEW_DIR. ONLY=id,id for some.
const Who := preload("res://characters.gd")
var g
var dir := OS.get_environment("STILL_HERE_REVIEW_DIR")
var ok := true
func bad(t: String) -> void:
	print("V84 ",t)
	ok = false
func _initialize() -> void:
	create_timer(250.0).timeout.connect(func(): print("V84_TIMEOUT"); quit(1))
	call_deferred("run")
func shot(n: String) -> void:
	if dir == "": return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(dir.path_join(n+".png"))
func run() -> void:
	if dir != "": DirAccess.make_dir_recursive_absolute(dir)
	g = load("res://main.tscn").instantiate()
	root.add_child(g)
	await create_timer(1.0).timeout
	var s = g.survival
	s.no_cues = true
	var keys: Array = Who.LINES.dewey.keys().filter(func(k): return k != "empty_fridge")
	for id in Who.LINES:
		for k in keys:
			if not Who.has(id,k): bad("%s has no line for %s" % [id,k])
		for k in Who.LINES[id]:
			var l = Who.LINES[id][k]
			for t in (l if l is Array else [l]):
				if (str(t).count("%") == 1) != (k in ["want","ask","gift"]): bad("%s %s: gap wrong" % [id,k])
				if str(t).count("\"") % 2: bad("%s %s: quotes" % [id,k])
		for d in [Who.PERSONAL,Who.THREAD,Who.BOND,Who.VOICES,s.people.OWN,s.GIFTS,s.cast.FIGURES]:
			if not d.has(id): bad("%s is missing somewhere" % id)
	if Who.fill("%s. Yo.","some music") != "Some music. Yo." or Who.fill("Got %s?","some music") != "Got some music?": bad("fill")
	for id in Who.VOICES:
		for w in g.voices.voice(id):
			if w.data.size() < 1000: bad("voice "+id)
	if g.looking_forward: g.turn_seat()
	await create_timer(0.9).timeout
	var only := OS.get_environment("ONLY").split(",",false)
	for i in s.ROSTER.size():
		var id: String = s.ROSTER[i].id
		if not Who.LINES.has(id) or (not only.is_empty() and not id in only): continue
		if not s.has_picture(i): bad("no door picture: "+id)
		var p: Dictionary = s.person(i)
		p.merge({"bitten":false,"wound":"","liar":false,"ride":"follow","trust":65,"infection":0,"aboard":2},true)
		s.passenger = {}
		s.visitor = p
		g.open_peephole()
		await create_timer(2.6).timeout
		await shot("door_"+id)
		var before: int = g.voices.spoken
		s.ask_who()
		if g.voices.spoken != before + 1: bad("silent at the door: "+id)
		await create_timer(2.4).timeout
		await shot("who_"+id)
		s.ask_need(); s.ask_bite(); s.look_closer()
		s.invite()
		if g.detail_mode != "": g.close_detail(true)
		g.clear_choices()
		await create_timer(0.8).timeout
		if s.passenger.get("id","") != id: bad("not aboard: "+id)
		s.passenger.wound = ""
		s.passenger.trust = 65
		s.set_seat()
		if not s.cast.visible(): bad("no figure: "+id)
		await shot("seat_"+id)
		g.open_passenger_view()
		await create_timer(1.0).timeout
		s.talks_today = 0
		s.satiety = 80
		s.mood = 60
		s.talk_feelings()
		if not str(s.passenger.name) in g.message.text: bad("no answer: "+id)
		await shot("talk_"+id)
		for t in ["talk_story","talk_need","talk_bite","talk_meal"]:
			s.talks_today = 0
			s.call(t)
		s.help_day = -1
		s.passenger.trust = 90
		s.ask_help()
		if g.message.text.contains("%"): bad("raw text: "+g.message.text)
		for q in s.ROSTER:
			if q.id != id and RegEx.create_from_string("\\b%s\\b" % q.name).search(g.message.text) != null: bad("%s is called %s: %s" % [id,q.name,g.message.text])
		print("V84 help ",g.message.text)
		for k in 6:
			s.passenger.gift_day = -9
			s.passenger.flaw_day = -9
			for t in [g.company.gift(),g.company.flaw(),g.company.mood_line(),g.company.evening_line()]:
				if str(t).contains("%"): bad("raw text: "+str(t))
		g.close_detail(true)
		g.clear_choices()
		await create_timer(0.5).timeout
	print("V84_CAST_OK" if ok else "V84_CAST_FAIL")
	quit(0 if ok else 1)
