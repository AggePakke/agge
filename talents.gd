extends RefCounted
# v0.96 (Agge 2026-12-22): "abilities have no downside, the person may have
# one", "three possible gifts each", "useful, balanced, and no two alike", and
# "most of them hold something out to you at night; they can be wrong".
#
# One table, one line per person:
#   every  days between two uses. 0 = it is always there while they ride.
#   act    what the button says (only for the ones you ask by day)
#   is     what they can do, as the card says it
#   ask    how they bring it up themselves when it would help
#   hold   what they say when they hold something out in the night (%s = it)
#   gifts  three things they may bring. Capitals are gear, the rest is stock.
#   spare  what they bring when you already have all three
#   night  the kind of night they can take off your hands
# Nothing here ever costs anything. What they are like to live with is in
# characters.gd, company.gd and odd.gd.

const T := {
	"dale":{"every":4,"act":"Let Dale take the wheel","is":"Drives a leg for you now and then. It costs no daylight and none of your fuel.",
		"ask":"\"I can take the wheel for a stretch,\" says Dale. \"No charge. I've got a can of my own.\"","hold":"\"Try this,\" says Dale. He's holding out %s.",
		"gifts":["Jumper cables","Flashlight","tape"],"spare":["food"]},
	"casey":{"every":3,"act":"Let Casey at the engine","is":"Gets a badly worn camper most of the way back, every third day.",
		"ask":"\"She's hurting,\" says Casey, with one hand on the engine cover. \"Let me at her. She asked.\"","hold":"Casey holds out %s. \"SHE thinks this.\"",
		"gifts":["Patch kit","tape","scrap"],"spare":["wood"]},
	"asha":{"every":4,"act":"Let Asha treat you","is":"Closes wounds and gets you back on your feet, every fourth day.",
		"ask":"\"Sit down,\" says Asha. \"I want to look at you properly.\"","hold":"Asha pushes %s into the light. \"This. Quickly.\"",
		"gifts":["medicine","bandages","Water filter"],"spare":["food"]},
	"joyce":{"every":0,"is":"Spots it before it breaks out. Sickness, fever and bad wounds don't last a night.",
		"hold":"Joyce holds out %s without looking up. \"This one.\"",
		"gifts":["medkit","bandages","blankets"],"spare":["food"]},
	"tiny":{"every":3,"act":"Let Tiny trade something","is":"Takes one thing you don't need and comes back with one you do, every third day.",
		"ask":"\"Anything you can spare?\" says Tiny. \"I know a guy who owes.\"","hold":"Tiny slides %s across the table. He doesn't say why.",
		"gifts":["medicine","Pocketknife","batteries"],"spare":["food"]},
	"mira":{"every":2,"act":"Let Mira cook","is":"Makes a real meal out of nothing, every second day.",
		"ask":"\"Don't open anything,\" says Mira. \"Give me ten minutes and that pot.\"","hold":"\"Here, here, here,\" whispers Mira. She's got %s.",
		"gifts":["food","matches","Pot"],"spare":["food"]},
	"pearl":{"every":4,"act":"Nana's big breakfast","is":"Makes a breakfast that puts an hour back in the day, every fourth day.",
		"ask":"\"You're dead on your feet, dear,\" says Nana Pearl. \"Sit. Nana will make you a proper plate.\"","hold":"\"Take this, dear,\" says Nana Pearl, and holds out %s.",
		"gifts":["raw_meat","Enamel mug","Cutting board"],"spare":["food"]},
	"henning":{"every":0,"is":"Knows the roads up here. When it splits, he can tell you where both ways go.",
		"hold":"Earl has already got up for %s. \"This'll do it.\"",
		"gifts":["Binoculars","food","wood"],"spare":["wood"]},
	"kenzie":{"every":3,"act":"Send Kenzie out the back","is":"Slips out and brings back one thing you're short of, without a sound. Every third day.",
		"ask":"Kenzie has her boots on. \"Two minutes. Nobody'll even see me.\"","hold":"Kenzie taps you with %s. \"This?\"",
		"gifts":["Flashlight","food","Wool socks"],"spare":["food"]},
	"dewey":{"every":0,"is":"Comes back with firewood every single day. He doesn't know where from.",
		"hold":"\"Yo,\" whispers Dewey. \"Yo. What about, like, %s?\"",
		"gifts":["matches","food","blankets"],"spare":["wood"]},
	"lenny":{"every":3,"act":"Ask Lenny about tonight","is":"Can tell you what the night will bring, every third day.",
		"ask":"\"It's tonight,\" says Lenny. \"I've got it on the wall. Do you want to know or not?\"","hold":"\"They don't expect %s,\" whispers Lenny, and holds it out.",
		"gifts":["Radio","batteries","Binoculars"],"spare":["food"]},
	"billy":{"every":0,"is":"Has you up with the sun, however bad the night was.",
		"hold":"Billy holds out %s in both paws. \"FOR YOU, FRIEND!\"",
		"gifts":["food","Flare","bottle"],"spare":["food"]},
	"mortimer":{"every":4,"act":"Let Mortimer board the door","is":"Boards up the door so it holds for three nights, every fourth day.",
		"ask":"\"That door,\" says Mortimer. \"May I? I've such nice nails.\"","hold":"\"If I may suggest,\" says Mortimer. He presents %s on an open palm.",
		"gifts":["Hand saw","Rope","Crowbar"],"spare":["wood"]},
	"crystal":{"every":0,"is":"Has done the windows. No light gets out, whatever you leave burning.",
		"hold":"Crystal dangles %s at you. \"Obviously, sweetie.\"",
		"gifts":["tape","blankets","Enamel mug"],"spare":["food"]},
	"brock":{"every":3,"act":"","is":"Goes out and deals with the dead for you, every third night.",
		"ask":"Brock is on his feet, rolling his neck. \"Mine, bro. Say it.\"","hold":"Brock shoves %s at your chest. \"This, bro.\"",
		"gifts":["Crowbar","food","Wool socks"],"spare":["food"],"night":"dead"},
	"hank":{"every":2,"act":"Let Hank go hunting","is":"Goes out alone and comes back with meat, every second day.",
		"ask":"Hank is loading, slowly. \"Something's out there. I can be back by dark.\"","hold":"Hank has %s ready. He's had it ready a while.",
		"gifts":["Snare","Hatchet","raw_meat"],"spare":["raw_meat"]},
	"raven":{"every":3,"act":"","is":"Can ask the strange ones to leave, every third night. They do.",
		"ask":"Raven sits up. \"I know that one,\" she says. \"I can ask it.\"","hold":"Raven holds out %s. \"She says this.\" There's nobody there.",
		"gifts":["Lantern","matches","Bird charm"],"spare":["food"],"night":"strange"},
	"winnie":{"every":5,"act":"","is":"Can scream away anything that comes at night, every fifth night.",
		"ask":"\"Cover your ears, duckling,\" says Winnie, and puts a hand to her jaw.","hold":"Winnie holds out %s. It's a little wet. \"Here, duckling.\"",
		"gifts":["Flare","blankets","food"],"spare":["food"],"night":"any"},
	"smiley":{"every":4,"act":"Let Smiley go visiting","is":"Walks among the dead and brings back something that was somebody's, every fourth day.",
		"ask":"Smiley is standing by the door. \"Neighbors,\" he says. \"Shall I?\"","hold":"Smiley holds up %s next to his own smile.",
		"gifts":["Pocketknife","Flashlight","Binoculars"],"spare":["food"]},
	"marina":{"every":0,"is":"Leaves more water in the jug every morning than there was when you went to bed.",
		"hold":"Marina lets go of %s in your lap. It's cold.",
		"gifts":["Fishing rod","Water bladder","bottle"],"spare":["food"]},
	"vince":{"every":0,"is":"Never sleeps. What he holds out to you in the night is always the right thing.",
		"hold":"\"Buddy. BUDDY. I've got just the thing.\" Vince is holding out %s.",
		"gifts":["medicine","batteries","Flashlight"],"spare":["food"]},
}

