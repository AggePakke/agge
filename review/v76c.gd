extends SceneTree
# v76c: the man on the road seen as a locked look, his cold fire and prints
# across the clearing, a quiet day's sun in the camper, fever and a bad ankle.
var g
var dir := ""
var ok := true
func shot(n):
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	if dir != "": root.get_texture().get_image().save_png(dir.path_join(n+".png"))
func _initialize():
	create_timer(300.0).timeout.connect(func(): print("V76C_TIMEOUT"); quit(1))
	call_deferred("run")
func clean(s):
	s.continue_night()
	s.hide_card()
	s.morning_active = false
	g.event_active = false
	g.clear_choices()
	g.close_detail(true)
	await create_timer(0.3).timeout
func run():
	dir = OS.get_environment("STILL_HERE_REVIEW_DIR")
	if dir != "": DirAccess.make_dir_recursive_absolute(dir)
	g = load("res://main.tscn").instantiate(); root.add_child(g)
	await create_timer(1.0).timeout
	var s = g.survival
	s.no_cues = false
	g.day = 9
	s.place.forks_enabled = false
	OS.set_environment("STILL_HERE_BLOCK","none")
	g.v4.drive_now()
	for i in 300:
		if g.v4.driving: break
		await process_frame
	while g.v4.driving: await process_frame
	await create_timer(1.0).timeout
	await clean(s)
	if not g.looking_forward: g.turn_seat()
	await create_timer(0.8).timeout
	# 1. The man on the road, and the look at him.
	OS.set_environment("STILL_HERE_WALKER","1")
	s.walker.choose()
	g.day = 9
	s.road_event()
	await create_timer(1.5).timeout
	await shot("c1_walker_look")
	if not g.pov.playing: print("V76C walker look did not play"); ok = false
	while g.pov.playing: await process_frame
	await create_timer(0.3).timeout
	await shot("c1_walker_after")
	for c in s.live_choices:
		if str(c.get("label","")).begins_with("Drive on"):
			await s.pick(c)
			break
	await create_timer(0.5).timeout
	await clean(s)
	# 2. Where he slept.
	g.day = 11
	var lines := []
	s.walker.morning(lines)
	print("V76C morning ",lines," built=",g.outdoor.built," trace=",(g.outdoor.trace_root.get_child_count() if g.outdoor.trace_root != null else -1))
	await create_timer(1.6).timeout
	await shot("c2_camp_look")
	while g.pov.playing: await process_frame
	await create_timer(0.4).timeout
	await shot("c2_camp_windshield")
	if s.walker_step != 2: print("V76C walker step ",s.walker_step); ok = false
	# 3. A quiet day: the sun in the camper.
	OS.set_environment("STILL_HERE_QUIET","1")
	g.day = 14
	s.quiet_day = -99
	lines = []
	s.quiet.morning(lines)
	await create_timer(0.6).timeout
	if g.looking_forward: g.turn_seat()
	await create_timer(1.0).timeout
	await shot("c3_quiet_back")
	g.turn_seat()
	await create_timer(1.0).timeout
	s.quiet_moment = "sun"
	s.quiet.card()
	for c in s.live_choices:
		if str(c.get("label","")).begins_with("Sit in"):
			s.pick(c)
			break
	await create_timer(1.4).timeout
	await shot("c3_quiet_sun_look")
	await create_timer(1.6).timeout
	await shot("c3_quiet_eyes")
	while g.pov.playing: await process_frame
	await clean(s)
	s.quiet.sunlight(false)
	# 4. Fever: the picture swims.
	s.fever = 2
	await create_timer(5.0).timeout
	await shot("c4_fever")
	if g.pov.fever_level < 0.9: print("V76C fever level ",g.pov.fever_level); ok = false
	s.fever = 0
	await create_timer(5.0).timeout
	if g.pov.fever_rect != null and g.pov.fever_rect.visible: print("V76C fever overlay stayed"); ok = false
	# 5. Tremble after a bad night, limp outside.
	g.pov.tremble(3.0)
	await create_timer(0.5).timeout
	await shot("c5_tremble")
	s.sprain = 3
	s.strapped = false
	var y0: float = g.camera.position.y
	g.pov.limp(g.camera,2)
	await create_timer(0.17).timeout
	var dip: float = y0 - g.camera.position.y
	await shot("c5_limp")
	await create_timer(1.5).timeout
	print("V76C limp dip ",dip," back ",g.camera.position.y - y0)
	if dip < 0.05: ok = false
	print("V76C_OK" if ok else "V76C_FAIL")
	quit(0 if ok else 1)
