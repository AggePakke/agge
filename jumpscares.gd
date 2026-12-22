extends Node
# Still Here v50: the jumpscares use real 3D figures now, built from the same
# angular zombie model as the house (zombie_model.gd), instead of flat
# sprites. A cold flash lights them for a moment, the hands slam the glass,
# the jaw drops, the head twitches. The peephole renders the head in its own
# little world and shows it through the fisheye.
# v87: the figures are the fourteen dead from undead.gd; the angular model is
# only the fallback when their files are missing.

var h
var rng := RandomNumberGenerator.new()
var holder: Node3D

func setup(host) -> void:
	h = host
	rng.randomize()

# ---- the kit zombie_model.gd builds with (same as house_phase's helpers) ----

func bx(at: Vector3, size: Vector3, mat: Material, parent: Node3D = null) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	node.mesh = mesh
	node.material_override = mat
	node.position = at
	(parent if parent != null else holder).add_child(node)
	return node

func cyl(at: Vector3, radius: float, height: float, mat: Material, rot: Vector3 = Vector3.ZERO, top: float = -1.0) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius if top < 0 else top
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = 14
	node.mesh = mesh
	node.material_override = mat
	node.position = at
	node.rotation_degrees = rot
	holder.add_child(node)
	return node

func flat(hex: String) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(hex)
	mat.roughness = 0.9
	return mat

func figure(parent: Node) -> Dictionary:
	holder = Node3D.new()
	parent.add_child(holder)
	if preload("res://undead.gd").available():
		var made: Dictionary = preload("res://undead.gd").make(rng)
		holder.add_child(made.root)
		made["holder"] = holder
		made.body.shade(Color(0.5,0.51,0.54))
		return made
	var model = preload("res://zombie_model.gd").new(self)
	var parts: Dictionary = model.build(rng.randi_range(0,2))
	holder.add_child(parts.root)
	parts["holder"] = holder
	darken(holder,0.5)
	return parts

# Out there it is night: the figure should be a dim shape until the flash.
func darken(node: Node, k: float) -> void:
	for c in node.get_children():
		if c.has_method("shade"):
			c.shade(Color(k,k*1.02,k*1.08))
			return
	for c in node.get_children():
		if c is MeshInstance3D and c.material_override is StandardMaterial3D:
			var m: StandardMaterial3D = c.material_override.duplicate()
			if m.shading_mode != BaseMaterial3D.SHADING_MODE_UNSHADED:
				m.albedo_color = Color(m.albedo_color.r*k,m.albedo_color.g*k*1.02,m.albedo_color.b*k*1.08)
			c.material_override = m
		darken(c,k)

# Hands flat on the glass either side of the face, jaw open, head cocked.
func pose_at_glass(p: Dictionary, reach: float) -> void:
	if p.has("body"):
		if reach >= 60: p.body.press()
		elif reach >= 30: p.body.play("Reach",0.0)
		else: p.body.play("Idle",0.0)
		p.head.rotation_degrees.z = rng.randf_range(-14,14)
		return
	p.arm_l.rotation_degrees = Vector3(reach*0.62,0,-28)
	p.arm_r.rotation_degrees = Vector3(reach*0.66,0,26)
	p.fore_l.rotation_degrees = Vector3(reach*0.7,0,10)
	p.fore_r.rotation_degrees = Vector3(reach*0.64,0,-10)
	p.jaw.rotation_degrees.x = 24
	p.head.rotation_degrees = Vector3(-6,0,rng.randf_range(-14,14))

# Where a figure stands so that its palms meet a pane and its face fills it,
# however tall it was. toward = the way it looks, +1 or -1 along z.
func at_pane(p: Dictionary, spot: Vector3, eye_y: float, pane_z: float, toward: float) -> Vector3:
	if not p.has("body"): return spot
	var size: float = p.holder.scale.y
	var far: float = p.body.press_reach()*p.holder.scale.z
	var eye: Vector3 = p.holder.global_transform.affine_inverse()*p.body.eye()
	# Facing +z it is turned around, so its own left is ours.
	return Vector3(spot.x+eye.x*p.holder.scale.x*toward,eye_y-eye.y*size,pane_z-toward*far)

func flash(parent: Node3D, at: Vector3, color: Color) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.light_color = color
	l.omni_range = 2.4
	l.light_energy = 0.0
	l.position = at
	parent.add_child(l)
	return l

# ---- v54: what makes a scare land ----
# Quiet first (the crickets stop, a breath on the other side of the wall),
# then everything at once: a white flash over the whole screen, the camera
# punched in, a slam and a shriek on top of the sting, a hard shake.
# Afterwards the glass keeps the hand prints until morning, so you see them
# every time you look that way.

