extends SceneTree
# v0.90 film: whole nights played the way somebody would play them.
# SCENE = first, count, curtain, inside, glass, far, now
var g
func _initialize() -> void: call_deferred("run")
func w(s: float) -> void: await create_timer(s).timeout
func until(f: Callable, longest: float) -> void:
	for i in int(longest*10.0):
		if f.call(): return
		await w(0.1)
func heard(kind: String, n := 1) -> bool:
	return g.sound.log_heard.filter(func(e): return e[1] == kind).size() >= n
func run() -> void:
	seed(int(OS.get_environment("SEED")) if OS.has_environment("SEED") else 5)
	g = load("res://main.tscn").instantiate()
	root.add_child(g)
	await w(0.8)
	var s = g.survival
	var v = g.vigil
	if g.looking_forward: g.turn_seat()
	await w(0.8)
	var scene := OS.get_environment("SCENE")
	for i in 60:
		var p: Dictionary = s.person(i)
		if str(p.get("id","")) == "mortimer":
			p.trust = 50; p["infection"] = 0; p["aboard"] = 4
			s.passenger = p
			break
	s.set_seat()
	g.day = 8
	g.update_status()
	g.night_resolved = 0
	s.no_cues = false
	s.last_stop = -1
	s.matches = 3
	g.message.text = ""
	v.rng.seed = 11
	g.haunt.rng.seed = 3
	v.tips_seen = true
	if OS.has_environment("FORCE"): g.scares().force = OS.get_environment("FORCE")
	s.tonight = "stille"
	if scene == "evening":
		s.evening.closed = 0
		await s.evening.ritual()
		await w(1.0)
	else:
		match scene:
			"first": g.haunt.forced_stage = 0
			"count": g.haunt.forced_stage = 1
			"curtain": g.haunt.forced_stage = 2
			"inside","shut": g.haunt.forced_stage = 3
			"good": g.haunt.forced_stage = 4
			_:
				s.tonight = "t_vigil"
				v.forced = {"far":{"lead":"handle","answer":"far"},"later":{"lead":"glass","answer":"later"},"now":{"lead":"walk","answer":"now"},"eye":{"lead":"lock","answer":"now"}}[scene]
		s.start_night()
		await until(func(): return v.active,15.0)
		match scene:
			"count":
				await until(func(): return heard("rap",4),30.0)
				await w(2.6)
				v.look("lens")
				await w(9.0)
				v.step_back()
			"curtain":
				await until(func(): return heard("rap",3),40.0)
				await w(1.8)
				v.look("curtain")
				await w(8.0)
				v.step_back()
			"inside":
				await until(func(): return heard("breath"),70.0)
				await w(2.4)
				v.strike()
			"shut":
				await until(func(): return heard("rap",5),40.0)
				await w(3.0)
				v.shut_eyes()
			"far","eye":
				await until(func(): return heard("handle") or heard("lock"),40.0)
				await w(3.0)
				v.look("lens")
				await w(6.0)
				await until(func(): return not v.turning,20.0)
				v.step_back()
			"later":
				await until(func(): return heard("rap",2),40.0)
				await w(2.4)
				v.look("rear")
				await w(4.0)
				v.step_back()
			"now":
				await until(func(): return heard("step",6),40.0)
				await w(2.0)
				v.look("curtain")
				await w(5.5)
				await until(func(): return not v.turning,20.0)
				v.step_back()
		await until(func(): return not v.active,70.0)
		await w(1.0)
	print("FILM_OK")
	quit()
