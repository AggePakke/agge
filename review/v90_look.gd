extends SceneTree
# v0.90 pictures: the marks on the door, closing up for the night, the test menu.
var g
func _initialize() -> void: call_deferred("run")
func shot(n: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s.png" % [OS.get_environment("OUT"),n])
func run() -> void:
	g = load("res://main.tscn").instantiate()
	root.add_child(g)
	await create_timer(0.6).timeout
	var s = g.survival
	if g.looking_forward: g.turn_seat()
	await create_timer(0.8).timeout
	s.passenger = s.person(3)
	s.set_seat()
	g.day = 9
	g.update_status()
	g.haunt.marks = 5; g.haunt.inside = true; g.haunt.ended = ""; g.haunt.show_marks()
	await shot("marks_seat")
	g.look_view("door",Vector3(0.3,1.6,1.0),Vector3(1.9,1.45,1.1),50)
	await create_timer(0.6).timeout
	await shot("marks_near")
	g.close_detail()
	await create_timer(0.5).timeout
	g.door_menu()
	await shot("door_menu")
	g.clear_choices()
	g.pause_menu.open()
	g.pause_menu.show_page("nights")
	for i in 3: await process_frame
	await shot("menu")
	g.pause_menu.show_page("credits")
	for i in 3: await process_frame
	await shot("credits")
	g.pause_menu.show_page("settings")
	for i in 3: await process_frame
	await shot("settings")
	g.pause_menu.close()
	g.energy = 0
	s.evening.ritual()
	for i in 6:
		await create_timer(0.75).timeout
		await shot("ritual%d" % i)
	print("LOOK_OK")
	quit()
