extends SceneTree
var g
var dir:=OS.get_environment("STILL_HERE_REVIEW_DIR")
func _initialize():
	call_deferred("run")
func shot(label:String):
	await create_timer(.62).timeout
	await RenderingServer.frame_post_draw
	assert(root.get_texture().get_image().save_png(dir.path_join(label+".png"))==OK)
	print(label)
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
	g.mouse_seen=false
	var c=g.outdoor
	for pair in [["lake","Dock"],["house","Farmhouse"],["mountains","Creek"],["woods","Game trail"]]:
		c.force_kind=pair[0]
		s.place.kind=pair[0]
		s.seasons.weather="clear"
		g.update_status()
		s.place.set_windshield()
		await create_timer(.35).timeout
		c.set_up()
		await create_timer(1.3).timeout
		await shot(pair[0])
		if pair[0]=="house":
			c.dusk_woods.window_time=2.1
			await shot("visitor")
		await c.walk_to(pair[1])
		assert(c.station==pair[1])
		await shot(pair[1].replace(" ",""))
		if pair[0]=="lake":
			s.seasons.weather="storm"
			await shot("rain")
			s.seasons.weather="clear"
			s.seasons.winter=true
			await shot("ice")
			await shot("ice_later")
			s.seasons.winter=false
		g.close_detail(true)
		await create_timer(.48).timeout
	print("PLACES_OK")
	quit()
