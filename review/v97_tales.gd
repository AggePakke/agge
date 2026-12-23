extends SceneTree
# v0.97: plays the four stories. JOBS=t_cal:0/b0,t_phone:2:bad/b0 b0 ...
# After the slash what the player does, one after the other: b0..b2 the night's
# own buttons, lens rear curtain, match, sleep, still. With pictures when there
# is a screen (PIC seconds apart). Fails if the night doesn't let go.
var g
var dir := OS.get_environment("STILL_HERE_REVIEW_DIR")
var tag := ""
var filming := false
var frame_no := 0

func until(f: Callable, longest: float) -> bool:
	for i in int(longest*10.0):
		if f.call(): return true
		await create_timer(0.1).timeout
	return f.call()

func camera_man() -> void:
	var every := float(OS.get_environment("PIC")) if OS.has_environment("PIC") else 1.5
	while true:
		await create_timer(every).timeout
		if not filming: continue
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s/%s_%02d.png" % [dir,tag,frame_no])
		frame_no += 1

# A player who reads the phone and clicks on.
func reader() -> void:
	while true:
		await create_timer(1.6).timeout
		if g.phone != null and g.phone.open: g.phone.next_click = true

func press_phone(i: int) -> void:
	for b in g.phone.frame.find_children("*","Button",true,false):
		if i == 0:
			b.pressed.emit()
			return
		i -= 1

func _initialize() -> void:
	root.size = Vector2i(1280,720)
	g = load("res://main.tscn").instantiate()
	root.add_child(g)
	await create_timer(1.0).timeout
	var s = g.survival
	var v = g.vigil
	if g.looking_forward: g.turn_seat()
	await create_timer(0.9).timeout
	if DisplayServer.get_name() != "headless": camera_man()
	reader()
	var bad := 0
	g.day = 8
	for job in OS.get_environment("JOBS").split(",",false):
		var half := job.split("/")
		tag = half[0].replace(":","_")
		frame_no = 0
		if g.night: g.toggle_night()
		s.hide_card()
		g.clear_choices()
		g.event_active = false
		s.night_phase = ""
		g.day += 3
		g.night_resolved = 0
		s.noise = 0
		s.stay_nights = 0
		s.last_stop = -1
		s.horde.active = false
		s.matches = 3
		g.tape = 2
		s.no_cues = false
		s.visitor = {}
		s.story.neighbour = "gave"
		s.passenger = {}
		if OS.get_environment("ALONE") == "":
			for i in s.ROSTER.size():
				if str(s.ROSTER[i].id) == "casey": s.passenger = s.person(i)
			s.passenger.trust = 55
		s.set_seat()
		g.tales.sent = ["Mira"]
		g.tales.forced = half[0]
		s.tonight = "stille"
		s.start_night()
		await until(func(): return v.active,14.0)
		filming = true
		var t0: float = g.ticks
		for a in (half[1].split(" ",false) if half.size() > 1 else PackedStringArray()):
			if a.begins_with("b"):
				var i := int(a.trim_prefix("b"))
				if g.phone != null and g.phone.open:
					await until(func(): return not g.phone.frame.find_children("*","Button",true,false).is_empty(),30.0)
					await create_timer(1.0).timeout
					press_phone(i)
				else:
					var there: bool = await until(func(): return v.extra.size() > i,50.0)
					await create_timer(2.0).timeout
					if there and v.extra.size() > i: v.extra[i][1].call()
					else: print("  no button ",i," in ",job)
			elif a == "p":
				await until(func(): return g.phone != null and g.phone.open and not g.phone.frame.find_children("*","Button",true,false).is_empty(),40.0)
				await create_timer(1.0).timeout
				press_phone(0)
			elif a == "q":
				await until(func(): return g.phone != null and g.phone.open and not g.phone.frame.find_children("*","Button",true,false).is_empty(),40.0)
				press_phone(1)
			elif a in ["lens","rear","curtain"]:
				await until(func(): return not v.turning and v.view == "",30.0)
				await create_timer(float(OS.get_environment("AFTER")) if OS.has_environment("AFTER") else 9.0).timeout
				v.look(a)
				await create_timer(7.0).timeout
				v.step_back()
			elif a == "again":
				v.look("rear")
				await create_timer(5.0).timeout
				v.step_back()
				await create_timer(1.0).timeout
			elif a == "match":
				await until(func(): return not g.tales.people.is_empty(),60.0)
				await create_timer(2.5).timeout
				v.strike()
				await create_timer(5.0).timeout
			elif a == "sleep":
				await create_timer(3.0).timeout
				v.give_up()
		var free: bool = await until(func(): return not v.active and not g.event_active,90.0)
		await create_timer(1.0).timeout
		filming = false
		var ok: bool = free and g.detail_mode == "" and not g.animation_busy and not g.nightfall.hold and g.nightfx.black.color.a < 0.1 and g.tales.people.is_empty() and g.tales.panes.is_empty() and not v.turning and v.flame.light_energy < 0.01
		if not ok: bad += 1
		print("TALE %s %s %.0fs heat %d stage %d done %s | %s | %s" % ["ok  " if ok else "FAIL",job,g.ticks-t0,g.tales.heat,g.tales.stage,g.tales.done,s.night_notes.slice(-1),g.tales.morning_lines])
		g.tales.morning_lines = []
	print("TALES_OK" if bad == 0 else "TALES_BAD %d" % bad)
	quit()
