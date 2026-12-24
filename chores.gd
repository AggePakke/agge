extends Node

const Puffs = preload("res://puffs.gd")
# Still Here v0.94 (Agge: actions are scenes, and things must not vanish while
# one is running). Every job has the same shape: you go to it, the thing comes
# forward, the work happens, you see what came of it, and the thing is put away
# again. No hands, ever.
#
# keep(name,node) says "this has to be here until I say otherwise", and
# release(name) says otherwise. review/v94_chores.gd looks at `kept` on every
# frame and fails if a thing is gone, hidden or shrunk to nothing before its
# release. So a scene can't lose its props without somebody noticing.
#
# Hold Space or the mouse button and a scene runs three times as fast. Scenes
# you have seen before can run shorter: Settings, "Shorter scenes".

const WM := preload("res://weapon_models.gd")
const HURRY := 3.0
const SHORT := 1.9

var h
var o                      # outdoor_stop.gd
var running := ""          # the scene, or ""
var step := ""             # come, work, result, away: for the test
var kept := {}             # name -> Node3D
var played := []           # every scene run since the game started
var known := {}            # scenes seen before, saved with the settings
var kit: Node3D            # what the scene brought; gone when it is over
var split_pile: Array[Node3D] = []
var ice_hole: Node3D
var bark: StandardMaterial3D
var pale_bark: StandardMaterial3D
var cut: StandardMaterial3D
var hint: Label
var hint_layer: CanvasLayer
var held_speed := 1.0

func setup(host) -> void:
	h = host
	o = h.outdoor
	process_mode = Node.PROCESS_MODE_ALWAYS
	hint_layer = CanvasLayer.new()
	hint_layer.layer = 7
	add_child(hint_layer)
	hint = Label.new()
	hint.text = "Hold Space to hurry"
	hint.add_theme_font_override("font",load("res://fonts/StillHereText.ttf"))
	hint.add_theme_font_size_override("font_size",20)
	hint.add_theme_color_override("font_color",Color("e8d9b4"))
	hint.add_theme_color_override("font_outline_color",Color(0,0,0,0.85))
	hint.add_theme_constant_override("outline_size",5)
	hint.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	hint.offset_top = -44
	hint.offset_bottom = -16
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.modulate.a = 0.0
	hint_layer.add_child(hint)

func _exit_tree() -> void:
	if held_speed != 1.0: Engine.time_scale = 1.0

# Tests without a screen skip the pictures and keep the rules.
func on() -> bool:
	return h != null and h.is_inside_tree() and (DisplayServer.get_name() != "headless" or OS.get_environment("STILL_HERE_CHORES") == "1")

func _process(_delta: float) -> void:
	if running == "" or get_tree().paused:
		if held_speed != 1.0:
			held_speed = 1.0
			Engine.time_scale = 1.0
		return
	var fast := Input.is_key_pressed(KEY_SPACE) or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
	var base := SHORT if h.pause_menu != null and h.pause_menu.short_scenes and known.has(running) else 1.0
	var want := maxf(base,HURRY) if fast else base
	if want != held_speed:
		held_speed = want
		Engine.time_scale = want

# ---------------------------------------------------------------- the frame round a scene

func begin(name: String) -> bool:
	if running != "" or not on(): return false
	running = name
	step = "come"
	played.append(name)
	kept.clear()
	h.animation_busy = true
	h.clear_choices()
	h.message.text = ""
	if h.interaction_visuals != null: h.interaction_visuals.hover(null)
	kit = Node3D.new()
	kit.name = "Chore"
	(o.root if o.active else h.world).add_child(kit)
	if known.size() < 4:
		var t := create_tween()
		t.tween_property(hint,"modulate:a",0.85,0.4)
	return true

func finish() -> void:
	known[running] = true
	if h.pause_menu != null: h.pause_menu.remember_scenes(known)
	running = ""
	step = ""
	kept.clear()
	if kit != null and is_instance_valid(kit): kit.queue_free()
	kit = null
	held_speed = 1.0
	Engine.time_scale = 1.0
	hint.modulate.a = 0.0
	h.animation_busy = false

func keep(name: String, n: Node3D) -> Node3D:
	kept[name] = n
	return n

func release(name: String) -> void:
	kept.erase(name)

func wait(sec: float) -> void:
	await h.get_tree().create_timer(sec,false).timeout

func fx(kind: String, db := -4.0, pitch := 1.0) -> void:
	h.anims.fx(kind,db,pitch)

func cam() -> Camera3D:
	return h.camera

# ---------------------------------------------------------------- small parts

func bark_mat() -> StandardMaterial3D:
	if bark == null:
		bark = StandardMaterial3D.new()
		bark.albedo_texture = ImageTexture.create_from_image(o.bark_image())
		bark.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		bark.uv1_scale = Vector3(2,1,1)
		cut = StandardMaterial3D.new()
		cut.albedo_texture = ImageTexture.create_from_image(o.rings_image())
		cut.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	return bark

