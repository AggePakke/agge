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
		_:
			return null
	return root
