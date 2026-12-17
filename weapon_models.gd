extends RefCounted
# Still Here v69 (Agge): what you carry into a house is a real 3D object in
# front of the camera: a crowbar, a hatchet, a pocketknife, a folding saw, a
# flashlight. No hands or arms (the player's body is never shown); the tool
# is held low at the edge of the view and swings when you strike.
# Real sizes, few faces, flat pixel-style colours so it matches the cabin.

static func flat(hex: String, rough := 0.8, metal := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(hex)
	m.roughness = rough
	m.metallic = metal
	return m

static func box(parent: Node3D, at: Vector3, size: Vector3, mat: Material, rot := Vector3.ZERO) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	n.mesh = mesh
	n.material_override = mat
	n.position = at
	n.rotation_degrees = rot
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(n)
	return n

static func rod(parent: Node3D, at: Vector3, radius: float, length: float, mat: Material, rot := Vector3.ZERO, sides := 6) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = length
	mesh.radial_segments = sides
	mesh.rings = 1
	n.mesh = mesh
	n.material_override = mat
	n.position = at
	n.rotation_degrees = rot
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(n)
	return n

# Which items are held like a weapon, and how hard they hit.
# knock: seconds a struck zombie stays down/back. wear: chance a hit wears it.
const WEAPONS := {
	"Crowbar":{"knock":3.6,"reach":1.9,"down":true},
	"Hatchet":{"knock":3.2,"reach":1.7,"down":true},
	"Hand saw":{"knock":1.6,"reach":1.6,"down":false},
	"Pocketknife":{"knock":1.2,"reach":1.3,"down":false},
}

# Builds the model with its grip at the origin, pointing up (+Y) and the
# striking edge facing -Z (away from you).
static func build(label: String) -> Node3D:
	var root := Node3D.new()
	root.name = label.replace(" ","_")
	match label:
		"Crowbar":
			var red := flat("8e2a22",0.55,0.3)
			var steel := flat("3c3c3e",0.45,0.6)
			# Straight shaft, a hooked claw on top, a flat chisel at the bottom.
			rod(root,Vector3(0,0.30,0),0.011,0.62,red)
			rod(root,Vector3(0,0.66,-0.035),0.011,0.12,red,Vector3(-38,0,0))
			rod(root,Vector3(0,0.70,-0.10),0.011,0.09,red,Vector3(-100,0,0))
			box(root,Vector3(0,0.69,-0.145),Vector3(0.024,0.012,0.03),steel,Vector3(-14,0,0))
			box(root,Vector3(0,-0.02,0.0),Vector3(0.026,0.05,0.008),steel)
			# Worn paint near the grip.
			box(root,Vector3(0,0.06,0),Vector3(0.024,0.1,0.024),flat("5a2018",0.9))
		"Hatchet":
			var wood := flat("8a5a32",0.9)
			var head := flat("4a4c50",0.4,0.7)
			var edge := flat("b8bcc0",0.3,0.8)
			rod(root,Vector3(0,0.19,0),0.016,0.40,wood)
			box(root,Vector3(0,-0.01,0),Vector3(0.036,0.03,0.036),flat("3a2a1c",0.9))
			box(root,Vector3(0,0.37,-0.035),Vector3(0.026,0.06,0.11),head)
			box(root,Vector3(0,0.37,-0.10),Vector3(0.014,0.09,0.024),edge)
			box(root,Vector3(0,0.37,0.035),Vector3(0.03,0.05,0.03),head)
		"Pocketknife":
			var grip := flat("7a2a22",0.6)
			var blade := flat("c4c8cc",0.25,0.85)
			box(root,Vector3(0,0.04,0),Vector3(0.022,0.10,0.014),grip)
			box(root,Vector3(0,0.06,0.0),Vector3(0.006,0.02,0.016),flat("d8d0b0",0.4,0.5))
			box(root,Vector3(0,0.135,-0.002),Vector3(0.004,0.09,0.018),blade)
			box(root,Vector3(0,0.185,-0.006),Vector3(0.004,0.02,0.010),blade,Vector3(18,0,0))
		"Hand saw":
			var grip := flat("e0a020",0.6)
			var blade := flat("9a9ea2",0.35,0.7)
			box(root,Vector3(0,0.05,0),Vector3(0.026,0.13,0.034),grip)
			box(root,Vector3(0,0.27,-0.006),Vector3(0.003,0.32,0.034),blade)
			# Teeth: a darker strip on the cutting side.
			box(root,Vector3(0,0.27,-0.026),Vector3(0.004,0.30,0.008),flat("5e6266",0.6,0.5))
		"Flashlight":
			var body := flat("2a2c2e",0.5,0.3)
			rod(root,Vector3(0,0.08,0),0.016,0.16,body,Vector3.ZERO,8)
			rod(root,Vector3(0,0.18,0),0.024,0.05,body,Vector3.ZERO,8)
			var lens := flat("fff2c0")
			lens.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			rod(root,Vector3(0,0.206,0),0.019,0.004,lens,Vector3.ZERO,8)
			box(root,Vector3(0,0.11,-0.017),Vector3(0.008,0.016,0.006),flat("7a1a14"))
		# Agge 2026-12-17: every handheld item has a small 3D model that floats up
		# in front of you when you use it. Never a hand: the thing moves on its own.
		"Fishing rod":
			var cork := flat("b08a5a",0.9)
			var blank := flat("2e3a2c",0.5,0.2)
			rod(root,Vector3(0,0.08,0),0.014,0.16,cork,Vector3.ZERO,8)
			rod(root,Vector3(0,0.55,0),0.006,0.80,blank,Vector3.ZERO,6)
			box(root,Vector3(0.02,0.19,0),Vector3(0.04,0.03,0.03),flat("6a6e72",0.4,0.6))
			rod(root,Vector3(0.045,0.19,0),0.022,0.012,flat("9ea2a6",0.3,0.7),Vector3(0,0,90),10)
			for y in [0.4,0.62,0.84]: box(root,Vector3(0,y,-0.01),Vector3(0.004,0.004,0.016),flat("c8ccd0",0.3,0.8))
		"Flare":
			var tube := flat("c4281c",0.6)
			rod(root,Vector3(0,0.11,0),0.017,0.22,tube,Vector3.ZERO,8)
			rod(root,Vector3(0,0.235,0),0.019,0.03,flat("2a2a2a",0.8),Vector3.ZERO,8)
			box(root,Vector3(0,0.12,-0.018),Vector3(0.012,0.06,0.002),flat("f0e6c8",0.9))
		"Matches":
			var box_mat := flat("c9a24a",0.9)
			box(root,Vector3(0,0.03,0),Vector3(0.05,0.07,0.016),box_mat)
			box(root,Vector3(0,0.03,-0.0085),Vector3(0.04,0.05,0.001),flat("8a2a1c",0.9))
			box(root,Vector3(0.026,0.03,0),Vector3(0.002,0.06,0.012),flat("5a3a2a",1.0))
			var stick := Node3D.new()
			stick.name = "stick"
			stick.position = Vector3(0,0.09,0)
			root.add_child(stick)
			box(stick,Vector3(0,0.02,0),Vector3(0.004,0.05,0.004),flat("e8d6a8",0.9))
			box(stick,Vector3(0,0.048,0),Vector3(0.007,0.01,0.007),flat("9a1e14",0.8))
		"Storm lighter":
			var brass := flat("9c7a3c",0.35,0.7)
			box(root,Vector3(0,0.03,0),Vector3(0.038,0.06,0.014),brass)
			var lid := Node3D.new()
			lid.name = "lid"
			lid.position = Vector3(0.019,0.06,0)
			root.add_child(lid)
			box(lid,Vector3(-0.019,0.012,0),Vector3(0.038,0.024,0.014),brass)
			box(root,Vector3(0,0.068,0),Vector3(0.012,0.016,0.008),flat("4a4a4a",0.5,0.6))
		"Binoculars":
			var shell := flat("2c3328",0.7)
			for x in [-0.034,0.034]:
				rod(root,Vector3(x,0,0),0.024,0.11,shell,Vector3(90,0,0),10)
				rod(root,Vector3(x,0,0.058),0.018,0.012,flat("101214",0.4,0.4),Vector3(90,0,0),10)
				var glass := flat("6aa0b0",0.1,0.3)
				rod(root,Vector3(x,0,-0.056),0.02,0.004,glass,Vector3(90,0,0),10)
			box(root,Vector3(0,0.0,0),Vector3(0.04,0.018,0.05),shell)
		"Canteen":
			var tin := flat("5a6a4a",0.6,0.3)
			rod(root,Vector3(0,0.09,0),0.07,0.17,tin,Vector3.ZERO,12)
			rod(root,Vector3(0,0.19,0),0.016,0.03,flat("2a2a2a",0.6),Vector3.ZERO,8)
			box(root,Vector3(0,0.09,0.072),Vector3(0.11,0.13,0.004),flat("6a5236",0.9))
		"Water filter":
			var blue := flat("3a6a9a",0.5)
			rod(root,Vector3(0,0.08,0),0.022,0.16,blue,Vector3.ZERO,10)
			rod(root,Vector3(0,0.17,0),0.01,0.03,flat("e0e0e0",0.6),Vector3.ZERO,8)
			rod(root,Vector3(0,-0.005,0),0.016,0.012,flat("e0e0e0",0.6),Vector3.ZERO,8)
		"Water tablets":
			var foil := flat("c8ccd0",0.3,0.8)
			box(root,Vector3(0,0.04,0),Vector3(0.07,0.08,0.006),foil)
			for i in 4: rod(root,Vector3(-0.018+0.036*(i%2),0.02+0.04*(i/2),-0.004),0.01,0.006,flat("f4f4f0"),Vector3(90,0,0),8)
		"Medicine":
			var amber := flat("9a5a1e",0.2,0.1)
			rod(root,Vector3(0,0.045,0),0.025,0.09,amber,Vector3.ZERO,10)
			rod(root,Vector3(0,0.1,0),0.027,0.02,flat("f0f0ec",0.7),Vector3.ZERO,10)
			box(root,Vector3(0,0.045,-0.024),Vector3(0.036,0.05,0.002),flat("f4f0e4",0.9))
		"Bandages":
			var gauze := flat("efece2",0.95)
			rod(root,Vector3(0,0.04,0),0.035,0.07,gauze,Vector3.ZERO,12)
			var tail := box(root,Vector3(0.0,-0.02,-0.04),Vector3(0.06,0.003,0.09),gauze,Vector3(-20,0,0))
			tail.name = "tail"
		"First aid":
			var red := flat("b0281e",0.6)
			box(root,Vector3(0,0.06,0),Vector3(0.18,0.12,0.07),red)
			box(root,Vector3(0,0.06,-0.036),Vector3(0.05,0.016,0.002),flat("f4f0e8"))
			box(root,Vector3(0,0.06,-0.036),Vector3(0.016,0.05,0.002),flat("f4f0e8"))
			var lid := Node3D.new()
			lid.name = "lid"
			lid.position = Vector3(0,0.12,0.035)
			root.add_child(lid)
			box(lid,Vector3(0,0.006,-0.035),Vector3(0.182,0.012,0.072),red)
			box(root,Vector3(0,0.135,0.0),Vector3(0.06,0.012,0.012),flat("2a2a2a",0.6))
		"Tape":
			var grey := flat("8a8e90",0.6,0.2)
			rod(root,Vector3(0,0,0),0.05,0.045,grey,Vector3(90,0,0),14)
			rod(root,Vector3(0,0,0),0.03,0.047,flat("a88a5a",0.9),Vector3(90,0,0),12)
			box(root,Vector3(0,-0.06,0),Vector3(0.045,0.04,0.001),grey,Vector3(0,0,0))
		"Rope":
			var yellow := flat("d4aa2a",0.95)
			for i in 4:
				var ring := MeshInstance3D.new()
				var tor := TorusMesh.new()
				tor.inner_radius = 0.06
				tor.outer_radius = 0.075
				tor.rings = 12
				tor.ring_segments = 6
				ring.mesh = tor
				ring.material_override = yellow
				ring.position = Vector3(0,0.06+0.004*i,0)
				ring.rotation_degrees = Vector3(90,0,i*25.0)
				root.add_child(ring)
		"Snare":
			var wire := flat("9a9ea2",0.4,0.7)
			var loop := MeshInstance3D.new()
			var tor2 := TorusMesh.new()
			tor2.inner_radius = 0.07
			tor2.outer_radius = 0.075
			tor2.rings = 14
			tor2.ring_segments = 4
			loop.mesh = tor2
			loop.material_override = wire
			loop.position = Vector3(0,0.16,0)
			loop.rotation_degrees = Vector3(90,0,0)
			root.add_child(loop)
			rod(root,Vector3(0,0.05,0),0.003,0.12,wire)
			box(root,Vector3(0,-0.01,0),Vector3(0.03,0.02,0.01),flat("5a4a3a",0.9))
		"Road map":
			var paper := flat("d8cfae",0.95)
			for i in 3:
				box(root,Vector3(-0.08+i*0.08,0.08,0),Vector3(0.08,0.16,0.002),paper,Vector3(0,(i-1)*14.0,0))
			box(root,Vector3(0,0.1,-0.003),Vector3(0.14,0.004,0.001),flat("b03a2a"))
			box(root,Vector3(0.02,0.06,-0.003),Vector3(0.004,0.08,0.001),flat("3a5a8a"))
		"Batteries":
			for x in [-0.016,0.016]:
				rod(root,Vector3(x,0.025,0),0.014,0.05,flat("2a2a2a",0.5,0.3),Vector3.ZERO,8)
				rod(root,Vector3(x,0.044,0),0.0145,0.012,flat("c07a20",0.4,0.5),Vector3.ZERO,8)
				rod(root,Vector3(x,0.053,0),0.004,0.004,flat("c8ccd0",0.3,0.8),Vector3.ZERO,6)
		"Patch kit":
			box(root,Vector3(0,0.03,0),Vector3(0.1,0.06,0.025),flat("3a4a6a",0.8))
			box(root,Vector3(0,0.065,0),Vector3(0.06,0.012,0.02),flat("c8a040",0.6))
		"Jumper cables":
			for x in [-0.03,0.03]:
				var c := flat("b02a1e" if x < 0 else "202020",0.6)
				box(root,Vector3(x,0.05,0),Vector3(0.02,0.1,0.016),c)
				box(root,Vector3(x,0.115,0),Vector3(0.016,0.03,0.006),flat("b0a070",0.4,0.6))
				rod(root,Vector3(x,-0.06,0),0.006,0.12,c)
		"Lantern":
			var green := flat("3a5a3a",0.5,0.3)
			rod(root,Vector3(0,0.015,0),0.055,0.03,green,Vector3.ZERO,10)
			var glass := flat("ffd98a")
			glass.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			rod(root,Vector3(0,0.09,0),0.04,0.12,glass,Vector3.ZERO,10)
			rod(root,Vector3(0,0.16,0),0.05,0.025,green,Vector3.ZERO,10)
			var handle := MeshInstance3D.new()
			var tor3 := TorusMesh.new()
			tor3.inner_radius = 0.035
			tor3.outer_radius = 0.042
			handle.mesh = tor3
			handle.material_override = green
			handle.position = Vector3(0,0.19,0)
			handle.rotation_degrees = Vector3(90,0,0)
			root.add_child(handle)
		_:
			return null
	for m in root.find_children("*","MeshInstance3D",true,false):
		(m as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return root

# Which labels have a model (the camper sometimes uses a near name).
const ALIASES := {"Lighter":"Storm lighter","Duct tape":"Tape","Headlamp":"Flashlight","Medkit":"First aid"}
static func model_for(label: String) -> Node3D:
	return build(ALIASES.get(label,label))
