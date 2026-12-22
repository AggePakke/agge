extends RefCounted
# Still Here v42: something to drive towards, and ways for a run to end
# other than dying.
#
# - The radio (or, later, a hand-painted sign) tells you about a ferry at
#   Sioux Narrows that still takes people across the lake. It is a random, unknown number of drives
#   away. The ferrymen want food and water for the crossing.
# - Three torn pages of a ranger's logbook can be found: in the locked box, in
#   a passenger's last story, and once in a while when you search a stop.
#   Together they show the way to Whitefish Island, past the ferry.
# - An army convoy may pass on the highway after day 14. A flare can stop it.
# Endings: death, ferry (with your passenger or alone), convoy, island.

# v47 (Agge): nobody knows how far it is. Each run puts the ferry somewhere
# between a few weeks and a few months of driving, and the game never shows
# a number. Hints only get vaguer or warmer.
const GOAL_MIN := 10
const GOAL_MAX := 40
var goal := 0
var last_hint := ""
const FARE := {"food":4,"bottle":4}
# v53 (Agge): the true ending is earned by collecting, as in DSWTF. The map
# pages show the way to Whitefish Island; a boat needs these four parts.
const PARTS := {"motor":"an old outboard motor, seized but whole","prop":"a spare boat propeller","fuel_line":"a boat fuel line with a squeeze bulb","plugs":"a box of new spark plugs"}
const ENDINGS := {
	"death":"Dead on the road",
	"ferry":"The ferry",
	"ferry_alone":"The ferry, alone",
	"convoy":"The convoy",
	"island":"Whitefish Island",
}
const PAGES := {
	"box":"a torn logbook page, folded small. A ranger's hand: \"Day 40. The dogs bark at the sick ones before we can see anything wrong. Moved the station to the island.\"",
	"story":"a page they kept in their wallet: \"Whitefish Island. The fire tower. Boats leave from the old fish camp, north of the ferry.\"",
	"search":"a logbook page under a seat, stained with coffee: a hand-drawn map of a shoreline, an island, and a tower marked with an X.",
}

var s
var h
var drives := 0
var ferry_heard := false
var sign_seen := false
var pages: Array = []
var parts: Array = []
var convoy_seen := false
var arrived_day := -1

func setup(survival) -> void:
	s = survival
	h = survival.h

func goal_drives() -> int:
	if goal <= 0: goal = h.rng.randi_range(GOAL_MIN,GOAL_MAX)
	return goal

func stops_left() -> int:
	return maxi(0,goal_drives()-drives)

# No numbers, only a feeling for the distance.
func distance_line() -> String:
	var left := stops_left()
	var opts: Array
	if left <= 0: opts = ["Sioux Narrows is just ahead."]
	elif left <= 3: opts = ["The signs for Sioux Narrows come thick now. It can't be far.","You can smell the lake on the wind. Close."]
	elif left <= 10: opts = ["Someone has painted FERRY and an arrow on a mailbox. Still north.","More cars on the road point the same way you're going."]
	elif left <= 25: opts = ["Sioux Narrows is somewhere north. Nobody can say how far.","North. Always north. The road just keeps going."]
	else: opts = ["Sioux Narrows feels very far away.","The map says north, a long way north."]
	last_hint = opts[h.rng.randi() % opts.size()]
	return last_hint

# ---------- Radio and signs ----------

# Called from survival.listen_radio. Returns a line, or "" for the usual hints.
func radio_line() -> String:
	var cal: String = s.story.radio_line()
	if cal != "": return cal
	if not ferry_heard and h.day >= 2:
		ferry_heard = true
		return "A calm voice, the same words on a loop: \"... Sioux Narrows crossing. The ferry runs. Bring food and water for the crossing. North on 71. Sioux Narrows ...\" %s" % distance_line()
	if ferry_heard and h.rng.randf() < 0.2:
		return "Under the static, a different voice, a woman's: \"... Whitefish Island ... the fire tower is safe ... no ferry goes there. You need your own boat, and a motor that runs ...\""
	if ferry_heard and h.rng.randf() < 0.4:
		return "The ferry broadcast again, weaker now. %s" % distance_line()
	return ""

