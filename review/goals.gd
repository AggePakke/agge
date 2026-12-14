extends SceneTree
# Still Here v42 review: the ferry goal, logbook pages, the convoy and endings.
var game
var out := ""

func _initialize() -> void:
	out = OS.get_environment("STILL_HERE_REVIEW_DIR")
	if out.is_empty(): out = ProjectSettings.globalize_path("user://review-goals")
	DirAccess.make_dir_recursive_absolute(out)
	create_timer(60.0).timeout.connect(func(): quit(1))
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
	push_error("No choice " + prefix + " in " + str(s.live_choices.map(func(c): return c.label)))
	assert(false)

func fresh() -> void:
	if game != null: game.queue_free()
	await create_timer(0.2).timeout
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	await create_timer(0.6).timeout

func run() -> void:
	await fresh()
	var s = game.survival
	var g = s.goals
	game.day = 3
	var line: String = g.radio_line()
	assert(g.ferry_heard and line.contains("Sioux Narrows"))
	game.message.text = "Radio: " + line
	await shot("g01_radio_faerge")
	# Three pages, then arrive.
	for id in ["box","story","search"]: g.find_page(id)
	for k in 4: g.find_part()
	assert(g.parts.size() == 4)
	assert(g.pages.size() == 3)
	g.drives = g.goal_drives()-1
	game.food = 2
	game.water = 3
	assert(g.on_drive())
	await create_timer(0.3).timeout
	await shot("g02_ankomst")
	# Too little to pay: the boarding choice is disabled; turn around.
	await choose("Not yet")
	assert(g.drives == g.goal_drives()-1)
	s.continue_night()
	game.food = 6
	game.water = 10
	s.bottles_full = 4
	assert(g.on_drive())
	await create_timer(0.2).timeout
	await choose("Pay and board")
	assert(s.game_over)
	await create_timer(3.0).timeout
	await shot("g03_slutning_faerge")
	# The true ending.
	await fresh()
	s = game.survival
	g = s.goals
	for id in ["box","story","search"]: g.find_page(id)
	for k in 4: g.find_part()
	assert(g.parts.size() == 4)
	g.drives = g.goal_drives()-1
	g.on_drive()
	await create_timer(0.2).timeout
	await choose("Follow the ranger")
	await create_timer(3.0).timeout
	await shot("g04_slutning_oe")
	# The convoy.
	await fresh()
	s = game.survival
	g = s.goals
	game.day = 15
	g.convoy_card()
	await create_timer(0.3).timeout
	await shot("g05_konvoj")
	print("GOALS_OK endings=", preload("res://save_game.gd").records().endings)
	quit(0)
