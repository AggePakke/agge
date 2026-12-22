extends SceneTree
# v89 check: every passenger with a model at the door, wounds and all.
# PART=n/3 splits the list. Also the figure at the edge of the lens.
var g
var dir := OS.get_environment("STILL_HERE_REVIEW_DIR")
var bad := 0
func _initialize() -> void: call_deferred("run")
func shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(dir.path_join(name+".png"))
func run() -> void:
	g = load("res://main.tscn").instantiate()
	root.add_child(g)
	await create_timer(1.0).timeout
	g.survival.no_cues = true
	g.day = 5
	var part := OS.get_environment("PART").split("/",false)
	var n := 0
	var wounds := ["arm","shoulder","neck","head","face",""]
	var poses := ["stand","cross","sad"]
	for i in g.survival.ROSTER.size():
		var p: Dictionary = g.survival.ROSTER[i]
		if not g.survival.has_picture(i): continue
		n += 1
		if part.size() == 2 and n % int(part[1]) != int(part[0]) - 1: continue
		if preload("res://person.gd").key_of(p) == "":
			print("DOOR painted ",p.id)
			continue
		var v: Dictionary = g.survival.person(i)
		v.wound = wounds[n % 6]
		v.wound_style = "bandage" if n % 2 else "blood"
		v.pose = poses[n % 3]
		g.survival.visitor = v
		g.night = n % 4 == 0
		g.open_peephole()
		await create_timer(0.5).timeout
		g.guest.who.watch(g.guest.lens_at(),0.1)
		g.guest.next = 9.0
		await create_timer(0.7).timeout
		if g.guest.mode != "guest": bad += 1
		await shot("%s_%s_%s" % [p.id,v.pose,v.wound])
		g.close_detail(true)
		await create_timer(0.15).timeout
		if g.guest.live != null: bad += 1
	g.survival.visitor = {}
	g.night = false
	if part.is_empty() or part[0] == "1":
		g.open_peephole()
		await create_timer(0.3).timeout
		g.guest.edge()
		await create_timer(1.2).timeout
		await shot("edge_a")
		g.guest.next = 0.0
		await create_timer(1.2).timeout
		await shot("edge_b")
	print("DOOR_OK" if bad == 0 else "DOOR_FAIL %d" % bad)
	quit(0 if bad == 0 else 1)
