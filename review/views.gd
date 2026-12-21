extends SceneTree
# Captures every look-closer view of the cabin. Set STILL_HERE_REVIEW_DIR.
var g
func shot(name: String) -> void:
	await create_timer(0.7).timeout
	await RenderingServer.frame_post_draw
	g.get_viewport().get_texture().get_image().save_png(OS.get_environment("STILL_HERE_REVIEW_DIR") + "/" + name + ".png")
func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(OS.get_environment("STILL_HERE_REVIEW_DIR"))
	g = load("res://main.tscn").instantiate()
	root.add_child(g)
	await create_timer(0.8).timeout
	var s = g.survival
	s.passenger = s.new_visitor()
	s.passenger.trust = 60
	s.set_seat()
	await shot("v00_cabin")
	g.head_key = 1.0
	await shot("v01_head_left")
	g.head_key = -1.0
	await shot("v02_head_right")
	g.head_key = 0.0
	await create_timer(0.8).timeout
	for pair in [["v03_rear_shelves",KEY_1],["v04_kitchen",KEY_2],["v05_left_shelf",KEY_4],["v06_right_shelf",KEY_5],["v07_passenger",KEY_6],["v08_rear_window",KEY_7],["v09_roof_hatch",KEY_8]]:
		g.open_view_key(pair[1])
		await shot(pair[0])
		g.close_detail()
		await create_timer(0.5).timeout
	g.turn_seat()
	await shot("v10_windshield")
	print("VIEWS_OK")
	quit()