const WORD := {"tape":"the tape","medicine":"the pills","bandages":"a bandage","medkit":"the first aid kit","blankets":"the blanket","batteries":"the batteries",
	"food":"a tin from the fridge","raw_meat":"the raw meat","matches":"the matches","wood":"firewood","scrap":"some scrap","bottle":"a bottle of water",
	"dog_food":"the dog food","water":"the water","flashlight":"the flashlight"}

var s
var h
var free_drive := false      # Dale has the wheel for the next leg
var braced_until := -1       # Mortimer's boards
var asked_day := -1          # the last day somebody brought it up themselves
var offers := {}             # how often you took what was held out, and how it went
var trades: Array = []       # what Tiny is offering to take right now

func setup(survival) -> void:
	s = survival
	h = survival.h

func of(p: Dictionary) -> Dictionary:
	return T.get(str(p.get("id","")),{})

func text(p: Dictionary) -> String:
	var t := str(of(p).get("is",""))
	return str(p.get("trait_text","")) if t == "" else "%s %s%s" % [p.name,t[0].to_lower(),t.substr(1)]

# Here, well, not angry with you, and who they said they were.
func able() -> bool:
	var p: Dictionary = s.passenger
	return not p.is_empty() and not s.away() and not p.get("liar",false) and int(p.trust) >= 30 and int(p.get("sick_until",0)) <= h.day

