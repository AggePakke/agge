extends SceneTree
var dir:=OS.get_environment("STILL_HERE_REVIEW_DIR")
var g
func _initialize():
	call_deferred("run")
func shot(label:String):
	await create_timer(.48).timeout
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
	var pot=s.gear.area_for("Pot")
	pot.show()
	g.look_view("stove",Vector3(.34,1.97,-.84),pot.global_position,43)
	await shot("before")
	g.anims.pot_steam()
	await shot("gas")
	assert(pot.has_node("Simmer"))
	await create_timer(4.6).timeout
	assert(not pot.has_node("Simmer"))
	await shot("after")
	g.close_detail(true)
	g.clear_choices()
	var c=g.outdoor
	c.force_kind="lake"
	s.place.kind="lake"
	s.seasons.weather="clear"
	g.update_status()
	s.place.set_windshield()
	await create_timer(.35).timeout
	c.set_up()
	await create_timer(1.3).timeout
	for j in 5:
		c.pick_camp_variant(j)
		await shot("site"+str(c.camp_variant))
	for energy in [6,3,1]:
		g.energy=energy
		c.light_camp()
		await shot("sky"+str(energy))
	g.night=true
	c.light_camp()
	await shot("moon")
	c.fire_lit=true
	c.update_fire_visual()
	await shot("fire")
	print("FEATURES_OK")
	quit()
