extends Node
# Still Here v69 (Agge's list, ideas 2, 17, 19, 20, 21, 22): the feel of the
# place without words.
#   - The body: colour drains when you're hungry and thirsty, the edges close
#     in when you're hurt, the picture turns blue when you're cold. No numbers.
#   - Rain runs down the windshield and the rear window while it rains.
#   - Every kind of place sounds like itself: frogs and a loon by the lake,
#     water by the creek, branches in the woods, a loose door at a farm.
#   - Some nights, a car's lights sweep across the curtains far off, and the
#     engine never stops. Nothing comes of it.
#   - After a bad night there are no birds in the morning.
# Nothing in the camper moves; only light and sound do.

var h
var feel: ColorRect
var feel_mat: ShaderMaterial
var glass: Array = []
var place_loop: AudioStreamPlayer
var oneshot: AudioStreamPlayer
var next_oneshot := 20.0
var next_car := -1.0
var car_night := -1
var quiet_day := -1     # no birds on this day
var rng := RandomNumberGenerator.new()
var drain := 0.0
var edge := 0.0
var cold := 0.0
var rain_amount := 0.0

const FEEL_SHADER := """
shader_type canvas_item;
uniform sampler2D screen: hint_screen_texture, filter_nearest;
uniform float drain = 0.0;     // 0..1, colour leaves
uniform float edge = 0.0;      // 0..1, the edges close in
uniform float cold = 0.0;      // 0..1, blue and pale
void fragment() {
	vec3 c = texture(screen, SCREEN_UV).rgb;
	float g = dot(c, vec3(0.299, 0.587, 0.114));
	c = mix(c, vec3(g), drain * 0.6);
	c = mix(c, c * vec3(0.86, 0.94, 1.12) + vec3(0.0, 0.01, 0.03), cold * 0.7);
	vec2 d = SCREEN_UV - 0.5;
	float r = length(d * vec2(1.0, 0.75));
	float v = smoothstep(0.62 - edge * 0.28, 0.2 - edge * 0.05, r);
	c *= mix(1.0, v, edge);
	c = mix(c, c * vec3(1.0, 0.82, 0.82), edge * 0.25 * (1.0 - v));
	COLOR = vec4(c, 1.0);
}
"""

const RAIN_SHADER := """
shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never;
uniform float amount = 0.0;
float h1(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
void fragment() {
	vec2 uv = UV * vec2(36.0, 9.0);
	vec2 cell = floor(uv);
	float rnd = h1(cell);
	float speed = 0.25 + rnd * 0.5;
	float y = fract(UV.y * 9.0 + TIME * speed + rnd * 7.0);
	float x = fract(uv.x) - 0.5;
	float drop = smoothstep(0.08, 0.0, abs(x)) * smoothstep(0.0, 0.15, y) * smoothstep(0.55, 0.15, y);
	float trail = smoothstep(0.04, 0.0, abs(x)) * step(0.55, y) * (1.0 - y) * 0.6;
	float still = step(0.93, h1(floor(UV * vec2(80.0, 40.0)))) * 0.5;
	float a = (drop + trail) * step(0.45, rnd) + still * 0.4;
	ALBEDO = vec3(0.75, 0.82, 0.9);
	ALPHA = clamp(a, 0.0, 1.0) * 0.35 * amount;
}
"""

func setup(host) -> void:
	h = host
	rng.randomize()
	h.add_child(self)
	# The body: one rect over the 3D picture, under every word and icon.
	feel = ColorRect.new()
	feel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	feel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	feel_mat = ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = FEEL_SHADER
	feel_mat.shader = sh
	feel.material = feel_mat
	h.add_child(feel)
	var view: Node = null
	for c in h.get_children():
		if c is SubViewportContainer:
			view = c
			break
	if view != null: h.move_child(feel,view.get_index()+1)
	# Rain on the glass: the windshield and the rear window.
	var rs := Shader.new()
	rs.code = RAIN_SHADER
	for spec in [[Vector3(0,1.92,5.40),Vector2(3.7,1.15),0.0],[Vector3(0,1.75,-3.9),Vector2(1.6,0.9),180.0]]:
		var q := MeshInstance3D.new()
		var m := QuadMesh.new()
		m.size = spec[1]
		q.mesh = m
		var mat := ShaderMaterial.new()
		mat.shader = rs
		q.material_override = mat
		q.position = spec[0]
		q.rotation_degrees.y = spec[2]
		q.visible = false
		h.world.add_child(q)
		glass.append(q)
	place_loop = AudioStreamPlayer.new()
	place_loop.volume_db = -80.0
	add_child(place_loop)
	oneshot = AudioStreamPlayer.new()
	add_child(oneshot)