func on(id: String) -> bool:
	return able() and str(s.passenger.id) == id

func wait_days(p: Dictionary) -> int:
	var every: int = maxi(1,int(of(p).get("every",0))-(1 if p.get("told_all",false) else 0))
	return maxi(0,int(p.get("talent_day",-99))+every-h.day)

func ready() -> bool:
	return able() and wait_days(s.passenger) == 0

func spent() -> void:
	s.passenger.talent_day = h.day

const DAYS := ["","tomorrow","in two days","in three days","in four days","in five days"]
func when(p: Dictionary) -> String:
	if int(of(p).get("every",0)) == 0: return ""
	var n := wait_days(p)
	return "You can ask today." if n == 0 else "You can ask again %s." % DAYS[mini(n,5)]

# ---------- by day ----------

func label() -> String:
	return str(of(s.passenger).get("act",""))

# Would it do any good right now?
func useful() -> bool:
	match str(s.passenger.get("id","")):
		"dale": return s.jobs.wear < 100 and not h.night
		"casey": return s.jobs.wear >= 25
		"asha": return h.health < 80 or s.wound > 0 or s.fever > 0
		"mira": return s.satiety < 75
		"pearl": return h.energy < s.day_len
		"mortimer": return braced_until <= h.day
		"tiny": return not spares().is_empty()
	return true

# The better moment, when they bring it up themselves.
func timely() -> bool:
	match str(s.passenger.get("id","")):
		"dale": return h.energy <= 2 or s.jobs.fuel < 30
		"casey": return s.jobs.wear >= 45
		"asha": return h.health < 60 or s.wound > 0
		"mira": return s.satiety < 55
		"pearl": return h.energy <= 2
	return true

# From company.gd, on a calm day. True when the question is on the screen.
func bring_up() -> bool:
	if asked_day == h.day or label() == "" or not useful() or not timely(): return false
	var liar: bool = s.passenger.get("liar",false) and not s.passenger.get("liar_known",false) and int(s.passenger.get("aboard",0)) >= 1
	if not liar and not ready(): return false
	asked_day = h.day
	h.message.text = str(of(s.passenger).ask)
	if h.get("voices") != null: h.voices.narrated(str(s.passenger.id),h.message.text)
	h.clear_choices()
	h.button(label(),func(): use(),h.choices)
	h.button("Not now",h.clear_choices,h.choices)
	return true

