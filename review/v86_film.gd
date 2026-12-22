extends SceneTree
# v86: a clip of the new nights. Run with --write-movie.
# WHO=id WAY=closer|back|empty: lying down and what you wake to.
# SIGHTS=window,crosses,lens: the things you only see. LIT=1 lantern on.
var g
func _initialize() -> void:
	call_deferred("run")
func run() -> void:
	g = load("res://main.tscn").instantiate()
	root.add_child(g)
	await create_timer(0.5).timeout
	var s = g.survival
	if g.looking_forward: g.turn_seat()
	await create_timer(0.8).timeout
	for i in s.ROSTER.size():
		if s.ROSTER[i].id != OS.get_environment("WHO"): continue
		var p: Dictionary = s.person(i)
		p.merge({"bitten":false,"wound":"","liar":false,"trust":5,"infection":0,"aboard":4},true)
		s.passenger = p
	s.set_seat()
	g.message.text = ""
	g.day = 12
	s.last_stop = -1
	s.noise = 0
	s.horde.active = false
	s.tonight = "fred"
	g.stage.set_lantern(OS.get_environment("LIT") == "1")
	var way := OS.get_environment("WAY")
	if way != "":
		g.odd.way = (g.odd.WAYS.find(way)+g.odd.WAYS.size()-1) % g.odd.WAYS.size()
		for k in 60:
			g.director.reset(); g.director.rng.seed = k
			if g.odd.stands_tonight("fred"):
				g.director.reset(); g.director.rng.seed = k
				break
		s.start_night()
		await create_timer({"closer":17.5,"back":18.0,"empty":18.5}[way]).timeout
	else:
		g.director.big_day = 12
		s.start_night()
		await create_timer(6.0).timeout
		for what in OS.get_environment("SIGHTS").split(",",false):
			g.nightfx.quiet_sight(what,g.rng)
			await create_timer({"window":12.5,"crosses":7.5,"lens":10.5,"turned":10.0}[what]).timeout
	quit()
