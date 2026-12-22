extends SceneTree
# v89 check: a whole quiet night from lying down to the card, with the scare
# the director allows. ONLY=rear,lens,dark. The night must let go afterwards.
var g
func _initialize() -> void: call_deferred("run")
func run() -> void:
	g = load("res://main.tscn").instantiate()
	root.add_child(g)
	await create_timer(1.0).timeout
	var s = g.survival
	if g.looking_forward: g.turn_seat()
	await create_timer(0.9).timeout
	var ok := true
	for what in OS.get_environment("ONLY").split(",",false):
		if g.night: g.toggle_night()
		s.hide_card(); g.clear_choices(); g.event_active = false; s.night_phase = ""
		g.day += 9
		s.tonight = "fred"; s.noise = 0; s.stay_nights = 0; s.last_stop = -1; s.horde.active = false
		s.passenger = {}; s.no_cues = false; s.visitor = {}
		for k in 200:
			g.director.reset(); g.director.rng.seed = k
			# v0.90: not one of the awake nights, they have their own test.
			if g.director.ok("vigil",0.6): continue
			g.director.ok("footprints",0.3)
			if g.director.ok("jump",0.34):
				g.director.reset(); g.director.rng.seed = k
				break
		var kit = g.scares()
		kit.last_way = "" 
		kit.rng.seed = 5
		for k in 60:
			kit.rng.seed = k; kit.last_way = ""
			if kit.pick(["rear","lens","dark"]) == what: kit.rng.seed = k; kit.last_way = ""; break
		g.haunt.stage = 9
		s.start_night()
		var saw := false
		for i in 400:
			await create_timer(0.1).timeout
			if kit.last_way != "": saw = true
			if s.card.visible and s.night_phase == "choose": break
		await create_timer(0.6).timeout
		var fine: bool = saw and s.card.visible and not g.animation_busy and g.detail_mode == "" and kit.seeing == "" and not g.nightfall.hold and g.nightfx.black.color.a < 0.1
		print("NIGHT ","ok   " if fine else "FAIL ",what," ",kit.last_way," card ",s.card.visible," busy ",g.animation_busy," notes ",s.night_notes)
		ok = ok and fine
	print("NIGHT_OK" if ok else "NIGHT_FAIL")
	quit(0 if ok else 1)
