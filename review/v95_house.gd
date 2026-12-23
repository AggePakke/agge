extends SceneTree
# v0.95 pictures: rooms, doors, hiding places and the dead in a rolled house
# and in your own. ONLY=raid,home,doors  SEED=3
var g
var r
var n := 0
var pics := OS.get_environment("STILL_HERE_REVIEW_DIR")
func shot(name: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	n += 1
	root.get_texture().get_image().save_png("%s/%02d_%s.png" % [pics,n,name])
func look(from: Vector3, to: Vector3) -> void:
	r.body.position = Vector3(from.x,0.02,from.z)
	r.camera.global_position = r.root.global_position+from
	r.camera.look_at(r.root.global_position+to)
	r.look_yaw = r.camera.rotation_degrees.y
	r.look_pitch = r.camera.rotation_degrees.x
func want(k: String) -> bool:
	var o := OS.get_environment("ONLY")
	return o == "" or k in o.split(",")

func _initialize() -> void:
	g = load("res://main.tscn").instantiate()
	root.add_child(g)
	await create_timer(0.8).timeout
	g.day = 14
	if want("raid"):
		for s in OS.get_environment("SEED").split(",") if OS.get_environment("SEED") != "" else ["3"]:
			await raid(int(s))
	if want("home") or want("yard"): await home()
	print("HOUSE_OK")
	quit()

func raid(s: int) -> void:
	r = load("res://raid_house.gd").new()
	g.add_child(r)
	r.setup(g)
	r.rng.seed = s
	seed(s)
	r.run(["Crowbar"])
	r.rng.seed = s
	while r.phase != "raid": await process_frame
	await create_timer(0.8).timeout
	r.phase = "still"
	for c in r.layer.get_children():
		if c != r.fade: c.visible = true
	await shot("entry_%d" % s)
	if r.held_model != null: r.held_model.hide()
	for cell in r.rooms:
		var o: Vector3 = r.cell_origin(cell)
		look(o+Vector3(3.6,1.6,2.1),o+Vector3(0.6,0.7,2.2))
		await shot("%s_w" % r.rooms[cell])
		look(o+Vector3(0.6,1.6,2.1),o+Vector3(3.8,0.7,2.2))
		await shot("%s_e" % r.rooms[cell])
	if want("doors") or s == 3:
		for spot in r.hideouts:
			look(Vector3(spot.front.x,1.6,spot.front.y)-Vector3(sin(deg_to_rad(spot.yaw)),0,cos(deg_to_rad(spot.yaw)))*0.9,Vector3(spot.at.x,0.8,spot.at.y))
			await shot("front_"+spot.name.replace(" ","_"))
			r.zombies[0].node.position = Vector3(spot.front.x,0,spot.front.y)-Vector3(sin(deg_to_rad(spot.yaw)),0,cos(deg_to_rad(spot.yaw)))*0.8
			r.go_in(spot)
			await create_timer(0.6).timeout
			r.in_hiding()
			await shot("in_"+spot.name.replace(" ","_"))
			r.come_out()
		if not r.doors.all.is_empty():
			var d: Dictionary = r.doors.all[0]
			var eye: Vector3 = d.mid+d.into*1.7+Vector3(0,1.6,0)
			look(eye,d.mid+Vector3(0,1.1,0))
			await shot("door_a")
			r.zombies[0].node.position = d.mid-d.into*0.6
			r.doors.swing(d,not d.open,0.3)
			await create_timer(0.5).timeout
			await shot("door_b")
			if d.open:
				r.zombies[0].node.position += -d.into
				r.doors.swing(d,false,0.3)
			await create_timer(0.5).timeout
			for i in 6: r.doors.hit(d,d.mid-d.into)
			await create_timer(0.8).timeout
			await shot("door_broken")
	r.phase = "raid"
	r.leave("door")
	await create_timer(1.2).timeout
	r.queue_free()

func home() -> void:
	g.start_intro(true)
	r = g.house
	r.immortal = true
	if r.film != null: r.film.queue_free()
	r.cuts = false
	r.start_clock()
	await create_timer(0.3).timeout
	r.phase = "still"
	r.fade.color.a = 0.0
	if want("yard"):
		for v in [["porch",Vector3(8.6,1.6,-7.2),Vector3(5.6,1.5,0)],["door",Vector3(6.2,1.6,-3.6),Vector3(6,1.4,0)],["street",Vector3(6,1.6,-1.6),Vector3(3,1.3,-20)],["street_b",Vector3(9.5,1.6,-3.0),Vector3(17,1.2,-20)],
			["west",Vector3(3.0,1.6,-9.0),Vector3(-10,1.4,0)],["garage_front",Vector3(12.6,1.6,-8.0),Vector3(14.5,1.4,0)],["whole",Vector3(17,3.2,-13.0),Vector3(7,1.6,0)],["gate",Vector3(9.0,1.6,-9.0),Vector3(7.5,1.0,-14)],["back",Vector3(8,1.6,12.2),Vector3(0,1.4,9)]]:
			look(v[1],v[2])
			await create_timer(0.1).timeout
			await shot("yard_"+v[0])
	if want("home"):
		for v in [["hall",Vector3(6,1.6,0.6),Vector3(6,1.1,4)],["living_a",Vector3(4.2,1.6,2.2),Vector3(0.5,0.9,2.6)],["living_b",Vector3(0.9,1.6,0.8),Vector3(3.9,0.9,3.6)],
			["kitchen_a",Vector3(7.9,1.6,0.8),Vector3(11.4,0.9,3.2)],["kitchen_b",Vector3(11.0,1.6,3.9),Vector3(8,0.9,2.6)],
			["bed_a",Vector3(3.9,1.6,5.4),Vector3(1.2,0.7,8.0)],["bed_b",Vector3(0.9,1.6,5.9),Vector3(4.2,1.0,7.8)],
			["bath",Vector3(6.6,1.6,5.4),Vector3(5.6,0.7,8.4)],["utility",Vector3(11.4,1.6,5.4),Vector3(8.4,0.9,8.2)],["garage",Vector3(12.6,1.6,1.0),Vector3(16,0.9,5)]]:
			look(v[1],v[2])
			await create_timer(0.1).timeout
			await shot("home_"+v[0])
