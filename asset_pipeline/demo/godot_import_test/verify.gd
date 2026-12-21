extends SceneTree
# Loads every demo asset, prints a structural report, then renders one composed frame to verify_shot.png
var report := []

func count(n: Node, acc: Dictionary) -> void:
	if n is MeshInstance3D and n.mesh:
		acc.meshes += 1
		for s in n.mesh.get_surface_count():
			acc.tris += n.mesh.surface_get_array_index_len(s) / 3 if n.mesh.surface_get_array_index_len(s) > 0 else n.mesh.surface_get_array_len(s) / 3
			var m = n.get_active_material(s)
			if m is BaseMaterial3D and m.albedo_texture: acc.textures += 1
	if n is Skeleton3D: acc.bones += n.get_bone_count()
	if n is AnimationPlayer:
		for a in n.get_animation_list(): acc.anims.append("%s(%.2fs,%s)" % [a, n.get_animation(a).length, "loop" if n.get_animation(a).loop_mode != Animation.LOOP_NONE else "once"])
	if n is CollisionShape3D: acc.shapes += 1
	for c in n.get_children(): count(c, acc)

func _initialize() -> void:
	var files := ["lantern_game.glb", "lantern_col.tscn", "dog.glb", "dog_LOD1.glb", "boulder_game.glb", "camper.glb", "campsite.glb"]
	for f in files:
		var res = load("res://assets/" + f)
		if res == null:
			print("FAIL ", f); continue
		var inst: Node = res.instantiate()
		var acc := {"meshes": 0, "tris": 0, "textures": 0, "bones": 0, "anims": [], "shapes": 0}
		count(inst, acc)
		print("OK   %-18s meshes=%d tris=%d textured_surfaces=%d bones=%d shapes=%d anims=%s" % [f, acc.meshes, acc.tris, acc.textures, acc.bones, acc.shapes, acc.anims])
		inst.free()
	for p in ["lantern_sprite.png", "lantern_turn.png", "dog_trot_sheet.png"]:
		var t: Texture2D = load("res://assets/" + p)
		print(("OK   " if t else "FAIL ") + p + (" %dx%d" % [t.get_width(), t.get_height()] if t else ""))
	# composed scene: campsite + animated dog + sprite sheet AnimatedSprite3D
	var root := Node3D.new(); get_root().add_child(root)
	root.add_child(load("res://assets/campsite.glb").instantiate())
	var dog: Node3D = load("res://assets/dog.glb").instantiate(); dog.position = Vector3(2.5, 0.0, 3.0); dog.rotation_degrees.y = 200; root.add_child(dog)
	var ap: AnimationPlayer = dog.find_children("*", "AnimationPlayer", true, false)[0]
	ap.play(ap.get_animation_list()[0]); ap.seek(0.3, true)
	var sf := SpriteFrames.new(); var sheet: Texture2D = load("res://assets/dog_trot_sheet.png")
	var meta = JSON.parse_string(FileAccess.get_file_as_string("res://assets/dog_trot_sheet.atlas.json"))
	for i in int(meta.cols):
		var at := AtlasTexture.new(); at.atlas = sheet; at.region = Rect2(i * meta.frame_w, 0, meta.frame_w, meta.frame_h); sf.add_frame("default", at)
	var spr := AnimatedSprite3D.new(); spr.sprite_frames = sf; spr.pixel_size = 0.012; spr.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	spr.position = Vector3(-1.5, 0.45, 4.5); spr.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y; spr.play(); root.add_child(spr)
	var cam := Camera3D.new(); cam.fov = 50; root.add_child(cam); cam.look_at_from_position(Vector3(6.5, 1.6, 9.5), Vector3(0, 1.0, 1.0)); cam.current = true
	var sun := DirectionalLight3D.new(); sun.rotation_degrees = Vector3(-25, -60, 0); sun.light_color = Color(1.0, 0.7, 0.5); sun.light_energy = 0.9; sun.shadow_enabled = true; root.add_child(sun)
	var env := WorldEnvironment.new(); env.environment = Environment.new(); env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.35, 0.36, 0.45); env.environment.ambient_light_color = Color(0.4, 0.42, 0.55); env.environment.ambient_light_energy = 0.6
	root.add_child(env)
	for i in 8: await process_frame
	var img := get_root().get_texture().get_image(); img.save_png("res://verify_shot.png"); print("shot saved ", img.get_size())
	quit()
