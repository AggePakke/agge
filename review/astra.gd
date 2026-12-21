extends SceneTree
var g
var prefix := "check"

func shot(label: String, wait := 0.8) -> void:
	await create_timer(wait).timeout
	await RenderingServer.frame_post_draw
	var filename := OS.get_environment("STILL_HERE_REVIEW_DIR").path_join(prefix+"_"+label+".png")
	assert(root.get_texture().get_image().save_png(filename) == OK)

func _initialize() -> void:
	prefix = OS.get_cmdline_user_args()[-1]
	g = load("res://main.tscn").instantiate()
	root.add_child(g)
	await create_timer(1.0).timeout
	var s = g.survival
	s.no_cues = true
	await shot("cabin")
	g.open_peephole()
	for i in s.ROSTER.size():
		if not s.roster_ok(i): continue
		s.visitor = s.person(i)
		s.open_door_view()
		await shot(s.visitor.sprite)
	s.visitor = {}
	s.open_door_view()
	await shot("empty")
	assert(g.choices.get_child_count() == 1)
	g.close_detail(true)
	await create_timer(0.9).timeout
	g.open_view_key(KEY_2)
	await shot("kitchen")
	g.close_detail(true)
	await create_timer(0.8).timeout
	g.open_view_key(KEY_1)
	await shot("shelves")
	g.close_detail(true)
	await create_timer(0.8).timeout
	var camp = g.outdoor
	var sky_before: Color = g.stage.sky.sky_horizon_color
	camp.force_kind = "lake"
	camp.threat_limit = 999.0
	g.stop_number += 1
	s.place.arrive()
	s.day_len = 6
	g.energy = 6
	s.seasons.weather = "clear"
	camp.enter(true)
	await shot("dawn",1.3)
	g.energy = 4
	await shot("noon")
	g.energy = 1
	await shot("dusk")
	g.close_detail(true)
	assert(g.stage.sky.sky_horizon_color.is_equal_approx(sky_before))
	s.seasons.weather = "fog"
	g.energy = 3
	camp.enter(true)
	await shot("fog",1.2)
	g.close_detail(true)
	await create_timer(0.7).timeout
	if not g.night: g.toggle_night()
	g.nightfx.play("ugle")
	await shot("watcher",1.5)
	assert(not g.ui.hud.visible)
	g.nightfx.clear()
	await process_frame
	assert(not is_instance_valid(g.nightfx.eye_pair))
	await create_timer(0.7).timeout
	assert(g.ui.hud.visible)
	for length in [4,5,6]:
		s.day_len = length
		assert(s.daylight_index(length) == 0)
		assert(s.daylight_index(1) == 5)
		for remaining in range(1,length):
			assert(s.daylight_index(remaining-1) >= s.daylight_index(remaining))
	g.queue_free()
	await process_frame
	print("VISITORS_OK")
	quit()
