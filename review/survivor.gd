extends SceneTree
# Still Here v44 review: the survivor in the garage, and expeditions.
var game
var house
var out := ""

func _initialize() -> void:
	out = OS.get_environment("STILL_HERE_REVIEW_DIR")
	if out.is_empty(): out = ProjectSettings.globalize_path("user://review-survivor")
	DirAccess.make_dir_recursive_absolute(out)
	create_timer(90.0).timeout.connect(func(): quit(1))
	call_deferred("run")

func shot(label: String) -> void:
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join(label + ".png"))

func choose(prefix: String) -> void:
	var s = game.survival
	for c in s.live_choices:
		if str(c.label).begins_with(prefix):
			await s.pick(c)
			return
	push_error("No choice " + prefix)
	assert(false)

func run() -> void:
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	await create_timer(0.5).timeout
	game.start_intro(true)
	house = game.house
	house.immortal = true
	await create_timer(0.3).timeout
	var sv: Area3D = house.survivor
	assert(sv != null)
	house.body.position = Vector3(14.6,0.02,3.4)
	var d: Vector3 = sv.position - house.body.position
	house.look_yaw = rad_to_deg(atan2(-d.x,-d.z))
	house.look_pitch = -8.0
	await create_timer(0.6).timeout
	await shot("p01_overlever_i_garagen")
	house.clock = 0.01
	await create_timer(0.3).timeout
	house.zombie.visible = false
	house.focus = sv
	house.interact()
	assert(house.survivor_state == "following")
	house.body.position = house.zone_center + Vector3(0,0.02,0)
	var end := Time.get_ticks_msec() + 8000
	while house.survivor_state == "following" and Time.get_ticks_msec() < end:
		await process_frame
	assert(house.survivor_state == "loaded")
	house.finish(true)
	await create_timer(4.5).timeout
	var s = game.survival
	assert(not s.passenger.is_empty())
	await shot("p02_passager_fra_start")
	# Expedition: two days to the town.
	s.passenger.trust = 60
	game.food = 6
	game.water = 8
	s.expedition_card()
	await create_timer(0.3).timeout
	await shot("p03_ekspedition")
	await choose("Two days")
	assert(s.away() and not game.companion.visible)
	s.continue_night()
	var lines := []
	s.overnight_passenger(lines)
	assert(s.away())
	s.passenger.trust = 100
	s.overnight_passenger(lines)
	print("REPORT ", " ".join(lines))
	assert(s.passenger.is_empty() or not s.away())
	print("SURVIVOR_OK")
	quit(0)
