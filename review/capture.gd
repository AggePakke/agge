extends SceneTree
# Still Here v16 review: drives the main flows and saves screenshots.
# Run: godot --path . --script res://review/capture.gd
# Set STILL_HERE_REVIEW_DIR to choose the output folder.

var game
var graphical := true
var output_dir := ""

func _initialize() -> void:
	graphical = DisplayServer.get_name() != "headless"
	var custom_dir := OS.get_environment("STILL_HERE_REVIEW_DIR")
	output_dir = custom_dir if not custom_dir.is_empty() else ProjectSettings.globalize_path("user://review-v17")
	if graphical and DirAccess.make_dir_recursive_absolute(output_dir) != OK:
		push_error("Cannot create screenshot directory " + output_dir)
		quit(1)
		return
	create_timer(90.0).timeout.connect(func():
		push_error("V17 review did not finish")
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
		push_error("Hit test failed for %s at %s. Hit %s" % [area.get_meta("label"),mouse,hit.get("collider")])
		quit(1)
		assert(false)

# Sleep, then dismiss whatever morning card turns up (they can arrive late).
func wake_up() -> void:
	var s = game.survival
	var start_day: int = game.day
	for i in 40:
		await create_timer(0.25).timeout
		if s.morning_active and s.card.visible: s.continue_night()
		if game.day > start_day and not game.animation_busy and not s.morning_active and i > 18: return

func choose(prefix: String) -> void:
	var s = game.survival
	for attempt in 30:
		for c in s.live_choices:
			if str(c.label).begins_with(prefix):
				await s.pick(c)
				return
		await create_timer(0.1).timeout
	push_error("No choice %s day=%d event=%s tonight=%s cur=%s card=%s choices=%s" % [prefix, game.day, str(game.event_active), str(s.tonight), str(s.current_event), str(s.card.visible), str(s.live_choices.map(func(c): return c.label))])
	assert(false)

func run_checks() -> void:
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	await create_timer(0.6).timeout
	var s = game.survival
	game.rng.seed = 7
	assert(s.visitor.is_empty() and s.passenger.is_empty())
	assert(not game.companion.visible)
	s.visitor = s.new_visitor()
	assert(game.stage.stock.size() == 8)
	await shot("01_kabine_start")

	# Door visitor
	game.open_peephole()
	assert(game.detail_mode == "peephole")
	s.ask_who()
	await create_timer(2.4).timeout
	await shot("02_kighul_dag")
	s.ask_bite()
	s.look_closer()
	await create_timer(2.4).timeout
	await shot("03_kighul_vurdering")
	var name: String = s.visitor.name
	s.invite()
	assert(s.passenger.name == name and game.companion.visible)
	await physics_frame
	await physics_frame
	for area in game.interactables:
		if area.get_meta("label") == "Passenger": hit_test(area)
	await shot("04_kabine_passager")
	s.passenger_menu()
	await shot("05_passager_menu")
	game.clear_choices()

	# Storage, kitchen, comforts
	game.open_storage()
	await physics_frame
	await physics_frame
	for item in game.stage.stock:
		if item.visible: hit_test(item)
	await shot("06_baghylder")
	game.close_detail()
	game.open_kitchen()
	s.pot_menu()
	await shot("07_koekken")
	var mood_before: int = s.mood
	s.cook_meal()
	assert(s.mood > mood_before and s.matches == 1)
	game.close_detail()
	s.pet_cat()
	s.listen_radio()

	# Drive and search
	game.turn_seat()
	await create_timer(0.85).timeout
	game.survival.place.forks_enabled = false
	game.v4.drive()
	await create_timer(3.6).timeout
	if s.morning_active: s.continue_night()
	await create_timer(0.3).timeout
	# v67: no kiosk. Arriving shows the place and what you can do there.
	assert(game.detail_mode == "" and s.place.stop == game.stop_number)
	await shot("08_stop")
	game.clear_choices()
	await shot("09_stop_resultat")

	# Night: walkers
	s.tonight = "vandrere"
	s.noise = 0
	game.night_resolved = 0
	game.next_day()
	assert(game.event_active and s.current_event == "vandrere")
	await create_timer(0.6).timeout
	await shot("10_nat_vandrere")
	await choose("Kill the lights")
	await shot("11_nat_resultat")
	s.continue_night()
	await wake_up()
	assert(game.day == 2)
	await shot("12_morgen")
	# v49: the night is in the diary, in first person.
	assert(s.diary.size() == 1 and s.diary_unread)
	print("DIARY ", s.diary[0])
	game.ui.open_diary()
	await create_timer(0.3).timeout
	await shot("12b_dagbog")
	game.get_node("Diary").close()
	await process_frame

	# Night: rain with the bucket
	s.tonight = "regn"
	s.noise = 0
	s.last_stop = -1   # v37: staying put can draw walkers; keep this night calm
	game.next_day()
	await create_timer(0.4).timeout
	await shot("13_nat_regn")
	var water_before: int = game.water
	await choose("Put the pot")
	assert(game.water >= water_before)
	s.continue_night()
	await wake_up()
	assert(game.day == 3)

	# Night: knock, look through the peephole in the dark
	s.remove_passenger()
	s.visitor = {}
	s.tonight = "banken"
	s.noise = 0
	s.last_stop = -99
	for attempt in 50:
		if not (game.animation_busy or game.turning or game.event_active): break
		await create_timer(0.1).timeout
	game.next_day()
	await create_timer(0.3).timeout
	await shot("14_nat_banken")
	await choose("Look outside")
	assert(game.detail_mode == "peephole")
	await create_timer(2.4).timeout
	await shot("15_kighul_nat")
	s.refuse()
	assert(s.card.visible)
	await shot("16_afvist")

	game.audio.stop()
	game.queue_free()
	await process_frame
	await process_frame
	print("V17_OK")
	quit()
