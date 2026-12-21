extends SceneTree
# v74i: the end screen shows how it ended: the turns that led here, in order.
var g
var dir := ""
func shot(n):
	await RenderingServer.frame_post_draw
	if dir != "": root.get_texture().get_image().save_png(dir.path_join(n+".png"))
func _initialize():
	create_timer(60.0).timeout.connect(func(): print("V74I_TIMEOUT"); quit(1))
	call_deferred("run")
func run():
	dir = OS.get_environment("STILL_HERE_REVIEW_DIR")
	if dir != "": DirAccess.make_dir_recursive_absolute(dir)
	g = load("res://main.tscn").instantiate(); root.add_child(g)
	await create_timer(1.0).timeout
	var s = g.survival
	var ok := true
	g.day = 13
	s.visitor = s.person(1); s.visitor.clue = false
	s.invite()
	g.day = 15
	s.note_turn(15,"you stayed too long in one place")
	g.day = 19
	s.remove_passenger()
	g.day = 24
	s.wood = 0
	s.seasons.winter = false; s.seasons.winter_day = 24
	s.seasons.morning([])
	g.day = 27
	s.note_turn(27,"the fridge ran empty")
	g.day = 31
	var tl: Array = s.timeline()
	print("V74I timeline: ",tl)
	if tl.size() < 3 or tl.size() > 5: ok = false
	s.satiety = 10
	s.end_run("You died of the cold in your sleep.")
	await create_timer(3.5).timeout
	await shot("how_it_ended")
	print("V74I_OK" if ok else "V74I_FAIL")
	quit(0 if ok else 1)
