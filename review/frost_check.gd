extends SceneTree
var g
var out := OS.get_environment("STILL_HERE_REVIEW_DIR")
func _initialize(): call_deferred("run")
func shot(id:String,delay:=0.55):
	await create_timer(delay).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join(id+".png"))
	print(id)
func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	await create_timer(1).timeout
	var s=g.survival
	s.no_cues=true
	g.stop_number=0
	s.run_salt=2
	while posmod(hash([23,0,int(s.run_salt),721]),13)!=0: s.run_salt+=1
	s.seasons.winter_day=20
	s.seasons.weather="clear"
	g.energy=4
	s.place.kind="woods"
	s.place.stop=0
	s.place.set_windshield()
	g.outdoor.force_kind="woods"
	g.outdoor.set_up()
	await shot("before")
	g.close_detail(true)
	await process_frame
	g.turn_seat()
	for day in [10,14,18,20,23]:
		g.day=day
		s.seasons.winter=day>=20
		s.warmth=37
		g.update_status()
		g.message.text=""
		await shot("road"+str(day),1.2)
	g.open_rear_window()
	await shot("rear")
	assert(g.stage.frost.rear_tracks.visible)
	g.close_detail(true)
	g.open_peephole()
	# v71: parked, the peephole shows the camp itself (snowed over), not a plate.
	var bg = g.peephole_picture.get_node("Background").texture
	assert(bg is ViewportTexture or bg.resource_path.ends_with("frost_kighul.png"))
	await shot("eye")
	s.visitor=s.new_visitor()
	s.open_door_view()
	await shot("guest")
	s.visitor={}
	g.close_detail(true)
	s.seasons.first_snow_pending=true
	s.seasons.first_snow_card()
	await shot("paper")
	s.hide_card()
	g.event_active=false
	var c=g.outdoor
	for pair in [["lake",10],["lake",15],["lake",19],["lake",20],["lake",23],["mountains",23],["woods",24],["house",23]]:
		var kind=pair[0]
		g.day=pair[1]
		s.seasons.winter=g.day>=20
		g.update_status()
		c.force_kind=kind
		s.place.kind=kind
		s.place.stop=g.stop_number
		c.set_up()
		await shot(kind+str(g.day),1.2)
		assert(c.light_winter==s.seasons.winter)
		if kind=="lake" and g.day==20: assert(g.stage.frost.outside_flakes[0].emitting)
		if kind=="lake" and g.day==23:
			for st in ["Lake shore","Dock"]:
				g.camera.global_transform=c.station_transform(st)
				c.base_rot=g.camera.rotation_degrees
				await shot(st.replace(" ",""))
			g.camera.global_transform=c.station_transform("camp")
			c.base_rot=g.camera.rotation_degrees
			g.energy=1
			await shot("dusk")
			s.seasons.weather="storm"
			await shot("storm",1.3)
			g.night=true
			s.seasons.weather="clear"
			await shot("night")
			g.night=false
			g.energy=4
		g.close_detail(true)
		await process_frame
	for kind in ["lake","mountains","house"]:
		s.place.kind=kind
		s.place.set_windshield()
		await shot("view"+kind)
	g.looking_forward=false
	g.camera.rotation_degrees=Vector3(-6,0,0)
	s.warmth=16
	s.jobs.forest_day=g.day
	await shot("inside",1.3)
	g.day=19
	s.seasons.winter=false
	s.seasons.first_snow_pending=false
	g.event_active=false
	g.health=100
	g.food=8
	g.water=15
	g.update_status()
	if not g.night: g.toggle_night()
	await process_frame
	g.v4.sleep_in_seat()
	while g.day==19: await process_frame
	await shot("wake",2.0)
	assert(g.looking_forward and s.seasons.winter and g.animation_busy)
	await shot("after",2.6)
	assert(not g.animation_busy)
	assert(g.sound.get_sound("powder").get_length()>0)
	assert(g.sound.get_sound("lake_ice").get_length()>0)
	var state=weakref(s)
	s=null
	g.queue_free()
	await process_frame
	await process_frame
	assert(state.get_ref()==null)
	print("FROST_OK")
	quit()
