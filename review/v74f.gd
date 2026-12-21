extends SceneTree
# v74f: the radio as narrator. June's forecast is mostly right; the loop that
# replaces her mostly isn't; June's tip about a place up the road comes true.
var g
var dir := ""
func shot(n):
	await RenderingServer.frame_post_draw
	if dir != "": root.get_texture().get_image().save_png(dir.path_join(n+".png"))
func _initialize():
	create_timer(120.0).timeout.connect(func(): print("V74F_TIMEOUT"); quit(1))
	call_deferred("run")
func run():
	dir = OS.get_environment("STILL_HERE_REVIEW_DIR")
	if dir != "": DirAccess.make_dir_recursive_absolute(dir)
	g = load("res://main.tscn").instantiate(); root.add_child(g)
	await create_timer(1.0).timeout
	var s = g.survival
	var ok := true
	s.tonight = "vandrere"
	var right := [0,0]
	var total := [0,0]
	for i in 400:
		g.day = 10 if i < 200 else 40
		var f: String = s.radio_forecast()
		var k := 0 if i < 200 else 1
		total[k] += 1
		if s.RADIO_HINTS["vandrere"] in f: right[k] += 1
	print("V74F june right ",right[0],"/",total[0],"  loop right ",right[1],"/",total[1])
	if right[0] < 150 or right[1] > 110: ok = false
	# A tip about the road ahead.
	var tips := 0
	for i in 200:
		g.day = 8; s.radio_day = -1; s.next_kind = ""; s.radio_ahead = 0
		s.listen_radio()
		if s.next_kind != "":
			tips += 1
			if i == 199 or tips == 1: print("V74F tip: ",g.message.text," -> ",s.next_kind)
	print("V74F tips in 200 listens: ",tips)
	if tips == 0: ok = false
	g.day = 9; s.radio_day = -1; s.next_kind = "x"
	s.tonight = "regn"
	g.message.text = s.radio_forecast()
	await create_timer(0.4).timeout
	await shot("radio_june")
	g.day = 41
	g.message.text = s.radio_forecast()
	await create_timer(0.2).timeout
	await shot("radio_loop")
	print("V74F_OK" if ok else "V74F_FAIL")
	quit(0 if ok else 1)
