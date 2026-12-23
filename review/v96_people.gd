extends SceneTree
# v0.96: every passenger: what they bring, what they can do, when it comes
# back, and how often what they hold out in the night is right. PEOPLE_OK.
var g
var s
var bad := 0

func check(ok: bool, what: String) -> void:
	if ok: return
	bad += 1
	print("FAIL ",what)

func index(id: String) -> int:
	for i in s.ROSTER.size():
		if str(s.ROSTER[i].id) == id: return i
	return -1

func board(id: String) -> Dictionary:
	s.passenger = {}
	s.visitor = s.person(index(id))
	s.visitor.liar = false
	s.visitor.bitten = false
	s.visitor.ride = "follow"
	s.invite()
	return s.passenger

func bare() -> void:
	for a in g.interactables:
		if is_instance_valid(a) and str(a.get_meta("label","")) in ["Jumper cables","Flashlight","Patch kit","Water filter","Pocketknife","Pot","Enamel mug","Cutting board","Binoculars","Wool socks","Radio","Flare","Hand saw","Rope","Crowbar","Snare","Hatchet","Lantern","Fishing rod","Water bladder"]: a.visible = false
	g.has_flashlight = false
	s.charm = false
	for id in ["tape","bandages","batteries","blankets","medicine","medkit","matches","raw_meat","wood","bottle","scrap","food"]: s.give(id,-99)

func _initialize() -> void:
	g = load("res://main.tscn").instantiate()
	root.add_child(g)
	await create_timer(0.6).timeout
	s = g.survival
	s.no_cues = true
	g.day = 12
	var T: Dictionary = s.talents.T
	check(T.size() == 21,"21 people, not %d" % T.size())
	var pool := 0
	for i in s.ROSTER.size():
		if s.roster_ok(i):
			pool += 1
			check(T.has(s.ROSTER[i].id),"nothing for "+str(s.ROSTER[i].id))
	print("in the pool: ",pool)
	# ---- what they bring
	var got := 0
	var none := 0
	for id in T:
		var seen := {}
		for k in 40:
			bare()
			var p := board(id)
			if p.get("empty_handed",false): none += 1
			else:
				got += 1
				check(p.has("gave"),"%s gave nothing" % id)
				check(str(p.get("gave","")) in T[id].gifts,"%s gave %s" % [id,p.get("gave","")])
				seen[p.get("gave","")] = true
		check(seen.size() == 3,"%s only ever brings %s" % [id,seen.keys()])
	print("gifts %d%%" % (100*got/(got+none)))
	# ---- what they can do
	for id in T:
		bare()
		var p := board(id)
		var t: Dictionary = T[id]
		p.trust = 60
		for k in ["food","matches","scrap","wood","batteries"]: s.give(k,4)
		g.health = 50
		s.wound = 1
		s.satiety = 40
		s.jobs.wear = 60
		g.energy = 1
		g.night = false
		s.talents.braced_until = -1
		check(s.talents.ready(),"%s should be ready" % id)
		if str(t.get("act","")) != "" and id != "dale":
			check(s.talents.useful(),"%s should be useful" % id)
			g.message.text = ""
			await s.talents.use()
			if id == "tiny": await s.talents.trade(s.talents.trades[0])
			print("%s: %s" % [id,g.message.text])
			check(g.message.text != "","%s says nothing" % id)
			check(not s.talents.ready(),"%s has no wait" % id)
			var n := 0
			while not s.talents.ready() and n < 9:
				g.day += 1
				n += 1
			check(n == int(t.every),"%s waits %d days, not %d" % [id,n,int(t.every)])
		elif int(t.every) == 0:
			s.sick = 2
			var lines := []
			var w := [s.wood,g.water]
			g.water = 5
			s.talents.morning(lines)
			print("%s: always. %s wood %+d water %+d sick %d" % [id,lines,s.wood-w[0],g.water-5,s.sick])
	# ---- a liar
	var l := board("casey")
	l.liar = true
	s.jobs.wear = 70
	await s.talents.use()
	check(l.get("liar_known",false) and s.jobs.wear == 70,"the liar did it anyway")
	# ---- at the fork
	board("henning").trust = 60
	print("fork:",s.talents.fork(["lake","woods"]))
	# ---- in the night
	for id in ["kenzie","vince","brock","raven","winnie"]:
		var right := 0
		var wrong := 0
		var takes := 0
		for k in 60:
			bare()
			for lab in ["Rope","Flare","Hatchet","Fishing rod","Enamel mug"]:
				var a = s.gear.area_for(lab)
				if a != null: a.visible = true
			s.gear.uses["Flare"] = 1
			for r in ["tape","matches","food"]: s.give(r,2)
			var p := board(id)
			p.trust = 60
			if k % 2: p.talent_day = g.day
			g.energy = 3
			g.health = 100
			g.night_resolved = -1
			g.event_active = false
			g.animation_busy = false
			s.tonight = "vandrere" if id != "raven" else "vindue"
			g.start_event()
			await process_frame
			await process_frame
			for area in s.prepared:
				for c in s.prepared[area]:
					if c.get("talent",false):
						takes += 1
						if k < 3: print("  ",id," takes it: ",await c.win.call())
					elif c.get("held",false):
						if c.held_right: right += 1
						else: wrong += 1
						if right+wrong < 4: print("  ",g.message.text)
			s.hide_card()
			check(s.cast.held == null,"still holding")
			g.complete_night()
			s.morning_active = false
			g.event_active = false
			g.close_detail(true)
		print("%s: right %d wrong %d takes over %d" % [id,right,wrong,takes])
		if id == "vince": check(wrong == 0,"Vince was wrong")
	print("PEOPLE_OK" if bad == 0 else "PEOPLE_BAD %d" % bad)
	quit()
