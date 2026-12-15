extends SceneTree
# v69 (D): lore pieces and Cal's fish camp.
func _initialize() -> void:
	create_timer(60.0).timeout.connect(func(): quit(1))
	call_deferred("run")

func run() -> void:
	var g = load("res://main.tscn").instantiate()
	root.add_child(g)
	await create_timer(0.6).timeout
	var s = g.survival
	var st = s.story
	for fate in ["alive","turned","gone"]:
		st.fate = fate
		st.step = 5
		g.day = 50
		st.next_day = 0
		s.jobs.pending_note = ""
		st.on_drive()
		assert(st.step == 6, "camp beat ran")
		assert("fish camp" in s.jobs.pending_note)
		assert(st.ending_line("island") != "" and st.ending_line("ferry") != "")
		print(fate,": ",s.jobs.pending_note.left(90))
	# Lore: a note lands in the next diary page.
	var line: String = s.find_lore("On the kitchen table, a letter")
	assert(line.contains("\""))
	s.night_event = "stille"
	s.night_snap = s.snapshot()
	s.write_diary()
	assert("I keep thinking about it" in str(s.diary.back().text) and s.lore_notes.is_empty())
	# The radio can carry a voice piece, never a note-only one.
	var lr := RandomNumberGenerator.new()
	for i in 30:
		var f: Array = preload("res://lore.gd").next_fragment(lr,"voice")
		assert(f.size() < 3 or f[2] == "voice")
	print("V69D_OK")
	quit(0)
