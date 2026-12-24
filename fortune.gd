extends RefCounted
# Still Here v55: luck goes both ways (Agge). Nights and mornings where
# taking the risk can pay off: a rustle at the door that might be a parcel
# of tins or might be teeth, a supply crate in the trees, a stranger who
# leaves something on the step. Some are clearly good with a small catch;
# some are a real gamble. Nothing is a sure thing either way.
#
# What is out there is decided when the event starts, so looking first
# (the peephole, the dog, a light) tells you something true, most of the time.

var s
var h
var ev
var fate := ""        # what is really out there tonight
var left_outside := {}  # something good you didn't open: maybe still there at dawn

const TITLES := {"f_rustle":"Something on the step","f_crate":"A crate in the trees","f_stranger":"A voice outside",
	"f_roadkill":"Something hit on the road","f_cat":"The cat brought something","f_barrel":"A full rain barrel",
	"f_farm":"A light in a farmhouse"}

func setup(survival) -> void:
	s = survival
	h = survival.h
	ev = survival.ev

func handles(event: String) -> bool:
	return event.begins_with("f_")

func add_weights(w: Dictionary) -> void:
	var d: int = h.day
	w["f_rustle"] = 9 if d >= 2 else 0
	w["f_crate"] = 3 if d >= 4 else 0
	w["f_stranger"] = 4 if d >= 2 else 0
	w["f_roadkill"] = 4
	w["f_cat"] = 4 if h.has_cat else 0
	w["f_barrel"] = 4 if s.night_event in ["regn","storm","hagl"] or d % 3 == 0 else 2
	if s.seasons.winter: w["f_barrel"] = 0
	w["f_farm"] = 4 if d >= 3 else 0
	for k in w.keys():
		if w[k] <= 0: w.erase(k)

# "Food +2." or, when there's no room, say so instead of "+0".
func plus(n: int, what: String) -> String:
	return "%s +%d." % [what,n] if n > 0 else "No room left for more %s." % what.to_lower()

func card(title: String, body: String) -> void:
	s.result_title = title
	s.show_card(title,body)

func choice(d: Dictionary) -> void:
	s.add_choice(d)

func start(event: String, warned: bool) -> void:
	match event:
		"f_rustle": rustle(warned)
		"f_crate": crate()
		"f_stranger": stranger()
		"f_roadkill": roadkill(warned)
		"f_cat": cat()
		"f_barrel": barrel()
		"f_farm": farm(warned)
		_: s.night_quiet()

# ---------- the door ----------
# Paper rustling, something set down on the step. Open it, look first, or
# let it be. Good things and bad things both make that sound.

func rustle(warned: bool) -> void:
	var r: float = h.rng.randf()
	var tier: int = s.danger_tier()
	var bad := 0.30 + 0.05*tier
	fate = "bite" if r < bad else ("tins" if r < bad+0.38 else ("water" if r < bad+0.52 else ("meds" if r < bad+0.62 else "nothing")))
	h.play_door_rattle()
	var body := "Paper rustles right outside the door. Something is set down on the step. Then nothing."
	if warned: body += " The dog is standing, nose to the crack under the door." + (" Hackles up." if fate == "bite" else " Its tail moves, once.")
	card(TITLES.f_rustle,body)
	choice({"label":"Open the door","hint":"Whatever it is, it's right there.",
		"win":func(): return await open_rustle()})
	if true:
		choice({"label":"Look through the peephole first","hint":"It won't show everything.",
			"win":func():
				var true_hint: bool = h.rng.randf() < 0.7
				var looks_bad: bool = (fate == "bite") == true_hint
				var text := "The lens fogs. Low on the step: a shape. " + ("Beside it, in the dark, something that might be a knee. Or a bag." if looks_bad else "A plastic bag, knotted. Nobody you can see.")
				card(TITLES.f_rustle,text)
				choice({"label":"Open the door","win":func(): return await open_rustle()})
				choice({"label":"Leave it until morning","sleep":true,"win":func(): return leave_rustle()})
				return null})
	choice({"label":"Leave it until morning","sleep":true,"hint":"If it's good, it might still be there.",
		"win":func(): return leave_rustle()})

func open_rustle():
	match fate:
		"bite":
			await h.scares().door_lunge()
			var dmg: int = ev.hurt(8,16)
			if s.roll(30): s.wound = maxi(s.wound,1)
			s.change_mood(-6)
			return "It was waiting low against the wall. It comes up at you, all teeth. You kick it off the step. Health -%d. Mood -6.%s" % [dmg," It tore your forearm open." if s.wound > 0 else ""]
		"tins":
			var n: int = s.give("food",3)
			s.change_mood(5)
			return "A plastic bag on the step, knotted twice. Three tins of beans inside, and a note: \"Pass it on.\" %s Mood +5." % plus(n,"Food")
		"water":
			var n: int = s.give("bottle",2)
			if n <= 0: n = s.give("water",3)
			return "There are two bottles of cold water on the step. Nobody is in sight." if n > 0 else "Two bottles of water on the step, still cold from somewhere. You have nowhere to put them."
		"meds":
			s.give("medicine",1)
			s.give("bandages",1)
			return "A first aid pouch, the kind from a car. Someone wrote \"sorry\" on it. Medicine +1, bandages +1."
	s.change_mood(-2)
	return "It is only an empty grocery bag. The wind blew it against the step. Mood -2."

