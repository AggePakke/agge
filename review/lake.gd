extends SceneTree
# v35 review: sets up camp outside at each kind of stop. Set STILL_HERE_REVIEW_DIR.
var g
var o
func shot(name: String, wait: float = 0.6) -> void:
	await create_timer(wait).timeout
	await RenderingServer.frame_post_draw
	g.get_viewport().get_texture().get_image().save_png(OS.get_environment("STILL_HERE_REVIEW_DIR") + "/" + name + ".png")
func area(label: String) -> Node3D:
	for a in o.spots:
		if a.get_meta("label") == label and a.is_visible_in_tree(): return a
	return null
func hover(label: String) -> void:
	var a := area(label)
	g.interaction_visuals.hover(a)
func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(OS.get_environment("STILL_HERE_REVIEW_DIR"))
	g = load("res://main.tscn").instantiate()
	root.add_child(g)
	await create_timer(0.8).timeout
	o = g.outdoor
	o.force_kind = "lake"
	var s = g.survival
	s.give("raw_meat",2)
	s.give("matches",2)
	g.energy = 4
	g.door_menu()
	await shot("c00_door_menu")
	o.set_up()
	o.threat_limit = 999.0
	await shot("c01_lake_camp",1.0)
	g.camera.fov = 30
	g.camera.rotation_degrees = Vector3(-9,180+28,0)
	o.look_yaw = 28
	g.set_process(false)
	hover("Dry branches")
	await shot("c02_hover_branch",0.3)
	g.set_process(true)
	g.camera.fov = 66
	o.click(area("Dry branches"))
	o.click(area("Dry branches"))
	hover("Campfire")
	o.click(area("Campfire"))
	await shot("c03_fire_menu",0.3)
	await o.light_fire()
	g.interaction_visuals.hover(null)
	await shot("c04_fire_lit",1.5)
	o.click(area("Lake shore"))
	await shot("c05_water_menu",0.3)
	o.click(area("Dock"))
	o.start_fishing()
	await create_timer(1.2).timeout
	o.bites_left = 2
	o.bite_at = o.fish_clock+1.0
	await shot("c06_fishing",0.4)
	await create_timer(0.8).timeout
	await shot("c07_bite",0.05)
	o.pull()
	await shot("c08_catch",0.4)
	await shot("c08b_landed",1.4)
	await create_timer(2.5).timeout
	o.threat_limit = 0.0
	o.noise(1.0)
	await shot("c09_out_of_the_trees",2.5)
	# Mountains, house and woods.
	for c in s.live_choices:
		if str(c.label).begins_with("Back inside"):
			await s.pick(c)
			break
	await shot("c10_threat_result",0.5)
	s.continue_night()
	if g.detail_mode == "camp": g.close_detail(true)
	for k in [1,2,3]:
		g.stop_number = k
		o.force_kind = o.KINDS[k % o.KINDS.size()]
		o.closed_day = -1
		o.camp_day = -1
		g.energy = 4
		o.set_up()
		o.threat_limit = 999.0
		await shot("c%d_%s" % [10+k,o.kind],1.0)
		if k == 2:
			o.click(area("Farmhouse"))
			await shot("c14_house_menu",0.3)
		g.close_detail(true)
	# Inside: hover glow on a shelf item, and a night event with prepared items.
	g.open_storage()
	await create_timer(0.8).timeout
	g.set_process(false)
	for a in g.interactables:
		if a.get_meta("label","") == "Flare":
			g.interaction_visuals.hover(a)
	await shot("c15_rear_shelves_rod",0.3)
	g.interaction_visuals.hover(null)
	g.set_process(true)
	g.close_detail(true)
	await create_timer(0.5).timeout
	g.event_active = true
	s.night_walkers(false)
	await shot("c16_night_prepared",0.6)
	assert(s.prepared.size() > 0)
	var flare: Node3D = null
	for a in s.prepared:
		if a.get_meta("label") == "Flare": flare = a
	g.peek(KEY_1)
	await create_timer(0.5).timeout
	await shot("c16b_night_peek_shelves",0.1)
	g.set_process(false)
	g.interaction_visuals.hover(flare)
	g.hover_label.text = flare.get_meta("prepared_label")
	g.hover_label.show()
	g.hover_label.position = g.camera.unproject_position(flare.global_position)*2+Vector2(-40,36)
	await shot("c17_night_hover_flare",0.4)
	g.set_process(true)
	await s.pick_prepared(flare)
	await shot("c18_night_flare_result",0.6)
	print("CAMP_OK ", g.message.text)
	quit()
