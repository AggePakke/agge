extends SceneTree
# Still Here v45: balance simulator. Plays many runs headless with a simple
# bot (eats/drinks sensibly, drives when it has fuel, searches for what it
# lacks, picks the best-looking choice in events) and reports how runs end.
# Run: godot --headless --path . --script res://review/sim.gd -- runs=40 days=70
var runs := 40
var max_days := 70
var policy := "careful"
var stats := []

func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=")
		if kv.size() == 2:
			match kv[0]:
				"runs": runs = int(kv[1])
				"days": max_days = int(kv[1])
				"policy": policy = kv[1]
	Engine.time_scale = 60.0
	call_deferred("run_all")

func resolve(g) -> void:
	var s = g.survival
	for step in 14:
		if s.game_over or not s.card.visible: return
		var options := []
		for c in s.live_choices:
			if s.can_pay(c.get("cost",{})) and not c.get("sleep",false): options.append(c)
		if options.is_empty():
			s.continue_night()
			await process_frame
			continue
		var best = options[0]
		var score := -999.0
		for c in options:
			var pct: int = c.get("pct",-1)
			var sc := float(pct) if pct >= 0 else 60.0
			if c.has("item"): sc += 25.0
			var label := str(c.label).to_lower()
			if label.begins_with("not now") or label.begins_with("leave it") or label.begins_with("let them"): sc -= 10.0
			if policy == "random": sc = randf()*100.0
			sc += randf()*15.0
			if sc > score:
				score = sc
				best = c
		await s.pick(best)
		await process_frame
	if s.card.visible and not s.game_over: s.continue_night()

func eat_drink(g) -> void:
	var s = g.survival
	while s.satiety < 55 and g.food > 0:
		g.food -= 1
		s.feed(35)
	while s.hydration < 60 and g.water > 0:
		g.water -= 1
		s.hydrate(40)

func do_search(g, which: int) -> void:
	if g.searched_stop or g.energy <= 0: return
	g.spend_energy()
	g.searched_stop = true
	g.survival.search(which)

