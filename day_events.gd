extends RefCounted
# Still Here v48: more day events, drawn at random in the morning or on the
# road. Every outcome is a roll; the right tool tilts the odds but never makes
# anything certain. Uses the helpers in events.gd (card, choice, hurt ...).

var ev
var s
var h

const IDS := ["crows","bike_kid","mailbox","power_lines","roadkill","cache","garden","bees","rain_barrel","trapped","gas_can","church_bell"]

func setup(events) -> void:
	ev = events
	s = events.s
	h = events.h

# v68 (continuity): some of these only happen on the road (you drive past
# them), and some only fit certain places when you wake up in camp.
const ROAD_ONLY := ["mailbox","power_lines","rain_barrel","trapped"]
const CAMP_KINDS := {"garden":["house"],"bees":["house","mountains"],"cache":["house","woods","mountains","campground"]}

func pick(where: String = "road") -> String:
	var pool: Array = IDS.duplicate()
	if where == "camp":
		var kind: String = s.place.kind if s.place != null else ""
		for id in ROAD_ONLY: pool.erase(id)
		for id in CAMP_KINDS:
			if not kind in CAMP_KINDS[id]: pool.erase(id)
	if s.seasons.winter:
		for id in ["garden","bees","rain_barrel"]: pool.erase(id)
	var fresh := pool.duplicate()
	for id in s.last_day_events: fresh.erase(id)
	if not fresh.is_empty(): pool = fresh
	return pool[h.rng.randi() % pool.size()]

func start(id: String) -> void:
	s.last_day_events.push_front(id)
	if s.last_day_events.size() > 4: s.last_day_events.resize(4)
	match id:
		"crows": crows()
		"bike_kid": bike_kid()
		"mailbox": mailbox()
		"power_lines": power_lines()
		"roadkill": roadkill()
		"cache": cache()
		"garden": garden()
		"bees": bees()
		"rain_barrel": rain_barrel()
		"trapped": trapped()
		"gas_can": gas_can()
		"church_bell": church_bell()

func crows() -> void:
	ev.card("Crows","A cloud of crows lifts off something in the ditch, then settles again. A backpack strap sticks out of the grass.")
	var look = s.chance(60,[[ev.dog_ok(),15,"the dog goes first"]])
	ev.choice({"label":"Go and look","pct":look.pct,"reasons":look.reasons,
		"win":func(): return "A hiker, long dead. The crows left the pack alone: %s." % ev.random_loot(2),
		"lose":func(): return "The hiker isn't as dead as the crows thought. It grabs your ankle before you get free. Health -%d." % ev.hurt(6,12)})
	ev.choice({"label":"Leave it to the crows","win":func(): return "You leave the backpack where it is and drive on."})

func bike_kid() -> void:
	ev.card("A boy on a bike","A boy, maybe twelve, straddles a bike at the edge of the road. \"My sister hasn't eaten in two days.\"")
	ev.choice({"label":"Give him a can","cost":{"food":1},"win":func():
		s.change_mood(6)
		if s.roll(30):
			s.give("water",3)
			return "He comes back an hour later with a jug of well water. \"From Mom.\" Mood +6, water +3."
		return "The boy takes the can and rides home to his sister. Mood +6."})
	var follow = s.chance(45,[[ev.has_p(),10,"%s keeps watch" % ev.pname()]])
	ev.choice({"label":"Follow him home","pct":follow.pct,"reasons":follow.reasons,
		"win":func(): return "A farmhouse with a family that trades a little of what they have: %s." % ev.random_loot(1),
		"lose":func():
			var lost: String = ev.lose_random(2)
			return "Two men step out of the barn. The boy won't look at you. They take %s." % lost})
	ev.choice({"label":"Send him away","win":func():
		s.change_mood(-4)
		return "You send the boy away hungry. He doesn't say a word. Mood -4."})

func mailbox() -> void:
	ev.card("A full mailbox","A mailbox at the end of a long drive, stuffed so full the lid won't shut. A parcel is jammed in on top.")
	var open = s.chance(70,[])
	ev.choice({"label":"Open the parcel","pct":open.pct,
		"win":func():
			if s.roll(30): return "Somebody's care package that never got picked up. %s." % ev.random_loot(2)
			s.change_mood(3)
			return "The parcel has nothing but bills and a box of tea in it. You keep the tea. Mood +3.",
		"lose":func(): return "There is a wasp nest in the mailbox. You are stung before you get away. Health -%d." % ev.hurt(3,7)})
	ev.choice({"label":"Drive on","win":func(): return "You leave the mailbox alone."})