var marks: Array = []

func screen_flash(color: Color, hold: float = 0.05) -> void:
	if h.pause_menu != null and not h.pause_menu.flashes: return
	var layer := CanvasLayer.new()
	layer.layer = 40
	h.add_child(layer)
	var r := ColorRect.new()
	r.color = color
	r.size = Vector2(1280,720)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(r)
	var t: Tween = h.create_tween()
	t.tween_interval(hold)
	t.tween_property(r,"color:a",0.0,0.22)
	t.tween_callback(layer.queue_free)

func punch(strength: float = 1.0) -> void:
	var cam: Camera3D = h.camera
	var fov0: float = cam.fov
	var t: Tween = h.create_tween()
	t.tween_property(cam,"fov",fov0 - 11.0*strength,0.05)
	t.tween_property(cam,"fov",fov0,0.45).set_trans(Tween.TRANS_SINE)
	h.anims.rattle(0.12*strength)
	if h.get("pov") != null: h.pov.flinch()

func hit(strength: float = 1.0) -> void:
	h.sound.sting(0.0)
	h.sound.slam()
	if rng.randf() < 0.7: h.sound.shriek()
	screen_flash(Color(0.86,0.92,0.95,0.55*strength))
	punch(strength)

func lead_in() -> void:
	# Two to five seconds where the night goes quiet and something breathes.
	var wait := rng.randf_range(2.0,5.0)
	h.sound.silence(wait + 1.5)
	if rng.randf() < 0.75: h.sound.breathe()
	await h.get_tree().create_timer(wait).timeout

# A dark smeared hand on the glass; the fingers drag down a little.
var print_tex: ImageTexture
func hand_texture() -> ImageTexture:
	if print_tex != null: return print_tex
	var img := Image.create(32,40,false,Image.FORMAT_RGBA8)
	img.fill(Color(0,0,0,0))
	var ink := Color(0.2,0.08,0.06,0.92)
	for y in range(18,34):
		for x in range(7,25):
			var dx := (x-16.0)/9.0
			var dy := (y-26.0)/8.5
			if dx*dx+dy*dy < 1.0 and randf() > 0.12: img.set_pixel(x,y,ink)
	for f in [[8,10],[12,4],[17,3],[22,7]]:
		for y in range(f[1],20):
			for x in range(f[0],f[0]+3):
				if randf() > 0.15: img.set_pixel(x,y,ink)
	for x in range(25,28):
		for y in range(20,27): img.set_pixel(x,y,ink)
	# Drags and drips under the palm.
	for d in [[10,34,39],[15,33,40],[20,34,38]]:
		for y in range(d[1],d[2]): img.set_pixel(d[0],y,Color(ink.r,ink.g,ink.b,ink.a*0.8))
	print_tex = ImageTexture.create_from_image(img)
	return print_tex

func mark(at: Vector3, facing: float, flip: bool) -> void:
	var sp := Sprite3D.new()
	# v62: Codex' two hand prints when the file is there.
	if ResourceLoader.exists("res://art/handprints_glass.png"):
		sp.texture = load("res://art/handprints_glass.png")
		sp.pixel_size = 0.42/sp.texture.get_width()
	else:
		sp.texture = hand_texture()
		sp.pixel_size = 0.0075
	sp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	sp.shaded = false
	sp.flip_h = flip
	sp.position = at
	sp.rotation_degrees = Vector3(0,facing,rng.randf_range(-12,12))
	h.world.add_child(sp)
	marks.append(sp)

func clear_marks() -> void:
	for m in marks:
		if is_instance_valid(m): m.queue_free()
	marks.clear()


# ---- rear window ----
# Three ways it can go, so you never know which: it slams up at once; it
# rises slowly and only stares, then lunges; or it comes, goes, and comes
# back on the other side when you think it's over.

func glass_strike() -> void:
	if h.detail_mode != "rear" or h.dusk.face == null: return
	var face: Sprite3D = h.dusk.face
	face.visible = true
	face.scale = Vector3.ONE*0.76
	h.sound.slam()
	h.sound.sting(0.0)
	var t: Tween = h.create_tween()
	t.tween_property(face,"scale",Vector3.ONE,0.075).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.tween_interval(0.28)
	t.tween_property(face,"scale",Vector3.ONE*0.84,0.09)
	await t.finished
	face.visible = false
	if h.detail_mode == "rear":
		mark(Vector3(-0.3,1.9,-4.49),0,false)
		mark(Vector3(0.3,1.84,-4.49),0,true)

