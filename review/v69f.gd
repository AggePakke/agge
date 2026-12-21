extends SceneTree
# v69 (F): what visitors need, and what becomes of the ones you turn away.
var out := ""
func _initialize() -> void:
	out = OS.get_environment("STILL_HERE_REVIEW_DIR")
	if out.is_empty(): out = "/tmp/v69f"
	DirAccess.make_dir_recursive_absolute(out)
	create_timer(90.0).timeout.connect(func(): quit(1))
	call_deferred("run")

func shot(name: String) -> void:
	await create_timer(0.5).timeout
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join(name))

func run() -> void:
	var g = load("res://main.tscn").instantiate()
	root.add_child(g)
	await create_timer(0.6).timeout
	var s = g.survival
	var v: Dictionary = s.person(1)
	v.bitten = false
	s.visitor = v
	g.open_peephole()
	await create_timer(0.4).timeout
	s.ask_who()
	s.ask_need()
	var has := false
	for b in g.choices.get_children():
		if b is Button and b.text == "What do you need?": has = b.disabled
	assert(has, "need asked once")
	await shot("f01_need.png")
	# Every weakness has its own words; a liar borrows someone else's.
	for p in s.ROSTER:
		assert(s.people.NEED_LINES.has(str(p.weak)), "need for " + str(p.weak))
	var liar: Dictionary = s.person(1)
	liar.liar = true
	for i in 10:
		var l: String = s.people.need_line(liar)
		assert(not l in s.people.NEED_LINES[str(liar.weak)])
	# Turned away: later, by the road.
	s.refuse()
	s.rival.state = ""   # a rival is seen another way
	assert(s.people.turned.size() == 1)
	var name: String = s.people.turned[0].name
	g.day += 3
	var line := ""
	for i in 40:
		line = s.people.on_drive()
		if line != "": break
	assert(line.contains(name), "seen again: " + line)
	assert(s.people.on_drive() == "", "only once")
	print("SEEN ",line)
	print("V69F_OK")
	quit(0)
