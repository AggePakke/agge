extends SceneTree
# v0.91: what comes when. Headless. Draws thousands of nights and checks the
# order, the winter, the jobs of the first six days and what they cost.
var g
var bad := 0
func check(ok: bool, what: String) -> void:
	if ok: return
	bad += 1
	print("PACE_FAIL ",what)
func rider(s) -> Dictionary:
	var p: Dictionary = s.person(3)
	p.merge({"bitten":false,"wound":"","liar":false,"trust":60,"infection":0,"aboard":1},true)
	return p
func _initialize() -> void: call_deferred("run")
func run() -> void:
	g = load("res://main.tscn").instantiate()
	root.add_child(g)
	await process_frame
	await process_frame
	var s = g.survival
	s.no_cues = true
	var P = s.pace
	# Every night of forty, in autumn and in winter.
	var first := {}
	for day in range(1,41):
		for winter in [false,true]:
			g.day = day
			s.seasons.winter = winter
			g.food = 5
			for i in 150:
				var e: String = s.pick_tonight()
				check(P.night_open(e) or e in ["r_door","r_final","skaenderi","forvandling"],"night %d winter=%s drew %s" % [day,winter,e])
				if not winter and not first.has(e): first[e] = day
				if not winter: check(not e in P.WINTER_ONLY,"%s without winter" % e)
	var order := first.keys()
	order.sort_custom(func(a,b): return first[a] < first[b])
	var line := ""
	for e in order: line += "%s:%d " % [e,first[e]]
	print("ORDER ",line)
	s.seasons.winter = false
	# A new player's six days. After six, nothing is held back.
	P.asked = true
	P.easing = true
	s.jobs.wear = 10
	for day in range(1,8):
		g.day = day
		var open := []
		for j in P.JOB_FROM:
			if P.job_open(j): open.append(j)
		print("DAY%d %s" % [day,", ".join(open)])
		if day >= 6: check(open.size() == P.JOB_FROM.size(),"day %d still holds something back" % day)
	g.day = 1
	g.food = 0
	check(P.job_open("fish"),"fishing locked while the fridge is empty")
	g.food = 5
	P.easing = false
	check(P.job_open("send"),"somebody who has played before is held back")
	# The first two nights can't end it, the third can.
	g.night = true
	g.day = 2
	g.health = 0
	check(P.spare(),"night two can kill")
	g.day = 3
	check(not P.spare(),"night three can't kill")
	g.night = false
	g.health = 100
	# What things cost.
	g.day = 9
	for lab in ["Hatchet","Pocketknife","Bucket","Pot","Tool roll"]:
		var a = s.gear.area_for(lab)
		if a != null: a.visible = true
	s.place.stock.merge({"wood":8,"game":2,"wreck":20,"rooms":["barn","kitchen"]},true)
	var o = g.outdoor
	if not o.built: o.build()
	var costs := []
	for one in [["wreck",func(): s.jobs.strip_wreck(),3],["hunt",func(): s.jobs.hunt(),3],["room",func(): o.search_room("barn"),2],["afternoon",func(): s.jobs.afternoon(),2],["chop",func(): o.cut_wood(o.branch_areas[0],"Hatchet"),2],["sticks",func(): o.gather_sticks(o.branch_areas[0]),1]]:
		g.energy = 6
		g.health = 100
		s.wood = 0
		s.passenger = rider(s) if one[0] == "afternoon" else {}
		s.jobs.afternoon_day = -1
		one[1].call()
		costs.append("%s %d" % [one[0],6-g.energy])
		check(6-g.energy == one[2],"%s cost %d, not %d" % [one[0],6-g.energy,one[2]])
	print("COSTS ",costs)
	# Repairs come in three sizes and the percent follows.
	for r in s.jobs.REPAIRS:
		s.jobs.wear = 90
		s.jobs.repaired(r,true)
		print("REPAIR %d daylight: 10%% to %d%%" % [r[1],s.jobs.condition()])
	s.jobs.wear = 100
	check(s.jobs.condition() == 0 and not s.jobs.can_drive(),"at nothing it still starts")
	# No button may say what you could win or lose.
	var c := {"label":"Fight it","pct":50,"win":func(): return "","lose":func(): return "","hint":"Takes 2 daylight"}
	check(s.daylight_tag(c,"Fight it").contains("2 daylight"),"the price is missing")
	print("PACE_OK" if bad == 0 else "PACE_BAD %d" % bad)
	quit(0 if bad == 0 else 1)
