extends SceneTree
# v74g: rain on the road. The drops are pushed up the glass by the wind, the
# wipers sweep and the glass fills again behind them. A soft tire leans the view.
var g
var dir := ""
func shot(n):
	await RenderingServer.frame_post_draw
	if dir != "": root.get_texture().get_image().save_png(dir.path_join(n+".png"))
func _initialize():
	create_timer(120.0).timeout.connect(func(): print("V74G_TIMEOUT"); quit(1))
	call_deferred("run")
func run():
	dir = OS.get_environment("STILL_HERE_REVIEW_DIR")
	if dir != "": DirAccess.make_dir_recursive_absolute(dir)
	g = load("res://main.tscn").instantiate(); root.add_child(g)
	await create_timer(1.0).timeout
	var ok := true
	var s = g.survival
	s.seasons.weather = "storm" if OS.get_environment("V74G_STORM") == "1" else "drizzle"
	g.energy = 4
	s.place.forks_enabled = false
	if OS.get_environment("V74G_SOFT") == "1": s.jobs.tyre = 70
	g.v4.drive_now()
	for i in 300:
		if g.v4.driving: break
		await process_frame
	await create_timer(4.5).timeout
	var a = g.ambience
	# v82: the blades are turned by dusk.gd; wait for a sweep.
	var piv: Array = g.dusk.blades
	var most := 0.0
	for i in 40:
		most = maxf(most,absf(piv[0].rotation.z) if piv.size() > 0 else 0.0)
		await create_timer(0.05).timeout
	print("V74G wipers found: ",piv.size()," widest=",most)
	if piv.size() != 2 or most < 0.2: ok = false
	for i in 4:
		await shot("rain_drive_%d" % i)
		await create_timer(0.33).timeout
	while g.v4.driving: await process_frame
	await create_timer(1.0).timeout
	print("V74G parked angle: ",piv[0].rotation_degrees.z)
	if absf(piv[0].rotation_degrees.z) > 1.0: ok = false
	print("V74G_OK" if ok else "V74G_FAIL")
	quit(0 if ok else 1)
