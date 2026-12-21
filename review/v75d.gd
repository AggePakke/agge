extends SceneTree
# v75d: three kinds of hurt with their own cure, and a quiet day.
var g
var dir := ""
var ok := true
func shot(n):
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	if dir != "": root.get_texture().get_image().save_png(dir.path_join(n+".png"))
func _initialize():
	create_timer(240.0).timeout.connect(func(): print("V75D_TIMEOUT"); quit(1))
	call_deferred("run")
func labels() -> Array:
	var a := []
	for b in g.choices.get_children(): a.append(b.text)
	return a
func run():
	dir = OS.get_environment("STILL_HERE_REVIEW_DIR")
	if dir != "": DirAccess.make_dir_recursive_absolute(dir)
	g = load("res://main.tscn").instantiate(); root.add_child(g)
	await create_timer(1.0).timeout
	var s = g.survival
	g.day = 7
	# Sprain: hurts outdoor odds, tape straps it, it heals faster strapped.
	if not s.maybe_sprain(100): print("V75D no sprain"); ok = false
	var odds = s.chance(50,s.ankle_mods())
	if odds.pct != 35: print("V75D sprained odds ",odds); ok = false
	g.tape = 1
	g.open_right_shelf()
	await create_timer(0.6).timeout
	g.click_label("Tape") if g.has_method("click_label") else null
	s.strap_ankle()
	if not s.strapped or g.tape != 0: print("V75D strap failed"); ok = false
	if s.chance(50,s.ankle_mods()).pct != 45: print("V75D strapped odds"); ok = false
	var lines := []
	s.overnight_hurts(lines)
	s.overnight_hurts(lines)
	if s.sprain != 0: print("V75D sprain still ",s.sprain); ok = false
	print("V75D ankle lines: ",lines)
	g.close_detail(true)
	# Fever: medicine cures it, and the morning says so.
	s.fever = 3
	s.medicine = 1
	s.medicine_menu()
	var meds = labels()
	if g.choices.get_child(0).disabled: print("V75D medicine disabled with fever ",meds); ok = false
	g.choices.get_child(0).pressed.emit()
	if s.fever != 0: print("V75D fever not cured"); ok = false
	print("V75D medicine: ",g.message.text)
	s.fever = 2
	lines = []
	s.overnight_hurts(lines)
	print("V75D fever night: ",lines)
	s.fever = 0
	# A quiet day: sun, one small good thing, no uneasy beats.
	g.day = 8
	OS.set_environment("STILL_HERE_QUIET","1")
	lines = []
	s.quiet.morning(lines)
	OS.set_environment("STILL_HERE_QUIET","")
	if not s.quiet.today(): print("V75D not quiet"); ok = false
	if g.director.allowed("dog_stare"): print("V75D director not quiet"); ok = false
	print("V75D quiet line: ",lines)
	s.quiet_moment = "sun"
	g.close_detail(true)
	g.clear_choices()
	g.health = 80
	s.morning_active = true
	g.event_active = true
	if not s.quiet.card(): print("V75D no card"); ok = false
	await create_timer(0.5).timeout
	await shot("d_quiet_card")
	await s.pick(s.live_choices[0])
	await create_timer(0.3).timeout
	await shot("d_quiet_after")
	print("V75D quiet result: ",s.card_body.text)
	var calm := 0
	for i in 100: if s.quiet.night("vandrere") == "stjerner": calm += 1
	print("V75D calm nights after ",calm,"/100")
	if calm < 50 or calm > 80: ok = false
	print("V75D_OK" if ok else "V75D_FAIL")
	quit(0)
