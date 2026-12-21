extends SceneTree
# v75g: a hostile night with the POV camera, for a clip (--write-movie).
var g
func _initialize():
	call_deferred("run")
func run():
	g = load("res://main.tscn").instantiate(); root.add_child(g)
	await create_timer(1.0).timeout
	var s = g.survival
	s.no_cues = false
	g.day = 9
	g.health = 90
	s.tonight = "vandrere"
	s.start_night()
	await create_timer(9.0).timeout
	# Lose on purpose: the flinch and the red.
	var pick = null
	for c in s.live_choices:
		if c.get("_hidden",false): continue
		pick = c
		break
	if pick == null and not s.night_hidden.is_empty(): pick = s.night_hidden[0]
	if pick != null:
		pick["pct"] = 5
		s.pick(pick)
	await create_timer(5.0).timeout
	print("V75G_DONE")
	quit(0)
