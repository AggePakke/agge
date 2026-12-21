extends RefCounted
# Still Here v69 (Agge): what you carry into a house is a real 3D object in
# front of the camera. No hands or arms (the player's body is never shown);
# the tool is held low at the edge of the view and swings when you strike.

# Which items are held like a weapon, and how hard they hit.
# knock: seconds a struck zombie stays down/back. wear: chance a hit wears it.
const WEAPONS := {
	"Crowbar":{"knock":3.6,"reach":1.9,"down":true},
	"Hatchet":{"knock":3.2,"reach":1.7,"down":true},
	"Hand saw":{"knock":1.6,"reach":1.6,"down":false},
	"Pocketknife":{"knock":1.2,"reach":1.3,"down":false},
}

# v81 (Agge 2026-12-21): every held thing is a real model now, painted with
# the pixels of its own sprite. They are built by
# asset_pipeline/proposals/v81_items/build_items.py into models/items.
# Tools stand on their grip with the striking edge facing -Z (away from you);
# things with a front (a label, a dial) face +Z. Loose parts are named nodes
# (lid, cap, stick, tail ...) that item_anims.gd moves.
const FOLDER := "res://models/items/"
static func build(label: String) -> Node3D:
	var path := FOLDER + label.to_lower().replace(" ","_") + ".glb"
	if not ResourceLoader.exists(path): return null
	var scene := load(path) as PackedScene
	if scene == null: return null
	var root := scene.instantiate() as Node3D
	for m in root.find_children("*","MeshInstance3D",true,false):
		(m as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return root

static func has_model(label: String) -> bool:
	return ResourceLoader.exists(FOLDER + str(ALIASES.get(label,label)).to_lower().replace(" ","_") + ".glb")

# v70e (Agge: like DSWTF): swap every material of a held model for the
# console-era shader. Colour, texture, metal and glow carry over.
const PS1 := preload("res://held_ps1.gdshader")
static func ps1(root: Node3D) -> void:
	for n in root.find_children("*","MeshInstance3D",true,false):
		var mi := n as MeshInstance3D
		var src = mi.material_override
		if src == null and mi.mesh != null: src = mi.mesh.surface_get_material(0)
		if not src is StandardMaterial3D: continue
		var s: StandardMaterial3D = src
		if s.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED: continue
		var m := ShaderMaterial.new()
		m.shader = PS1
		m.set_shader_parameter("albedo",Color(s.albedo_color.r,s.albedo_color.g,s.albedo_color.b,1.0))
		if s.albedo_texture != null:
			m.set_shader_parameter("tex",s.albedo_texture)
			m.set_shader_parameter("use_tex",true)
			m.set_shader_parameter("uv_scale",s.uv1_scale)
		m.set_shader_parameter("metal",s.metallic)
		m.set_shader_parameter("glow",1.0 if s.shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED else 0.0)
		mi.material_override = m

# Which labels have a model (the camper sometimes uses a near name).
const ALIASES := {"Lighter":"Storm lighter","Duct tape":"Tape","Headlamp":"Flashlight","Medkit":"First aid","Bottles":"Water bottle","First aid pouch":"First aid"}
static func model_for(label: String) -> Node3D:
	var m := build(ALIASES.get(label,label))
	if m != null: ps1(m)
	return m
