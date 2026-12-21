extends SceneTree
var g
var dir:=OS.get_environment("STILL_HERE_REVIEW_DIR")
func _initialize():
	call_deferred("run")
func shot(id:String):
	await process_frame
	await RenderingServer.frame_post_draw
	var im=root.get_texture().get_image()
	assert(im.save_png(dir.path_join(id+".png"))==OK)
	print("SHOT ",id)
func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	await create_timer(1.).timeout
	var s=g.survival
	s.no_cues=true
	s.run_salt=7193
	s.seasons.winter_day=20
	g.energy=4
	g.day=8
	s.seasons.weather="clear"
	g.stop_number=0
	s.place.stop=0
	g.mouse_seen=false
	g.update_status()
	if not g.looking_forward: g.turn_seat()
	await create_timer(1.).timeout
	var c=g.outdoor
	var road=g.v4.highway
	g.set_process(false)
	for k in ["lake","woods","house","mountains"]:
		s.place.kind=k
		c.force_kind=k
		road.draw_camp(g,k,1)
		road.eye.near=.3
		road.window.render_target_update_mode=SubViewport.UPDATE_ALWAYS
		assert(c.approach.trail_faces[k].visible)
		var d:=0.
		for i in 401:
			var pose:Transform3D=c.approach.at(i/400.)
			if (pose.origin-c.ORIGIN).x<=30.5:
				d=(pose.origin-c.ORIGIN).x
				road.place_eye(pose)
				break
		assert(d>29.9 and d<=30.5)
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		await shot(k)
		print("BOARD ",k," ",d)
	print("SIGNS_OK")
	quit()