func leave_rustle():
	if fate in ["tins","water","meds"]:
		left_outside = {"fate":fate,"day":h.day+1}
	s.change_mood(-1)
	return "You leave it. For a long time you lie listening. Mood -1."

# ---------- clearly good, small catch ----------

func crate() -> void:
	card(TITLES.f_crate,"Rotors, low, then a crash in the trees behind the stop. A white parachute hangs in the branches%s. A crate under it." % (", lit by the moon" if s.seasons.moonlit() else ""))
	var kind: String = ev.light_label()
	var go = s.chance(80,[[ev.dog_ok(),5,"the dog goes first"],[kind != "",5,"you have a light"],[s.danger_tier() >= 2,-10,"others will have heard it too"]])
	choice({"label":"Go get it","pct":go.pct,"reasons":go.reasons,"hint":"Others may have heard it.",
		"win":func():
			if kind != "": ev.spend_light(kind)
			var got := []
			var f: int = s.give("food",s.rng_int(2,4))
			if f > 0: got.append("tins of food")
			var w: int = s.give("bottle",2)
			if w > 0: got.append("water")
			if s.give("medicine",1) > 0: got.append("medicine")
			if s.roll(50) and s.give("batteries",2) > 0: got.append("batteries")
			s.change_mood(8)
			return "Military rations, stamped and sealed. You carry back %s. Mood +8." % (", ".join(got) if not got.is_empty() else "what you have room for"),
		"lose":func():
			if kind != "": ev.spend_light(kind)
			var dmg: int = ev.hurt(6,12)
			return "Two of them are already at the crate, pulling at the straps with their teeth. One turns. You run. Health -%d." % dmg})
	choice({"label":"Wait for daylight","sleep":true,"win":func():
		if s.roll(35):
			s.give("food",1)
			return "At dawn the crate is torn open and empty, except for one tin rolled under a root. Food +1."
		return "At dawn the crate is torn open and empty. Bootprints, and other prints."})

func stranger() -> void:
	var trap: bool = s.roll(15)
	card(TITLES.f_stranger,"A man's voice, close to the door, quiet. \"I'm not coming in. I've more than I can carry. I'm leaving it by your wheel.\" Footsteps, going.")
	choice({"label":"Fetch it now","hint":"Probably what he said.",
		"win":func():
			if trap:
				var lost: String = ev.lose_random(2)
				var dmg: int = ev.hurt(4,8)
				return "There's nothing by the wheel. The shove comes from behind; he's inside before you are, and out again with %s. Health -%d." % [lost,dmg]
			var f: int = s.give("food",2)
			var w: int = s.give("water",3)
			s.change_mood(6)
			return "A gym bag by the rear wheel: tins and a jug. %s %s Mood +6. You wish you'd said thank you." % [plus(f,"Food"),plus(w,"Water")]})
	choice({"label":"Wait for morning","sleep":true,"win":func():
		if trap: return "In the morning there's nothing by the wheel. Only the shape of someone who sat there a long time, watching the door."
		var f: int = s.give("food",2)
		return "In the morning the bag is still there, half of it. Something got the rest. Food +%d." % f})

func roadkill(warned: bool) -> void:
	var wolves: bool = s.roll(25 + 5*s.danger_tier())
	card(TITLES.f_roadkill,"Brakes on the road, a heavy thud, a car that doesn't stop. Out on the asphalt something big kicks once and lies still. A deer." + (" The dog won't stop whining at the dark beyond it." if warned and wolves else ""))
	var kind: String = ev.light_label()
	var go = s.chance(75 if not wolves else 40,[[ev.dog_ok(),10,"the dog comes along"],[kind != "",10,"you have a light"]])
	if s.blade() != "": choice({"label":"Butcher it on the road","pct":go.pct,"reasons":go.reasons,"hint":"Meat for days. You'll be out there a while.",
		"win":func():
			if kind != "": ev.spend_light(kind)
			var m: int = s.give("raw_meat",s.rng_int(2,4))
			return "You cut meat off the deer with the %s, and listen to every sound in the trees. Raw meat +%d. Cook it before it turns." % [s.blade().to_lower(),m],
		"lose":func():
			if kind != "": ev.spend_light(kind)
			var dmg: int = ev.hurt(8,15)
			var m: int = s.give("raw_meat",1)
			return "Three wolves come into the light. You drag some of the meat back with you, but one of them bites you. Health -%d. Raw meat +%d." % [dmg,m]})
	choice({"label":"Leave it to the dark","sleep":true,"win":func(): return "By morning it's gone, dragged into the trees. A long red smear to the ditch."})

