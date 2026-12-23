extends Node3D
# Still Here v89: the six animals as figures (models/animals, approved by Agge
# 2026-12-22, built in asset_pipeline/proposals/v88_animals). Dog, cat, fox,
# wolf, moose and crow, real size in metres.
# This node faces +Z with its feet at y 0.
const KINDS := ["dog","cat","fox","wolf","moose","crow"]
const HEIGHT := {"dog":0.80,"cat":0.34,"fox":0.46,"wolf":0.92,"moose":2.05,"crow":0.30}
# Metres a second at which the feet don't slide in Walk and Run.
const PACE := {"dog":[0.58,3.6],"cat":[0.26,1.9],"fox":[0.37,2.3],"wolf":[0.64,4.3],"moose":[0.77,4.9],"crow":[0.20,2.4]}
const PROWL := 0.57
const ONCE := ["LieDown","SitDown"]
# v0.97: things done once and then over with (see perform()).
const ACTS := ["Stretch","Listen","LookBack","Shake","Dig","Wash","Jump"]
# How each clip is reached from standing, and what it settles into.
const VIA := {"Lie":"LieDown","Sit":"SitDown"}
const NECK := ["neck1","neck2","head"]

var kind := ""
var player: AnimationPlayer
var bones: Skeleton3D
var clip := ""
var queued := ""          # the clip that follows a sit-down or lie-down
var afterwards := "Idle"  # and what follows an act
var looking := false      # the head follows `target`
var target := Vector3.ZERO
var grip := 0.0
var ear_clock := 3.0
var ear_flick := 0.0
var bristle := 0.0        # 0 calm to 1: shivering with tension
var neck: Array[int] = []
var ears: Array[int] = []

static func available(what := "dog") -> bool:
	return ResourceLoader.exists("res://models/animals/%s.glb" % what)

static func make(what: String, size := 1.0) -> Node3D:
	if not available(what): return null
	var c = load("res://creatures.gd").new()
	c.setup(what,size)
	return c

func setup(what: String, size: float) -> void:
	kind = what
	scale = Vector3.ONE*size
	var figure: Node3D = (load("res://models/animals/%s.glb" % what) as PackedScene).instantiate()
	add_child(figure)
	player = figure.find_children("*","AnimationPlayer",true,false)[0]
	bones = figure.find_children("*","Skeleton3D",true,false)[0]
	for b in NECK:
		if bones.find_bone(b) >= 0: neck.append(bones.find_bone(b))
	for b in ["ear.L","ear.R","ear_L","ear_R"]:
		if bones.find_bone(b) >= 0: ears.append(bones.find_bone(b))
	for m in figure.find_children("*","MeshInstance3D",true,false):
		m.extra_cull_margin = 1.0
		for i in m.mesh.get_surface_count():
			var from = m.mesh.surface_get_material(i)
			if not from is BaseMaterial3D: continue
			var c: BaseMaterial3D = from.duplicate()
			c.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
			c.roughness = 1.0
			c.metallic_specular = 0.05
			m.set_surface_override_material(i,c)
	process_priority = 100
	play("Idle",0.0)
	player.seek(randf()*player.current_animation_length,true)

func has(what: String) -> bool:
	return player.has_animation(what) or player.has_animation(what+"-loop")

func play(what: String, blend := 0.3, speed := 1.0) -> void:
	queued = ""
	if clip == what and player.is_playing():
		player.speed_scale = speed
		return
	if not has(what): return
	clip = what
	var full := what if player.has_animation(what) else what+"-loop"
	player.get_animation(full).loop_mode = Animation.LOOP_NONE if what in ONCE or what in ACTS else Animation.LOOP_LINEAR
	player.play(full,blend)
	player.speed_scale = speed

# Sits or lies down properly instead of blending into it, and gets up the
# same way back.
func settle(what: String) -> void:
	if clip == what or queued == what: return
	if clip in VIA:
		rise(what)
		return
	if VIA.has(what) and has(VIA[what]):
		play(VIA[what],0.2)
		queued = what
	else: play(what,0.35)

