extends SceneTree

var game
var graphical := true
var output_dir := ""

func _initialize() -> void:
	graphical = DisplayServer.get_name() != "headless"
	var custom_dir := OS.get_environment("STILL_HERE_REVIEW_DIR")
	output_dir = custom_dir if not custom_dir.is_empty() else ProjectSettings.globalize_path("user://review-v15")
	if graphical and DirAccess.make_dir_recursive_absolute(output_dir) != OK:
		push_error("Cannot create screenshot directory " + output_dir)
		quit(1)
		return
	create_timer(48.0).timeout.connect(func():
		push_error("V15 review did not finish")
		quit(1))
	call_deferred("run_checks")

func shot(label: String) -> void:
	if not graphical: return
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	assert(root.get_texture().get_image().save_png(output_dir.path_join(label + ".png")) == OK)

func hit_test(area: Node3D) -> void:
	var center: Vector3 = area.get_child(0).global_position
	var mouse: Vector2 = game.camera.unproject_position(center)
	var hit: Dictionary = game.target_at_viewport_point(mouse)
	if hit.get("collider") != area:
		push_error("Hit test failed for %s at %s. Hit %s, turning %s" % [area.get_meta("label"),mouse,hit.get("collider"),game.turning])
		quit(1)
		assert(false)

func run_checks() -> void:
	var assets := [
		"peaches_jar","sardine_tin","ration_pouch","matches","canteen","enamel_bowl",
		"folded_map","compass","bandage_roll","medicine_bottle","walkie_talkie","wool_socks",
		"pocketknife","snare_trap","yellow_rope","keyring",
		"spruce","birch","oak_sapling","fallen_moss_log","pine_boughs","brown_mushrooms",
		"amanita_mushrooms","fern","gray_rock","mossy_rock","branch_pile","dry_grass",
		"puddle","reeds","white_flowers","pinecone",
		"passenger_mira","passenger_older_man","passenger_asha","passenger_burgundy",
		"passenger_jun","passenger_braids","passenger_beanie","passenger_older_woman"
	]
	for asset in assets:
		assert(FileAccess.file_exists("res://art/" + asset + ".png"),asset)
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	await create_timer(0.55).timeout
	for label in game.stage.CABIN_PROPS:
		assert(game.stage.art[label] != null,label)
	for label in game.stage.NEW_PROPS:
		assert(game.stage.art[label] != null,label)
	assert(game.stage.stock.size() == 6 and game.stage.fridge_stock.size() == 12)
	assert(game.stage.PASSENGERS.size() == 8)
	assert(game.stage.art["Besøgende"] != null)
	var kitchen_images := []
	for child in game.world.get_children():
		if child is Sprite3D and child.texture != null and child.position.y > 2.1 and child.position.y < 2.7:
			kitchen_images.append(child)
	assert(kitchen_images.size() >= 6)
	var cupboard_access: Node3D
	for area in game.interactables:
		if area.get_meta("label") == "Køkken": cupboard_access = area
	assert(cupboard_access != null)
	assert(cupboard_access.has_meta("label"))
	for item in game.stage.stock:
		assert(item.get_child(1).texture != null)
		assert(item.get_child(0).shape.size.y < 0.301)
	game.hover_label.self_modulate.a = 0.0
	for hit in game.interactables:
		if hit.get_meta("label") in ["Emaljekrus","Skærebræt og dåseåbner","Værktøjsrulle"]:
			hit_test(hit)
	assert(game.stage.toolkit.get_parent() == game.stage.door)
	hit_test(game.stage.lantern)
	for area in game.interactables:
		if area.get_meta("label") == "Køkken": hit_test(area)
	await shot("kabine")
	var seat: Transform3D = game.camera.transform
	game.open_kitchen()
	assert(game.detail_mode == "kitchen")
	await physics_frame
	await physics_frame
	for area in game.interactables:
		if area.get_meta("label") in ["Gryde","Radio","Emaljekrus","Skærebræt og dåseåbner"]:
			hit_test(area)
	await shot("koekken")
	game.show_water_choice()
	assert(not game.choices.get_child(0).disabled)
	game.close_detail()
	assert(game.camera.transform.is_equal_approx(seat))
	game.open_storage()
	assert(game.detail_mode == "storage")
	await physics_frame
	await physics_frame
	for item in game.stage.stock: hit_test(item)
	await shot("baghylder")
	game.use_flashlight()
	assert(game.flashlight_uses == 2 and game.flashlight.visible)
	await shot("lommelygte")
	game.use_flashlight()
	assert(not game.flashlight.visible)
	game.replace_batteries()
	assert(game.batteries == 0 and game.flashlight_uses == 3)
	game.feed_dog()
	assert(game.dog_food == 0 and game.dog_search_bonus)
	game.close_detail()
	game.open_fridge()
	assert(game.detail_mode == "fridge" and game.camera.cull_mask == 2 and game.camera.environment == game.fridge_environment)
	await shot("koeleskab")
	var clicked: Node3D = game.stage.fridge_stock[1]
	var another: Node3D = game.stage.fridge_stock[2]
	await physics_frame
	await physics_frame
	hit_test(clicked)
	hit_test(another)
	game.eat_from_fridge(clicked)
	assert(game.food == 3 and not clicked.visible and another.visible)
	game.close_detail()
	assert(game.camera.cull_mask == 1 and game.camera.environment == null)
	game.open_rear_window()
	await shot("bagvindue")
	game.close_detail()
	game.open_peephole()
	assert(game.peephole_picture.get_node("Background").texture.get_size().x >= 640)
	await shot("kighul")
	game.close_detail()
	game.turn_seat()
	await create_timer(0.85).timeout
	while game.turning: await process_frame
	await physics_frame
	await physics_frame
	var mirror: Node3D = game.get_meta("rear_view_mirror")
	assert(mirror.get_child(-1).texture != null)
	hit_test(mirror)
	await shot("foererplads")
	game.v4.drive()
	await create_timer(1.7).timeout
	assert(game.stage.windshield_landscape.scale.x > 1)
	await shot("koersel")
	await create_timer(1.7).timeout
	assert(game.detail_mode == "stop" and game.stage.windshield_landscape.scale == Vector3.ONE)
	await physics_frame
	await physics_frame
	for target in game.stage.stop_targets:
		hit_test(target)
		var point: Vector2 = game.camera.unproject_position(target.global_position)
		var bounds := Rect2(Vector2(70,50),Vector2(game.viewport.size)-Vector2(140,90))
		assert(bounds.has_point(point),target.get_meta("label"))
	await shot("stop")
	game.search_stop(0)
	assert(game.food == 7 and game.energy == 1 and not game.dog_search_bonus)
	game.next_day()
	assert(game.event_active)
	game.resolve_event("Spand",4)
	await create_timer(2.40).timeout
	await shot("regn")
	await create_timer(2.15).timeout
	assert(game.water == 7 and not game.event_active)
	await game.next_day()
	assert(game.day == 2)
	game.next_day()
	assert(game.event_active)
	var before: int = game.health
	await game.resolve_leak(false,true)
	assert(game.blankets == 0 and game.health == before and not game.event_active)
	game.open_stop()
	game.searched_stop = false
	game.stop_number = 1
	game.close_detail()
	game.toggle_tools()
	assert(game.tools_packed and game.tool_charges == 2)
	game.open_stop()
	var health_before: int = game.health
	game.search_stop(2)
	assert(game.batteries == 1 and game.tool_charges == 1 and not game.tools_packed and game.health == health_before)
	game.toggle_tools()
	game.open_stop()
	game.searched_stop = false
	game.stop_number = 2
	game.search_stop(2)
	assert(game.tool_charges == 0 and not game.stage.toolkit.visible and game.health == health_before)
	game.toggle_lantern()
	assert(game.batteries == 0 and game.stage.lantern_light.visible)
	game.open_storage()
	hit_test(game.stage.lantern)
	await shot("lanterne")
	game.close_detail()
	game.toggle_lantern()
	game.toggle_lantern()
	assert(game.batteries == 0 and game.stage.lantern_light.visible)
	await game.next_day()
	assert(game.day == 3 and not game.stage.lantern_light.visible)
	game.toggle_lantern()
	assert(not game.stage.lantern_light.visible)
	game.audio.stop()
	game.queue_free()
	await process_frame
	await process_frame
	print("V15_OK")
	quit()
