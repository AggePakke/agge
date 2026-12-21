extends SceneTree
# v82 (merge of Claude's and Codex' versions): who sits on the bench, seen from
# the driver's seat and up close. Set STILL_HERE_REVIEW_DIR for pictures.
var g
var ok := true
func _initialize() -> void:
	create_timer(120.0).timeout.connect(func(): print("V82_TIMEOUT"); quit(1))
	call_deferred("run")
func shot(id: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	var dir := OS.get_environment("STILL_HERE_REVIEW_DIR")
	if dir != "":
		DirAccess.make_dir_recursive_absolute(dir)
		root.get_texture().get_image().save_png(dir.path_join(id+".png"))
func run() -> void:
	g = load("res://main.tscn").instantiate()
	root.add_child(g)
	await create_timer(1.0).timeout
	var s = g.survival
	s.no_cues = true
	g.update_status()
	if g.looking_forward: g.turn_seat()
	await create_timer(0.9).timeout
	for i in s.ROSTER.size():
		var id: String = s.ROSTER[i].id
		if not id in ["asha","mira","henning","dale","kenzie","sofie","jun","ejnar"]: continue
		s.passenger = s.person(i)
		s.passenger.trust = 50
		s.passenger.infection = 0
		s.passenger.wound = ""
		s.set_seat()
		var figure: bool = s.cast.FIGURES.has(id)
		if s.cast.visible() != figure: print("V82 figure wrong for ",id); ok = false
		if figure and not s.cast.node.find_children("*","AnimationPlayer",true,false)[0].is_playing(): print("V82 not sitting: ",id); ok = false
		var seat: Sprite3D = g.companion.get_child(0)
		if seat.visible == (figure or id == "sofie"): print("V82 two of ",id); ok = false
		await create_timer(0.3).timeout
		await shot("seat_"+id)
		g.open_passenger_view()
		await create_timer(1.0).timeout
		await shot("talk_"+id)
		g.close_detail()
		await create_timer(0.7).timeout
		# The green outline follows the figure, and the next passenger gets a new one.
		for a in g.interactables:
			if a.get_meta("label","") == "Passenger": g.interaction_visuals.hover(a)
		if id == "henning": await shot("hover_"+id)
		g.interaction_visuals.hover(null)
	# A wound is painted on the sprite, so a wounded Mira is the sprite.
	for i in s.ROSTER.size():
		if s.ROSTER[i].id == "mira":
			s.passenger = s.person(i)
			s.passenger.trust = 50
	s.passenger.wound = "arm"
	s.set_seat()
	if s.cast.visible() or not g.companion.get_child(0).visible: print("V82 wound hidden"); ok = false
	s.passenger = {}
	s.set_seat()
	if g.companion.visible or s.cast.visible(): print("V82 empty bench shows someone"); ok = false
	print("V82_OK" if ok else "V82_FAIL")
	quit(0 if ok else 1)