# After each drive: arrival, the convoy, or a sign. True when a card opened.
func on_drive() -> bool:
	drives += 1
	final_step = 0
	s.horde.on_drive()
	s.rival.on_drive()
	var stranger: String = s.rival.maybe_stranger()
	if stranger != "" and s.jobs.pending_note == "": s.jobs.pending_note = stranger
	if s.jobs.pending_note == "": s.jobs.pending_note = s.people.on_drive()
	if s.jobs.pending_note == "" and h.company != null: s.jobs.pending_note = h.company.on_drive()
	if s.jobs.pending_note == "" and s.keep != null: s.keep.on_drive()
	s.lift_drive()
	if not ferry_heard and not sign_seen and drives >= 8:
		sign_seen = true
		ferry_heard = true
		s.jobs.pending_note = "A sheet of plywood nailed to a pole, red paint: FERRY RUNS. SIOUX NARROWS. FOOD + WATER FOR PASSAGE. " + distance_line()
	elif ferry_heard and drives < goal_drives() and h.rng.randf() < 0.25 and s.jobs.pending_note == "":
		s.jobs.pending_note = distance_line()
	if drives >= goal_drives():
		arrival_card()
		return true
	if s.story.on_drive(): return true
	if s.jobs.pending_note == "": s.jobs.pending_note = preload("res://signs.gd").on_drive(s.story)
	if not convoy_seen and h.day >= 14 and s.roll(14):
		convoy_card()
		return true
	return false

# ---------- Boat parts ----------

# v56: clues. A note, a scratched map, a message on a wall: each one says
# where something useful for the crossing might be, and for the next few
# searches parts turn up more often. They also tell the story of the island.
var lead := 0
var clues_found := 0
const CLUES := [
	"Pinned inside a cupboard: \"Took Dad's outboard to the marina at Nestor Falls. If you read this, that's where we went.\"",
	"Scratched into a picnic table: WHITEFISH ISL. TOWER. BOATS ONLY. Under it, in different handwriting: they let kids in.",
	"A receipt from a marine shop, the back covered in a list: plugs, fuel line, bulb, prop pin. Circled twice.",
	"A road map with the lake shaded in pencil, and a route along the shore to the boat launches. Someone has crossed out two of them.",
	"A spray-painted arrow on a barn wall, pointing north: ISLAND - BRING YOUR OWN BOAT.",
	"In a glove box, a ranger's notepad: \"Fire tower lit again. Signal is three flashes. They have a doctor.\""]

func find_clue() -> String:
	if parts.size() >= PARTS.size() and clues_found >= CLUES.size(): return ""
	var text: String = CLUES[clues_found % CLUES.size()]
	clues_found += 1
	lead = 3
	return text + " (It feels like a lead.)"

func lead_boost() -> float:
	if lead <= 0: return 1.0
	lead -= 1
	return 2.5

func find_part() -> String:
	var missing := []
	for id in PARTS:
		if not id in parts: missing.append(id)
	if missing.is_empty(): return ""
	var id: String = missing[h.rng.randi() % missing.size()]
	parts.append(id)
	var text := "You also find %s." % PARTS[id]
	if parts.size() == 1: text += " Someone could get a boat across the lake with this, and the rest of what a boat needs."
	elif missing.size() == 1: text += " That's everything a boat needs. Now you only need to know where to go."
	else: text += " Another piece of a boat."
	return text

func parts_line() -> String:
	if parts.is_empty(): return ""
	var have := []
	for id in parts: have.append(str(PARTS[id]).split(",")[0])
	return "For a boat: " + ", ".join(have) + "."

# ---------- Pages ----------

func find_page(id: String) -> String:
	if id in pages: return ""
	pages.append(id)
	var text := "You also find %s" % PAGES[id]
	if pages.size() == 3: text += " The three pages fit together. It's a way to the island, past the ferry."
	elif pages.size() == 2: text += " It matches the other page. There must be one more."
	else: text += " It looks like part of something bigger."
	return text

# ---------- Cards ----------

func card(title: String, body: String) -> void:
	h.clear_choices()
	s.morning_active = true
	h.event_active = true
	s.after_card = h.open_stop
	s.show_card(title,body)
	s.result_title = title

func passenger_name() -> String:
	return str(s.passenger.get("name","")) if not s.passenger.is_empty() else ""

