extends SceneTree
# v74k: stability. A run with everything new in it (passenger mid-quarrel,
# wear, wet wood, winter signs, radio tip, director history) is saved, loaded
# into a fresh camper and comes back the same. Then a save written while a
# night event is open loads cleanly into the morning, and records survive a
# corrupt file.
var g
func _initialize():
	create_timer(120.0).timeout.connect(func(): print("V74K_TIMEOUT"); quit(1))
	call_deferred("run")
func snapshot(m) -> Dictionary:
	var s = m.survival
	return {"day":m.day,"wood":s.wood,"wet":s.wet_wood,"tyre":s.jobs.tyre,"leak":s.jobs.leak,"wear":s.jobs.wear,
		"trust":int(s.passenger.get("trust",-1)),"leaving":int(s.passenger.get("leaving_day",-1)),"last_chance":s.passenger.get("last_chance",false),
		"next_kind":s.next_kind,"radio_ahead":s.radio_ahead,"voices":s.voices_heard.size(),"turns":s.turns.size(),
		"dir":m.director.save_data().hash(),"winter_day":s.seasons.winter_day}
func run():
	g = load("res://main.tscn").instantiate(); root.add_child(g)
	g.set_meta("save_in_tests",true)
	await create_timer(1.0).timeout
	var s = g.survival
	var ok := true
	g.day = 14
	s.passenger = s.person(4); s.passenger.trust = 0; s.passenger.infection = 0; s.passenger.bitten = false; s.passenger.liar = false
	var lines := []
	s.overnight_passenger(lines)
	s.wood = 3; s.wet_wood = 2
	s.jobs.tyre = 66; s.jobs.leak = 41; s.jobs.wear = 57
	s.next_kind = "lake"; s.radio_ahead = 1; s.voices_heard = [2,4]
	s.note_turn(12,"you stayed too long in one place")
	g.director.ok("footprints",1.0)
	var before := snapshot(g)
	g.save_day = -1
	g.autosave()
	if not preload("res://save_game.gd").exists(): print("V74K no save"); ok = false
	g.queue_free()
	await process_frame
	g = load("res://main.tscn").instantiate(); root.add_child(g)
	await create_timer(1.0).timeout
	if not g.load_run(): print("V74K load failed"); ok = false
	var after := snapshot(g)
	for k in before:
		if str(before[k]) != str(after[k]): print("V74K differs ",k,": ",before[k]," -> ",after[k]); ok = false
	print("V74K roundtrip ",after)
	# A save while a night event is open is refused; the morning's stands.
	g.event_active = true
	g.save_day = -1
	var t0 := FileAccess.get_modified_time("user://run.save")
	g.autosave()
	if FileAccess.get_modified_time("user://run.save") != t0: print("V74K saved mid-event"); ok = false
	g.event_active = false
	# Records survive a broken file.
	var sg = preload("res://save_game.gd")
	var best_before: int = int(sg.records().best)
	sg.record_run(1)
	var real := ProjectSettings.globalize_path("user://records.cfg")
	var f := FileAccess.open("user://records.cfg",FileAccess.WRITE)
	f.store_string("[runs]\nbest=\"broken\n")
	f.close()
	var best_after: int = int(sg.records().best)
	print("V74K best before ",best_before," after corruption ",best_after)
	if best_after != best_before: ok = false
	sg.note_event("stille")
	if int(sg.records().best) != best_before: print("V74K records lost on write"); ok = false
	sg.delete()
	print("V74K_OK" if ok else "V74K_FAIL")
	quit(0 if ok else 1)
