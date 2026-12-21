extends SceneTree
var g
var out := OS.get_environment("STILL_HERE_REVIEW_DIR")
func _initialize():
	call_deferred("run")
func shot(id:String,delay:=0.55):
	await create_timer(delay).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join(id+".png"))
	print(id)
func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	await create_timer(1).timeout
	for day in range(1,65): assert(not g.pines.broadcast(day).is_empty())
	var s=g.survival
	s.no_cues=true
	g.day=3
	g.stop_number=0
	s.run_salt=0
	g.has_dog=true
	g.has_cat=true
	s.seasons.weather="clear"
	g.energy=4
	g.update_status()
	g.message.text=""
	g.v4.cat.show()
	g.v4.dog.show()
	var c=g.outdoor
	for kind in ["lake"]:
		c.force_kind=kind
		s.place.kind=kind
		s.place.stop=g.stop_number
		c.set_up()
		await shot(kind,1.15)
		if kind=="lake":
			c.rod.reparent(c.camera,false)
			c.end_fishing()
			assert(c.rod.get_parent()==c.root)
		g.close_detail(true)
		await process_frame
	g.turn_seat()
	s.seasons.winter=true
	s.warmth=30
	await shot("ice",1.2)
	s.story.car_card()
	await shot("car",1.0)
	assert(g.pines.page.get_global_rect().encloses(s.card_choices.get_global_rect()))
	assert(g.pines.page.get_global_rect().encloses(s.card_body.get_global_rect()))
	print("layout ",s.card_body.get_parent().size," ",s.card_choices.get_global_rect())
	s.hide_card()
	assert(s.card_body.custom_minimum_size.x==900 and s.card_title.get_parent().position==Vector2(190,74))
	s.seasons.first_snow_pending=true
	s.seasons.first_snow_card()
	await shot("snow",1.0)
	assert(g.pines.page.get_global_rect().encloses(s.card_choices.get_global_rect()))
	assert(g.pines.page.get_global_rect().encloses(s.card_body.get_global_rect()))
	print("layout ",s.card_body.get_parent().size," ",s.card_choices.get_global_rect())
	s.hide_card()
	assert(s.card_body.custom_minimum_size.x==900 and s.card_title.get_parent().position==Vector2(190,74))
	s.goals.start_final()
	await shot("island",1.0)
	print("layout ",s.card_body.get_parent().size," ",s.card_choices.get_global_rect())
	s.hide_card()
	assert(s.card_body.custom_minimum_size.x==900 and s.card_title.get_parent().position==Vector2(190,74))
	s.end_run("The cold got in.")
	await shot("end",0.7)
	await shot("report",2.4)
	var state=weakref(s)
	s=null
	g.queue_free()
	await process_frame
	await process_frame
	assert(state.get_ref()==null)
	print("PINES_OK")
	quit()
