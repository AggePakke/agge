extends SceneTree
var dir:=OS.get_environment("STILL_HERE_REVIEW_DIR")
func _initialize():
	call_deferred("run")
func run():
	var g=load("res://main.tscn").instantiate()
	root.add_child(g)
	await create_timer(1.).timeout
	var s=g.survival
	g.has_dog=true
	g.has_cat=true
	g.v4.dog.visible=true
	g.v4.cat.visible=true
	g.v4.cat.get_child(0).texture.get_image().save_png(dir.path_join("cat.png"))
	s.no_cues=true
	var sheet:=Image.create(480,224,false,Image.FORMAT_RGBA8)
	sheet.fill(Color("72736b"))
	for i in [2]:
		var p=s.person(i)
		p.wound=""
		p.trust=60
		p.bitten=false
		p.infection=0
		var img:Image=s.visitor_texture(p).get_image()
		if i<8: assert(img.get_height()==224)
		if i<8: sheet.blend_rect(img,Rect2i(0,0,img.get_width(),111),Vector2i(i%4*120+(120-img.get_width())/2,i/4*112))
		s.passenger=p
		s.passenger.aboard=2
		s.passenger.liar=false
		s.set_seat()
		assert(s.tess_demo.visible)
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(dir.path_join("seat%d.png"%i))
		g.open_passenger_view()
		await create_timer(.48).timeout
		assert(g.detail_mode=="passenger")
		var head:Vector2=g.camera.unproject_position(s.tess_demo.head.global_position)
		print("HEAD ",i," ",head)
		assert(head.y>68 and head.y<200)
		root.get_texture().get_image().save_png(dir.path_join("portrait%d.png"%i))
		for j in 35:
			await create_timer(.09).timeout
			root.get_texture().get_image().save_jpg(dir.path_join("motion%d.jpg"%j),.94)
		root.get_texture().get_image().save_png(dir.path_join("turn.png"))
		g.close_detail(true)
		g.clear_choices()
		await create_timer(.32).timeout
	g.toggle_night()
	await create_timer(.7).timeout
	root.get_texture().get_image().save_png(dir.path_join("night.png"))
	g.toggle_night()
	s.passenger=s.person(0)
	s.passenger.trust=60
	s.set_seat()
	assert(not s.tess_demo.visible and g.companion.get_child(0).visible)
	sheet.resize(960,448,Image.INTERPOLATE_NEAREST)
	sheet.save_png(dir.path_join("cast.png"))
	print("CAST_OK")
	quit()
