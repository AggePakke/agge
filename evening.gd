extends RefCounted
# Still Here v56: before you sleep. When you press END DAY, one short card
# shows how ready the camper is for the night and lets you do the last few
# things: lights, the door, the dog, who keeps watch. Then you sleep.
# Nothing here is new as a rule; it gathers what already matters at night
# into one place, so a bad night can be traced back to the evening.

var s
var h
var done_day := -1
var enabled: bool = not (OS.has_environment("STILL_HERE_REVIEW_DIR") or DisplayServer.get_name() == "headless")

func setup(survival) -> void:
	s = survival
	h = survival.h

func wanted() -> bool:
	return enabled and done_day != h.day and not s.game_over and h.health > 0

func show() -> void:
	var lines := []
	var lit: bool = h.stage.lantern_light.visible
	lines.append("The lantern is on. Light carries a long way at night." if lit else "The lights are off.")
	lines.append("The door is braced." if s.reinforced_night == h.day else "The door is only latched.")
	if h.has_dog:
		if s.dog_hurt > 0: lines.append("The dog is hurt and sleeps heavily.")
		elif s.dog_ready(): lines.append("The dog is fed and lies by the door.")
		else: lines.append("The dog is hungry. It might not wake you.")
	elif s.dog_with == "passenger": lines.append("The dog is out with %s." % str(s.passenger.get("name","them")))
	var p: Dictionary = s.passenger
	var here: bool = not p.is_empty() and not s.away()
	if s.watch_night == h.day: lines.append("Someone will keep watch.")
	elif here: lines.append("%s is already half asleep." % p.name)
	if s.satiety < 40: lines.append("You're going to bed hungry.")
	if s.hydration < 40: lines.append("Your mouth is dry.")
	if s.horde.active: lines.append(s.horde.hint())
	s.jobs.open_card("Before you sleep"," ".join(lines),func(): h.next_day())
	if lit:
		s.add_choice({"label":"Turn the lantern off","hint":"Darkness hides you.","win":func():
			h.stage.set_lantern(false)
			show()
			return null})
	elif h.batteries > 0 or h.lantern_charge_day == h.day:
		s.add_choice({"label":"Leave the lantern on","hint":"Comfort, but it can be seen.","win":func():
			if h.lantern_charge_day != h.day:
				h.batteries -= 1
				h.lantern_charge_day = h.day
			h.stage.set_lantern(true)
			s.change_mood(2)
			show()
			return null})
	if s.reinforced_night != h.day and h.tape > 0:
		var b: Button = s.add_choice({"label":"Brace the door · 1 energy","hint":"Tape and a board. It holds better against hands.","win":func():
			s.jobs.reinforce()
			show()
			return null})
		b.disabled = h.energy <= 0
	if h.has_dog and not s.dog_ready() and h.dog_food > 0 and not h.dog_search_bonus:
		s.add_choice({"label":"Feed the dog","hint":"A fed dog wakes you when something comes.","win":func():
			h.feed_dog()
			show()
			return null})
	if here and s.watch_night != h.day:
		s.add_choice({"label":"Ask %s to keep watch" % p.name,"hint":"Safer night. They'll be tired and short with you.","win":func():
			s.watch_night = h.day
			s.trust_change(-2 if int(p.trust) < 50 else 0)
			show()
			return null})
	s.add_choice({"label":"Sleep","win":func():
		done_day = h.day
		s.continue_night()
		return null})