func use() -> void:
	var p: Dictionary = s.passenger
	if p.is_empty() or label() == "": return
	h.clear_choices()
	if p.get("liar",false):
		await scene("work")
		p.liar_known = true
		s.trust_change(-5)
		h.message.text = "%s stands there for a while and then sits down again. \"I can't,\" they say. \"I never could. I needed the seat.\"" % p.name
		s.menu_back()
		return
	if not ready() or not useful() or h.animation_busy or h.turning or h.event_active: return
	var id := str(p.id)
	if id == "tiny":
		trade_menu()
		return
	spent()
	s.trust_change(2)
	var out := ""
	match id:
		"dale":
			free_drive = true
			h.v4.drive()
			return
		"casey":
			await scene("work","tick")
			s.jobs.wear = maxi(0,s.jobs.wear-40)
			out = "Casey is under the cover for an hour, mostly listening. When it's shut again the engine sounds ten years younger."
		"asha":
			await scene("near","tear")
			h.health = mini(100,h.health+25)
			s.wound = 0
			s.fever = 0
			out = "Asha works fast and doesn't talk. It hurts, and then it hurts a lot less than it did."
		"mira":
			await scene("work","pour")
			s.feed(42)
			out = "Dandelions, half a stock cube and something out of a jar. You scrape the plate. The fridge is as full as it was."
		"pearl":
			await scene("work","pour")
			s.feed(25)
			h.energy = mini(s.day_len,h.energy+1)
			out = "Eggs. You don't ask where from. You stand up feeling like it's still morning."
		"kenzie":
			await scene("out")
			out = "Kenzie is back before you've counted to a hundred. In her hood: %s. Nobody saw her." % short_of()
		"smiley":
			await scene("out")
			var tool: String = s.jobs.find_gear()
			out = "Smiley comes back over the grass, not hurrying, with %s. There's a name scratched on it." % (article(tool) if tool != "" else short_of())
		"hank":
			await scene("out","shot")
			var n: int = 2 if s.place.left("game") > 0 else 1
			if n == 2: s.place.take("game")
			var got: int = s.give("raw_meat",n)
			out = "One shot, far off. Hank comes back with meat, already dressed." if got > 0 else "Hank comes back with more than you've got room for. He leaves it for the foxes."
		"mortimer":
			await scene("work","thump")
			braced_until = h.day+2
			s.reinforced_night = h.day
			out = "Four planks, countersunk. Mortimer runs a thumb over the join. \"Three nights,\" he says. \"After that one does see some movement.\""
		"lenny": out = "Lenny lays a finger on the yarn. \"Tonight. %s\"" % forecast()
	h.message.text = out
	h.update_status()
	s.set_seat()
	s.menu_back()

func forecast() -> String:
	if s.jobs.WATCH_SIGHTS.has(s.tonight): return str(s.jobs.WATCH_SIGHTS[s.tonight])
	return str(s.RADIO_HINTS.get(s.tonight,"Nothing. They're letting us rest. Ask yourself why."))

# One of the things you have the least of.
func short_of() -> String:
	var pool := ["food","batteries","matches","tape","medicine","bandages","bottle"]
	pool.shuffle()
	pool.sort_custom(func(a,b): return s.amount(a) < s.amount(b))
	for id in pool:
		if s.give(id,1) > 0: return named(id)
	return "nothing you've got room for"

func named(what: String) -> String:
	return {"food":"a tin of food","batteries":"batteries","matches":"matches","tape":"a roll of tape","medicine":"a strip of pills","bandages":"a clean bandage",
		"medkit":"a first aid kit","blankets":"an emergency blanket","raw_meat":"a piece of meat","wood":"an armful of firewood","bottle":"a bottle of water",
		"scrap":"a bag of scrap"}.get(what,article(what))

const PLURAL := ["Binoculars","Wool socks","Jumper cables"]
func article(gear: String) -> String:
	var w := gear.to_lower()
	if gear in PLURAL: return "a pair of "+w if gear != "Jumper cables" else "jumper cables"
	return ("an " if w[0] in "aeiou" else "a ")+w

