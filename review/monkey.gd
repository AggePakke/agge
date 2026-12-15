extends SceneTree
# v69 (H): a monkey that plays like a restless new player in the real 3D
# game: clicks random things in the camper, opens views, picks random choices
# on cards, steps outside, drives, goes out, ends days. Anything that breaks
# shows up as SCRIPT ERROR in the log; stuck states are reported too.
# Run: godot --path . --script res://review/monkey.gd -- seed=3 steps=600
var g
var steps := 600
var seed_value := 1
var stuck := 0
var last_sig := ""
var problems := []

func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=")
		if kv.size() == 2:
			match kv[0]:
				"seed": seed_value = int(kv[1])
				"steps": steps = int(kv[1])
	Engine.time_scale = 4.0
	call_deferred("run")

func choices_now() -> Array:
	var s = g.survival
	var out := []
	for c in s.live_choices:
		if c.get("_hidden",false): continue
		var b = c.get("_button")
		if b != null and b is Button and b.disabled: continue
		out.append(c)
	return out

func run() -> void:
	seed(seed_value)
	g = load("res://main.tscn").instantiate()
	root.add_child(g)
	await create_timer(0.6).timeout
	g.rng.seed = seed_value
	var owned := {}
	for k in ["Radio","Lantern","Flashlight","Dog","Cat","Pot","Bucket","Fishing rod","Pocketknife","Hatchet","Hand saw","Crowbar","Snare","Rope","Binoculars","Water filter"]:
		if randf() < 0.6: owned[k] = true
	g.apply_intro(owned)
	var s = g.survival
	s.no_cues = true
	s.outing.raids_enabled = randf() < 0.5
	g.food = 4
	g.water = 10
	for i in steps:
		if s.game_over:
			print("MONKEY end of run on day ",g.day,": ",s.end_title if "end_title" in s else "")
			break
		# Keep the raid short when it happens.
		if s.outing.raid != null and s.outing.raid.phase == "raid":
			s.outing.raid.leave("door")
			await create_timer(0.8).timeout
			continue
		var sig := "%s|%s|%s|%d|%d|%s" % [s.card.visible,s.card_title.text,g.detail_mode,g.day,g.energy,g.message.text.left(30)]
		if sig == last_sig: stuck += 1
		else: stuck = 0
		last_sig = sig
		if stuck > (90 if g.animation_busy else 25):
			problems.append("STUCK day %d: %s" % [g.day,sig])
			print("MONKEY STUCK ",sig," busy=",g.animation_busy," event=",g.event_active," intro=",g.intro_active," night=",g.night," morning=",s.morning_active)
			# Try to get out the way a player would.
			if s.card.visible: s.continue_night()
			g.event_active = false
			g.animation_busy = false
			stuck = 0
		if g.animation_busy or g.turning:
			await create_timer(0.3).timeout
			continue
		var opts := choices_now()
		if s.card.visible:
			if opts.is_empty() or randf() < 0.08:
				if s.sleep_pill.visible and not s.sleep_pill.disabled: s.sleep_pill.pressed.emit()
				else: s.continue_night()
			else:
				await s.pick(opts[randi() % opts.size()])
			await create_timer(0.25).timeout
			continue
		var r := randf()
		if r < 0.35:
			var visible := []
			for a in g.interactables:
				if is_instance_valid(a) and a.visible and a.is_visible_in_tree(): visible.append(a)
			if not visible.is_empty():
				var a = visible[randi() % visible.size()]
				g.activate(a)
		elif r < 0.50 and g.choices.get_child_count() > 0:
			var bs := []
			for b in g.choices.get_children():
				if b is Button and not b.disabled and b.visible: bs.append(b)
			if not bs.is_empty(): bs[randi() % bs.size()].pressed.emit()
		elif r < 0.58:
			g.turn_seat()
		elif r < 0.66:
			if g.detail_mode != "": g.close_detail(true)
			g.open_stop()
		elif r < 0.72:
			if g.detail_mode != "": g.close_detail(true)
			g.v4.drive()
		elif r < 0.80:
			if g.detail_mode != "": g.close_detail(true)
			g.next_day()
		elif r < 0.86:
			if g.detail_mode != "": g.close_detail(true)
		else:
			# Eat and drink now and then, like a player who remembers.
			if g.food > 0 and s.satiety < 60: g.eat_from_fridge()
			if g.water > 0 and s.hydration < 60: g.drink_water()
		await create_timer(0.2).timeout
	print("MONKEY seed ",seed_value," reached day ",g.day," problems ",problems.size())
	for p in problems: print("  ",p)
	print("MONKEY_DONE")
	quit(0)
