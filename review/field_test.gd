extends SceneTree
var g
var dir:=OS.get_environment("STILL_HERE_REVIEW_DIR")
var hits:={}
func _initialize():
	call_deferred("run")
func shot(id:String):
	await process_frame
	await RenderingServer.frame_post_draw
	var im=root.get_texture().get_image()
	assert(im.save_png(dir.path_join(id+".png"))==OK)
	print("SHOT ",id)
func clearance(c,k):
	var items:Array=[]
	for tree in c.grove.sprites:
		if tree.visible and tree.get_parent().visible and "tree" in str(tree.get_meta("plant","")):
			items.append([tree,.24])
	for item in c.approach.root.get_children():
		if item is MeshInstance3D and item.position.y>.22: items.append([item,.16])
	items.append([c.approach.cal_sign,.49])
	items.append([c.approach.trail_sign,.96])
	assert(c.approach.trail_faces[k].visible)
	for i in 161:
		var inv:Transform3D=c.approach.at(i/160.).affine_inverse()
		for item in items:
			var p:Vector3=inv*item[0].global_position
			var radius:float=item[1]
			if absf(p.x)>2.1+radius or p.z>5.56+radius or p.z< -4.55-radius: continue
			if not hits.has(item[0]):
				hits[item[0]]=true
				print("CLEARANCE ",k," ",i," ",item[0].get_parent().name," ",item[0].position)
func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	await create_timer(1.).timeout
	var s=g.survival
	s.no_cues=true
	s.run_salt=7193
	s.seasons.winter_day=20
	g.mouse_seen=false
	g.stop_number=0
	s.place.stop=0
	var c=g.outdoor
	var road=g.v4.highway
	for sample in [["lake",6,"clear","dawn"],["mountains",1,"clear","dusk"],["house",4,"clear","house"],["woods",3,"fog","fog"],["woods",1,"clear","night"],["lake",4,"clear","snow"]]:
		var k:String=sample[0]
		var key:String=sample[3]
		g.day=23 if key=="snow" else 8
		s.seasons.winter=key=="snow"
		s.seasons.weather=sample[2]
		g.energy=sample[1]
		if key=="night":
			g.toggle_night()
			s.current_event="vandrere"
			g.event_active=true
			await create_timer(2.7).timeout
			assert(g.nightfall.active)
			await shot("night")
			s.current_event=""
			g.event_active=false
			g.toggle_night()
			await create_timer(.4).timeout
			continue
		c.force_kind=k
		s.place.kind=k
		g.update_status()
		s.place.set_windshield()
		await create_timer(.31).timeout
		c.set_up()
		await create_timer(1.34).timeout
		clearance(c,k)
		for w in c.wildlife: w.hide()
		await shot(key)
		if key in ["dawn","dusk","snow"]:
			var n:=0 if key=="dawn" else (1 if key=="dusk" else 2)
			var w:Sprite3D=c.wildlife[n]
			preload("res://verge.gd").animal(c,w,Vector3(-1.6,0,7.1))
			assert(w.visible)
			await create_timer(.48).timeout
			await shot("animal"+str(n))
			print("VISIBLE ",n," ",w.position," ",w.is_visible_in_tree()," ",w.layers," ",g.camera.unproject_position(w.global_position)," ",w.modulate," ",w.texture.resource_path)
		g.close_detail(true)
		await create_timer(.4).timeout
	g.night=false
	print("MATRIX_DONE ",hits.size())
	assert(hits.is_empty())
	quit()
