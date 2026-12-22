extends SceneTree
# v0.90: every thing there is to see on an awake night, at every place, without
# the waiting. ONLY=lens,rear,curtain  WHAT=far,harmless,close,now  OUT=folder.
var g
func _initialize() -> void: call_deferred("run")
func run() -> void:
	g = load("res://main.tscn").instantiate()
	root.add_child(g)
	await create_timer(0.5).timeout
	var v = g.vigil
	if g.looking_forward: g.turn_seat()
	await create_timer(0.8).timeout
	g.survival.current_event = "t_vigil"
	g.event_active = true
	if not g.night: g.toggle_night()
	v.active = true
	v.curtain_spot.visible = true
	v.buttons()
	await create_timer(1.0).timeout
	for place in OS.get_environment("ONLY").split(",",false):
		for what in OS.get_environment("WHAT").split(",",false):
			v.look(place)
			await create_timer(0.7).timeout
			match what:
				"far": v.far_off(place)
				"harmless": v.animal(place)
				"close": v.close_by(place)
				"now": v.now(place)
			for k in (8 if what == "now" else 3):
				await create_timer(0.8).timeout
				await RenderingServer.frame_post_draw
				root.get_texture().get_image().save_png("%s/%s_%s_%d.png" % [OS.get_environment("OUT"),place,what,k])
			for k in 60:
				if not v.turning: break
				await create_timer(0.1).timeout
			v.step_back()
			await create_timer(0.5).timeout
	print("REVEALS_OK")
	quit()
