extends RefCounted
# v82: passengers who have a full 3D figure (asset_pipeline/proposals/v79_cast,
# approved by Agge 2026-12-21) sit on the bench as that figure. The nine who
# have no model yet keep the painting.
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

# ---------- v0.96: something in an outstretched hand ----------
# Whoever rides with you can hold a thing out in the night. The arm reaches,
# the thing hangs in the hand, and it is a thing you can click like any other.
const Arms := preload("res://arms.gd")
class Reach extends Node:
	var bones: Skeleton3D
	var thing: Node3D
	var grip := 0.0
	func _ready() -> void: process_priority = 101
	func _process(_d: float) -> void:
		if not is_instance_valid(bones): return
		var up := bones.find_bone("upperarm.R")
		var fore := bones.find_bone("forearm.R")
		var hand := bones.find_bone("hand.R")
		if up < 0 or fore < 0 or hand < 0: return
		var was := [bones.get_bone_pose_rotation(up),bones.get_bone_pose_rotation(fore)]
		var from := bones.get_bone_global_pose(up).origin
		var a := bones.get_bone_rest(fore).origin.length()
		var b := bones.get_bone_rest(hand).origin.length()
		var sway := sin(Time.get_ticks_msec()*0.0013)*0.008
		Arms.bend(bones,up,fore,hand,from+Vector3(-0.10,-0.02+sway,0.94*(a+b)),Vector3(-0.5,-1.0,0.0))
		bones.set_bone_pose_rotation(up,was[0].slerp(bones.get_bone_pose_rotation(up),grip))
		bones.set_bone_pose_rotation(fore,was[1].slerp(bones.get_bone_pose_rotation(fore),grip))
		if is_instance_valid(thing):
			var palm := bones.get_bone_global_pose(hand)
			thing.global_position = bones.global_transform*(palm.origin+(palm.origin-bones.get_bone_global_pose(fore).origin).normalized()*0.10+Vector3(0,0.05,0))

# Stock has no picture of its own name everywhere; two of them are elsewhere.
func picture_of(id: String) -> Texture2D:
	if id == "food": return h.survival.item_texture("Canned food")
	if id == "raw_meat": return cut_of_meat()
	var notes = preload("res://diary.gd").new()
	notes.h = h
	return notes.icon_for(id)

var meat: ImageTexture
func cut_of_meat() -> Texture2D:
	if meat != null: return meat
	var img := Image.create(24,16,false,Image.FORMAT_RGBA8)
	for y in 16:
		for x in 24:
			var d := Vector2((x-11.5)/11.0,(y-7.5)/7.0).length()+0.07*sin(x*0.9)
			if d > 1.0: continue
			var c := Color("7d2a25") if d < 0.78 else Color("c9b08e")
			if d < 0.78 and (x*3+y*5) % 11 == 0: c = Color("a5534a")
			if Vector2(x-7,y-7).length() < 2.6: c = Color("d8cdb4")
			img.set_pixel(x,y,c.darkened(0.03*(y-7)))
	meat = ImageTexture.create_from_image(img)
	return meat

var reach: Reach
var held: Node3D             # the thing in the hand, clickable
var left_home: Node3D        # where that thing lives, empty for now

# what: gear name or stock id. home: the place it was a choice at.
func hold_out(what: String, home: Node3D, choice: Dictionary, words: String) -> void:
	take_back()
	if not visible(): return
	var gear: bool = not h.survival.ITEM_NAMES.has(what)
	var tex: Texture2D = h.survival.item_texture(what) if gear else picture_of(what)
	if tex == null: return
	held = h.hotspot("Held",node.global_position+Vector3(0.5,1.2,0),Vector3.ONE*0.3)
	var sp := Sprite3D.new()
	sp.texture = tex
	sp.pixel_size = 0.34/maxf(tex.get_width(),tex.get_height())
	sp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	sp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	sp.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	# A little light of its own, or nobody finds it in the dark.
	sp.shaded = false
	sp.modulate = Color(0.50,0.49,0.52)
	held.add_child(sp)
	held.set_meta("prepared_label",words)
	h.survival.prepared[held] = [choice]
	if gear and home != null:
		h.survival.prepared.erase(home)
		home.remove_meta("prepared_label")
		left_home = home
		for c in home.get_children():
			if c is VisualInstance3D: c.visible = false
	reach = Reach.new()
	reach.bones = node.find_children("*","Skeleton3D",true,false)[0]
	reach.thing = held
	node.add_child(reach)
	play("Sit",0.4)
	face_you(h.camera.global_position,1.2)
	reach.create_tween().tween_property(reach,"grip",1.0,0.9).set_trans(Tween.TRANS_SINE)

func take_back() -> void:
	if left_home != null and is_instance_valid(left_home):
		for c in left_home.get_children():
			if c is VisualInstance3D: c.visible = true
	left_home = null
	if held != null and is_instance_valid(held):
		h.interaction_visuals.forget(held)
		h.interactables.erase(held)
		held.queue_free()
	held = null
	if reach != null and is_instance_valid(reach):
		reach.queue_free()
		face_away()
	reach = null

func face_away() -> void:
	if turn != null and is_instance_valid(turn): turn.queue_free()
	turn = null

