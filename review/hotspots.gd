extends SceneTree
# v69 (H): every visible thing you can click can actually be clicked where
# it is drawn: the centre of each hotspot, seen from its own view, hits that
# hotspot and not another one in front of it.
var problems := []

func _initialize() -> void:
	create_timer(120.0).timeout.connect(func(): quit(1))
	call_deferred("run")

func check(g, view: String) -> int:
	await create_timer(0.8).timeout
	await process_frame
	var n := 0
	var cam: Camera3D = g.camera
	var vs: Vector2 = Vector2(g.viewport.size)
	for a in g.interactables:
		if not is_instance_valid(a) or not a.is_visible_in_tree(): continue
		var mine: bool = a.get_meta("view","cabin") == view or a.get_meta("alternate_view","") == view
		if view == "cabin" and a.get_meta("forward",false) != g.looking_forward: mine = false
		if not mine: continue
		var p: Vector3 = a.global_position
		if cam.is_position_behind(p): continue
		var sp: Vector2 = cam.unproject_position(p)
		if sp.x < 2 or sp.y < 2 or sp.x > vs.x-2 or sp.y > vs.y-2: continue
		n += 1
		var hit: Dictionary = g.target_at_viewport_point(sp)
		var got = hit.get("collider")
		if got != a:
			var other := "nothing" if got == null else str(got.get_meta("label","?"))
			problems.append("%s: %s is covered by %s" % [view,str(a.get_meta("label","?")),other])
	return n

func run() -> void:
	var g = load("res://main.tscn").instantiate()
	root.add_child(g)
	await create_timer(0.8).timeout
	g.apply_intro({"Radio":true,"Lantern":true,"Flashlight":true,"Dog":true,"Cat":true,"Pot":true,"Bucket":true,"Fishing rod":true,"Pocketknife":true,"Hatchet":true,"Hand saw":true,"Crowbar":true,"Snare":true,"Rope":true,"Binoculars":true,"Water filter":true,"Water tablets":true})
	g.survival.no_cues = true
	g.event_active = false
	g.survival.morning_active = false
	var total := 0
	total += await check(g,"cabin")
	for key in [KEY_1,KEY_2,KEY_4,KEY_5]:
		g.open_view_key(key)
		var mode: String = g.detail_mode
		total += await check(g,mode)
		g.close_detail(true)
		await create_timer(0.5).timeout
	print("HOTSPOTS checked ",total)
	for p in problems: print("  ",p)
	print("HOTSPOTS_DONE problems=",problems.size())
	quit(0)
