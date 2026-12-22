extends Node3D
# Still Here v89: a passenger as a figure anywhere outside the bench: at the
# door, behind the curtain, in the dark. Same models as cast_3d.gd. Faces +Z,
# feet at y 0. Also puts the visible wound on a figure, so nobody has to go
# back to being a picture because they bleed.
const Cast := preload("res://cast_3d.gd")

var key := ""
var player: AnimationPlayer
var bones: Skeleton3D
var clip := ""
var pose := "stand"          # stand, sad (head down), cross (arms folded)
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
	dress_wound(one,str(p.get("wound","")),str(p.get("wound_style","bandage")),one.key)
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
func _process(delta: float) -> void:
	gait = move_toward(gait,1.0 if pace > 0.05 else 0.0,delta*4.0)
	if gait > 0.0:
		# One round of the legs covers about 1.35 m at this height.
		stride = fmod(stride+maxf(pace,0.4)*delta/(1.35*scale.y),1.0)
		var wide := gait*clampf(0.26+pace*0.12,0.26,0.55)
		for side in ["L","R"]:
			var p := (stride+(0.0 if side == "L" else 0.5))*TAU
			swing("thigh."+side,-wide*sin(p))
			swing("shin."+side,gait*(0.10+0.85*wide*maxf(0.0,cos(p))*1.6))
			swing("foot."+side,-gait*0.35*maxf(0.0,cos(p))*wide)
			swing("upperarm."+side,wide*0.7*sin(p))
			swing("forearm."+side,-gait*0.18)
		bones.position.y = -0.018*gait*(1.0-cos(stride*TAU*2.0))
	if pose != "cross" or clip != "Idle" or gait > 0.3: return
	fold("L",1.0)
	fold("R",-1.0)

# Arms folded: each hand to the other elbow, in front of whatever belly there is.
func fold(side: String, sign_x: float) -> void:
	var up := bones.find_bone("upperarm."+side)
	var fore := bones.find_bone("forearm."+side)
	var hand := bones.find_bone("hand."+side)
	if up < 0 or fore < 0 or hand < 0: return
	var s := bones.get_bone_global_pose(up).origin
	var a := bones.get_bone_rest(fore).origin.length()
	var b := bones.get_bone_rest(hand).origin.length()
	var target := Vector3(-sign_x*0.07,s.y-0.26,front+(0.085 if side == "L" else 0.045))
	var to := target-s
	var d := clampf(to.length(),absf(a-b)+0.01,a+b-0.005)
	var along := to.normalized()
	var out := Vector3(sign_x*0.9,-0.75,-0.1)
	out = (out-along*out.dot(along)).normalized()
	var x := (a*a-b*b+d*d)/(2.0*d)
	var elbow := s+along*x+out*sqrt(maxf(0.0,a*a-x*x))
	aim(up,fore,elbow)
	aim(fore,hand,target)

# Turns a bone so that its child ends up at the point.
func aim(bone: int, child: int, at: Vector3) -> void:
	var now := bones.get_bone_global_pose(bone)
	var is_at := bones.get_bone_global_pose(child).origin-now.origin
	var want := at-now.origin
	if is_at.length() < 0.001 or want.length() < 0.001: return
	var add := Basis(Quaternion(is_at.normalized(),want.normalized()))
	var above := bones.get_bone_global_pose(bones.get_bone_parent(bone)).basis.orthonormalized()
	bones.set_bone_pose_rotation(bone,((above.inverse()*add*above).get_rotation_quaternion()*bones.get_bone_pose_rotation(bone)).normalized())

# ---------- wounds ----------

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

const SPOTS := {"arm":["upperarm.L","forearm.L",0.66,0.10],"shoulder":["upperarm.R","forearm.R",0.24,0.12],
	"neck":["neck","head",0.55,0.07],"head":["head","",0.0,0.055]}

