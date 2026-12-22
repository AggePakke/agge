extends RefCounted
# v82: passengers who have a full 3D figure (asset_pipeline/proposals/v79_cast,
# approved by Agge 2026-12-21) sit on the bench as that figure. The nine who
# have no model yet keep the painting. v89: wounds are on the figure too.
const FIGURES := {"asha":"asha","mira":"mira","henning":"older_man","dale":"trucker","kenzie":"teen",
	"casey":"mechanic","dewey":"beanie_kid","lenny":"lenny","billy":"billy","mortimer":"thin_man","crystal":"leopard_lady",
	"pearl":"grandma","brock":"bodybuilder","hank":"hunter","raven":"goth","tiny":"biker","joyce":"nurse",
	"winnie":"duck","smiley":"mask","marina":"drowned","vince":"grin"}
# On the floor under the front edge of the bench, facing the aisle, down the
# bench so the jug on the table never hides them from the driver's seat.
const SOFA_EDGE := Vector3(-0.62,0.0,-1.62)

var h
var node: Node3D
var shown := ""
var worn := ""       # the wound the figure shows right now

func setup(host) -> void:
	h = host

func has_figure(passenger: Dictionary) -> bool:
	return FIGURES.has(str(passenger.get("id","")))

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
		worn = ""
		var player: AnimationPlayer = node.find_children("*","AnimationPlayer",true,false)[0]
		# The importer drops the "-loop" from the clip's name and loops it.
		var clip := "Sit" if player.has_animation("Sit") else "Sit-loop"
		player.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
		player.play(clip)
		player.seek(randf()*player.current_animation_length,true)
	var wound := str(passenger.get("wound",""))+"|"+str(passenger.get("wound_style","bandage"))
	if wound != worn:
		worn = wound
		load("res://person.gd").dress_wound(node,str(passenger.get("wound","")),str(passenger.get("wound_style","bandage")),key)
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
# away = they have their back to you. lean = bent forward, over you.
const AISLE := Vector3(0.12,0.0,-1.05)
func stand(eye: Vector3, at := AISLE, away := false, lean := 0.0) -> void:
	node.position = at - h.companion.position
	node.rotation_degrees = Vector3(lean,rad_to_deg(atan2(eye.x-at.x,eye.z-at.z)) + (180.0 if away else 0.0),0)
	play("Idle")

# v86: only the head moves, and once it has found you it doesn't let go,
# whatever the rest of the body is doing.
class Turn extends Node:
	var bones: Skeleton3D
	var eye := Vector3.ZERO     # where you are, in the world
	var middle := FACE_UP
	var roll := 0.0
	var grip := 1.0
	func _ready() -> void: process_priority = 100
	# v88: followed every frame, up and down too. Someone who stands over you
	# looks down at you, however tall they are and however they sway.
	func _process(_d: float) -> void:
		if not is_instance_valid(bones): return
		var head := bones.find_bone("head")
		if head < 0: return
		var to := bones.global_transform.affine_inverse()*eye - bones.get_bone_global_pose(head)*Vector3(0,middle,0)
		var yaw := clampf(atan2(to.x,to.z),-1.25,1.25)
		var pitch := clampf(atan2(-to.y,Vector2(to.x,to.z).length()),-0.35,0.95)
		for part in ["neck","head"]:
			var b := bones.find_bone(part)
			if b < 0: continue
			var share := 0.35 if part == "neck" else 1.0
			var want := Basis(Vector3.UP,yaw*share)*Basis(Vector3.RIGHT,pitch*share)*Basis(Vector3.BACK,roll*share)*bones.get_bone_global_rest(b).basis.orthonormalized()
			var above := bones.get_bone_global_pose(bones.get_bone_parent(b)).basis.orthonormalized()
			var turned := (above.inverse()*want).get_rotation_quaternion()
			bones.set_bone_pose_rotation(b,bones.get_bone_pose_rotation(b).slerp(turned,grip))

# From the head's joint up to the middle of the face.
const FACE_UP := 0.10
const MASK_UP := 0.20

func face_up() -> float:
	return MASK_UP if shown == "billy" else FACE_UP

var turn: Turn
# The head turns to the player's eyes over some seconds; tilt tips it.
func face_you(eye: Vector3, seconds := 0.0, tilt := 0.0) -> void:
	if node == null or not is_instance_valid(node): return
	face_away()
	turn = Turn.new()
	turn.bones = node.find_children("*","Skeleton3D",true,false)[0]
	turn.eye = eye
	turn.middle = face_up()
	turn.roll = tilt
	node.add_child(turn)
	if seconds > 0.0:
		turn.grip = 0.0
		turn.create_tween().tween_property(turn,"grip",1.0,seconds).set_trans(Tween.TRANS_SINE)

# The middle of the face as it is right now, turned and bent or not.
func face_middle() -> Vector3:
	var bones: Skeleton3D = node.find_children("*","Skeleton3D",true,false)[0]
	var head := bones.find_bone("head")
	return bones.global_transform*(bones.get_bone_global_pose(head)*Vector3(0,face_up(),0))

func face_away() -> void:
	if turn != null and is_instance_valid(turn): turn.queue_free()
	turn = null

func sit_down() -> void:
	if node == null or not is_instance_valid(node): return
	node.position = SOFA_EDGE - h.companion.position
	node.rotation_degrees = Vector3(0,90,0)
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
