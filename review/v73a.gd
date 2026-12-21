extends SceneTree
# v73a: the passenger sits clear of the jug and table on the bench, every
# roster person, from the normal arrival view and the passenger view.
var g
var dir := ""
func shot(n):
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	if dir != "": root.get_texture().get_image().save_png(dir.path_join(n+".png"))
func _initialize():
	create_timer(240.0).timeout.connect(func(): print("V73A_TIMEOUT"); quit(1))
	call_deferred("run")
func run():
	dir = OS.get_environment("STILL_HERE_REVIEW_DIR")
	if dir != "": DirAccess.make_dir_recursive_absolute(dir)
	g = load("res://main.tscn").instantiate(); root.add_child(g)
	await create_timer(1.0).timeout
	var s = g.survival
	var only := OS.get_environment("V73_ONLY")
	var bad := 0
	for i in s.ROSTER.size():
		if only != "" and str(i) != only: continue
		s.passenger = s.person(i)
		s.passenger.aboard = 2
		s.passenger.trust = 60
		s.passenger.liar = false
		s.passenger.infection = 0
		s.passenger.bitten = false
		s.set_seat()
		await create_timer(0.3).timeout
		await shot("p%d_%s" % [i,str(s.passenger.name).to_lower()])
		var pr := screen_rect_sprite(g.companion.get_child(0))
		var jr := screen_rect_box(Vector3(-1.55,1.33,0.04),Vector3(0.50,0.58,0.46))
		var cut := pr.intersection(jr)
		if cut.get_area() > 0.0:
			print("V73A_HIDDEN ",s.passenger.name," by the jug ",snappedf(cut.get_area()/pr.get_area(),0.01)); bad += 1
	# Their things on the table: packed at low trust, a keepsake at high trust.
	for i in [8,0,3]:
		for tr in [20,45,80]:
			s.passenger = s.person(i)
			s.passenger.aboard = 2
			s.passenger.trust = tr
			s.passenger.liar = false
			s.passenger.infection = 0
			s.passenger.bitten = false
			s.set_seat()
			await create_timer(0.3).timeout
			await shot("t%d_%d" % [i,tr])
			var st: String = g.company.state_now()
			var want := "packed" if tr < 30 else ("settled" if tr >= 60 else "")
			if st != want or g.company.bedroll.visible != (want == "packed") or g.company.keepsake.visible != (want == "settled"):
				print("V73A_THINGS wrong ",i," ",tr," ",st); bad += 1
			var line: String = g.company.evening_line()
			print("V73A evening ",tr,": ",line," | ",g.message.text)
	print("V73A_OK" if bad == 0 else "V73A_FAIL")
	quit(0)

func screen_rect_box(c: Vector3, size: Vector3) -> Rect2:
	var cam: Camera3D = g.camera
	var r := Rect2(cam.unproject_position(c),Vector2.ZERO)
	for dx in [-0.5,0.5]:
		for dy in [-0.5,0.5]:
			for dz in [-0.5,0.5]:
				r = r.expand(cam.unproject_position(c+Vector3(dx*size.x,dy*size.y,dz*size.z)))
	return r
func screen_rect_sprite(sp: Sprite3D) -> Rect2:
	var img := sp.texture.get_image()
	if img.is_compressed(): img.decompress()
	var u := img.get_used_rect()
	var px := sp.pixel_size
	var w := sp.texture.get_width()*px
	var h := sp.texture.get_height()*px
	var x0 := u.position.x*px - w*0.5
	var x1 := x0 + u.size.x*px
	var y1 := h*0.5 - u.position.y*px
	var y0 := y1 - u.size.y*px
	var c := sp.global_position
	return screen_rect_box(c+Vector3((x0+x1)*0.5,(y0+y1)*0.5,0),Vector3(x1-x0,y1-y0,0.001))
