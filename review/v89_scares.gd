extends SceneTree
# v89 check: the night's figures. ONLY = one or more of: shadow_dead, shadow_someone, shadow_wolf,
# shadow_moose, hang, mirror, hands, slam, peek_eye, peek_far, double, inside, window, glass, match,
# closer, hollow_<name>. A picture every EVERY seconds (0.5) while it runs.
var g
var dir := OS.get_environment("STILL_HERE_REVIEW_DIR")
var bad := 0
var name_now := ""
var count := 0
var clock := 0.0
var every := 0.5
var solid := ""
func _initialize() -> void: call_deferred("run")
func _process(delta: float) -> bool:
	if name_now == "": return false
	clock -= delta
	check()
	if clock <= 0.0:
		clock = every
		if dir != "": root.get_texture().get_image().save_png(dir.path_join("%s_%02d.png" % [name_now,count]))
		count += 1
	return false
# No bone of a figure outside may be inside the camper, or the other way round.
func check() -> void:
	for sk in g.world.find_children("*","Skeleton3D",true,false):
		if not sk.is_visible_in_tree(): continue
		var mesh: Array = sk.find_children("*","MeshInstance3D",true,false)
		if mesh.is_empty() or mesh[0].cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY: continue
		var lo := INF
		var hi := -INF
		for b in sk.get_bone_count():
			var p: Vector3 = sk.global_transform*sk.get_bone_global_pose(b).origin
			if p.y < 0.0: continue
			lo = minf(lo,p.z)
			hi = maxf(hi,p.z)
		if lo < -4.52 and hi > -4.50 and solid == "": solid = "%s stands in the back wall, z %.2f to %.2f" % [name_now,lo,hi]
func begin(what: String) -> void:
	name_now = what
	print("AT ",what," ",Engine.get_frames_drawn())
	count = 0
	clock = 0.0
	solid = ""
func done() -> void:
	if solid != "": bad += 1
	print("SCARE ","FAIL " if solid != "" else "ok   ",name_now," pictures ",count," ",solid)
	name_now = ""
	g.nightfx.clear_eyes()
	for s in g.nightfx.curtain_shadows:
		if is_instance_valid(s): s.queue_free()
	g.nightfx.curtain_shadows.clear()
	await create_timer(0.3).timeout
func board(id: String) -> void:
	for i in g.survival.ROSTER.size():
		if g.survival.ROSTER[i].id == id:
			var p: Dictionary = g.survival.person(i)
			p.wound = ""
			p.bitten = false
			g.survival.passenger = p.merged({"trust":50,"infection":0,"aboard":4},true)
			g.survival.set_seat()
func run() -> void:
	if OS.get_environment("EVERY") != "": every = float(OS.get_environment("EVERY"))
	g = load("res://main.tscn").instantiate()
	root.add_child(g)
	await create_timer(1.0).timeout
	if g.looking_forward: g.turn_seat()
	await create_timer(0.8).timeout
	g.day = 12
	g.has_dog = true
	g.survival.gear.adopt_dog()
	g.survival.gear.adopt_cat()
	g.survival.no_cues = true
	g.toggle_night()
	g.stage.set_lantern(true)
	g.survival.current_event = "fred"
	g.event_active = true
	g.message.text = ""
	var kit = g.scares()
	for what in OS.get_environment("ONLY").split(",",false):
		kit.force = what
		if what.begins_with("shadow_"):
			begin(what)
			var who: String = what.trim_prefix("shadow_")
			g.peek_frame(g.nightfx.FOCUS["curtains"])
			g.nightfx.shadows_pass(1,who,{"wolf":0.95,"moose":1.75}.get(who,1.75),1.0,true)
			await create_timer(11.0 if not who in ["wolf","moose"] else 6.5).timeout
			g.end_peek()
		elif what in ["hang","mirror","hands","slam"]:
			begin(what)
			await kit.night("rear")
		elif what.begins_with("peek_"):
			g.survival.visitor = {}
			begin(what)
			kit.force = what.trim_prefix("peek_")
			await kit.night("lens")
		elif what in ["inside","window","crawl"]:
			begin(what)
			kit.force = what
			await kit.night("dark")
		elif what in ["double","stranger"]:
			board("vince")
			begin(what)
			g.nightfx.quiet_sight("glimpse",g.rng)
			await create_timer(7.5).timeout
		elif what == "prints":
			begin(what)
			g.nightfx.quiet_sight("hands",g.rng)
			await create_timer(8.0).timeout
		elif what.begins_with("hollow_"):
			begin(what)
			g.hollow.begin(g,what.trim_prefix("hollow_"))
			await create_timer(3.4).timeout
			g.hollow.cancel(g)
		else:
			board(OS.get_environment("WHO") if OS.get_environment("WHO") != "" else "mortimer")
			g.odd.get_up(what)
			begin(what)
			await g.odd.scene()
			await create_timer(0.5).timeout
		if g.pov.playing or g.nightfall.hold or g.nightfall.snuff < 1.0 or kit.seeing != "" or g.detail_mode != "" or g.animation_busy:
			bad += 1
			print("SCARE FAIL the night didn't let go: ",what)
		await done()
	print("SCARES_OK" if bad == 0 else "SCARES_FAIL %d" % bad)
	quit(0 if bad == 0 else 1)
