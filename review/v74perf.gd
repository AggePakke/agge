extends SceneTree
# v74 performance: frames per second in the camper by day, at night with rain,
# while driving and outside at camp. Run under software rendering (llvmpipe)
# it stands in for a weak PC.
var g
func _initialize():
	create_timer(150.0).timeout.connect(func(): print("PERF_TIMEOUT"); quit(1))
	call_deferred("run")
func measure(name: String, secs: float) -> float:
	var frames := 0
	var t0 := Time.get_ticks_usec()
	var worst := 0.0
	var last := t0
	while Time.get_ticks_usec() - t0 < int(secs*1e6):
		await process_frame
		frames += 1
		var now := Time.get_ticks_usec()
		worst = maxf(worst,(now-last)/1000.0)
		last = now
	var fps := frames/((Time.get_ticks_usec()-t0)/1e6)
	print("PERF %-14s %5.1f fps  worst frame %5.1f ms" % [name,fps,worst])
	return fps
func run():
	g = load("res://main.tscn").instantiate(); root.add_child(g)
	await create_timer(1.5).timeout
	var s = g.survival
	if OS.get_environment("PERF_LOW") == "1":
		g.pause_menu.low_detail = true
		g.access.apply()
	await measure("camper day",4.0)
	s.seasons.weather = "storm"
	g.toggle_night()
	if g.nightfx != null: g.nightfx.rain()
	await measure("night rain",4.0)
	g.toggle_night()
	g.energy = 4
	s.place.forks_enabled = false
	g.v4.drive_now()
	for i in 300:
		if g.v4.driving: break
		await process_frame
	await measure("leaving camp",2.5)
	await create_timer(2.5).timeout
	await measure("driving rain",4.0)
	while g.v4.driving: await process_frame
	await create_timer(1.0).timeout
	g.close_detail(true); s.card.visible = false; g.event_active = false; g.clear_choices()
	g.outdoor.step_outside()
	await create_timer(2.0).timeout
	await measure("outside camp",4.0)
	print("PERF_DONE renderer=",RenderingServer.get_video_adapter_name())
	quit(0)
