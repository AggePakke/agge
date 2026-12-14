extends SceneTree
# v52 review: the horde seen from the rear window at each distance.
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
	var hd = s.horde
	g.day = 6
	g.toggle_night()
	g.sound.last_scare_day = 999
	hd.active = true
	for d in [4,3,2,1]:
		hd.dist = d
		g.open_rear_window()
		await shot("h%d_horde" % d,0.5)
		g.close_detail(true)
		await create_timer(0.4).timeout
	# Driving pulls away; staying lets them come.
	hd.dist = 1
	var lines := []
	hd.morning(lines)
	print("MORNING ", lines)
	hd.dist = 0
	assert(hd.arrives_tonight())
	hd.dist = 5
	hd.on_drive()
	print("AFTER DRIVE active=", hd.active, " dist=", hd.dist)
	# Rough balance: how often must you drive? Simulate 60 days with a drive every N days.
	for every in [1,2,3,4]:
		var caught := 0
		for run in 200:
			hd.active = true
			hd.dist = 4
			for day in 40:
				var l := []
				hd.morning(l)
				if hd.arrives_tonight():
					caught += 1
					hd.after_attack()
				if day % every == 0: hd.on_drive()
				if not hd.active: break
		print("BALANCE drive every %d days: caught %.2f times per horde" % [every, caught/200.0])
	# A lift: they ride a few drives and get out with a thank-you.
	var v: Dictionary = s.person(1)
	v.wants = "lift"
	v.lift_left = 2
	v.lift_to = "Kenora"
	s.passenger = v
	s.lift_drive()
	assert(not s.passenger.is_empty())
	s.lift_drive()
	assert(s.passenger.is_empty())
	print("LIFT ", s.jobs.pending_note)
	print("HORDE_OK")
	quit()
