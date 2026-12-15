extends SceneTree
# v69 (E): roads, starts, achievements.
var out := ""
func _initialize() -> void:
	out = OS.get_environment("STILL_HERE_REVIEW_DIR")
	if out.is_empty(): out = "/tmp/v69e"
	DirAccess.make_dir_recursive_absolute(out)
	create_timer(90.0).timeout.connect(func(): quit(1))
	call_deferred("run")

func shot(name: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join(name))

func run() -> void:
	var runs = preload("res://runs.gd")
	var g = load("res://main.tscn").instantiate()
	root.add_child(g)
	await create_timer(0.6).timeout
	var s = g.survival
	# Every new road is its own world; today's road is the same one twice.
	var fates := {}
	var winters := {}
	for i in 12:
		s.begin_run("normal")
		fates[s.story.fate] = true
		winters[s.seasons.winter_day] = true
	assert(fates.size() >= 2 and winters.size() >= 3, "normal runs differ")
	s.begin_run("daily")
	var a := [s.story.fate,s.seasons.winter_day,s.run_salt,s.start_kind]
	s.begin_run("daily")
	assert(a == [s.story.fate,s.seasons.winter_day,s.run_salt,s.start_kind], "daily is the same")
	# Starts do what they say.
	s.start_kind = "cut"
	var hp: int = g.health
	assert(s.apply_start().contains("cut my arm") and s.wound > 0 and g.health < hp)
	s.start_kind = "dry"
	g.water = 20
	s.apply_start()
	assert(g.water <= 4)
	s.begin_run("hard")
	assert(s.hard())
	# Achievements: once, ever.
	var cfg := ConfigFile.new()
	cfg.load(runs.RECORDS)
	cfg.set_value("ach","got",[])
	cfg.save(runs.RECORDS)
	g.day = 8
	s.day_achievements()
	assert("first_night" in runs.unlocked() and "week" in runs.unlocked() and not "month" in runs.unlocked())
	assert(not runs.unlock("week"))
	await create_timer(0.5).timeout
	await shot("e01_toast.png")
	# The title: which road, and the achievements page.
	var ts = preload("res://title_screen.gd").new()
	ts.setup(g)
	await create_timer(0.3).timeout
	ts.pick_road()
	await create_timer(0.3).timeout
	await shot("e02_roads.png")
	ts.show_achievements()
	await create_timer(0.3).timeout
	await shot("e03_achievements.png")
	print("V69E_OK")
	quit(0)
