extends SceneTree
# v48 review: every new day event, each outcome run once. Set STILL_HERE_REVIEW_DIR.
var g
func shot(name: String, wait: float = 0.6) -> void:
	await create_timer(wait).timeout
	await RenderingServer.frame_post_draw
	g.get_viewport().get_texture().get_image().save_png(OS.get_environment("STILL_HERE_REVIEW_DIR") + "/" + name + ".png")
func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(OS.get_environment("STILL_HERE_REVIEW_DIR"))
	g = load("res://main.tscn").instantiate()
	root.add_child(g)
	await create_timer(0.8).timeout
	var s = g.survival
	var d = s.ev.days
	g.day = 4
	var i := 0
	for id in d.IDS:
		g.health = 100
		g.energy = 4
		s.h.clear_choices()
		s.morning_active = true
		g.event_active = true
		d.start(id)
		if i < 4: await shot("d%02d_%s" % [i,id])
		var labels := []
		for c in s.live_choices: labels.append(str(c.label) + (" [%d]" % c.pct if c.has("pct") else ""))
		print("DAY ", id, " title=", s.card_title.text, " choices=", labels)
		for c in s.live_choices.duplicate():
			print("   win  ", c.label, ": ", c.win.call())
			if c.has("lose"): print("   lose ", c.label, ": ", c.lose.call())
		s.hide_card()
		s.visitor = {}
		i += 1
	# v53: rare events, each outcome once.
	for id in ["white_moose","helicopter","ice_cream","keeper"]:
		g.health = 100
		g.energy = 4
		s.rare_left = [id]
		g.day = 8
		s.h.clear_choices()
		s.morning_active = true
		g.event_active = true
		var tries := 0
		while not s.ev.rare.try_start(): tries += 1
		if id == "helicopter": await shot("r_%s" % id)
		print("RARE ", id, " title=", s.card_title.text)
		for c in s.live_choices.duplicate():
			print("   win  ", c.label, ": ", c.win.call())
			if c.has("lose"): print("   lose ", c.label, ": ", c.lose.call())
		s.hide_card()
	print("PARTS ", s.goals.parts, " ", s.goals.parts_line())
	# Peaceful nights and the per-run mix.
	var counts := {}
	for n in 300:
		g.day = 1 + n % 30
		var k: String = s.pick_tonight()
		counts[k] = counts.get(k,0) + 1
	print("MIX peace=", s.peace_weight, " visitors=", s.visitor_rate, " fred=", counts.get("fred",0), " kinds=", counts.size(), " absent=", s.event_bias.keys().filter(func(k): return s.event_bias[k] == 0.0))
	assert(counts.get("fred",0) > 0)
	print("DAY_OK")
	quit()
