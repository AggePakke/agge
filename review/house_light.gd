extends SceneTree
# Still Here v40 review: the house lighting at night, room by room.
var game
var house
var out := ""

func _initialize() -> void:
	out = OS.get_environment("STILL_HERE_REVIEW_DIR")
	if out.is_empty(): out = ProjectSettings.globalize_path("user://review-light")
	DirAccess.make_dir_recursive_absolute(out)
	create_timer(60.0).timeout.connect(func(): quit(1))
	call_deferred("run")

func shot(label: String) -> void:
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join(label + ".png"))

func view(label: String, at: Vector3, look: Vector3, pitch := -6.0) -> void:
	house.body.position = at
	var d := look-at
	house.look_yaw = rad_to_deg(atan2(-d.x,-d.z))
	house.look_pitch = pitch
	await create_timer(0.4).timeout
	await shot(label)

func run() -> void:
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	await create_timer(0.5).timeout
	game.start_intro(true)
	house = game.house
	house.immortal = true
	await create_timer(0.4).timeout
	await view("l01_gang_mod_stue",Vector3(6.0,0.02,2.2),Vector3(2.0,0,2.2))
	await view("l02_stue_tv",Vector3(1.4,0.02,1.4),Vector3(4.0,0,3.6))
	await view("l03_sovevaerelse",Vector3(3.6,0.02,5.8),Vector3(0.5,0,7.5))
	await view("l04_koekken",Vector3(8.2,0.02,1.0),Vector3(11,0,4))
	await view("l05_gang_bad",Vector3(6.0,0.02,3.8),Vector3(6.0,0,8.0))
	print("LIGHT_OK")
	quit(0)
