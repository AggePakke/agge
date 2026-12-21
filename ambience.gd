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
uniform float breath = 0.0;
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
	if (breath>0.0) {
		float age=fract(TIME*0.23);
		vec2 at=floor(SCREEN_UV*vec2(320.0,180.0))/vec2(320.0,180.0);
		vec2 pos=at-vec2(0.52+age*0.08,1.02-age*0.34);
		float noise=fract(sin(dot(floor(pos*80.0),vec2(12.99,78.2)))*256.9);
		float a=1.0-smoothstep(0.02,0.05+age*0.13,length(pos)+0.04*noise);
		c=mix(c,vec3(0.75,0.82,0.83),a*breath*sin(age*3.14159)*0.19);
	}
	COLOR = vec4(c, 1.0);
}
"""

const RAIN_SHADER := """
shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never;
uniform float amount = 0.0;
uniform float frost = 0.0;
uniform float drive = 0.0;     // v74: 0 parked, 1 on the road: the wind pushes the drops
uniform float wiping = 0.0;    // v74: 1 while the wipers run
uniform float wipe = 0.0;      // v74: where in the sweep the blades are, 0..1
uniform vec2 glass_size = vec2(3.7, 1.15);
uniform vec2 glass_mid = vec2(0.0, 1.92);
float h1(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
// How long since a blade last passed this point, in sweeps (0 = just now).
float since(vec2 at, vec2 pivot, float side) {
	vec2 v = at - pivot;
	float r = length(v);
	if (r < 0.15 || r > 1.42) return 9.0;
	float phi = degrees(atan(v.y, -side * v.x)) / 170.0;
	if (phi < 0.0 || phi > 0.5) return 9.0;
	float w1 = phi;
	float w2 = 1.0 - phi;
	if (wipe >= w2) return wipe - w2;
	if (wipe >= w1) return wipe - w1;
	return wipe + 1.0 - w2;
}
void fragment() {
	vec2 slant = vec2(UV.x + (1.0 - UV.y) * drive * 0.35, UV.y);
	vec2 uv = slant * vec2(36.0, 9.0);
	vec2 cell = floor(uv);
	float rnd = h1(cell);
	float speed = (0.25 + rnd * 0.5) * mix(1.0, -1.8, drive);
	float y = fract(UV.y * 9.0 + TIME * speed + rnd * 7.0);
	float x = fract(uv.x) - 0.5;
	float drop = smoothstep(0.08, 0.0, abs(x)) * smoothstep(0.0, 0.15, y) * smoothstep(0.55, 0.15, y);
	float trail = smoothstep(0.04, 0.0, abs(x)) * step(0.55, y) * (1.0 - y) * 0.6;
	float still = step(0.93, h1(floor(UV * vec2(80.0, 40.0)))) * 0.5;
	float a = (drop + trail) * step(0.45, rnd) + still * 0.4;
	ALBEDO = vec3(0.75, 0.82, 0.9);
	vec2 grid = floor(UV * vec2(300.0,96.0));
	float rim = min(min(UV.x,1.0-UV.x)*2.6,1.0-UV.y);
	float shard = h1(floor(grid/4.0))*0.065+h1(grid)*0.036;
	float ice = (1.0-smoothstep(0.005,0.09,rim-shard))*(0.14+0.22*h1(grid))*frost;
	float dry = 1.0;
	if (wiping > 0.5) {
		vec2 at = glass_mid + vec2((UV.x - 0.5) * glass_size.x, (0.5 - UV.y) * glass_size.y);
		float last = min(since(at, vec2(1.59, 1.306), 1.0), since(at, vec2(-1.59, 1.306), -1.0));
		dry = clamp(last * 2.2, 0.0, 1.0);
		dry = max(dry, step(8.0, last));
	}
	ALPHA = max(ice,clamp(a,0.0,1.0)*0.35*amount*dry);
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
	for spec in [[Vector3(0,1.92,5.40),Vector2(3.7,1.15),0.0],[Vector3(0,1.93,-4.39),Vector2(1.3,0.72),180.0]]:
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
	outside_bus()
	place_loop.bus = OUTSIDE
	oneshot.bus = OUTSIDE

# Called each morning from survival.overnight().
func morning(lines: Array) -> void:
	var s = h.survival
	if s == null or s.night_history.is_empty(): return
	var last = s.night_history[-1]
	condensation()
	if last in s.HOSTILE_EVENTS or str(last).begins_with("m_"):
		quiet_day = h.day
		lines.append("No birds this morning.")

# v69 (Agge's idea 18): on cold mornings the rear window is fogged, and
# there's one handprint in it, from the outside. It's gone by midday.
var mist_day := -1
var mist: MeshInstance3D
var mist_hand: Sprite3D
func condensation() -> void:
	var s = h.survival
	if not (s.seasons.winter or s.warmth < 35) or rng.randf() > 0.35: return
	mist_day = h.day
	if mist == null:
		mist = MeshInstance3D.new()
		var m := QuadMesh.new()
		m.size = Vector2(1.28,0.7)
		mist.mesh = m
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.albedo_color = Color(0.86,0.9,0.92,0.42)
		mist.material_override = mat
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		mist.position = Vector3(0,1.93,-4.37)
		h.world.add_child(mist)
		mist_hand = Sprite3D.new()
		if ResourceLoader.exists("res://art/handprints_glass.png"):
			mist_hand.texture = load("res://art/handprints_glass.png")
			mist_hand.pixel_size = 0.3/mist_hand.texture.get_width()
		mist_hand.region_enabled = mist_hand.texture != null
		if mist_hand.texture != null:
			var sz: Vector2 = mist_hand.texture.get_size()
			mist_hand.region_rect = Rect2(0,0,sz.x*0.5,sz.y)
		mist_hand.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		mist_hand.shaded = false
		mist_hand.modulate = Color(0.55,0.6,0.62,0.7)
		mist_hand.position = Vector3(0.25,1.98,-4.36)
		mist_hand.rotation_degrees = Vector3(0,180,-8)
		h.world.add_child(mist_hand)

func mist_amount() -> float:
	if mist_day != h.day or h.night: return 0.0
	var s = h.survival
	var used: int = maxi(0,s.day_len - h.energy)
	return clampf(1.0 - float(used)/3.0,0.0,1.0)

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
	var steam: bool = s.seasons.winter and h.detail_mode in ["","camp"] and not h.event_active and not h.animation_busy
	feel_mat.set_shader_parameter("breath",clampf((34.0-s.warmth)/17.0,0,1) if steam else 0.0)
	feel.visible = not away
	# Rain on the glass.
	var wet: bool = (h.nightfx != null and h.nightfx.raining) or (not h.night and s.seasons != null and s.seasons.weather in ["drizzle","storm"])
	wet = wet and not s.seasons.winter
	rain_amount = move_toward(rain_amount,1.0 if wet else 0.0,delta*0.5)
	wipers(delta,wet)
	for q in glass:
		var mat: ShaderMaterial = q.material_override
		mat.set_shader_parameter("amount",rain_amount)
		var thaw: bool = s.seasons.winter and s.stove_day==h.day
		if thaw: mat.set_shader_parameter("amount",0.38)
		var frozen: bool = s.seasons.winter or (h.stage.frost.step==2 and h.energy>=s.day_len-1)
		mat.set_shader_parameter("frost",(0.28 if thaw or s.warmth>=58 or not s.seasons.winter else (0.62 if h.night else 1.0)) if frozen else 0.0)
		q.visible = (rain_amount>0.01 or frozen) and not away and h.detail_mode in ["","rear"]
	if mist != null:
		var a: float = mist_amount()
		mist.visible = a > 0.01 and not away
		mist_hand.visible = mist.visible
		(mist.material_override as StandardMaterial3D).albedo_color.a = 0.42*a
		mist_hand.modulate.a = 0.7*a
	if away or h.sound == null:
		place_loop.volume_db = -80.0
		return
	place_sounds(delta)
	muffle(delta)
	car_lights(delta)

# ---------- the place you're camped at ----------

func place_kind() -> String:
	var s = h.survival
	if s.place == null or h.v4 == null or h.v4.driving: return ""
	return str(s.place.kind)

func place_sounds(delta: float) -> void:
	var kind := place_kind()
	var loop := ""
	var loud := -30.0
	match kind:
		"lake":
			loop = "frogs" if (h.night or h.energy <= 2) else "creek"
			loud = -30.0 if loop == "frogs" else -38.0   # v74: water lapping at the shore
		"mountains":
			loop = "creek"
			loud = -28.0
		"woods", "grove":
			loop = "wind"     # v74: the trees, above the wind against the walls
			loud = -31.0
	if h.survival.seasons.winter: loop = "wind" if kind in ["woods","grove","mountains"] else ""
	if loop != "":
		var stream: AudioStream = h.sound.get_sound(loop)
		if place_loop.stream != stream:
			place_loop.stream = stream
			place_loop.play()
		place_loop.volume_db = move_toward(place_loop.volume_db,loud,delta*10.0)
	else:
		place_loop.volume_db = move_toward(place_loop.volume_db,-80.0,delta*20.0)
	next_oneshot -= delta
	if next_oneshot > 0.0 or h.event_active: return
	next_oneshot = rng.randf_range(25.0,60.0)
	var pick := ""
	# v74: each kind of place has its own small noises.
	match kind:
		"lake": pick = ["loon","loon","splash",""][rng.randi() % 4]
		"woods", "grove": pick = ["branch","branch","creak"][rng.randi() % 3]
		"mountains": pick = ["whistle","branch",""][rng.randi() % 3]
		"farm", "house": pick = ["loose_door","shutter","creak"][rng.randi() % 3]
	if h.night and pick == "" and rng.randf() < 0.4: pick = "owl"
	if h.survival.seasons.winter and kind in ["lake","mountains"]: pick = "lake_ice" if h.outdoor.active else ""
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

# ---------- v74: the wipers ----------
# They run while you drive in the rain. Each blade sweeps up and back over
# the glass, and the drops build up again behind it.
const WIPE_CYCLE := 1.35
const WIPE_MAX := 85.0
var wipe_t := 0.0
var wiper_pivots: Array = []
var wipe_on := false

func wipers(delta: float, wet: bool) -> void:
	if wiper_pivots.is_empty():
		for n in ["WiperLeft","WiperRight"]:
			var p: Node = h.world.find_child(n,false,false)
			if p != null: wiper_pivots.append(p)
	var driving: bool = h.v4 != null and h.v4.driving
	var run: bool = driving and rain_amount > 0.2
	var drive_amt: float = 1.0 if driving else 0.0
	var turned_on := run and not wipe_on
	wipe_on = run
	if run:
		var before := wipe_t
		wipe_t = fmod(wipe_t + delta/WIPE_CYCLE,1.0)
		if wipe_t < before or turned_on:
			if h.sound != null: h.sound.play_fx("squeak",-24.0,0.8)
	elif wipe_t > 0.0:
		# Finish the sweep and park.
		wipe_t = wipe_t + delta/WIPE_CYCLE
		if wipe_t >= 1.0: wipe_t = 0.0
	var a: float = WIPE_MAX * (1.0 - absf(2.0*wipe_t - 1.0))
	for p in wiper_pivots:
		var side: float = 1.0 if p.position.x > 0.0 else -1.0
		p.rotation_degrees.z = -side*a
	if glass.is_empty(): return
	var mat: ShaderMaterial = glass[0].material_override
	if true:
		mat.set_shader_parameter("drive",drive_amt)
		mat.set_shader_parameter("wiping",1.0 if (run or wipe_t > 0.0) else 0.0)
		mat.set_shader_parameter("wipe",wipe_t)

# ---------- v74: the walls between you and outside ----------
# Everything that happens outside goes through one bus. With the door shut the
# camper's walls take the top off it; open the door and the world is close.
const OUTSIDE := "Outside"
var cutoff := 900.0
var lowpass: AudioEffectLowPassFilter

func outside_bus() -> void:
	var i := AudioServer.get_bus_index(OUTSIDE)
	if i < 0:
		AudioServer.add_bus()
		i = AudioServer.bus_count - 1
		AudioServer.set_bus_name(i,OUTSIDE)
		AudioServer.set_bus_send(i,"Master")
		lowpass = AudioEffectLowPassFilter.new()
		lowpass.cutoff_hz = cutoff
		lowpass.resonance = 0.4
		AudioServer.add_bus_effect(i,lowpass)
	else:
		lowpass = AudioServer.get_bus_effect(i,0)
	if h.sound != null:
		for n in ["wind","life","rain_loop"]:
			var p = h.sound.get(n)
			if p is AudioStreamPlayer: p.bus = OUTSIDE

func muffle_target() -> float:
	if h.outdoor != null and h.outdoor.active: return 16000.0
	match h.detail_mode:
		"door": return 16000.0
		"rear": return 2600.0
		"peephole": return 1800.0
	if h.v4 != null and h.v4.driving: return 1300.0
	return 850.0

func muffle(delta: float) -> void:
	if lowpass == null: return
	var target := muffle_target()
	# Opening up is quick; closing the door shuts it off fast too, but not at once.
	cutoff = lerpf(cutoff,target,clampf(delta*4.0,0.0,1.0))
	lowpass.cutoff_hz = cutoff
