extends SceneTree
# v74a: the director. Over 60 simulated days every beat keeps its pause and
# its limit, a big fright is followed by quiet, and no day has two moments.
var g
func _initialize():
	create_timer(120.0).timeout.connect(func(): print("V74A_TIMEOUT"); quit(1))
	call_deferred("run")
func run():
	g = load("res://main.tscn").instantiate(); root.add_child(g)
	await create_timer(1.0).timeout
	var d = g.director
	var bad := 0
	var per_kind := {}
	for trial in 5:
		d.reset()
		for day in range(1,61):
			g.day = day
			for night in [false,true]:
				g.night = night
				for id in d.BEATS.keys():
					for k in 3: d.ok(id,0.6)
		var days := {}
		for e in d.log:
			var id: String = e[1]
			per_kind[id] = int(per_kind.get(id,0)) + 1
			var kind: String = d.BEATS[id][0]
			days[e[0]] = days.get(e[0],[]) + [kind]
		for day in days:
			var ks: Array = days[day]
			if ks.count("psych") > 1 or ks.count("big") > 1 or (ks.has("big") and ks.has("psych") and ks.find("big") < ks.find("psych")):
				print("V74A day ",day," ",ks); bad += 1
		var lastd := {}
		for e in d.log:
			var id: String = e[1]
			if lastd.has(id) and e[0]-lastd[id] < int(d.BEATS[id][1]): print("V74A pause broken ",id); bad += 1
			lastd[id] = e[0]
		for id in d.BEATS:
			if int(d.count.get(id,0)) > int(d.BEATS[id][2]): print("V74A cap broken ",id); bad += 1
		if trial == 0: print("V74A sample ",d.log.slice(0,24))
	print("V74A per 5 runs: ",per_kind)
	# The old entry points still work through it.
	g.day = 30; g.night = true; d.reset()
	var n := 0
	for i in 50: if g.sound.scare_ready(1.0): n += 1
	if n != 1: print("V74A scare_ready gave ",n); bad += 1
	print("V74A tension now ",snappedf(d.tension(),0.01))
	print("V74A_OK" if bad == 0 else "V74A_FAIL")
	quit(0)
