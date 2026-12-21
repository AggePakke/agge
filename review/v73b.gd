extends SceneTree
# v71: a drive ends in the camp's own world. The approach must end exactly on
# the parking pose, the views must come from that pose, and the camera must be
# moving along the road before it turns in. Set STILL_HERE_REVIEW_DIR for shots.
var g
var dir := ""
func shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	if dir != "": root.get_texture().get_image().save_png(dir.path_join(name+".png"))

func _initialize() -> void:
	create_timer(300.0).timeout.connect(func(): print("V73B_TIMEOUT"); quit(1))
	call_deferred("run")

func run() -> void:
	dir = OS.get_environment("STILL_HERE_REVIEW_DIR")
	if dir != "": DirAccess.make_dir_recursive_absolute(dir)
	g = load("res://main.tscn").instantiate()
	root.add_child(g)
	await create_timer(1.0).timeout
	var ok := true
	var c = g.outdoor
	if not c.built: c.build()
	var a = c.approach
	var pose: Transform3D = c.parking_pose()
	var last: Transform3D = a.at(1.0)
	var err := last.origin.distance_to(pose.origin)
	var turn := rad_to_deg(last.basis.z.angle_to(pose.basis.z))
	print("V73B end err=",err," heading err=",turn)
	if err > 0.05 or turn > 2.0: ok = false
	# The approach starts on the road heading along it, in the right lane.
	var first: Transform3D = a.at(0.0)
	var on_road: bool = absf(first.origin.z-c.ORIGIN.z-(a.ROAD_Z-a.LANE)) < 0.1 and first.basis.z.dot(Vector3(-1,0,0)) > 0.99
	print("V73B start on road=",on_road)
	if not on_road: ok = false
	# The track never passes through a tree trunk.
	for s in c.root.find_children("*","Sprite3D",true,false):
		var p: Vector3 = s.global_position - c.ORIGIN
		if not s.visible or not s.texture or not str(s.texture.resource_path).contains("tree"): continue
		for i in 40:
			var q: Vector3 = a.at(float(i)/39.0).origin - c.ORIGIN
			if Vector2(p.x-q.x,p.z-q.z).length() < 1.6 and s.is_visible_in_tree():
				print("V73B tree on the track at ",p); ok = false; break
	# Drive for real and capture the approach.
	g.energy = 4
	if not g.looking_forward:
		g.turn_seat()
		await create_timer(1.0).timeout
	g.survival.place.forks_enabled = false
	g.v4.drive_now()
	for t in (OS.get_environment("V73B_T").split(",") if OS.get_environment("V73B_T") != "" else ["1.0","3.0","4.5","6.0","7.5","9.0","10.5","12.0","13.5","15.0","16.5","18.0","19.5"]):
		t = float(t)
		while g.v4.drive_clock < t and g.v4.driving: await process_frame
		await shot("drive_%04.1f" % t)
	while g.v4.driving: await process_frame
	await create_timer(1.5).timeout
	g.close_detail(true)
	await create_timer(0.5).timeout
	await shot("parked_windshield")
	g.clear_choices()
	g.turn_seat()
	await create_timer(1.2).timeout
	g.open_rear_window()
	await create_timer(0.8).timeout
	await shot("parked_rear")
	g.close_detail()
	await create_timer(0.8).timeout
	g.open_peephole()
	await create_timer(0.8).timeout
	await shot("parked_peephole")
	g.close_detail()
	await create_timer(0.8).timeout
	g.outdoor.step_outside()
	await create_timer(2.5).timeout
	await shot("outside")
	print("V73B_OK" if ok else "V73B_FAIL")
	quit(0 if ok else 1)
