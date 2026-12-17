extends SceneTree
# v70: camp variants per stop, and winter fishing needs a saw for the ice.
var g
func shot(name: String, wait: float = 0.8) -> void:
	await create_timer(wait).timeout
	await RenderingServer.frame_post_draw
	var dir := OS.get_environment("STILL_HERE_REVIEW_DIR")
	if dir != "": g.get_viewport().get_texture().get_image().save_png(dir + "/" + name + ".png")
func _initialize() -> void:
	create_timer(120.0).timeout.connect(func(): print("V70_TIMEOUT"); quit(1))
	call_deferred("run")
func run() -> void:
	var dir := OS.get_environment("STILL_HERE_REVIEW_DIR")
	if dir != "": DirAccess.make_dir_recursive_absolute(dir)
	g = load("res://main.tscn").instantiate()
	root.add_child(g)
	await create_timer(0.8).timeout
	var s = g.survival
	var ok := true
	# Camp variants: three different camps over a few stops.
	g.outdoor.force_kind = "woods"
	var seen := {}
	g.outdoor.set_up()
	await create_timer(2.5).timeout
	for stop in range(1,9):
		if seen.size() >= 3: break
		g.outdoor.pick_camp_variant(stop)
		var v: int = g.outdoor.camp_variant
		if not seen.has(v):
			seen[v] = true
			await shot("v70_camp_%d" % v)
	print("V70 variants ",seen.keys())
	if seen.size() < 3: ok = false
	if g.outdoor.active: g.outdoor.on_close()
	# Winter fishing.
	var jobs = s.jobs
	var rod: Node3D = s.gear.area_for("Fishing rod")
	var saw: Node3D = s.gear.area_for("Hand saw")
	if rod == null or saw == null:
		print("V70 no rod/saw area"); ok = false
	else:
		rod.visible = true
		s.seasons.winter = true
		saw.visible = false
		var no_saw: bool = jobs.can_fish()
		saw.visible = true
		var with_saw: bool = jobs.can_fish()
		s.seasons.winter = false
		saw.visible = false
		var summer: bool = jobs.can_fish()
		print("V70 winter no saw=",no_saw," winter saw=",with_saw," summer=",summer)
		if no_saw or not with_saw or not summer: ok = false
	print("V70_OK" if ok else "V70_FAIL")
	quit(0 if ok else 1)
