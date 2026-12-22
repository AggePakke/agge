extends SceneTree
# v89: a drive with the animals along the road; one that crosses in front of
# you (survival.road_animal). Pictures in STILL_HERE_REVIEW_DIR, or --write-movie.
var g
var dir := OS.get_environment("STILL_HERE_REVIEW_DIR")
func _initialize() -> void: call_deferred("run")
func shot(name: String) -> void:
	if dir == "": return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(dir.path_join(name+".png"))
func run() -> void:
	g = load("res://main.tscn").instantiate()
	root.add_child(g)
	await create_timer(1.0).timeout
	g.survival.no_cues = true
	g.day = 6
	g.message.text = ""
	if not g.looking_forward: g.turn_seat()
	await create_timer(1.0).timeout
	g.animation_busy = true
	g.v4.driving = true
	g.v4.highway.start(g,16.0,true)
	print("AT ",Engine.get_frames_drawn()," drive")
	for i in 32:
		await create_timer(0.5).timeout
		await shot("road_%02d" % i)
	g.v4.driving = false
	g.v4.highway.stop()
	g.animation_busy = false
	print("ROAD ok")
	for kind in ["moose","fox"]:
		print("AT ",Engine.get_frames_drawn()," ",kind," ",g.survival.road_animal(kind,13.0))
		for i in 8:
			await create_timer(0.5).timeout
			await shot("sight_%s_%d" % [kind,i])
		g.survival.clear_sight()
	print("ROAD_OK")
	quit()
