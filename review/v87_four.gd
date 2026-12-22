extends SceneTree
# v87: what Winnie, Smiley, Marina and Vince give you and cost you, over many nights.
var g
var ok := true
func bad(t: String) -> void:
	print("V87F ",t)
	ok = false
func board(id: String) -> void:
	var s = g.survival
	for i in s.ROSTER.size():
		if s.ROSTER[i].id != id: continue
		var p: Dictionary = s.person(i)
		p.merge({"bitten":false,"wound":"","liar":false,"trust":60,"infection":0,"aboard":3},true)
		s.passenger = p
func _initialize() -> void:
	create_timer(100.0).timeout.connect(func(): print("V87F_TIMEOUT"); quit(1))
	call_deferred("run")
func run() -> void:
	g = load("res://main.tscn").instantiate()
	root.add_child(g)
	await create_timer(1.0).timeout
	var s = g.survival
	s.no_cues = true
	for id in ["winnie","smiley","marina","vince"]:
		board(id)
		var said := {}
		var net := {}
		for night in 200:
			g.food = 5; g.water = 8; s.matches = 6; g.batteries = 4; s.medicine = 3; s.wood = 3; g.tape = 2; s.mood = 50
			s.energy_debt = 0
			var was := {}
			for k in ["food","water","matches","batteries","medicine","wood","tape","scrap","bandages"]: was[k] = s.amount(k)
			var lines := []
			s.strange_nights(lines)
			for l in lines:
				said[l] = true
				if str(l).contains("%"): bad("raw: "+l)
			for k in was: net[k] = net.get(k,0) + s.amount(k) - was[k]
			net["mood"] = net.get("mood",0) + s.mood - 50
			net["late"] = net.get("late",0) + s.energy_debt
		print("V87F ",id," over 200 nights ",net)
		for l in said: print("   ",l)
		if said.is_empty(): bad("nothing happens: "+id)
		# What a liar says isn't true.
		s.passenger.liar = true
		for t in ["scream","faceless","tide","sleepless"]:
			if s.has_trait(t): bad("liar has "+t)
		s.passenger.liar = false
	board("vince")
	g.has_dog = false
	if not s.dog_warning(): bad("Vince fell asleep")
	board("winnie")
	if g.looking_forward: g.turn_seat()
	await create_timer(0.9).timeout
	s.night_walkers(false)
	await create_timer(0.5).timeout
	var seen := false
	for b in s.card.find_children("*","Button",true,false):
		if "Winnie" in b.text: seen = true
	if not seen: bad("no hatch for Winnie")
	s.hide_card()
	# Sick behind the mask: the tape is the only sign.
	board("smiley")
	s.passenger.bitten = true
	var lines := []
	s.overnight_passenger(lines)
	if not " ".join(lines).contains("mask"): bad("no sign on the mask")
	if " ".join(lines).contains("sweating"): bad("you saw through the mask")
	print("V87_FOUR_OK" if ok else "V87_FOUR_FAIL")
	quit(0 if ok else 1)
