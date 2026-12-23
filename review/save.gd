extends SceneTree
# Still Here v41 review: save each morning, load into a fresh camper, title screen.
var out := ""

func _initialize() -> void:
	out = OS.get_environment("STILL_HERE_REVIEW_DIR")
	if out.is_empty(): out = ProjectSettings.globalize_path("user://review-save")
	DirAccess.make_dir_recursive_absolute(out)
	create_timer(60.0).timeout.connect(func(): quit(1))
	call_deferred("run")

func shot(label: String) -> void:
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join(label + ".png"))

func run() -> void:
	var sg = preload("res://save_game.gd")
	sg.delete()
	var game = load("res://main.tscn").instantiate()
	game.set_meta("save_in_tests",true)
	root.add_child(game)
	await create_timer(0.6).timeout
	game.day = 5
	game.food = 2
	game.water = 11
	game.survival.mood = 33
	game.survival.jobs.fuel = 44
	game.survival.monsters.stag_stage = 2
	game.survival.passenger = {}
	# v69 night: the new systems survive a save.
	game.survival.past = "hunter"
	game.survival.mutation = "many"
	game.survival.mode = "weekly"
	game.survival.goals.final_step = 2
	game.survival.ev.side.map_lead = true
	game.survival.ev.side.owed_day = 9
	game.survival.keep.letters = 3
	game.survival.rival.signed = true
	# v0.96: what the people on board are owed and have done.
	game.survival.talents.braced_until = 8
	game.survival.talents.offers = {"tape":[2,1]}
	game.survival.story.tells.assign(["breath"])
	var hidden_label := ""
	for a in game.interactables:
		if a.visible and a.get_meta("label","") == "Radio":
			a.visible = false
			hidden_label = "Radio"
	game.save_day = 0
	await create_timer(0.3).timeout
	assert(sg.exists())
	assert(int(sg.peek().day) == 5)
	game.queue_free()
	await create_timer(0.3).timeout
	var g2 = load("res://main.tscn").instantiate()
	root.add_child(g2)
	await create_timer(0.6).timeout
	assert(g2.load_run())
	assert(g2.day == 5 and g2.food == 2 and g2.water == 11)
	assert(g2.survival.mood == 33 and g2.survival.jobs.fuel == 44 and g2.survival.monsters.stag_stage == 2)
	for a in g2.interactables:
		if a.get_meta("label","") == hidden_label: assert(not a.visible)
	var s2 = g2.survival
	assert(s2.past == "hunter" and s2.mutation == "many" and s2.mode == "weekly")
	assert(s2.goals.final_step == 2 and s2.ev.side.map_lead and s2.ev.side.owed_day == 9 and s2.keep.letters == 3)
	assert(s2.talents.braced_until == 8 and s2.talents.offers.has("tape") and s2.story.tells == ["breath"])
	await shot("s02_fortsat_dag5")
	# Title screen over the camper.
	var ts = preload("res://title_screen.gd").new()
	ts.setup(g2)
	await create_timer(0.3).timeout
	await shot("s01_titel")
	print("SAVE_OK")
	sg.delete()
	quit(0)
