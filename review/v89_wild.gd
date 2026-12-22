extends SceneTree
# v89 check: the animals around the camp. ONLY=fox,moose,crow,wolf,road,sight,beast
#   STILL_HERE_REVIEW_DIR = folder for pictures. FILM=1: run with --write-movie.
var g
var o
var dir := OS.get_environment("STILL_HERE_REVIEW_DIR")
var only := OS.get_environment("ONLY").split(",",false)
var bad := 0
func _initialize() -> void: call_deferred("run")
func shot(name: String) -> void:
	if DisplayServer.get_name() == "headless": return
	await RenderingServer.frame_post_draw
	if dir != "": root.get_texture().get_image().save_png(dir.path_join(name+".png"))
func say(ok: bool, text: String) -> void:
	print("AT ",Engine.get_frames_drawn()," ",text)
	if not ok: bad += 1
	print("WILD ","ok  " if ok else "FAIL ",text)
func want(what: String) -> bool: return only.is_empty() or what in only
func wait(s: float) -> void: await create_timer(s).timeout
# Is any bone inside a heap of dry branches?
func through(one: Node3D, _kind: String) -> bool:
	var b: Skeleton3D = one.bones
	for area in o.branch_areas:
		if area.get_meta("kind") != o.kind or not area.visible: continue
		for i in b.get_bone_count():
			var p: Vector3 = b.global_transform*b.get_bone_global_pose(i).origin
			if absf(p.x-area.global_position.x) < 0.42 and absf(p.z-area.global_position.z) < 0.12 and p.y < area.global_position.y+0.2: return true
	return false
func run() -> void:
	g = load("res://main.tscn").instantiate()
	root.add_child(g)
	await wait(1.0)
	g.survival.no_cues = true
	g.day = 6
	g.energy = 4
	o = g.outdoor
	var site := {"fox":"woods","moose":"lake","crow":"house","wolf":"mountains"}
	for kind in ["fox","moose","crow","wolf"]:
		if not want(kind): continue
		o.force_kind = site[kind]
		o.enter(true)
		await wait(1.6)
		o.fauna.hide_all()
		var there := false
		var inside := 0
		for i in 6:
			there = o.fauna.show(kind)
			if there: break
		say(there,"%s has a place at the %s" % [kind,o.kind])
		if not there: continue
		# Turn the head to it so the picture shows it.
		var one: Node3D = o.fauna.out[0].node
		o.set_process(false)
		for i in 5:
			for k in 20:
				await process_frame
				o.fauna.tick(root.get_process_delta_time())
				if through(one,kind): inside += 1
				o.camera.look_at(one.global_position+Vector3(0,0.5,0))
				o.camera.fov = 26.0 if kind in ["fox","crow"] else 40.0
			await shot("%s_%d" % [kind,i])
		o.fauna.spook(true)
		for i in 2:
			for k in 28:
				await process_frame
				o.fauna.tick(root.get_process_delta_time())
			if is_instance_valid(one) and one.visible: o.camera.look_at(one.global_position+Vector3(0,0.5,0))
			await shot("%s_go%d" % [kind,i])
		for k in 900:
			await process_frame
			o.fauna.tick(root.get_process_delta_time()*3.0)
			if o.fauna.out.is_empty(): break
		say(o.fauna.out.is_empty(),"%s is gone after a noise" % kind)
		say(inside == 0,"%s kept out of the firewood (%d frames inside)" % [kind,inside])
		o.set_process(true)
		g.close_detail(true)
		await wait(0.6)
	if want("beast"):
		o.force_kind = "woods"
		o.enter(true)
		await wait(1.4)
		o.force_beast = "wolf"
		o.release_zombie()
		for i in 4:
			await wait(2.2)
			await shot("beast_%d" % i)
		print("WILD cam ",o.camera.position," ",o.camera.global_position," wolf yaw ",rad_to_deg(o.beast.rotation.y)," head ",o.beast.eye())
		say(o.beast.kind == "wolf" and o.beast.position.z < 9.0,"the wolf comes at %s %s" % [o.beast.position,o.beast.clip])
		o.threat_over(false)
		await wait(1.0)
		await shot("beast_4")
	print("WILD_OK" if bad == 0 else "WILD_FAIL %d" % bad)
	quit(0 if bad == 0 else 1)
