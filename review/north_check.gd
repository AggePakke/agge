extends SceneTree
var g
var out := OS.get_environment("STILL_HERE_REVIEW_DIR")
func _initialize(): call_deferred("run")
func shot(id:String,delay:=0.55):
	await create_timer(delay).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join(id+".png"))
	print(id)
func _process(_delta):
	if is_instance_valid(g): g.mouse_seen=false
	return false
func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	await create_timer(1).timeout
	var s=g.survival
	s.no_cues=true
	g.stop_number=0
	s.place.stop=0
	s.seasons.winter_day=20
	s.seasons.weather="clear"
	g.energy=4
	g.turn_seat()
	await create_timer(0.9).timeout
	g.message.text=""
	for day in [10,23]:
		g.day=day
		s.seasons.winter=day>=20
		g.update_status()
		await process_frame
		for kind in ["woods","lake","mountains","house"]:
			s.place.kind=kind
			s.place.set_windshield()
			await shot(kind+str(day))
			assert(g.v4.highway.showing_camp and g.outdoor.kind==kind)
			assert(g.v4.highway.window.find_world_3d()==g.viewport.find_world_3d())
			assert(g.stage.windshield_landscape.material_override.albedo_texture==g.v4.highway.window.get_texture())
			assert(not g.outdoor.active)
			g.v4.highway.side_view.get_texture().get_image().save_png(out.path_join("pane"+kind+str(day)+".png"))
			g.v4.highway.window.get_texture().get_image().save_png(out.path_join("raw"+kind+str(day)+".png"))
			assert(g.stage.windshield_landscape.get_meta("route")=="north_"+kind+"_"+str(int(day>=20)))
		var highway=g.v4.highway
		var frame=highway.window.get_texture()
		assert(highway.cam.position.x>7.5)
		var before=highway.grove.sprites[0].position
		g.v4.opening_drive()
		assert(g.stage.windshield_landscape.material_override.albedo_texture==frame)
		assert(highway.grove.sprites[0].position.is_equal_approx(before))
		await shot("start"+str(day),.08)
		await shot("rideA"+str(day),2.0)
		assert(not highway.showing_camp)
		await shot("rideB"+str(day),3.0)
		assert(abs(highway.cam.position.x-highway.curve(highway.asphalt.get_shader_parameter("travel"))-1.1)<.01)
		await shot("rideC"+str(day),4.6)
		while g.v4.driving: await process_frame
		assert(g.stage.windshield_landscape.material_override.albedo_texture==frame)
		await shot("park"+str(day),.15)
		g.clear_choices()
		assert(g.stage.windshield_landscape.get_meta("route")=="north_house_"+str(int(day>=20)))
	g.head_key=1
	await shot("side",1.3)
	g.head_key=0
	g.toggle_night()
	await shot("night",1.5)
	g.toggle_night()
	var c=g.outdoor
	for pair in [["lake",10],["mountains",10],["woods",10],["house",10],["lake",23],["mountains",23],["woods",23],["house",23]]:
		var kind=pair[0]
		g.day=pair[1]
		s.seasons.winter=g.day>=20
		g.update_status()
		c.force_kind=kind
		s.place.kind=kind
		s.place.set_windshield()
		await process_frame
		if g.day==10:
			c.step_outside()
			while not c.active: await process_frame
		else: c.set_up()
		var park=c.parking_pose()
		var axis=park.basis.x
		assert(g.camera.global_position.distance_to(park*Vector3(2.0,1.62,1.08))<.55)
		assert((-g.camera.global_basis.z).dot(axis)>.98)
		if g.day==10: await shot("exit"+kind,.36)
		await shot("camp"+kind+str(g.day),1.2)
		assert(g.camera.global_position.distance_to(c.ORIGIN+c.EYE)<.01)
		assert(g.v4.highway.eye.global_position.distance_to(park*Vector3(.1,1.72,2.72))<.01)
		assert(absf(rad_to_deg(g.camera.global_basis.z.angle_to(g.v4.highway.eye.global_basis.z))-36)<1.)
		assert(g.camera.global_position.distance_to(g.v4.highway.eye.global_position)>3.5)
		var count:=0
		for spr in c.grove.sprites:
			if c.kind_of(spr.get_parent())!=kind or not spr.visible: continue
			var foot:Vector3=spr.position-Vector3.UP*spr.pixel_size*spr.texture.get_height()*0.5
			var diff:float=foot.y-preload("res://footing.gd").surface(c,kind,foot.x,foot.z)
			if absf(diff)>0.012: print("MISPLACED ",kind,spr.get_meta("plant",""),foot,diff)
			count+=1
		print("checked ",count)
		audit(c,kind)
		if g.day==10:
			g.close_detail(true)
			await process_frame
			continue
		for st in {"lake":["Dock","Lake shore","Campfire"],"mountains":["Creek"],"woods":["Game trail","Berry bushes"],"house":["Farmhouse","Rain barrel"]}[kind]:
			c.station=st
			g.camera.global_transform=c.station_transform(st)
			c.base_rot=g.camera.rotation_degrees
			await shot(st.replace(" ",""))
		g.close_detail(true)
		await process_frame
	g.turn_seat()
	await shot("cabin",1.0)
	assert(is_equal_approx(g.camera.fov,68.0))
	g.turn_seat()
	await create_timer(.9).timeout
	s.next_kind="lake"
	g.v4.drive_now()
	await shot("onroad",5.2)
	await shot("approach",5.0)
	while g.v4.driving: await process_frame
	assert(g.stop_number==1 and s.place.kind=="lake")
	assert(g.stage.windshield_landscape.get_meta("route")=="north_lake_1")
	await RenderingServer.frame_post_draw
	await process_frame
	assert(g.v4.highway.view.render_target_update_mode==SubViewport.UPDATE_DISABLED)
	assert(g.v4.highway.cam.position.x>7.5)
	await shot("arrived")
	var route=g.v4.highway
	var layouts:Dictionary={}
	for i in 24:
		var seg:=i%3
		route.vary(seg,12871+i*71)
		var signature=str([snappedf(route.curve(seg*156+62),.1),snappedf(route.curve(seg*156+96),.1),route.surfaces[seg]])
		layouts[signature]=true
		for tree in route.grove.sprites:
			if tree.get_parent()!=route.view: continue
			var z:float=tree.get_meta("road_z")
			assert(absf(tree.position.x-route.curve(z))>=4.49)
	print("Route profiles ",layouts.size()," / 24")
	assert(layouts.size()>=20)
	var state=weakref(s)
	s=null
	g.queue_free()
	await process_frame
	await process_frame
	assert(state.get_ref()==null)
	print("NORTH_OK")
	quit()
func audit(c,kind):
	var taken: Array = []
	var test=preload("res://footing.gd")
	for spr in c.grove.sprites:
		if c.kind_of(spr.get_parent())!=kind or not spr.visible: continue
		var at := Vector2(spr.position.x,spr.position.z)
		var radius:float=test.radius(spr)
		if not test.clear(c,kind,at,radius,taken): print("OVERLAP ",kind," ",spr.get_meta("plant","")," ",at)
		taken.append(Vector3(at.x,at.y,radius))
	for i in c.wood_pile.get_child_count():
		var b=c.wood_pile.get_child(i)
		for j in i:
			var a=c.wood_pile.get_child(j)
			assert(abs(a.position.y-b.position.y)>=0.079 or a.position.distance_to(b.position)>0.25)
	for area in c.branch_areas:
		if area.get_meta("kind")!=kind:continue
		var at:Vector3=area.global_position-c.ORIGIN
		assert(absf(at.y-0.21-test.surface(c,kind,at.x,at.z))<0.002)
