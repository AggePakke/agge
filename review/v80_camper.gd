extends SceneTree
# v80 proposal check: every passenger standing in the aisle and sitting on the
# sofa of the real camper, drawn by the game's own lights. For each figure:
# stand, sit (the player's own view) and a close view of the sofa.
# CAST_DIR = folder with the .glb files, CAST_OUT = pictures, CAST_ONLY = a,b.
const NAMES := ["lenny","billy","thin_man","leopard_lady","mechanic","grandma","bodybuilder","hunter","beanie_kid","goth","biker","asha","trucker","mira","older_man","nurse","teen"]
const SOFA_EDGE := Vector3(-0.62,0.0,-1.22)      # on the floor under the front edge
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
func shot(path: String):
	await create_timer(0.35).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(path)
func run():
	var dir := OS.get_environment("CAST_DIR")
	var out := OS.get_environment("CAST_OUT")
	var only := OS.get_environment("CAST_ONLY").split(",",false)
	DirAccess.make_dir_recursive_absolute(out)
	g = load("res://main.tscn").instantiate(); root.add_child(g)
	await create_timer(1.5).timeout
	if g.looking_forward: g.turn_seat()
	await create_timer(1.0).timeout
	if g.get("companion") != null: g.companion.visible = false
	var own: Camera3D = g.world.get_viewport().get_camera_3d()
	var close := Camera3D.new(); g.world.add_child(close)
	close.fov = 60.0
	close.look_at_from_position(Vector3(0.95,1.75,0.35),Vector3(-0.75,1.15,-1.25))
	for who in (only if only.size() else PackedStringArray(NAMES)):
		var p := load_glb(dir.path_join("%s.glb" % who))
		g.world.add_child(p); nearest(p)
		var ap: AnimationPlayer = p.find_children("*","AnimationPlayer",true,false)[0]
		p.position = Vector3(0.15,0.0,-0.9); p.rotation_degrees.y = -4.0
		ap.play("Idle-loop"); ap.advance(0.3)
		await shot(out.path_join("%s_stand.png" % who))
		p.position = SOFA_EDGE; p.rotation_degrees.y = 90.0
		ap.play("Sit-loop"); ap.advance(0.6)
		await shot(out.path_join("%s_sit.png" % who))
		close.make_current()
		await shot(out.path_join("%s_close.png" % who))
		own.make_current()
		p.queue_free()
	print("V80_DONE")
	quit()
