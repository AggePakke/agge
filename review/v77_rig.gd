extends SceneTree
# v77b proposal check: a rigged PS1 passenger loaded from the proposal folder.
# Saves the rest pose from four sides and frames from each animation.
# RIG_GLB = path, RIG_OUT = folder, RIG_VIDEO=1 writes every frame of each
# animation (for a clip).
func _initialize(): call_deferred("run")
func load_glb(path: String) -> Node3D:
	var doc := GLTFDocument.new()
	var st := GLTFState.new()
	if doc.append_from_file(path,st) != OK: return null
	return doc.generate_scene(st)
func ps1(n: Node):
	if n is MeshInstance3D:
		var mi: MeshInstance3D = n
		for i in mi.mesh.get_surface_count():
			var src = mi.mesh.surface_get_material(i)
			var m := ShaderMaterial.new()
			m.shader = load("res://held_ps1.gdshader")
			if src is BaseMaterial3D and src.albedo_texture != null:
				m.set_shader_parameter("tex",src.albedo_texture)
				m.set_shader_parameter("use_tex",true)
			m.set_shader_parameter("snap_res",Vector2(240,180))
			m.set_shader_parameter("bands",14.0)
			m.set_shader_parameter("fill_col",Color(0.55,0.6,0.68))
			mi.set_surface_override_material(i,m)
	for c in n.get_children(): ps1(c)
var vp: SubViewport
var out := ""
var n := 0
func snap(name: String):
	await process_frame
	await RenderingServer.frame_post_draw
	vp.get_texture().get_image().save_png(out.path_join(name + ".png"))
func run():
	var path := OS.get_environment("RIG_GLB")
	out = OS.get_environment("RIG_OUT")
	var video := OS.get_environment("RIG_VIDEO") != ""
	DirAccess.make_dir_recursive_absolute(out)
	vp = SubViewport.new()
	var sc := int(OS.get_environment("RIG_SCALE")) if OS.get_environment("RIG_SCALE") != "" else 1
	vp.size = Vector2i(240,300)*sc
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color("2a2d30")
	env.environment = e
	vp.add_child(env)
	var cam := Camera3D.new()
	cam.fov = 34.0
	vp.add_child(cam)
	var model := load_glb(path)
	vp.add_child(model)
	ps1(model)
	var ap: AnimationPlayer = model.find_children("*","AnimationPlayer",true,false)[0] if model.find_children("*","AnimationPlayer",true,false).size() > 0 else null
	print("RIG anims: ",ap.get_animation_list() if ap else "none")
	var skel = model.find_children("*","Skeleton3D",true,false)
	print("RIG bones: ",skel[0].get_bone_count() if skel.size() else 0)
	var mid := Vector3(0,0.85,0)
	var dist := 4.4
	var yaws := [0.0,35.0,90.0,180.0,270.0,145.0]
	# RIG_POSE = an animation name: the turnaround shows that pose (at RIG_T s).
	var pose := OS.get_environment("RIG_POSE")
	if pose != "" and ap != null:
		ap.play(pose)
		ap.seek(float(OS.get_environment("RIG_T")) if OS.get_environment("RIG_T") != "" else 0.0,true)
		ap.pause()
		dist = 4.5
		mid = Vector3(0,0.93,0)
	for k in (6 if pose != "" else 4):
		model.rotation_degrees.y = yaws[k]
		cam.position = mid + Vector3(0,0.15,dist)
		cam.look_at(mid,Vector3.UP)
		await snap("rest_%d" % k)
	if ap == null or pose != "":
		print("RIG_DONE")
		quit(); return
	model.rotation_degrees.y = 30.0
	for an in ap.get_animation_list():
		var a: Animation = ap.get_animation(an)
		if skel.size(): skel[0].reset_bone_poses()
		ap.play(an)
		ap.pause()
		var frames := int(a.length*24.0) if video else 4
		for i in frames:
			var t: float = (float(i)/24.0) if video else a.length*float(i)/3.0
			ap.seek(minf(t,a.length),true)
			await snap(("%s_%03d" if video else "%s_%d") % [an,i])
	print("RIG_DONE")
	quit()