func cat() -> void:
	card(TITLES.f_cat,"The cat comes in through the roof hatch gap and drops something on your chest, very pleased with itself.")
	choice({"label":"See what it is","win":func():
		var r: float = h.rng.randf()
		if r < 0.1:
			s.sick = maxi(s.sick,2)
			return "The cat brings a rat that isn't quite dead. It bites you, and by morning your hand is swollen. You're sick."
		if r < 0.45:
			s.give("raw_meat",1)
			return "The cat brings a fat vole. It isn't much, but it is meat. Raw meat +1."
		if r < 0.6:
			s.give("batteries",1)
			return "The cat brings a battery. Where did it get it? Batteries +1."
		s.change_mood(6)
		return "A pine cone, carefully killed. You praise it anyway and it purrs all night. Mood +6."})

func barrel() -> void:
	card(TITLES.f_barrel,"Between the gusts you hear it: a rain barrel by an old shed down the road, overflowing, water spilling over the rim.")
	var go = s.chance(85,[[s.danger_tier() >= 2,-10,"it's not safe to be slow out there"]])
	var can: int = s.jobs.carry()
	if can > 0: choice({"label":"Fill up from it","pct":go.pct,"reasons":go.reasons,
		"win":func():
			var w: int = s.give("water",can)
			return "It's clean, cold rainwater. You fill what you have. Water +%d." % w,
		"lose":func():
			var w: int = s.give("water",maxi(1,can/2))
			var dmg: int = ev.hurt(3,7)
			return "Something comes around the shed while you fill the second jug. You drop it and run. Water +%d. Health -%d." % [w,dmg]})
	choice({"label":"Not tonight","sleep":true,"win":func(): return "You listen to it overflow until you fall asleep."})

func farm(warned: bool) -> void:
	var r: float = h.rng.randf()
	var kind := "kind" if r < 0.45 else ("empty" if r < 0.8 else "turned")
	card(TITLES.f_farm,"Across the field a farmhouse window lights up. A lamp, carried from room to room. Then it stops in the kitchen." + (" The dog stares at it, quiet." if warned else ""))
	choice({"label":"Walk over and knock","hint":"Could be people. Could be anything.",
		"win":func():
			match kind:
				"kind":
					var f: int = s.give("food",2)
					s.change_mood(10)
					return "An old couple, frightened and polite. They give you a jar of soup and two tins, and ask nothing at all. %s Mood +10." % plus(f,"Food")
				"empty":
					return "Nobody answers. The lamp is on a timer, still running off a car battery. You take what you can find: %s." % ev.random_loot(2)
			h.scares().hit(0.9)
			var dmg: int = ev.hurt(10,18)
			if s.roll(35): s.wound = maxi(s.wound,1)
			return "The door opens before you knock. It was carrying the lamp. Health -%d." % dmg})
	choice({"label":"Turn off your own lights and wait","sleep":true,"win":func():
		return "Near dawn the lamp goes out. Nobody comes."})

# ---------- mornings ----------

var last_bag := -99
func morning() -> bool:
	if not left_outside.is_empty() and int(left_outside.day) == h.day:
		var f: String = left_outside.fate
		left_outside = {}
		if s.roll(55):
			fate = f
			s.morning_active = true
			h.event_active = true
			card("Still on the step","The thing on the step is still there in the morning light.")
			choice({"label":"Take it in","win":func(): return await open_rustle()})
			return true
		h.message.text = "Whatever was on the step is gone. Torn plastic in the grass."
	if h.day < 3 or not s.roll(12): return false
	s.morning_active = true
	h.event_active = true
	if s.roll(50) and h.day-last_bag > 25:
		last_bag = h.day
		card("A bag on the hood","Someone left a bag on the hood in the night. Inside: tins with the labels torn off, and a bottle.")
		choice({"label":"Keep it","win":func():
			var f: int = s.give("food",2)
			var w: int = s.give("bottle",1)
			if s.roll(10):
				s.sick = maxi(s.sick,2)
				return "One of the tins was blown. You find out after eating it, and spend the morning on the step. Food +%d." % f
			return "You take the tins%s. Food +%d." % [" and a bottle of water" if w > 0 else "",f]})
	elif s.place.left("forage") > 0 and not s.seasons.winter:
		# v68: the place's own bushes, and picking takes time.
		card("Berry bushes","Behind the camper, bushes heavy with dark berries the birds haven't stripped.")
		choice({"label":"Pick them · 1 daylight","win":func():
			if not h.spend_energy(): return "You're too tired to pick them now."
			s.place.take("forage")
			var f: int = s.give("food",s.rng_int(1,3))
			if s.roll(10) and not s.has_trait("scholar"):
				s.sick = maxi(s.sick,2)
				return "Some of them were the wrong kind of berries. Food +%d. You're sick." % f
			s.change_mood(3)
			return "You pick the berries, and they are good to eat. Food +%d. Mood +3." % f})
		choice({"label":"Leave them","win":func(): return "You leave the berries. They could be poisonous."})
	else:
		s.morning_active = false
		h.event_active = false
		return false
	return true
