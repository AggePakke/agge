extends SceneTree
# v70: every handheld item has a floating 3D model and its own motion. Set STILL_HERE_REVIEW_DIR.
var g
const ITEMS := ["Hatchet","Crowbar","Pocketknife","Hand saw","Fishing rod","Flare","Matches","Storm lighter","Binoculars","Canteen","Water filter","Water tablets","Medicine","Bandages","First aid","Tape","Rope","Snare","Road map","Batteries","Patch kit","Jumper cables","Lantern","Flashlight",
	# v81: the rest of what is used in the camper.
	"Radio","Wool socks","Cutting board","Enamel mug","Water bottle","Empty bottle","Dog food","Emergency blanket","Sardines","Jam","Peaches","Field ration","Canned food","Pot","Bucket","Water bladder","Tool roll","Jack handle"]
func _initialize() -> void:
	create_timer(900.0).timeout.connect(func(): print("V70B_TIMEOUT"); quit(1))
	call_deferred("run")
func run() -> void:
	var dir := OS.get_environment("STILL_HERE_REVIEW_DIR")
	if dir != "": DirAccess.make_dir_recursive_absolute(dir)
	g = load("res://main.tscn").instantiate()
	root.add_child(g)
	await create_timer(1.0).timeout
	var ok := true
	g.camera.rotation_degrees = Vector3(-8,180,0)
	var only := OS.get_environment("ITEMS_ONLY").split(",",false)
	for item in ITEMS:
		if not only.is_empty() and not item in only: continue
		if not g.anims.has_model(item):
			print("V70B no model ",item); ok = false; continue
		g.anims.held_use(item)
		await create_timer(0.25).timeout
		await RenderingServer.frame_post_draw
		if dir != "": g.get_viewport().get_texture().get_image().save_png(dir+"/fly_"+item.replace(" ","_")+".png")
		await create_timer(float(OS.get_environment("HOLD_AT")) if OS.get_environment("HOLD_AT") != "" else 0.5).timeout
		await RenderingServer.frame_post_draw
		var held = g.anims.held_node
		if held == null or not is_instance_valid(held) or not held.is_inside_tree():
			print("V70B not shown ",item); ok = false
		if dir != "": g.get_viewport().get_texture().get_image().save_png(dir+"/held_"+item.replace(" ","_")+".png")
		var waited := 0.0
		var shot := 0
		while g.anims.held_node != null and waited < 12.0:
			await create_timer(0.2).timeout
			waited += 0.2
			if dir != "" and OS.get_environment("STRIP") != "":
				await RenderingServer.frame_post_draw
				g.get_viewport().get_texture().get_image().save_png(dir+"/strip_%s_%02d.png" % [item.replace(" ","_"),shot])
				shot += 1
		if g.anims.held_node != null: print("V70B stuck ",item); ok = false
	# Shelf sprites come back after use.
	var spr = g.anims.item_sprite("Hatchet")
	if spr != null and g.owns("Hatchet") and not spr.visible: print("V70B hatchet sprite hidden"); ok = false
	print("V70B_OK" if ok else "V70B_FAIL")
	quit(0 if ok else 1)
