extends SceneTree
# v0.99: the four frights in the safe things, as pictures. ONLY=dawn,door,fridge,turn  WHO=pearl
var g
var n := 0
var going := true
func film(tag: String) -> void:
	while going:
		await RenderingServer.frame_post_draw
		if n % int(OS.get_environment("EVERY") if OS.has_environment("EVERY") else "4") == 0:
			root.get_texture().get_image().save_jpg(OS.get_environment("STILL_HERE_REVIEW_DIR")+"/%s_%03d.jpg" % [tag,n],0.85)
		n += 1
		await process_frame
func _initialize() -> void: call_deferred("run")
func run() -> void:
	var which := (OS.get_environment("ONLY") if OS.has_environment("ONLY") else "dawn,door,fridge,turn").split(",")
	g = load("res://main.tscn").instantiate()
	root.add_child(g)
	await create_timer(0.6).timeout
	g.apply_intro({"Radio":true,"Lantern":true,"Pot":true,"Bucket":true,"Cat":true})
	var s = g.survival
	g.day = 9
	g.message.text = ""
	g.food = 6
	var id := OS.get_environment("WHO") if OS.has_environment("WHO") else "pearl"
	for i in s.ROSTER.size():
		if s.ROSTER[i].id != id: continue
		var p: Dictionary = s.person(i)
		p.merge({"bitten":false,"wound":"","liar":false,"trust":60,"infection":0,"aboard":3},true)
		s.passenger = p
	s.set_seat()
	await create_timer(0.5).timeout
	for w in which:
		going = true
		n = 0
		g.ambush.force = w
		film(w)
		match w:
			"dawn":
				g.animation_busy = true
				g.stage.cinematic = true
				g.v4.fade.color.a = 1.0
				await g.ambush.dawn(g.v4.fade,g.v4.sleep_caption)
				g.v4.fade.color.a = 0.0
				g.animation_busy = false
				g.stage.cinematic = false
			"grab","grabcamp":
				g.ambush.force = "grab"
				if w == "grabcamp":
					g.outdoor.enter()
					await create_timer(1.5).timeout
				await g.ambush.grab("It sits up.")
			"door":
				g.outdoor.step_outside()
				await create_timer(4.5).timeout
			"fridge":
				g.open_fridge()
				await create_timer(1.0).timeout
				g.close_detail()
				await create_timer(6.5).timeout
			"turn":
				if not g.looking_forward:
					g.ambush.force = ""
					g.turn_seat()
					await create_timer(1.0).timeout
					g.ambush.force = w
				g.turn_seat()
				await create_timer(7.0).timeout
		going = false
		await create_timer(0.3).timeout
		print("AMBUSH %s busy %s playing %s msg %s" % [w,g.animation_busy,g.pov.playing,g.message.text])
	print("AMBUSH_OK")
	quit()