func arrival_card() -> void:
	arrived_day = h.day
	var who := passenger_name()
	var body := "The road ends at the water. A steel ferry sits at the dock with men in orange vests and rifles on the ramp. Behind them, the far shore is dark and quiet. One of them points at your camper, then holds up his fingers: food and full bottles of water, for the crossing."
	if who != "": body += " He looks at %s for a long time." % who
	card("Sioux Narrows",body)
	if pages.size() >= 3:
		var ready: bool = parts.size() >= PARTS.size()
		var b: Button = s.add_choice({"label":"Follow the ranger's map","hint":"North along the shore to the old fish camp, and a boat to the island." if ready else "The map shows the way, but you'd need a motor, a propeller, a fuel line and spark plugs for a boat.",
			"win":func(): start_final(); return null})
		b.disabled = not ready
	s.add_choice({"label":"Pay and board","cost":FARE,"hint":"They check everyone for bites.","win":board})
	s.add_choice({"label":"Not yet","hint":"The ferry runs every day.",
		"win":func():
			drives = goal_drives()-1
			return "You pull off along the shore road to find what they want. The men on the ramp watch you go. The ferry runs every day; next time you drive down, it will be there."})

func board():
	var p: Dictionary = s.passenger
	if not p.is_empty() and p.get("bitten",false):
		s.show_card("The ramp","They roll up %s's sleeves and find the bite you missed. The rifles come up. \"Not them. You can come.\"" % p.name)
		s.add_choice({"label":"Go without them","win":func(): ending("ferry_alone"); return null})
		s.add_choice({"label":"Stay with them","win":func():
			drives = goal_drives()-1
			s.trust_change(20)
			return "You walk back to the camper with %s. Neither of you says anything for a long time." % p.name})
		return null
	ending("ferry")
	return null

func convoy_card() -> void:
	convoy_seen = true
	card("The convoy","Engines. Three green army trucks come down the highway towards you with their lights on, fast. They won't stop for a camper on the shoulder.")
	# v69: only with a flare you actually have (it used to be offered without one).
	if s.gear.offer("Flare"):
		var flare: Dictionary = s.chance(75,[])
		s.add_choice({"label":"Fire the flare across the road","item":"Flare","pct":flare.pct,"reasons":flare.reasons,
			"win":func():
				s.gear.use_up("Flare")
				ending("convoy"); return null,
			"lose":func():
				s.gear.use_up("Flare")
				return "The flare skips off the asphalt and dies. The trucks swerve round it and are gone."})
	s.add_choice({"label":"Stand in the road and wave","pct":20,
		"win":func(): ending("convoy"); return null,
		"lose":func():
			s.damage(10)
			return "The first truck doesn't slow. You throw yourself into the ditch. Health -10."})
	s.add_choice({"label":"Let them pass","win":func(): return "You watch their taillights go. Maybe they weren't stopping for anyone."})

# ---------- v69 (Agge's idea 10): the last days at the fish camp ----------
# Three mornings of work on the boat, three nights by the water with the
# tower's light across the bay. Then you cast off.
var final_step := 0
var final_leak := false
const FINAL_NIGHTS := ["lys","raab","vandrere"]

func start_final() -> void:
	final_step = 1
	final_leak = false
	card("The fish camp","A shore track ends at a fish camp. A boat lies hull up on blocks. Across the water, the tower. A few days' work.")
	s.add_choice({"label":"Start in the morning","win":func(): return "You park the camper with its nose to the water."})

# Which night it is out here, for pick_tonight.
func final_night() -> String:
	if final_step < 1 or final_step > FINAL_NIGHTS.size(): return ""
	return FINAL_NIGHTS[final_step-1]

