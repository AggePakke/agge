extends SceneTree
# v0.98: every version of every night: that it can be told apart (heading), how
# many answers can really be given, and that each one works, won and lost.
# PART=1/3. With a screen, SHOW=lys:1,... takes a picture.
var g
var bad := 0
func _initialize() -> void:
	root.size = Vector2i(1280,720)
	g = load("res://main.tscn").instantiate()
	root.add_child(g)
	await create_timer(0.8).timeout
	var s = g.survival
	if g.looking_forward: g.turn_seat()
	await create_timer(0.9).timeout
	var screen := DisplayServer.get_name() != "headless"
	s.no_cues = not screen
	var jobs := []
	if screen: jobs = Array(OS.get_environment("SHOW").split(",",false))
	else:
		for e in ["lys","raab","skud","radiostemme","vildsvin","storm","tag","under","vindue","tyv","bil","roeg","ulv","rotter","hund","vandrere","soevnloes","m_woman2","l_ice","l_herd","dyr","kulde","hagl"]:
			for v in int(s.nights.COUNT.get(e,1)): jobs.append("%s:%d" % [e,v])
		var part := OS.get_environment("PART").split("/",false)
		if part.size() == 2: jobs = jobs.filter(func(j): return jobs.find(j)%int(part[1]) == int(part[0])-1)
	var titles := {}
	for job in jobs:
		var id: String = job.split(":")[0]
		s.nights.forced = int(job.split(":")[1])
		g.day = 14
		g.health = 100
		g.food = 6
		g.water = 12
		g.tape = 2
		g.has_flashlight = true
		g.flashlight_uses = 3
		g.batteries = 2
		g.bandages = 2
		g.blankets = 2
		s.medicine = 2
		s.raw_meat = 2
		s.matches = 3
		s.jobs.fuel = 60
		s.jobs.wear = 10
		g.has_dog = id != "hund"
		g.has_cat = true
		s.gear.sync()
		s.noise = 0
		s.stay_nights = 0
		s.last_stop = -1
		for a in g.interactables:
			if a.get_meta("view","") in ["storage","cabin","","shelf_left"] and not a.get_meta("label","") in ["Passenger","Curtain","Bottles"]: a.visible = true
		g.night_resolved = -1
		g.event_active = false
		g.animation_busy = false
		s.tonight = id
		g.start_event()
		if screen:
			await create_timer(13.0).timeout
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("%s/%s.png" % [OS.get_environment("STILL_HERE_REVIEW_DIR"),job.replace(":","_")])
		await create_timer(0.3).timeout
		var t: String = s.card_title.text
		if titles.has(t):
			print("BAD same heading ",job," ",titles[t])
			bad += 1
		titles[t] = job
		var can := []
		for c in s.live_choices: can.append(str(c.label)+("(hidden)" if c.get("_hidden",false) else "")+("" if int(c.get("pct",-1)) < 0 else " %d" % int(c.pct)))
		var real: int = s.live_choices.filter(func(c): return not c.get("_hidden",false)).size()
		if s.nights.now != job and s.nights.COUNT.has(id):
			print("BAD version ",job," ",s.nights.now)
			bad += 1
		if real < 3:
			print("BAD few answers ",job)
			bad += 1
		print("%s | %s | %s" % [job,t," / ".join(can)])
		for c in s.live_choices.duplicate():
			if c.get("item","") == "Disposable camera": continue
			var one = await c.win.call()
			var two = await c.lose.call() if c.has("lose") else ""
			if OS.has_environment("TALK"): print("   ",c.label," + ",one," - ",two)
		s.hide_card()
		g.complete_night()
		s.morning_active = false
		g.event_active = false
		await create_timer(4.0).timeout
		g.close_detail(true)
	print("NIGHTS_OK" if bad == 0 else "NIGHTS_BAD %d" % bad)
	quit()
