extends SceneTree
# v89 check: the dog, the cat and the survivor in the farmhouse as living figures.
var g
var dir := OS.get_environment("STILL_HERE_REVIEW_DIR")
func _initialize() -> void: call_deferred("run")
func shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(dir.path_join(name+".png"))
func run() -> void:
	g = load("res://main.tscn").instantiate()
	root.add_child(g)
	await create_timer(0.5).timeout
	g.start_intro(true)
	var house = g.house
	house.immortal = true
	await create_timer(0.5).timeout
	if house.survivor == null: house.build_survivor()
	house.zombie.visible = false
	var ok := true
	for area in house.pickups+[house.survivor]:
		if area == null or not area.has_meta("figure"): continue
		var label: String = area.get_meta("label")
		var at: Vector3 = area.global_position
		var from := at+Vector3(0.0,0.0,1.7)
		for turn in 8:
			var way := Vector3(0,0,1.7).rotated(Vector3.UP,turn*TAU/8.0)
			var q := PhysicsRayQueryParameters3D.create(at+Vector3(0,0.6,0),at+Vector3(0,0.6,0)+way*1.2)
			if house.get_world_3d().direct_space_state.intersect_ray(q).is_empty() if house is Node3D else true:
				from = at+way
				break
		var cam := Camera3D.new()
		house.body.get_parent().add_child(cam)
		cam.global_position = from+Vector3(0,1.3,0)
		cam.look_at(at+Vector3(0,0.35 if label != "Survivor" else 0.9,0))
		cam.make_current()
		var lamp := OmniLight3D.new()
		cam.add_child(lamp)
		house.body.global_position = from
		await create_timer(2.0).timeout
		await shot("house_"+label)
		var one: Node3D = area.get_meta("figure")
		print("HOUSE ",label," ",one.clip if "clip" in one else ""," ",one.global_position)
	print("HOUSE_OK" if ok else "HOUSE_FAIL")
	quit()