func sit_down() -> void:
	if node == null or not is_instance_valid(node): return
	node.position = SOFA_EDGE - h.companion.position
	node.rotation_degrees = Vector3(0,90,0)
	play("Sit")

# Up on the bench, the way you get up on something that high.
func climb() -> void:
	if seated(): act("SitDown")

func play(clip: String, blend := 0.0, once := false) -> float:
	turns += 1
	drop()
	var player: AnimationPlayer = node.find_children("*","AnimationPlayer",true,false)[0]
	if not player.has_animation(clip): clip += "-loop"
	if not player.has_animation(clip): return 0.0
	player.get_animation(clip).loop_mode = Animation.LOOP_NONE if once else Animation.LOOP_LINEAR
	player.play(clip,blend)
	return player.get_animation(clip).length

# ---------- v0.97: what they do on the bench ----------
# act("SitEat") plays once and goes back to sitting; a loop (SitWarm, SitDoze,
# SitCry) goes on for `seconds`. thing: a model from weapon_models.gd in the
# hand while it lasts. Nothing happens to somebody who isn't on the bench, or
# who is holding something out to you.
const LOOPS := ["SitWarm","SitDoze","SitCry"]
var turns := 0             # goes up with every new clip, so an old one can't end it
var carried: Node

func seated() -> bool:
	return visible() and reach == null and node.position.distance_to(SOFA_EDGE-h.companion.position) < 0.05

func act(clip: String, seconds := 0.0, thing := "", side := "R") -> float:
	if not seated(): return 0.0
	if turn != null and is_instance_valid(turn) and clip in ["SitCry","SitDrink","SitWindow","SitDoze"]: let_go(0.4)
	var long := play(clip,0.35,not clip in LOOPS)
	if long <= 0.0: return 0.0
	if clip in LOOPS: long = maxf(seconds,long)
	if thing != "": carry(thing,side,long)
	var mine := turns
	h.get_tree().create_timer(long,false).timeout.connect(func():
		if mine == turns and visible(): play(resting(),0.45))
	return long

func acting() -> bool:
	if not visible(): return false
	var now: String = node.find_children("*","AnimationPlayer",true,false)[0].assigned_animation
	return not now.trim_suffix("-loop") in ["Sit","SitDoze","Idle"]

# Asleep at night, unless something is going on, or they never sleep.
func resting() -> String:
	if not h.night or h.survival.has_weakness("pills") or str(h.survival.passenger.get("id","")) == "vince": return "Sit"
	if turn != null and is_instance_valid(turn) and turn.grip > 0.5: return "Sit"
	var s = h.survival
	return "Sit" if h.event_active and s.current_event != "" and not s.current_event in s.CALM_EVENTS else "SitDoze"

# Called now and then: from sitting to dozing and back.
func settle() -> void:
	if not seated() or acting(): return
	var now: String = node.find_children("*","AnimationPlayer",true,false)[0].assigned_animation.trim_suffix("-loop")
	if now in ["Sit","SitDoze"] and now != resting(): play(resting(),1.2)

class Carry extends Node:
	var bones: Skeleton3D
	var thing: Node3D
	var side := "R"
	func _ready() -> void: process_priority = 102
	func _process(_d: float) -> void:
		if not is_instance_valid(bones) or not is_instance_valid(thing): return
		var hand := bones.get_bone_global_pose(bones.find_bone("hand."+side)).origin
		var fore := bones.get_bone_global_pose(bones.find_bone("forearm."+side)).origin
		var other := bones.get_bone_global_pose(bones.find_bone("hand."+("L" if side == "R" else "R"))).origin
		var at := hand+(hand-fore).normalized()*0.07
		# Held between both hands when both are there.
		if hand.distance_to(other) < 0.26: at = at.lerp((hand+other)*0.5,0.6)
		thing.global_position = bones.global_transform*(at+Vector3(0,0.03,0.045))
		var head := bones.get_bone_global_pose(bones.find_bone("head")).origin
		var tip := clampf(1.0-(head.y+0.02-at.y)*6.0,0.0,1.0)
		thing.rotation_degrees = Vector3(0,90,0)+Vector3(0,0,38.0*tip)

func carry(what: String, side: String, long: float) -> void:
	var m: Node3D = preload("res://weapon_models.gd").model_for(what)
	if m == null: return
	var c := Carry.new()
	c.bones = node.find_children("*","Skeleton3D",true,false)[0]
	c.side = side
	c.thing = m
	c.add_child(m)
	node.add_child(c)
	carried = c
	# It comes up from beside them, and goes back there.
	m.scale = Vector3.ONE*0.01
	var t := m.create_tween()
	t.tween_interval(0.25)
	t.tween_property(m,"scale",Vector3.ONE*1.1,0.2)
	t.tween_interval(maxf(0.1,long-1.0))
	t.tween_property(m,"scale",Vector3.ONE*0.01,0.2)
	t.tween_callback(drop)

func drop() -> void:
	if carried != null and is_instance_valid(carried): carried.queue_free()
	carried = null

# The head lets go of you instead of snapping back.
func let_go(seconds := 0.5) -> void:
	var old := turn
	turn = null
	if old == null or not is_instance_valid(old): return
	var t := old.create_tween()
	t.tween_property(old,"grip",0.0,seconds).set_trans(Tween.TRANS_SINE)
	t.tween_callback(old.queue_free)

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
