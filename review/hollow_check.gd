extends SceneTree
var h
var out: String
func shot(label: String, wait := 0.3) -> void:
	await create_timer(wait).timeout
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	assert(img.save_png(out.path_join(label+".png")) == OK)
func _initialize() -> void:
	out = OS.get_environment("STILL_HERE_REVIEW_DIR")
	seed(154)
	h = load("res://main.tscn").instantiate()
	root.add_child(h)
	await create_timer(1.0).timeout
	h.day = 27
	h.energy = 2
	var s = h.survival
	s.no_cues = true
	var d = h.hollow
	d.rng.seed = 13
	h.toggle_night()
	await shot("empty")
	for key in ["following","echo","shade","extra","radio","blackout","below","knock","press","return","false","quiet","pets","voice","seat","stare","lunge"]:
		d.begin(h,key)
		d.act(h,2.7 if key=="return" else 1.37 if key in d.HARD else 0.1)
		if key in ["shade","press","blackout","radio","extra","seat","lunge","return","stare"]: await shot(key,0.12)
		d.cancel(h)
		assert(d.current=="" and d.image==null)
	h.turn_seat()
	await create_timer(1.0).timeout
	d.begin(h,"mirror")
	await shot("mirror")
	d.begin(h,"rush")
	d.act(h,0.47)
	await shot("rush",0.08)
	d.cancel(h)
	h.turn_seat()
	await create_timer(1.0).timeout
	h.open_rear_window()
	await create_timer(0.8).timeout
	d.begin(h,"following")
	await shot("following")
	h.close_detail(true)
	h.open_hatch_view()
	await create_timer(1.0).timeout
	d.begin(h,"roof")
	d.act(h,1.38)
	await shot("roof",0.12)
	h.close_detail(true)
	await create_timer(0.65).timeout
	assert(d.current=="")
	h.toggle_night()
	var c = h.outdoor
	c.rng.seed = 112
	c.force_kind = "woods"
	h.stop_number += 1
	s.place.arrive()
	h.energy = 1
	c.enter(true)
	c.dusk_woods.hide_watcher()
	c.threat_limit = 999.0
	await shot("woods",1.4)
	c.fire_lit = true
	c.update_fire_visual()
	d.begin(h,"fire")
	d.act(h,1.38)
	await shot("fire",0.17)
	d.begin(h,"eyes")
	await shot("eyes")
	h.close_detail(true)
	await process_frame
	await process_frame
	assert(d.current=="")
	var count := 0
	for day in range(1,61):
		h.day = day
		h.sound.hush = 0.0
		d.schedule(h,"room")
		if d.current!="":
			assert(day>=4 or not d.current in d.HARD)
			count += 1
			d.cancel(h)
			d.schedule(h,"room")
			assert(d.current=="")
	assert(count>5 and count<=30)
	print("HOLLOW_OK events=",count)
	h.queue_free()
	await process_frame
	quit()
