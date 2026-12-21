extends SceneTree
# v76b: road-block scenes. Hard braking, clearing the road (tree and wrecks),
# a failed clear, the logging track, the three-point turn, caught by the horde.
# V76B_CASES picks cases by index (default all). Stills go to STILL_HERE_REVIEW_DIR.
var g
var dir := ""
func shot(n):
	await RenderingServer.frame_post_draw
	if dir != "": root.get_texture().get_image().save_png(dir.path_join(n+".png"))
func _initialize():
	create_timer(400.0).timeout.connect(func(): print("V76B_TIMEOUT"); quit(1))
	call_deferred("run")
func press(t: String) -> bool:
	for b in g.survival.card_choices.get_children():
		if b is Button and b.text.begins_with(t) and not b.disabled:
			b.pressed.emit(); return true
	return false
func steer(pct: int, want: bool) -> void:
	# Seed the next roll so the case plays the way the test asks.
	for k in 4000:
		g.rng.seed = 7000 + k
		var st = g.rng.state
		if (g.rng.randf()*100.0 < pct) == want:
			g.rng.state = st
			return
func run():
	dir = OS.get_environment("STILL_HERE_REVIEW_DIR")
	if dir != "": DirAccess.make_dir_recursive_absolute(dir)
	g = load("res://main.tscn").instantiate(); root.add_child(g)
	await create_timer(1.0).timeout
	var s = g.survival
	var ok := true
	# kind, choice, horde distance, clear succeeds, gear
	var cases := [["tree","Clear the road",4,true,"Hand saw"],["wrecks","Clear the road",4,true,"Crowbar"],
		["tree","Clear the road",4,false,""],["wrecks","Turn back",9,true,""],["tree","Turn back",0,true,""]]
	var pickc := OS.get_environment("V76B_CASES")
	for i in cases.size():
		if pickc != "" and not str(i) in pickc.split(","): continue
		var c: Array = cases[i]
		g.day = 10 + i*6; g.energy = 4; g.health = 100; s.jobs.fuel = 100
		s.place.forks_enabled = false
		s.horde.active = c[2] < 9; s.horde.dist = int(c[2])
		for a in g.interactables:
			if is_instance_valid(a) and a.get_meta("label","") in ["Hand saw","Crowbar","Hatchet","Rope","Paracord"]:
				a.visible = a.get_meta("label") == c[4]
		s.block_day = -99
		g.close_detail(true); g.clear_choices(); s.card.visible = false; g.event_active = false; s.morning_active = false
		if not g.looking_forward: g.turn_seat()
		await create_timer(0.8).timeout
		OS.set_environment("STILL_HERE_BLOCK",c[0])
		g.v4.drive_now()
		var braked_shot := false
		for k in 1200:
			if not braked_shot and g.v4.braked:
				braked_shot = true
				await create_timer(0.3).timeout
				await shot("v76b_%d_brake" % i)
			if s.card.visible and s.card_title.text.to_upper() == "THE ROAD IS BLOCKED": break
			await process_frame
		await create_timer(0.5).timeout
		await shot("v76b_%d_card" % i)
		if c[1] == "Clear the road": steer(s.block.clear_odds(c[0]).pct, c[3])
		if not press(c[1]): print("V76B could not press ",c[1]); ok = false
		await create_timer(0.6).timeout
		s.continue_night()
		var t0 := 0
		while g.v4.driving and t0 < 3000:
			t0 += 1
			if t0 in [90,200,330]: await shot("v76b_%d_scene_%d" % [i,t0])
			await process_frame
		print("V76B ",c.slice(0,4)," -> decided=",s.block.decided," failed=",s.block.failed," over=",s.game_over," cam=",g.camera.position," rot=",g.camera.rotation_degrees," fov=",g.camera.fov)
		if c[3] != (not s.block.failed) and c[1] == "Clear the road": print("V76B outcome mismatch"); ok = false
		if g.camera.position.distance_to(Vector3(0.1,1.72,2.72)) > 0.05 and not s.game_over: print("V76B camera not home"); ok = false
		if s.game_over:
			await create_timer(2.0).timeout
			await shot("v76b_caught_end")
			break
		await create_timer(1.0).timeout
	print("V76B_OK" if ok else "V76B_FAIL")
	quit(0 if ok else 1)
