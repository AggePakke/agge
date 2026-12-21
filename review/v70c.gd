extends SceneTree
# v70c: tools work where they are used: match at the stove, hatchet at the dead
# wood, lighter at the campfire. Set STILL_HERE_REVIEW_DIR for pictures.
var g
func shot(n: String) -> void:
	await RenderingServer.frame_post_draw
	var dir := OS.get_environment("STILL_HERE_REVIEW_DIR")
	if dir != "": g.get_viewport().get_texture().get_image().save_png(dir+"/"+n+".png")
# The tool is seen over its target: on the line from the eye to it.
func on_line(n, target: Vector3) -> bool:
	if n == null or not is_instance_valid(n): return false
	var cam: Vector3 = g.camera.global_position
	return rad_to_deg((n.global_position-cam).angle_to(target-cam)) < 20.0
func _initialize() -> void:
	create_timer(150.0).timeout.connect(func(): print("V70C_TIMEOUT"); quit(1))
	call_deferred("run")
func run() -> void:
	var dir := OS.get_environment("STILL_HERE_REVIEW_DIR")
	if dir != "": DirAccess.make_dir_recursive_absolute(dir)
	g = load("res://main.tscn").instantiate()
	root.add_child(g)
	await create_timer(1.0).timeout
	var s = g.survival
	var ok := true
	# 1. A match lights the stove: the head turns there and the match works at the stove.
	g.anims.strike_flame("match","stove")
	await create_timer(1.3).timeout
	var at_stove: bool = on_line(g.anims.held_node,g.anims.stove_pos())
	await shot("c1_match_stove")
	await create_timer(0.6).timeout
	await shot("c2_match_lit")
	await create_timer(3.0).timeout
	print("V70C stove at=",at_stove," done=",g.anims.held_node == null)
	if not at_stove or g.anims.held_node != null: ok = false
	# 1b. At night the flare goes to the rear window where the trouble is.
	g.night = true
	s.current_event = "vindue"
	var spot: Vector3 = g.anims.night_spot()
	g.anims.use_item("Flare")
	await create_timer(1.5).timeout
	var at_window: bool = on_line(g.anims.held_node,spot)
	await shot("c2b_flare_window")
	await create_timer(4.0).timeout
	print("V70C flare window=",at_window)
	if not at_window: ok = false
	# 1c. A bandage wraps low in view, where the wound is.
	s.current_event = ""
	g.anims.held_use("Bandages")
	await create_timer(1.2).timeout
	await shot("c2c_bandage")
	await create_timer(3.0).timeout
	g.night = false
	# 2. The hatchet cuts dead wood at the camp, at the wood.
	g.outdoor.force_kind = "woods"
	g.energy = 6
	s.gear.area_for("Hatchet").visible = true
	g.outdoor.set_up()
	await create_timer(2.5).timeout
	var branch = null
	for a in g.outdoor.branch_areas:
		if a.visible and not a.get_meta("taken",false): branch = a; break
	if branch == null: print("V70C no branch"); ok = false
	else:
		g.camera.global_transform = g.outdoor.station_transform("camp")
		var bpos: Vector3 = branch.global_position
		g.outdoor.cut_wood(branch,"Hatchet")
		await create_timer(1.15).timeout
		var near: bool = on_line(g.anims.held_node,bpos)
		await shot("c3_hatchet_wood")
		await create_timer(0.35).timeout
		await shot("c4_hatchet_chop")
		await create_timer(4.0).timeout
		print("V70C wood near=",near," done=",g.anims.held_node == null)
		if not near or g.anims.held_node != null: ok = false
	# 3. The campfire: the match goes to the fire ring.
	s.give("wood",4)
	s.give("matches",2)
	g.energy = 4
	g.outdoor.station = "Campfire"
	g.camera.global_transform = g.outdoor.station_transform("Campfire")
	g.outdoor.light_fire()
	await create_timer(1.35).timeout
	await shot("c5_fire_match")
	await create_timer(3.0).timeout
	print("V70C fire lit=",g.outdoor.fire_lit)
	if not g.outdoor.fire_lit: ok = false
	await shot("c6_fire_burns")
	print("V70C_OK" if ok else "V70C_FAIL")
	quit(0 if ok else 1)
