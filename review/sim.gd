extends SceneTree
# Still Here v45: balance simulator. Plays many runs headless with a simple
# bot (eats/drinks sensibly, drives when it has fuel, searches for what it
# lacks, picks the best-looking choice in events) and reports how runs end.
# Run: godot --headless --path . --script res://review/sim.gd -- runs=40 days=70
var runs := 40
var first := 0
var max_days := 70
var policy := "careful"
var mode := "normal"   # mode=hard: the long dark
var mixed := false   # mixed=1: the camper starts with a random half of what the house had
var stats := []

func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=")
		if kv.size() == 2:
			match kv[0]:
				"runs": runs = int(kv[1])
				"first": first = int(kv[1])
				"days": max_days = int(kv[1])
				"policy": policy = kv[1]
				"mixed": mixed = kv[1] == "1"
				"mode": mode = kv[1]
	Engine.time_scale = 60.0
	call_deferred("run_all")

func resolve(g) -> void:
	var s = g.survival
	for step in 14:
		if s.game_over or not s.card.visible: return
		var options := []
		# v65: at night only what you can click (prepared items) or going
		# back to sleep; the hidden choices are not there for the bot either.
		for c in s.live_choices:
			if c.get("_hidden",false): continue
			if s.can_pay(c.get("cost",{})): options.append(c)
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
			if c.get("sleep",false) or c.get("_night_sleep",false): sc = 35.0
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
	g.rng.seed = 1000 + first + i
	seed(2000 + first + i)
	var s = g.survival
	s.mode = mode
	g.nightfx.set("mute",true)
	# STORY=1: the nights that come back (haunt.gd) and the awake ones too.
	if OS.has_environment("STORY") and g.get("haunt") != null: g.haunt.sim = true
	if mode == "hard": s.seasons.setup(s)
	if mixed:
		var owned := {}
		for k in ["Radio","Lantern","Flashlight","Dog","Cat","Pot","Bucket","Fishing rod","Pocketknife","Hatchet","Hand saw","Crowbar","Snare","Rope","Binoculars","Water filter","Water tablets"]:
			if randf() < 0.5: owned[k] = true
		g.apply_intro(owned)
	var r := {"why":"","day":0,"end":"alive","drives":0,"cause":"","min_food":99,"min_water":99,"passenger_days":0,"jumps":0}
	var last_event := ""
	while g.day <= max_days and not s.game_over:
		await resolve(g)
		if s.game_over: break
		eat_drink(g)
		# v67: the day is spent on the place you're at. Drive when the horde
		# is close or the place is used up; nothing is free on arrival.
		var jobs = s.jobs
		var place = s.place
		var o = g.outdoor
		place.ensure()
		var push: bool = s.horde.active and s.horde.dist <= 1
		var worn: bool = place.worn_line() != ""
		var want_drive: bool = push or (worn and randf() < 0.8) or randf() < 0.15
		if want_drive and g.energy > 0 and jobs.can_drive() and jobs.fuel >= 16:
			g.spend_energy()
			# v69: the fork. Water if short of water, a farm if short of food.
			# The bot can't see what's down a road either: the clue is right
			# two times in three, so it guesses well two times in three.
			if place.fork_here() and s.next_kind == "":
				var pair: Array = place.fork_kinds()
				var pickk: String = pair[randi() % 2]
				var want := []
				if g.water < 8: want = ["lake","mountains"]
				elif g.food < 5: want = ["house","woods"]
				for k in pair:
					if k in want and randf() < 0.65: pickk = k
				s.next_kind = pickk
			g.stop_number += 1
			g.searched_stop = false
			place.arrive()
			jobs.after_drive()
			r.drives += 1
			if s.goals.on_drive() or s.road_event(): await resolve(g)
			if s.game_over: break
		# A car in the ditch: fuel.
		if place.left("wreck") > 0 and jobs.fuel < 70 and g.energy > 0:
			if g.energy >= 5 and g.food > 3 and randf() < 0.4: jobs.strip_wreck()
			else: jobs.siphon()
		# Water, if there's water here and something to carry it in.
		if g.water < 6 and jobs.water_day != g.day and place.has_water() and g.energy > 0:
			var own: Array = jobs.owned_vessels()
			if own.is_empty():
				if s.hydration < 60: jobs.drink_raw(randf() < 0.4)
			else:
				g.spend_energy()
				jobs.water_day = g.day
				if place.kind == "house": place.take("barrel")
				var how := "raw"
				if s.gear.has("Water filter"): how = "filter"
				elif s.gear.has("Water tablets"): how = "tablet"
				elif s.gear.can_light() and s.gear.has("Pot"): how = "boil"
				jobs.pour(jobs.carry_all(),how,false,how == "raw" and randf() < 0.25)
		# Going out yourself: 4 of the 6 parts of the day.
		if g.energy >= 4 and jobs.forest_day != g.day and (g.food < 4 or g.water < 5 or jobs.fuel < 22) and randf() < 0.6:
			var target := "food" if g.food < 4 else ("water" if g.water < 5 else "fuel")
			for k in 4: g.spend_energy()
			var odds: Dictionary = s.chance(64,[[s.wound > 0,-12,"wound"],[g.health < 50,-10,"weak"]])
			# v69: the bot packs what helps most: a weapon, the dog, a water carrier.
			var pack := []
			for label in ["Crowbar","Hatchet","Dog","Water bladder","Bucket","Rope","Road map","Binoculars","Pocketknife"]:
				if pack.size() < 3 and s.outing.owned(label): pack.append(label)
			var extra: int = s.outing.bonus_of(pack,"odds")
			s.outing.packed = pack
			if s.roll(s.outing.house_odds()):
				# The house, played by a careful bot: a few things, maybe a grab.
				var pool := ["Canned food","Canned food","Water can","Medicine","Bandages","Batteries","Jam","Peaches","Emergency blanket","Matches"]
				var carried := []
				for k in randi_range(1,3 + s.outing.bonus_of(pack,"carry")): carried.append(pool[randi() % pool.size()])
				var fight: int = s.outing.bonus_of(pack,"fight")
				var grabs := 0
				for k in randi_range(1,3):
					if randf() < 0.45 - fight*0.07: grabs += 1
				var fake := {"carried":carried.slice(0,maxi(0,carried.size()-grabs)),"hurt":grabs*7,"wound":grabs > 0 and randf() < 0.35,
					"bitten":grabs > 0 and randf() < 0.015*grabs,"downed":0,"lost":[],"dropped":[]}
				r.raids = r.get("raids",0) + 1
				s.outing.raid_text(fake,pack)
				if fake.bitten:
					g.health = 0
					s.end_run(s.BITE_LINE)
					break
			elif s.roll(odds.pct + extra): jobs.forest_win(4,target,"Dog" in pack,pack)
			else: jobs.forest_lose(4,"Dog" in pack,pack)
			s.outing.packed = []
		# The farm, room by room.
		while g.energy > 1 and place.left("rooms") > 0 and (g.food < 10 or g.water < 12):
			o.search_room(place.stock.rooms[0])
		# Fish, snare, berries, firewood.
		for k in 3:
			if g.energy <= 0: break
			if place.kind == "lake" and s.jobs.can_fish() and place.left("fish") > 0 and g.food < 10:
				g.spend_energy()
				if randf() < 0.5: jobs.catch(true)
				else: jobs.miss()
			elif place.left("game") > 0 and s.gear.has("Snare") and o.snare_set_day != g.day and g.food < 10:
				g.spend_energy()
				o.snare_set_day = g.day
				if randf() < 0.6:
					place.take("game")
					s.give("raw_meat",2)
			elif place.left("forage") > 0 and g.food < 8:
				g.spend_energy()
				place.take("forage")
				s.give("food",1 if randf() < 0.6 else 2)
				if randf() < 0.18: s.sick = maxi(s.sick,1)
			elif place.left("game") > 0 and jobs.hunting_tool() != "" and jobs.hunt_day != g.day and g.energy >= 3 and g.food < 6: jobs.hunt()
			elif s.sticks < 1 and place.left("sticks") > 0:
				g.spend_energy()
				place.take("sticks")
				s.give("sticks",2)
			elif s.wood < 3 and o.cutting_tool() != "" and g.energy >= 2 and place.left("wood") > 0:
				jobs.spend(2)
				var tool: String = o.cutting_tool()
				s.give("wood",place.take("wood",4 if tool == "Hatchet" else (3 if tool == "Hand saw" else 2)))
				s.gear.wear(tool)
		# Cook what was caught: the pot, or a fire outside.
		if s.raw_meat > 0:
			if s.gear.has("Pot") and g.water > 0 and s.gear.can_light():
				s.gear.cook_meat()
			elif o.enough_to_burn() and s.gear.can_light() and g.energy > 0:
				g.spend_energy()
				if s.wood >= 1:
					s.give("wood",-1)
					s.camp_fire_day = g.day
				s.give("sticks",-1)
				s.fire_warm_day = g.day
				s.noise += 1
				var n: int = s.raw_meat
				s.give("raw_meat",-n)
				s.give("food",n*2)
		if g.health < 60 and g.bandages > 0:
			g.bandages -= 1
			g.health = mini(100, g.health + s.bandage_heal())
		if s.wound > 0 and g.bandages > 0 and g.health >= 60:
			g.bandages -= 1
			g.health = mini(100, g.health + s.bandage_heal())
		# v66: medicine is for sickness only; a medkit does both.
		if s.sick > 0 and s.medicine > 0:
			s.medicine -= 1
			s.sick = 0
		if (s.wound > 0 or s.sick > 0 or g.health < 45) and s.medkits > 0:
			s.medkits -= 1
			s.wound = 0
			s.sick = 0
			g.health = mini(100, g.health + 25)
		eat_drink(g)
		# v0.91: a repair when she starts to complain. The bigger the better.
		if jobs.wear >= 55 and g.energy >= 1 and randf() < 0.8:
			var rep: Array = jobs.REPAIRS[mini(2,g.energy-1)]
			jobs.spend(rep[1])
			jobs.repaired(rep,s.roll(82))
		r.min_food = mini(r.min_food, g.food)
		r.min_water = mini(r.min_water, g.water)
		if not s.passenger.is_empty(): r.passenger_days += 1
		if s.stove_day != g.day and s.gear.can_light() and (s.wood > 0 or s.warmth < 45): s.light_stove()
		# v58: the evening card offers a last drive when the horde is here.
		if s.horde.active and s.horde.dist <= 0 and jobs.fuel >= 8 and randf() < 0.75:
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
		var hp_before: int = g.health
		var night_text: String = str(s.overnight())
		if g.health <= 0:
			r.why = "hp %d wound %d warm %d sick %d: %s" % [hp_before,s.wound,s.warmth,s.sick,night_text.substr(0,220)]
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
		print("RUN %d day=%d drives=%d end=%s cause=%s food=%d water=%d fuel=%d minF=%d minW=%d pax=%d WHY %s" % [i, r.day, r.drives, r.end, r.cause, r.food, r.water, r.fuel, r.min_food, r.min_water, r.passenger_days, r.why])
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
		elif c.contains("kulde") or c.contains("m_freeze") or int(x.get("warm",50)) < 20: groups.cold += 1
		else: groups.attack += 1
	print("SIM groups ", groups)
	sg.delete()
	quit(0)
