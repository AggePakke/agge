extends SceneTree
# v79/v80 proposal check: all rigged passengers in the engine, playing their
# clips. Loaded from a folder outside the game; nothing is added to it.
# CAST_DIR = folder with .glb files, CAST_OUT = folder for stills.
# Run with --write-movie for a video.
const NAMES := ["lenny","billy","thin_man","leopard_lady","mechanic","grandma","bodybuilder","hunter","beanie_kid","goth","biker","asha","trucker","mira","older_man","nurse","teen"]
const CLIPS := ["Idle-loop","Wave","WarmHands-loop","Sit-loop"]
var players: Array[AnimationPlayer] = []
var figures: Array[Node3D] = []
func _initialize(): call_deferred("run")
func load_glb(path: String) -> Node3D:
	var doc := GLTFDocument.new()
	var st := GLTFState.new()
	if doc.append_from_file(path,st) != OK: return null
	return doc.generate_scene(st)
func soften(n: Node):
	if n is MeshInstance3D:
		for i in n.mesh.get_surface_count():
			var c: BaseMaterial3D = n.mesh.surface_get_material(i).duplicate()
			c.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
			c.roughness = 1.0
			c.metallic_specular = 0.1
			n.set_surface_override_material(i,c)
	for c in n.get_children(): soften(c)
func run():
	var dir := OS.get_environment("CAST_DIR")
	var out := OS.get_environment("CAST_OUT")
	DirAccess.make_dir_recursive_absolute(out)
	var world := Node3D.new()
	root.add_child(world)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color("4a5157")
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color("aab4bd")
	env.environment.ambient_light_energy = 0.9
	world.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-38,32,0)
	sun.light_energy = 1.1
	world.add_child(sun)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 6.35
	cam.position = Vector3(0,0,12)
	world.add_child(cam)
	for i in NAMES.size():
		var f := load_glb(dir.path_join(NAMES[i] + ".glb"))
		if f == null:
			push_error("cannot load " + NAMES[i]); quit(1); return
		soften(f)
		world.add_child(f)
		f.position = Vector3((i % 9 - 4.0 + (0.5 if i > 8 else 0.0)) * 1.22,0.28 - floorf(i / 9.0) * 3.0,0)
		var ap: AnimationPlayer = f.find_children("*","AnimationPlayer",true,false)[0]
		var skel: Skeleton3D = f.find_children("*","Skeleton3D",true,false)[0]
		var missing := CLIPS.filter(func(c): return not ap.has_animation(c))
		print("CAST %s bones %d clips %s missing %s" % [NAMES[i],skel.get_bone_count(),ap.get_animation_list(),missing])
		# a piece of the camper's sofa, shown while they sit
		var sofa := Node3D.new(); sofa.name = "Sofa"; sofa.visible = false; f.add_child(sofa)
		for part in [[Vector3(0.96,0.18,0.6),Vector3(0,0.71,-0.30),"8a6420"],[Vector3(0.9,0.62,0.55),Vector3(0,0.31,-0.31),"5a2c17"]]:
			var box := MeshInstance3D.new(); box.mesh = BoxMesh.new(); box.mesh.size = part[0]; box.position = part[1]
			var mat := StandardMaterial3D.new(); mat.albedo_color = Color(part[2]); mat.roughness = 1.0
			box.material_override = mat; sofa.add_child(box)
		players.append(ap)
		figures.append(f)
	for clip in CLIPS:
		for ap in players:
			ap.play(clip)
		for f in figures: f.get_node("Sofa").visible = clip == "Sit-loop"
		var t := 0.0
		var length := 5.0 if clip != "Wave" else players[0].get_animation(clip).length
		var shot := false
		while t < length:
			await process_frame
			t += 1.0 / 24.0
			# a slow turn, so every side is seen while moving
			for f in figures:
				f.rotation_degrees.y = sin(t / length * TAU) * 65.0 if clip != "Idle-loop" else t / length * 360.0
			if not shot and t > length * 0.42:
				shot = true
				await RenderingServer.frame_post_draw
				root.get_texture().get_image().save_png(out.path_join("%s.png" % clip))
	print("CAST_DONE")
	quit()
