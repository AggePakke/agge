extends SceneTree
# v0.90: does every place sound like where it is? The same knock from each spot,
# one every 1.5 s, recorded with --write-movie; measured outside the game.
var g
func _initialize() -> void: call_deferred("run")
func run() -> void:
	g = load("res://main.tscn").instantiate()
	root.add_child(g)
	await create_timer(0.8).timeout
	if g.looking_forward: g.turn_seat()
	await create_timer(1.2).timeout
	g.sound.set_process(false)
	g.ambience.set_process(false)
	for p in [g.sound.wind,g.sound.life,g.sound.heart,g.sound.hum,g.sound.sleeper,g.sound.one]: p.stop()
	await create_timer(0.5).timeout
	print("T0 ",g.ticks," frame ",Engine.get_process_frames())
	for k in g.sound.SPOTS:
		print("SPOT ",k," frame ",Engine.get_process_frames())
		g.sound.rng.seed = 4
		g.sound.put("rap",k,0.0)
		await create_timer(1.5).timeout
	for k in ["rap","step","breath","scrape","slam","handle","glass","m_cry","drag","tear"]:
		print("KIND ",k," frame ",Engine.get_process_frames())
		g.sound.put(k,Vector3(0.1,1.7,1.0),-6.0,1.0,"Master")
		await create_timer(1.5).timeout
	print("SOUND_OK")
	quit()
