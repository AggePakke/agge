extends RefCounted
# Still Here v34: the house at night is a scarier place.
# - A window beside the back door. During the 15 seconds of looking around, a
#   dead hand slams against the glass, harder and faster as time runs out. A
#   dark shape moves behind it, the glass smears and cracks.
# - Dim, sickly room lights. While you pack and run, some bulbs are faulty and
#   flicker, and the closer the zombie gets, the more the whole house stutters.

var hp
var stand_off := -1.0     # from its feet to its palms on the glass
var struck := false
var window_center := Vector3(10.0,1.5,8.97)
var pane: MeshInstance3D
var smears: Array = []
var cracks: Array = []
var bang_player: AudioStreamPlayer3D
var next_bang := 2.0
var bang_anim := 0.0
var bangs := 0
var lights: Array = []  # [OmniLight3D, base energy, faulty]
var flick := {}
var blackout := 0.0
var next_blackout := 6.0
var hum: AudioStreamPlayer3D

func setup(house) -> void:
	hp = house

func glass_mat() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.32,0.4,0.44,0.28)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.roughness = 0.1
	m.metallic_specular = 0.9
	return m

# Called from build_house in place of the plain north wall of the utility room.
func build_window() -> void:
	var c := window_center
	var mats = hp.mats
	# Wall infill under the sill and over the window (the gap is in wall_x).
	hp.solid(Vector3(c.x,0.55,c.z),Vector3(0.8,1.1,0.06),mats.utility)
	hp.solid(Vector3(c.x,2.075,c.z),Vector3(0.8,0.35,0.06),mats.utility)
	# The red siding outside has the same hole (wall_x at z 9.04).
	hp.bx(Vector3(c.x,0.55,9.04),Vector3(0.8,1.1,0.08),mats.outside)
	hp.bx(Vector3(c.x,2.075,9.04),Vector3(0.8,0.35,0.08),mats.outside)
	hp.bx(Vector3(c.x,1.08,9.12),Vector3(0.92,0.05,0.14),mats.white)
	for s in [-1.0,1.0]: hp.bx(Vector3(c.x+s*0.42,1.5,9.09),Vector3(0.06,0.86,0.04),mats.white)
	# Frame and sill, then the glass, which also blocks.
	hp.bx(Vector3(c.x,1.08,c.z-0.06),Vector3(0.92,0.05,0.16),mats.white)
	hp.bx(Vector3(c.x,1.92,c.z),Vector3(0.86,0.05,0.09),mats.white)
	for s in [-1.0,1.0]: hp.bx(Vector3(c.x+s*0.41,1.5,c.z),Vector3(0.05,0.84,0.09),mats.white)
	hp.bx(Vector3(c.x,1.5,c.z),Vector3(0.03,0.8,0.07),mats.white)
	pane = hp.solid(Vector3(c.x,1.5,c.z),Vector3(0.78,0.8,0.02),glass_mat())
	# Smears and cracks start hidden.
	var smear_mat := StandardMaterial3D.new()
	smear_mat.albedo_color = Color(0.25,0.05,0.04,0.55)
	smear_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	smear_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	for p in [Vector3(0.16,1.55,0),Vector3(0.12,1.42,0),Vector3(0.22,1.36,0),Vector3(-0.14,1.6,0)]:
		var sm: MeshInstance3D = hp.bx(Vector3(c.x+p.x,p.y,c.z-0.015),Vector3(0.07,0.12,0.004),smear_mat)
		sm.visible = false
		smears.append(sm)
	var crack_mat := StandardMaterial3D.new()
	crack_mat.albedo_color = Color(0.85,0.9,0.92,0.8)
	crack_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	crack_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	for k in 7:
		var ang := float(k)*51.0+12.0
		var clen := 0.08+0.04*float(k%3)
		var cr: MeshInstance3D = hp.bx(Vector3(c.x+0.18+cos(deg_to_rad(ang))*clen*0.5,1.5+sin(deg_to_rad(ang))*clen*0.5,c.z-0.016),Vector3(clen,0.006,0.003),crack_mat)
		cr.rotation_degrees.z = ang
		cr.visible = false
		cracks.append(cr)
	# A cold light outside so the hand and the shape behind it can be seen.
	var cold := OmniLight3D.new()
	cold.position = c + Vector3(0.1,0.55,0.4)
	cold.light_color = Color("8fa3c8")
	cold.light_energy = 1.3
	cold.omni_range = 1.7
	hp.root.add_child(cold)
	bang_player = AudioStreamPlayer3D.new()
	bang_player.stream = hp.recorded_or("slam",bang_stream())
	bang_player.unit_size = 4.0
	bang_player.max_distance = 26.0
	bang_player.volume_db = 2.0
	bang_player.position = c
	hp.root.add_child(bang_player)

