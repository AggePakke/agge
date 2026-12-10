extends SceneTree
func walk(n: Node, out: Array) -> void:
	if n is Sprite3D and n.texture != null and n.is_visible_in_tree():
		out.append(n)
	for c in n.get_children(): walk(c, out)
func _initialize() -> void:
	var g = load("res://main.tscn").instantiate()
	root.add_child(g)
	await create_timer(0.8).timeout
	var arr := []
	walk(g, arr)
	for s in arr:
		var sz: Vector2 = s.texture.get_size() * s.pixel_size
		if s.region_enabled: sz = s.region_rect.size * s.pixel_size
		var sc: Vector3 = s.global_transform.basis.get_scale()
		print("SPR|%s|%s|h=%.2f w=%.2f|pos=%s|meta=%s" % [s.name, s.texture.resource_path.get_file(), sz.y*sc.y, sz.x*sc.x, str(s.global_position.snapped(Vector3(0.01,0.01,0.01))), str(s.get_meta("label","")) if s.has_meta("label") else ""])
	print("CAM ", g.camera.global_position)
	quit()
