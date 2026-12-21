extends SceneTree
# v69 (Agge): passengers with a trade do the work for you, once a day.
var out := ""
func _initialize() -> void:
	out = OS.get_environment("STILL_HERE_REVIEW_DIR")
	if out.is_empty(): out = "/tmp/v69p"
	DirAccess.make_dir_recursive_absolute(out)
	create_timer(90.0).timeout.connect(func(): quit(1))
	call_deferred("run")

func find(s, prefix: String) -> Dictionary:
	for c in s.live_choices:
		if str(c.label).begins_with(prefix): return c
	return {}

func board(s, id: String) -> void:
	for i in s.ROSTER.size():
		if s.ROSTER[i].id == id:
			var p: Dictionary = s.person(i)
			p.bitten = false
			p.liar = false
			p.trust = 60
			p.infection = 0
			s.passenger = p
			s.set_seat()
			return

func run() -> void:
	var g = load("res://main.tscn").instantiate()
	root.add_child(g)
	await create_timer(0.6).timeout
	var s = g.survival
	s.no_cues = true
	# Tess fixes the engine; no daylight spent, and only once a day.
	board(s,"sofie")
	s.jobs.wear = 60
	g.energy = 3
	s.jobs.repair_card()
	var c := find(s,"Get Tess")
	assert(not c.is_empty(), "Tess offers")
	await create_timer(0.2).timeout
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join("p01_tess.png"))
	await s.pick(c)
	assert(g.energy == 3 and s.jobs.wear < 60, "free repair")
	s.hide_card()
	s.jobs.repair_card()
	assert(find(s,"Get Tess").is_empty(), "once a day")
	s.hide_card()
	# A liar can't.
	g.day += 1
	s.passenger.liar = true
	assert(s.helper("mechanic") == "")
	s.passenger.liar = false
	# Low trust: no.
	s.passenger.trust = 20
	assert(s.helper("mechanic") == "")
	# Gus builds an upgrade for no daylight.
	board(s,"ejnar")
	s.give("scrap",12)
	s.give("tape",3)
	g.energy = 2
	s.up.menu()
	var gus := find(s,"Get Gus to build")
	assert(not gus.is_empty(), "Gus offers")
	await s.pick(gus)
	assert(g.energy == 2 and s.upgrades.size() == 1, "free upgrade")
	s.hide_card()
	# Asha checks a wound at the door without a bandage.
	g.day += 1
	board(s,"asha")
	g.bandages = 0
	var v: Dictionary = s.person(1)
	v.wound = "arm"
	v.wound_style = "blood"
	v.looked = true
	s.visitor = v
	g.event_active = false
	s.morning_active = false
	g.open_peephole()
	await create_timer(0.3).timeout
	if g.choices.get_child_count() == 0: s.door_buttons()
	var ok := false
	for b in g.choices.get_children():
		if b is Button and b.text.begins_with("Ask Asha to check") and not b.disabled: ok = true
	assert(ok, "Asha checks the wound")
	s.people.check_wound()
	assert(v.wound_checked and g.bandages == 0)
	g.close_detail(true)
	print("V69P_OK")
	quit(0)
