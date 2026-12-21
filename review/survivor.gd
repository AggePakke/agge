extends SceneTree
# Still Here v47 review: you start alone; expeditions last a random time.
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
	# v47: nobody hides in the garage any more. You start alone.
	assert(house.survivor == null)
	house.zombie.visible = false
	house.finish(true)
	await create_timer(4.5).timeout
	var s = game.survival
	assert(s.passenger.is_empty() and s.visitor.is_empty())
	await shot("p02_alene_fra_start")
	s.passenger = s.person(0)
	s.set_seat()
	# Expedition: two days to the town.
	s.passenger.trust = 60
	game.food = 6
	game.water = 8
	s.bottles_full = 2
	s.bottles_empty = 2
	game.update_status()
	s.expedition_card()
	await create_timer(0.3).timeout
	await shot("p03_ekspedition")
	await choose("Food")
	await create_timer(0.1).timeout
	await choose("Send them")
	assert(s.away() and not game.companion.visible and s.bottles_full == 0)
	s.continue_night()
	var lines := []
	s.passenger.trust = 100
	for i in 5: s.overnight_passenger(lines)
	print("REPORT ", " ".join(lines))
	assert(s.passenger.is_empty() or not s.away())
	await shot("p04_flasker_paa_bordet")
	print("SURVIVOR_OK")
	quit(0)
