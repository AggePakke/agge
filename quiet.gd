extends RefCounted
# v75 (Agge 2026-12-21): a quiet day or two in a run. Sun, nothing on the
# road, one small good thing. It mixes up the rhythm and lets the player
# lower their guard. The night after is often quiet too, but not always.
# Nothing says so.

var s
var h

const MOMENTS := ["sun","berries","dog","passenger","wash","deer"]

func setup(survival) -> void:
	s = survival
	h = survival.h

func today() -> bool:
	return s.quiet_day == h.day

# Each morning, after the weather. Decides and paints the day.
func morning(lines: Array) -> void:
	var forced: bool = OS.get_environment("STILL_HERE_QUIET") == "1"
	if not forced:
		if s.quiet_count >= 2 or h.day < 6 or h.day - s.quiet_day < 10: return
		if s.horde.active and s.horde.dist <= 1: return
		if s.gale != null and s.gale.coming(): return
		# Rare, and the first one comes by day eighteen or so if none has.
		var pct := 9 if s.quiet_count > 0 or h.day < 16 else 30
		if h.rng.randi_range(1,100) > pct: return
	s.quiet_day = h.day
	s.quiet_count += 1
	s.seasons.weather = "clear"
	s.quiet_moment = pick_moment()
	if s.seasons.winter: lines.append("Blue sky, and the snow too bright to look at. No wind. Nothing on the road at all.")
	else: lines.append("Sun on the hood by seven, and birdsong. Nothing on the road at all.")

func pick_moment() -> String:
	var pool := ["sun","deer"]
	if not s.seasons.winter: pool.append("berries")
	if h.has_dog and s.dog_hurt == 0: pool.append("dog")
	if not s.passenger.is_empty() and not s.away(): pool.append("passenger")
	if s.place != null and s.place.has_water() and not s.seasons.winter: pool.append("wash")
	return pool[h.rng.randi() % pool.size()]

# The morning card, instead of a morning event.
func card() -> bool:
	if not today() or s.quiet_moment == "": return false
	var m: String = s.quiet_moment
	s.quiet_moment = ""
	var pname: String = str(s.passenger.get("name","")) if not s.passenger.is_empty() else ""
	match m:
		"sun":
			s.show_card("A quiet morning","The sun is on the camper early. Warm, the first warm morning in a long time. Birds in the birches, and no other sound.")
			s.add_choice({"label":"Sit in the open door","win":func():
				s.change_mood(8)
				h.health = mini(100,h.health+3)
				return "You sit with your eyes closed and your face in the sun until it moves off you."})
		"berries":
			s.show_card("A quiet morning","Blueberries. A whole slope of them behind the camper, and nobody has been here.")
			s.add_choice({"label":"Pick until your fingers are blue","win":func():
				s.change_mood(4)
				return "Your fingers are blue for hours. Food +%d." % s.give("food",2)})
		"dog":
			s.show_card("A quiet morning","The dog finds a stick and drops it at your feet. Then looks at you. Then at the stick.")
			s.add_choice({"label":"Throw it","win":func():
				s.change_mood(8)
				return "You throw it until your arm aches. The dog would go on all day."})
		"passenger":
			s.show_card("A quiet morning","%s laughs at something on the radio. A real laugh, out loud. Then looks embarrassed, then laughs again." % pname)
			s.add_choice({"label":"Laugh with them","win":func():
				s.change_mood(6)
				s.trust_change(5)
				return "Neither of you can say afterwards what was funny."})
		"wash":
			s.show_card("A quiet morning","The water here is clear and very cold, and the sun is out.")
			s.add_choice({"label":"Wash, properly","win":func():
				s.change_mood(10)
				return "You wash your hair for the first time in a week. You feel like a person."})
		_:
			s.show_card("A quiet morning","A doe and her fawn come out of the trees and cross the clearing. They don't hurry. They don't see you as anything at all.")
			s.add_choice({"label":"Watch them go","win":func():
				s.change_mood(6)
				return "You watch until the trees close behind them."})
	return true

# The night after: usually stars and nothing. Not always.
func night(tonight: String) -> String:
	if not today(): return tonight
	if h.rng.randi_range(1,100) <= 65: return "stjerner"
	return tonight
