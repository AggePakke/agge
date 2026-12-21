extends SceneTree
# v74j: readability. Choices show the kind of risk (never the odds), the
# colour-vision filter and the clear highlight switch on, and the settings
# page lists them.
var g
var dir := ""
func shot(n):
	await RenderingServer.frame_post_draw
	if dir != "": root.get_texture().get_image().save_png(dir.path_join(n+".png"))
func _initialize():
	create_timer(90.0).timeout.connect(func(): print("V74J_TIMEOUT"); quit(1))
	call_deferred("run")
func run():
	dir = OS.get_environment("STILL_HERE_REVIEW_DIR")
	if dir != "": DirAccess.make_dir_recursive_absolute(dir)
	g = load("res://main.tscn").instantiate(); root.add_child(g)
	await create_timer(1.0).timeout
	var s = g.survival
	var ok := true
	var win := func(): return "Nothing happens."
	s.show_card("Something by the road","A shape in the ditch, half under a tarp. It isn't moving.")
	var b1: Button = s.add_choice({"label":"Investigate","no_home":true,"pct":60,"win":win,"lose":win})
	var b2: Button = s.add_choice({"label":"Honk the horn","no_home":true,"win":win})
	var b3: Button = s.add_choice({"label":"Drive past slowly","no_home":true,"pct":80,"win":win,"lose":win})
	var b4: Button = s.add_choice({"label":"Leave it","no_home":true,"win":win})
	for b in [b1,b2,b3,b4]: print("V74J ",b.text)
	if not "hurt" in b1.text or not "noise" in b2.text or not "either way" in b3.text or "·" in b4.text: ok = false
	await create_timer(0.5).timeout
	await shot("risk_tags")
	for m in [1,2]:
		g.pause_menu.colour_vision = m
		g.access.apply()
		await create_timer(0.3).timeout
		await shot("colour_vision_%d" % m)
	if not g.access.filter.visible: ok = false
	g.pause_menu.colour_vision = 0
	g.access.apply()
	s.hide_card(); g.clear_choices(); g.event_active = false
	g.pause_menu.toggle()
	g.pause_menu.show_page("settings")
	await create_timer(0.4).timeout
	await shot("settings")
	print("V74J_OK" if ok else "V74J_FAIL")
	quit(0 if ok else 1)
