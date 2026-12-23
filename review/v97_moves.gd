extends SceneTree
# v0.97: everything they can do now, in the camper and in a house.
# ONLY=bench,pets,door,dead  With a screen it also takes pictures.
var g
var dir := OS.get_environment("STILL_HERE_REVIEW_DIR")
var bad := 0
var n := 0
func check(ok: bool, what: String) -> void:
	if not ok:
		bad += 1
		print("BAD ",what)

func pic(tag: String) -> void:
	if DisplayServer.get_name() == "headless": return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%02d_%s.png" % [dir,n,tag])
	n += 1

func wait(t: float) -> void: await create_timer(t).timeout

func now(cast) -> String: return cast.node.find_children("*","AnimationPlayer",true,false)[0].assigned_animation.trim_suffix("-loop")

func board(id: String) -> void:
	var s = g.survival
	for i in s.ROSTER.size():
		if str(s.ROSTER[i].id) == id: s.passenger = s.person(i)
	s.passenger.trust = 70
	s.set_seat()

func close(at: Vector3, from: Vector3, fov: float) -> void:
	g.camera.fov = fov
	g.camera.look_at_from_position(from,at)

func _initialize() -> void:
	root.size = Vector2i(1280,720)
	g = load("res://main.tscn").instantiate()
	root.add_child(g)
	await wait(1.0)
	var s = g.survival
	if g.looking_forward: g.turn_seat()
	await wait(0.9)
	s.no_cues = true
	g.day = 9
	var only := OS.get_environment("ONLY").split(",",false)
	if only.is_empty() or "bench" in only:
		for who in (["casey"] if DisplayServer.get_name() != "headless" else s.cast.FIGURES.keys()):
			board(who)
			await wait(0.1)
			check(s.cast.visible(),who+" not seated")
			for a in [["SitDown",0.55],["SitEat",1.0],["SitDrink",1.7],["SitWarm",0.6],["SitWindow",1.6],["SitDoze",1.2],["SitLaugh",1.0],["SitCry",0.6],["SitShrug",0.6],["SitPoint",1.2]]:
				var long: float = s.cast.act(a[0],4.0,{"SitEat":"Canned food","SitDrink":"Enamel mug"}.get(a[0],""),"L" if a[0] == "SitEat" else "R")
				check(long > 0.0 and now(s.cast) == a[0],"%s %s" % [who,a[0]])
				if DisplayServer.get_name() != "headless":
					g.animation_busy = true
					close(s.cast.SOFA_EDGE+Vector3(-0.1,1.35,0),Vector3(1.15,1.75,-0.35),50.0)
					await wait(a[1])
					await pic(a[0])
				else: await process_frame
			g.animation_busy = false
			s.cast.act("SitShrug")
			await wait(2.2)
			check(now(s.cast) == "Sit","%s didn't go back to sitting: %s" % [who,now(s.cast)])
		g.toggle_night()
		await wait(1.6)
		s.cast.settle()
		check(now(s.cast) in ["SitDoze","Sit"],"night")
		g.toggle_night()
	if only.is_empty() or "pets" in only:
		g.has_dog = true
		g.has_cat = true
		s.gear.sync()
		await wait(0.3)
		var p = g.pets
		for a in ["Stretch","Listen","LookBack","Shake","Dig"]:
			p.dog.play("Idle",0.0)
			p.dog.perform(a)
			check(p.dog.clip == a,"dog "+a)
			if DisplayServer.get_name() != "headless":
				g.animation_busy = true
				close(g.v4.dog.global_position+Vector3(0,0.4,0),Vector3(1.0,1.4,-0.6),46.0)
				await wait(1.1)
				await pic("dog_"+a)
			await wait(4.8)
			check(p.dog.clip != a,"dog stuck in "+a)
		for a in ["Growl","Wag"]:
			p.dog.play(a,0.1)
			await wait(0.6)
			await pic("dog_"+a)
		for a in ["Wash","Stretch"]:
			p.cat.perform(a,"Sit")
			close(g.v4.cat.global_position+Vector3(0,0.2,0),Vector3(-0.5,1.8,2.0),40.0)
			await wait(2.2)
			await pic("cat_"+a)
			await wait(5.8)
			check(p.cat.clip != a,"cat stuck in "+a)
		p.react("cat",p.cat,Vector3(0,2,0),3,"")
		await wait(0.6)
		await pic("cat_arch")
		await wait(1.8)
		check(p.cat.clip in ["Cower","Idle"],"cat after the fright: "+p.cat.clip)
		await pic("cat_cower")
		p.calm()
		g.animation_busy = false
	if only.is_empty() or "dead" in only:
		var U = load("res://undead.gd")
		for k in U.KINDS.size():
			var z = U.make(RandomNumberGenerator.new(),1.0,U.KINDS[k]).root
			g.world.add_child(z)
			for a in ["Sniff","Stumble","Crawl","Pull","Lurch","Limp"]: check(z.player.has_animation(a) or z.player.has_animation(a+"-loop"),z.kind+" "+a)
			z.trip = 0.3
			var tripped := [0]
			z.stumbled.connect(func(): tripped[0] += 1)
			for i in 120: z.drive(1.0/30.0,0.7)
			check(tripped[0] == 1 and z.clip in ["Stumble",z.gait],"%s walks %s" % [z.kind,z.clip])
			if k < 6 and DisplayServer.get_name() != "headless":
				z.position = Vector3(0.1,0,-1.4)
				z.rotation_degrees.y = 180
				z.low = k == 1
				z.busy = 0.0
				z.drive(0.1,0.5)
				if k == 2: z.play("Sniff")
				if k == 3: z.play("Pull")
				if k == 4: z.play("Stumble")
				g.animation_busy = true
				g.camera.fov = 60.0
				g.camera.look_at_from_position(Vector3(0.9,1.4,1.6),Vector3(0.1,0.8,-1.4))
				await wait(0.45)
				await pic("dead_%d" % k)
			z.queue_free()
			await process_frame
		g.animation_busy = false
	if "door" in only:
		# Three people who are sent away: a shrug, a temper, a cry.
		for who in ["dale","hank","raven"]:
			for i in s.ROSTER.size():
				if str(s.ROSTER[i].id) == who: s.visitor = s.person(i)
			if who == "raven": s.visitor.pose = "sad"
			if who == "hank": s.visitor.weak = "temper"
			s.passenger = {}
			s.set_seat()
			g.show_lens()
			g.survival.open_door_view()
			await wait(2.0)
			await pic("door_"+who)
			s.refuse()
			for k in 3:
				await wait(1.05)
				await pic("off_%s_%d" % [who,k])
			await wait(1.5)
			check(not g.animation_busy and g.detail_mode == "","the door stays shut after "+who)
	print("MOVES_OK" if bad == 0 else "MOVES_BAD %d" % bad)
	quit()
