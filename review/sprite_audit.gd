extends SceneTree
# v71 (Agge): every sprite must sit naturally: not through a shelf, a wall or
# another prop, and not hanging in the air. Uses the opaque part of each
# sprite (the used rect of its texture) against every box in the camper.
# Prints SPRITE_THROUGH / SPRITE_FLOATS lines; SPRITE_AUDIT_OK if none.
var g

func _initialize() -> void:
	create_timer(120.0).timeout.connect(func(): print("AUDIT_TIMEOUT"); quit(1))
	call_deferred("run")

func opaque_box(s: Sprite3D) -> AABB:
	var tex: Texture2D = s.texture
	var region := Rect2(Vector2.ZERO,tex.get_size())
	if s.region_enabled: region = s.region_rect
	var img := tex.get_image()
	var used := Rect2i(region)
	if img != null:
		if img.is_compressed(): img.decompress()
		var sub := img.get_region(Rect2i(region))
		var u := sub.get_used_rect()
		if u.has_area(): used = Rect2i(Vector2i(region.position)+u.position,u.size)
	var px := s.pixel_size
	# Local quad: centred on the region (offset ignored when centered).
	var w := region.size.x*px
	var h := region.size.y*px
	var x0 := (used.position.x-region.position.x)*px - w*0.5 + s.offset.x*px
	var y1 := h*0.5 - (used.position.y-region.position.y)*px + s.offset.y*px
	var x1 := x0 + used.size.x*px
	var y0 := y1 - used.size.y*px
	if s.flip_h:
		var a := -x1
		x1 = -x0
		x0 = a
	var corners := []
	var axis := s.axis
	for cx in [x0,x1]:
		for cy in [y0,y1]:
			var local := Vector3(cx,cy,0)
			if axis == Vector3.AXIS_X: local = Vector3(0,cy,-cx)
			elif axis == Vector3.AXIS_Y: local = Vector3(cx,0,-cy)
			corners.append(s.global_transform*local)
	var box := AABB(corners[0],Vector3.ZERO)
	for c in corners: box = box.expand(c)
	if s.billboard != BaseMaterial3D.BILLBOARD_DISABLED:
		# Faces the camera: treat it as a column as wide as the sprite.
		var r: float = maxf(box.size.x,box.size.z)*0.5
		var c: Vector3 = box.get_center()
		box.position.x = c.x-r
		box.position.z = c.z-r
		box.size.x = r*2
		box.size.z = r*2
	return box

func run() -> void:
	g = load("res://main.tscn").instantiate()
	root.add_child(g)
	await create_timer(1.5).timeout
	var boxes := []
	for m in g.world.find_children("*","MeshInstance3D",true,false):
		if not m.is_visible_in_tree() or not (m.mesh is BoxMesh): continue
		if g.outdoor != null and g.outdoor.root != null and g.outdoor.root.is_ancestor_of(m): continue
		var b: AABB = m.global_transform*m.mesh.get_aabb()
		if b.size.x > 6 or b.size.z > 9: continue
		boxes.append([m,b])
	var bad := 0
	var checked := 0
	for s in g.world.find_children("*","Sprite3D",true,false):
		if not s.is_visible_in_tree() or s.texture == null: continue
		if g.outdoor != null and g.outdoor.root != null and g.outdoor.root.is_ancestor_of(s): continue
		if s.global_position.z > 5.3 or s.global_position.z < -5.0: continue  # outside the cabin (plates, road)
		var sb := opaque_box(s)
		if sb.size.y < 0.04: continue
		checked += 1
		var name := str(s.get_meta("label",s.texture.resource_path.get_file().get_basename()))
		# Hung on purpose (visor, mirror, hook, cabinet front) or drawn in code
		# (lamp glow, visor flaps); checked by eye in the views.
		if name in ["letter_fragment","wooden_bird_charm","keyring","vaerktoejsrulle","hatchet",""] or name.begins_with("forest_tree"): continue
		var thin := 0
		if sb.size.x <= sb.size.y and sb.size.x <= sb.size.z: thin = 0
		elif sb.size.z <= sb.size.x and sb.size.z <= sb.size.y: thin = 2
		else: thin = 1
		var support := 0.0
		for pair in boxes:
			var b: AABB = pair[1]
			var m: MeshInstance3D = pair[0]
			if s.is_ancestor_of(m) or m.is_ancestor_of(s): continue
			var i: AABB = sb.intersection(b)
			if i.has_volume() or i.size.length() > 0:
				var c := sb.get_center()
				var inside_thin: bool = c[thin] > b.position[thin]+0.01 and c[thin] < b.end[thin]-0.01
				var resting: bool = i.end.y - sb.position.y < 0.035
				var big := true
				for ax in 3:
					if ax != thin and i.size[ax] < 0.035: big = false
				if inside_thin and big and not resting:
					print("SPRITE_THROUGH ",name," through ",m.name," overlap=",i.size.snapped(Vector3.ONE*0.01)," at ",s.global_position.snapped(Vector3.ONE*0.01))
					bad += 1
			# What does it stand on?
			var foot := Vector2(sb.get_center().x,sb.get_center().z)
			if foot.x > b.position.x and foot.x < b.end.x and foot.y > b.position.z and foot.y < b.end.z:
				if b.end.y <= sb.position.y+0.025: support = maxf(support,b.end.y)
		var gap := sb.position.y - support
		if gap > 0.035 and not s.has_meta("hangs"):
			print("SPRITE_FLOATS ",name," gap=",snappedf(gap,0.01)," bottom=",snappedf(sb.position.y,0.01)," at ",s.global_position.snapped(Vector3.ONE*0.01))
			bad += 1
	print("checked ",checked," sprites, problems ",bad)
	print("SPRITE_AUDIT_OK" if bad == 0 else "SPRITE_AUDIT_FAIL")
	quit(0)