func power_lines() -> void:
	ev.card("Wires down","A power pole leans across the road and its lines lie in loops on the asphalt. Probably dead. Probably.")
	var lift = s.chance(55,[[s.gear.has("Rope") or s.gear.has("Paracord"),20,"you can drag them with rope"],[s.gear.has("Wool socks"),5,"wool on your hands"]])
	ev.choice({"label":"Drag the lines aside","pct":lift.pct,"reasons":lift.reasons,
		"win":func(): return "There is no power in the lines. You drag them off the road.",
		"lose":func(): return "There is still power in the lines. You get a shock and wake up on the road. Health -%d." % ev.hurt(10,18)})
	ev.choice({"label":"Drive over them slowly","pct":70,
		"win":func(): return "The tires bump over the cables. Nothing happens.",
		"lose":func():
			s.jobs.wear = mini(100,s.jobs.wear+15)
			return "Something snags under the camper and tears loose. The engine sounds worse now."})

func roadkill() -> void:
	ev.card("Roadkill","A deer lies on the shoulder. Hit by a car, and not long ago. The meat is still good, if you're quick.")
	if s.blade() == "":
		ev.choice({"label":"Leave it","win":func(): return "You have nothing to cut the meat with, so you leave the deer."})
		return
	var cut = s.chance(70,[[s.has_trait("butcher"),20,"Frank knows how"]])
	ev.choice({"label":"Butcher it","hint":"Raw meat must be cooked","pct":cut.pct,"reasons":cut.reasons,
		"win":func(): return "You cut the best meat off the deer. Raw meat +%d." % s.give("raw_meat",2),
		"lose":func():
			s.give("raw_meat",1)
			return "You are too slow, and something is watching you from the trees. You only get a little meat. Raw meat +1." if s.roll(50) else "Most of the meat has gone bad. You only take a little. Raw meat +1."})
	ev.choice({"label":"Leave it","win":func(): return "You leave the deer where it is."})

func cache() -> void:
	ev.card("A locked box","A steel box is bolted to a post by the trail. EMERGENCY, it says, in faded letters. Someone padlocked it.")
	if not h.owns("Tool roll") and not s.gear.has("Crowbar"):
		ev.choice({"label":"Leave it","win":func(): return "Nothing to break it with."})
		return
	var pry = s.chance(60,[[s.gear.has("Crowbar"),25,"the crowbar"]])
	ev.choice({"label":"Break it open","hint":"Takes 1 daylight","pct":pry.pct,"reasons":pry.reasons,
		"win":func():
			h.spend_energy()
			return "Blankets, a first aid tin, and a sealed jug: %s." % ev.random_loot(3),
		"lose":func():
			h.spend_energy()
			return "The padlock holds. You've made a lot of noise for nothing." if s.roll(60) else "The crowbar slips and cuts your hand. The box is still locked. Health -%d." % ev.hurt(4,8)})
	ev.choice({"label":"Leave it","win":func(): return "You leave the box alone."})

func garden() -> void:
	ev.card("A garden","Behind an empty house: a vegetable patch gone wild. Potatoes, maybe, under the weeds.")
	var dig = s.chance(55,[[s.has_trait("farmer"),25,"Earl knows where to dig"],[ev.dog_ok(),5,"the dog digs too"]])
	ev.choice({"label":"Dig","hint":"Takes 1 daylight","pct":dig.pct,"reasons":dig.reasons,
		"win":func():
			h.spend_energy()
			return "Potatoes and carrots, a whole sackful. Food +%d." % s.give("food",h.rng.randi_range(2,3)),
		"lose":func():
			h.spend_energy()
			return "Almost everything is rotten. You find one good potato. Food +%d." % s.give("food",1)})
	ev.choice({"label":"Move on","win":func(): return "You leave the vegetables."})

