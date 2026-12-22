extends RefCounted
# The light in the camper once you have lain down.
#
# v86 (Agge 2026-12-22): the night was one flat grey, and on quiet nights the
# ceiling lamp was still on. Now nothing in here gives light except what you
# lit yourself. The moon comes in through the windshield behind you and the
# window at the back, broken up by branches that move; the corners are black,
# and your eyes need a few seconds to find the room.
#   passes()   somebody walks through the moonlight: their shadow goes over
#              the whole camper, from the inside of the windshield to the back.
#   cloud()    the moon goes away for a moment. Something may have changed.
#   lens       the peephole is a small blue dot. It goes dark when somebody
#              stands in front of it.
# hold = true hands every light to a scene (odd.gd) until it lets go.

var active := false
var elapsed := 0.0
var time := 0.0
var key := ""
var rear: OmniLight3D       # the glow round the back window
var side: OmniLight3D       # a hand lamp outside, for people at the door
var moon: SpotLight3D       # through the windshield, over your shoulder
var shaft: SpotLight3D      # through the back window, onto the rug
var branches: Array[Node3D] = []
var lens: StandardMaterial3D
var veil: MeshInstance3D    # the dark outside the back window, behind whoever is there
var spy := Vector3(1.9,1.7,1.1)
var adjust := 0.0
var clouded := 0.0          # 0 clear, 1 no moon at all
var hold := false
var covered := 0.0          # seconds left with somebody at the peephole
var flame := 1.65
var flame_at := Vector3.ZERO

func source(h,at: Vector3,radius: float,tint: Color) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.position = at
	l.light_color = tint
	l.omni_range = radius
	l.light_specular = 0.18
	l.light_energy = 0.0
	h.world.add_child(l)
	return l

func beam(h,at: Vector3,to: Vector3,angle: float,reach: float) -> SpotLight3D:
	var l := SpotLight3D.new()
	l.light_color = Color("8fb0e6")
	l.light_specular = 0.1
	l.light_energy = 0.0
	l.spot_angle = angle
	l.spot_range = reach
	l.spot_attenuation = 0.35
	l.spot_angle_attenuation = 0.6
	l.shadow_enabled = true
	l.shadow_bias = 0.04
	l.light_cull_mask = h.CABIN_LAYER
	h.world.add_child(l)
	l.look_at_from_position(at,to,Vector3.UP)
	return l

func build(h) -> void:
	rear = source(h,Vector3(0,1.98,-4.18),2.6,Color("98bdec"))
	side = source(h,Vector3(-1.68,1.65,-0.36),3.25,Color("a2bce0"))
	moon = beam(h,Vector3(2.02,2.45,11.0),Vector3(-0.75,1.32,-1.6),17.0,20.0)
	shaft = beam(h,Vector3(0.35,3.35,-7.0),Vector3(-0.05,0.0,-1.7),16.0,8.5)
	# The painted views stand in the windows; they mustn't shut the moon out.
	for p in h.stage.exterior_panels: p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Branches nobody sees, only their shadow.
	var rng := RandomNumberGenerator.new()
	rng.seed = 86
	for i in 5:
		var arm := Node3D.new()
		arm.position = Vector3(-0.75+i*0.62,2.95-0.12*(i%2),6.9)
		arm.rotation_degrees.z = rng.randf_range(-28,28)
		arm.scale = Vector3.ONE*1.5
		h.world.add_child(arm)
		twig(arm,Vector3(0,-0.55,0),Vector3(0.035,1.25,0.02),0.0)
		for k in 6: twig(arm,Vector3((0.13 if k%2 else -0.13),-0.2-k*0.16,0),Vector3(0.018,0.36,0.02),(1.0 if k%2 else -1.0)*rng.randf_range(35,65))
		branches.append(arm)
	veil = MeshInstance3D.new()
	var pane := QuadMesh.new()
	pane.size = Vector2(3.4,2.2)
	veil.mesh = pane
	var black := StandardMaterial3D.new()
	black.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	black.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	black.albedo_color = Color(0.012,0.018,0.035,0.0)
	veil.material_override = black
	veil.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	veil.position = Vector3(0,1.9,-5.15)
	h.world.add_child(veil)
	var dot := MeshInstance3D.new()
	var disc := SphereMesh.new()
	disc.radius = 0.012
	disc.height = 0.006
	disc.radial_segments = 12
	disc.rings = 4
	dot.mesh = disc
	lens = StandardMaterial3D.new()
	lens.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	lens.albedo_color = Color.BLACK
	lens.cull_mode = BaseMaterial3D.CULL_DISABLED
	dot.material_override = lens
	for a in h.interactables:
		if a.get_meta("label","") != "Peephole": continue
		a.add_child(dot)
		dot.position = Vector3(0.005,0,0)
		dot.rotation_degrees.z = 90
		spy = a.global_position

