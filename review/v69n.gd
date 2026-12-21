extends SceneTree
# v69: every night has something to see. Plays the visual of each night.
var out := ""
func _initialize() -> void:
	out = OS.get_environment("STILL_HERE_REVIEW_DIR")
	if out.is_empty(): out = "/tmp/v69n"
	DirAccess.make_dir_recursive_absolute(out)
	create_timer(120.0).timeout.connect(func(): quit(1))
	call_deferred("run")

func run() -> void:
	var g = load("res://main.tscn").instantiate()
	root.add_child(g)
	await create_timer(0.6).timeout
	g.apply_intro({"Dog":true,"Cat":true,"Radio":true})
	g.survival.no_cues = true
	g.toggle_night()
	var p: Dictionary = g.survival.person(0)
	p.bitten = false
	p.trust = 50
	g.survival.passenger = p
	g.survival.set_seat()
	for ev in ["forvandling","mareridt","skaenderi","betro","koeleskab","p_hoard","p_fever","p_mother","f_cat","f_stranger","hund","p_arc"]:
		g.nightfx.play(ev)
		await create_timer(1.4).timeout
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(out.path_join("n_%s.png" % ev))
		await create_timer(2.5).timeout
		g.nightfx.clear()
	print("V69N_OK")
	quit(0)