# Called each morning from survival.overnight().
func morning(lines: Array) -> void:
	var s = h.survival
	if s == null or s.night_history.is_empty(): return
	var last = s.night_history[-1]
	if last in s.HOSTILE_EVENTS or str(last).begins_with("m_"):
		quiet_day = h.day
		lines.append("No birds this morning.")

func birds_ok() -> bool:
	return quiet_day != h.day

func _process(delta: float) -> void:
	var s = h.survival
	if s == null: return
	var away: bool = h.intro_active
	# The body.
	var need: float = clampf((70.0 - minf(float(s.satiety),float(s.hydration)))/70.0,0.0,1.0)
	var hurt: float = clampf((55.0 - float(h.health))/50.0,0.0,1.0)
	var chill: float = clampf((45.0 - float(s.warmth))/40.0,0.0,1.0)
	var calm: bool = h.pause_menu != null and not h.pause_menu.flashes
	drain = move_toward(drain,need,delta*0.3)
	edge = move_toward(edge,hurt*(0.6 if calm else 1.0),delta*0.3)
	cold = move_toward(cold,chill,delta*0.3)
	feel_mat.set_shader_parameter("drain",drain)
	feel_mat.set_shader_parameter("edge",edge)
	feel_mat.set_shader_parameter("cold",cold)
	feel.visible = not away
	# Rain on the glass.
	var wet: bool = (h.nightfx != null and h.nightfx.raining) or (not h.night and s.seasons != null and s.seasons.weather == "drizzle")
	rain_amount = move_toward(rain_amount,1.0 if wet else 0.0,delta*0.5)
	for q in glass:
		var mat: ShaderMaterial = q.material_override
		mat.set_shader_parameter("amount",rain_amount)
		q.visible = rain_amount > 0.01 and not away
	if away or h.sound == null:
		place_loop.volume_db = -80.0
		return
	place_sounds(delta)
	car_lights(delta)

# ---------- the place you're camped at ----------

func place_kind() -> String:
	var s = h.survival
	if s.place == null or h.v4 == null or h.v4.driving: return ""
	return str(s.place.kind)

func place_sounds(delta: float) -> void:
	var kind := place_kind()
	var loop := ""
	match kind:
		"lake": loop = "frogs" if (h.night or h.energy <= 2) else ""
		"mountains": loop = "creek"
	if loop != "":
		var stream: AudioStream = h.sound.get_sound(loop)
		if place_loop.stream != stream:
			place_loop.stream = stream
			place_loop.play()
		place_loop.volume_db = move_toward(place_loop.volume_db,-28.0 if loop == "creek" else -30.0,delta*10.0)
	else:
		place_loop.volume_db = move_toward(place_loop.volume_db,-80.0,delta*20.0)
	next_oneshot -= delta
	if next_oneshot > 0.0 or h.event_active: return
	next_oneshot = rng.randf_range(25.0,60.0)
	var pick := ""
	match kind:
		"lake": pick = "loon" if rng.randf() < 0.5 else ""
		"woods", "grove": pick = "branch"
		"farm", "house": pick = "loose_door"
	if h.night and pick == "" and rng.randf() < 0.4: pick = "owl"
	if pick == "": return
	oneshot.stream = h.sound.get_sound(pick)
	oneshot.volume_db = rng.randf_range(-30.0,-24.0)
	oneshot.pitch_scale = rng.randf_range(0.9,1.1)
	oneshot.play()

# ---------- a car, far off ----------

func car_lights(delta: float) -> void:
	if not h.night or h.event_active:
		return
	if car_night != h.day:
		car_night = h.day
		next_car = rng.randf_range(20.0,70.0) if rng.randf() < 0.3 else -1.0
	if next_car < 0.0: return
	next_car -= delta
	if next_car > 0.0: return
	next_car = -1.0
	var l := SpotLight3D.new()
	l.light_color = Color("f1e3b8")
	l.light_energy = 0.0
	l.spot_range = 9.0
	l.spot_angle = 18.0
	l.shadow_enabled = false
	h.world.add_child(l)
	l.position = Vector3(-4.5,1.4,-3.0)
	l.look_at(Vector3(0,1.4,0.5),Vector3.UP)
	var t := create_tween()
	t.set_parallel(true)
	t.tween_property(l,"light_energy",1.4,1.5)
	t.tween_property(l,"position",Vector3(-4.5,1.4,4.0),5.0).set_trans(Tween.TRANS_SINE)
	t.chain().tween_property(l,"light_energy",0.0,1.0)
	t.chain().tween_callback(l.queue_free)
	oneshot.stream = h.sound.get_sound("car_far")
	oneshot.volume_db = -22.0
	oneshot.pitch_scale = 1.0
	oneshot.play()