func rise(then := "Idle") -> void:
	if not clip in VIA or not has(VIA[clip]):
		settle(then) if VIA.has(then) else play(then,0.35)
		return
	var down: String = VIA[clip]
	clip = down
	player.speed_scale = 1.0
	player.play(down,0.15,-1.4,true)
	queued = then

# One of ACTS, once, and then back to what it was doing. Washing is done
# sitting; the rest standing, so a lying animal gets up first.
func perform(what: String, then := "Idle") -> void:
	if not has(what): return
	afterwards = then
	if what == "Wash":
		afterwards = "Sit"
		if clip != "Sit":
			settle("Sit")
			return
	elif clip in VIA:
		rise(what)
		return
	play(what,0.28)
	queued = afterwards

func performing() -> bool:
	return clip in ACTS and player.is_playing()

func resting() -> bool:
	return clip in ["Lie","Sit","Rest"] or queued in ["Lie","Sit"]

# From how fast it moves, in metres a second.
func drive(speed: float, low := false) -> void:
	if speed < 0.03:
		if clip in ["Walk","Run","Prowl"]: play("Idle",0.3)
		return
	var size := scale.y
	var walk: float = PACE[kind][0]*size
	var run: float = PACE[kind][1]*size
	if low and has("Prowl") and speed < walk*1.6: play("Prowl",0.3,clampf(speed/(walk*PROWL),0.5,2.4))
	elif speed > walk*2.4: play("Run",0.25,clampf(speed/run,0.45,1.5))
	else: play("Walk",0.3,clampf(speed/walk,0.5,2.4))

func watch(at: Vector3) -> void:
	looking = true
	target = at

func look_away() -> void:
	looking = false

func shade(tone: Color, flat := false) -> void:
	for m in find_children("*","MeshInstance3D",true,false):
		if m.name == "HoverContour": continue
		for i in m.get_surface_override_material_count():
			var c = m.get_surface_override_material(i)
			if not c is BaseMaterial3D: continue
			c.albedo_color = tone
			if flat: c.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		if flat: m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func eye() -> Vector3:
	var head := bones.find_bone("head")
	return bones.global_transform*bones.get_bone_global_pose(head).origin

func turn_bone(b: int, add: Basis) -> void:
	var above := bones.get_bone_global_pose(bones.get_bone_parent(b)).basis.orthonormalized()
	bones.set_bone_pose_rotation(b,((above.inverse()*add*above).get_rotation_quaternion()*bones.get_bone_pose_rotation(b)).normalized())

func _process(delta: float) -> void:
	if queued != "" and not player.is_playing():
		var next := queued
		queued = ""
		var was := clip
		clip = ""
		if next in ACTS:
			play(next,0.2)
			queued = afterwards
		elif was == "Wash": play(next,0.25)
		elif VIA.has(next) and player.assigned_animation != VIA[next]: settle(next)
		else: play(next,0.2)
	grip = move_toward(grip,1.0 if looking and not clip in ["LookBack","Wash","Shake","Dig","Stretch"] else 0.0,delta*2.2)
	if not player.is_playing(): return
	if grip > 0.001 and not neck.is_empty():
		var to := bones.global_transform.affine_inverse()*target - bones.get_bone_global_pose(neck.back()).origin
		var yaw := clampf(atan2(to.x,to.z),-1.45,1.45)
		var pitch := clampf(atan2(-to.y,Vector2(to.x,to.z).length()),-0.6,0.6)
		var g := smoothstep(0.0,1.0,grip)/neck.size()
		for b in neck: turn_bone(b,Basis(Vector3.UP,yaw*g)*Basis(Vector3.RIGHT,pitch*g))
	ear_clock -= delta
	if ear_clock <= 0.0:
		ear_clock = randf_range(1.5,6.0)
		ear_flick = 1.0
	ear_flick = move_toward(ear_flick,0.0,delta*4.5)
	if ear_flick > 0.0 and not ears.is_empty():
		turn_bone(ears[int(ear_clock*7.0) % ears.size()],Basis(Vector3.BACK,0.35*sin(ear_flick*PI)))
	if bristle > 0.0 and not neck.is_empty():
		turn_bone(neck[0],Basis(Vector3.BACK,bristle*0.02*sin(Time.get_ticks_msec()*0.09)))
