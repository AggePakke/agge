extends SceneTree
# A clip of the new people: a knock, who they are, and one line from the bench.
# Run with --write-movie. ONLY=id,id picks who.
var g
func _initialize() -> void:
	call_deferred("run")
func run() -> void:
	g = load("res://main.tscn").instantiate()
	root.add_child(g)
	await create_timer(0.6).timeout
	var s = g.survival
	s.no_cues = true
	if g.looking_forward: g.turn_seat()
	await create_timer(0.8).timeout
	var only := OS.get_environment("ONLY").split(",",false)
	for id in only:
		for i in s.ROSTER.size():
			if s.ROSTER[i].id != id: continue
			var p: Dictionary = s.person(i)
			p.merge({"bitten":false,"wound":"","liar":false,"ride":"follow","trust":65,"infection":0,"aboard":2},true)
			s.passenger = {}
			s.set_seat()
			s.visitor = p
			g.open_peephole()
			await create_timer(3.4).timeout
			s.passenger = p.duplicate()
			s.visitor = {}
			s.set_seat()
			g.close_detail(true)
			g.clear_choices()
			g.open_passenger_view()
			await create_timer(0.7).timeout
			g.clear_choices()
			s.talks_today = 0
			s.say(preload("res://characters.gd").line(p,"happy" if id in ["dewey","tiny","raven","hank"] else "fine",""))
			await create_timer(2.9).timeout
			g.close_detail(true)
			g.clear_choices()
	quit()
