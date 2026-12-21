extends SceneTree
# v75b: the road block up close, both kinds, for the look.
var g
func shot(n):
	await RenderingServer.frame_post_draw
	var dir := OS.get_environment("STILL_HERE_REVIEW_DIR")
	DirAccess.make_dir_recursive_absolute(dir)
	root.get_texture().get_image().save_png(dir.path_join(n+".png"))
func _initialize(): call_deferred("run")
func run():
	g = load("res://main.tscn").instantiate(); root.add_child(g)
	await create_timer(1.0).timeout
	var s = g.survival
	g.day = 12; g.energy = 4; s.jobs.fuel = 100
	s.place.forks_enabled = false
	g.v4.drive_now()
	for k in 900:
		if s.card.visible: break
		await process_frame
	s.card.visible = false
	g.clear_choices()
	await create_timer(0.3).timeout
	await shot("block_" + OS.get_environment("STILL_HERE_BLOCK"))
	print("V75B shot")
	quit(0)
