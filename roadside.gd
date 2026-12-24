extends RefCounted
# Still Here v69 (Agge's ideas 11, 14, 28, 29, 31, 32): choices with a price.
# - Something on the road ahead: brake, swerve or drive through. You don't
#   know what it is until it's too late to choose again. No timer.
# - A dead man's map with a circle on it. The circled road might be worth it.
# - A woman and a boy ask for water. It costs now; sometimes it comes back.
# - A trade at the door where you only see the shape of the bag.
# - A passenger with a fever, and your only medicine.
# - Food left on the road behind you, to keep the dead busy for a day.
# Uses the helpers in events.gd (card, choice, hurt ...).

var ev
var s
var h
var map_lead := false     # the next fork shows the circled road
var map_road := false     # we took the circled road
var owed_day := -1        # the mother and boy may find you again
var lure_day := -1
var sick_seen := -1

func setup(events) -> void:
	ev = events
	s = events.s
	h = events.h

func to_save() -> Dictionary:
	return {"map_lead":map_lead,"map_road":map_road,"owed_day":owed_day,"lure_day":lure_day,"sick_seen":sick_seen}

func from_save(d: Dictionary) -> void:
	map_lead = bool(d.get("map_lead",false))
	map_road = bool(d.get("map_road",false))
	owed_day = int(d.get("owed_day",-1))
	lure_day = int(d.get("lure_day",-1))
	sick_seen = int(d.get("sick_seen",-1))

# ---------- on the road ----------

const HAZARDS := ["deer","debris","car","body"]

func hazard() -> void:
	var kind: String = HAZARDS[h.rng.randi() % HAZARDS.size()]
	ev.card("Something on the road","Something is lying on the road in front of you. It doesn't move.")
	ev.choice({"label":"Brake","win":func(): return brake(kind)})
	ev.choice({"label":"Swerve","win":func(): return swerve(kind)})
	ev.choice({"label":"Drive through","win":func(): return through(kind)})

func brake(kind: String) -> String:
	match kind:
		"deer": return "A deer. It looks at you a long time, then walks into the trees."
		"debris":
			s.energy_debt += 1
			return "Tire shreds and a fallen sign. You drag it all aside by hand. You'll sleep late tomorrow."
		"car":
			if s.roll(25): return "A stalled car, and someone still in it. It lunges at the glass as you lean in. Health -%d." % ev.hurt(4,9)
			return "An abandoned car stands on the road. In the glove box you find %s." % ev.random_loot(1)
	# A body.
	if s.roll(40): return "You stop beside it. It sits up. You get away, but not clean. Health -%d." % ev.hurt(3,8)
	s.change_mood(-2)
	return "A man, face down. He doesn't get up. You drive around him slowly."

func swerve(kind: String) -> String:
	if s.roll(25 if kind != "car" else 10):
		s.jobs.wear = mini(100,s.jobs.wear + 10)
		s.energy_debt += 1
		return "Two wheels in the ditch. It takes the morning to dig out, and the engine sounds worse."
	return "You swing wide around it and never see what it was."

func through(kind: String) -> String:
	h.anims.rattle(0.06)
	match kind:
		"deer":
			s.jobs.wear = mini(100,s.jobs.wear + 12)
			if s.blade() != "": return "A deer. The grille is cracked, but there's meat. Raw meat +%d." % s.give("raw_meat",2)
			return "A deer. The grille is cracked, and you have nothing to cut with."
		"debris":
			if s.roll(50):
				s.jobs.wear = mini(100,s.jobs.wear + 10)
				return "Metal under the tires. Something scrapes all the way to the next stop."
			return "Tire shreds and a sign. You bounce over it."
		"car":
			s.jobs.wear = mini(100,s.jobs.wear + 18)
			return "An abandoned car blocks the road. You push it aside with the bumper and hit your head. Health -%d." % ev.hurt(3,7)
	s.change_mood(-4)
	s.jobs.wear = mini(100,s.jobs.wear + 4)
	return "You drive over it with a thump and keep going."

func dead_map() -> void:
	ev.card("A man in the ditch","He's been dead a while. There's something folded in his jacket pocket.")
	var look = s.chance(70,[[ev.dog_ok(),10,"the dog sniffs him first"]])
	ev.choice({"label":"Search his pockets","pct":look.pct,"reasons":look.reasons,
		"win":func():
			map_lead = true
			return "A road map, soft from the rain. One road is circled in pen, hard, twice.",
		"lose":func(): return "His hand closes on your wrist. You tear free. Health -%d." % ev.hurt(4,9)})
	ev.choice({"label":"Leave him","win":func(): return "You leave the dead man alone."})

# From places.arrive(): the circled road was either what he hoped, or why he's dead.
func arrive_mapped() -> void:
	if not map_road: return
	map_road = false
	if s.roll(60):
		s.place.boost += 0.75
		s.jobs.pending_note = "The circle was real. Nobody has been here."
		return
	var lost: String = ev.lose_random(1)
	s.bad_night = true
	s.jobs.pending_note = "Someone else read the same map. They were waiting. They took %s." % lost

