extends SceneTree
# v0.90: can the night be guessed? Draws many runs of nights with the game's own
# rules and then plays a player who remembers everything: after half the runs
# they know, for every first sound, which answer has followed it most often.
var g
func _initialize() -> void: call_deferred("run")
func run() -> void:
	g = load("res://main.tscn").instantiate()
	root.add_child(g)
	await process_frame
	await process_frame
	var s = g.survival
	var v = g.vigil
	g.haunt.sim = true
	s.no_cues = true
	var runs := 200
	var seen := {}          # lead -> answer -> count
	var right := 0
	var tried := 0
	var twice := 0
	var nights := 0
	var vigils := 0
	var threads := []
	var finished := 0
	var ends := []
	var done := {}
	var after_bad := [0,0]
	var bad_rows := []
	for r in runs:
		s.begin_run("normal")
		g.director.reset()
		s.night_history.clear()
		s.last_events.clear()
		s.horde.active = false
		var last := ""
		var row := 0
		var longest := 0
		var was_bad := false
		var per_run := 0
		for d in range(1,41):
			g.day = d
			s.passenger = s.person(d%9) if d%11 < 8 else {}
			if not s.passenger.is_empty(): s.passenger.trust = 50
			s.passenger["aboard"] = 1; s.passenger["infection"] = 0; s.passenger["bitten"] = false
			if s.passenger.size() == 3: s.passenger = {}
			var event: String = s.pick_tonight()
			event = s.lie_awake(event)
			var sign := event
			if event == "t_count":
				g.haunt.heat += [-1,0,0,1,2][randi()%5]
				sign += str(g.haunt.stage)
				g.haunt.after(g.haunt.stage)
				per_run += 1
			elif event == "t_vigil":
				vigils += 1
				per_run += 1
				var pool: Array = v.LEADS.keys().filter(func(l): return l != v.last_lead)
				var lead: String = pool[v.rng.randi()%pool.size()]
				v.last_lead = lead
				var a: String = v.draw_answer()
				if a == "now" and not g.director.allowed("jump"): a = "far"
				if a == "now": g.director.note("jump")
				sign += lead+a
				if r >= runs/2 and seen.has(lead):
					var best := ""
					for k in seen[lead]:
						if best == "" or seen[lead][k] > seen[lead][best]: best = k
					tried += 1
					if best == a: right += 1
				else:
					if not seen.has(lead): seen[lead] = {}
					seen[lead][a] = int(seen[lead].get(a,0))+1
			nights += 1
			if sign == last: twice += 1
			last = sign
			var bad: bool = event in s.HOSTILE_EVENTS or event.begins_with("m_")
			if g.haunt.stage > 4 and not r in done:
				done[r] = d
				ends.append(d)
			row = row+1 if bad else 0
			longest = maxi(longest,row)
			if was_bad:
				after_bad[1] += 1
				if not bad: after_bad[0] += 1
			was_bad = bad
			s.night_history.push_front(event)
			if s.night_history.size() > 8: s.night_history.resize(8)
			s.last_events.push_front(event)
			if s.last_events.size() > 2: s.last_events.resize(2)
		bad_rows.append(longest)
		threads.append(per_run)
		if g.haunt.stage > 4: finished += 1
	threads.sort()
	bad_rows.sort()
	print("GUESS right %d of %d = %.2f (target <= 0.40)" % [right,tried,float(right)/maxf(1,tried)])
	print("GUESS nights %d, the same twice in a row %d, awake nights per run median %d (min %d, max %d), vigils %d" % [nights,twice,threads[100],threads[0],threads[-1],vigils])
	print("GUESS the counting one ended within 40 days in %d of %d runs, median day %d" % [finished,runs,ends_mid(ends)])
	print("GUESS after a bad night: a calmer one in %.2f; longest row of bad nights median %d max %d" % [float(after_bad[0])/after_bad[1],bad_rows[100],bad_rows[-1]])
	var good: bool = tried > 50 and float(right)/tried <= 0.40
	print("GUESS_OK" if good else "GUESS_FAIL")
	quit()

func ends_mid(a: Array) -> int:
	a.sort()
	return a[a.size()/2] if not a.is_empty() else -1
