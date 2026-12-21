extends SceneTree
# v69u: every upgrade is visible from the seat; the title's roads.
var out := ""
func _initialize() -> void:
	out = OS.get_environment("STILL_HERE_REVIEW_DIR")
	if out.is_empty(): out = "/tmp/v69u"
	DirAccess.make_dir_recursive_absolute(out)
	create_timer(90.0).timeout.connect(func(): quit(1))
	call_deferred("run")

func shot(name: String) -> void:
	await create_timer(0.5).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join(name))

func run() -> void:
	var g = load("res://main.tscn").instantiate()
	root.add_child(g)
	await create_timer(0.8).timeout
	var s = g.survival
	for id in ["door","bars","rain","rack","engine","insulation","solar"]:
		s.upgrades[id] = true
	g.sync_upgrades()
	for id in ["insulation","rack","solar"]: assert(g.upgrade_nodes.has(id))
	g.peek_frame(g.nightfx.FOCUS["curtains"])
	await shot("u01_insulation.png")
	g.peek_frame([Vector3(0.1,1.72,2.72),Vector3(0.0,2.0,5.4),62.0])
	await shot("u02_rack.png")
	g.peek_frame(g.nightfx.FOCUS["hatch"])
	await shot("u03_solar.png")
	g.end_peek()
	var ts = preload("res://title_screen.gd").new()
	ts.setup(g)
	await create_timer(0.4).timeout
	ts.pick_road()
	await shot("u04_title_roads.png")
	print("V69U_OK")
	quit(0)
