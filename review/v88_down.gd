extends SceneTree
# v88: right up close at night, everybody looks DOWN at you.
# ONLY=id,id. Saves two pictures of each: the first look, and the last one.
# Prints how far the face points away from your eye (0 is straight at you).
var g
func _initialize() -> void:
	call_deferred("run")
func run() -> void:
	g = load("res://main.tscn").instantiate()
	root.add_child(g)
	await create_timer(0.5).timeout
	var s = g.survival
	var out := OS.get_environment("STILL_HERE_REVIEW_DIR")
	var only := OS.get_environment("ONLY").split(",",false)
	if g.looking_forward: g.turn_seat()
	await create_timer(0.8).timeout
	if not g.night: g.toggle_night()
	s.current_event = "fred"
	g.event_active = true
	await create_timer(0.6).timeout
	var fine := true
	for i in s.ROSTER.size():
		var id: String = s.ROSTER[i].id
		if not g.odd.STANDS.has(id) or (not only.is_empty() and not id in only): continue
		var p: Dictionary = s.person(i)
		p.merge({"bitten":false,"wound":"","liar":false,"trust":5,"infection":0,"aboard":4},true)
		s.passenger = p
		s.set_seat()
		g.message.text = ""
		g.odd.get_up("closer")
		var from: Vector3 = g.odd.eye()
		await create_timer(0.3).timeout
		g.pov.begin()
		g.odd.near(from,true)
		while not is_instance_valid(g.odd.cold): await process_frame
		await create_timer(0.35).timeout
		print("AT %s %d" % [id,Engine.get_process_frames()])   # for cutting a film
		for shot in 2:
			await create_timer(0.0 if shot == 0 else 1.5).timeout
			await process_frame
			var bones: Skeleton3D = s.cast.node.find_children("*","Skeleton3D",true,false)[0]
			var b := bones.find_bone("head")
			var way: Vector3 = (bones.global_transform.basis*bones.get_bone_global_pose(b).basis*bones.get_bone_global_rest(b).basis.inverse()).orthonormalized()*Vector3.BACK
			var off := rad_to_deg(way.angle_to(g.odd.eye()-s.cast.face_middle()))
			var down := rad_to_deg(asin(-way.y))
			print("LOOK %s %d off %.0f down %.0f" % [id,shot,off,down])
			if off > 14.0 or down < 12.0: fine = false
			root.get_texture().get_image().save_png("%s/down_%s_%d.png" % [out,id,shot])
		await create_timer(0.6).timeout
		g.pov.end(true)
		if is_instance_valid(g.odd.cold): g.odd.cold.queue_free()
		s.cast.sit_down()
		s.cast.face_away()
		await create_timer(0.8).timeout
	print("DOWN_OK" if fine else "DOWN_FAIL")
	quit()
