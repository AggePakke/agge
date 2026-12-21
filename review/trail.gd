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
	s.place.kind="house"
	s.place.set_windshield()
	g.head_key=1
	await create_timer(1.3).timeout
	await shot("windows")
	g.head_key=0
	await create_timer(1.).timeout
	s.next_kind="lake"
	s.place.forks_enabled=false
	g.v4.drive_now()
	for pair in [["first",5.5],["road",6.4],["car",7.5],["bend",9.6],["bridge",10.12],["span",11.92],["crest",12.3],["last",15.85],["track",17.4],["sign",19.45],["near",19.69],["lane",20.1],["turn",21.35],["stop",24.8]]:
		while g.v4.drive_clock<pair[1] and g.v4.driving: await process_frame
		await shot(pair[0])
		if pair[0]=="road":
			assert(g.get_meta("cab_side").texture==road.rolling.get_texture())
			assert(road.rolling.render_target_update_mode==SubViewport.UPDATE_ALWAYS)
			road.rolling.get_texture().get_image().save_png(dir.path_join("moving.png"))
		if pair[0]=="track": assert(road.rolling.render_target_update_mode==SubViewport.UPDATE_DISABLED)
	while g.v4.driving: await process_frame
	await create_timer(.8).timeout
	g.close_detail(true)
	g.clear_choices()
	for k in ["lake","mountains","house","woods","snow"]:
		var kind:String="woods" if k=="snow" else k
		g.day=23 if k=="snow" else 8
		s.seasons.winter=k=="snow"
		s.seasons.weather="fog" if k=="woods" else "clear"
		g.energy=2 if k=="woods" else 4
		c.force_kind=kind
		s.place.kind=kind
		g.update_status()
		s.place.set_windshield()
		await create_timer(.35).timeout
		c.set_up()
		if k=="woods":
			c.dusk_woods.timer=3.6
			c.dusk_woods.tick(c,.05)
			assert(c.dusk_woods.timer==3.6)
		await create_timer(1.4).timeout
		await shot(k)
		if k=="house":
			c.dusk_woods.window_time=2.55
			await create_timer(.94).timeout
			assert(c.dusk_woods.visitor.visible)
			await shot("visitor")
			c.look_yaw=28
			c.dusk_woods.tick(c,.05)
			assert(not c.dusk_woods.visitor.visible)
			c.look_yaw=0
		if k=="woods":
			c.dusk_woods.timer=1.5
			await create_timer(.28).timeout
			await shot("figure")
			c.look_yaw=18
			c.dusk_woods.tick(c,.05)
			assert(not c.dusk_woods.watcher.visible)
		for w in c.wildlife:
			var prev:Vector3=w.position
			var shown:bool=w.visible
			preload("res://verge.gd").animal(c,w,Vector3(0,0,7.1))
			assert(w.visible)
			assert(absf(w.position.y-w.texture.get_height()*w.pixel_size*.5-preload("res://footing.gd").surface(c,kind,w.position.x,w.position.z))<.001)
			w.position=prev
			w.visible=shown
		print("GROUND ",k," ",c.wildlife.size())
		g.close_detail(true)
		await create_timer(.45).timeout
	print("TRAIL_OK")
	quit()