# A heavy thud on glass: a low knock plus a short rattle.
func bang_stream() -> AudioStreamWAV:
	var rate := 22050
	var n := int(rate*0.45)
	var data := PackedByteArray()
	data.resize(n*2)
	var r := RandomNumberGenerator.new()
	r.seed = 4401
	var lp := 0.0
	for i in n:
		var t := float(i)/rate
		var knock := sin(TAU*(70.0-40.0*t)*t)*exp(-t*16.0)
		var rattle := r.randf_range(-1.0,1.0)*exp(-t*9.0)*0.35*(0.5+0.5*sin(t*TAU*31.0))
		lp += (rattle-lp)*0.35
		var v := clampf(knock*0.95+lp+sin(TAU*1900.0*t)*exp(-t*30.0)*0.12,-1.0,1.0)
		data.encode_s16(i*2,int(v*30000))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.data = data
	return wav

# ---------- Lights ----------

# v40: the dark rooms. A TV left on in the living room throws cold, jumpy
# light; moonlight comes in through three windows and casts the frames on the
# floor; a weak green night light glows low in the bathroom.
var tv: OmniLight3D
var tv_t := 0.0
var tv_level := 1.0

func moon(at: Vector3, normal: Vector3) -> void:
	var sp := SpotLight3D.new()
	sp.light_color = Color("7d93c4")
	sp.light_energy = 2.2
	sp.spot_range = 7.0
	sp.spot_angle = 32.0
	sp.spot_attenuation = 0.8
	sp.shadow_enabled = true
	hp.root.add_child(sp)
	# Outside and above the window, shining down into the room.
	sp.position = at - normal*2.2 + Vector3(0,1.6,0)
	sp.look_at(at + normal*2.0 + Vector3(0,-1.5,0),Vector3.UP)

func build_mood() -> void:
	tv = OmniLight3D.new()
	tv.light_color = Color("9fb6e0")
	tv.light_energy = 0.8
	tv.omni_range = 3.4
	tv.omni_attenuation = 1.4
	tv.shadow_enabled = true
	tv.position = Vector3(3.6,0.85,3.6)
	hp.root.add_child(tv)
	# The screen itself glows.
	var glow := StandardMaterial3D.new()
	glow.albedo_color = Color("6f86b0")
	glow.emission_enabled = true
	glow.emission = Color("8ea4d0")
	glow.emission_energy_multiplier = 1.4
	hp.bx(Vector3(3.952,0.795,3.545),Vector3(0.012,0.30,0.39),glow)
	tv.set_meta("screen",glow)
	moon(Vector3(2.0,1.5,0.06),Vector3(0,0,1))
	moon(Vector3(0.06,1.5,7.0),Vector3(1,0,0))
	moon(Vector3(0.06,1.5,2.4),Vector3(1,0,0))
	var night := OmniLight3D.new()
	night.light_color = Color("7fd39a")
	night.light_energy = 0.35
	night.omni_range = 2.2
	night.position = Vector3(7.3,0.35,5.3)
	hp.root.add_child(night)
	var nl := StandardMaterial3D.new()
	nl.albedo_color = Color("9fe0b0")
	nl.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	hp.bx(Vector3(7.42,0.35,5.3),Vector3(0.03,0.06,0.04),nl)

func update_tv(delta: float) -> void:
	if tv == null: return
	tv_t -= delta
	if tv_t <= 0.0:
		# Static jumps between levels, now and then a long dark beat.
		tv_t = hp.rng.randf_range(0.05,0.18)
		tv_level = hp.rng.randf_range(0.55,1.15) if hp.rng.randf() > 0.06 else 0.1
		if tv_level < 0.2: tv_t = hp.rng.randf_range(0.3,0.8)
	var f := tv_level*(0.94+0.06*sin(Time.get_ticks_msec()*0.09))
	if blackout > 0.0: f *= 0.05
	tv.light_energy = 0.8*f
	(tv.get_meta("screen") as StandardMaterial3D).emission_energy_multiplier = 1.4*f

func add_light(l: OmniLight3D) -> void:
	lights.append([l,l.light_energy,false])

func pick_faulty() -> void:
	# Two bulbs are on their way out, always including the utility room.
	for e in lights:
		var p: Vector3 = (e[0] as OmniLight3D).position
		if p.distance_to(Vector3(9.75,2.55,7)) < 0.5 or p.distance_to(Vector3(6,2.55,2.5)) < 0.5: e[2] = true

