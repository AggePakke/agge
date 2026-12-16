extends Node3D
# Still Here v69 (Agge 2026-12-16): the title scene. Dusk, seen from above:
# the house you're about to leave, Dad's camper on the gravel outside, a lit
# window, the pines close around. The menu sits on the left. Built from plain
# boxes and cones far from the cabin; the main camera visits and comes back.

var h
var saved_xform: Transform3D
var saved_fov := 68.0
var hud_was := true
var cam_t := 0.0
const AT := Vector3(80,0,0)
const CAM_FROM := Vector3(-9.0,11.0,17.0)
const LOOK := Vector3(-3.6,0.4,-0.6)

func setup(host) -> void:
	h = host
	position = AT
	h.world.add_child(self)
	build()
	saved_xform = h.camera.global_transform
	saved_fov = h.camera.fov
	if h.ui != null and h.ui.hud != null:
		hud_was = h.ui.hud.visible
		h.ui.hud.visible = false
	for n in [h.message, h.ui.sign if h.ui != null else null]:
		if n != null: n.visible = false
	h.sun.visible = false
	place_camera(0.0)

func place_camera(sway: float) -> void:
	h.camera.fov = 38.0
	h.camera.global_position = AT + CAM_FROM + Vector3(sway,0,0)
	h.camera.look_at(AT + LOOK)

func _process(delta: float) -> void:
	# A very slow drift, like someone watching from the trees.
	cam_t += delta
	place_camera(sin(cam_t*0.08)*0.6)

func leave() -> void:
	h.camera.global_transform = saved_xform
	h.camera.fov = saved_fov
	if h.ui != null and h.ui.hud != null: h.ui.hud.visible = hud_was
	for n in [h.message, h.ui.sign if h.ui != null else null]:
		if n != null: n.visible = true
	h.sun.visible = true
	queue_free()

