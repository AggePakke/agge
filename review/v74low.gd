extends SceneTree
# v74: the camper with and without "Low detail", for comparison.
var g
func shot(n):
	await RenderingServer.frame_post_draw
	var dir := OS.get_environment("STILL_HERE_REVIEW_DIR")
	if dir != "":
		DirAccess.make_dir_recursive_absolute(dir)
		root.get_texture().get_image().save_png(dir.path_join(n+".png"))
func _initialize(): call_deferred("run")
func run():
	g = load("res://main.tscn").instantiate(); root.add_child(g)
	await create_timer(1.5).timeout
	await shot("detail_normal")
	g.pause_menu.low_detail = true
	g.access.apply()
	await create_timer(3.0).timeout
	await shot("detail_low")
	g.pause_menu.low_detail = false
	g.access.apply()
	await create_timer(3.0).timeout
	print("LOW shadows back: ",g.sun.shadow_enabled," ",g.lamp.shadow_enabled)
	quit(0)
