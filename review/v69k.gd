extends SceneTree
# v69k: keepsakes. A polaroid above the door for a passenger who's gone, their
# last wish the next morning, letters on the road, the radio losing stations,
# the old dog, the birthday, Cal's message again, the last camper in a ditch.
var out := ""
func _initialize() -> void:
	out = OS.get_environment("STILL_HERE_REVIEW_DIR")
	if out.is_empty(): out = "/tmp/v69k"
	DirAccess.make_dir_recursive_absolute(out)
	create_timer(90.0).timeout.connect(func(): quit(1))
	call_deferred("run")

func run() -> void:
	var g = load("res://main.tscn").instantiate()
	root.add_child(g)
	await create_timer(0.8).timeout
	var s = g.survival
	var k = s.keep
	s.no_cues = true
	for i in 3:
		var p: Dictionary = s.person(i)
		p.aboard = 4
		s.passenger = p
		s.remove_passenger("turned" if i == 2 else "")
	assert(k.gone.size() == 3)
	assert(k.photos.size() == 3)
	assert(not k.wish_queue.is_empty())
	g.peek_frame(g.nightfx.FOCUS["door"])
	await create_timer(0.6).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join("k01_polaroids.png"))
	g.end_peek()
	await create_timer(0.6).timeout
	g.event_active = false
	assert(k.wish_card())
	assert(s.live_choices.size() == 2)
	var r = await s.live_choices[0].win.call()
	assert(str(r) != "")
	s.hide_card()
	# Radio stations.
	g.day = 13
	assert(k.stations() == 3)
	assert(k.radio_note() != "")
	g.day = 50
	assert(k.stations() == 0)
	# Morning lines: birthday, old dog, voicemail.
	k.birthday = 50
	g.has_dog = true
	k.voicemail_day = -100
	var lines := []
	g.rng.seed = 7
	for i in 30:
		k.voicemail_day = -100
		k.morning(lines)
	var all := " ".join(lines)
	assert(all.contains("birthday"))
	assert(all.contains("gray around its muzzle"))
	assert(all.contains("Cal's message"))
	assert(k.dog_warn_scale() < 1.0)
	# Letters and the other camper.
	preload("res://keepsakes.gd").save_last_run(17,"test","We made it to the lake. The water was black.")
	assert(not preload("res://keepsakes.gd").last_run().is_empty())
	g.day = 6
	var notes := 0
	for i in 80:
		s.jobs.pending_note = ""
		if k.on_drive(): notes += 1
	assert(k.letters == k.LETTERS.size())
	assert(k.wreck_seen)
	# Save and load the keepsakes.
	var d: Dictionary = k.to_save()
	k.from_save(d)
	assert(k.photos.size() == 3)
	print("V69K_OK")
	quit(0)
