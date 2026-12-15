extends SceneTree
# Still Here v46 review: the journal.
var out := ""

func _initialize() -> void:
	out = OS.get_environment("STILL_HERE_REVIEW_DIR")
	if out.is_empty(): out = ProjectSettings.globalize_path("user://review-journal")
	DirAccess.make_dir_recursive_absolute(out)
	create_timer(30.0).timeout.connect(func(): quit(1))
	call_deferred("run")

func run() -> void:
	var sg = preload("res://save_game.gd")
	for id in ["regn","ulv","m_woman","vandrere","stille","m_stag1","hjort"]: sg.note_event(id)
	sg.record_run(19,"ferry")
	var lr := RandomNumberGenerator.new()
	for i in 5: preload("res://lore.gd").next_fragment(lr)
	var game = load("res://main.tscn").instantiate()
	root.add_child(game)
	await create_timer(0.6).timeout
	game.day = 7
	game.survival.goals.ferry_heard = true
	game.survival.goals.drives = 4
	game.survival.goals.pages = ["box"]
	preload("res://journal.gd").open_for(game)
	await create_timer(0.3).timeout
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join("d01_dagbog.png"))
	assert("events" in sg.records() and (sg.records().events as Array).size() >= 7)
	assert(preload("res://lore.gd").seen().size() >= 5)
	# A raid note lands in the diary page the next morning.
	var line: String = game.survival.find_lore("On the kitchen table, a letter")
	assert(line.begins_with("On the kitchen table") and game.survival.lore_notes.size() == 1)
	print("JOURNAL_OK")
	quit(0)
