extends SceneTree
var g
var hp
var out := OS.get_environment("STILL_HERE_REVIEW_DIR")
func shot(id:String):
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join(id+".png"))
	print(id)
func _initialize():
	call_deferred("run")
func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	await create_timer(0.7).timeout
	g.start_intro(true)
	hp=g.house
	hp.immortal=true
	var film=hp.film
	if "--check-skip" in OS.get_cmdline_user_args():
		await create_timer(1.2).timeout
		assert(hp.phase=="broadcast")
		var skip=InputEventKey.new()
		skip.keycode=KEY_ESCAPE
		skip.pressed=true
		root.push_input(skip)
		assert(hp.phase=="look" and hp.clock==15)
		await create_timer(0.5).timeout
		assert(hp.clock<15 and hp.clock>13 and hp.layer.visible)
		await shot("skipped")
		print("SKIP_OK")
		quit()
		return
	for target in [1.3,5.0,12.0,20.0,24.8]:
		while film.time<target: await process_frame
		print("VIDEO ",film.playback_time)
		assert(film.playback_time>target-1.6)
		await shot("tv"+str(int(target)))
	while film.off<0: await process_frame
	assert(film.time>25.0 and film.time<27.0)
	assert(not film.screen.visible and film.glow.light_energy==0 and film.sub.text.is_empty())
	print("TV_OFF ",film.time)
	for index in 6:
		await RenderingServer.frame_post_draw
		var img = root.get_texture().get_image()
		var center = img.get_pixel(img.get_width()/2,img.get_height()/2)
		print("OFF_FRAME ",index," ",center)
		if index==0 or index==4: img.save_png(out.path_join("off%d.png"%index))
		assert(center.get_luminance()<0.85)
		if index>=3: assert(center.get_luminance()<0.32)
	for t in [2.4,3.44,4.0,11.0,19.0]:
		while film.time-film.off<t: await process_frame
		await shot("table"+str(t))
		assert(hp.phase=="broadcast")
	while hp.phase=="broadcast": await process_frame
	assert(hp.phase=="look" and hp.clock>14.5)
	await create_timer(0.38).timeout
	await shot("look")
	hp.clock=0.01
	await create_timer(0.48).timeout
	assert(hp.phase=="breach")
	await shot("breach")
	await create_timer(1.45).timeout
	assert(hp.phase=="pack" and hp.clock>98)
	hp.finish(true)
	await create_timer(0.44).timeout
	await shot("exit")
	await create_timer(4.0).timeout
	assert(not g.intro_active)
	await shot("cal")
	var d=preload("res://diary.gd").new()
	d.open(g)
	for button in d.find_children("*","Button",true,false):
		if button.text=="Field notes": button.pressed.emit()
	assert(d.reading_notes)
	var book=d.get_child(-1)
	assert(book.visible)
	for i in 8:
		book.show_page(i)
		await create_timer(0.29).timeout
		await shot("book"+str(i))
	var event=InputEventKey.new()
	event.keycode=KEY_ESCAPE
	event.pressed=true
	root.push_input(event)
	await process_frame
	assert(d.visible and not d.reading_notes)
	d.close()
	var state=weakref(g.survival)
	g.queue_free()
	await process_frame
	await process_frame
	assert(state.get_ref()==null)
	print("PROLOGUE_OK")
	quit()
