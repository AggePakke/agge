extends SceneTree
# v81: the things are seen where they are really used (fridge, medicine,
# radio, dog, tire), and what is eaten does not come back on its shelf.
# Set STILL_HERE_REVIEW_DIR for pictures.
var g
var ok := true
func _initialize() -> void:
	create_timer(150.0).timeout.connect(func(): print("V81_USE_TIMEOUT"); quit(1))
	call_deferred("run")
func check(what: String, item: String) -> void:
	await create_timer(0.75).timeout
	var out = g.anims.held_node
	if out == null or not is_instance_valid(out):
		print("V81_USE nothing shown: ",what); ok = false
	var dir := OS.get_environment("STILL_HERE_REVIEW_DIR")
	if dir != "":
		await create_timer(0.35).timeout
		await RenderingServer.frame_post_draw
		DirAccess.make_dir_recursive_absolute(dir)
		g.get_viewport().get_texture().get_image().save_png(dir+"/use_"+item+".png")
	var waited := 0.0
	while g.anims.held_node != null and waited < 12.0:
		await create_timer(0.2).timeout
		waited += 0.2
	if g.anims.held_node != null: print("V81_USE stuck: ",what); ok = false
func run() -> void:
	g = load("res://main.tscn").instantiate()
	root.add_child(g)
	await create_timer(1.0).timeout
	var s = g.survival
	g.food = 6
	g.water = 9
	g.batteries = 2
	g.flashlight_uses = 0
	g.dog_food = 2
	g.bandages = 2
	g.tape = 3
	g.health = 60
	s.bottles_full = 2
	s.medicine = 2
	s.medkits = 1
	g.energy = 4
	g.update_status()
	g.stage.sync_stock()
	g.camera.rotation_degrees = Vector3(-6,0,0)
	g.open_fridge()
	await create_timer(1.6).timeout
	for i in 2:
		s.satiety = 30
		var left: int = g.food
		g.eat_from_fridge()
		await check("eat","fridge_%d" % i)
		if g.food != left-1: print("V81_USE food count"); ok = false
		for k in g.stage.fridge_stock.size():
			if g.stage.fridge_stock[k].visible != (k < g.food): print("V81_USE shelf %d wrong after eating" % k); ok = false
	g.close_detail()
	await create_timer(1.2).timeout
	s.hydration = 20
	g.drink_water()
	await check("mug","mug")
	g.anims.held_use("Water bottle")
	await check("bottle","bottle")
	g.replace_batteries()
	await check("batteries","batteries")
	g.use_bandage()
	await check("bandage","bandage")
	g.feed_dog()
	await check("dog food","dog_food")
	s.radio_day = -1
	s.listen_radio()
	await check("radio","radio")
	s.sprain = 3
	s.strapped = false
	s.strap_ankle()
	await check("tape","tape")
	s.jobs.tyre = 70
	g.energy = 4
	s.jobs.patch_tyre()
	await check("tyre","tyre")
	for cost in [{"medicine":1},{"blankets":1},{"scrap":1,"blankets":1},{"bottle":1},{"tape":1}]:
		if g.anims.item_for_cost(cost) == "": print("V81_USE no item for ",cost); ok = false
	print("V81_USE_OK" if ok else "V81_USE_FAIL")
	quit(0 if ok else 1)