func twig(parent: Node3D,at: Vector3,size: Vector3,turn: float) -> void:
	var m := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	m.mesh = b
	m.position = at
	m.rotation_degrees.z = turn
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	parent.add_child(m)

# Unshaded pixel sprites sample nearby lights at their own world position.
func subject(h,point: Vector3) -> Color:
	var tint := Color("1c2231").lerp(Color("333e52"),adjust*(1.0-0.6*clouded))
	var lamp: OmniLight3D = h.stage.lantern_light
	if lamp.is_visible_in_tree():
		var reach := 1.0-smoothstep(0.35,lamp.omni_range,point.distance_to(lamp.global_position))
		tint = tint.lerp(Color("ffcb8a"),reach*clampf(lamp.light_energy/1.65,0,1))
	if rear and rear.light_energy>0.:
		var glow:=1.-smoothstep(.25,rear.omni_range,point.distance_to(rear.global_position))
		tint=tint.lerp(rear.light_color,glow*minf(.6,rear.light_energy*.9))
	if side and side.light_energy>0.24:
		var sweep := 1.0-smoothstep(0.3,side.omni_range,point.distance_to(side.global_position))
		tint = tint.lerp(side.light_color,sweep*minf(0.82,side.light_energy*0.8))
	var torch: SpotLight3D = h.flashlight
	if torch.is_visible_in_tree():
		var ray := point-torch.global_position
		var alignment := ray.normalized().dot(-torch.global_basis.z)
		var edge := cos(deg_to_rad(torch.spot_angle))
		var strength := smoothstep(edge,lerpf(edge,1.0,0.85),alignment)
		strength *= 1.0-smoothstep(2.0,torch.spot_range,ray.length())
		tint = tint.lerp(torch.light_color,strength*0.94*clampf(torch.light_energy/2.45,0.0,1.0))
	return tint

const STORMY := ["storm","hagl","regn","laek","gale"]
const AT_DOOR := ["f_stranger","r_door","r_final","tyv","banken"]
const WALKERS := ["vandrere","m_horde","raab"]

