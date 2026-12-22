extends SceneTree
# Still Here v87 review: the fourteen dead wherever the game uses them.
# ONLY = line,rear,wind,glimpse,door,peep,horde,man,face,follow,cross,window,camp,drive,raid (all by default).
# FILM=1 saves no pictures; use it with --write-movie.
var g
var out := ""
var only: PackedStringArray

func _initialize() -> void:
	out = OS.get_environment("STILL_HERE_REVIEW_DIR")
	if out.is_empty(): out = ProjectSettings.globalize_path("user://review-v87")
	DirAccess.make_dir_recursive_absolute(out)
	only = OS.get_environment("ONLY").split(",",false)
	call_deferred("run")

func on(what: String) -> bool:
	return only.is_empty() or what in only

func secs(t: float) -> void:
	await create_timer(t).timeout

func shot(label: String) -> void:
	if OS.get_environment("FILM") == "1": return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join("u_"+label+".png"))

func fresh() -> void:
	if g != null:
		g.queue_free()
		await process_frame
	g = load("res://main.tscn").instantiate()
	root.add_child(g)
	await secs(0.5)

func run() -> void:
	seed(4)
	var undead = load("res://undead.gd")
	if on("line"):
		var w := Node3D.new()
		root.add_child(w)
		var cam := Camera3D.new()
		cam.fov = 40
		cam.position = Vector3(0,1.5,-9.2)
		cam.rotation_degrees = Vector3(-3,180,0)
		w.add_child(cam)
		cam.make_current()
		var env := WorldEnvironment.new()
		env.environment = Environment.new()
		env.environment.background_mode = Environment.BG_COLOR
		env.environment.background_color = Color("39414a")
		env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		env.environment.ambient_light_color = Color.WHITE
		env.environment.ambient_light_energy = 0.7
		w.add_child(env)
		var sun := DirectionalLight3D.new()
		sun.rotation_degrees = Vector3(-35,150,0)
		w.add_child(sun)
		var rng := RandomNumberGenerator.new()
		for page in 2:
			var row := []
			for i in 7:
				var z = undead.make(rng,1.0,undead.KINDS[page*7+i]).root
				w.add_child(z)
				z.position.x = 4.2-i*1.4
				row.append(z)
			for clip in ["Idle","Walk","Chase","Reach","Bang"]:
				for z in row: z.play(clip)
				await secs(0.9)
				await shot("line%d_%s" % [page,clip])
			for z in row: z.lunge()
			await secs(0.35)
			await shot("line%d_Attack" % page)
			for z in row: z.fall()
			await secs(1.6)
			await shot("line%d_Fall" % page)
			for z in row: z.queue_free()
		w.queue_free()
		await process_frame
	var camper := ["rear","wind","glimpse","door","peep","horde","man","face","follow","cross"]
	if not Array(only).filter(func(k): return k in camper).is_empty() or only.is_empty():
		await fresh()
		g.survival.no_cues = true
		g.survival.hide_card()
		await secs(0.8)
	if on("horde"):
		if g.looking_forward: g.turn_seat()
		await secs(0.9)
		for d in [3,2,1]:
			g.survival.horde.active = true
			g.survival.horde.dist = d
			g.event_active = false
			g.open_rear_window()
			await secs(1.6)
			await shot("horde%d" % d)
			g.close_detail()
			await secs(0.8)
		g.survival.horde.active = false
	if on("rear"):
		if g.looking_forward: g.turn_seat()
		await secs(0.9)
		g.event_active = false
		if not g.night: g.toggle_night()
		g.open_rear_window()
		await secs(0.6)
		for n in 2:
			var j = g.scares()
			watch("rear%d" % n,0.25,46)
			await j.rear()
			await secs(0.6)
		g.close_detail()
		await secs(0.6)
	if on("face") or on("man"):
		if g.looking_forward: g.turn_seat()
		await secs(0.9)
		if not g.night: g.toggle_night()
		g.peek_frame(g.nightfx.FOCUS["rear"])
		if on("face"):
			g.nightfx.rear_face()
			watch("face",0.45,12)
			await secs(6.0)
			g.nightfx.clear()
		g.nightfx.window_man()
		await secs(1.0)
		await shot("man")
		g.nightfx.window_gone()
	if on("glimpse"):
		if g.looking_forward: g.turn_seat()
		await secs(0.9)
		watch("glimpse",0.05,10)
		await g.scares().glimpse()
	if on("wind"):
		if not g.looking_forward: g.turn_seat()
		await secs(0.9)
		if not g.night: g.toggle_night()
		watch("wind",0.2,45)
		await g.scares().windshield()
	if on("door"):
		if g.looking_forward: g.turn_seat()
		await secs(0.9)
		watch("door",0.12,20)
		await g.scares().door_lunge()
	if on("peep"):
		for n in 4:
			var made: Array = g.scares().peephole_texture()
			await secs(0.4)
			(made[0] as SubViewport).get_texture().get_image().save_png(out.path_join("u_peep%d.png" % n))
			made[0].queue_free()
	if on("follow"):
		if g.looking_forward: g.turn_seat()
		await secs(0.9)
		g.hollow.begin(g,"following")
		g.set_rear_curtains(true)
		await secs(0.7)
		await shot("follow")
	if on("cross"):
		if not g.looking_forward: g.turn_seat()
		await secs(0.9)
		g.hollow.begin(g,"rush")
		watch("cross",0.08,10)
		await secs(1.2)
	if on("camp"):
		await fresh()
		g.survival.no_cues = true
		g.survival.hide_card()
		await secs(0.6)
		var o = g.outdoor
		o.force_beast = ""
		g.event_active = false
		await o.enter()
		await secs(1.5)
		o.zstate = "hidden"
		o.beast_kind = ""
		o.zombie.position = Vector3(1.2,0,9.0)
		o.zombie.visible = true
		o.zombie.play("Walk")
		await secs(0.8)
		await shot("camp")
	if on("window"):
		await fresh()
		g.start_intro(true)
		var hs = g.house
		hs.immortal = true
		await secs(0.5)
		if hs.film != null: hs.film.queue_free()
		hs.start_clock()
		hs.body.position = Vector3(9.7,0.02,6.6)
		hs.look_yaw = 180.0
		hs.look_pitch = 2.0
		watch("window",0.35,8)
		await secs(3.2)
		hs.clock = 0.01
		watch("breach",0.35,14)
		await secs(6.0)
	if on("drive"):
		await fresh()
		g.survival.no_cues = true
		g.survival.place.forks_enabled = false
		OS.set_environment("STILL_HERE_BLOCK","none")
		await secs(0.5)
		for w in g.v4.highway.walkers: w.set_meta("on",true)
		g.v4.drive_now()
		while not g.v4.driving: await process_frame
		for w in g.v4.highway.walkers: w.set_meta("on",true)
		watch("drive",0.8,16)
		await secs(6.0)
		g.v4.caught()
		watch("caught",0.4,12)
		await secs(6.0)
	if on("raid"):
		await fresh()
		g.survival.no_cues = true
		var r = load("res://raid_house.gd").new()
		g.add_child(r)
		r.setup(g)
		r.run(["Hatchet","Flashlight"])
		await secs(1.2)
		var z = r.zombies[0]
		var ahead: Vector3 = -r.camera.global_basis.z
		ahead.y = 0
		z.node.position = r.body.position+ahead.normalized()*2.6
		z.node.position.y = 0
		z.state = "hunt"
		await secs(0.25)
		await shot("raid_hunt")
		await secs(0.5)
		await shot("raid_close")
		r.strike()
		await secs(0.12)
		await shot("raid_hit")
		for n in 9:
			await secs(0.4)
			await shot("raid_down%d" % n)
	print("V87_OK")
	quit()

# Pictures while something else is running.
func watch(label: String, every: float, count: int) -> void:
	for i in count:
		await secs(every)
		await shot("%s_%02d" % [label,i])
