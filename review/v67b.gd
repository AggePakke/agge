extends SceneTree
# v67 review: the farm's rooms and rain barrel, berries, cutting wood.
var g
func shot(name: String, wait: float = 0.6) -> void:
	await create_timer(wait).timeout
	await RenderingServer.frame_post_draw
	g.get_viewport().get_texture().get_image().save_png(OS.get_environment("STILL_HERE_REVIEW_DIR") + "/" + name + ".png")

func area(label: String) -> Node3D:
	for a in g.interactables:
		if is_instance_valid(a) and a.get_meta("label","") == label and a.visible: return a
	return null

func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(OS.get_environment("STILL_HERE_REVIEW_DIR"))
	g = load("res://main.tscn").instantiate()
	root.add_child(g)
	await create_timer(0.8).timeout
	var s = g.survival
	s.no_cues = true
	var o = g.outdoor
	o.threat_limit = 999.0
	o.force_kind = "house"
	g.stop_number += 1
	s.place.arrive()
	g.energy = 6
	o.enter(true)
	await create_timer(1.0).timeout
	await o.click(area("Farmhouse"))
	await shot("f01_farm_rooms",0.6)
	o.search_room(s.place.stock.rooms[0])
	await shot("f02_room_result",0.3)
	await o.click(area("Rain barrel"))
	await shot("f03_barrel",0.6)
	g.close_detail(true)
	await create_timer(2.0).timeout
	o.force_kind = "woods"
	g.stop_number += 1
	s.place.arrive()
	s.wood = 0
	o.enter(true)
	await create_timer(1.0).timeout
	print("ACTIVE ", o.active, " walking ", o.walking, " busy ", g.animation_busy, " kind ", o.kind, " stock ", s.place.stock)
	for a in o.branch_areas: print("BR ", a.get_meta("kind"), " vis ", a.visible, " taken ", a.get_meta("taken",false))
	var bb = area("Berry bushes")
	print("BB ", bb, " ", bb.get_meta("kind","") if bb else "")
	await o.click(bb)
	await shot("f04_berries",0.6)
	await o.walk_to("camp")
	await o.click(area("Dry branches"))
	await shot("f05_branches",0.6)
	print("V67B_DONE")
	quit()
