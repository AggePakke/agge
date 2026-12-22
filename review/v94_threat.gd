extends SceneTree
# v0.94: what comes out of the trees: do you see it, does it walk on the ground
# and round the logs, does it stop short of you? KINDS=..., BEAST=wolf|bear|
var g
var n := 0
var pics := OS.get_environment("STILL_HERE_REVIEW_DIR")
func shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	n += 1
	root.get_texture().get_image().save_png("%s/%02d_%s.png" % [pics,n,name])
func _initialize() -> void:
	g = load("res://main.tscn").instantiate()
	root.add_child(g)
	await create_timer(0.8).timeout
	var s = g.survival
	var o = g.outdoor
	s.story.phone_day = 99
	for k in ["water","homes","daylight","look","turn","needs","end_day","prepared","door","drive","light","outside","day2","day3"]: g.guide.seen[k] = true
	g.day = 9
	var bad := 0
	var kinds := OS.get_environment("KINDS").split(",",false)
	if kinds.is_empty(): kinds = o.KINDS
	for kind in kinds:
		for beast in OS.get_environment("BEAST").split(",") if OS.get_environment("BEAST") != "" else ["none","wolf"]:
			g.close_detail(true)
			g.event_active = false
			g.stop_number += 1
			s.place.stop = -1
			o.force_kind = kind
			o.force_beast = "" if beast == "none" else beast
			s.place.ensure()
			o.closed_day = -1
			o.set_up()
			await create_timer(2.0).timeout
			if beast == "none": o.rng.seed = 3
			o.release_zombie()
			for tries in 8:
				if beast != "none" or o.beast_kind == "": break
				o.zstate = "hidden"
				o.release_zombie()
			var who: Node3D = o.actor()
			var t := 0.0
			var pic := 0.0
			while t < 14.0:
				await process_frame
				var d := root.get_process_delta_time()
				t += d
				pic -= d
				var at: Vector3 = who.position
				if absf(at.y-o.terrain.stand(kind,at.x,at.z)) > 0.06: bad += 1; print("FAIL floats ",kind,at)
				if o.terrain.wet(kind,at.x,at.z): bad += 1; print("FAIL in the water ",kind,at)
				if Vector2(at.x,at.z).distance_to(Vector2(0,4.4)) < 0.7: bad += 1; print("FAIL in the fire ",kind)
				if pic <= 0.0:
					pic = 3.2
					await shot(kind+"_"+beast)
				if o.zpath.is_empty() and Vector2(at.x-o.ztarget.x,at.z-o.ztarget.z).length() < 0.2: break
			await create_timer(0.6).timeout
			await shot(kind+"_"+beast+"_here")
			var gap: float = Vector3(who.global_position.x-g.camera.global_position.x,0,who.global_position.z-g.camera.global_position.z).length()
			print(kind," ",beast," after ",snappedf(t,0.1)," s, ",snappedf(gap,0.1)," m from you")
			if gap < 1.6: bad += 1; print("FAIL too close")
			if not g.camera.is_position_in_frustum(who.global_position+Vector3(0,0.6,0)): bad += 1; print("FAIL not in the picture")
			s.card.hide()
			o.threat_over(false)
			await create_timer(1.2).timeout
			await shot(kind+"_"+beast+"_goes")
	print("THREAT_OK" if bad == 0 else "THREAT_BAD")
	quit()
