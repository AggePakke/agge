extends RefCounted
# Still Here v0.97: the light in the camper follows the day outside.
# The sun comes in through the windshield: low and gold over the kitchen in
# the morning, high at noon, low and red over the curtains in the evening. In
# rain and fog there's no sun, only grey from the windows, and then the two
# ceiling lamps are what you live by. In the evening the lamps win: warm in
# here, cold out there. At night there are pools of light and the moon on the
# floor, and between them it's dark.

var now := {}
var near := 0.0

# phase 0 = first light, 1 = last light.
static func mood(phase: float, weather: String, winter: bool, night: bool) -> Dictionary:
	var noon := sin(phase*PI)
	var late := smoothstep(0.62,1.0,phase)
	var early := 1.0-smoothstep(0.0,0.30,phase)
	var m := {
		"yaw":lerpf(-21.0,20.0,phase),"pitch":-8.0-15.0*noon,
		"sun":1.25+0.35*early+0.35*late,"sun_c":Color("fff0d6").lerp(Color("ffcf8c"),early).lerp(Color("ff9254"),late),
		"amb":0.50+0.18*noon-0.15*late,"amb_c":Color("d2c9b4").lerp(Color("b7bac4"),early*0.8).lerp(Color("9a97b4"),late),
		"lamp":0.62-0.20*noon+0.42*late,"cap":0.50-0.12*noon+0.30*late,"lamp_c":Color("ffd099")}
	if winter:
		m.sun_c = m.sun_c.lerp(Color("e8f1ff"),0.6)
		m.amb_c = m.amb_c.lerp(Color("c2d2e6"),0.7)
	match weather:
		"heat":
			m.sun *= 1.25
			m.sun_c = m.sun_c.lerp(Color("fff2cc"),0.4)
			m.amb += 0.05
			m.lamp *= 0.8
		"wind":
			m.sun *= 0.72
			m.amb_c = m.amb_c.lerp(Color("b9c4cc"),0.4)
		"fog":
			m.sun = 0.16
			m.sun_c = Color("dfe6e8")
			m.amb = 0.52+0.06*noon-0.10*late
			m.amb_c = Color("b9cbd2").lerp(Color("8f98ab"),late)
			m.lamp += 0.12
		"drizzle":
			m.sun = 0.14
			m.sun_c = Color("b9c9d6")
			m.amb = 0.40+0.05*noon-0.10*late
			m.amb_c = Color("93a8be").lerp(Color("7c86a0"),late)
			m.lamp += 0.26
			m.cap += 0.20
		"storm":
			m.sun = 0.08
			m.sun_c = Color("9db2c8")
			m.amb = 0.24+0.04*noon-0.05*late
			m.amb_c = Color("7590b4").lerp(Color("66728f"),late)
			m.lamp += 0.30
			m.cap += 0.26
	if night:
		m.yaw = 13.0
		m.pitch = -13.0
		m.sun = {"clear":0.62,"heat":0.62,"wind":0.40,"fog":0.12}.get(weather,0.0)*(1.25 if winter else 1.0)
		m.sun_c = Color("8fb0e6")
		m.amb = 0.115 if weather in ["storm","drizzle"] else 0.135
		m.amb_c = Color("7688b0")
		m.lamp = 0.30
		m.cap = 0.20
		m.lamp_c = Color("ffb870")
	return m

func current(h) -> Dictionary:
	var s = h.survival
	if s == null or s.seasons == null: return mood(0.5,"clear",false,h.night)
	return mood(clampf(1.0-float(h.energy-1)/maxi(1,s.day_len-1),0,1),s.seasons.weather,s.seasons.winter,h.night)

func give(h, m: Dictionary) -> void:
	h.sun.rotation_degrees = Vector3(m.pitch,m.yaw,0)
	h.sun.light_energy = m.sun
	h.sun.light_color = m.sun_c
	h.lamp.light_energy = m.lamp
	h.lamp.light_color = m.lamp_c
	if h.stage != null and h.stage.cap_lamp != null: h.stage.cap_lamp.light_energy = m.cap
	h.env.environment.ambient_light_energy = m.amb
	h.env.environment.ambient_light_color = m.amb_c

# When the day turns over: at once.
func snap(h) -> void:
	now = current(h)
	give(h,now)

# In the daytime it glides: an hour spent is an hour you see.
func tick(h, delta: float) -> void:
	if h.night or h.animation_busy or not h.sun.visible: return
	var to := current(h)
	if now.is_empty(): now = to
	var k := minf(1.0,delta*1.6)
	for key in to: now[key] = lerp(now[key],to[key],k)
	give(h,now)
	# At the shelves you lean in, and your eyes get used to it.
	near = move_toward(near,1.0 if h.detail_mode == "storage" else 0.0,delta*3.0)
	if h.stage.cap_lamp != null: h.stage.cap_lamp.light_energy += 0.45*near

# What a painted thing on a shelf gets of all this.
func on_things() -> Color:
	if now.is_empty(): return Color.WHITE
	var warm: float = clampf(now.lamp*0.55+now.cap*0.25,0.0,0.8)
	var c: Color = now.amb_c*(now.amb*0.95)+now.lamp_c*warm+now.sun_c*(now.sun*0.16)
	c *= 1.0+0.22*near
	return Color(minf(c.r,1.0),minf(c.g,1.0),minf(c.b,1.0))
