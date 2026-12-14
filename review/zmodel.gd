extends SceneTree
# v54 review: the zombie model up close, all three variants.
var g
func shot(name: String, wait: float = 0.4) -> void:
	await create_timer(wait).timeout
	await RenderingServer.frame_post_draw
	g.get_viewport().get_texture().get_image().save_png(OS.get_environment("STILL_HERE_REVIEW_DIR") + "/" + name + ".png")
func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(OS.get_environment("STILL_HERE_REVIEW_DIR"))
	g = load("res://main.tscn").instantiate()
	root.add_child(g)
	await create_timer(0.8).timeout
	var kit = g.scares()
	var light := OmniLight3D.new()
	light.position = Vector3(0.6,2.0,1.6)
	light.light_energy = 1.6
	light.omni_range = 4.0
	g.world.add_child(light)
	g.companion.visible = false
	var cam: Camera3D = g.camera
	for v in 3:
		kit.rng.seed = 100
		var parts: Dictionary = kit.figure(g.world)
		var rootn: Node3D = parts.holder
		# rebuild with the chosen variant
		rootn.queue_free()
		kit.holder = Node3D.new()
		g.world.add_child(kit.holder)
		var model = preload("res://zombie_model.gd").new(kit)
		parts = model.build(v)
		kit.holder.add_child(parts.root)
		rootn = kit.holder
		rootn.position = Vector3(0.1,0,1.2)
		rootn.rotation_degrees.y = 160
		parts.arm_l.rotation_degrees.x = 70
		parts.arm_r.rotation_degrees.x = 85
		parts.fore_r.rotation_degrees.x = 20
		parts.jaw.rotation_degrees.x = 22
		cam.position = Vector3(0.1,1.6,2.6)
		cam.rotation_degrees = Vector3(-8,0,0)
		cam.fov = 50
		await shot("z%d_body" % v)
		cam.position = Vector3(0.05,1.92,1.85)
		cam.rotation_degrees = Vector3(-3,0,0)
		cam.fov = 30
		await shot("z%d_face" % v)
		rootn.queue_free()
		await create_timer(0.2).timeout
	print("ZMODEL_OK")
	quit()