func flat(hex: String, glow := false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(hex)
	m.roughness = 0.9
	if glow: m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return m

func block(size: Vector3, m: Material, at := Vector3.ZERO, parent: Node3D = null) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	n.mesh = b
	n.material_override = m
	n.position = at
	n.layers = 3
	(parent if parent != null else kit).add_child(n)
	return n

func rod(radius: float, length: float, m: Material, sides := 8, top := -1.0, parent: Node3D = null) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.bottom_radius = radius
	c.top_radius = radius if top < 0 else top
	c.height = length
	c.radial_segments = sides
	n.mesh = c
	n.material_override = m
	n.layers = 3
	(parent if parent != null else kit).add_child(n)
	return n

# A round piece of wood with a sawn end at each side.
func billet(radius: float, length: float) -> Node3D:
	var n := Node3D.new()
	kit.add_child(n)
	rod(radius,length,bark_mat(),10,-1.0,n)
	for s in [-1,1]:
		var cap := rod(radius*0.96,0.008,cut,10,-1.0,n)
		cap.position.y = s*length*0.5
	return n

# Half of one: bark outside, pale wood where it split. Flat side towards +x.
func half_billet(radius: float, length: float) -> Node3D:
	bark_mat()
	var n := Node3D.new()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var sides := 6
	for i in sides:
		var a := PI*0.5+PI*i/sides
		var b := PI*0.5+PI*(i+1)/sides
		var pa := Vector3(cos(a)*radius,0,sin(a)*radius)
		var pb := Vector3(cos(b)*radius,0,sin(b)*radius)
		var up := Vector3(0,length*0.5,0)
		var u0 := float(i)/sides
		var u1 := float(i+1)/sides
		for v in [[pa-up,u0,1.0],[pa+up,u0,0.0],[pb+up,u1,0.0],[pa-up,u0,1.0],[pb+up,u1,0.0],[pb-up,u1,1.0]]:
			st.set_normal(Vector3(v[0].x,0,v[0].z).normalized())
			st.set_uv(Vector2(v[1],v[2]))
			st.add_vertex(v[0])
	var skin := MeshInstance3D.new()
	skin.mesh = st.commit()
	var both := bark.duplicate()
	both.cull_mode = BaseMaterial3D.CULL_DISABLED
	skin.material_override = both
	skin.layers = 3
	n.add_child(skin)
	var pale := flat("c79b62")
	block(Vector3(0.006,length,radius*1.98),pale,Vector3(0.002,0,0),n)
	# The grain, so the split face isn't a plank.
	for k in 3: block(Vector3(0.004,length*0.98,0.006),flat("a37a48"),Vector3(0.006,0,(k-1)*radius*0.55),n)
	for s in [-1,1]:
		var end := MeshInstance3D.new()
		var pts := PackedVector3Array()
		var fan := SurfaceTool.new()
		fan.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in sides:
			var a := PI*0.5+PI*i/sides
			var b := PI*0.5+PI*(i+1)/sides
			for p in [Vector3.ZERO,Vector3(cos(a)*radius,0,sin(a)*radius),Vector3(cos(b)*radius,0,sin(b)*radius)]:
				fan.set_normal(Vector3(0,s,0))
				fan.add_vertex(p+Vector3(0,s*length*0.5,0))
		end.mesh = fan.commit()
		var m := flat("c79b62")
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		end.material_override = m
		end.layers = 3
		n.add_child(end)
	kit.add_child(n)
	return n

func twig(length := 0.5) -> Node3D:
	var n := Node3D.new()
	kit.add_child(n)
	bark_mat()
	if pale_bark == null:
		pale_bark = bark.duplicate()
		pale_bark.albedo_color = Color(1.2,1.16,1.1)
	rod(0.023,length,pale_bark,6,0.014,n).rotation_degrees.z = 90
	var side := rod(0.012,length*0.28,pale_bark,5,0.006,n)
	side.position = Vector3(-length*0.18,0.03,0.02)
	side.rotation_degrees = Vector3(25,0,48)
	return n

# Little things flying off: chips, dust, drops.
func spray(at: Vector3, colour: String, count: int, size := 0.014, speed := 1.2, seconds := 0.7) -> void:
	var p := CPUParticles3D.new()
	p.amount = count
	p.one_shot = true
	p.explosiveness = 0.9
	p.lifetime = seconds
	p.direction = Vector3(0,1,0)
	p.spread = 65.0
	p.initial_velocity_min = speed*0.5
	p.initial_velocity_max = speed
	p.gravity = Vector3(0,-5.0,0)
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.3
	var mesh := BoxMesh.new()
	mesh.size = Vector3(size,size*0.4,size*1.6)
	mesh.material = flat(colour)
	p.mesh = mesh
	p.layers = 3
	kit.add_child(p)
	p.global_position = at
	p.emitting = true

func bubbles(at: Vector3, seconds: float) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.amount = 16
	p.lifetime = 0.45
	p.direction = Vector3(0,1,0)
	p.spread = 40.0
	p.initial_velocity_min = 0.05
	p.initial_velocity_max = 0.16
	p.gravity = Vector3.ZERO
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.09
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.5
	var mesh := SphereMesh.new()
	mesh.radius = 0.014
	mesh.height = 0.02
	mesh.radial_segments = 6
	mesh.rings = 3
	mesh.material = flat("d6e6ea",true)
	p.mesh = mesh
	p.layers = 3
	kit.add_child(p)
	p.global_position = at
	p.emitting = true
	h.get_tree().create_timer(seconds,false).timeout.connect(func(): if is_instance_valid(p): p.emitting = false)
	return p

# A thin run of water from a to b.
func stream(a: Vector3, b: Vector3, width := 0.022) -> MeshInstance3D:
	var s := block(Vector3(width,a.distance_to(b),width),flat("a9c8d2",true))
	s.global_position = (a+b)*0.5
	return s

# ---------------------------------------------------------------- things that come and go

func below() -> Vector3:
	return cam().global_transform*Vector3(0.42,-0.86,-0.85)

func arc(n: Node3D, to: Vector3, time: float, lift := 0.18) -> Tween:
	var from := n.global_position
	var mid := from.lerp(to,0.5)+Vector3.UP*lift
	var t := create_tween()
	t.tween_method(func(k: float): if is_instance_valid(n): n.global_position = h.anims.bezier(from,mid,to,k),0.0,1.0,time).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	return t

# A black grip and dark steel are only a shadow against trees and ice.
func lighten(m: Node3D, by: float) -> void:
	for v in m.find_children("*","MeshInstance3D",true,false):
		var mat := v.material_override as ShaderMaterial
		if mat == null: continue
		mat.set_shader_parameter("albedo",Color(by,by,by*0.97))
		mat.set_shader_parameter("metal",0.0)

# The thing itself, from where you keep it to where the work is. Its grip is at
# the node, its business end along `aim` (see swing()).
func bring(item: String, at: Vector3, yaw: float, size := 1.5, tilt := Vector3.ZERO, time := 0.6) -> Node3D:
	var hold := Node3D.new()
	kit.add_child(hold)
	var m: Node3D = WM.model_for(item)
	if m == null: m = stand_in(item)
	else: h.anims.ready_parts(str(WM.ALIASES.get(item,item)),m)
	m.name = "Thing"
	hold.add_child(m)
	m.scale = Vector3.ONE*size
	for v in m.find_children("*","VisualInstance3D",true,false): (v as VisualInstance3D).layers = 3
	if item == "Hand saw": lighten(m,3.2)
	var key := OmniLight3D.new()
	key.light_color = Color("ffe2b8")
	key.omni_range = 1.3
	key.light_energy = (0.28 if item in ["Paper bag","Jerry can","Wet pack"] else 0.75) if o.active else 0.3
	key.position = Vector3(-0.2,0.3,0.35)
	hold.add_child(key)
	hold.global_position = below()
	# In the camper it comes from its own place, and its place is empty meanwhile.
	var shelf: Node3D = null if o.active else h.survival.gear.area_for(item)
	if shelf != null and shelf.is_visible_in_tree():
		hold.global_position = shelf.global_position
		hold.set_meta("home",shelf.global_position)
		hold.set_meta("shelf",shelf)
		shelf.visible = false
	hold.global_rotation = Vector3(0,yaw,0)
	m.rotation_degrees = tilt+Vector3(0,70,20)
	keep(item,hold)
	fx("pickup",-14.0)
	var t := arc(hold,at,time)
	t.parallel().tween_property(m,"rotation_degrees",tilt,time).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await t.finished
	return hold

func thing(hold: Node3D) -> Node3D:
	return hold.get_node("Thing")

func put_away(name: String, time := 0.45) -> void:
	step = "away"
	var hold: Node3D = kept.get(name)
	if hold == null: return
	var t := arc(hold,hold.get_meta("home",below()),time,0.12)
	await t.finished
	release(name)
	if hold.has_meta("shelf") and is_instance_valid(hold.get_meta("shelf")): hold.get_meta("shelf").visible = true
	hold.queue_free()

# Things without a model of their own.
func stand_in(item: String) -> Node3D:
	var n := Node3D.new()
	match item:
		"Fire steel":
			var a := rod(0.008,0.09,flat("3a3d40"),6,-1.0,n)
			a.rotation_degrees.z = 70
			block(Vector3(0.03,0.075,0.006),flat("9aa0a2"),Vector3(0.05,0.02,0.01),n)
			block(Vector3(0.026,0.03,0.018),flat("c0632e"),Vector3(-0.05,-0.02,0),n)
		"Jerry can":
			# v0.99: pressed steel: a cross in the side, three bars to carry it by, a cap.
			block(Vector3(0.25,0.27,0.10),flat("76281f"),Vector3(0,0.15,0),n)
			block(Vector3(0.21,0.31,0.10),flat("76281f"),Vector3(0,0.155,0),n)
			block(Vector3(0.262,0.012,0.108),flat("4c1813"),Vector3(0,0.155,0),n)
			block(Vector3(0.012,0.30,0.108),flat("551c16"),Vector3(0,0.155,0),n).position.x = -0.119
			for face in [-1,1]:
				for lean in [-1,1]:
					var rib := block(Vector3(0.022,0.27,0.008),flat("8d3329"),Vector3(0,0.15,face*0.053),n)
					rib.rotation_degrees.z = lean*38
			for k in 3:
				block(Vector3(0.13,0.014,0.016),flat("4c1813"),Vector3(0.03,0.352,(k-1)*0.032),n)
			for x in [-0.03,0.09]:
				block(Vector3(0.016,0.045,0.086),flat("551c16"),Vector3(x,0.33,0),n)
			block(Vector3(0.052,0.035,0.052),flat("551c16"),Vector3(-0.085,0.325,0),n)
			block(Vector3(0.06,0.018,0.06),flat("8b8069"),Vector3(-0.085,0.35,0),n)
		"Paper bag":
			# v0.99: a bag you can look down into, soft at the rim, berries at the bottom.
			for face in [-1,1]:
				block(Vector3(0.18,0.20,0.005),flat("6f593a" if face < 0 else "7b6442"),Vector3(0,0.10,face*0.058),n)
				block(Vector3(0.005,0.20,0.118),flat("665135"),Vector3(face*0.089,0.10,0),n)
				for k in 5:
					var edge := block(Vector3(0.036,0.026+0.010*((k*3)%4),0.005),flat("88704c"),Vector3((k-2)*0.036,0.206,face*0.061),n)
					edge.rotation_degrees = Vector3(face*(9+5*(k%2)),0,(k%3-1)*4)
				for k in 3:
					var fold := block(Vector3(0.036,0.024+0.008*(k%2),0.005),flat("7f6846"),Vector3(face*0.092,0.206,(k-1)*0.036),n)
					fold.rotation_degrees = Vector3(0,90,-face*11)
				var crease := block(Vector3(0.004,0.17,0.002),flat("584630"),Vector3(face*0.031,0.09,face*0.0615),n)
				crease.rotation_degrees.z = face*7
			block(Vector3(0.172,0.012,0.112),flat("2b2230"),Vector3(0,0.12,0),n)
			for k in 11:
				var dot := block(Vector3(0.024,0.02,0.024),flat(["343d72","46549a","2b325c"][k%3]),Vector3(sin(k*2.4)*0.068,0.128,cos(k*1.7)*0.04),n)
				dot.rotation_degrees.y = k*37
		"Wet pack":
			block(Vector3(0.24,0.30,0.13),flat("3d4a3a"),Vector3(0,0.15,0),n)
			block(Vector3(0.18,0.13,0.05),flat("33402f"),Vector3(0,0.11,0.085),n)
			block(Vector3(0.25,0.09,0.14),flat("2b3529"),Vector3(0,0.29,0),n)
		_:
			block(Vector3(0.1,0.1,0.1),flat("8a6f48"),Vector3(0,0.05,0),n)
	return n

# ---------------------------------------------------------------- the eye

func look_from(eye: Vector3, at: Vector3) -> Transform3D:
	return Transform3D(Basis(),eye).looking_at(at,Vector3.UP)

func glide(goal: Transform3D, time := 0.5, fov := -1.0) -> void:
	var c := cam()
	if h.camera_tween != null and h.camera_tween.is_valid(): h.camera_tween.kill()
	var t := create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	var from := c.global_transform.orthonormalized()
	t.tween_method(func(k: float): c.global_transform = from.interpolate_with(goal.orthonormalized(),k),0.0,1.0,time)
	if fov > 0.0: t.tween_property(c,"fov",fov,time)
	await t.finished

func ground(x: float, z: float) -> Vector3:
	return o.ORIGIN+Vector3(x,o.terrain.stand(o.kind,x,z),z)

# Outside: go there on foot; afterwards back to the place you stood.
func go(eye: Vector3, at: Vector3, pace := 3.2) -> void:
	step = "come"
	await o.stroll(look_from(eye,at),false,pace)

func go_back() -> void:
	step = "away"
	await o.stroll(o.station_transform(o.station),false,3.4)
	o.base_rot = o.camera.rotation_degrees
	o.look_yaw = 0.0

# From which side to come at something: as near to the way from home as the
# tents, trees and logs allow.
func clear_side(at: Vector2, home: Vector2, dist: float) -> Vector2:
	var straight := (home-at).normalized()
	var best := straight
	var least := INF
	var things: Array = o.in_the_way()
	for i in 21:
		var turn := deg_to_rad(((i+1)/2)*13.0*(1 if i%2 else -1))
		var d := straight.rotated(turn)
		var cost := absf(turn)*0.35
		for k in [0.25,0.5,0.75,1.0]:
			for t in things:
				var gap: float = (at+d*dist*k).distance_to(t[0])-t[1]
				if gap < 0.7: cost += (0.7-gap)*0.8
		if cost < least:
			least = cost
			best = d
	return best

# ---------------------------------------------------------------- 1. sticks

# `count` sticks lie along the edge of the trees. One after the other they lift
# off the ground and lie down in the bundle in front of you.
func gather_sticks(area: Node3D, count: int) -> void:
	if count <= 0 or not o.active or not begin("sticks"): return
	bark_mat()
	var at: Vector3 = area.global_position-o.ORIGIN
	var toward := clear_side(Vector2(at.x,at.z),Vector2(1.4,2.0),1.95)
	var across := Vector2(-toward.y,toward.x)
	var many := clampi(count+2,3,5)
	var lying := []
	for i in many:
		var k := (float(i)/(many-1)-0.5)*1.7
		var p := Vector2(at.x,at.z)+across*k+toward*(0.38+0.22*(i%2))
		var s := twig(0.46+0.05*(i%3))
		s.global_position = ground(p.x,p.y)+Vector3(0,0.03,0)
		s.rotation_degrees.y = 25+i*67
		keep("stick %d" % i,s)
		lying.append(s)
	var stand := Vector2(at.x,at.z)+toward*1.95
	var eye := ground(stand.x,stand.y)+Vector3(0,1.5,0)
	await go(eye,o.ORIGIN+Vector3(at.x,o.terrain.stand(o.kind,at.x,at.z)+0.12,at.z)+Vector3(toward.x,0,toward.y)*0.4)
	step = "work"
	var bundle := Node3D.new()
	cam().add_child(bundle)
	bundle.position = Vector3(0.03,-0.30,-0.72)
	bundle.rotation_degrees = Vector3(8,-14,3)
	keep("bundle",bundle)
	var lamp := OmniLight3D.new()
	lamp.light_color = Color("ffe2b8")
	lamp.omni_range = 0.9
	lamp.light_energy = 0.5
	lamp.position = Vector3(-0.1,0.35,0.25)
	bundle.add_child(lamp)
	for i in many:
		var s: Node3D = lying[i]
		# You turn your head to the next one.
		var look := create_tween()
		var goal := look_from(cam().global_position,s.global_position+Vector3(0,0.15,0))
		var from := cam().global_transform
		look.tween_method(func(k: float): cam().global_transform = from.interpolate_with(goal,k*0.35),0.0,1.0,0.26).set_trans(Tween.TRANS_SINE)
		await look.finished
		fx("branch" if i%2 == 0 else "knock",-9.0 if i%2 == 0 else -14.0,1.2+0.12*i)
		spray(s.global_position,"5b4a33",5,0.012,0.7)
		s.reparent(bundle,true)
		var place := Vector3(0.012*(i%3-1),0.034*(i/2)+0.004*i,0.036*(i%2)-0.018)
		var t := create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		t.tween_property(s,"position",place,0.4)
		t.tween_property(s,"rotation_degrees",Vector3(i*40,(i%3-1)*5.0,(i%2)*180.0),0.4)
		t.tween_property(s,"scale",Vector3.ONE*0.9,0.4)
		await t.finished
		var nod := create_tween()
		nod.tween_property(bundle,"position:y",-0.315,0.06)
		nod.tween_property(bundle,"position:y",-0.30,0.1)
	step = "result"
	# A cord round the middle, and it is a bundle.
	block(Vector3(0.012,0.125,0.10),flat("b89a62"),Vector3(0,0.035,0),bundle)
	fx("tear",-16.0,1.6)
	await go_back()
	var down := create_tween()
	down.tween_property(bundle,"position",Vector3(0.3,-0.9,-0.6),0.4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	await down.finished
	for i in many: release("stick %d" % i)
	release("bundle")
	bundle.queue_free()
	finish()

# ---------------------------------------------------------------- 2 and 3. firewood

const STUMP := Vector3(2.5,0.451,3.8)

# The split wood that stays by the stump as long as you stay here.
func pile_spot(i: int) -> Transform3D:
	var row := 0
	var left := i
	var wide := 4
	while left >= wide and wide > 1:
		left -= wide
		wide -= 1
		row += 1
	var p := Vector3(STUMP.x-0.62-0.03*row,0,STUMP.z-0.42+(left+row*0.5)*0.19)
	p.y = o.terrain.stand(o.kind,p.x,p.z)+0.055+row*0.10
	return Transform3D(Basis.from_euler(Vector3(deg_to_rad(6.0*(i%3-1)),deg_to_rad(9.0*(i%3)-7.0),deg_to_rad(90 if i%3 != 1 else -90))),o.ORIGIN+p)

func clear_pile() -> void:
	for n in split_pile: if is_instance_valid(n): n.queue_free()
	split_pile.clear()
	if ice_hole != null and is_instance_valid(ice_hole): ice_hole.queue_free()
	ice_hole = null

func to_pile(n: Node3D, time := 0.42) -> void:
	var i := split_pile.size()
	if i >= 9:
		# The pile is as high as it gets; this one goes inside with the rest.
		var off := arc(n,below(),time)
		off.tween_callback(n.queue_free)
		return
	split_pile.append(n)
	n.reparent(o.root,true)
	for v in n.find_children("*","VisualInstance3D",true,false): (v as VisualInstance3D).layers = 1
	var goal := pile_spot(i)
	var from := n.global_transform
	var mid := from.origin.lerp(goal.origin,0.5)+Vector3(0,0.22,0)
	var t := create_tween()
	t.tween_method(func(k: float):
		if not is_instance_valid(n): return
		n.global_transform = Transform3D(Basis(Quaternion(from.basis.orthonormalized()).slerp(Quaternion(goal.basis),k)),h.anims.bezier(from.origin,mid,goal.origin,k)),0.0,1.0,time).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.tween_callback(func(): fx("knock",-10.0,0.9+0.07*(i%4)))

# Somebody else cuts it: you hear it, and the pile is there.
func add_to_pile(count: int) -> void:
	if not on() or not o.active: return
	var made := kit == null
	if made:
		kit = Node3D.new()
		o.root.add_child(kit)
	for i in count:
		if split_pile.size() >= 9: break
		var n := half_billet(0.085,0.36)
		n.reparent(o.root,true)
		for v in n.find_children("*","VisualInstance3D",true,false): (v as VisualInstance3D).layers = 1
		n.global_transform = pile_spot(split_pile.size())
		split_pile.append(n)
	if made:
		kit.queue_free()
		kit = null

func to_stump() -> void:
	var eye := ground(2.72,2.42)+Vector3(0,1.42,0)
	await go(eye,o.ORIGIN+STUMP+Vector3(0,0.16+o.terrain.stand(o.kind,STUMP.x,STUMP.z),0))

func stump_top() -> Vector3:
	return o.ORIGIN+STUMP

func chop(got: int, tool: String) -> void:
	if not o.active or not begin("chop" if tool != "Hand saw" else "saw"): return
	if tool == "Hand saw": await saw_log(got)
	elif tool == "Hatchet": await axe_log(got)
	else: await knife_log(got)
	await go_back()
	finish()

# A round stands on the block. The axe floats up, swings, bites; it swings
# again and the wood falls open.
func axe_log(got: int) -> void:
	bark_mat()
	var rounds := 2 if got >= 3 else 1
	var waiting := []
	for i in rounds:
		var b := billet(0.095,0.34)
		var p := ground(STUMP.x+0.34+0.24*i,STUMP.z-0.34-0.06*i)
		b.global_position = p+Vector3(0,0.095,0)
		b.rotation_degrees = Vector3(0,40-i*50,90)
		keep("round %d" % i,b)
		waiting.append(b)
	await to_stump()
	step = "work"
	var top := stump_top()
	# The axe hangs to the right of the wood, head towards it.
	var yaw := cam().global_rotation.y+deg_to_rad(34)
	var reach := 0.36*1.25
	var dir := Vector3(-sin(yaw),0,-cos(yaw))
	var axe: Node3D = null
	for i in rounds:
		var b: Node3D = waiting[i]
		var up := arc(b,top+Vector3(0,0.17,0),0.4,0.26)
		up.parallel().tween_property(b,"rotation_degrees",Vector3(0,20,0),0.4)
		await up.finished
		fx("knock",-8.0,1.1)
		var grip := top+Vector3(0,0.38,0)-dir*reach
		if axe == null: axe = await bring("Hatchet",grip+Vector3(0,0.06,0),yaw,1.25,Vector3(-48,0,0),0.55)
		var m := thing(axe)
		for blow in 2:
			var t := create_tween()
			t.tween_property(m,"rotation_degrees:x",12.0,0.34).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN_OUT)
			t.parallel().tween_property(axe,"global_position",grip+Vector3(0,0.10,0)-dir*0.05,0.34).set_trans(Tween.TRANS_SINE)
			t.tween_callback(func(): h.anims.trail_start(m,Vector3(0,0.36,-0.11)); fx("swing",-12.0,1.2))
			t.tween_property(m,"rotation_degrees:x",-91.0,0.10).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			t.parallel().tween_property(axe,"global_position",grip-Vector3(0,0.02 if blow == 0 else 0.20,0),0.10).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			await t.finished
			h.anims.trail_stop()
			h.anims.thud()
			h.anims.rattle(0.03)
			fx("chop",-5.0,1.0+0.1*blow)
			spray(top+Vector3(0,0.35,0),"d6ad72",12 if blow == 0 else 22,0.022,1.7)
			if blow == 0:
				# Stuck in the grain; a wriggle and it is free.
				var w := create_tween()
				w.tween_interval(0.1)
				w.tween_property(m,"rotation_degrees:z",7.0,0.08)
				w.tween_property(m,"rotation_degrees:z",-6.0,0.08)
				w.tween_property(m,"rotation_degrees:z",0.0,0.06)
				w.tween_callback(func(): fx("creak",-20.0,2.2))
				await w.finished
		# It opens: two halves, where one round stood.
		var halves := []
		var lie := b.global_transform
		release("round %d" % i)
		b.queue_free()
		for s in 2:
			var half := half_billet(0.095,0.34)
			half.global_transform = Transform3D(Basis(Vector3.UP,yaw+(0.0 if s == 0 else PI)),lie.origin)
			keep("half %d.%d" % [i,s],half)
			halves.append(half)
		var fall := create_tween().set_parallel()
		for s in 2:
			var half: Node3D = halves[s]
			var out := -half.global_basis.x
			fall.tween_property(half,"global_position",half.global_position+out*0.17-Vector3(0,0.05,0),0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			fall.tween_property(half,"rotation:z",half.rotation.z+deg_to_rad(62),0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		var back := create_tween().set_parallel()
		back.tween_property(axe,"global_position",grip+Vector3(0,0.05,0)-dir*0.12,0.3).set_trans(Tween.TRANS_SINE)
		back.tween_property(m,"rotation_degrees:x",-48.0,0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		await fall.finished
		to_pile(halves[0],0.4)
		await wait(0.12)
		to_pile(halves[1],0.4)
		await wait(0.42)
		release("half %d.0" % i)
		release("half %d.1" % i)
	step = "result"
	await wait(0.25)
	await put_away("Hatchet")

# A long branch across the block; the saw goes back and forth till the end
# drops, the branch slides along, and it goes again.
func saw_log(got: int) -> void:
	bark_mat()
	var top := stump_top()
	var side := cam_side()
	var cuts := 2 if got >= 2 else 1
	var pieces := []
	var length := 0.30
	# Sawn pieces that still hang together, plus what lies on the block.
	for i in cuts+1:
		var b := billet(0.075,length if i < cuts else 0.52)
		pieces.append(b)
		keep("log %d" % i,b)
	var lay := func(shift: float):
		var x := 0.40+shift
		for i in pieces.size():
			var b = pieces[i]
			if not kept.has("log %d" % i) or b == null: continue
			var l: float = length if i < cuts else 0.52
			b.global_position = top+Vector3(0,0.077,0)+side*(x-l*0.5-(i*length))
			b.global_basis = Basis(side.cross(Vector3.UP).normalized(),deg_to_rad(90))
	# side is to the right of the picture; pieces go from there and inwards.
	lay.call(0.0)
	await to_stump()
	step = "work"
	var yaw := cam().global_rotation.y
	var ahead := Vector3(-sin(yaw),0,-cos(yaw))
	var saw: Node3D = null
	for c in cuts:
		var kerf := top+Vector3(0,0.16,0)+side*(0.40-length)
		var grip := kerf-ahead*0.34
		if saw == null: saw = await bring("Hand saw",grip+Vector3(0,0.06,0),yaw,1.5,Vector3(-88,0,0),0.55)
		var m := thing(saw)
		var slot := block(Vector3(0.007,0.01,0.16),flat("2a1c10"))
		slot.global_position = kerf
		slot.global_basis = Basis(Vector3.UP,yaw)
		for k in 6:
			var deep := 0.145*(k+1)/6.0
			var t := create_tween()
			t.tween_property(saw,"global_position",grip+ahead*0.13-Vector3(0,deep-0.02,0),0.12).set_trans(Tween.TRANS_SINE)
			t.tween_callback(func():
				spray(kerf-Vector3(0,deep*0.5,0),"e2c48f",6,0.009,0.6,0.5)
				slot.scale.y = maxf(1.0,deep/0.01)
				slot.global_position = kerf-Vector3(0,deep*0.5,0))
			t.tween_property(saw,"global_position",grip-ahead*0.09-Vector3(0,deep-0.01,0),0.13).set_trans(Tween.TRANS_SINE)
			if k%3 == 0: fx("saw",-8.0,1.0+0.05*c)
			await t.finished
		# The end drops off.
		slot.queue_free()
		fx("branch",-8.0,1.3)
		to_pile(pieces[c],0.45)
		m.rotation_degrees.x = -80
		var lift := create_tween()
		lift.tween_property(saw,"global_position",grip+Vector3(0,0.1,0),0.2)
		await lift.finished
		await wait(0.2)
		release("log %d" % c)
		if c < cuts-1:
			# The log slides one length along.
			var slide := create_tween()
			slide.tween_method(lay,0.0,length,0.3).set_trans(Tween.TRANS_SINE)
			await slide.finished
			m.rotation_degrees.x = -88
			fx("scrape",-18.0,1.4)
	step = "result"
	await wait(0.2)
	await put_away("Hand saw")
	# What is left over is the last piece of firewood.
	to_pile(pieces[cuts],0.4)
	await wait(0.42)
	release("log %d" % cuts)

# To the right of the picture when you stand at the block.
func cam_side() -> Vector3:
	var from := Vector3(2.72,0,2.42)
	var ahead := (Vector3(STUMP.x,0,STUMP.z)-from).normalized()
	return ahead.cross(Vector3.UP).normalized()

# Only a knife: it stands in the end of a thin piece and is knocked through.
func knife_log(_got: int) -> void:
	bark_mat()
	var b := billet(0.05,0.30)
	b.global_position = ground(STUMP.x+0.36,STUMP.z-0.34)+Vector3(0,0.05,0)
	b.rotation_degrees = Vector3(0,30,90)
	keep("round 0",b)
	var club := billet(0.032,0.34)
	club.global_position = ground(STUMP.x+0.55,STUMP.z-0.25)+Vector3(0,0.035,0)
	club.rotation_degrees = Vector3(0,75,90)
	keep("club",club)
	await to_stump()
	step = "work"
	var top := stump_top()
	var up := arc(b,top+Vector3(0,0.15,0),0.35,0.22)
	up.parallel().tween_property(b,"rotation_degrees",Vector3(0,20,0),0.35)
	await up.finished
	fx("knock",-10.0,1.3)
	var yaw := cam().global_rotation.y+deg_to_rad(60)
	var dir := Vector3(-sin(yaw),0,-cos(yaw))
	var edge := top+Vector3(0,0.315,0)
	var knife: Node3D = await bring("Pocketknife",edge-dir*0.22,yaw,1.5,Vector3(-90,0,0),0.5)
	var lie := club.global_transform
	var ready_at := edge+Vector3(0,0.24,0)+dir*0.03
	var rise := arc(club,ready_at,0.3,0.1)
	rise.parallel().tween_property(club,"global_rotation",Vector3(deg_to_rad(90),yaw+deg_to_rad(90),0),0.3)
	await rise.finished
	for k in 3:
		var t := create_tween()
		t.tween_property(club,"global_position",ready_at+Vector3(0,0.08,0),0.16).set_trans(Tween.TRANS_SINE)
		t.tween_property(club,"global_position",edge+Vector3(0,0.06-k*0.05,0)+dir*0.03,0.07).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		t.tween_property(knife,"global_position",edge-dir*0.22-Vector3(0,0.05*(k+1),0),0.05)
		await t.finished
		fx("chop",-9.0,1.5+0.1*k)
		h.anims.rattle(0.012)
		spray(edge-Vector3(0,0.04*k,0),"d6ad72",5,0.012,0.8)
	var halves := []
	release("round 0")
	b.queue_free()
	for s in 2:
		var half := half_billet(0.05,0.30)
		half.global_transform = Transform3D(Basis(Vector3.UP,yaw+(0.0 if s == 0 else PI)),top+Vector3(0,0.15,0))
		keep("half 0.%d" % s,half)
		halves.append(half)
	await wait(0.05)
	to_pile(halves[0],0.4)
	to_pile(halves[1],0.45)
	var rest := arc(club,lie.origin,0.4,0.1)
	rest.parallel().tween_property(club,"global_rotation",lie.basis.get_euler(),0.4)
	await wait(0.45)
	release("half 0.0")
	release("half 0.1")
	step = "result"
	await put_away("Pocketknife")
	release("club")

# ---------------------------------------------------------------- 4. a fire

# The sticks are stacked, a match is struck, there is smoke, a glow, a flame.
func light_fire(what: String) -> void:
	if not o.active or not begin("fire"): return
	var c := cam()
	var fire: Vector3 = o.fire_node.global_position
	step = "work"
	var i := 0
	for n in o.wood_pile.get_children():
		if n.visible: continue
		var home: Transform3D = n.global_transform
		n.visible = true
		n.global_position = below()+c.global_basis.x*(-0.5 if i%2 else 0.0)
		keep("log %d" % i,n)
		var t := arc(n,home.origin,0.34,0.3)
		t.tween_callback(func(): n.global_transform = home; fx("knock",-12.0,1.2+0.1*randf()))
		i += 1
		await wait(0.2)
	await wait(0.3)
	var tool: String = {"match":"Matches","lighter":"Storm lighter"}.get(what,"Fire steel")
	var near := (c.global_position-fire).normalized()
	var at := fire+Vector3(0,0.36,0)+near*0.42
	var tilt: Vector3 = h.anims.POSE.get(tool,Vector3(10,-20,0))
	var hold: Node3D = await bring(tool,at,c.global_rotation.y,2.0,tilt,0.45)
	if tool == "Fire steel":
		for k in 2:
			var t := create_tween()
			t.tween_property(thing(hold),"position",Vector3(0.05,0.03,0),0.12)
			t.tween_property(thing(hold),"position",Vector3.ZERO,0.07)
			t.tween_callback(func(): fx("strike",-5.0,1.3); h.anims.sparks(hold.global_position-Vector3(0,0.03,0),"ffd27a",18))
			t.tween_interval(0.12)
			await t.finished
	else:
		# The flame is there halfway through; then it goes down to the wood.
		h.anims.motion(tool,thing(hold),tilt)
		await wait(1.05 if tool == "Matches" else 0.5)
	var lower := create_tween()
	lower.tween_property(hold,"global_position",fire+Vector3(0,0.22,0)+near*0.36,0.35).set_trans(Tween.TRANS_SINE)
	await lower.finished
	fx("hiss",-22.0,1.5)
	o.smoke.visible = true
	o.smoke.emitting = true
	var glow: OmniLight3D = o.fire_light
	var t2 := create_tween()
	for e in [0.5,0.2,0.8,0.4,1.1]: t2.tween_property(glow,"light_energy",e,0.12)
	await t2.finished
	step = "result"
	o.fire_lit = true
	o.update_fire_visual()
	o.crackle.play()
	if o.fire_sprite != null:
		var full: float = o.fire_sprite.pixel_size
		var foot: float = o.fire_sprite.position.y
		var grow := create_tween()
		grow.tween_method(func(k: float):
			o.fire_sprite.pixel_size = full*k
			o.fire_sprite.position.y = foot*k,0.2,1.0,0.9).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await wait(0.3)
	await put_away(tool)
	await wait(0.35)
	finish()

# Raw meat on a stick: it turns over the flames and goes from red to brown.
func roast(count: int) -> void:
	if not o.active or not begin("roast"): return
	bark_mat()
	var c := cam()
	var fire: Vector3 = o.fire_node.global_position
	var here := c.global_transform
	var toward := (c.global_position-fire)*Vector3(1,0,1)
	await glide(look_from(fire+toward.normalized()*1.15+Vector3(0,1.12,0),fire+Vector3(0,0.42,0)),0.5)
	var hold := Node3D.new()
	kit.add_child(hold)
	keep("spit",hold)
	var stick := rod(0.012,0.85,bark,6,0.007,hold)
	stick.rotation_degrees.z = 90
	var meat := flat("b0504a")
	meat.emission_enabled = true
	meat.emission = Color("3a1a12")
	for i in clampi(count,1,4):
		var lump := MeshInstance3D.new()
		var ball := SphereMesh.new()
		ball.radius = 0.052
		ball.height = 0.092
		ball.radial_segments = 7
		ball.rings = 4
		lump.mesh = ball
		lump.material_override = meat
		lump.layers = 3
		lump.scale = Vector3(1.15,0.95+0.1*(i%2),1.0)
		hold.add_child(lump)
		lump.position = Vector3(-0.22+0.115*i,0,0)
		lump.rotation_degrees = Vector3(i*43,i*31,i*17-8)
	hold.global_position = below()
	hold.global_rotation.y = c.global_rotation.y
	await arc(hold,fire+Vector3(0,0.60,0)+toward.normalized()*0.10,0.6).finished
	step = "work"
	var t := create_tween().set_parallel()
	t.tween_property(hold,"rotation:x",TAU*1.5,2.4)
	t.tween_property(meat,"albedo_color",Color("7a4424"),2.4)
	for k in 4:
		var s := create_tween()
		s.tween_interval(0.55*k)
		s.tween_callback(func(): fx("hiss",-20.0,1.7+0.2*k); h.anims.sparks(fire+Vector3(0,0.45,0),"ffb24a",5))
	await wait(0.9)
	h.anims.steam(hold.global_position+Vector3(0,0.08,0),1.4)
	await t.finished
	step = "result"
	await wait(0.3)
	step = "away"
	await arc(hold,below(),0.45,0.1).finished
	release("spit")
	await glide(here,0.4)
	finish()

# ---------------------------------------------------------------- 5. the pot

# v0.100: a cut of raw meat: dark red with streaks of fat, a rim of fat along
# one side. It was a plain red box.
var marbled: StandardMaterial3D
func raw_piece(which: int) -> MeshInstance3D:
	if marbled == null:
		var r := RandomNumberGenerator.new()
		r.seed = 7
		var img := Image.create(24,16,false,Image.FORMAT_RGB8)
		for y in 16:
			for x in 24: img.set_pixel(x,y,[Color("8a2f2c"),Color("96362f"),Color("7a2828")][r.randi()%3])
		for i in 7:       # the streaks wander across it
			var at := Vector2i(r.randi()%24,r.randi()%16)
			for n in r.randi_range(4,8):
				img.set_pixel(posmod(at.x,24),clampi(at.y,0,15),Color("d9a898") if n%3 else Color("c98577"))
				at += Vector2i(1,r.randi_range(-1,1))
		marbled = StandardMaterial3D.new()
		marbled.albedo_texture = ImageTexture.create_from_image(img)
		marbled.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		marbled.roughness = 0.45
	var lump := block(Vector3.ONE*0.01,marbled)
	var ball := SphereMesh.new()
	ball.radius = 0.05
	ball.height = 0.045
	ball.radial_segments = 9
	ball.rings = 4
	lump.mesh = ball
	lump.scale = Vector3(1.15,1.0,0.8+0.12*(which%2))
	lump.rotation_degrees = Vector3(12,40+which*65,8)
	var rim := MeshInstance3D.new()
	var edge := SphereMesh.new()
	edge.radius = 0.046
	edge.height = 0.036
	edge.radial_segments = 9
	edge.rings = 3
	rim.mesh = edge
	rim.material_override = flat("dcc3a2")
	rim.layers = lump.layers
	rim.position = Vector3(0.010,0,0.008)
	lump.add_child(rim)
	return lump

# food: a tin is opened and tipped into the pot. Otherwise it is raw meat.
func cook(what: String, raw := 0) -> void:
	if o.active or not begin("cook"): return
	var pot: Vector3 = h.anims.pot_pos()
	var was := cam().global_transform
	var was_fov: float = cam().fov
	await glide(look_from(pot+Vector3(-0.72,0.50,0.30),pot+Vector3(0,0.06,0)),0.5,52.0)
	var yaw := cam().global_rotation.y
	var toward := (cam().global_position-pot)
	toward.y = 0
	toward = toward.normalized()
	step = "work"
	var over := pot+Vector3(0,0.34,0)+toward*0.05
	if raw <= 0:
		var tin: Node3D = await bring("Canned food",over+toward*0.14,yaw,1.25,Vector3(26,-18,0),0.5)
		var m := thing(tin)
		var lid: Node3D = h.anims.part(m,"lid")
		fx("tear",-10.0,1.2)
		var open := create_tween()
		if lid != null: open.tween_property(lid,"rotation_degrees:x",-110.0,0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		else: open.tween_interval(0.3)
		open.tween_property(m,"rotation_degrees",Vector3(-10,0,112),0.35).set_trans(Tween.TRANS_SINE)
		await open.finished
		for k in 3:
			var lump := block(Vector3(0.035,0.028,0.035),flat(["8a4b26","b5702f","7a3d22"][k]))
			lump.global_position = tin.global_position+Vector3(-0.02,-0.03,0)
			var f := create_tween()
			f.tween_property(lump,"global_position",pot+Vector3(0,0.06,0),0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			f.tween_callback(func(): fx("drip",-8.0,0.7+0.1*k); lump.queue_free())
			await wait(0.13)
		await wait(0.12)
		await put_away("Canned food")
		step = "work"
	else:
		for k in clampi(raw,1,3):
			var lump := raw_piece(k)
			lump.global_position = below()
			keep("meat %d" % k,lump)
			await arc(lump,over,0.35).finished
			var f := create_tween()
			f.tween_property(lump,"global_position",pot+Vector3(0,0.05,0),0.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			await f.finished
			fx("drip",-6.0,0.6)
			release("meat %d" % k)
			lump.queue_free()
	# Water after it.
	var mug: Node3D = await bring("Enamel mug",over+toward*0.13,yaw,1.2,Vector3(0,0,0),0.4)
	var tip := create_tween()
	tip.tween_property(thing(mug),"rotation_degrees",Vector3(-78,0,0),0.3).set_trans(Tween.TRANS_SINE)
	await tip.finished
	var run := stream(over+Vector3(0,0.03,0),pot+Vector3(0,0.05,0),0.02)
	fx("pour",-8.0)
	await wait(0.5)
	run.queue_free()
	await put_away("Enamel mug",0.35)
	step = "work"
	await flame_to(what,pot-Vector3(0,0.10,0)+toward*0.2,yaw)
	step = "result"
	h.anims.pot_steam()
	fx("pour",-18.0,0.5)
	await wait(1.3)
	await glide(was,0.45,was_fov)
	finish()

# A match, the lighter or the steel comes to a flame that isn't there yet.
func flame_to(what: String, at: Vector3, yaw: float) -> void:
	var tool: String = {"match":"Matches","lighter":"Storm lighter"}.get(what,"Fire steel")
	var tilt: Vector3 = h.anims.POSE.get(tool,Vector3(10,-20,0))
	var hold: Node3D = await bring(tool,at,yaw,1.1,tilt,0.4)
	if tool == "Fire steel":
		fx("strike",-5.0,1.3)
		h.anims.sparks(at,"ffd27a",22)
		await wait(0.25)
	else:
		h.anims.motion(tool,thing(hold),tilt)
		await wait(1.1 if tool == "Matches" else 0.5)
	h.anims.flame_light(at,"ffae5a",2.4,0.9)
	await put_away(tool,0.35)

# ---------------------------------------------------------------- the stove

# Sticks first, then a log if there is one, then the match.
func light_stove(what: String, logs: int) -> void:
	if o.active or not h.has_meta("stove") or not begin("stove"): return
	bark_mat()
	var stove: Node3D = h.get_meta("stove")
	var mouth := stove.global_transform*Vector3(0,0.0,0.23)
	var was := cam().global_transform
	var was_fov: float = cam().fov
	await glide(look_from(Vector3(0.84,1.78,-2.98),mouth+Vector3(-0.03,0.02,0)),0.45,46.0)
	step = "work"
	# The little door swings out, and there is a dark room behind it.
	var pane: MeshInstance3D = stove.get_node("StoveGlow")
	var hinge := Node3D.new()
	kit.add_child(hinge)
	hinge.global_position = stove.global_transform*Vector3(-0.15,0.02,0.236)
	block(Vector3(0.30,0.26,0.012),h.materials.trim,Vector3(0.15,0,0),hinge)
	block(Vector3(0.03,0.06,0.02),h.materials.metal,Vector3(0.27,0,0.012),hinge)
	keep("stove door",hinge)
	var hole := block(Vector3(0.26,0.22,0.004),flat("0e0b0a",true))
	hole.global_position = stove.global_transform*Vector3(0,0.02,0.231)
	fx("creak",-10.0,1.7)
	var open := create_tween()
	open.tween_property(hinge,"rotation_degrees:y",-112.0,0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await open.finished
	var pieces := []
	for i in 3+mini(logs,2):
		var n: Node3D = twig(0.24) if i < 3 else billet(0.034,0.2)
		if i >= 3: n.get_child(0).rotation_degrees.z = 0
		n.global_position = below()+Vector3(0.05*i,0,0)
		n.rotation_degrees = Vector3(0,14*(i-1),0) if i < 3 else Vector3(0,8,90)
		keep("wood %d" % i,n)
		pieces.append(n)
		var goal := mouth+Vector3(0.02*(i%3-1),-0.075+0.022*i,0.012)
		await arc(n,goal,0.27,0.12).finished
		fx("knock",-14.0,1.5-0.1*i)
	await flame_to(what,mouth+Vector3(0.02,-0.03,0.16),cam().global_rotation.y)
	step = "result"
	h.set_stove(true)
	hole.queue_free()
	for i in pieces.size(): release("wood %d" % i)
	for n in pieces: n.queue_free()
	fx("hiss",-20.0,0.8)
	var shut := create_tween()
	shut.tween_interval(0.35)
	shut.tween_property(hinge,"rotation_degrees:y",0.0,0.25).set_trans(Tween.TRANS_SINE)
	shut.tween_callback(func(): fx("knock",-8.0,0.8))
	# The fire shows through the glass again when the door is shut.
	await shut.finished
	release("stove door")
	hinge.visible = false
	await wait(0.6)
	await glide(was,0.45,was_fov)
	finish()

# ---------------------------------------------------------------- 6. water

func dip_point(label: String) -> Vector3:
	match label:
		"Creek":
			var x := 1.2
			return o.ORIGIN+Vector3(x,o.terrain.CREEK_Y,o.terrain.creek_mid(x)-0.35)
		"Rain barrel": return o.ORIGIN+Vector3(-0.6,0.86,13.2)
		"Water pump": return o.ORIGIN+Vector3.ZERO
	var lx := -1.6
	return o.ORIGIN+Vector3(lx,o.WATER_Y,o.terrain.shoreline(lx)+0.75)

func fetch(label: String, vessel: String) -> void:
	if not o.active or not begin("water"): return
	if vessel == "Bottles": vessel = "Empty bottle"
	if label == "Water pump": await pump(vessel)
	else: await dip(label,vessel)
	await go_back()
	finish()

func dip(label: String, vessel: String) -> void:
	var p := dip_point(label)
	var barrel := label == "Rain barrel"
	var back := Vector3(0,0,-1)
	var eye := p+back*(0.85 if not barrel else 0.85)+Vector3(0,0.86 if not barrel else 0.78,0)
	await glide(look_from(eye,p+Vector3(0,0.05,0)),0.7)
	step = "work"
	var yaw := cam().global_rotation.y
	var icy: bool = h.survival.seasons.winter
	if icy:
		# The skin of ice gives first.
		fx("lake_ice",-6.0,1.3)
		var dark := rod(0.24,0.006,flat("1d2b30"),9)
		dark.global_position = p+Vector3(0,0.016,0)
		for k in 5:
			var shard := block(Vector3(0.09,0.012,0.06),flat("dfe9ec"))
			shard.global_position = p+Vector3(cos(k*1.25)*0.24,0.022,sin(k*1.25)*0.24)
			shard.rotation_degrees.y = k*50
	var tall: float = {"Water bladder":0.8,"Bucket":0.85,"Pot":0.85,"Empty bottle":1.25,"Enamel mug":1.4}.get(vessel,1.0)
	var upright := Vector3(0,-20,0)
	var jug: Node3D = await bring(vessel,p+Vector3(0,0.34,0),yaw,tall,upright,0.55)
	var m := thing(jug)
	var inside := empty(m)
	var t := create_tween()
	t.tween_property(m,"rotation_degrees",Vector3(-62,-20,0),0.3).set_trans(Tween.TRANS_SINE)
	t.parallel().tween_property(jug,"global_position",p+Vector3(0,0.10,0),0.4).set_trans(Tween.TRANS_SINE)
	t.tween_callback(func():
		o.splash.pitch_scale = 1.0
		o.splash.play()
		ring(p,0.32 if barrel else 1.0))
	t.tween_property(jug,"global_position",p+Vector3(0,-0.02,0),0.25)
	await t.finished
	bubbles(p+Vector3(0,0.02,0)-back*0.08,1.2)
	fx("pour",-7.0,0.8)
	# It drinks: rocks a little, and sinks as it gets heavy.
	for k in 3:
		var g := create_tween()
		g.tween_property(jug,"global_position:y",p.y-0.035-0.02*k,0.17).set_trans(Tween.TRANS_SINE)
		g.parallel().tween_property(m,"rotation_degrees:z",5.0 if k%2 else -5.0,0.17)
		g.tween_property(jug,"global_position:y",p.y-0.02-0.02*k,0.17).set_trans(Tween.TRANS_SINE)
		await g.finished
		if k == 1: ring(p,0.36 if barrel else 1.0)
	step = "result"
	if inside != null: inside.visible = true
	var up := create_tween()
	up.tween_property(m,"rotation_degrees",upright,0.35).set_trans(Tween.TRANS_SINE)
	up.parallel().tween_property(jug,"global_position",p+Vector3(0,0.24,0),0.75).set_trans(Tween.TRANS_SINE)
	await up.finished
	drops(jug,p)
	var sway := create_tween()
	for a in [4.0,-3.0,1.5]: sway.tween_property(m,"rotation_degrees:z",a,0.16).set_trans(Tween.TRANS_SINE)
	await sway.finished
	await put_away(vessel,0.6)

# What is in it when it comes: nothing. Gives back the water, to show later.
func empty(m: Node3D) -> Node3D:
	for n in m.find_children("soup*","Node3D",true,false): n.visible = false
	var w: Node3D = m.find_child("water",true,false) as Node3D
	if w == null:
		# The pot is modelled with a stew in it. The same surface does for water.
		w = m.find_child("soup",true,false) as Node3D
		if w == null: return null
		for n in [w]+w.find_children("*","Node3D",true,false):
			n.visible = true
			if n is MeshInstance3D: n.material_override = flat("4d6f7c",true)
	w.visible = false
	return w

func ring(p: Vector3, wide := 1.0) -> void:
	o.ripple(p-o.ORIGIN,wide,p.y+0.02)

func drops(from: Node3D, p: Vector3) -> void:
	for k in 4:
		var d := block(Vector3(0.012,0.02,0.012),flat("bcd6de",true))
		d.global_position = from.global_position+Vector3(0.04*(k%2)-0.02,0.0,0.02)
		var t := create_tween()
		t.tween_interval(0.09*k)
		t.tween_property(d,"global_position:y",p.y,0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		t.tween_callback(func(): fx("drip",-16.0,1.2+0.1*k); d.queue_free())

# Up and down with the handle, and it comes.
func pump(vessel: String) -> void:
	var handle: Node3D = o.get_meta("pump_handle")
	var pump_node: Node3D = handle.get_parent()
	var spout := pump_node.global_transform*Vector3(0,0.78,0.40)
	var front := pump_node.global_basis.z.normalized()
	var side := pump_node.global_basis.x.normalized()
	var eye := spout+front*0.95+side*0.75+Vector3(0,0.62,0)
	await glide(look_from(eye,spout+Vector3(0,-0.12,0)),0.75)
	step = "work"
	var stand := pump_node.global_transform*Vector3(0,0.42,0.42)
	var tall: float = {"Water bladder":0.75,"Bucket":0.8,"Pot":0.8,"Empty bottle":1.2,"Enamel mug":1.3}.get(vessel,1.0)
	var under: Node3D = await bring(vessel,stand,cam().global_rotation.y,tall,Vector3(0,-20,0),0.5)
	var inside := empty(thing(under))
	var rest := handle.rotation_degrees.x
	var run: MeshInstance3D = null
	for k in 4:
		var t := create_tween()
		t.tween_property(handle,"rotation_degrees:x",rest+46.0,0.2).set_trans(Tween.TRANS_SINE)
		t.tween_callback(func(): fx("squeak",-10.0,0.9+0.06*k))
		t.tween_property(handle,"rotation_degrees:x",rest,0.24).set_trans(Tween.TRANS_SINE)
		await t.finished
		if k == 1:
			fx("pour",-6.0)
			run = stream(spout,stand+Vector3(0,0.12,0),0.035)
		if k >= 1: spray(stand+Vector3(0,0.14,0),"bcd6de",6,0.010,0.5,0.4)
	step = "result"
	if inside != null: inside.visible = true
	await wait(0.35)
	if run != null:
		var thin := create_tween()
		thin.tween_property(run,"scale",Vector3(0.3,1,0.3),0.25)
		await thin.finished
		run.queue_free()
	await put_away(vessel,0.55)

# ---------------------------------------------------------------- 7. fishing: the ice

# A ring is sawn in the ice, the plug goes under, and there is black water.
func ice(at: Vector3) -> void:
	if not o.active or not on(): return
	if ice_hole != null and is_instance_valid(ice_hole): return
	if not begin("ice"): return
	var c := cam()
	var here := c.global_transform
	step = "work"
	await glide(look_from(here.origin-Vector3(0,0.35,0)-here.basis.z*0.1,at),0.45)
	var yaw := c.global_rotation.y
	var water := Node3D.new()
	o.root.add_child(water)
	water.global_position = at
	ice_hole = water
	var saw: Node3D = await bring("Hand saw",at+Vector3(0.21,0.54,0),yaw,1.5,Vector3(205,75,0),0.5)
	var shine := OmniLight3D.new()
	shine.light_color = Color("f2f0e6")
	shine.omni_range = 1.6
	shine.light_energy = 1.4
	saw.add_child(shine)
	shine.position = Vector3(0,0.75,0.55)
	var parts := 10
	for k in parts:
		var a := TAU*k/parts
		var p := at+Vector3(cos(a)*0.21,0,sin(a)*0.21)
		var t := create_tween()
		t.tween_property(saw,"global_position",p+Vector3(0,0.36,0),0.09).set_trans(Tween.TRANS_SINE)
		t.tween_property(saw,"global_position",p+Vector3(0,0.54,0),0.09).set_trans(Tween.TRANS_SINE)
		if k%4 == 0: fx("saw",-8.0,1.4)
		await t.finished
		spray(p,"eef5f7",4,0.012,0.7,0.5)
		var seam := block(Vector3(0.035,0.01,0.14),flat("16242a"),Vector3.ZERO,water)
		seam.global_position = p+Vector3(0,0.008,0)
		seam.rotation.y = -a
		seam.layers = 1
	# The plug tips and slides under.
	var plug := rod(0.19,0.03,flat("dfe9ec"),10)
	plug.global_position = at+Vector3(0,0.012,0)
	var pool := rod(0.225,0.012,flat("14232a"),12,-1.0,water)
	pool.global_position = at+Vector3(0,0.004,0)
	pool.layers = 1
	fx("lake_ice",-5.0,1.2)
	var sink := create_tween()
	sink.tween_property(plug,"rotation_degrees:z",24.0,0.25)
	sink.parallel().tween_property(plug,"global_position:y",at.y-0.05,0.3)
	sink.tween_callback(func():
		o.splash.pitch_scale = 0.9
		o.splash.play()
		o.ripple(at-o.ORIGIN,0.5,at.y+0.02))
	sink.tween_property(plug,"global_position:y",at.y-0.4,0.25)
	await sink.finished
	step = "result"
	await wait(0.2)
	await put_away("Hand saw")
	await glide(here,0.35)
	finish()

# ---------------------------------------------------------------- 8. what is used on yourself

# The thing floats in front of you, does its work and goes home to its shelf.
# Nothing else can be pressed meanwhile, and what it did comes after.
func use(item: String, times := 1, heal := false) -> void:
	if not begin("use "+item): return
	step = "work"
	if heal: h.ui.show_gauge("health")
	if heal: h.anims.heal()
	h.anims.held_use(item,times)
	keep(item,h.anims.held_node)
	while h.anims.held_node != null and is_instance_valid(h.anims.held_node) and h.anims.hover_tween == null: await h.get_tree().process_frame
	# Until it is on its way home.
	while h.anims.hover_tween != null: await h.get_tree().process_frame
	step = "away"
	release(item)
	while h.anims.held_node != null and is_instance_valid(h.anims.held_node): await h.get_tree().process_frame
	finish()

# ---------------------------------------------------------------- 9. repairs

# Out to the front of the camper, bonnet up. You see what is wrong, the tools go
# to work on it, and it isn't wrong any more. how: 1 quick, 2 proper, 3 all of it.
func repair(how: int, well: bool) -> void:
	if running != "" or not on(): return
	if o.active or h.night or o.closed_day == h.day:
		await use("Tool roll",mini(3,how+1))
		return
	h.animation_busy = true
	if not o.built: o.build()
	var dark: ColorRect = o.fade
	var a := create_tween()
	a.tween_property(dark,"color:a",1.0,0.3)
	await a.finished
	o.door_sound()
	h.animation_busy = false
	var told: Array = o.report.duplicate()
	o.report.clear()
	o.enter()
	if o.entry_tween != null and o.entry_tween.is_valid(): o.entry_tween.kill()
	o.walking = false
	begin("repair")
	var rig: Node3D = o.rig
	var at := func(p: Vector3) -> Vector3: return rig.global_transform*p
	# The bonnet is a plate on the nose; under it, the engine.
	var bonnet: Node3D = o.hp.camper_bonnet
	var bay := Node3D.new()
	rig.add_child(bay)
	bay.position = Vector3(-3.37,1.215,0)
	var parts := engine(bay)
	var eye: Vector3 = at.call(Vector3(-4.08,1.98,0.12))
	cam().global_transform = look_from(eye,at.call(Vector3(-3.38,1.28,0.0)))
	cam().fov = 58.0
	var lamp := OmniLight3D.new()
	lamp.light_color = Color("ffe6c0")
	lamp.light_energy = 0.7
	lamp.omni_range = 1.8
	lamp.position = Vector3(-0.5,0.75,-0.3)
	bay.add_child(lamp)
	var hinge := Node3D.new()
	rig.add_child(hinge)
	hinge.position = bonnet.position
	bonnet.reparent(hinge,true)
	hinge.rotation_degrees.z = -72
	keep("engine",bay)
	var b := create_tween()
	b.tween_property(dark,"color:a",0.0,0.35)
	fx("creak",-8.0,1.2)
	# What is wrong.
	var leak: CPUParticles3D = parts.leak
	leak.emitting = true
	var wag := create_tween().set_loops()
	wag.tween_property(parts.bolt,"rotation_degrees:z",9.0,0.07)
	wag.tween_property(parts.bolt,"rotation_degrees:z",-9.0,0.07)
	fx("hiss",-10.0,1.1)
	await wait(1.1)
	step = "work"
	var yaw := cam().global_rotation.y
	var spot: Vector3 = parts.bolt.global_position
	var near := (cam().global_position-spot).normalized()
	var roll: Node3D = await bring("Tool roll",spot+near*0.30+cam().global_basis.x*0.34-cam().global_basis.y*0.10,yaw,0.8,h.anims.POSE["Tool roll"],0.5)
	# One spanner out of the roll, onto the bolt.
	var key := Node3D.new()
	kit.add_child(key)
	var steel := flat("b9bfc0")
	steel.metallic = 0.6
	steel.roughness = 0.45
	block(Vector3(0.17,0.012,0.022),steel,Vector3(0.10,0,0),key)
	block(Vector3(0.05,0.013,0.018),steel,Vector3(0.0,0,0.022),key)
	block(Vector3(0.05,0.013,0.018),steel,Vector3(0.0,0,-0.022),key)
	key.global_position = roll.global_position
	key.global_rotation.y = yaw
	keep("spanner",key)
	await arc(key,spot+Vector3(0,0.02,0),0.3,0.12).finished
	wag.kill()
	parts.bolt.rotation_degrees.z = 0
	for k in 1+how:
		var t := create_tween()
		t.tween_property(key,"rotation:y",key.rotation.y-deg_to_rad(75),0.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		t.parallel().tween_property(parts.bolt,"rotation:y",parts.bolt.rotation.y-deg_to_rad(75),0.2)
		t.parallel().tween_property(parts.bolt,"position:y",parts.bolt.position.y-0.008,0.2)
		t.tween_callback(func(): fx("knock",-14.0,2.4); fx("creak",-18.0,1.8+0.1*k))
		t.tween_property(key,"rotation:y",key.rotation.y,0.13)
		await t.finished
	if not well:
		# It slips.
		fx("knock",-2.0,1.6)
		h.anims.rattle(0.05)
		h.anims.sparks(spot,"ffd27a",14)
		await wait(0.2)
	# The hose is wrapped, and the hiss dies.
	var band: Node3D = parts.band
	band.visible = true
	parts.split.visible = false
	band.scale = Vector3(1,0.05,0.05)
	fx("tear",-6.0)
	var wrap := create_tween()
	wrap.tween_property(band,"scale",Vector3.ONE,0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await wrap.finished
	if well:
		Puffs.thin_out(leak,0.35)
		if how >= 2:
			# The belt comes tight.
			var tight := create_tween()
			tight.tween_property(parts.belt,"position:y",parts.belt.position.y+0.035,0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			fx("squeak",-14.0,1.3)
			await tight.finished
	else: (leak.mesh as QuadMesh).material.albedo_color.a *= 0.45
	step = "result"
	await arc(key,roll.global_position,0.28,0.1).finished
	release("spanner")
	key.visible = false
	await put_away("Tool roll")
	fx("engine",-14.0,1.0)
	var shiver := create_tween()
	for k in 10: shiver.tween_property(bay,"position:x",-3.37+(0.004 if k%2 else -0.004),0.05)
	await shiver.finished
	var shut := create_tween()
	shut.tween_property(hinge,"rotation_degrees:z",0.0,0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await shut.finished
	h.anims.thud()
	h.anims.rattle(0.02)
	await wait(0.2)
	var c := create_tween()
	c.tween_property(dark,"color:a",1.0,0.3)
	await c.finished
	release("engine")
	bonnet.reparent(rig,true)
	hinge.queue_free()
	bay.queue_free()
	finish()
	h.close_detail(true)
	o.report.assign(told)
	dark.color.a = 1.0
	var d := create_tween()
	d.tween_property(dark,"color:a",0.0,0.35)

# What is under the bonnet: a block, a battery, a hose with a split in it, a
# slack belt and a bolt that has worked loose.
func engine(bay: Node3D) -> Dictionary:
	var black := flat("1b1d1e")
	o.fit(bay,"engine",Vector3.ZERO)
	# The hose, across the front.
	var hose := rod(0.032,0.62,black,8,-1.0,bay)
	hose.position = Vector3(-0.22,0.10,-0.16)
	hose.rotation_degrees = Vector3(90,0,0)
	var split := block(Vector3(0.012,0.012,0.07),flat("6a2620"),Vector3(-0.236,0.13,-0.22),bay)
	var band := Node3D.new()
	bay.add_child(band)
	band.position = Vector3(-0.22,0.10,-0.22)
	var tape := rod(0.037,0.13,flat("a7aaa6"),8,-1.0,band)
	tape.rotation_degrees.x = 90
	band.visible = false
	# The belt sags between two wheels.
	var belt := Node3D.new()
	bay.add_child(belt)
	belt.position = Vector3(-0.23,0.09,0.24)
	for z in [-0.07,0.13]:
		var wheel := rod(0.045,0.03,flat("8b8f8f"),10,-1.0,bay)
		wheel.position = Vector3(-0.23,0.12,0.24+z)
		wheel.rotation_degrees.z = 90
	block(Vector3(0.02,0.012,0.2),black,Vector3(-0.012,0.0,0.03),belt)
	# And the bolt.
	var bolt := Node3D.new()
	bay.add_child(bolt)
	bolt.position = Vector3(-0.14,0.20,0.03)
	rod(0.022,0.022,flat("c4c8c6"),6,-1.0,bolt)
	rod(0.010,0.09,flat("9aa09e"),6,-1.0,bolt).position.y = -0.045
	var steam := CPUParticles3D.new()
	steam.amount = 14
	steam.lifetime = 0.8
	steam.direction = Vector3(-0.2,1,0)
	steam.spread = 14.0
	steam.initial_velocity_min = 0.35
	steam.initial_velocity_max = 0.6
	steam.gravity = Vector3(0,0.2,0)
	steam.scale_amount_min = 0.6
	steam.scale_amount_max = 1.8
	var q := QuadMesh.new()
	q.size = Vector2(0.10,0.10)
	var m := flat("e4e6e2",true)
	m.albedo_color.a = 0.4
	Puffs.dress(m,"puff")
	q.material = m
	steam.mesh = q
	steam.emitting = false
	steam.layers = 3
	bay.add_child(steam)
	steam.position = Vector3(-0.236,0.14,-0.22)
	return {"split":split,"leak":steam,"band":band,"belt":belt,"bolt":bolt}

# ---------------------------------------------------------------- 10. boards

# The door is braced: two boards come up from under the bench, lie across the
# frame, and the tape goes over their ends. They stay till morning.
func boards(quick := false) -> void:
	if not h.has_meta("side_door"): return
	if o.active or not begin("boards"):
		h.anims.tape_door()
		return
	h.anims.clear_door_tape()
	var hinge: Node3D = h.get_meta("side_door")
	var was := cam().global_transform
	var was_fov: float = cam().fov
	var face: Vector3 = hinge.global_transform*Vector3(-0.15,1.25,0.54)
	if not quick: await glide(look_from(face+Vector3(-1.75,0.32,0.35),face),0.5,60.0)
	step = "work"
	var pine := StandardMaterial3D.new()
	pine.albedo_texture = ImageTexture.create_from_image(o.tex.boards("9a7a4e"))
	pine.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	pine.uv1_scale = Vector3(0.6,0.6,0.6)
	var up := []
	for i in 2:
		var b := block(Vector3(0.035,0.15,1.28),pine)
		b.layers = 1
		b.global_position = Vector3(-0.9,0.25,face.z-1.0) if not quick else below()
		b.rotation_degrees = Vector3(20,60,0)
		keep("board %d" % i,b)
		up.append(b)
		var goal: Vector3 = hinge.global_transform*Vector3(-0.165,1.62-0.62*i,0.54)
		var t := arc(b,goal,0.5,0.25)
		t.parallel().tween_property(b,"rotation_degrees",hinge.global_rotation_degrees+Vector3(4.0 if i == 0 else -3.0,0,0),0.5).set_trans(Tween.TRANS_SINE)
		await t.finished
		h.anims.thud()
		h.anims.rattle(0.02)
		b.reparent(hinge,true)
		h.anims.door_tape.append(b)
	var roll: Node3D = null
	if not quick: roll = await bring("Tape",hinge.global_transform*Vector3(-0.32,1.62,0.0),cam().global_rotation.y,1.3,Vector3(0,60,0),0.45)
	for i in 2:
		for s in [-1,1]:
			var end: Vector3 = Vector3(-0.19,1.62-0.62*i,0.54+s*0.58)
			if roll != null:
				var fly := create_tween()
				fly.tween_property(roll,"global_position",hinge.global_transform*(end+Vector3(-0.12,0.13,0)),0.16).set_trans(Tween.TRANS_SINE)
				await fly.finished
			var strip := block(Vector3(0.008,0.02,0.075),h.materials.metal,end,hinge)
			strip.layers = 1
			h.anims.door_tape.append(strip)
			fx("tear",-9.0,1.0+0.1*i)
			var bm: BoxMesh = strip.mesh
			var t := create_tween()
			t.tween_method(func(v: float): bm.size = Vector3(0.008,v,0.075),0.02,0.30,0.16)
			if roll != null: t.parallel().tween_property(roll,"global_position",hinge.global_transform*(end+Vector3(-0.12,-0.13,0)),0.16)
			await t.finished
	step = "result"
	if roll != null: await put_away("Tape")
	await wait(0.35)
	for i in 2: release("board %d" % i)
	if not quick: await glide(was,0.45,was_fov)
	finish()

# ---------------------------------------------------------------- the smaller ones

# Berries go from the bush to a paper bag.
func berries() -> void:
	if not o.active or not begin("berries"): return
	var bush: Vector3 = o.ORIGIN+Vector3(-3.0,o.terrain.stand(o.kind,-3.0,7.6),7.6)
	var here := cam().global_transform
	await glide(look_from(bush+Vector3(0.35,1.12,-1.35),bush+Vector3(0,0.3,0)),0.5)
	step = "work"
	var bag: Node3D = await bring("Paper bag",cam().global_transform*Vector3(0.16,-0.30,-0.80),cam().global_rotation.y,1.0,Vector3(14,-12,0),0.4)
	for i in 9:
		var b := MeshInstance3D.new()
		var s := SphereMesh.new()
		s.radius = 0.019
		s.height = 0.038
		s.radial_segments = 6
		s.rings = 4
		b.mesh = s
		b.material_override = flat("46549a")
		b.layers = 3
		kit.add_child(b)
		b.global_position = bush+Vector3(sin(i*2.1)*0.5,0.28+0.05*(i%3),cos(i*1.7)*0.15-0.12)
		var t := arc(b,bag.global_transform*Vector3(0,0.23,0),0.34,0.2)
		t.tween_callback(func(): fx("knock",-22.0,2.4+0.1*(i%4)); b.queue_free())
		if i%3 == 0: fx("branch",-22.0,2.0)
		await wait(0.13)
	await wait(0.3)
	step = "result"
	await put_away("Paper bag")
	await glide(here,0.4)
	finish()

# The noose is laid across the trail and stays there.
func snare() -> void:
	if not o.active or not begin("snare"): return
	var p := ground(1.0,9.35)
	var here := cam().global_transform
	await glide(look_from(p+Vector3(0.08,0.95,-0.95),p+Vector3(0,0.05,0)),0.5)
	step = "work"
	var s: Node3D = await bring("Snare",p+Vector3(0,0.35,0),cam().global_rotation.y,2.6,Vector3(0,20,0),0.5)
	var down := create_tween()
	down.tween_property(s,"global_position",p+Vector3(0,0.02,0),0.4).set_trans(Tween.TRANS_SINE)
	await down.finished
	fx("strike",-14.0,1.8)
	for k in 6:
		var leaf := block(Vector3(0.07,0.006,0.05),flat(["6b4a26","7d5a2c","4f3a20"][k%3]))
		leaf.global_position = p+Vector3(sin(k*2.3)*0.16,0.5,cos(k*1.9)*0.14)
		leaf.rotation_degrees.y = k*61
		var f := create_tween()
		f.tween_property(leaf,"global_position:y",p.y+0.015,0.35).set_trans(Tween.TRANS_SINE)
		await wait(0.08)
	step = "result"
	await wait(0.6)
	release("Snare")
	await glide(here,0.4)
	finish()

# The hose goes in, the can fills.
func siphon() -> void:
	if not o.active or o.wreck == null or not begin("siphon"): return
	var car: Vector3 = o.wreck.global_position
	var c := cam()
	var toward := c.global_position-car
	toward.y = 0
	toward = toward.normalized()
	step = "work"
	var here := c.global_transform
	var spot := car+toward*2.15
	spot.y = o.ORIGIN.y+o.terrain.stand(o.kind,spot.x-o.ORIGIN.x,spot.z-o.ORIGIN.z)
	await glide(look_from(here.origin-Vector3(0,0.25,0)+here.basis.x*0.35,spot+Vector3(0,0.35,0)-toward*0.45),0.45)
	var can: Node3D = await bring("Jerry can",spot+Vector3(0,0.02,0),c.global_rotation.y,1.0,Vector3(0,-15,0),0.55)
	fx("knock",-10.0,0.7)
	var black := flat("1c1e1f")
	var from := car+toward*1.15+Vector3(0,0.62,0)
	var to: Vector3 = can.global_transform*Vector3(-0.09,0.36,0)
	var last := from
	var hose := Node3D.new()
	kit.add_child(hose)
	hose.global_position = from.lerp(to,0.5)
	keep("hose",hose)
	for i in range(1,11):
		var k := i/10.0
		var p := from.lerp(to,k)+Vector3(0,0.16*sin(k*PI),0)
		var bit := rod(0.014,last.distance_to(p)+0.01,black,6,-1.0,hose)
		bit.global_position = (last+p)*0.5
		bit.quaternion = Quaternion(Vector3.UP,(p-last).normalized())
		last = p
		await wait(0.03)
	fx("pour",-8.0,0.7)
	for k in 5:
		var t := create_tween()
		t.tween_property(thing(can),"scale",Vector3(1.03,0.98,1.03),0.13)
		t.tween_property(thing(can),"scale",Vector3.ONE,0.17)
		if k%2: fx("drip",-12.0,0.6)
		await t.finished
	step = "result"
	release("hose")
	hose.queue_free()
	await put_away("Jerry can",0.6)
	await glide(here,0.4)
	finish()

# A big job on something outside: the tools at work on it.
func strip() -> void:
	if not o.active or o.wreck == null or not begin("strip"): return
	var car: Vector3 = o.wreck.global_position
	var c := cam()
	var near := (c.global_position-car).normalized()
	var at := car+near*2.2+Vector3(0,0.15,0)
	step = "work"
	var tilt: Vector3 = h.anims.POSE["Tool roll"]
	var roll: Node3D = await bring("Tool roll",at,c.global_rotation.y,1.5,tilt,0.5)
	for k in 3:
		await h.anims.motion("Tool roll",thing(roll),tilt)
		var bit := block(Vector3(0.22,0.03,0.16),flat(["6c7274","8b8f8f","4a4d4e"][k]))
		bit.global_position = car+near*1.4+Vector3(0,0.6,0)
		var beside := at+c.global_basis.x*(0.55+0.12*k)
		var lands := ground(beside.x-o.ORIGIN.x,beside.z-o.ORIGIN.z)+Vector3(0,0.03+0.03*k,0)
		var t := arc(bit,lands,0.35,0.3)
		t.parallel().tween_property(bit,"rotation_degrees",Vector3(0,k*40,4),0.35)
		t.tween_callback(func(): fx("knock",-8.0,0.8+0.15*k); h.anims.rattle(0.012))
	step = "result"
	await wait(0.4)
	await put_away("Tool roll")
	finish()
