extends SceneTree
# Still Here v39 review: the house zombie's senses (sight, sound, search, lunge).
var game
var house
var out := ""

func _initialize() -> void:
	out = OS.get_environment("STILL_HERE_REVIEW_DIR")
	if out.is_empty(): out = ProjectSettings.globalize_path("user://review-zombie")
	DirAccess.make_dir_recursive_absolute(out)
	create_timer(120.0).timeout.connect(func():
		push_error("zombie review timed out")
		quit(1))
	call_deferred("run")

func shot(label: String) -> void:
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join(label + ".png"))

func place(p: Vector3) -> void:
	house.body.position = p
	house.body.velocity = Vector3.ZERO

func face_zombie() -> void:
	var d: Vector3 = house.zombie.global_position - house.body.global_position
	house.look_yaw = rad_to_deg(atan2(-d.x,-d.z))
	house.look_pitch = -6.0

func log_state(tag: String) -> void:
	var z: Vector3 = house.zombie.position
	print("%s state=%s z=(%.1f,%.1f) me=(%.1f,%.1f) known=%s see_t=%.1f lunge=%.2f" % [tag,house.zstate,z.x,z.z,house.body.position.x,house.body.position.z,str(house.zknown),house.zsee_time,house.zlunge])

func wait(sec: float, follow := true) -> void:
	var end := Time.get_ticks_msec() + int(sec*1000.0)
	while Time.get_ticks_msec() < end:
		await process_frame
		if follow: face_zombie()

func run() -> void:
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	await create_timer(0.5).timeout
	game.start_intro(true)
	house = game.house
	house.immortal = true
	await create_timer(0.3).timeout
	house.clock = 0.01
	await create_timer(0.3).timeout
	assert(house.phase == "pack")
	house.zclock = 0.05
	# 1. In plain sight in the hall: it chases.
	place(Vector3(9.0,0.02,6.5))
	await wait(1.5)
	log_state("sight")
	await shot("z01_jagter")
	var saw: String = house.zstate
	# 2. Duck far away behind walls: it loses you and goes to search.
	place(Vector3(1.0,0.02,-4.0))
	await wait(6.0,false)
	log_state("lost")
	var lost: String = house.zstate
	await wait(8.0,false)
	log_state("searching")
	var searched: String = house.zstate
	await wait(0.5)
	await shot("z02_leder")
	# 3. A dropped item makes noise: it turns and comes to look.
	house.make_noise(30.0)
	await wait(0.4,false)
	log_state("heard")
	var heard: String = house.zstate
	# 4. Step in front of it close by: it lunges.
	var z: Vector3 = house.zombie.position
	var f := Vector3(-sin(house.zombie.rotation.y),0,-cos(house.zombie.rotation.y))
	place(z + f*1.5 + Vector3(0,0.02,0))
	var lunged := false
	var end := Time.get_ticks_msec() + 1200
	while Time.get_ticks_msec() < end:
		await process_frame
		face_zombie()
		if house.zlunge > 0.0 and not lunged:
			lunged = true
			await shot("z03_udfald")
	log_state("lunge")
	# 5. The three kinds side by side in the utility room, posed like the real one.
	house.zstate = "done_test"
	house.zombie.visible = false
	place(Vector3(9.0,0.02,6.5))
	var origin := Vector3(9.0,0,6.5)
	var dir := Vector3(10.8,0,8.3)-origin
	dir = dir.normalized()
	var side := Vector3(-dir.z,0,dir.x)
	var model = preload("res://zombie_model.gd").new(house)
	for v in 3:
		var parts: Dictionary = model.build(v)
		var z3: Node3D = parts.root
		house.root.add_child(z3)
		z3.position = origin + dir*2.3 + side*(float(v)-1.0)*0.62
		z3.rotation.y = atan2(dir.x,dir.z)
		for k in parts.keys():
			if k == "root": continue
			var src: Node3D = house.zparts[k]
			parts[k].rotation = src.rotation
			if k == "hips": parts[k].position = src.position
	house.look_yaw = rad_to_deg(atan2(-dir.x,-dir.z))
	house.look_pitch = -8.0
	await create_timer(0.3).timeout
	await shot("z04_tre_slags")
	# Up close on the middle one: face and hands.
	place(origin + dir*1.15 + Vector3(0,0.02,0))
	house.look_pitch = 4.0
	await create_timer(0.3).timeout
	await shot("z05_taet_paa")
	print("RESULT sight=%s lost=%s search=%s heard=%s lunge=%s" % [saw,lost,searched,heard,str(lunged)])
	if saw == "chasing" and lost != "chasing" and heard == "investigate" and lunged: print("ZOMBIE_OK")
	quit(0)
