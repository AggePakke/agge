extends SceneTree
# Still Here v69 (Agge 2026-12-16): a bot that LEARNS. It only knows what the
# game shows: card titles, button labels, the HUD, what it owns. It never
# reads odds. On its first run it knows nothing and plays its habits at
# random; after every run it remembers which habits kept it alive longer and
# which buttons left it better or worse off. Several bots ("lines") learn in
# parallel so one lucky line doesn't decide the curve.
#   godot --headless --path . --script res://review/learner.gd -- lines=3 runs=24 days=80
var runs := 24
var lines := 3
var max_days := 80
var mode := "normal"
var mixed := false
var policy := "learn"
var stats := []

const HABITS := {
	"eat":[25,55,80],          # eat when satiety is below this
	"drink":[30,60,85],        # drink when hydration is below this
	"drive":["late","horde","worn","often"],
	"go_out":["never","short","often"],
	"rooms":[false,true],
	"gather":[false,true],
	"fork":["random","clue"],
	"heal":[35,60],
	"stove":[false,true],
	"flee":[0.2,0.9],
}
# Per line: habit -> option index -> [sum of days, runs]; button key -> [sum, n]
var know := {}
var habit := {}       # the habits this run plays
var run_no := 0
var line_no := 0
var memory_keys := {}
var base := 0
var force := {}       # force=gather:1,rooms:0 fixes a habit (option index) for A/B tests

func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=")
		if kv.size() == 2:
			match kv[0]:
				"runs": runs = int(kv[1])
				"lines": lines = int(kv[1])
				"days": max_days = int(kv[1])
				"mode": mode = kv[1]
				"base": base = int(kv[1])   # v74: parallel batches with their own seeds
				"force":
					for pair in kv[1].split(","):
						var f := pair.split(":")
						force[f[0]] = int(f[1])
	Engine.time_scale = 60.0
	call_deferred("run_all")

func eps() -> float:
	return maxf(0.08,1.0/(1.0+float(run_no)*0.45))

func choose_habits() -> void:
	habit.clear()
	for k in HABITS:
		var opts: Array = HABITS[k]
		var tab: Dictionary = know.habits.get(k,{})
		var pick_i := randi() % opts.size()
		if run_no > 0 and randf() > eps():
			var best := -1.0
			for i in opts.size():
				var rec: Array = tab.get(i,[0.0,0])
				# Untried options look promising, so they get a try.
				var v: float = rec[0]/rec[1] if rec[1] > 0 else 999.0
				if v > best:
					best = v
					pick_i = i
		habit[k] = pick_i
		if force.has(k): habit[k] = force[k]

func hv(k: String):
	return HABITS[k][habit[k]]

func learn_run(days: int) -> void:
	for k in habit:
		var tab: Dictionary = know.habits.get(k,{})
		var rec: Array = tab.get(habit[k],[0.0,0])
		rec[0] += float(days)
		rec[1] += 1
		tab[habit[k]] = rec
		know.habits[k] = tab

# What a player can see of a button: the card's title and the label.
func key_of(s, c) -> String:
	var t: String = s.card_title.text
	if not s.passenger.is_empty(): t = t.replace(str(s.passenger.get("name","")),"P")
	var l := str(c.label)
	if not s.passenger.is_empty(): l = l.replace(str(s.passenger.get("name","")),"P")
	return t + "|" + l

func snap(g) -> float:
	var s = g.survival
	return float(g.health) + 4.0*float(g.food) + 3.0*float(g.water) + 0.5*float(s.satiety+s.hydration)/10.0 + float(s.jobs.fuel)*0.2 + float(g.bandages+s.medkits+s.medicine)*3.0

func resolve(g) -> void:
	var s = g.survival
	for step in 14:
		if s.game_over or not s.card.visible: return
		var options := []
		for c in s.live_choices:
			if c.get("_hidden",false): continue
			if s.can_pay(c.get("cost",{})): options.append(c)
		if options.is_empty():
			s.continue_night()
			await process_frame
			continue
		var best = options[randi() % options.size()]
		if randf() > eps():
			var score := -1e9
			for c in options:
				var rec: Array = know.buttons.get(key_of(s,c),[0.0,0])
				var v: float = rec[0]/rec[1] if rec[1] > 0 else 2.0
				v += randf()*0.5
				if v > score:
					score = v
					best = c
		var k := key_of(s,best)
		var before: float = snap(g)
		await s.pick(best)
		await process_frame
		var after: float = -200.0 if (s.game_over or g.health <= 0) else snap(g)
		var rec2: Array = know.buttons.get(k,[0.0,0])
		rec2[0] += after - before
		rec2[1] += 1
		know.buttons[k] = rec2
	if s.card.visible and not s.game_over: s.continue_night()