func rear() -> void:
	await lead_in()
	if h.detail_mode != "rear": return
	if rng.randf() < 0.2 and h.dusk.face != null:
		await glass_strike()
		return
	var p := figure(h.world)
	var root: Node3D = p.holder
	root.rotation_degrees.y = 180
	root.scale = Vector3.ONE*1.1
	var rest := at_pane(p,Vector3(0.0,0.08,-4.66),1.99,-4.56,1.0) if p.has("body") else Vector3(0.12,0.08,-4.66)
	var light := flash(h.world,Vector3(-0.2,2.1,-3.95) if p.has("body") else Vector3(-0.25,1.75,-4.42),Color("a8bccc"))
	var style := rng.randi_range(0,2)
	var t: Tween = h.create_tween()
	if style == 1:
		# Rises slowly into the frame, dimly lit, and just looks at you.
		root.position = rest + Vector3(0.0,-1.3,-0.6)
		pose_at_glass(p,10)
		t.tween_property(root,"position",rest + Vector3(0,0,-0.6),2.4).set_trans(Tween.TRANS_SINE)
		t.parallel().tween_property(light,"light_energy",0.35,2.4)
		t.tween_interval(rng.randf_range(0.8,2.2))
		t.tween_property(root,"position",rest,0.07).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	else:
		root.position = rest + Vector3(rng.randf_range(-0.3,0.3),-1.3,0)
		pose_at_glass(p,40)
		t.tween_property(root,"position",rest,0.06).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(light,"light_energy",1.6,0.05)
	t.tween_callback(func():
		pose_at_glass(p,104)
		hit()
		mark(Vector3(-0.3,1.9,-4.49),0,false)
		mark(Vector3(0.3,1.84,-4.49),0,true))
	for i in 8:
		t.tween_callback(func():
			p.head.rotation_degrees.z = rng.randf_range(-26,26)
			p.jaw.rotation_degrees.x = rng.randf_range(14,34))
		t.parallel().tween_property(light,"light_energy",rng.randf_range(0.4,1.6),0.05)
		t.tween_interval(rng.randf_range(0.06,0.14))
	t.tween_property(light,"light_energy",0.0,0.12)
	t.tween_property(root,"position",rest + Vector3(0,-1.4,0),0.2).set_trans(Tween.TRANS_SINE)
	await t.finished
	if style == 2 and h.detail_mode == "rear":
		# You think it's gone. Silence, then it's back, on the other side.
		h.sound.silence(3.0)
		await h.get_tree().create_timer(rng.randf_range(1.2,2.4)).timeout
		root.position = rest + Vector3(-0.55,-1.3,0)
		var t2: Tween = h.create_tween()
		t2.tween_property(root,"position",rest + Vector3(-0.4,0,0),0.05)
		t2.parallel().tween_property(light,"light_energy",1.8,0.04)
		t2.tween_callback(func():
			hit(1.2)
			mark(Vector3(-0.5,1.78,-4.49),0,false))
		t2.tween_interval(0.5)
		t2.tween_property(light,"light_energy",0.0,0.1)
		t2.tween_property(root,"position",rest + Vector3(-0.4,-1.4,0),0.18)
		await t2.finished
	root.queue_free()
	light.queue_free()

# ---- windshield, as you fall asleep ----

func windshield() -> void:
	await lead_in()
	var p := figure(h.world)
	var root: Node3D = p.holder
	# The painted view stands close behind the windshield: flattened a little,
	# the whole body fits in between.
	root.scale = Vector3(1.2,1.2,0.62) if p.has("body") else Vector3.ONE*1.2
	var rest := at_pane(p,Vector3(0.05,0.0,5.5),2.02,5.38,-1.0) if p.has("body") else Vector3(0.12,0.0,5.5)
	root.position = rest + Vector3(0,-1.4,0)
	pose_at_glass(p,36)
	var light := flash(h.world,Vector3(0.2,2.15,4.75) if p.has("body") else Vector3(0.3,1.7,5.3),Color("a8bccc"))
	var t: Tween = h.create_tween()
	t.tween_property(root,"position",rest,0.07).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(light,"light_energy",1.6,0.05)
	t.parallel().tween_property(h.camera,"rotation_degrees",Vector3(-4,180,0),0.1)
	t.tween_callback(func():
		pose_at_glass(p,108)
		hit(1.2)
		mark(Vector3(-0.34,1.72,5.36),180,false)
		mark(Vector3(0.52,1.68,5.36),180,true))
	for i in 9:
		t.tween_callback(func():
			p.head.rotation_degrees.z = rng.randf_range(-24,24)
			p.jaw.rotation_degrees.x = rng.randf_range(14,36))
		t.parallel().tween_property(light,"light_energy",rng.randf_range(0.4,1.6),0.05)
		t.tween_interval(rng.randf_range(0.07,0.13))
	# A second slam with both hands before it drops away.
	t.tween_callback(func():
		h.sound.slam(4.0)
		punch(0.7))
	t.tween_interval(0.25)
	t.tween_property(light,"light_energy",0.0,0.1)
	t.tween_callback(root.queue_free)
	t.tween_callback(light.queue_free)
	await t.finished

