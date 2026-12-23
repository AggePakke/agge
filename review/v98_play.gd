extends SceneTree
# v0.98: a careful new player, with every scene, ritual and sound on. Run it as
# a film (--write-movie, 3 to 5 fps) and look at the film. SEED, DAYS, FIRST.
# Prints a line for every new card, and STUCK if nothing changes for a minute.
var g
var clock := 0.0
var last := ""
var still := 0.0
var did := {}
func say(t: String) -> void: print("PLAY %.0f day %d: %s" % [clock,g.day,t.replace("\n"," ")])
func space() -> void:
	for down in [true,false]:
		var e := InputEventKey.new()
		e.keycode = KEY_SPACE
		e.physical_keycode = KEY_SPACE
		e.pressed = down
		root.push_input(e)
func buttons(box: Node) -> Array:
	var out := []
	for b in box.get_children():
		if b is Button and b.is_visible_in_tree() and not b.disabled and not b.is_queued_for_deletion(): out.append(b)
	return out
func open_choices() -> Array:
	var out := []
	for c in g.survival.live_choices:
		if c.get("_hidden",false): continue
		var b = c.get("_button")
		if b != null and is_instance_valid(b) and b is Button and b.disabled: continue
		out.append(c)
	return out
func wait(t: float) -> void:
	clock += t
	await create_timer(t).timeout
func _initialize() -> void: call_deferred("run")
func run() -> void:
	var sd := int(OS.get_environment("SEED"))
	seed(sd)
	g = load("res://main.tscn").instantiate()
	root.add_child(g)
	await wait(0.8)
	g.rng.seed = sd
	var s = g.survival
	var kit := {}
	for k in ["Radio","Lantern","Flashlight","Pot","Bucket","Pocketknife","Hatchet"]: kit[k] = true
	if sd % 2 == 0: kit["Dog"] = true
	else: kit["Cat"] = true
	g.apply_intro(kit)
	s.no_cues = false
	s.evening.enabled = true
	s.outing.raids_enabled = false
	s.run_salt = sd*7919
	g.food = 6
	g.water = 14
	if OS.has_environment("FIRST"): g.day = int(OS.get_environment("FIRST"))
	var until: int = g.day+int(OS.get_environment("DAYS") if OS.has_environment("DAYS") else "4")
	say("starts, food %d water %d" % [g.food,g.water])
	while g.day < until and not s.game_over and clock < 900.0:
		var sig := "%s|%s|%s|%d|%d|%s|%s" % [s.card.visible,s.card_title.text,s.card_body.text.left(40),g.day,g.energy,g.message.text.left(40),g.v4.driving]
		if sig != last:
			if s.card.visible: say("CARD %s: %s  [%s]" % [s.card_title.text,s.card_body.text,", ".join(open_choices().map(func(c): return str(c.get("label",c.get("item","?")))))])
			elif g.message.text != "": say("      "+g.message.text)
			still = 0.0
		else: still += 1.0
		last = sig
		if still > 60.0:
			say("STUCK busy %s event %s morning %s night %s detail %s phase %s" % [g.animation_busy,g.event_active,s.morning_active,g.night,g.detail_mode,s.night_phase])
			say("  anim %s pov %s kind %s buttons %s" % [g.chores.running if g.chores != null else "",g.pov.active,s.current_event,g.choices.get_children().filter(func(c): return c is Button and c.visible).map(func(c): return c.text)])
			break
		if (g.animation_busy or g.turning or g.v4.driving) and not (s.card.visible and still > 4.0 and (s.sleep_pill.visible or not open_choices().is_empty())) or (g.chores != null and g.chores.running != ""):
			if still > 6.0 and int(still) % 4 == 0: space()
			await wait(1.0)
			continue
		if s.card.visible:
			await wait(1.5)
			var opts := open_choices()
			if opts.is_empty():
				if s.sleep_pill.visible and not s.sleep_pill.disabled: s.sleep_pill.pressed.emit()
				else: s.continue_night()
			else:
				var c = opts[randi() % opts.size()]
				# Bed when the day is done.
				if s.card_title.text.to_lower() == "before you sleep": c = opts[-1]
				say("  picks "+str(c.get("label",c.get("item","?"))))
				s.pick(c)
			await wait(1.0)
			continue
		if (g.night or g.event_active) and still > 5.0 and not buttons(g.choices).is_empty():
			var b = buttons(g.choices).pick_random()
			say("  presses "+b.text)
			b.pressed.emit()
			await wait(1.5)
			continue
		if g.night or g.event_active:
			if still > 8.0 and int(still) % 4 == 0: space()
			await wait(1.0)
			continue
		# A page or a letter up close.
		if g.detail_mode != "" and not g.outdoor.active:
			if still > 3.0: g.close_detail(true)
			await wait(1.0)
			continue
		if g.food > 0 and s.satiety < 55 and not did.has("eat%d" % g.day):
			did["eat%d" % g.day] = 1
			if g.looking_forward: g.turn_seat()
			await wait(1.5)
			g.open_fridge()
			await wait(1.5)
			for n in 2: g.eat_from_fridge()
			await wait(3.0)
			g.close_detail(true)
			continue
		if g.water > 0 and s.hydration < 55 and not did.has("drink%d" % g.day):
			did["drink%d" % g.day] = 1
			g.drink_water()
			await wait(2.0)
			continue
		if g.outdoor.active:
			var bs := buttons(g.choices).filter(func(b): return "daylight" in b.text)
			if g.outdoor.station == "camp":
				var place: Array = g.outdoor.spots.filter(func(a): return is_instance_valid(a) and a.is_visible_in_tree())
				if g.energy >= 3 and not did.has("walk%d" % g.day) and not place.is_empty():
					did["walk%d" % g.day] = 1
					g.activate(place[randi() % place.size()])
				else: g.outdoor.go_in()
			elif not bs.is_empty() and not did.has("work%d" % g.day):
				did["work%d" % g.day] = 1
				say("  outside: "+bs[0].text)
				bs[0].pressed.emit()
			else: g.outdoor.go_in()
			await wait(2.0)
			continue
		if g.energy >= 4 and not did.has("out%d" % g.day):
			did["out%d" % g.day] = 1
			say("  steps outside")
			g.outdoor.enter()
			await wait(2.0)
			continue
		if not s.passenger.is_empty() and not s.away() and not did.has("talk%d" % g.day):
			did["talk%d" % g.day] = 1
			s.talk_menu()
			await wait(1.5)
			var bs := buttons(g.choices)
			if not bs.is_empty(): bs[0].pressed.emit()
			await wait(4.0)
			g.clear_choices()
			continue
		if g.day % 2 == 0 and g.energy >= 2 and not did.has("drive%d" % g.day):
			did["drive%d" % g.day] = 1
			say("  drives")
			g.v4.drive()
			await wait(2.0)
			continue
		var bs := buttons(g.choices)
		if not bs.is_empty() and did.get("btn%d" % g.day,0) < 3:
			did["btn%d" % g.day] = did.get("btn%d" % g.day,0)+1
			var b = bs[randi() % bs.size()]
			say("  presses "+b.text)
			b.pressed.emit()
			await wait(2.0)
			continue
		say("  ends the day")
		g.clear_choices()
		if g.looking_forward: g.turn_seat()
		await wait(1.5)
		g.next_day()
		await wait(2.0)
	say("PLAY_OK" if still <= 60.0 else "PLAY_STUCK")
	quit()
