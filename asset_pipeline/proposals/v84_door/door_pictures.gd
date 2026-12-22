extends SceneTree
# Stand-in door pictures: each approved 3D figure photographed from the front
# at the size of the painted visitors (224 px tall, transparent). Codex
# replaces them with painted sprites under the same names.
#   godot --path . --script <this file>   (env OUT = folder for the pictures)
const NAMES := ["lenny","billy","thin_man","leopard_lady","mechanic","grandma","bodybuilder","hunter","beanie_kid","goth","biker","nurse","duck","mask","drowned","grin"]
func _initialize() -> void:
	call_deferred("run")
func run() -> void:
	var out := OS.get_environment("OUT")
	for n in NAMES:
		var vp := SubViewport.new()
		vp.size = Vector2i(240,240)
		vp.transparent_bg = true
		vp.own_world_3d = true
		vp.msaa_3d = Viewport.MSAA_DISABLED
		vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		root.add_child(vp)
		var env := WorldEnvironment.new()
		env.environment = Environment.new()
		env.environment.background_mode = Environment.BG_COLOR
		env.environment.background_color = Color(0,0,0,0)
		env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		env.environment.ambient_light_color = Color("c8ccd0")
		env.environment.ambient_light_energy = 0.62
		vp.add_child(env)
		var key := DirectionalLight3D.new()
		key.rotation_degrees = Vector3(-38,-34,0)
		key.light_energy = 0.75
		vp.add_child(key)
		var fig: Node3D = load("res://models/cast/%s.glb" % n).instantiate()
		vp.add_child(fig)
		for m in fig.find_children("*","MeshInstance3D",true,false):
			for i in m.mesh.get_surface_count():
				var c: BaseMaterial3D = m.mesh.surface_get_material(i).duplicate()
				c.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
				c.roughness = 1.0
				c.metallic_specular = 0.0
				m.set_surface_override_material(i,c)
		var player: AnimationPlayer = fig.find_children("*","AnimationPlayer",true,false)[0]
		var clip := "Idle" if player.has_animation("Idle") else player.get_animation_list()[0]
		player.play(clip)
		player.seek(0.4,true)
		player.pause()
		var cam := Camera3D.new()
		cam.projection = Camera3D.PROJECTION_ORTHOGONAL
		cam.position = Vector3(0,1.25,4)
		cam.size = 2.75
		vp.add_child(cam)
		cam.current = true
		for k in 4: await process_frame
		await RenderingServer.frame_post_draw
		var used := vp.get_texture().get_image().get_used_rect()
		# Second photo at the exact scale: 222 px head to heel.
		cam.position.y += (120.0 - (used.position.y + used.size.y*0.5))*cam.size/240.0
		cam.position.x += ((used.position.x + used.size.x*0.5) - 120.0)*cam.size/240.0
		cam.size *= used.size.y/221.0
		for k in 3: await process_frame
		await RenderingServer.frame_post_draw
		var img := vp.get_texture().get_image()
		img.convert(Image.FORMAT_RGBA8)
		for y in img.get_height():
			for x in img.get_width():
				var c := img.get_pixel(x,y)
				img.set_pixel(x,y,Color(c.r,c.g,c.b,1.0) if c.a > 0.5 else Color(0,0,0,0))
		used = img.get_used_rect()
		var cut := Image.create(used.size.x+2,224,false,Image.FORMAT_RGBA8)
		cut.blit_rect(img,used,Vector2i(1,223-used.size.y))
		cut.save_png(out.path_join("passenger_%s.png" % n))
		print("DOOR ",n," ",cut.get_size()," clip ",clip," of ",player.get_animation_list())
		vp.queue_free()
	quit()