func tick(h,dt: float) -> void:
	var event: String = h.survival.current_event
	var wake: bool = h.night and h.event_active and not h.outdoor.active and event != ""
	# Keep the fixture off during the cut back to sleep.
	if active and h.night and not h.outdoor.active and (h.turning or h.animation_busy or h.stage.cinematic) and event=="":
		return
	if not wake and not active: return
	if rear==null: build(h)
	var lamp: OmniLight3D = h.stage.lantern_light
	if active!=wake:
		active = wake
		h.get_meta("lamp_lens").emission_enabled = not wake
		h.get_meta("lamp_halo").visible = not wake
		h.lamp.visible = not wake
		h.stage.cap_lamp.visible = not wake
		lamp.shadow_enabled = wake
		if wake:
			flame = lamp.light_energy
			flame_at = lamp.position
		else:
			key = ""
			hold = false
			clouded = 0.0
			for l in [rear,side,moon,shaft]: l.light_energy = 0.0
			lens.albedo_color = Color.BLACK
			veil.visible = false
			h.water_readout.modulate = Color("2a3332")
			h.water_readout.outline_modulate = Color("d8d2b8")
			lamp.light_energy = flame
			lamp.position = flame_at
			if not h.outdoor.active and h.night:
				h.env.environment.ambient_light_energy = 0.165
				h.env.environment.ambient_light_color = Color("8293ae")
			return
	if event!=key:
		key = event
		elapsed = 0.0
		covered = 9.0 if event in AT_DOOR else 0.0
		if event in WALKERS:
			for i in (4 if event == "m_horde" else 2): passes(h,2.6+i*2.7,3.6)
	elapsed += dt
	time += dt
	covered -= dt
	for i in branches.size():
		branches[i].rotation.z += (0.10 if key in STORMY else 0.025)*sin(time*(0.7+0.13*i)*(2.4 if key in STORMY else 1.0)+i*1.9)*dt
	# The flame is never quite still, so neither are the shadows.
	lamp.light_energy = flame*(0.90+0.07*sin(time*7.3)+0.05*sin(time*12.7+1.3))
	lamp.position = flame_at+Vector3(0.012*sin(time*3.1),0.010*sin(time*4.7),0.012*sin(time*2.3+0.8))
	lens.albedo_color = lens.albedo_color.lerp(Color.BLACK if covered > 0.0 else Color("7fa6df"),minf(1.0,dt*5.0))
	veil.visible = true
	veil.material_override.albedo_color.a = lerpf(0.42,0.97,clouded)
	h.water_readout.modulate = Color("0d1010")
	h.water_readout.outline_modulate = Color("d8d2b8")*subject(h,h.water_readout.global_position)
	h.water_readout.outline_modulate.a = 1.0
	if hold: return
	adjust = smoothstep(0.8,6.5,elapsed)
	var env: Environment = h.env.environment
	env.ambient_light_color = Color("7088b4")
	env.ambient_light_energy = lerpf(0.022,0.060,adjust)*(1.0-0.6*clouded)
	var storm := key in STORMY
	var sky := (0.30 if storm else 1.0)*(1.0-clouded)
	var level := lerpf(0.45,1.0,adjust)*sky
	moon.light_energy = 2.1*level
	shaft.light_energy = 2.4*level
	rear.light_energy = 0.34*level
	var sweep := smoothstep(1.0,4.7,elapsed)
	var visitor := key in AT_DOOR
	side.light_color = Color("ffd8a1") if visitor else Color("98b5da")
	side.position = Vector3(1.55,1.50,-3.3+sweep*5.0) if visitor else Vector3(-1.76,1.72,-0.25)
	side.light_energy = 0.95*sin(PI*sweep) if visitor else 0.0

# Somebody walks past in front of the windshield, close. You only get the shadow.
func passes(h,wait: float,seconds: float,picture := "passenger_older_man") -> void:
	var tex: Texture2D = h.stage.load_picture(picture)
	if tex == null or rear == null: return
	var q := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(1.75*tex.get_width()/tex.get_height(),1.75)
	q.mesh = quad
	var m := StandardMaterial3D.new()
	m.albedo_texture = tex
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	q.material_override = m
	q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	q.position = Vector3(-2.6,1.45,6.0)
	h.world.add_child(q)
	h.nightfx.overlays.append(q)
	var side_of := 1.0 if randf() < 0.5 else -1.0
	q.position.x *= side_of
	var t: Tween = q.create_tween()
	t.tween_interval(wait)
	t.tween_property(q,"position:x",3.2*side_of,seconds)
	t.parallel().tween_method(func(v): q.position.y = 1.45+0.03*absf(sin(v*PI*5.0)),0.0,1.0,seconds)
	t.tween_callback(q.queue_free)

# The moon goes. middle runs in the dark.
func cloud(h,middle: Callable,dark := 1.1) -> void:
	var t: Tween = h.create_tween()
	t.tween_property(self,"clouded",1.0,1.3).set_trans(Tween.TRANS_SINE)
	t.tween_interval(dark*0.5)
	t.tween_callback(middle)
	t.tween_interval(dark*0.5)
	t.tween_property(self,"clouded",0.0,1.6).set_trans(Tween.TRANS_SINE)
