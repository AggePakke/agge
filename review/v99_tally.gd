extends SceneTree
# v0.99: the strip of pictures that says what you got and lost.
var g
func shot(n: String) -> void:
	for i in 3: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OS.get_environment("STILL_HERE_REVIEW_DIR")+"/"+n+".png")
func _initialize() -> void: call_deferred("run")
func run() -> void:
	g = load("res://main.tscn").instantiate()
	root.add_child(g)
	await create_timer(0.8).timeout
	g.apply_intro({"Radio":true,"Lantern":true,"Pot":true,"Bucket":true})
	var s = g.survival
	g.day = 6
	await create_timer(1.0).timeout
	s.give("food",3); s.give("water",4); s.give("wood",1); s.give("sticks",2); s.give("raw_meat",2); s.give("scrap",1)
	g.health -= 12
	g.message.text = s.words("The old man leaves a bag on the step. Food +3, water +4. Health -12.")
	await create_timer(1.0).timeout
	await shot("day")
	s.gear.lose("Rope")
	s.give("tape",-1); s.give("batteries",1); s.give("medicine",1); s.give("bandages",1); s.jobs.fuel += 20; s.give("blankets",1); s.give("matches",2)
	s.show_card("A test","Something happens.")
	await create_timer(1.0).timeout
	await shot("card")
	print("TALLY_OK")
	quit()