static func dress_wound(figure: Node3D, wound: String, style: String, who := "") -> void:
	for old in figure.find_children("Wound*","BoneAttachment3D",true,false): old.queue_free()
	if wound == "": return
	var sk: Skeleton3D = figure.find_children("*","Skeleton3D",true,false)[0]
	var points := points_of(sk)
	var holder := BoneAttachment3D.new()
	holder.name = "Wound"
	if wound == "face":
		scratches(sk,points,holder,Cast.MASK_UP if who == "billy" else Cast.FACE_UP)
		return
	var spot: Array = SPOTS.get(wound,SPOTS.arm)
	var bone := sk.find_bone(spot[0])
	var rest := sk.get_bone_global_rest(bone)
	var from := rest.origin
	var axis := Vector3.UP
	var middle := from
	if spot[1] != "":
		var next := sk.get_bone_global_rest(sk.find_bone(spot[1])).origin
		axis = (next-from).normalized()
		middle = from.lerp(next,spot[2])
	else:
		# Round the brow.
		var crown := 0.0
		for p in points:
			if p[1] == bone: crown = maxf(crown,p[0].y-from.y)
		middle = from+Vector3(0,maxf((Cast.MASK_UP if who == "billy" else Cast.FACE_UP)+0.085,crown*0.70),0)
	var half: float = spot[3]*0.5
	# The stain sits where you can see it from the front.
	var ahead := Vector3(signf(middle.x)*0.55 if absf(middle.x) > 0.05 else 0.35,0,1.0)
	ahead = (ahead-axis*ahead.dot(axis)).normalized()
	var side := axis.cross(ahead)
	const N := 16
	var around := []
	around.resize(N)
	around.fill(0.0)
	for p in points:
		if p[1] != bone and not (wound == "neck" and p[1] == sk.find_bone("head")): continue
		var d: Vector3 = p[0]-middle
		if absf(d.dot(axis)) > half+0.025: continue
		var r := Vector2(d.dot(ahead),d.dot(side))
		if r.length() > 0.22: continue
		var at := int(roundf(fposmod(r.angle(),TAU)/TAU*N)) % N
		for k in [-1,0,1]:
			var j: int = posmod(at+k,N)
			around[j] = maxf(around[j],r.length()*(1.0 if k == 0 else 0.97))
	var least := 0.0
	for r in around: least = maxf(least,r)
	if least <= 0.0: return
	for i in N:
		if around[i] <= 0.0: around[i] = least*0.8
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ring := func(i: int, row: int) -> Vector3:
		var a := float(i)/N*TAU
		var r: float = around[i % N]+(0.008 if row == 1 else 0.004)
		return middle+axis*(row-1)*half+(ahead*cos(a)+side*sin(a))*r
	for i in N:
		for row in 2:
			for c in [[0,0],[1,0],[1,1],[0,0],[1,1],[0,1]]:
				st.set_uv(Vector2(fposmod(float(i+c[0])/N+0.5,1.0) if i+c[0] != N/2 or c[0] == 0 else 1.0,(row+c[1])*0.5))
				st.add_vertex(rest.affine_inverse()*ring.call(i+c[0],row+c[1]))
	st.generate_normals()
	var mesh := MeshInstance3D.new()
	mesh.mesh = st.commit()
	mesh.set_surface_override_material(0,cloth(style))
	holder.bone_name = sk.get_bone_name(bone)
	sk.add_child(holder)
	holder.add_child(mesh)

static func scratches(sk: Skeleton3D, points: Array, holder: BoneAttachment3D, up: float) -> void:
	var bone := sk.find_bone("head")
	var rest := sk.get_bone_global_rest(bone)
	holder.bone_name = "head"
	sk.add_child(holder)
	for i in 3:
		var x := 0.026+i*0.013
		var y := rest.origin.y+up-0.022-i*0.004
		var z := -INF
		for p in points:
			if p[1] == bone and absf(p[0].x-rest.origin.x-x) < 0.014 and absf(p[0].y-y) < 0.018: z = maxf(z,p[0].z)
		if z == -INF: continue
		var cut := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(0.0045,0.036,0.006)
		cut.mesh = box
		var m := StandardMaterial3D.new()
		m.albedo_color = Color("5c100c")
		m.roughness = 0.6
		cut.set_surface_override_material(0,m)
		cut.transform = rest.affine_inverse()*Transform3D(Basis(Vector3.BACK,0.45),Vector3(rest.origin.x+x,y,z))
		holder.add_child(cut)

static var cloths := {}
static func cloth(style: String) -> StandardMaterial3D:
	if not cloths.has(style):
		var img := Image.create(64,12,false,Image.FORMAT_RGBA8)
		var r := RandomNumberGenerator.new()
		r.seed = 41
		for y in 12:
			for x in 64:
				var c := Color("b8ab8f") if style == "bandage" else Color(0,0,0,0)
				if style == "bandage":
					if (y+x/9) % 4 == 0: c = c.darkened(0.22)
					elif r.randf() < 0.18: c = c.darkened(0.1)
				# Soaked darkest in the middle, ragged at the edge.
				var d := Vector2((x-32.0)/(7.0 if style == "bandage" else 5.5+2.5*sin(y*1.7)),(y-6.0)/(4.4 if style == "bandage" else 6.0)).length()
				if d < 0.55+r.randf()*0.12: c = Color("4a0b08")
				elif d < 0.85+r.randf()*0.25: c = Color("74140f") if style != "bandage" else c.lerp(Color("74140f"),0.75)
				img.set_pixel(x,y,c)
		var m := StandardMaterial3D.new()
		m.albedo_texture = ImageTexture.create_from_image(img)
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		m.roughness = 1.0
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		if style != "bandage": m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		cloths[style] = m
	return cloths[style].duplicate()
