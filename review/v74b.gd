extends SceneTree
# v74b: the four uneasy moments. The dog stares, a figure up the track that
# is gone the second time, prints round the camper, a voice on the radio.
var g
var dir := ""
var ok := true
func shot(n):
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	if dir != "": root.get_texture().get_image().save_png(dir.path_join(n+".png"))
func _initialize():
	create_timer(240.0).timeout.connect(func(): print("V74B_TIMEOUT"); quit(1))
	call_deferred("run")
func run():
	dir = OS.get_environment("STILL_HERE_REVIEW_DIR")
	if dir != "": DirAccess.make_dir_recursive_absolute(dir)
	g = load("res://main.tscn").instantiate(); root.add_child(g)
	await create_timer(1.0).timeout
	var u = g.uneasy
	var d = g.director
	g.day = 8
	# 1. The dog stares at the curtain.
	g.has_dog = true
	g.v4.dog.visible = true
	g.energy = 1
	if not u.try_dog_stare(true): print("V74B dog did not stare"); ok = false
	await create_timer(0.6).timeout
	await shot("b1_dog_stare")
	if not "staring" in g.message.text: ok = false
	# 2. Drive to a camp, look out of the rear window twice.
	g.energy = 4
	g.survival.place.forks_enabled = false
	g.v4.drive_now()
	for i in 300:
		if g.v4.driving: break
		await process_frame
	while g.v4.driving: await process_frame
	await create_timer(1.5).timeout
	g.close_detail(true)
	# An arrival event can be waiting; this test is about the window.
	g.survival.card.visible = false
	g.event_active = false
	g.clear_choices()
	if g.looking_forward: g.turn_seat()
	await create_timer(1.2).timeout
	g.open_rear_window()
	u.show_figure()
	await create_timer(0.8).timeout
	await shot("b2_rear_figure")
	g.close_detail()
	if u.figure.visible: print("V74B figure still there mode=",g.detail_mode," ev=",g.event_active," msg=",g.message.text); ok = false
	await create_timer(0.8).timeout
	g.open_rear_window()
	await create_timer(0.8).timeout
	await shot("b3_rear_gone")
	g.close_detail()
	await create_timer(0.6).timeout
	# 3. Prints all the way round, seen from outside.
	g.survival.trace = {"day":g.day,"kind":"feet","circle":true}
	g.outdoor.step_outside()
	await create_timer(2.5).timeout
	if g.outdoor.trace_root == null or g.outdoor.trace_root.get_child_count() < 40: print("V74B no circle"); ok = false
	g.camera.rotation_degrees.y += 160
	await create_timer(0.3).timeout
	await shot("b4_prints")
	# 4. The radio.
	d.reset()
	g.day = 20
	var line := ""
	for i in 40:
		d.last.erase("radio_voice"); d.psych_day = -10; d.big_day = -10
		line = u.radio_line()
		if line != "": break
	print("V74B radio: ",line)
	if line == "": ok = false
	print("V74B_OK" if ok else "V74B_FAIL")
	quit(0)
