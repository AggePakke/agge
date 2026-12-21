extends SceneTree
# v69r: the feel of the place without words. Hunger drains the colour, hurt
# closes the edges, cold turns it blue; rain runs on the glass; every new
# place sound can be made; no birds after a bad night.
var out := ""
func _initialize() -> void:
	out = OS.get_environment("STILL_HERE_REVIEW_DIR")
	if out.is_empty(): out = "/tmp/v69r"
	DirAccess.make_dir_recursive_absolute(out)
	create_timer(90.0).timeout.connect(func(): quit(1))
	call_deferred("run")

func shot(name: String, wait := 0.5) -> void:
	await create_timer(wait).timeout
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join(name))

func run() -> void:
	var g = load("res://main.tscn").instantiate()
	root.add_child(g)
	await create_timer(0.8).timeout
	var s = g.survival
	var a = g.ambience
	assert(a != null)
	await shot("r00_normal.png")
	s.satiety = 5
	s.hydration = 8
	g.health = 22
	s.warmth = 15
	await shot("r01_body.png",4.0)
	assert(a.drain > 0.5)
	assert(a.edge > 0.3)
	s.satiety = 70; s.hydration = 75; g.health = 100; s.warmth = 75
	s.seasons.weather = "drizzle"
	g.looking_forward = true
	await shot("r02_rain_glass.png",3.0)
	print("rain ",a.rain_amount," away ",g.intro_active," weather ",s.seasons.weather," night ",g.night)
	assert(a.glass[0].visible)
	for k in ["frogs","creek","branch","loose_door","owl","car_far","loon","tick"]:
		assert(g.sound.get_sound(k) != null, k)
	s.night_history = ["ulv"]
	var lines := []
	a.morning(lines)
	assert("No birds this morning." in lines)
	assert(not a.birds_ok())
	print("V69R_OK")
	quit(0)
