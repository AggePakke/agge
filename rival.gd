extends RefCounted
# Still Here v57: someone who keeps coming back (Agge). A person you turned
# away, threw out, or who wanted your camper from the start. They follow
# the same road. They get to stops before you and empty them, siphon your
# tank at night, throw bottles to draw the dead to you, and come to the door
# asking to be let back in, which may be true or may be a trick. After a few
# meetings it comes to a head: peace, a deal, a fight, or you drive away.
# The monsters are for fear; this is personal.

var s
var h
var state := ""        # "", "active", "peace", "gone"
var who := {}          # name, sprite, id
var why := ""          # what started it
var meets := 0
var next_day := 0
var looted_stop := -99
var genuine := false

func setup(survival) -> void:
	s = survival
	h = survival.h

func active() -> bool:
	return state == "active"

func name() -> String:
	return str(who.get("name","someone"))

# Ways it starts.
func start(person: Dictionary, reason: String) -> void:
	if state != "" or person.is_empty(): return
	state = "active"
	who = {"name":person.get("name","someone"),"sprite":person.get("sprite",""),"id":person.get("id","")}
	why = reason
	meets = 0
	next_day = h.day + h.rng.randi_range(2,4)

func on_refused(v: Dictionary) -> void:
	if v.get("asked_who",false) and not v.get("clue",false) and s.roll(30): start(v,"you left them outside")

func on_thrown_out(p: Dictionary) -> void:
	if s.roll(60): start(p,"you threw them out")

func on_left(p: Dictionary) -> void:
	if s.roll(50): start(p,"they left you, and took something")

# A stranger who wants the camper, once in a while, early in the run.
func maybe_stranger() -> String:
	if state != "" or h.day < 6 or not s.roll(8): return ""
	var pool := []
	for i in s.ROSTER.size():
		if not i in s.seen and s.roster_ok(i): pool.append(i)
	if pool.is_empty(): return ""
	var i: int = pool[h.rng.randi() % pool.size()]
	s.seen.append(i)
	var p: Dictionary = s.person(i)
	start(p,"they wanted the camper")
	return "When you pull in, %s is already there and walks around the camper twice, touching the doors. \"Nice rig. Shame if something happened to it.\" Then gone into the trees." % p.name

# ---------- What they do between meetings ----------

# Called after a drive: sometimes they were here first.
func on_drive() -> void:
	if not active() or h.day < next_day: return
	if s.roll(45):
		looted_stop = h.stop_number
		meets += 1
		next_day = h.day + h.rng.randi_range(2,4)
		s.place.plunder()
		s.jobs.pending_note = "Someone has been through this place already, and recently: fresh tracks, cut branches, a fire still warm. Scratched into a post: TOO SLOW. -%s" % name().substr(0,1)

func stop_looted() -> bool:
	return active() and looted_stop == h.stop_number

# v69 (Agge's idea 13): you can see them coming. A page under the wiper
# before anything happens, and it stays there.
var signed := false
var note_node: Node3D = null
func show_note() -> void:
	if note_node != null or h.world == null or not ResourceLoader.exists("res://art/logbook_page.png"): return
	var sp := Sprite3D.new()
	sp.texture = load("res://art/logbook_page.png")
	sp.pixel_size = 0.26/maxf(1.0,float(sp.texture.get_width()))
	sp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	sp.position = Vector3(-0.55,1.47,5.47)
	sp.rotation_degrees = Vector3(-30,180,8)
	sp.modulate = Color(0.85,0.82,0.74)
	h.world.add_child(sp)
	note_node = sp

# Called in the morning: night sabotage.
func morning(lines: Array) -> void:
	if active() and not signed and h.day >= next_day - 1:
		signed = true
		show_note()
		lines.append("A page under the wiper: I KNOW THIS ROAD TOO. -%s" % name().substr(0,1))
		return
	if not active() or h.day < next_day or s.roll(55): return
	meets += 1
	next_day = h.day + h.rng.randi_range(2,5)
	var r: float = h.rng.randf()
	if r < 0.4 and s.jobs.fuel > 10:
		var lost: int = mini(s.jobs.fuel-2,h.rng.randi_range(12,24))
		s.jobs.fuel -= lost
		h.update_fuel_gauge()
		lines.append("The fuel cap is off and there's a siphon hose in the grass. The tank is lighter than it was. %s's boot prints all around." % name())
	elif r < 0.7:
		s.jobs.wear = mini(100,s.jobs.wear+15)
		lines.append("A tire has been cut, not deep, just enough. You patch it, but the camper pulls now. Someone wanted you slower.")
	else:
		lines.append("Broken bottles around the camper, thrown in the night to make noise. Tracks of the dead came to look.")
		s.noise += 2

# ---------- Night meetings ----------

func handles(event: String) -> bool:
	return event.begins_with("r_")

func add_weights(w: Dictionary) -> void:
	if not active() or h.day < next_day: return
	if meets >= 3: w["r_final"] = 40
	else: w["r_door"] = 22

func card(title: String, body: String) -> void:
	s.result_title = title
	s.show_card(title,body)

