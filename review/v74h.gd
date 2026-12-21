extends SceneTree
# v74h: each place sounds like itself, and the camper's walls muffle the
# outside until the door opens.
var g
func _initialize():
	create_timer(90.0).timeout.connect(func(): print("V74H_TIMEOUT"); quit(1))
	call_deferred("run")
func run():
	g = load("res://main.tscn").instantiate(); root.add_child(g)
	await create_timer(1.0).timeout
	var ok := true
	var a = g.ambience
	var i := AudioServer.get_bus_index("Outside")
	print("V74H bus ",i," wind bus=",g.sound.wind.bus)
	if i < 0 or g.sound.wind.bus != "Outside": ok = false
	await create_timer(1.5).timeout
	print("V74H inside cutoff ",int(a.cutoff))
	if a.cutoff > 1200.0: ok = false
	g.open_door()
	await create_timer(1.5).timeout
	print("V74H door open cutoff ",int(a.cutoff))
	if a.cutoff < 10000.0: ok = false
	g.close_detail()
	await create_timer(1.5).timeout
	print("V74H closed again ",int(a.cutoff))
	var s = g.survival
	for k in ["lake","woods","mountains","house"]:
		s.place.kind = k
		g.energy = 4; g.night = false
		await create_timer(0.3).timeout
		var st = a.place_loop.stream
		print("V74H ",k," loop: ",st.resource_path.get_file() if st != null and st.resource_path != "" else str(st)," vol ",int(a.place_loop.volume_db))
	print("V74H_OK" if ok else "V74H_FAIL")
	quit(0 if ok else 1)
