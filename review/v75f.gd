extends SceneTree
# v75f: one place, seen from every window: windshield, side window, rear
# window, peephole. Day, rain storm, night, winter. For continuity review.
var g
var dir := ""
func shot(n):
	await create_timer(0.6).timeout
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(dir.path_join(n+".png"))
func _initialize(): call_deferred("run")
func cond(tag: String) -> void:
	var s = g.survival
	g.v4.highway.refresh(g)
	g.update_status()
	await create_timer(0.8).timeout
	if not g.looking_forward: g.turn_seat()
	await shot(tag+"_1_windshield")
	g.turn_seat()
	await create_timer(0.8).timeout
	g.head_key = -1.0
	await shot(tag+"_2_side")
	g.head_key = 0.0
	await create_timer(0.6).timeout
	g.open_view_key(KEY_7)
	await shot(tag+"_3_rear")
	g.close_detail()
	await create_timer(0.5).timeout
	g.open_view_key(KEY_3)
	await shot(tag+"_4_peephole")
	g.close_detail()
	await create_timer(0.5).timeout
func run():
	dir = OS.get_environment("STILL_HERE_REVIEW_DIR")
	DirAccess.make_dir_recursive_absolute(dir)
	g = load("res://main.tscn").instantiate(); root.add_child(g)
	await create_timer(1.0).timeout
	var s = g.survival
	g.day = 9
	s.place.forks_enabled = false
	g.v4.drive_now()
	for i in 300:
		if g.v4.driving: break
		await process_frame
	while g.v4.driving: await process_frame
	await create_timer(1.0).timeout
	s.card.visible = false
	g.event_active = false
	g.clear_choices()
	g.close_detail(true)
	s.seasons.weather = "clear"
	await cond("a_day")
	s.seasons.weather = "storm"
	g.play_rain()
	await cond("b_storm")
	s.seasons.weather = "clear"
	if not g.night: g.toggle_night()
	await cond("c_night")
	if g.night: g.toggle_night()
	s.seasons.winter = true
	await cond("d_winter")
	print("V75F_OK")
	quit(0)
