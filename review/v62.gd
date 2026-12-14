extends SceneTree
# v62 review: Codex' sprites in place (firewood by the stove, glass crack, rare sights).
var g
func shot(name: String, wait: float = 0.6) -> void:
	await create_timer(wait).timeout
	await RenderingServer.frame_post_draw
	g.get_viewport().get_texture().get_image().save_png(OS.get_environment("STILL_HERE_REVIEW_DIR") + "/" + name + ".png")
func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(OS.get_environment("STILL_HERE_REVIEW_DIR"))
	g = load("res://main.tscn").instantiate()
	root.add_child(g)
	await create_timer(0.8).timeout
	var s = g.survival
	var ok := true
	for n in [0,2,3,5]:
		s.wood = n
		g.ui.update()
		var pile: Sprite3D = g.get_meta("wood_pile")
		print("WOOD ", n, " visible ", pile.visible, " tex ", pile.texture.resource_path)
		if pile.visible != (n > 0): ok = false
	s.wood = 4
	g.ui.update()
	g.camera.position = Vector3(0.1,1.72,2.72)
	g.camera.rotation_degrees = Vector3(-14,0,0)
	g.looking_forward = false
	await shot("v00_wood_by_stove",0.6)
	s.scars.marks["crack"] = 2
	s.scars.sync()
	g.open_storage()
	await shot("v01_storage_wood_crack",0.8)
	g.close_detail(true)
	var ev = s.ev
	for f in ["white_moose","helicopter","ice_cream","keeper"]:
		ev.rare.call(f)
		print("PIC ", f, " ", s.card_pic.visible)
		if s.card_pic.visible: ok = false   # v64: no pictures over the text
		await shot("v02_rare_" + f,0.5)
	s.show_card("Plain","No picture here.")
	if s.card_pic.visible: ok = false
	print("V62_OK" if ok else "V62_FAIL")
	quit()
