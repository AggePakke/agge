extends SceneTree
# v86: the camper at night, seen from the seat. EVENTS=a,b with TIMES in
# seconds after lying down; LIT=1 lights the lantern first. Pictures go to
# STILL_HERE_REVIEW_DIR.
var g
var dir := OS.get_environment("STILL_HERE_REVIEW_DIR")
func _initialize() -> void:
	create_timer(170.0).timeout.connect(func(): print("V86_TIMEOUT"); quit(1))
	call_deferred("run")
func shot(n: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(dir.path_join(n+".png"))
func run() -> void:
	DirAccess.make_dir_recursive_absolute(dir)
	g = load("res://main.tscn").instantiate()
	root.add_child(g)
	await create_timer(1.0).timeout
	var s = g.survival
	if g.looking_forward: g.turn_seat()
	await create_timer(0.9).timeout
	var lit := OS.get_environment("LIT") == "1"
	for i in s.ROSTER.size():
		if s.ROSTER[i].id != OS.get_environment("WHO"): continue
		var p: Dictionary = s.person(i)
		p.merge({"bitten":false,"wound":"","liar":false,"trust":60,"infection":0,"aboard":1},true)
		s.passenger = p
	s.set_seat()
	for event in OS.get_environment("EVENTS").split(",",false):
		if g.night: g.toggle_night()
		s.hide_card()
		g.clear_choices()
		g.event_active = false
		s.night_phase = ""
		s.current_event = ""
		g.day += 9
		s.noise = 0
		s.stay_nights = 0
		s.last_stop = -1
		s.horde.active = false
		s.tonight = event
		g.stage.lantern_light.visible = lit
		s.start_night()
		await create_timer(5.0).timeout
		await shot("%s_%d_5" % [event,int(lit)])
		await create_timer(8.0).timeout
		await shot("%s_%d_13" % [event,int(lit)])
		print("V86 %s -> %s card %s amb %.3f lamp %s" % [event,s.current_event,s.card.visible,g.env.environment.ambient_light_energy,g.lamp.visible])
	# The things you only see. SIGHTS=window,crosses,lens,turned
	for what in OS.get_environment("SIGHTS").split(",",false):
		g.nightfx.clear()
		await create_timer(1.0).timeout
		g.nightfx.quiet_sight(what,g.rng)
		for k in 13:
			await create_timer(1.0).timeout
			await shot("%s_%02d" % [what,k])
	print("V86_NIGHT_OK")
	quit()