func eat_drink(g) -> void:
	var s = g.survival
	while s.satiety < int(hv("eat")) and g.food > 0:
		g.food -= 1
		s.feed(35)
	while s.hydration < int(hv("drink")) and g.water > 0:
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
	g.rng.seed = 7000 + line_no*1000 + i + base*100000
	seed(9000 + line_no*1000 + i + base*100000)
	var s = g.survival
	s.mode = mode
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
		var want_drive := false
		match str(hv("drive")):
			"late": want_drive = s.horde.active and s.horde.dist <= 0
			"horde": want_drive = push
			"worn": want_drive = push or worn
			"often": want_drive = push or worn or randf() < 0.35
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
				if hv("fork") == "clue":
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
			jobs.siphon()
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
				elif s.gear.can_light() and s.gear.has("Pot"):
					how = "boil"
				jobs.pour(jobs.carry_all(),how,false,how == "raw" and randf() < 0.25)
		# Going out yourself: 4 of the 6 parts of the day.
		var go: String = hv("go_out")
		var short: bool = g.food < 4 or g.water < 5 or jobs.fuel < 22
		if g.energy >= 4 and jobs.forest_day != g.day and go != "never" and (short or (go == "often" and randf() < 0.4)) and randf() < 0.6:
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
		while hv("rooms") and g.energy > 1 and place.left("rooms") > 0 and (g.food < 10 or g.water < 12):
			o.search_room(place.stock.rooms[0])
		# Fish, snare, berries, firewood.
		for k in 3:
			if g.energy <= 0 or not hv("gather"): break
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
			elif s.sticks < 1 and place.left("sticks") > 0:
				g.spend_energy()
				place.take("sticks")
				s.give("sticks",2)
			elif s.wood < 3 and o.cutting_tool() != "" and g.energy > 1 and place.left("wood") > 0:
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
		if g.health < int(hv("heal")) and g.bandages > 0:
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
		if jobs.wear >= 55 and g.energy >= 1:
			var rep: Array = jobs.REPAIRS[mini(2,g.energy-1)]
			jobs.spend(rep[1])
			jobs.repaired(rep,s.roll(82))
		r.min_food = mini(r.min_food, g.food)
		r.min_water = mini(r.min_water, g.water)
		if not s.passenger.is_empty(): r.passenger_days += 1
		if hv("stove") and s.stove_day != g.day and s.gear.can_light() and (s.wood > 0 or s.warmth < 45): s.light_stove()
		# v58: the evening card offers a last drive when the horde is here.
		if s.horde.active and s.horde.dist <= 0 and jobs.fuel >= 8 and randf() < float(hv("flee")):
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
	var curve := []      # curve[run] = list of days over lines
	for r in runs: curve.append([])
	for L in lines:
		line_no = L
		know = {"habits":{},"buttons":{}}
		for i in runs:
			run_no = i
			choose_habits()
			var r: Dictionary = await play_run(i)
			# Getting away counts as the best a run can do.
			var score: int = r.day if r.end in ["death","alive",""] else max_days
			learn_run(score)
			curve[i].append(score)
			var hs := []
			for k in habit: hs.append("%s=%s" % [k,str(hv(k))])
			print("LEARN line=%d run=%d day=%d end=%s cause=%s eps=%.2f %s" % [L,i,r.day,r.end,r.cause,eps()," ".join(hs)])
	var blocks := 4
	var per: int = maxi(1,runs/blocks)
	for b in blocks:
		var d := []
		for i in range(b*per,mini(runs,(b+1)*per)): d.append_array(curve[i])
		d.sort()
		if d.is_empty(): continue
		print("LEARN block %d (runs %d-%d) median=%d mean=%.1f" % [b,b*per+1,mini(runs,(b+1)*per),d[d.size()/2],d.reduce(func(a,x): return a+x,0)/float(d.size())])
	sg.delete()
	quit(0)
