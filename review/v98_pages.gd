extends SceneTree
# v0.98: the last page, the pages on the title screen, and the curtains.
# Needs a screen. ONLY=end,win,roads,start,ach,curtains
var g
var dir := OS.get_environment("STILL_HERE_REVIEW_DIR")
func shoot(name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s.png" % [dir,name])

func _initialize() -> void:
	root.size = Vector2i(1280,720)
	var runs = preload("res://runs.gd")
	var un = preload("res://unlocks.gd")
	var c := ConfigFile.new()
	c.set_value("runs","count",3)
	c.set_value("runs","best",21)
	c.set_value("ach","got",["first_night","week","three_legs","raccoon","good_dog","away"])
	c.save("user://records.cfg")
	var only := OS.get_environment("ONLY").split(",",false)
	g = load("res://main.tscn").instantiate()
	root.add_child(g)
	await create_timer(1.0).timeout
	var s = g.survival
	if "roads" in only or "ach" in only or "start" in only:
		var t = load("res://title_screen.gd").new()
		root.add_child(t)
		t.setup(g)
		await create_timer(1.0).timeout
		for one in [["roads","pick_road"],["ach","show_achievements"],["start","pick_start"]]:
			if not one[0] in only: continue
			t.call(one[1])
			await create_timer(0.8).timeout
			await shoot(one[0])
		t.queue_free()
	if g.looking_forward: g.turn_seat()
	await create_timer(1.0).timeout
	if "curtains" in only:
		for one in un.CURTAINS:
			un.choose("curtain",one[0])
			un.hang(g)
			await create_timer(0.4).timeout
			await shoot("curtain_"+one[0])
	for how in ["end","win"]:
		if not how in only: continue
		g.day = 34
		s.run_stats = {"met":9,"rode":["Dewey","Raven","Pearl"],"lost":2,"bad_nights":12,"quiet_nights":14}
		for p in s.ROSTER:
			if str(p.id) in ["dewey","raven","pearl"]:
				if not str(p.name) in s.run_stats.rode: s.run_stats.rode.append(str(p.name))
		s.run_stats.rode = s.run_stats.rode.filter(func(n): return s.ROSTER.any(func(p): return str(p.name) == n))
		s.walker_idx = 7
		s.walker_step = 3
		s.turns = []
		s.note_turn(9,"you let Dewey in",2.0)
		s.note_turn(14,"the fridge ran empty")
		s.note_turn(21,"winter came with no firewood stacked")
		s.note_turn(26,"you said the cut was nothing",3.0)
		s.note_turn(33,"you stayed too long in one place",2.5)
		s.satiety = 14
		s.wound = 1
		s.end_run("It comes in through the rear window, and this time you're not fast enough." if how == "end" else "The ferry smells of diesel and coffee. Behind you, very small, stands a camper with its lights on.","death" if how == "end" else "ferry","" if how == "end" else "The crossing")
		await create_timer(4.5).timeout
		await shoot(how)
	quit()
