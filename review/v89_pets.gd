extends SceneTree
# v89 check: the dog and the cat in the camper. They rest, react to sounds,
# walk to the door and back, and never stand inside furniture.
#   STILL_HERE_REVIEW_DIR = folder for pictures
var g
var dir := OS.get_environment("STILL_HERE_REVIEW_DIR")
var bad := 0
var solid: Array[AABB] = []
func _initialize() -> void: call_deferred("run")
func shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	if dir != "": root.get_texture().get_image().save_png(dir.path_join(name+".png"))
func say(ok: bool, text: String) -> void:
	print("AT ",Engine.get_frames_drawn()," ",text)
	if not ok: bad += 1
	print("PETS ","ok  " if ok else "FAIL ",text)
# The bones of the dog against every solid box in the room.
func inside() -> String:
	var b: Skeleton3D = g.pets.dog.bones
	for i in b.get_bone_count():
		var p: Vector3 = b.global_transform*b.get_bone_global_pose(i).origin
		for box in solid:
			if box.grow(-0.01).has_point(p): return "%s in %s" % [b.get_bone_name(i),box]
	return ""
func watch_for(seconds: float) -> String:
	var t := 0.0
	while t < seconds:
		await process_frame
		t += root.get_process_delta_time()
		var hit := inside()
		if hit != "": return hit
	return ""
func run() -> void:
	g = load("res://main.tscn").instantiate()
	root.add_child(g)
	await create_timer(1.2).timeout
	if g.looking_forward: g.turn_seat()
	g.survival.no_cues = true
	g.survival.gear.adopt_dog()
	g.survival.gear.adopt_cat()
	await create_timer(0.8).timeout
	for m in g.world.find_children("*","MeshInstance3D",true,false):
		if not m.is_visible_in_tree() or g.v4.dog.is_ancestor_of(m) or g.v4.cat.is_ancestor_of(m): continue
		var a: AABB = m.global_transform*m.get_aabb()
		if a.size.y > 0.06 and a.size.x < 3.0 and minf(a.size.x,a.size.z) > 0.03 and a.position.y < 1.0: solid.append(a)
	for m in g.interactables:
		if m.get_meta("label","") == "Bucket": solid.append(AABB(m.global_position-Vector3(0.16,0.2,0.16),Vector3(0.32,0.4,0.32)))
	say(g.pets.here("dog") and g.pets.here("cat"),"both are in the camper")
	await shot("rest")
	g.sound.play_fx("steps",-12.0)
	var hit: String = await watch_for(1.6)
	say(g.pets.dog.looking and hit == "","steps: the dog gets up %s %s" % [g.pets.dog.clip,hit])
	await shot("steps")
	g.sound.play_fx("knock",-9.0)
	hit = await watch_for(3.2)
	say(g.pets.dog.clip == "Alert" and g.v4.dog.position.z > 0.5 and hit == "","knock: at the door %s %s %s" % [g.v4.dog.position,g.pets.dog.clip,hit])
	await shot("knock")
	g.pets.calm()
	hit = await watch_for(8.0)
	say(g.v4.dog.position.distance_to(g.pets.DOG_HOME) < 0.1 and hit == "","home again %s %s" % [g.v4.dog.position,hit])
	g.sound.play_fx("thunder",-5.0)
	hit = await watch_for(1.4)
	say(g.pets.cat.clip == "Prowl" and hit == "","thunder: the cat %s, the dog %s %s" % [g.pets.cat.clip,g.pets.dog.clip,hit])
	await shot("thunder")
	g.pets.calm()
	hit = await watch_for(2.5)
	g.dog_food = 1
	g.dog_search_bonus = false
	g.feed_dog()
	g.survival.pet_cat()
	hit = await watch_for(2.6)
	say(g.pets.dog.clip == "Eat" and hit == "","fed: %s, petted: %s %s" % [g.pets.dog.clip,g.pets.cat.clip,hit])
	await shot("fed")
	hit = await watch_for(7.0)
	say(hit == "" and not g.pets.dog.clip in ["Eat","Alert"],"rest again: %s, %s %s" % [g.pets.dog.clip,g.pets.cat.clip,hit])
	print("PETS_OK" if bad == 0 else "PETS_FAIL %d" % bad)
	quit(0 if bad == 0 else 1)
