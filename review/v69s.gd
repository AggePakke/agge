extends SceneTree
# v69: the new run state survives save and load, and an older save (without
# the new keys) still loads.
func _initialize() -> void:
	create_timer(60.0).timeout.connect(func(): quit(1))
	call_deferred("run")

func run() -> void:
	var sg = preload("res://save_game.gd")
	sg.delete()
	var g = load("res://main.tscn").instantiate()
	root.add_child(g)
	await create_timer(0.6).timeout
	var s = g.survival
	g.day = 9
	s.mode = "daily"
	s.start_kind = "frost"
	s.lore_notes = ["On the kitchen table, a letter: \"x\""]
	s.perk_day = 9
	s.story.step = 6
	s.people.turned = [{"name":"Walt","bitten":false,"day":7,"seen":false}]
	s.horde.dist = 4
	g.saver = sg.new(g)
	g.saver.save()
	# An older save: strip what v69 and Wick added.
	var data: Dictionary = sg.read_file()
	var old := data.duplicate(true)
	old.erase("hollow")
	old.erase("last_scare")
	for k in ["mode","start_kind","lore_notes","perk_day","toasts"]: old.survival.erase(k)
	old.people.erase("turned")
	g.queue_free()
	await create_timer(0.3).timeout
	var g2 = load("res://main.tscn").instantiate()
	root.add_child(g2)
	await create_timer(0.6).timeout
	assert(g2.load_run())
	var s2 = g2.survival
	assert(g2.day == 9 and s2.mode == "daily" and s2.start_kind == "frost" and s2.lore_notes.size() == 1)
	assert(s2.perk_day == 9 and s2.story.step == 6 and s2.people.turned.size() == 1 and s2.horde.dist == 4)
	g2.queue_free()
	await create_timer(0.3).timeout
	var f := FileAccess.open(sg.PATH,FileAccess.WRITE)
	f.store_string(var_to_str(old))
	f = null
	var g3 = load("res://main.tscn").instantiate()
	root.add_child(g3)
	await create_timer(0.6).timeout
	assert(g3.load_run(), "old save loads")
	assert(g3.day == 9 and g3.survival.mode == "normal" and g3.survival.people.turned.is_empty())
	# And the game goes on from it: a night and a morning.
	g3.next_day()
	await create_timer(3.0).timeout
	sg.delete()
	print("V69S_OK")
	quit(0)
