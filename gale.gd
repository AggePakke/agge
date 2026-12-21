extends RefCounted
# v75 (Agge 2026-12-21): a real storm. It is seen coming a day or two ahead
# and it cannot be driven away from: it is a whole front, and it finds the
# camper wherever it stands that night. All the player can do is prepare.
#
# What holds and what breaks is fixed and readable, never a dice roll on the
# whole night: a braced door holds, a taped hatch stays shut, a camper tied
# down with rope doesn't throw the jug across the floor, a stop out of the
# tall trees has no branches coming down, a stacked wood pile keeps you warm.
# Each thing left undone costs its own thing in the morning.

var s
var h
var day := -1          # the night it comes
var warned_day := -1   # first warning
var tied := -1         # = day when the camper was tied down for it
var taped := -1        # = day when the hatch was taped for it
var last_day := -20

func setup(survival) -> void:
	s = survival
	h = survival.h

func reset() -> void:
	day = -1
	warned_day = -1
	tied = -1
	taped = -1
	last_day = -20

# Coming within the next two days (and not passed).
func coming() -> bool:
	return day >= h.day

func tonight() -> bool:
	return day == h.day

func save_data() -> Dictionary:
	return {"day":day,"warned":warned_day,"tied":tied,"taped":taped,"last":last_day}

func load_data(d: Dictionary) -> void:
	day = int(d.get("day",-1))
	warned_day = int(d.get("warned",-1))
	tied = int(d.get("tied",-1))
	taped = int(d.get("taped",-1))
	last_day = int(d.get("last",-20))

# Called every morning after the weather. Decides, and shows the signs.
func morning(lines: Array) -> void:
	var forced := OS.get_environment("STILL_HERE_GALE")
	if day < h.day and (forced != "" or (h.day >= 5 and h.day - last_day >= 8 and s.horde.dist > 0 and h.rng.randf() < 0.10)):
		day = h.day + (int(forced) if forced.is_valid_int() else h.rng.randi_range(1,2))
		warned_day = h.day
		tied = -1
		taped = -1
	if day < h.day: return
	var ahead: int = day - h.day
	var winter: bool = s.seasons.winter
	if ahead >= 2:
		lines.append(["The birds are gone from the trees this morning. All of them.","A high, thin haze from the west, and a ring round the sun.","The barometer needle on the dash has dropped further than you have ever seen it."][h.rng.randi() % 3])
	elif ahead == 1:
		lines.append("The sky to the west is the colour of a bruise. The air is heavy and too still." if not winter else "A yellow-grey sky to the west, and no wind at all. Snow light.")
		if h.sound != null: h.sound.play_fx("thunder",-20.0,0.7)
	else:
		lines.append("The wind came up before dawn and hasn't stopped. By evening it will be here." if not winter else "Fine snow hisses along the road. By evening it will be a white wall.")
		s.seasons.weather = "storm"
		if h.sound != null: h.sound.play_fx("thunder",-14.0,0.8)

# For the radio: a storm on the way beats the night's normal forecast.
func radio_line() -> String:
	if not coming(): return ""
	if day - h.day >= 2: return "...severe weather developing in the west... expected in two days... secure all..."
	if day - h.day == 1: return "...gale warning... tomorrow night... stay off exposed roads... secure loose..."
	return "...gale warning in force tonight... do not travel... secure all loose..."

# The camper menu (tool roll) offers the preparations while one is coming.
func tools_buttons() -> void:
	if not coming(): return
	if tied != day:
		var rope: bool = s.gear.has("Rope") or s.gear.has("Paracord")
		var b: Button = h.button("Tie the camper down · 1 daylight",func(): tie(),h.choices)
		b.disabled = h.energy <= 0 or not rope
		b.tooltip_text = "Needs rope."
	if taped != day:
		var t: Button = h.button("Tape the roof hatch shut · 1 daylight",func(): tape_hatch(),h.choices)
		t.disabled = h.energy <= 0 or h.tape <= 0
		t.tooltip_text = "Needs a roll of tape."

func tie() -> void:
	h.clear_choices()
	if not h.spend_energy(): return
	tied = day
	h.message.text = "You run rope over the roof and down to the wheels, and lash everything loose inside."
	h.update_status()

func tape_hatch() -> void:
	h.clear_choices()
	if not h.spend_energy(): return
	s.give("tape",-1)
	taped = day
	s.jobs.leak = 0
	h.message.text = "Tape in a tight X over the hatch and all the way round the seal. Tape -1."
	h.update_status()

# The night. Reads what was done; each gap costs its own thing.
func start(_warned: bool) -> void:
	last_day = h.day
	var winter: bool = s.seasons.winter
	h.play_rain()
	if h.sound != null:
		h.sound.play_fx("thunder",-4.0,0.8)
	if h.get("v4") != null and h.v4.has_method("shake_camera"): h.v4.shake_camera(1.4,0.05)
	s.show_card("The storm","It hits the camper side-on. The whole cabin leans on its springs and the rain comes flat." if not winter else "It hits the camper side-on. Snow comes in under the door in a fine white line.")
	s.add_choice({"label":"Hold on","sleep":true,"win":func(): return outcome()})

func outcome() -> String:
	var held := []
	var lost := []
	var winter: bool = s.seasons.winter
	if s.reinforced_night == h.day: held.append("The braced door holds.")
	else:
		var dmg: int = h.rng.randi_range(4,8)
		h.health = maxi(1,h.health-dmg)
		s.change_mood(-4)
		lost.append("The door tears off its latch and bangs all night until you hold it shut yourself. Health -%d." % dmg)
	if taped == h.day: held.append("The hatch stays shut.")
	else:
		s.jobs.leak = mini(100,s.jobs.leak+40)
		if s.fever == 0 and h.rng.randf() < 0.4: s.fever = 2
		var wet: bool = h.blankets > 0
		if wet: s.give("blankets",-1)
		s.change_mood(-4)
		lost.append("The hatch lifts in the gusts and water pours in." + (" A blanket is soaked through and no good now." if wet else ""))
	if tied == h.day: held.append("Nothing inside moves.")
	else:
		var w: int = s.give("water",-3)
		s.jobs.wear = mini(100,s.jobs.wear+10)
		lost.append("The camper rocks so hard the jug goes over and something under the hood bangs loose. Water %d." % w)
	var kind: String = s.place.kind if s.place != null else ""
	if kind == "woods":
		s.jobs.wear = mini(100,s.jobs.wear+12)
		var hit: int = 0
		if h.rng.randf() < 0.4:
			hit = h.rng.randi_range(3,6)
			h.health = maxi(1,h.health-hit)
		lost.append("A branch comes down on the roof in the trees here." + (" Health -%d." % hit if hit > 0 else ""))
	if winter:
		if s.stove_day == h.day or s.wood > 0: held.append("The stove keeps the cold out.")
		else:
			var c: int = h.rng.randi_range(5,9)
			h.health = maxi(1,h.health-c)
			lost.append("No fire. The cold gets into your bones. Health -%d." % c)
	if lost.is_empty():
		s.change_mood(6)
		held.append("By dawn it has blown over. You were ready for it.")
	else:
		s.energy_debt += 1
	s.note_turn(h.day,"the storm" + (" found you unprepared" if lost.size() >= 2 else ""))
	return " ".join(held + lost)
