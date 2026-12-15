extends RefCounted
# Still Here v69b: the late road. Once the winter has settled in, a few
# nights only happen out here, near the lake and the end of the road. They
# are harder than the early ones, and they make the last stretch feel like
# a different place, not more of the same.

var s
var h
var ev

const TITLES := {"l_ice":"Lights on the ice","l_herd":"They walk past","l_drift":"Under the snow"}

func setup(survival) -> void:
	s = survival
	h = survival.h
	ev = survival.ev

func handles(event: String) -> bool:
	return event.begins_with("l_")

func late() -> bool:
	return s.seasons.winter and h.day >= s.seasons.winter_day + 4

func add_weights(w: Dictionary) -> void:
	if not late(): return
	w["l_ice"] = 5
	w["l_herd"] = 6
	w["l_drift"] = 5

func start(event: String, warned: bool) -> void:
	match event:
		"l_ice": ice()
		"l_herd": herd(warned)
		"l_drift": drift(warned)
		_: s.night_quiet()

func card(title: String, body: String) -> void:
	s.show_card(title,body)

func choice(d: Dictionary) -> void:
	s.add_choice(d)

# Far out on the frozen lake, a line of small lights, moving north. People,
# or something carrying their lights. Signal them or stay dark.
func ice() -> void:
	var people: bool = s.roll(55)
	card(TITLES.l_ice,"Far out on the frozen lake, a row of small lights, moving slowly north. They stop. One of them swings back and forth, as if someone is looking for something.")
	var kind: String = ev.light_label()
	if kind != "":
		choice({"label":"Flash your light back","item":kind,"hint":"They will know where you are.",
			"win":func():
				ev.spend_light(kind)
				if people:
					s.change_mood(10)
					s.goals.lead = maxi(s.goals.lead,3)
					return "Three flashes come back. Then the lights turn and go on, north, toward the islands. Someone knows the way across. You watch until they're gone."
				var dmg: int = ev.hurt(6,12)
				s.noise += 2
				return "The lights stop swinging. Then they come, all of them, straight across the ice, too fast. You are in the seat and gone before they reach the shore, and you hit something on the way. Health -%d." % dmg})
	choice({"label":"Kill the lights and watch","sleep":true,"win":func():
		h.stage.set_lantern(false)
		if people: return "The lights wait a long time. Then they go on north without you. You'll wonder about it."
		return "The lights wait. Then, one by one, they go out, and in the dark something walks across the ice toward the shore. It passes the camper without stopping."})

# The herd, walking past in the snow. Too many to fight, too close to start
# the engine without being heard. Stay still, or drive.
func herd(warned: bool) -> void:
	h.play_door_rattle()
	card(TITLES.l_herd,("The dog is on its feet before you hear anything. " if warned else "") + "Snow creaking, everywhere. Through the gap in the curtain: shapes, hundreds of them, walking north along the road, past the camper, close enough to touch the walls.")
	var still: Dictionary = s.chance(60,[[warned,10,"the dog warned you"],[s.painted,10,"the windows are painted black"],[s.has_trait("scout"),10,"%s barely breathes" % str(s.passenger.get("name",""))],[s.has_weakness("snorer"),-15,"someone snores"],[s.has_weakness("loud"),-10,"someone can't keep quiet"],[h.has_dog and not warned,-10,"the dog might bark"]])
	choice({"label":"Lie still and wait","sleep":true,"pct":still.pct,"reasons":still.reasons,
		"win":func():
			s.change_mood(-6)
			return "It takes hours. Shoulders brush the camper. One stops at the door and stands there. Then it walks on with the rest. By dawn the road is trampled snow, north as far as you can see.",
		"lose":func():
			var dmg: int = ev.hurt(10,18)
			s.horde.dist = maxi(0,s.horde.dist-1)
			return "Something in the camper makes a sound. The walking stops. Then the windows. You get the engine going with them on the hood, and drive blind until they fall off. Health -%d." % dmg})
	if s.can_flee():
		var go: Dictionary = s.chance(50,[[s.jobs.wear < 40,10,"the engine is in good shape"],[s.jobs.wear >= 70,-15,"the engine is tired"]])
		choice({"label":"Start the engine and go","pct":go.pct,"reasons":go.reasons,
			"win":func():
				s.night_drive()
				return "The engine catches on the first try. You push through them at a walking pace, then faster. Hands on the glass, then nothing. You drive until the snow is clean again.",
			"lose":func():
				s.night_drive()
				var dmg: int = ev.hurt(8,14)
				return "The engine coughs twice before it takes. They are all over the camper by then. You drive with something on the roof for a mile. Health -%d." % dmg})

# Snow drifted against the door, and under it, something scratching to get
# out, or in. In the morning it's quiet. Dig, or leave it buried.
func drift(warned: bool) -> void:
	var buried: bool = s.roll(50)  # true: one of them, frozen under the drift
	card(TITLES.l_drift,"The wind piles snow against the door all night. Toward morning: scratching, under the drift, slow and patient." + (" The dog won't go near the door." if warned and buried else ""))
	var tool := ""
	for t in ["Hatchet","Crowbar","Hand saw"]:
		if s.gear.has(t):
			tool = t
			break
	if tool != "":
		choice({"label":"Dig it out with the %s" % tool.to_lower(),"item":tool,"hint":"Whatever it is, it's under there.",
			"win":func():
				var worn: String = s.gear.wear(tool)
				if buried: return "A hand, gray and stiff, clawing slowly at nothing. You finish it with the %s before the rest of it is free. %s" % [tool.to_lower(),worn]
				var f: int = s.give("food",s.rng_int(1,2))
				return "A fox, half frozen, digging for something it smelled: a bag someone dropped before the snow. Tins. Food +%d. %s" % [f,worn]})
	choice({"label":"Leave it buried","sleep":true,"win":func():
		if buried and s.roll(35):
			var dmg: int = ev.hurt(5,10)
			return "In the morning the drift has a hole in it, and the scratching is inside the step. It gets your ankle before you see it. Health -%d." % dmg
		return "In the morning the drift is smooth again, and quiet. You use the other door."})