func bees() -> void:
	ev.card("Bees","A beehive box stands in a field by the road. The bees are slow in the cool morning. There will be honey.")
	var smoke = s.chance(65,[])
	if s.gear.can_light():
		ev.choice({"label":"Smoke them out","pct":smoke.pct,
			"win":func():
				s.change_mood(5)
				return "The bees drowse in the smoke. A whole frame of honey. Food +%d, mood +5." % s.give("food",2),
			"lose":func(): return "The smoke wakes them instead. Health -%d." % ev.hurt(4,9)})
	ev.choice({"label":"Grab a frame and run","pct":30,
		"win":func(): return "You run off with the honey before the bees can sting you. Food +%d." % s.give("food",1),
		"lose":func(): return "The bees are faster than you, and you are stung all over. Health -%d." % ev.hurt(6,11)})
	ev.choice({"label":"Leave them","win":func(): return "You leave the bees be."})

func rain_barrel() -> void:
	ev.card("A rain barrel","A blue barrel under a drainpipe, full to the brim. Leaves float on top.")
	var clean = s.chance(65,[[s.gear.has("Water test strips"),20,"the test strips"],[s.gear.has("Water tablets"),20,"water tablets"],[s.gear.has("Water filter") or s.gear.has("Gravity filter"),25,"the filter"]])
	var can: int = s.jobs.carry()
	if can > 0: ev.choice({"label":"Fill up","pct":clean.pct,"reasons":clean.reasons,
		"win":func(): return "Cold and clean enough. Water +%d." % s.give("water",can),
		"lose":func():
			s.give("water",maxi(1,can/2))
			s.sick = maxi(s.sick,1)
			return "It tastes of rot. You drink some anyway before you notice the dead squirrel at the bottom. Some water, and your stomach turns."})
	ev.choice({"label":"Leave it","win":func(): return "You don't trust the water, so you leave it."})

func trapped() -> void:
	ev.card("A voice in a wreck","A pickup on its roof in the ditch. Someone inside is calling for help, weak and hoarse.")
	var free = s.chance(45,[[s.gear.has("Hand saw"),10,"the hand saw"],[s.gear.has("Jumper cables") or s.gear.has("Rope"),15,"you can pull the door"],[ev.has_p(),10,"%s helps" % ev.pname()]])
	ev.choice({"label":"Get them out","hint":"Takes 1 daylight","pct":free.pct,"reasons":free.reasons,
		"win":func():
			h.spend_energy()
			if s.passenger.is_empty() and s.visitor.is_empty():
				s.visitor = s.new_visitor()
				return "You drag them out. They limp after you all the way back to the camper and knock on the door."
			s.change_mood(6)
			return "You get them out. They thank you and limp off towards town. Mood +6.",
		"lose":func():
			h.spend_energy()
			if s.roll(40): return "The voice turns into something else as you reach in. Teeth on your sleeve. Health -%d." % ev.hurt(8,14)
			s.change_mood(-6)
			return "The door won't give. By the time you find a way, the voice has stopped. Mood -6."})
	ev.choice({"label":"Keep driving","win":func():
		s.change_mood(-5)
		return "You walk away, and the voice keeps calling for help behind you. Mood -5."})

func gas_can() -> void:
	ev.card("A red can","A red gas can lies in the ditch. It sloshes when you nudge it with your boot.")
	ev.choice({"label":"Take it","pct":65,
		"win":func(): return "There is gas in it, half a can. You pour it in the tank. Fuel +%d." % s.jobs.add_fuel(h.rng.randi_range(10,20)),
		"lose":func(): return "There is only water in the can. You can't use it." if s.roll(70) else "There is only water in the can. It was a trap, and one of the dead comes up from the ditch. Health -%d." % ev.hurt(5,10)})
	ev.choice({"label":"Leave it","win":func(): return "It could be a trap, so you leave the can."})

func church_bell() -> void:
	ev.card("A bell","Somewhere across the fields, a church bell rings. Three times. Then nothing.")
	var go = s.chance(40,[[s.gear.has("Binoculars"),12,"you scout first with the binoculars"]])
	ev.choice({"label":"Go and see","hint":"Takes 1 daylight","pct":go.pct,"reasons":go.reasons,
		"win":func():
			h.spend_energy()
			s.change_mood(8)
			return "An old woman in the bell tower, ringing for anyone left. She gives you %s and a blessing. Mood +8." % ev.random_loot(2),
		"lose":func():
			h.spend_energy()
			return "The bell is ringing for them. The churchyard is full of the dead, all turned your way. You run. Health -%d." % ev.hurt(6,14)})
	ev.choice({"label":"Stay away","win":func(): return "You don't go near the church. The bell could be calling anybody."})