# ---- v56: low mood: something stands at the back of the camper ----
# For a fraction of a second, between two flickers of the lamp. Then nothing,
# and no hand prints: it was never there.

func glimpse() -> void:
	var lights: Array = h.nightfx.cabin_lights()
	var base := {}
	for l in lights: base[l] = l.light_energy
	var p := figure(h.world)
	var root: Node3D = p.holder
	root.rotation_degrees.y = 180
	root.position = Vector3(rng.randf_range(-0.4,0.4),0.0,-3.3)
	p.head.rotation_degrees.z = 22
	root.visible = false
	# Off, then on: and it's there. Off again, on: gone.
	for l in lights: l.light_energy = base[l]*0.06
	await h.get_tree().create_timer(0.08).timeout
	for l in lights: l.light_energy = base[l]*0.8
	root.visible = true
	await h.get_tree().create_timer(0.22).timeout
	for l in lights: l.light_energy = base[l]*0.06
	await h.get_tree().create_timer(0.12).timeout
	root.visible = false
	for l in lights: l.light_energy = base[l]
	root.queue_free()
	h.sound.heart.volume_db = -6.0
	h.message.text = "There was someone at the back of the camper. There is no one at the back of the camper."
	h.survival.change_mood(-2)

# ---- v55: you open the door and it is right there ----

func door_lunge() -> void:
	h.animation_busy = true
	var cam: Camera3D = h.camera
	var saved: Transform3D = cam.transform
	var saved_fov: float = cam.fov
	var hinge: Node3D = h.get_meta("side_door")
	var probe := Transform3D(Basis(),Vector3(0.55,1.66,0.62)).looking_at(Vector3(3.6,1.4,1.1),Vector3.UP)
	var t: Tween = h.create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	t.tween_property(cam,"transform",probe,0.35)
	t.tween_property(cam,"fov",64.0,0.35)
	await t.finished
	var p := figure(h.world)
	var root: Node3D = p.holder
	root.rotation_degrees.y = 90
	root.scale = Vector3.ONE*1.08
	root.position = Vector3(2.75,-0.25,1.08)
	pose_at_glass(p,70)
	if p.has("body"):
		# Behind the door it stands and waits; no hand comes through the wood.
		p.body.play("Idle",0.0)
		root.position.x = 3.15
	var light := flash(h.world,Vector3(1.6,1.8,1.0),Color("a8bccc"))
	var door: Tween = h.create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	door.tween_property(hinge,"rotation_degrees:y",40.0,0.35)
	await door.finished
	await h.get_tree().create_timer(0.25).timeout
	var go: Tween = h.create_tween()
	if p.has("body"): go.tween_callback(func(): p.body.play("Reach",0.04,2.0))
	go.tween_property(root,"position",Vector3(2.3,0.0,1.08),0.08).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	go.parallel().tween_property(light,"light_energy",1.8,0.05)
	go.tween_callback(func():
		if not p.has("body"): pose_at_glass(p,110)
		hit(1.3))
	for i in 6:
		go.tween_callback(func():
			p.head.rotation_degrees.z = rng.randf_range(-26,26)
			p.jaw.rotation_degrees.x = rng.randf_range(16,36))
		go.tween_interval(0.08)
	if p.has("body"): go.tween_property(root,"position:x",3.3,0.08)
	go.tween_property(hinge,"rotation_degrees:y",0.0,0.12)
	if p.has("body"): go.tween_callback(root.hide)
	else: go.parallel().tween_property(root,"position",Vector3(2.9,-0.2,1.08),0.15)
	go.tween_callback(func():
		h.sound.slam(3.0)
		h.anims.rattle(0.08))
	go.tween_property(light,"light_energy",0.0,0.1)
	await go.finished
	root.queue_free()
	light.queue_free()
	var back: Tween = h.create_tween().set_parallel()
	back.tween_property(cam,"transform",saved,0.4)
	back.tween_property(cam,"fov",saved_fov,0.4)
	await back.finished
	h.animation_busy = false

# ---- v54: the lights die while you sit there ----
# The lamps stutter and go out. In the dark, a flash shows a figure at the
# far end, at the rear window. Dark again. The next flash: it is gone. Then
# something hits the side of the camper right next to you.

