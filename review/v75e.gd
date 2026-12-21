extends SceneTree
# v75e: the man walking north, every step.
var g
var dir := ""
var ok := true
func shot(n):
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	if dir != "": root.get_texture().get_image().save_png(dir.path_join(n+".png"))
func _initialize():
	create_timer(240.0).timeout.connect(func(): print("V75E_TIMEOUT"); quit(1))
	call_deferred("run")
func choose(s, label: String) -> void:
	for c in s.live_choices:
		if str(c.get("label","")).begins_with(label):
			await s.pick(c)
			await create_timer(0.4).timeout
			return
	print("V75E no choice ",label); ok = false
func done(s) -> void:
	s.continue_night()
	s.hide_card()
	s.morning_active = false
	g.event_active = false
	g.clear_choices()
	await create_timer(0.3).timeout
func run():
	dir = OS.get_environment("STILL_HERE_REVIEW_DIR")
	if dir != "": DirAccess.make_dir_recursive_absolute(dir)
	g = load("res://main.tscn").instantiate(); root.add_child(g)
	await create_timer(1.0).timeout
	var s = g.survival
	OS.set_environment("STILL_HERE_WALKER","1")
	g.food = 6
	s.walker.choose()
	if s.walker_idx < 0 or s.roster_ok(s.walker_idx): print("V75E roster not excluded"); ok = false
	print("V75E walker is ",s.walker.person().name)
	if not g.looking_forward: g.turn_seat()
	await create_timer(1.0).timeout
	g.day = 5
	if not s.road_event(): print("V75E no road event"); ok = false
	await create_timer(0.5).timeout
	await shot("e1_walking")
	await choose(s,"Drive on")
	print("V75E 1: ",s.card_body.text)
	await done(s)
	g.day = 7
	var lines := []
	s.walker.morning(lines)
	print("V75E 2: ",lines)
	if s.walker_step != 2: ok = false
	g.day = 10
	s.morning_active = true
	g.event_active = true
	s.horde.active = true
	s.horde.dist = 2
	if not s.ev.morning(): print("V75E no knock"); ok = false
	await create_timer(0.5).timeout
	await shot("e2_knock")
	await choose(s,"Give him something to eat")
	print("V75E 3: ",s.card_body.text)
	await done(s)
	g.day = 24
	if not s.road_event(): print("V75E no pack"); ok = false
	await create_timer(0.5).timeout
	await shot("e3_pack")
	await choose(s,"Leave it for him")
	await done(s)
	g.day = 28
	if not s.road_event(): print("V75E not alive"); ok = false
	await create_timer(0.5).timeout
	await shot("e4_alive")
	await choose(s,"Lift a hand back")
	print("V75E 5: ",s.card_body.text)
	if s.walker_step != 5: ok = false
	print("V75E_OK" if ok else "V75E_FAIL")
	quit(0)