# ---------- Per frame ----------

func update(delta: float, phase: String, clock: float) -> void:
	if phase == "look": update_window(delta,clock)
	update_lights(delta,phase)
	update_tv(delta)

# The real zombie stands at the window during the look phase, then walks to
# the back door beside it when the time is up (house_phase.release_zombie).
func update_window(delta: float, clock: float) -> void:
	var z: Node3D = hp.zombie
	if z == null: return
	z.visible = true
	z.rotation_degrees.y = 0.0
	next_bang -= delta
	var urgency := clampf(1.0-clock/hp.LOOK_TIME,0.0,1.0)
	if next_bang <= 0.0:
		bangs += 1
		bang_anim = 0.26
		next_bang = lerpf(2.4,0.55,urgency) + hp.rng.randf_range(0.0,0.5)
		bang_player.pitch_scale = hp.rng.randf_range(0.85,1.1)
		bang_player.play()
		for i in mini(smears.size(),bangs/2): smears[i].visible = true
		if clock < 6.0:
			for i in clampi(bangs-4,0,cracks.size()): cracks[i].visible = true
	# Pull back, then slam the palm into the glass; the pane shivers.
	var back := 0.0
	if bang_anim > 0.0:
		bang_anim -= delta
		back = sin(clampf(bang_anim/0.26,0.0,1.0)*PI)
		pane.position.x = window_center.x + hp.rng.randf_range(-0.005,0.005)
	var sway := sin(Time.get_ticks_msec()*0.0021)
	z.position = Vector3(9.86+0.03*sway,0,9.74+0.14*back)
	var p: Dictionary = hp.zparts
	if p.has("body"):
		# v87: both fists on the pane; it winds up again until the next blow.
		if stand_off < 0.0: stand_off = p.body.press_reach()
		z.position = Vector3(window_center.x+0.03*sway,0,window_center.z+0.05+stand_off)
		if back > 0.0 and not struck: p.body.bang()
		struck = back > 0.0
		p.body.player.speed_scale = clampf(0.42/maxf(next_bang+bang_anim,0.2),0.15,1.2)
		return
	(p.hips as Node3D).position.y = 0.92
	(p.hips as Node3D).rotation_degrees = Vector3(0,0,2*sway)
	(p.torso as Node3D).rotation_degrees = Vector3(-12-10*back,0,-3)
	(p.head as Node3D).rotation_degrees = Vector3(14,-8+6*sway,-10)
	(p.jaw as Node3D).rotation_degrees.x = -10-14*absf(sin(Time.get_ticks_msec()*0.004))
	(p.arm_r as Node3D).rotation_degrees = Vector3(45+12*back,0,-8)
	(p.fore_r as Node3D).rotation_degrees.x = 95-10*back
	(p.arm_l as Node3D).rotation_degrees = Vector3(18+6*sway,0,6)
	(p.fore_l as Node3D).rotation_degrees.x = 20
	for k in ["leg_l","leg_r","shin_l","shin_r"]: (p[k] as Node3D).rotation_degrees = Vector3.ZERO

func update_lights(delta: float, phase: String) -> void:
	if phase != "pack":
		for e in lights:
			var l: OmniLight3D = e[0]
			l.light_energy = e[1]*(0.9+0.1*sin(Time.get_ticks_msec()*0.05)) if e[2] else e[1]
		return
	var zd := 99.0
	if hp.zombie != null and hp.zombie.visible: zd = hp.zombie.position.distance_to(hp.body.position)
	# The closer it is, the more often the whole house drops out for a moment.
	next_blackout -= delta*(1.0 + 3.0*clampf(1.0-zd/6.0,0.0,1.0))
	if next_blackout <= 0.0:
		blackout = hp.rng.randf_range(0.08,0.3)
		next_blackout = hp.rng.randf_range(4.0,9.0)
	blackout -= delta
	for e in lights:
		var l: OmniLight3D = e[0]
		var f := 1.0
		if e[2]:
			var key: int = l.get_instance_id()
			var t: float = flick.get(key,0.0) - delta
			if t <= 0.0:
				t = hp.rng.randf_range(0.04,0.5)
				l.set_meta("flick_on",hp.rng.randf() > 0.35)
			flick[key] = t
			f = 1.0 if l.get_meta("flick_on",true) else 0.08
		else:
			f = 0.92 + 0.08*sin(Time.get_ticks_msec()*0.013 + float(l.get_instance_id()%7))
		if blackout > 0.0: f *= 0.05
		l.light_energy = e[1]*f