# Tiny: what you've most of, or have two ways to do. Never the last of it.
func spares() -> Array:
	var out := []
	for id in ["scrap","wood","food","matches","batteries","tape","bottle","raw_meat","blankets","bandages"]:
		if s.amount(id) >= (3 if id in ["scrap","wood","food","matches"] else 2): out.append(id)
	return out.slice(0,3)

func trade_menu() -> void:
	trades = spares()
	h.message.text = "Tiny holds the bag open. \"One thing,\" he says. \"I'll find you something better.\""
	for id in trades:
		h.button("Give him %s" % named(id),func(): trade(id),h.choices)
	h.button("Keep it all",func(): s.passenger_menu(),h.choices)

func trade(id: String) -> void:
	h.clear_choices()
	spent()
	s.give(id,-(3 if id in ["scrap","wood"] else 1))
	await scene("out")
	var tool: String = s.jobs.find_gear() if s.roll(60) else ""
	var got := article(tool) if tool != "" else short_of()
	h.message.text = "Tiny is gone for an hour. He puts %s on the table and wipes his knuckles. \"He remembered,\" he says." % got
	h.update_status()
	s.menu_back()

# ---------- overnight, by themselves ----------

func morning(lines: Array) -> void:
	if braced_until >= h.day: s.reinforced_night = h.day
	if not able(): return
	var n := str(s.passenger.name)
	match str(s.passenger.id):
		"dewey":
			if s.give("wood",1) > 0 and s.roll(50): lines.append("There's more firewood than last night. \"Yo,\" says %s, \"it was just, like, lying in a tree.\"" % n)
		"marina":
			if s.give("water",3) > 0 and s.roll(60): lines.append("The jug is fuller than it was. The floor around it is wet.")
		"joyce":
			if s.sick > 0 or s.fever > 0 or s.wound > 0:
				s.sick = 0
				s.fever = 0
				s.wound = 0
				lines.append("There's a needle mark on your arm and you feel like a person again. \"You were about to be boring,\" says %s." % n)

# ---------- what they bring ----------

func lacks(what: String) -> bool:
	if s.ITEM_NAMES.has(what): return s.amount(what) == 0
	if what == "Flashlight": return not h.has_flashlight
	if what == "Bird charm": return not s.charm
	return s.gear.area_for(what) != null and not s.gear.has(what)

func grant(what: String) -> bool:
	if s.ITEM_NAMES.has(what): return s.give(what,3 if what in ["scrap","matches"] else (2 if what in ["food","batteries","bottle","wood"] else 1)) > 0
	if what == "Bird charm":
		s.charm = true
		s.gear.sync()
		return true
	var a: Node3D = s.gear.area_for(what)
	if a == null: return false
	a.visible = true
	if a.has_meta("intro_hidden"): a.remove_meta("intro_hidden")
	if s.gear.uses.has(what): s.gear.uses[what] = maxi(int(s.gear.uses[what]),1)
	if what == "Flashlight":
		h.has_flashlight = true
		s.give("flashlight",3)
	if h.stage != null: h.stage.sync_stock()
	h.update_status()
	return true

# Agge: 80 % for a thing that suits them and that you haven't got. The rest
# have nothing, and know it.
func gift() -> String:
	var p: Dictionary = s.passenger
	if not s.roll(80):
		s.trust_change(8)
		p.empty_handed = true
		return "%s turns out both pockets. Nothing. \"I'll make it up to you.\"" % p.name
	var fits: Array = of(p).get("gifts",["food"]).filter(func(g): return lacks(g))
	fits.shuffle()
	fits.append_array(of(p).get("spare",["food"]))
	for g in fits:
		if not grant(g): continue
		p.gave = g
		if s.Who.has(str(p.id),"gift"): return s.Who.fill(s.Who.line(p,"gift",""),named(g))
		return s.GIFT_LINES[h.rng.randi() % s.GIFT_LINES.size()] % [p.name,named(g)]
	return "%s offers you something, but there's no room for it." % p.name

