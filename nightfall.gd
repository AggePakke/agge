extends RefCounted

var active := false
var elapsed := 0.0
var key := ""
var rear: OmniLight3D
var side: OmniLight3D
var adjust := 0.0

func source(h,at: Vector3,radius: float,tint: Color) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.position = at
	l.light_color = tint
	l.omni_range = radius
	l.light_specular = 0.18
	l.light_energy = 0.0
	h.world.add_child(l)
	return l

# Unshaded pixel sprites sample nearby lights at their own world position.
func subject(h,point: Vector3) -> Color:
	var tint := Color("495568").lerp(Color("718198"),adjust)
	var lamp: OmniLight3D = h.stage.lantern_light
	if lamp.is_visible_in_tree():
		var reach := 1.0-smoothstep(0.35,lamp.omni_range,point.distance_to(lamp.global_position))
		tint = tint.lerp(Color("ffcb8a"),reach*clampf(lamp.light_energy/1.65,0,1))
	if rear and rear.light_energy>0.:
		var moon:=1.-smoothstep(.25,rear.omni_range,point.distance_to(rear.global_position))
		tint=tint.lerp(rear.light_color,moon*minf(.6,rear.light_energy*.9))
	if side and side.light_energy>0.24:
		var sweep := 1.0-smoothstep(0.3,side.omni_range,point.distance_to(side.global_position))
		tint = tint.lerp(side.light_color,sweep*minf(0.82,side.light_energy*0.8))
	var beam: SpotLight3D = h.flashlight
	if beam.is_visible_in_tree():
		var ray := point-beam.global_position
		var alignment := ray.normalized().dot(-beam.global_basis.z)
		var edge := cos(deg_to_rad(beam.spot_angle))
		var strength := smoothstep(edge,lerpf(edge,1.0,0.85),alignment)
		strength *= 1.0-smoothstep(2.0,beam.spot_range,ray.length())
		tint = tint.lerp(beam.light_color,strength*0.94*clampf(beam.light_energy/2.45,0.0,1.0))
	return tint

func tick(h,dt: float) -> void:
	var event: String = h.survival.current_event
	var wake: bool = h.night and h.event_active and not h.outdoor.active and event not in ["","fred","stille","stjerner"]
	# Keep the fixture off during the cut back to sleep.
	if active and h.night and not h.outdoor.active and (h.turning or h.animation_busy or h.stage.cinematic) and event=="":
		return
	if not wake and not active: return
	if rear==null:
		rear = source(h,Vector3(0,1.98,-4.18),3.7,Color("98bdec"))
		side = source(h,Vector3(-1.68,1.65,-0.36),3.25,Color("a2bce0"))
	if active!=wake:
		active = wake
		h.get_meta("lamp_lens").emission_enabled = not wake
		h.get_meta("lamp_halo").visible = not wake
		h.lamp.visible = not wake
		h.stage.cap_lamp.visible = not wake
		if not wake:
			key = ""
			rear.light_energy = 0
			side.light_energy = 0
			if not h.outdoor.active and h.night:
				h.env.environment.ambient_light_energy = 0.165
				h.env.environment.ambient_light_color = Color("8293ae")
			return
	if event!=key:
		key = event
		elapsed = 0.0
	elapsed += dt
	adjust = smoothstep(0.55,3.8,elapsed)
	var env: Environment = h.env.environment
	env.ambient_light_color = Color("91a2bc")
	env.ambient_light_energy = lerpf(0.078,0.153,adjust)
	var level := lerpf(0.38,1.0,adjust)
	var sweep := smoothstep(1.0,4.7,elapsed)
	var visitor := key in ["f_stranger","r_door","r_final","tyv"]
	var walkers := key in ["vandrere","m_horde","tag","under"]
	var storm := key in ["storm","hagl","regn","laek"]
	var blocked := 0.64*pow(maxf(0.0,sin(elapsed*2.7)),3.0) if walkers and elapsed<8.0 else 0.0
	rear.light_energy = level*(0.16 if storm else 0.66)*(1.0-blocked)
	if walkers:
		rear.position.x=lerpf(-.5,.48,smoothstep(.35,4.8,elapsed))
	else:
		rear.position.x=0.
	side.light_color = Color("ffd8a1") if visitor else Color("98b5da")
	side.position = Vector3(1.55,1.50,-3.3+sweep*5.0) if visitor else Vector3(-1.76,1.72,-0.25)
	side.light_energy = level*(0.09+0.95*sin(PI*sweep) if visitor else 0.23*(1.0-blocked))