func play_run(i: int) -> Dictionary:
	var g = load("res://main.tscn").instantiate()
	root.add_child(g)
	await process_frame
	await process_frame
	g.rng.seed = 1000 + i
	seed(2000 + i)
	var s = g.survival
	var r := {"day":0,"end":"alive","drives":0,"cause":"","min_food":99,"min_water":99,"passenger_days":0,"jumps":0}
	var last_event := ""
	while g.day <= max_days and not s.game_over:
		await resolve(g)
		if s.game_over: break
		eat_drink(g)
		# Day: drive if there's fuel, search what's short.
		var jobs = s.jobs
		if g.energy > 0 and jobs.can_drive() and jobs.fuel >= 20:
			g.spend_energy()
			g.stop_number += 1
			g.searched_stop = false
			jobs.after_drive()
			if s.goals.on_drive() or s.road_event(): await resolve(g)
			if s.game_over: break
			# At the ferry: board if it can pay, else turn round.
		var need := 0 if g.food < 4 else (1 if g.water < 6 else (3 if jobs.fuel < 35 else 0))
		do_search(g, need)
		# v59: water stops: carry it in the best vessel (1 energy), boil if it can.
		if g.water < 12 and jobs.water_day != g.day and g.outdoor.has_water():
			var own: Array = jobs.owned_vessels()
			if own.is_empty():
				jobs.drink_raw(randf() < 0.25)
			elif g.energy > 0:
				g.spend_energy()
				jobs.water_day = g.day
				var how := "raw"
				if s.gear.has("Gravity filter") or s.gear.has("Water filter"): how = "filter"
				elif s.gear.can_light() and s.gear.has("Pot") and g.energy > 0:
					g.spend_energy()
					how = "boil"
				jobs.pour(jobs.vessel_liters(own[0]),how,false,how == "raw" and randf() < 0.25)
		# Spare energy: a second stop is not allowed, so fish (food) once.
		if g.energy > 0 and g.food < 6 and g.outdoor.kind_for_stop() == "lake" and s.gear.has("Fishing rod"):
			g.spend_energy()
			if randf() < 0.42: s.give("food",1)
		if g.health < 60 and g.bandages > 0:
			g.bandages -= 1
			g.health = mini(100, g.health + s.bandage_heal())
		if s.wound > 0 and s.medicine > 0:
			s.medicine -= 1
			s.wound = 0
		eat_drink(g)
		if g.energy > 0 and jobs.wear >= 60 and g.tool_charges > 0: pass
		r.min_food = mini(r.min_food, g.food)
		r.min_water = mini(r.min_water, g.water)
		if not s.passenger.is_empty(): r.passenger_days += 1
		# v58: the evening card offers a last drive when the horde is here.
		if s.horde.active and s.horde.dist <= 0 and jobs.fuel >= 8 and randf() < 0.55:
			jobs.after_drive()
			s.horde.on_drive()
			g.stop_number += 1
		# Night.
		s.start_night()
		last_event = s.current_event
		await resolve(g)
		if s.game_over: break
		g.night_resolved = g.day
		g.event_active = false
		if g.night: g.toggle_night()
		g.day += 1
		s.overnight()
		if g.health <= 0:
			r.cause = "night after " + last_event + (" (starving)" if s.satiety == 0 else "") + (" (thirst)" if s.hydration == 0 else "")
			s.end_run("sim")
			break
		s.morning_event()
	r.day = g.day
	r.drives = s.goals.drives
	r.hyd = s.hydration
	r.sat = s.satiety
	r.warm = s.warmth
	if s.game_over:
		var t: String = s.card_title.text
		r.end = s.last_ending
		var rec = preload("res://save_game.gd").records()
		for e in s.goals.ENDINGS:
			pass
		if r.cause == "": r.cause = ("bitten " if s.bitten else "event ") + last_event
	# Endings are written to records; read the last one from the run text.
	r.health = g.health
	r.food = g.food
	r.water = g.water
	r.fuel = s.jobs.fuel
	g.queue_free()
	await process_frame
	return r

func run_all() -> void:
	var sg = preload("res://save_game.gd")
	var cfg_before: Dictionary = sg.records()
	for i in runs:
		var r: Dictionary = await play_run(i)
		stats.append(r)
		print("RUN %d day=%d drives=%d end=%s cause=%s food=%d water=%d fuel=%d minF=%d minW=%d pax=%d" % [i, r.day, r.drives, r.end, r.cause, r.food, r.water, r.fuel, r.min_food, r.min_water, r.passenger_days])
	var days := stats.map(func(x): return x.day)
	days.sort()
	var alive := stats.filter(func(x): return x.end == "alive").size()
	var causes := {}
	for x in stats:
		var c: String = str(x.cause).split(" (")[0]
		causes[c] = causes.get(c,0)+1
	print("SIM median_day=%d p25=%d p75=%d alive_at_%d=%d/%d" % [days[days.size()/2], days[days.size()/4], days[days.size()*3/4], max_days, alive, runs])
	print("SIM causes ", causes)
	# v58: death groups, so the balance can aim for an even spread.
	var groups := {"thirst":0.0,"hunger":0.0,"horde":0.0,"cold":0.0,"attack":0.0,"bitten":0.0,"ending/alive":0.0}
	for x in stats:
		if x.end != "death":
			groups["ending/alive"] += 1
			continue
		var c: String = str(x.cause)
		var t: bool = int(x.get("hyd",50)) == 0
		var f: bool = int(x.get("sat",50)) == 0
		if t and f:
			groups.thirst += 0.5
			groups.hunger += 0.5
		elif c.begins_with("bitten"): groups.bitten += 1
		elif t: groups.thirst += 1
		elif f: groups.hunger += 1
		elif c.contains("m_horde"): groups.horde += 1
		elif c.contains("kulde") or c.contains("m_freeze") or int(x.get("warm",50)) < 15: groups.cold += 1
		else: groups.attack += 1
	print("SIM groups ", groups)
	sg.delete()
	quit(0)
