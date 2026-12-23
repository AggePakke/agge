extends Node3D
# Still Here v89: a passenger as a figure anywhere outside the bench: at the
# door, behind the curtain, in the dark. Same models as cast_3d.gd. Faces +Z,
# feet at y 0.
const Cast := preload("res://cast_3d.gd")
const Arms := preload("res://arms.gd")

var key := ""
var player: AnimationPlayer
var bones: Skeleton3D
var clip := ""
var pose := "stand"          # stand, sad (head down), cross (arms folded), hold (one hand round the other arm)
var turn: Node
var front := 0.16            # how far the chest and belly reach forward

static func key_of(p: Dictionary) -> String:
	return str(Cast.FIGURES.get(str(p.get("id","")),""))

static func available(what: String) -> bool:
	return what != "" and ResourceLoader.exists("res://models/cast/%s.glb" % what)

static func make(what: String, size := 1.0) -> Node3D:
	if not available(what): return null
	var one = load("res://person.gd").new()
	one.setup(what,size)
	return one

static func from(p: Dictionary, size := 1.0) -> Node3D:
	var one := make(key_of(p),size)
	if one == null: return null
	one.pose = str(p.get("pose","stand"))
	return one

func setup(what: String, size: float) -> void:
	key = what
	scale = Vector3.ONE*size
	var figure: Node3D = (load("res://models/cast/%s.glb" % what) as PackedScene).instantiate()
	add_child(figure)
	player = figure.find_children("*","AnimationPlayer",true,false)[0]
	bones = figure.find_children("*","Skeleton3D",true,false)[0]
	for m in figure.find_children("*","MeshInstance3D",true,false):
		m.extra_cull_margin = 1.5
		for i in m.mesh.get_surface_count():
			var source = m.mesh.surface_get_material(i)
			if not source is BaseMaterial3D: continue
			var c: BaseMaterial3D = source.duplicate()
			c.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
			c.roughness = 1.0
			c.metallic_specular = 0.1
			m.set_surface_override_material(i,c)
	front = reach_forward()
	process_priority = 90
	play("Idle",0.0)
	player.seek(randf()*player.current_animation_length,true)

func play(what: String, blend := 0.3, speed := 1.0) -> void:
	clip = what
	var full := what if player.has_animation(what) else what+"-loop"
	if not player.has_animation(full): return
	player.get_animation(full).loop_mode = Animation.LOOP_LINEAR
	player.play(full,blend)
	player.speed_scale = speed

# v0.97: Shrug, Point, Laugh once, or Cry for a while, and back to standing.
var acts := 0
func act(what: String, seconds := 0.0) -> float:
	var full := what if player.has_animation(what) else what+"-loop"
	if not player.has_animation(full): return 0.0
	acts += 1
	var mine := acts
	var speed := player.speed_scale
	play(what,0.25)
	if full == what: player.get_animation(full).loop_mode = Animation.LOOP_NONE
	var long: float = maxf(seconds,player.get_animation(full).length)
	get_tree().create_timer(long,false).timeout.connect(func(): if mine == acts: play("Idle",0.4,speed))
	return long

func shade(tone: Color, flat := false) -> void:
	for m in find_children("*","MeshInstance3D",true,false):
		if flat: m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for i in m.get_surface_override_material_count():
			var c = m.get_surface_override_material(i)
			if not c is BaseMaterial3D: continue
			c.albedo_color = tone
			if flat: c.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

func unlit(tone: Color) -> void:
	shade(tone,true)

func face_up() -> float:
	return Cast.MASK_UP if key == "billy" else Cast.FACE_UP

func eye() -> Vector3:
	return bones.global_transform*(bones.get_bone_global_pose(bones.find_bone("head"))*Vector3(0,face_up(),0))

# The head follows a point, over some seconds. INF lets go.
func watch(at: Vector3, seconds := 0.6, tilt := 0.0) -> void:
	if turn == null or not is_instance_valid(turn):
		turn = Cast.Turn.new()
		turn.bones = bones
		turn.middle = face_up()
		turn.grip = 0.0
		add_child(turn)
	var t := turn.create_tween()
	if at == Vector3.INF:
		t.tween_property(turn,"grip",0.0,seconds).set_trans(Tween.TRANS_SINE)
		return
	if turn.grip < 0.05: turn.eye = at
	t.tween_property(turn,"eye",at,seconds).set_trans(Tween.TRANS_SINE)
	t.parallel().tween_property(turn,"grip",1.0,seconds).set_trans(Tween.TRANS_SINE)
	t.parallel().tween_property(turn,"roll",tilt,seconds)

