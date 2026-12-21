extends SceneTree
# v77 proposal preview: a PS1 sprite-loft passenger standing in the camper
# aisle, and the lantern model on the table, drawn by the game's own lights.
# Loaded straight from the proposal folder; nothing is added to the game.
var g
func _initialize(): call_deferred("run")
func load_glb(path: String) -> Node3D:
	var doc := GLTFDocument.new()
	var st := GLTFState.new()
	if doc.append_from_file(path,st) != OK: return null
	return doc.generate_scene(st)
func nearest(n: Node):
	if n is MeshInstance3D:
		for i in n.mesh.get_surface_count():
			var m = n.mesh.surface_get_material(i)
			if m is BaseMaterial3D:
				var c: BaseMaterial3D = m.duplicate()
				c.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
				c.roughness = 1.0
				c.metallic_specular = 0.15
				n.set_surface_override_material(i,c)
	for c in n.get_children(): nearest(c)
func run():
	var dir := OS.get_environment("PS1_DIR")
	var out := OS.get_environment("PS1_OUT")
	DirAccess.make_dir_recursive_absolute(out)
	g = load("res://main.tscn").instantiate(); root.add_child(g)
	await create_timer(1.5).timeout
	if g.looking_forward: g.turn_seat()
	await create_timer(1.0).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join("camper_before.png"))
	var who := OS.get_environment("PS1_WHO")
	if who == "": who = "mira"
	var rigged := OS.get_environment("PS1_RIG") != ""
	var file := OS.get_environment("PS1_FILE")
	if file == "": file = ("rigged_%s.glb" if rigged else "person_%s.glb") % who
	var p := load_glb(dir.path_join(file))
	g.world.add_child(p)
	nearest(p)
	p.position = Vector3(0.15,0.0,-0.9)
	p.rotation_degrees.y = -12.0
	if OS.get_environment("PS1_SCALE") != "":
		p.scale = Vector3.ONE*float(OS.get_environment("PS1_SCALE"))
	var ap: AnimationPlayer = null
	if rigged:
		ap = p.find_children("*","AnimationPlayer",true,false)[0]
		var sit := OS.get_environment("PS1_SIT")
		if sit != "":
			# On the bench where the passenger sits, turned to the aisle.
			var v := sit.split_floats(",")
			p.position = Vector3(v[0],v[1],v[2])
			p.rotation_degrees.y = v[3]
			if g.get("companion") != null: g.companion.visible = false
			ap.play("Sit-loop")
		else:
			ap.play("WarmHands-loop")
	var lan := load_glb(dir.path_join("item_lantern.glb"))
	if lan == null: lan = load_glb(dir.path_join("../out/item_lantern.glb"))
	if lan != null:
		g.world.add_child(lan)
		nearest(lan)
		lan.position = Vector3(-0.95,0.78,-1.25)
	await create_timer(0.6).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join("camper_%s.png" % who))
	if not g.night: g.toggle_night()
	await create_timer(0.8).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join("camper_%s_night.png" % who))
	print("PS1C_DONE")
	quit()
