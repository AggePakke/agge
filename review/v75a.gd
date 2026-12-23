extends SceneTree
# v75a: a road block. The camper stops in front of it; clearing, the logging
# track and turning back each play out; turning back with the horde right
# behind ends the run.
var g
var dir := ""
func shot(n):
	await RenderingServer.frame_post_draw
	if dir != "": root.get_texture().get_image().save_png(dir.path_join(n+".png"))
func _initialize():
	create_timer(220.0).timeout.connect(func(): print("V75A_TIMEOUT"); quit(1))
	call_deferred("run")
func press(t: String) -> bool:
	for b in g.survival.card_choices.get_children():
		if b is Button and b.text.begins_with(t) and not b.disabled:
			b.pressed.emit(); return true
	return false
func run():
	dir = OS.get_environment("STILL_HERE_REVIEW_DIR")
	if dir != "": DirAccess.make_dir_recursive_absolute(dir)
	g = load("res://main.tscn").instantiate(); root.add_child(g)
	await create_timer(1.0).timeout
	var s = g.survival
	var ok := true
	var cases := [["wrecks","Clear the road",4],["tree","Take the logging track",4],["wrecks","Turn back",4],["tree","Turn back",1]]
	for i in cases.size():
		if OS.has_environment("ONLY") and not str(i) in OS.get_environment("ONLY"): continue
		var c: Array = cases[i]
		g.day = 10 + i*6; g.energy = 4; g.health = 100; s.jobs.fuel = 100
		s.place.forks_enabled = false
		s.horde.active = true; s.horde.dist = int(c[2])
		s.block_day = -99
		g.close_detail(true); g.clear_choices(); s.card.visible = false; g.event_active = false; s.morning_active = false
		if not g.looking_forward: g.turn_seat()
		await create_timer(0.8).timeout
		# Seed the roll so the block happens.
		g.v4.block_kind = ""
		var forced: String = c[0]
		s.block_day = -99
		g.v4.drive_now()
		for k in 300:
			if g.v4.driving: break
			await process_frame
		if g.v4.block_kind == "":
			# Not rolled: place it by hand for the test.
			g.v4.block_kind = forced
			g.v4.highway.place_block(g,forced,g.v4.BLOCK_AT)
		for k in 600:
			if s.card.visible and s.card_title.text.to_upper() == "THE ROAD IS BLOCKED": break
			await process_frame
		await create_timer(0.3).timeout
		if i < 2: await shot("block_%s" % c[0])
		print("V75A card: ",s.card_title.text," choices=",s.card_choices.get_child_count())
		if not press(c[1]): print("V75A could not press ",c[1]); ok = false
		await create_timer(0.5).timeout
		s.continue_night()
		var t0 := 0
		while g.v4.driving and t0 < 1200:
			t0 += 1
			if c[1] == "Turn back" and t0 == 60: await shot("block_uturn_%d" % i)
			await process_frame
		print("V75A ",c," -> decided=",s.block.decided," over=",s.game_over," day=",g.day," fuel=",s.jobs.fuel)
		if c[2] == 1 and c[1] == "Turn back" and not s.game_over: print("V75A (survived a 1-day turn back: allowed at 5 %)")
		if s.game_over:
			await create_timer(3.0).timeout
			await shot("block_caught")
			break
		await create_timer(1.0).timeout
	print("V75A catch odds by dist: ",[1,2,3,4,5].map(func(d): s.horde.dist = d; return s.block.catch_pct()))
	print("V75A_OK" if ok else "V75A_FAIL")
	quit(0 if ok else 1)