func skin_points() -> Array:
	return points_of(bones)

func reach_forward() -> float:
	var chest := bones.get_bone_global_rest(bones.find_bone("chest")).origin
	var far := 0.0
	for p in skin_points():
		if absf(p[0].x) < 0.10 and absf(p[0].y-chest.y) < 0.16: far = maxf(far,p[0].z)
	return far

# Walking, in metres a second. The models have no walk of their own; the legs
# swing from the hips on top of the breathing.
var pace := 0.0
var stride := 0.0
func drive(speed: float) -> void:
	pace = speed

func swing(bone: String, angle: float) -> void:
	var b := bones.find_bone(bone)
	if b < 0 or absf(angle) < 0.001: return
	var above := bones.get_bone_global_pose(bones.get_bone_parent(b)).basis.orthonormalized()
	var add := Basis(Vector3.RIGHT,angle)
	bones.set_bone_pose_rotation(b,((above.inverse()*add*above).get_rotation_quaternion()*bones.get_bone_pose_rotation(b)).normalized())

var gait := 0.0            # 0 standing still to 1 walking
var mad := false          # walks off with the shoulders up and both fists
func _process(delta: float) -> void:
	gait = move_toward(gait,1.0 if pace > 0.05 else 0.0,delta*4.0)
	if gait > 0.0:
		# One round of the legs covers about 1.35 m at this height.
		stride = fmod(stride+maxf(pace,0.4)*delta/(1.35*scale.y),1.0)
		var wide := gait*clampf(0.26+pace*0.12,0.26,0.55)*(1.25 if mad else 1.0)
		if mad:
			swing("chest",0.16*gait)
			swing("head",0.10*gait)
		for side in ["L","R"]:
			var p := (stride+(0.0 if side == "L" else 0.5))*TAU
			swing("thigh."+side,-wide*sin(p))
			swing("shin."+side,gait*(0.10+0.85*wide*maxf(0.0,cos(p))*1.6))
			swing("foot."+side,-gait*0.35*maxf(0.0,cos(p))*wide)
			swing("upperarm."+side,wide*0.7*sin(p))
			swing("forearm."+side,-gait*(0.95 if mad else 0.18))
		bones.position.y = -0.018*gait*(1.0-cos(stride*TAU*2.0))
	if clip != "Idle" or gait > 0.3: return
	if pose == "hold":
		hug_arm()
		return
	if pose != "cross": return
	fold("L",1.0)
	fold("R",-1.0)

# One hand up on the other arm, just under the shoulder, and it stays there.
func hug_arm() -> void:
	var s := bones.get_bone_global_pose(bones.find_bone("upperarm.L")).origin
	var side := signf(s.x)
	var hand := bones.find_bone("hand.R")
	Arms.bend(bones,bones.find_bone("upperarm.R"),bones.find_bone("forearm.R"),hand,Vector3(s.x-side*0.09,s.y+0.0,front*0.8+0.06),Vector3(-side*0.7,-1.0,0.1))
	Arms.point(bones,hand,Vector3(side*0.8,0.1,-0.6))

# Arms folded: each hand to the other elbow, in front of whatever belly there is.
func fold(side: String, sign_x: float) -> void:
	var up := bones.find_bone("upperarm."+side)
	var fore := bones.find_bone("forearm."+side)
	var hand := bones.find_bone("hand."+side)
	if up < 0 or fore < 0 or hand < 0: return
	var s := bones.get_bone_global_pose(up).origin
	Arms.bend(bones,up,fore,hand,Vector3(-sign_x*0.07,s.y-0.26,front+(0.085 if side == "L" else 0.045)),Vector3(sign_x*0.9,-0.75,-0.1))

# Every skin point at rest with the bone that carries it most: [point, bone].
static func points_of(sk: Skeleton3D) -> Array:
	var out := []
	for m in sk.find_children("*","MeshInstance3D",true,false):
		if m.skin == null: continue
		for i in m.mesh.get_surface_count():
			var arrays: Array = m.mesh.surface_get_arrays(i)
			var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var owners = arrays[Mesh.ARRAY_BONES]
			var weights = arrays[Mesh.ARRAY_WEIGHTS]
			if owners == null or verts.is_empty(): continue
			var per: int = owners.size()/verts.size()
			for v in verts.size():
				var best := 0
				for k in per:
					if weights[v*per+k] > weights[v*per+best]: best = k
				var bind: int = owners[v*per+best]
				var b: int = m.skin.get_bind_bone(bind)
				if b < 0: b = sk.find_bone(m.skin.get_bind_name(bind))
				out.append([verts[v],b])
	return out
