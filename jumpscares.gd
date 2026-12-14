extends Node
# Still Here v50: the jumpscares use real 3D figures now, built from the same
# angular zombie model as the house (zombie_model.gd), instead of flat
# sprites. A cold flash lights them for a moment, the hands slam the glass,
# the jaw drops, the head twitches. The peephole renders the head in its own
# little world and shows it through the fisheye.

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
	var model = preload("res://zombie_model.gd").new(self)
	var parts: Dictionary = model.build(rng.randi_range(0,2))
	holder.add_child(parts.root)
	parts["holder"] = holder
	darken(holder,0.5)
	return parts

# Out there it is night: the figure should be a dim shape until the flash.
func darken(node: Node, k: float) -> void:
	for c in node.get_children():
		if c is MeshInstance3D and c.material_override is StandardMaterial3D:
			var m: StandardMaterial3D = c.material_override.duplicate()
			if m.shading_mode != BaseMaterial3D.SHADING_MODE_UNSHADED:
				m.albedo_color = Color(m.albedo_color.r*k,m.albedo_color.g*k*1.02,m.albedo_color.b*k*1.08)
			c.material_override = m
		darken(c,k)

# Hands flat on the glass either side of the face, jaw open, head cocked.
func pose_at_glass(p: Dictionary, reach: float) -> void:
	p.arm_l.rotation_degrees = Vector3(reach*0.62,0,-28)
	p.arm_r.rotation_degrees = Vector3(reach*0.66,0,26)
	p.fore_l.rotation_degrees = Vector3(reach*0.7,0,10)
	p.fore_r.rotation_degrees = Vector3(reach*0.64,0,-10)
	p.jaw.rotation_degrees.x = 24
	p.head.rotation_degrees = Vector3(-6,0,rng.randf_range(-14,14))

func flash(parent: Node3D, at: Vector3, color: Color) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.light_color = color
	l.omni_range = 2.4
	l.light_energy = 0.0
	l.position = at
	parent.add_child(l)
	return l

# ---- rear window ----

func rear() -> void:
	var p := figure(h.world)
	var root: Node3D = p.holder
	root.rotation_degrees.y = 180
	root.scale = Vector3.ONE*1.04
	var rest := Vector3(0.12,0.12,-4.74)
	root.position = rest + Vector3(0,-1.3,0)
	pose_at_glass(p,40)
	var light := flash(h.world,Vector3(-0.25,1.75,-4.42),Color("a8bccc"))
	var t: Tween = h.create_tween()
	t.tween_property(root,"position",rest,0.08).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(light,"light_energy",1.3,0.06)
	t.tween_callback(func():
		pose_at_glass(p,104)
		h.sound.sting()
		h.anims.rattle(0.06))
	for i in 6:
		t.tween_callback(func(): p.head.rotation_degrees.z = rng.randf_range(-22,22))
		t.parallel().tween_property(light,"light_energy",rng.randf_range(0.5,1.4),0.05)
		t.tween_interval(0.09)
	t.tween_property(light,"light_energy",0.0,0.12)
	t.tween_property(root,"position",rest + Vector3(0,-1.4,0),0.25).set_trans(Tween.TRANS_SINE)
	t.tween_callback(root.queue_free)
	t.tween_callback(light.queue_free)
	await t.finished

# ---- windshield, as you fall asleep ----

func windshield() -> void:
	var p := figure(h.world)
	var root: Node3D = p.holder
	root.scale = Vector3.ONE*1.16
	var rest := Vector3(0.12,0.0,5.6)
	root.position = rest + Vector3(0,-1.4,0)
	pose_at_glass(p,36)
	var light := flash(h.world,Vector3(0.3,1.7,5.36),Color("a8bccc"))
	var t: Tween = h.create_tween()
	t.tween_property(root,"position",rest,0.09).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(light,"light_energy",1.3,0.07)
	t.tween_callback(func():
		pose_at_glass(p,108)
		h.sound.sting()
		h.anims.rattle(0.05))
	t.parallel().tween_property(h.camera,"rotation_degrees",Vector3(-4,180,0),0.12)
	for i in 7:
		t.tween_callback(func(): p.head.rotation_degrees.z = rng.randf_range(-20,20))
		t.tween_interval(0.1)
	t.tween_property(light,"light_energy",0.0,0.1)
	t.tween_callback(root.queue_free)
	t.tween_callback(light.queue_free)
	await t.finished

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
	var key := OmniLight3D.new()
	key.position = Vector3(-0.6,1.5,-0.45)
	key.light_energy = 1.4
	key.omni_range = 2.0
	key.light_color = Color("d8e4e0")
	vp.add_child(key)
	return [vp,p]
