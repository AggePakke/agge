extends SceneTree
# A clip of the new people: a knock, and one line from the bench, and for
# NIGHT=id the night they stand in the aisle.
# Run with --write-movie. ONLY=id,id picks who.
const SAYS := {"crystal":"low","pearl":"low","billy":"distrust","hank":"thanks","brock":"happy","mortimer":"hungry","lenny":"later",
	"raven":"need","tiny":"happy","joyce":"meal","casey":"want","dewey":"tired"}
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
			var said: String = preload("res://characters.gd").line(p,SAYS.get(id,"fine"),"")
			s.say(preload("res://characters.gd").fill(said,"clean oil") if "%s" in said else said)
			await create_timer(4.0).timeout
			g.close_detail(true)
			g.clear_choices()
	var who := OS.get_environment("NIGHT")
	if who != "":
		for i in s.ROSTER.size():
			if s.ROSTER[i].id != who: continue
			var p: Dictionary = s.person(i)
			p.merge({"bitten":false,"wound":"","liar":false,"trust":5,"infection":0,"aboard":4},true)
			s.passenger = p
		s.set_seat()
		g.clear_choices()
		g.message.text = ""
		g.day = 12
		s.last_stop = -1
		s.noise = 0
		s.horde.active = false
		s.tonight = "fred"
		s.no_cues = false
		for k in 60:
			g.director.reset(); g.director.rng.seed = k
			if g.odd.stands_tonight("fred"):
				g.director.reset(); g.director.rng.seed = k
				break
		s.start_night()
		await create_timer(12.0).timeout
	quit()