# The first time you sit down together there is always something in it.
func first_talk() -> String:
	var p: Dictionary = s.passenger
	if p.get("talked",false): return ""
	p.talked = true
	if p.get("empty_handed",false) or s.roll(35):
		var what: String = short_of()
		if not what.begins_with("nothing"): return "%s finds %s at the bottom of the bag, and looks as surprised as you are." % [p.name,what]
	if s.next_kind == "":
		var k: String = ["lake","house","woods","mountains"][h.rng.randi() % 4]
		s.next_kind = k
		return {"lake":"%s came past a lake not far up the road. Boats, and nobody in them.","house":"%s slept outside a farm up the road two nights ago. The lights never came on.",
			"woods":"%s says there's a logging road coming up. Dry wood everywhere.","mountains":"%s says the road climbs soon. There's a creek you can hear from the car."}[k] % p.name
	s.trust_change(6)
	return "%s talks for a long time. You think you know who this is now." % p.name

# ---------- at the fork ----------

const PLACE := {"lake":"the water","mountains":"the hills and a creek","house":"a farm","woods":"the logging road","roadside":"nothing much. A car or two","campground":"a campground"}
func fork(pair: Array) -> String:
	if not on("henning"): return ""
	return " Earl leans forward. \"Left goes to %s. Right goes to %s.\"" % [PLACE.get(pair[0],pair[0]),PLACE.get(pair[1],pair[1])]

# ---------- at night ----------

func takes(event: String) -> bool:
	match str(of(s.passenger).get("night","")):
		"dead": return event in ["vandrere","tag","under","tyv"]
		"strange": return event in s.MONSTER_EVENTS or event in ["m_stag1","m_stag2","m_stag3","m_deer"]
		"any": return event in s.HOSTILE_EVENTS or event in s.ZOMBIE_EVENTS or event.begins_with("m_")
	return false

const DONE := {
	"brock":["Brock goes out in his undershirt and pulls the door shut behind him. It takes a minute. He's humming when he comes back.","\"Stay,\" says Brock, to you, and goes. You hear three sounds. The last one is him laughing."],
	"raven":["Raven opens the hatch a hand's width and talks to it, low, leaving gaps. Then there's nobody there.","\"She was lost,\" says Raven, and lies down again. Outside it's only trees."],
	"winnie":["Winnie leans out, and the mouth opens, and goes on opening. Then you hear feet, a lot of them, running. You didn't know they could run.","You have your hands over your ears and you still feel it in your teeth. After that, nothing. Not even an owl."]}

# From survival.finalize_night, when the night's choices are on the table.
# Either they take it off your hands, or they hold something out.
func night(event: String) -> void:
	if s.passenger.is_empty() or s.away(): return
	var id := str(s.passenger.id)
	var seat: Node3D = s.gear.area_for("Passenger")
	if seat != null and seat.visible and ready() and takes(event):
		h.message.text = str(of(s.passenger).ask)
		s.register_prepared(seat,{"label":"Let %s do it" % s.passenger.name,"talent":true,"win":func():
			spent()
			s.trust_change(2)
			if event == "m_horde": s.horde.dist = maxi(s.horde.dist,2)
			var d: Array = DONE[id]
			return d[h.rng.randi() % d.size()]},"Let %s do it" % s.passenger.name)
		return
	if s.prepared.is_empty() or int(s.passenger.trust) < 25 or not s.roll(80): return
	hold_out(event)

# How well a choice really does here. The player never sees it.
func worth(c: Dictionary) -> int:
	var pct: int = int(c.get("pct",-1))
	var item := str(c.get("item",""))
	if pct < 0: pct = int(s.ITEM_RELIABILITY.get(item,88)) if item != "" else 90
	return pct+s.item_fit(c)