func blackout() -> void:
	h.animation_busy = true
	h.sound.silence(9.0)
	var lights: Array = h.nightfx.cabin_lights()
	var base := {}
	for l in lights: base[l] = l.light_energy
	for k in 5:
		for l in lights: l.light_energy = base[l]*(0.0 if k%2 == 0 else rng.randf_range(0.2,0.8))
		await h.get_tree().create_timer(rng.randf_range(0.05,0.2)).timeout
	for l in lights: l.light_energy = base[l]*0.02
	h.message.text = ""
	h.sound.breathe()
	await h.get_tree().create_timer(rng.randf_range(1.6,2.8)).timeout
	var p := figure(h.world)
	var root: Node3D = p.holder
	root.rotation_degrees.y = 180
	root.position = at_pane(p,Vector3(rng.randf_range(-0.15,0.2),0.1,-4.66),1.86,-4.56,1.0)
	pose_at_glass(p,20)
	p.head.rotation_degrees.z = 18
	# The rear curtains are open. You closed them. Your eyes go to the window.
	h.set_rear_curtains(true)
	var cam: Camera3D = h.camera
	var saved_rot: Vector3 = cam.rotation_degrees
	var saved_fov: float = cam.fov
	var look: Tween = h.create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	look.tween_property(cam,"rotation_degrees",Vector3(1.4,2.6,0),0.7)
	look.tween_property(cam,"fov",22.0,0.7)
	await h.get_tree().create_timer(0.75).timeout
	var light := flash(h.world,Vector3(0,1.9,-4.15),Color("c8d8e8"))
	light.omni_range = 4.5
	for i in 2:
		light.light_energy = 4.0
		h.anims.rattle(0.01)
		await h.get_tree().create_timer(0.09).timeout
		light.light_energy = 0.0
		await h.get_tree().create_timer(0.12).timeout
	await h.get_tree().create_timer(rng.randf_range(1.4,2.4)).timeout
	root.visible = false
	light.light_energy = 4.0
	await h.get_tree().create_timer(0.1).timeout
	light.light_energy = 0.0
	await h.get_tree().create_timer(rng.randf_range(0.9,1.8)).timeout
	hit(1.3)
	h.play_door_rattle()
	var back: Tween = h.create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	back.tween_property(cam,"rotation_degrees",saved_rot,0.25)
	back.tween_property(cam,"fov",saved_fov,0.25)
	await h.get_tree().create_timer(0.55).timeout
	cam.fov = saved_fov
	cam.rotation_degrees = saved_rot
	for l in lights:
		if is_instance_valid(l): l.light_energy = base[l]
	mark(Vector3(-0.3,1.9,-4.49),0,false)
	mark(Vector3(0.28,1.8,-4.49),0,true)
	root.queue_free()
	light.queue_free()
	h.message.text = "The lights came back. The rear curtains are open. There are hand prints on the glass."
	h.animation_busy = false

# ---- peephole: the head in its own little world, shown through the lens ----

func peephole_texture() -> Array:
	var vp := SubViewport.new()
	vp.size = Vector2i(320,180)
	vp.own_world_3d = true
	vp.transparent_bg = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	h.add_child(vp)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0,0,0,0)
	e.ambient_light_color = Color("30383c")
	e.ambient_light_energy = 0.6
	env.environment = e
	vp.add_child(env)
	var p := figure(vp)
	var root: Node3D = p.holder
	pose_at_glass(p,100)
	p.jaw.rotation_degrees.x = 32
	p.head.rotation_degrees = Vector3(-14,18,-24)
	p.torso.rotation_degrees.x = 18
	var cam := Camera3D.new()
	cam.fov = 50
	cam.position = Vector3(0.12,1.72,-0.95)
	cam.rotation_degrees = Vector3(4,180,0)
	vp.add_child(cam)
	if p.has("body"):
		# The lens sits right in front of whoever came, at their own height.
		p.body.press()
		p.body.player.advance(0.0)
		cam.position = p.body.eye()+p.body.facing()*0.52+Vector3(0.04,-0.03,0)
		cam.look_at(p.body.eye()+Vector3(0,-0.03,0),Vector3(0.18,1,0))
		cam.fov = 58
	var key := OmniLight3D.new()
	key.position = Vector3(-0.6,1.5,-0.45)
	key.light_energy = 1.4
	key.omni_range = 2.0
	key.light_color = Color("d8e4e0")
	if p.has("body"):
		key.position = cam.position+Vector3(-0.22,0.2,0)
		key.light_energy = 1.7
	vp.add_child(key)
	return [vp,p]
