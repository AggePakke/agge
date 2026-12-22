extends RefCounted
# v82: passengers who have a full 3D figure (asset_pipeline/proposals/v79_cast,
# approved by Agge 2026-12-21) sit on the bench as that figure. Everyone else,
# and anyone with an open wound, keeps the sprite, since the wound is painted on it.
const FIGURES := {"asha":"asha","mira":"mira","henning":"older_man","dale":"trucker","kenzie":"teen",
	"casey":"mechanic","dewey":"beanie_kid","lenny":"lenny","billy":"billy","mortimer":"thin_man","crystal":"leopard_lady",
	"pearl":"grandma","brock":"bodybuilder","hank":"hunter","raven":"goth","tiny":"biker","joyce":"nurse"}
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
		# The importer drops the "-loop" from the clip's name and loops it.
		var clip := "Sit" if player.has_animation("Sit") else "Sit-loop"
		player.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
		player.play(clip)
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

# v85: standing in the aisle at night, facing you (odd.gd).
const AISLE := Vector3(0.12,0.0,-1.05)
func stand(eye: Vector3) -> void:
	node.position = AISLE - h.companion.position
	node.rotation_degrees.y = rad_to_deg(atan2(eye.x-AISLE.x,eye.z-AISLE.z))
	play("Idle")

func sit_down() -> void:
	if node == null or not is_instance_valid(node): return
	node.position = SOFA_EDGE - h.companion.position
	node.rotation_degrees.y = 90.0
	play("Sit")

func play(clip: String) -> void:
	var player: AnimationPlayer = node.find_children("*","AnimationPlayer",true,false)[0]
	if not player.has_animation(clip): clip += "-loop"
	player.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
	player.play(clip)

func face_now() -> Vector3:
	var bones: Skeleton3D = node.find_children("*","Skeleton3D",true,false)[0]
	var head := bones.find_bone("head")
	return (bones.global_transform*bones.get_bone_global_pose(head)).origin + Vector3(0,0.02,0) if head >= 0 else node.global_position + Vector3(0,1.6,0)

# "Talk to them": from the aisle, a little toward the driver's side, so the
# face is turned to you. Tall and short people both fit.
const TALK_FROM := Vector3(0.62,1.46,-0.62)
# At their own eye height, so you never look up under a cap.
func talk_from() -> Vector3:
	return Vector3(TALK_FROM.x,clampf(face().y+0.02,TALK_FROM.y,1.84),TALK_FROM.z)

func face() -> Vector3:
	var top := 1.75
	var bones: Skeleton3D = node.find_children("*","Skeleton3D",true,false)[0]
	var head := bones.find_bone("head")
	if head >= 0: top = (bones.global_transform*bones.get_bone_global_pose(head)).origin.y
	return SOFA_EDGE + Vector3(-0.25,top-0.12,0.0)