const DAFT := ["Fishing rod","Enamel mug","Cutting board","Water bladder","Jumper cables","Patch kit","Binoculars","Water filter","Wool socks","Snare"]
func right_odds() -> int:
	if on("vince"): return 100
	if s.passenger.get("liar",false): return 35
	return 68+clampi(int(s.passenger.trust)-50,-10,20)/2

func hold_out(event: String) -> void:
	var real := []
	for area in s.prepared:
		for c in s.prepared[area]:
			var b: Button = c.get("_button")
			if c.get("_bare",false): continue
			if b == null or not b.disabled: real.append([worth(c),area,c])
	if real.is_empty(): return
	real.sort_custom(func(a,b): return a[0] > b[0])
	var pick: Array = real[0]
	var good: bool = s.roll(right_odds())
	if not good:
		var worst: Array = real[real.size()-1]
		if real.size() > 1 and int(worst[0]) < int(real[0][0])-10 and s.roll(60): pick = worst
		else:
			var daft: Array = DAFT.filter(func(l): return s.gear.has(l) and not s.prepared.has(s.gear.area_for(l)))
			if daft.is_empty(): pick = worst
			else:
				var l: String = daft[h.rng.randi() % daft.size()]
				var a: Node3D = s.gear.area_for(l)
				s.register_prepared(a,{"label":"Use the %s" % l.to_lower(),"item":l,"pct":12,"win":func(): return "You'll never know why, but it works."},"Use the %s" % l.to_lower())
				pick = [12,a,s.prepared[a][0]]
	var c: Dictionary = pick[2]
	c["held"] = true
	c["held_right"] = int(pick[0]) == int(real[0][0])
	var what := str(c.get("item",""))
	var key := what
	if what == "":
		var cost: Dictionary = c.get("cost",{})
		if cost.is_empty(): return
		key = str(cost.keys()[0])
		what = str(WORD.get(key,s.ITEM_NAMES.get(key,key)))
	else: what = "the "+what.to_lower()
	var line: String = str(of(s.passenger).get("hold","%s holds out %%s." % s.passenger.name)) % what
	h.message.text = line.left(1).to_upper()+line.substr(1)
	if h.get("voices") != null: h.voices.narrated(str(s.passenger.id),h.message.text)
	s.cast.hold_out(key,pick[1],c,str(c.get("_text",c.label)))

# How often they were right, for the balance runs.
func taken(c: Dictionary, success: bool) -> void:
	var k := "right" if c.get("held_right",false) else "wrong"
	offers[k] = int(offers.get(k,0))+1
	if success: offers[k+"_ok"] = int(offers.get(k+"_ok",0))+1
	s.trust_change(2)

# ---------- seen, not told ----------

# out: up, through the door, and back. work: busy in the camper while time
# passes. near: right beside you.
func scene(kind: String, sound := "") -> void:
	if s.no_cues or h.nightfx == null or h.odd == null: return
	# begin() remembers whether the camper was busy and puts that back at the
	# end, so it has to come before anything here says that it is.
	h.pov.begin()
	h.animation_busy = true
	h.message.text = ""
	var seat: Vector3 = s.cast.SOFA_EDGE+Vector3(0,1.25,0)
	await h.pov.look(seat,0.7,52.0)
	await h.odd.eyes(true,0.45)
	if kind == "out":
		h.sound.play_fx("creak",-10.0)
		h.companion.visible = false
		await h.pov.look(h.pov.DOOR,0.05,56.0)
		await h.odd.eyes(false,0.4)
		await h.pov.wait(1.2)
		if sound != "":
			h.sound.play_fx(sound,-22.0,0.8)
			await h.pov.wait(1.0)
		await h.odd.eyes(true,0.5)
		h.sound.play_fx("creak",-10.0,1.1)
		h.companion.visible = true
		await h.pov.look(seat,0.05,52.0)
	else:
		for i in 3:
			if sound != "": h.sound.play_fx(sound,-12.0,0.95+0.05*i)
			await h.pov.wait(0.55)
	await h.odd.eyes(false,0.5)
	await h.pov.wait(0.5)
	h.pov.end()
	h.animation_busy = false
