extends RefCounted
# Still Here v56: winter, a permanent event (Agge). Some time in the fourth
# or fifth week (different every run) the first snow falls, and it stays.
# From then on: nights eat more of you, cold nights come more often, water
# is harder to find (the streams freeze), hunting and fishing get worse, and
# a lit stove matters. Rain becomes snow you can melt, if you have a fire.
# Radio and the sky warn you a few days ahead.

var s
var h
var winter_day := 0
var winter := false
var warned := false
var melt_day := -1

func setup(survival) -> void:
	s = survival
	h = survival.h
	# v69: on the long dark the winter comes early.
	winter_day = h.rng.randi_range(12,18) if s.hard() else h.rng.randi_range(26,36) if s.gentle() else h.rng.randi_range(18,30)

# Called from overnight(), before the morning text is built.
func morning(lines: Array) -> void:
	var already := winter
	winter = winter or h.day>=winter_day
	if winter and not already and h.survival != null:
		h.survival.note_turn(h.day,"winter came" + (" with no firewood stacked" if int(h.survival.wood) == 0 else ""))
	roll_weather(lines)
	if s.get("gale") != null: s.gale.morning(lines)
	if s.get("quiet") != null: s.quiet.morning(lines)
	if already: return  # v57: the cold now lives in survival.warmth
	# v74: the signs come early and in no fixed order of days, so you can
	# read the season, not count it.
	if h.day == winter_day - 9 - posmod(winter_day,2):
		lines.append("Frost on the windshield this morning. It's gone by noon, but it was there.")
	elif h.day == winter_day - 6:
		lines.append("The birches turned yellow overnight. The wind is taking the leaves.")
	if not warned and h.day >= winter_day - 3:
		warned = true
		lines.append("Geese overhead all morning, flying south in long lines. The air smells of metal.")
	if h.day >= winter_day:
		winter = true
		if h.music != null: h.music.play("winter")
		first_snow_pending = true

var first_snow_pending := false

func first_snow_card() -> bool:
	if not first_snow_pending: return false
	first_snow_pending = false
	s.jobs.open_card("Winter","Snow on the hood. Our tracks are filling in.\nThe nights are colder. I wake up hungry. There's less water under the ice, and the animals are hiding. I can melt snow in a pot over the fire.\nWood I cut now will be wet. The road is slow in the snow, and so are they.")
	h.pines.picture(s,"snow")
	s.add_choice({"label":"Pull the blankets closer","win":func():
		s.change_mood(-4)
		return "Mood -4. You count what's in the fridge twice."})
	return true

# Extra hunger and thirst every night in winter.
func night_hunger() -> int:
	return 6 if winter else 0

# v57: a hot day dries you out by night.
func night_thirst() -> int:
	return 5 if weather == "heat" else 0

func cold_weight(w: Dictionary) -> void:
	if not winter: return
	w["kulde"] = int(w.get("kulde",8))*3 + 6
	w["m_freeze"] = int(w.get("m_freeze",0)) + 6
	for k in ["regn","laek","hagl"]:
		if w.has(k): w[k] = int(w[k]/3) if k == "hagl" else 0

# v0.97: nights belong to the day before them. No stars through a storm, more
# fog after fog, and wind that has already begun.
func sky_weight(w: Dictionary) -> void:
	var by: Dictionary = {"clear":{"stjerner":1.8,"regn":0.8},"heat":{"stjerner":2.0,"regn":0.6,"kulde":0.4},
		"fog":{"stjerner":0.0,"taage":3.0},"wind":{"taage":0.0,"storm":2.0},
		"drizzle":{"stjerner":0.0,"regn":1.6,"laek":1.5},"storm":{"stjerner":0.0,"taage":0.0,"regn":1.3,"laek":2.0}}.get(weather,{})
	for k in by:
		if w.has(k): w[k] = int(round(w[k]*by[k]))

# Frost comes in the week before the winter does, not on the third morning.
func cold_now() -> bool:
	return winter or h.day >= winter_day-7

# The light at night, for the texts.
func moonlit() -> bool:
	return weather in ["clear","heat","wind"]

# v57: the day's weather, told in a sentence, nudging the day's odds.
var weather := "clear"
const WEATHER_TEXT := {
	"fog":["Fog this morning, thick enough to lose the hood in. Things out there won't see you either.","A white fog sits on the road. Sounds come from nowhere."],
	"heat":["It's hot already at dawn. Everything will be thirstier today, you too.","No wind, no cloud, a white sun. A thirsty day."],
	"storm":["Black clouds from the west and rain sideways. A day to stay inside, if you can.","Thunder before breakfast. The road will be a river."],
	"wind":["A hard wind from behind, carrying every sound and smell down the road.","The wind is up. The camper creaks on its springs."],
	"drizzle":["A thin drizzle. You set the %s out and get a little water. Water +1.","Gray drizzle all morning. A little runs off the roof into the %s. Water +1."]}
# v68 (continuity): with nothing to catch it in, the rain just falls.
const DRIZZLE_DRY := ["A thin drizzle on the roof. Nothing to catch it in.","Gray drizzle all morning. It runs off the roof into the mud."]

func roll_weather(lines: Array) -> void:
	var r: float = h.rng.randf()
	if r < 0.55: weather = "clear"
	elif r < 0.70: weather = "fog"
	elif r < 0.80: weather = "heat" if not winter else "clear"
	elif r < 0.87: weather = "wind"
	elif r < 0.92: weather = "storm"
	else: weather = "drizzle" if not winter else "fog"
	if weather == "clear": return
	var t: Array = WEATHER_TEXT[weather]
	if winter and weather=="storm": t=["Snow drives sideways across the road."]
	if weather == "drizzle":
		var vessel := ""
		for v in ["Bucket","Pot"]:
			if h.owns(v): vessel = v.to_lower(); break
		if vessel == "":
			lines.append(DRIZZLE_DRY[h.rng.randi() % DRIZZLE_DRY.size()])
			return
		lines.append(t[h.rng.randi() % t.size()] % vessel)
		s.give("water",1)
		return
	lines.append(t[h.rng.randi() % t.size()])

# For odds: hunting, fishing, foraging and water.
func mods() -> Array:
	return [[winter,-12,"winter: everything is frozen or hiding"],[weather == "fog",6,"the fog hides you"],
		[weather == "heat",-6,"the heat wears you down"],[weather == "wind",-5,"the wind carries your scent"],[weather == "storm",-12,"the storm"],
		s.ankle_mods()[0],s.ankle_mods()[1],[s.past == "hunter",10,"you grew up hunting"],[s.past == "nurse",-6,"you never learned the woods"],[s.past == "mechanic",-5,"your knee"]]

func water_scale() -> float:
	return 0.6 if winter else 1.0

# Snow can be melted on the stove: a winter-only water source.
func can_melt() -> bool:
	return winter and s.stove_day == h.day
