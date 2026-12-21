extends SceneTree
# v74e: the camper wears where you can see it: the engine lamp, a soft tire
# that pulls on the road, and a hatch seal that stains the ceiling and drips.
var g
var dir := ""
func shot(n):
	await RenderingServer.frame_post_draw
	if dir != "": root.get_texture().get_image().save_png(dir.path_join(n+".png"))
func _initialize():
	create_timer(180.0).timeout.connect(func(): print("V74E_TIMEOUT"); quit(1))
	call_deferred("run")
func labels() -> Array:
	var out := []
	for b in g.choices.get_children(): if b is Button: out.append(b.text + (" (off)" if b.disabled else ""))
	return out
func run():
	dir = OS.get_environment("STILL_HERE_REVIEW_DIR")
	if dir != "": DirAccess.make_dir_recursive_absolute(dir)
	g = load("res://main.tscn").instantiate(); root.add_child(g)
	await create_timer(1.0).timeout
	var s = g.survival
	var j = s.jobs
	var ok := true
	var c0: int = j.drive_cost()
	j.wear = 60; j.tyre = 65; j.leak = 55
	s.seasons.weather = "drizzle"
	g.update_status()
	if j.drive_cost() <= c0: print("V74E soft tire is free"); ok = false
	if not g.get_meta("leak_stain").visible: ok = false
	if not g.get_meta("leak_drip").emitting: print("V74E no drip"); ok = false
	await create_timer(0.6).timeout
	await shot("wear_cabin")
	# Look up at the stain.
	g.stage.cinematic = true
	g.camera.rotation_degrees = Vector3(38,0,0)
	g.camera.position = Vector3(0.3,1.6,0.9)
	await create_timer(0.4).timeout
	await shot("wear_ceiling")
	g.camera.rotation_degrees = Vector3(-12,180,0)
	g.camera.position = Vector3(0.2,1.55,3.95)
	await create_timer(0.4).timeout
	await shot("wear_lamp")
	g.stage.cinematic = false
	g.tape = 2; g.energy = 3
	j.tools_menu()
	print("V74E tools: ",g.message.text," ",labels())
	if not "Seal the hatch · 1 daylight" in labels(): ok = false
	var lines := []
	j.morning_wear(lines,true)
	print("V74E morning: ",lines)
	j.seal_hatch()
	g.update_status()
	if j.leak != 0 or g.get_meta("leak_stain").visible: ok = false
	# A long road on a bad tire ends on the shoulder.
	j.tyre = 99
	var flats := 0
	for i in 20:
		j.tyre = 99; j.pending_note = ""
		j.after_drive()
		if "flat" in j.pending_note or "bang" in j.pending_note: flats += 1
	print("V74E flats in 20: ",flats," note: ",j.pending_note)
	if flats == 0: ok = false
	print("V74E_OK" if ok else "V74E_FAIL")
	quit(0 if ok else 1)
