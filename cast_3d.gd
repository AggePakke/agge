extends RefCounted
# v82: passengers who have a full 3D figure (asset_pipeline/proposals/v79_cast,
# approved by Agge 2026-12-21) sit on the bench as that figure. Everyone else,
# and anyone with an open wound, keeps the sprite, since the wound is painted on it.
const FIGURES := {"asha":"asha","mira":"mira","henning":"older_man","dale":"trucker","kenzie":"teen"}
# On the floor under the front edge of the bench, facing the aisle, down the
# bench so the jug on the table never hides them from the driver's seat.
const SOFA_EDGE := Vector3(-0.62,0.0,-1.62)

var h
var node: Node3D
var shown := ""

func setup(host) -> void:
	h = host

func has_figure(passenger: Dictionary) -> bool:
	return FIGURES.has(str(passenger.get("id",""))) and str(passenger.get("wound","")) == ""

func visible() -> bool:
	return node != null and is_instance_valid(node) and node.visible and h.companion.visible

# Shows the figure for this passenger, or puts the last one away.
func seat(passenger: Dictionary) -> bool:
	var key: String = FIGURES[str(passenger.id)] if has_figure(passenger) else ""
	if key != shown:
		if node != null and is_instance_valid(node):
			h.companion.remove_child(node)
			node.queue_free()
		node = null
		shown = ""
		h.interaction_visuals.forget(h.companion)
	if key == "": return false
	if node == null:
		var path := "res://models/cast/%s.glb" % key
		if not ResourceLoader.exists(path): return false
		node = (load(path) as PackedScene).instantiate()
		h.companion.add_child(node)
		node.position = SOFA_EDGE - h.companion.position
		node.rotation_degrees.y = 90.0
		for m in node.find_children("*","MeshInstance3D",true,false): pixel_look(m)
		shown = key
		var player: AnimationPlayer = node.find_children("*","AnimationPlayer",true,false)[0]
		player.play("Sit-loop")
		player.seek(randf()*player.current_animation_length,true)
	return true

func pixel_look(m: MeshInstance3D) -> void:
	for i in m.mesh.get_surface_count():
		var from = m.mesh.surface_get_material(i)
		if not from is BaseMaterial3D: continue
		var c: BaseMaterial3D = from.duplicate()
		c.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		c.roughness = 1.0
		c.metallic_specular = 0.15
		m.set_surface_override_material(i,c)

# Where the "talk to them" view looks: the chest and face of whoever sits there.
func face() -> Vector3:
	return SOFA_EDGE + Vector3(-0.28,1.27,0.0)
