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
	s.seasons.weather="storm"
	g.stop_number=0
	s.place.stop=0
	g.mouse_seen=false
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
	for car in road.cars: car.set_meta("on",true)
	for board in road.barriers: board.set_meta("on",true)
	road.reserve_shoulders()
	for pair in [["reverse",2.5],["first",5.2],["road",6.62],["wreck",7.55],["barrier",9.75],["bend",11.3],["cutA",15.8],["cutB",16.1],["cutC",16.45],["track",18.4],["sign",19.45],["near",19.69],["turn",21.3],["dirt",22.6],["stop",24.8]]:
		while g.v4.drive_clock<pair[1] and g.v4.driving: await process_frame
		await shot(pair[0])
		if pair[0]=="road":
			assert(road.mirror_view.render_target_update_mode==SubViewport.UPDATE_ALWAYS)
			assert(absf(g.world.get_node("WiperLeft").rotation.z)>.1)
			road.mirror_view.get_texture().get_image().save_png(dir.path_join("mirror.png"))
			assert(g.get_meta("cab_side").texture==road.rolling.get_texture())
			assert(road.rolling.render_target_update_mode==SubViewport.UPDATE_ALWAYS)
			road.rolling.get_texture().get_image().save_png(dir.path_join("moving.png"))
		if pair[0]=="track": assert(road.rolling.render_target_update_mode==SubViewport.UPDATE_DISABLED)
	while g.v4.driving: await process_frame
	await process_frame
	assert(absf(g.world.get_node("WiperLeft").rotation.z)<.001)
	assert(absf(g.get_meta("trail_pendant").rotation.z)<.001)
	assert(road.mirror_view.render_target_update_mode==SubViewport.UPDATE_DISABLED)
	await create_timer(.8).timeout
	g.close_detail(true)
	g.clear_choices()
	print("RAIN_OK")
	quit()
