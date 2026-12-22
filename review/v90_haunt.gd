extends SceneTree
# v0.90: plays whole awake nights. ONLY=count0,count1:lens,vigil:walk:far ...
# After the colon, what the player does: lens, rear, curtain, shut, knock,
# match, sleep, still. OUT=folder for pictures. Fails if the night doesn't let go.
var g
var out := OS.get_environment("OUT")
var pics := DisplayServer.get_name() != "headless" and OS.get_environment("OUT") != ""
var seen_for := 0.0
func near_face() -> bool:
	var f: Dictionary = g.haunt.figure
	if not f.has("body") or not is_instance_valid(f.holder): return false
	return f.body.eye().distance_to(g.camera.global_position) < 1.1
func _initialize() -> void: call_deferred("run")
func shot(name_: String) -> void:
	if not pics: return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s.png" % [out,name_])
func until(f: Callable, longest: float) -> bool:
	for i in int(longest*10.0):
		if f.call(): return true
		await create_timer(0.1).timeout
	return f.call()
func run() -> void:
	if OS.has_environment("SEED"): seed(int(OS.get_environment("SEED")))
	g = load("res://main.tscn").instantiate()
	root.add_child(g)
	await create_timer(1.0).timeout
	var s = g.survival
	var v = g.vigil
	if g.looking_forward: g.turn_seat()
	await create_timer(0.9).timeout
	var ok := true
	for job in OS.get_environment("ONLY").split(",",false):
		var bits: Array = Array(job.split(":"))
		var what: String = bits[0]
		var tag: String = job.replace(":","_")
		if g.night: g.toggle_night()
		s.hide_card(); g.clear_choices(); g.event_active = false; s.night_phase = ""
		g.day += 3
		g.night_resolved = 0
		s.noise = 0; s.stay_nights = 0; s.last_stop = -1; s.horde.active = false; s.matches = 3; s.no_cues = false; s.visitor = {}
		if s.passenger.is_empty() and OS.get_environment("ALONE") == "":
			s.passenger = s.person(3); s.passenger.trust = 55; s.set_seat()
		var acts: Array = []
		if what == "vigil":
			s.tonight = "t_vigil"
			v.forced = {"lead":bits[1],"answer":bits[2]}
			acts = bits.slice(3)
			if acts.is_empty(): acts = [v.LEADS[bits[1]]]
		else:
			g.haunt.heat = 3 if "bad" in bits else 0
			g.haunt.forced_stage = int(what.trim_prefix("count"))
			s.tonight = "stille"
			acts = bits.slice(1).filter(func(a): return a != "bad")
		g.sound.log_heard.clear()
		s.start_night()
		await until(func(): return v.active,12.0)
		var t0: float = g.ticks
		await create_timer(1.5).timeout
		await shot(tag+"_0")
		# Listen first, like anybody would.
		await until(func(): return g.sound.log_heard.filter(func(e): return e[1] in ["rap","step","handle","drag","m_cry","breath","lock","creak"]).size() > 0,16.0)
		await create_timer(4.5 if what == "vigil" else 3.0).timeout
		for a in acts:
			match a:
				"lens","rear","curtain":
					v.look(a)
					await create_timer(1.3).timeout
					await shot(tag+"_"+a+"1")
					await create_timer(3.2).timeout
					await shot(tag+"_"+a+"2")
					await until(func(): return not v.turning,14.0)
					v.step_back()
				"shut":
					v.shut_eyes()
					await create_timer(7.5).timeout
					v.open_eyes()
				"knock":
					v.click("Door")
					await create_timer(0.3).timeout
					await shot(tag+"_door")
					v.knock_back()
				"match":
					await until(func(): return what != "count3" or g.haunt.here_now,30.0)
					await create_timer(1.6).timeout
					await shot(tag+"_shape")
					await create_timer(4.0).timeout
					v.strike()
					for k in 5:
						await create_timer(0.12).timeout
						await shot(tag+"_match%d" % k)
						if near_face(): seen_for += 0.12
					for k in 16:
						await create_timer(0.1).timeout
						if near_face(): seen_for += 0.1
				"sleep": v.give_up()
			await create_timer(1.0).timeout
		if what == "count3" and not "match" in acts:
			await until(func(): return g.haunt.here_now,30.0)
			for k in 6:
				await create_timer(1.0).timeout
				await shot(tag+"_in%d" % k)
		var let_go: bool = await until(func(): return not v.active and not g.event_active,75.0)
		await create_timer(0.8).timeout
		# A scare that is taken away before anybody sees it is no scare.
		if what == "count3" and "match" in acts:
			print("  face in the light for ",snappedf(seen_for,0.1),"s")
			ok = ok and seen_for > 0.7
		var fine: bool = let_go and g.detail_mode == "" and not g.animation_busy and not g.nightfall.hold and g.nightfx.black.color.a < 0.1 and v.flame.light_energy < 0.01
		print("HAUNT ","ok   " if fine else "FAIL ",job," ",snappedf(g.ticks-t0,0.1),"s heat ",g.haunt.heat," stage ",g.haunt.stage," marks ",g.haunt.marks," note ",s.night_notes.slice(-1)," ",g.haunt.morning_line)
		print("  heard ",g.sound.log_heard.map(func(e): return "%s@%s" % [e[1],str(e[2]).left(12)]))
		ok = ok and fine
	if pics and g.haunt.marks > 0:
		if g.night: g.toggle_night()
		g.camera.look_at(Vector3(1.9,1.4,1.1))
		await create_timer(0.1).timeout
		g.look_view("door",Vector3(0.3,1.6,1.0),Vector3(1.9,1.4,1.1),55)
		await create_timer(0.8).timeout
		await shot("marks")
	print("HAUNT_OK" if ok else "HAUNT_FAIL")
	quit(0 if ok else 1)
