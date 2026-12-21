extends SceneTree
# v69x: the last days at the fish camp, and the new music cues.
func _initialize() -> void:
	create_timer(90.0).timeout.connect(func(): quit(1))
	call_deferred("run")

func run() -> void:
	var g = load("res://main.tscn").instantiate()
	root.add_child(g)
	await create_timer(0.8).timeout
	var s = g.survival
	var go = s.goals
	s.no_cues = true
	for c in ["cal","company","winter"]: assert(g.music.motif(c) != null)
	go.start_final()
	assert(go.final_step == 1)
	assert(go.final_night() == "lys")
	assert(s.pick_tonight() == "lys")
	s.hide_card()
	g.energy = 4
	assert(go.final_morning())
	s.live_choices[0].win.call()
	assert(go.final_step == 2 and g.energy == 2)
	s.hide_card()
	assert(go.final_morning())
	s.live_choices[1].win.call()
	assert(go.final_step == 3 and go.final_leak)
	s.hide_card()
	s.jobs.fuel = 50
	assert(go.final_morning())
	s.live_choices[0].win.call()
	assert(go.final_step == 4 and s.jobs.fuel == 38)
	assert(go.final_night() == "")
	s.hide_card()
	assert(go.final_morning())
	assert(s.live_choices[0].label == "Cast off" if "label" in s.live_choices[0] else true)
	s.live_choices[0].win.call()
	assert(s.game_over)
	print("V69X_OK")
	quit(0)
