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

func close_card(text: String) -> void:
	s.after_card = Callable()
	s.hide_card()
	s.morning_active = false
	h.event_active = false
	h.clear_choices()
	h.update_status()
	if text != "": h.message.text = text

func show() -> void:
	var lines := []
	var lit: bool = h.stage.lantern_light.visible
	lines.append("The lantern is on. Light carries a long way at night." if lit else "The lights are off.")
	lines.append("The door is braced." if s.reinforced_night == h.day else "The door is only latched.")
	if h.has_dog:
		if s.dog_hurt > 0: lines.append("The dog is hurt and sleeps heavily.")
		else: lines.append("The dog lies by the door, ears up.")
	elif s.dog_with == "passenger": lines.append("The dog is out with %s." % str(s.passenger.get("name","them")))
	var p: Dictionary = s.passenger
	var here: bool = not p.is_empty() and not s.away()
	if s.watch_night == h.day: lines.append("Someone will keep watch.")
	elif here: lines.append("%s is already half asleep." % p.name)
	if s.satiety < 40: lines.append("You're going to bed hungry.")
	if s.hydration < 40: lines.append("Your mouth is dry.")
	if s.noise >= 2: lines.append("It was loud today.")
	var coming: bool = s.horde.active and s.horde.dist <= 0
	var can_flee: bool = s.jobs.fuel >= 8 and s.jobs.wear < 100
	if coming: lines.append("They'll reach you tonight. You can hear them from here. " + ("Stay and fight for the camper, or drive off into the dark." if can_flee else "The tank is too low to run. You'll have to hold the camper."))
	elif s.horde.active and s.horde.dist == 1: lines.append("They're close. Another night here and they may be on you.")
	elif s.horde.active: lines.append(s.horde.hint())
	s.jobs.open_card("Before you sleep"," ".join(lines),func(): h.next_day())
	# v58 (sim): the horde never comes without a last chance to leave.
	if coming and can_flee:
		var go = s.chance(75,[[s.jobs.wear >= 60,-15,"the engine is tired"],[h.has_dog and s.dog_hurt == 0,5,"the dog heard them early"]])
		s.add_choice({"label":"Drive off into the dark","pct":go.pct,"reasons":go.reasons,"hint":"No headlights for the first mile.","win":func():
			s.jobs.after_drive()
			s.horde.on_drive()
			h.stop_number += 1
			h.searched_stop = false
			s.place.arrive()
			show()
			return null,
			"lose":func():
			s.jobs.after_drive()
			s.horde.on_drive()
			h.stop_number += 1
			h.searched_stop = false
			s.place.arrive()
			s.jobs.wear = mini(100,s.jobs.wear+12)
			var dmg: int = s.ev.hurt(4,9)
			s.jobs.pending_note = "You hit something in the dark leaving. Health -%d, and the engine took it badly." % dmg
			show()
			return null})
	# v69 (Agge's idea 28): food on the road behind you buys a night.
	if s.ev.side.lure_ok():
		s.add_choice({"label":"Leave food on the road behind","hint":"It costs food. It may buy a night.","win":func():
			var t: String = s.ev.side.lure()
			show()
			h.message.text = t
			return null})
	if lit:
		s.add_choice({"label":"Turn the lantern off","hint":"Darkness hides you.","win":func():
			h.stage.set_lantern(false)
			show()
			return null})
	elif h.owns("Lantern") and (h.batteries > 0 or h.lantern_charge_day == h.day):
		s.add_choice({"label":"Leave the lantern on","hint":"Comfort, but it can be seen.","win":func():
			if h.lantern_charge_day != h.day:
				h.batteries -= 1
				h.lantern_charge_day = h.day
			h.stage.set_lantern(true)
			s.change_mood(2)
			show()
			return null})
	if s.reinforced_night != h.day and h.tape > 0:
		var b: Button = s.add_choice({"label":"Brace the door · 1 daylight","hint":"Tape and a board. It holds better against hands.","win":func():
			s.jobs.reinforce()
			show()
			return null})
		b.disabled = h.energy <= 0
	if h.has_dog and not s.dog_ready() and h.dog_food > 0 and not h.dog_search_bonus:
		s.add_choice({"label":"Feed the dog","win":func():
			h.feed_dog()
			show()
			return null})
	if here and s.watch_night != h.day:
		s.add_choice({"label":"Ask %s to keep watch" % p.name,"hint":"Safer night. They'll be tired and short with you.","win":func():
			s.watch_night = h.day
			s.trust_change(-2 if int(p.trust) < 50 else 0)
			show()
			return null})
	# v61 (Agge): one more job in the dark, at a price.
	# v68: only with a light to work by.
	var work_light := "lantern" if h.owns("Lantern") and (h.batteries > 0 or h.lantern_charge_day == h.day) else ("flashlight" if h.has_flashlight and h.flashlight_uses > 0 else "")
	if h.energy <= 0 and s.dark_work_day != h.day and not coming and work_light != "":
		s.add_choice({"label":"Work into the dark","hint":"One more thing by %s light. Noise, and a worse night." % work_light,"win":func():
			h.energy = 1
			s.dark_work_day = h.day
			s.noise += 1
			if work_light == "flashlight": h.flashlight_uses = maxi(0,h.flashlight_uses-1)
			if s.roll(40): s.bad_night = true
			close_card(("You light the lantern low and keep going." if work_light == "lantern" else "You hold the flashlight in your teeth and keep going.") + " Out there, the dark gets closer.")
			return null})
	elif h.energy > 0:
		s.add_choice({"label":"Not yet","hint":"There's still light.","win":func():
			close_card("")
			return null})
	s.add_choice({"label":"Sleep","win":func():
		done_day = h.day
		s.continue_night()
		return null})