# ---------- in camp, mornings ----------

# Events from events.morning(), when they make sense.
func camp_pool(pool: Array) -> void:
	if owed_day < 0 and h.day >= 4 and h.water >= 2: pool.append("mother")
	if h.day >= 3: pool.append("bag_trade")
	if ev.has_p() and int(s.passenger.get("aboard",0)) >= 3 and s.amount("medicine") > 0 and not s.passenger.get("bitten",false) and h.day - sick_seen > 12:
		pool.append("sick_p")

func start(id: String) -> bool:
	match id:
		"mother": mother()
		"bag_trade": bag_trade()
		"sick_p": sick_passenger()
		_: return false
	return true

func mother() -> void:
	ev.card("At the door","A woman and a small boy. She asks only for water. The boy holds an empty bottle.")
	ev.choice({"label":"Fill the bottle","cost":{"water":2},"win":func():
		s.change_mood(4)
		owed_day = h.day + h.rng.randi_range(4,8)
		if ev.has_p(): s.remember("the woman and the boy you gave water to",3)
		return "You fill the bottle. The woman nods at you, and the boy drinks right away."})
	ev.choice({"label":"Send them on","win":func():
		owed_day = 0
		if ev.has_p(): s.remember("the woman and the boy you sent on, thirsty",-3)
		s.change_mood(-5)
		return "You send them away without water. The boy looks back at you."})

# The morning, from survival.overnight().
func morning(lines: Array) -> void:
	# v69 (night list B8): a bad night can leave something behind.
	var lost: int = int(s.night_snap.get("health",h.health)) - h.health
	var last: String = str(s.night_history[-1]) if not s.night_history.is_empty() else ""
	if lost >= 8 and last in ["vandrere","tyv","vindue","m_horde"] and s.roll(35):
		lines.append("In the mud by the step, something one of them dropped: %s." % ev.random_loot(1))
	if owed_day > 0 and h.day >= owed_day:
		owed_day = 0
		if s.roll(60):
			var got: String = ev.random_loot(1)
			lines.append("On the step this morning: %s, and a child's drawing of the camper." % got)

const BAGS := [
	["heavy, and something sloshes inside","water",3,"Water"],
	["square corners pressing through the canvas","food",2,"Food"],
	["soft and lumpy","blankets",1,"Blankets"],
	["small and rattling","medicine",1,"Medicine"],
]

func bag_trade() -> void:
	var bag: Array = BAGS[h.rng.randi() % BAGS.size()]
	var wants: Array = [["food",1],["water",2],["batteries",1],["tape",1]].filter(func(w): return s.amount(w[0]) >= int(w[1]))
	if wants.is_empty(): wants = [["food",1]]
	var want: Array = wants[h.rng.randi() % wants.size()]
	var honest: bool = s.roll(65)
	var price: String = {"food":"one of your tins","water":"two liters of your water","batteries":"one of your batteries","tape":"your roll of tape"}[want[0]]
	ev.card("A trade","A man at the door has a duffel bag, %s. He wants %s for it, and he won't open it." % [bag[0],price])
	ev.choice({"label":"Trade","cost":{want[0]:want[1]},"win":func():
		if honest: return "It was a fair trade. You can use what is in the bag: %s. %s +%d." % [str(bag[3]).to_lower(),str(bag[3]),s.give(bag[1],int(bag[2]))]
		s.change_mood(-3)
		return "There are only rocks in the bag. The man is already gone."})
	ev.choice({"label":"No deal","win":func(): return "You say no, and the man walks on."})

func sick_passenger() -> void:
	sick_seen = h.day
	var n: String = ev.pname()
	ev.card("A fever","%s is burning up. They ask if you have anything for it. You have one bottle." % n)
	ev.choice({"label":"Give them the medicine","cost":{"medicine":1},"win":func():
		s.trust_change(12)
		return "By evening %s can sit up. They don't say much, but they watch your back now." % n})
	ev.choice({"label":"Keep it","win":func():
		s.trust_change(-12)
		if s.roll(30):
			var p: Dictionary = s.passenger
			s.remove_passenger("fever")
			s.set_seat()
			return "%s doesn't wake up the next morning. The bottle is still in the box." % str(p.get("name","They"))
		return "The fever breaks on its own, two days later. %s doesn't look at you the same." % n})

# ---------- the evening card ----------

# Food on the road behind you buys a night. Only when they're close.
func lure_ok() -> bool:
	return s.horde.active and s.horde.dist <= 2 and s.horde.dist > 0 and h.food > 0 and lure_day != h.day

func lure() -> String:
	lure_day = h.day
	h.food -= 1
	h.update_status()
	s.horde.dist += 1
	return "You put an open can of food on the road behind you, so the dead go there and not to you."
