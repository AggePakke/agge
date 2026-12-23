extends RefCounted
# Still Here v53: rare events. Each run rolls which of these can happen at
# all (most runs get none or one), and each happens at most once. They come
# on the road, so they feel like luck: good, strange, or very bad.

const ALL := ["white_moose","helicopter","ice_cream","keeper"]

var ev
var s
var h

func setup(events) -> void:
	ev = events
	s = events.s
	h = events.h

func roll_run() -> Array:
	var got := []
	for id in ALL:
		if h.rng.randf() < 0.12: got.append(id)
	return got

# From the road event pool: maybe one of this run's rare events.
func try_start() -> bool:
	if s.rare_left.is_empty() or h.day < 4 or not s.roll(18): return false
	var id: String = s.rare_left.pop_at(h.rng.randi() % s.rare_left.size())
	preload("res://save_game.gd").note_event("rare_" + id)
	match id:
		"white_moose":
			white_moose()
			s.road_sight("rare_white_moose",2.4,13.0)
		"helicopter":
			helicopter()
			s.road_sight("rare_helicopter",2.2,20.0)
		"ice_cream":
			ice_cream()
			s.road_sight("rare_ice_cream_truck",2.4,16.0)
		"keeper":
			keeper()
			s.road_sight("rare_lighthouse_keeper",1.8,11.0)
	return true

func white_moose() -> void:
	ev.card("A white moose","A bank of fog lies over the clearing, and in it stands a moose, pale as bone. Not sick, not dead. It looks at the camper for a long moment. The old people up here say it's luck.")
	ev.choice({"label":"Turn off the engine and watch","win":func():
		s.change_mood(20)
		s.charm = true
		return "It walks off into the trees without a sound. You feel lighter than you have in weeks. Mood +20, and luck rides with you."})
	ev.choice({"label":"Start the engine again","win":func():
		s.change_mood(5)
		return "It turns its head at the noise, and walks until the fog takes it. Mood +5."})

func helicopter() -> void:
	ev.card("A crashed helicopter","Smoke from a clearing. An army helicopter lies on its side, tail snapped off. The crew didn't make it. The cargo bay is open.")
	var search = s.chance(65,[[s.gear.has("Binoculars"),10,"you checked the clearing first"],[ev.dog_ok(),10,"the dog stays close"]])
	ev.choice({"label":"Search the cargo bay","hint":"Takes 1 daylight","pct":search.pct,"reasons":search.reasons,
		"win":func():
			h.spend_energy()
			var part: String = s.goals.find_part()
			return "Ration crates and a medic bag: %s, medicine +%d.%s" % [ev.random_loot(3),s.give("medicine",2),(" " + part) if part != "" else ""],
		"lose":func():
			h.spend_energy()
			return "One of the crew is still strapped in, and still moving. You get away with %s. Health -%d." % [ev.random_loot(1),ev.hurt(10,18)]})
	ev.choice({"label":"Leave it","win":func(): return "Whatever brought it down might still be around."})

func ice_cream() -> void:
	ev.card("Music on the road","An ice cream truck sits on the shoulder, chimes playing over and over. One window is lit. Something has been drawn here by the music for days.")
	var sneak = s.chance(40,[[s.has_trait("scout"),15,"%s knows how to move" % ev.pname()]])
	ev.choice({"label":"Sneak to the freezer","pct":sneak.pct,"reasons":sneak.reasons,
		"win":func():
			s.change_mood(8)
			return "The freezer still hums on its generator. Food +%d, and a popsicle you eat right there. Mood +8." % s.give("food",4),
		"lose":func():
			s.noise += 2
			return "They were lying in the grass around it. You run. Health -%d, and they're following the camper now." % ev.hurt(8,15)})
	ev.choice({"label":"Smash the speaker from a distance","pct":55,
		"win":func(): return "The chimes die. In the silence, shapes get up from the ditch and wander off.",
		"lose":func():
			s.horde.active = true
			s.horde.dist = 2
			return "You miss. The chimes play on, and the shapes in the ditch turn towards you instead. Look out of the rear window tonight."})
	ev.choice({"label":"Drive on","win":func(): return "The chimes follow you for a long time."})

func keeper() -> void:
	ev.card("The woman with the lantern","An old woman in a yellow raincoat waves a storm lantern from a jetty. \"You're going north. Everyone is. Let me tell you where the boats are.\"")
	ev.choice({"label":"Listen","win":func():
		var page: String = s.goals.find_page("story")
		var text := "She tells you about Whitefish Island, the fire tower, the fish camp, and that no ferry goes there."
		if page != "": text += " She gives you " + page.trim_prefix("You also find ")
		else: text += " \"You'll need a motor that runs.\""
		return text})
	ev.choice({"label":"Give her a bottle of water","cost":{"bottle":1},"win":func():
		s.change_mood(6)
		var part: String = s.goals.find_part()
		return "She pats your hand and goes into her shed. She comes back with something wrapped in oilcloth. %s Mood +6." % (part if part != "" else "Food +%d." % s.give("food",2))})