func mat(hex: String, glow := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(hex)
	m.roughness = 1.0
	if glow > 0.0:
		m.emission_enabled = true
		m.emission = Color(hex)
		m.emission_energy_multiplier = glow
	return m

func bx(at: Vector3, size: Vector3, m: Material, rot := Vector3.ZERO) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	n.mesh = mesh
	n.material_override = m
	n.position = at
	n.rotation_degrees = rot
	add_child(n)
	return n

func pine(at: Vector3, height: float, m: Material, trunk: Material) -> void:
	var t := MeshInstance3D.new()
	var tm := CylinderMesh.new()
	tm.top_radius = 0.09
	tm.bottom_radius = 0.12
	tm.height = height*0.3
	tm.radial_segments = 5
	t.mesh = tm
	t.material_override = trunk
	t.position = at + Vector3(0,height*0.15,0)
	add_child(t)
	for i in 3:
		var c := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.0
		cm.bottom_radius = height*(0.32 - i*0.07)
		cm.height = height*0.45
		cm.radial_segments = 6
		c.mesh = cm
		c.material_override = m
		c.position = at + Vector3(0,height*(0.42 + i*0.2),0)
		add_child(c)

func build() -> void:
	var grass := mat("33402f")
	var gravel := mat("6b6458")
	var siding := mat("9a948a")
	var roof := mat("3b2f2c")
	var trim := mat("d8d0bc")
	var dark := mat("1a1c22")
	var lit := mat("f2b860",2.2)
	var cream := mat("d9ccae")
	var stripe := mat("7a4a2e")
	var glass := mat("2a3646")
	var tire := mat("141414")
	var needles := mat("1f3326")
	var bark := mat("3a2c22")
	# Ground: grass, a gravel drive from the road to the house.
	bx(Vector3(0,-0.05,0),Vector3(44,0.1,44),grass)
	bx(Vector3(2.2,0.0,2.5),Vector3(3.2,0.04,13),gravel)
	bx(Vector3(-2,0.0,9),Vector3(30,0.05,2.6),mat("2c2c2e"))   # the road
	# The house.
	bx(Vector3(-2.6,1.5,-2.6),Vector3(6.0,3.0,5.0),siding)
	bx(Vector3(-2.6,3.0,-1.25),Vector3(6.4,0.18,2.9),roof,Vector3(32,0,0))
	bx(Vector3(-2.6,3.0,-3.95),Vector3(6.4,0.18,2.9),roof,Vector3(-32,0,0))
	bx(Vector3(-0.8,3.7,-3.4),Vector3(0.5,1.4,0.5),mat("5a4038"))     # chimney
	bx(Vector3(-2.6,1.0,-0.08),Vector3(0.9,2.0,0.08),dark)            # open door
	bx(Vector3(-2.6,0.12,0.5),Vector3(2.2,0.24,1.1),trim)             # step
	for x in [-4.4,-0.8]:
		bx(Vector3(x,1.7,-0.05),Vector3(1.0,0.9,0.08),dark)
		bx(Vector3(x,1.7,-0.05),Vector3(1.12,1.02,0.04),trim)
	bx(Vector3(-4.4,1.7,0.0),Vector3(0.9,0.8,0.04),lit)              # one window still lit
	bx(Vector3(0.42,1.7,-2.6),Vector3(0.08,0.9,1.0),dark)
	# Dad's camper on the gravel, nose to the road, side door open.
	var c := Vector3(2.2,0,2.4)
	bx(c+Vector3(0,1.55,0),Vector3(2.3,2.1,5.0),cream)
	bx(c+Vector3(0,1.0,0),Vector3(2.32,0.28,5.02),stripe)
	bx(c+Vector3(0,2.65,-0.2),Vector3(2.0,0.12,3.8),mat("bfb398"))
	bx(c+Vector3(0,0.95,3.0),Vector3(2.2,1.3,1.2),cream)               # cab
	bx(c+Vector3(0,1.85,2.45),Vector3(2.1,0.7,0.12),glass,Vector3(-28,0,0))
	bx(c+Vector3(0,1.25,3.62),Vector3(1.9,0.45,0.05),glass)
	bx(c+Vector3(-1.17,1.8,-0.9),Vector3(0.05,0.6,1.4),glass)
	bx(c+Vector3(-1.17,1.75,0.95),Vector3(0.05,1.5,0.72),lit)          # door open, lamp on inside
	bx(c+Vector3(-1.8,1.15,0.95),Vector3(0.06,1.6,0.72),cream,Vector3(0,-55,0))
	bx(c+Vector3(0,2.9,-1.3),Vector3(1.4,0.35,1.2),mat("5b5246"))      # gear on the roof
	for z in [-1.6,2.7]:
		for x in [-1.15,1.15]:
			var w := MeshInstance3D.new()
			var cm := CylinderMesh.new()
			cm.top_radius = 0.42
			cm.bottom_radius = 0.42
			cm.height = 0.3
			cm.radial_segments = 10
			w.mesh = cm
			w.material_override = tire
			w.rotation_degrees = Vector3(0,0,90)
			w.position = c + Vector3(x,0.42,z)
			add_child(w)
	# Boxes carried out of the house, on the way to the camper.
	bx(Vector3(-0.7,0.2,0.9),Vector3(0.5,0.4,0.4),mat("8a6a44"))
	bx(Vector3(0.4,0.15,1.4),Vector3(0.35,0.3,0.35),mat("6a7a52"))
	# Mailbox and fence by the road.
	bx(Vector3(4.6,0.55,7.4),Vector3(0.1,1.1,0.1),bark)
	bx(Vector3(4.6,1.15,7.4),Vector3(0.3,0.25,0.5),mat("4f5a5e"))
	for i in 9: bx(Vector3(-11.0+i*1.3,0.45,7.6),Vector3(0.1,0.9,0.1),bark)
	bx(Vector3(-5.8,0.7,7.6),Vector3(10.6,0.07,0.05),bark)
	# Pines, close and dark.
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i in 46:
		var a := rng.randf()*TAU
		var r := rng.randf_range(9.0,17.0)
		var at := Vector3(cos(a)*r,0,sin(a)*r - 3.0)
		if at.z > 6.0 and at.x > -8.0: continue      # leave the road and the view open
		if at.z > 1.0 and at.x < 0.0: continue       # nothing between the camera and the house
		pine(at,rng.randf_range(4.5,8.5),needles,bark)
	# Dusk light: cold sky, one warm window, the camper lamp.
	var moon := DirectionalLight3D.new()
	moon.rotation_degrees = Vector3(-38,-30,0)
	moon.light_color = Color("8fa3c8")
	moon.light_energy = 0.55
	moon.shadow_enabled = true
	add_child(moon)
	for spot in [[Vector3(-4.4,1.7,0.7),Color("f2b860"),2.2],[c+Vector3(-1.8,1.6,0.95),Color("f0c27a"),1.8]]:
		var o := OmniLight3D.new()
		o.position = spot[0]
		o.light_color = spot[1]
		o.light_energy = spot[2]
		o.omni_range = 4.5
		add_child(o)