func start_event(event: String, warned: bool) -> void:
	match event:
		"r_door": door(warned)
		"r_final": final(warned)
		_: s.night_quiet()

func door(warned: bool) -> void:
	meets += 1
	next_day = h.day + h.rng.randi_range(3,5)
	genuine = s.roll(45)
	var tell: String = ("They're alone; you can see the whole road behind them." if genuine else "Something moves by the trees behind them. Maybe nothing.") if h.rng.randf() < 0.75 else ("Something moves by the trees behind them. Maybe nothing." if genuine else "They're alone; you can see the whole road behind them.")
	h.play_door_rattle()
	card("%s at the door" % name(),"A knock, and a voice you know. %s. \"I'm not here to fight. It's cold. I'm sorry about before. Let me in, or let me have something, and I'll leave you alone.\" Through the peephole: %s%s" % [name(),tell," The dog growls low." if warned and not genuine else ""])
	var seat_free: bool = s.passenger.is_empty()
	var b: Button = s.add_choice({"label":"Let them in","hint":"Maybe they mean it.","win":func():
		if genuine:
			state = "peace"
			var p: Dictionary = {}
			for i in s.ROSTER.size():
				if s.ROSTER[i].id == who.id: p = s.person(i)
			if not p.is_empty():
				p.bitten = false
				s.visitor = p
				s.visitor.asked_who = true
				s.invite()
				s.passenger.trust = 35
			return "They come in and sit down without a word. After a while: \"Thanks.\" It's over, for now."
		var lost: String = s.ev.lose_random(2)
		state = "active"
		return "The door is barely open when two more come out of the dark behind them. They're in and out in seconds, with %s. %s laughs from the road." % [lost,name()]})
	b.disabled = not seat_free
	if not seat_free: b.text += "  · no room"
	s.add_choice({"label":"Pass them food through the window","cost":{"food":2},"hint":"A peace offering.","win":func():
		if genuine or s.roll(40):
			state = "peace"
			return "A hand takes the tins. \"We're square.\" Footsteps, going. You think it might actually be over."
		next_day = h.day + 2
		return "They take the tins and spit on the step. \"Not enough.\" You'll see them again."})
	s.add_choice({"label":"Tell them to go","sleep":true,"win":func():
		next_day = h.day + h.rng.randi_range(1,3)
		s.change_mood(-2)
		return "\"You'll be sorry.\" Something hits the side of the camper, hard, and then they're gone. Mood -2."})

func final(warned: bool) -> void:
	meets += 1
	card("%s came back" % name(),"Headlights in the trees, engines off. %s and three others, standing in a line across the road behind you. \"I told you. Give us the camper and walk away.\"%s" % [name()," The dog saw them first; you had time to get dressed." if warned else ""])
	var drive = s.chance(60,[[s.jobs.fuel >= 25,10,"there's fuel in the tank"],[s.jobs.wear >= 60,-15,"the engine is in bad shape"],[warned,10,"the dog gave you a head start"]])
	# v68 (continuity): only with fuel and an engine that runs, and driving
	# away means a new place, like any drive in the dark.
	var flee := func():
		h.stop_number += 1
		h.searched_stop = false
		s.horde.on_drive()
		s.place.arrive()
	if s.jobs.fuel >= 8 and s.jobs.wear < 100: s.add_choice({"label":"Start the engine and go","pct":drive.pct,"reasons":drive.reasons,"hint":"Leave them standing in the road.","win":func():
		s.jobs.fuel = maxi(0,s.jobs.fuel-12)
		h.update_fuel_gauge()
		state = "gone"
		flee.call()
		return "You go through them with the lights off. In the mirror, %s gets smaller and doesn't follow. You think that's the last of them." % name(),
		"lose":func():
			s.jobs.fuel = maxi(0,s.jobs.fuel-12)
			var lost: String = s.ev.lose_random(2)
			var dmg: int = s.ev.hurt(6,12)
			state = "gone"
			flee.call()
			return "The engine stalls once. Long enough for them to get the back door open. They take %s before you get away. Health -%d. They don't follow; they got what they wanted." % [lost,dmg]})
	var hold = s.chance(45,s.guard_mods(warned))
	s.add_choice({"label":"Lock the door and hold","pct":hold.pct,"reasons":hold.reasons,"hint":"It's your home.","win":func():
		state = "gone"
		s.change_mood(10)
		return "They try the door, the windows, the hatch. Nothing gives. At dawn they're gone, and they don't come back. Mood +10.",
		"lose":func():
			var dmg: int = s.ev.hurt(12,20)
			var lost: String = s.ev.lose_random(3)
			state = "gone"
			return "The door gives. In the dark it's hands and shouting, and then they're gone with %s. Health -%d." % [lost,dmg]})
	s.add_choice({"label":"Offer half of everything","hint":"Food and water. Maybe enough to end it.","cost":{"food":3},"win":func():
		s.give("water",-4)
		state = "peace"
		return "You put it on the road between you. %s looks at it a long time, then at you. \"We're done.\" They take it and walk into the trees." % name()})