# The morning card while the boat isn't ready.
func final_morning() -> bool:
	if final_step < 1: return false
	match final_step:
		1:
			card("The boat","The motor goes on the transom. It's heavy, and the bolts are rusted.")
			var b: Button = s.add_choice({"label":"Fit the motor · 2 daylight","win":func():
				h.spend_energy()
				h.spend_energy()
				final_step = 2
				return "By afternoon it sits on the stern, crooked but tight."})
			b.disabled = h.energy < 2
			s.add_choice({"label":"Not today","win":func(): return "You sit on the dock and watch the tower."})
		2:
			card("The hull","Daylight shows through a seam in the hull, a hand's width long.")
			s.add_choice({"label":"Tape it from both sides","cost":{"tape":1},"win":func():
				final_step = 3
				return "Tape, then tar from a can in the shed. It'll hold."})
			s.add_choice({"label":"Stuff it with rags","win":func():
				final_step = 3
				final_leak = true
				return "Rags and a board. It'll have to do."})
		3:
			card("Fuel","The motor is dry. The only fuel for miles is in the camper's tank.")
			var f: Button = s.add_choice({"label":"Siphon the camper","win":func():
				s.jobs.fuel = maxi(0,s.jobs.fuel-12)
				h.update_fuel_gauge()
				final_step = 4
				return "Your mouth tastes of gas for an hour. The can is full."})
			f.disabled = s.jobs.fuel < 12
			if f.disabled: f.tooltip_text = "The tank is nearly empty."
			s.add_choice({"label":"Not today","win":func(): return "The can stays empty another day."})
		_:
			card("The water","Flat water, and mist. The tower is right there.")
			s.add_choice({"label":"Cast off","win":func():
				ending("island")
				return null})
	return true

# ---------- Endings ----------

func ending(id: String) -> void:
	var who := passenger_name()
	var text := ""
	match id:
		"ferry":
			text = "The ramp lifts behind you. The engine shudders, and the shore with the trees and the dark road slides away." + (" %s stands at the rail and doesn't look back." % who if who != "" else "") + (" The dog lies down on your feet." if h.has_dog else "") + " On the far side there are lights, and people, and soup."
		"ferry_alone":
			text = "You stand at the rail. On the dock, %s gets smaller and smaller and doesn't wave. You made it across. You'll think about that dock for the rest of your life." % who
		"convoy":
			text = "The lead truck brakes hard. A soldier with a tired face looks at your camper, at you, and opens the tailgate. \"Get in. Leave the van.\"" + (" They let the dog come." if h.has_dog else "") + " The camper gets smaller in the dust behind you."
		"island":
			text = ("Halfway across, the rags let go and you bail with your hands. " if final_leak else "") + "The motor coughs twice, then runs, and the fire tower rises out of the mist with smoke from its chimney." + (" %s steers the last stretch." % who if who != "" else "") + " Someone on the dock is waving. Nobody here has a rifle."
	text += s.story.ending_line(id)
	s.end_run(text,id,ENDINGS[id])

# ---------- v58: the island kit on the rear shelf ----------
# What you've found toward the true ending sits where you can see it: the
# boat parts on top of the open shelf, the logbook pages pinned beside the
# window. Fixed places; they only appear, never move.
const PART_ART := {"motor":["boat_outboard_motor",0.32,Vector3(-0.02,1.17,-4.16)],"prop":["boat_propeller",0.16,Vector3(0.17,1.17,-4.14)],
	"fuel_line":["boat_fuel_line",0.12,Vector3(0.33,1.17,-4.14)],"plugs":["boat_spark_plugs",0.1,Vector3(0.49,1.17,-4.12)]}
var shelf := {}

func sync_shelf() -> void:
	if h.world == null or h.stage == null: return
	for id in PART_ART:
		var want: bool = id in parts
		if want and not shelf.has(id):
			var a: Array = PART_ART[id]
			shelf[id] = shelf_sprite(str(a[0]),float(a[1]),a[2])
		if shelf.has(id) and is_instance_valid(shelf[id]): shelf[id].visible = want
	for i in 3:
		var key := "page%d" % i
		var want_p: bool = i < pages.size()
		if want_p and not shelf.has(key):
			shelf[key] = shelf_sprite("logbook_page",0.17,Vector3(-0.54+i*0.12,1.45 - (i%2)*0.03,-4.38),true)
			shelf[key].rotation_degrees.z = [-6,4,-2][i]
		if shelf.has(key) and is_instance_valid(shelf[key]): shelf[key].visible = want_p

func shelf_sprite(art: String, height: float, foot: Vector3, wall: bool = false) -> Sprite3D:
	var tex: Texture2D = h.stage.load_picture(art)
	var sp := Sprite3D.new()
	sp.texture = tex
	sp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	sp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	if tex != null: sp.pixel_size = height/tex.get_height()
	sp.position = foot + Vector3.UP*(height*0.5 if not wall else 0.0)
	sp.shaded = false
	h.world.add_child(sp)
	return sp
