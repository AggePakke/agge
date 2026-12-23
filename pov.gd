extends Node
# v75 (Agge 2026-12-21): the camera is your head. At events it shakes, flinches,
# glances toward a sound and holds its breath, so a night feels like sitting in
# the camper and not like watching it. No hands, no body: only the view moves.
#
# Everything here is additive and small. Shake uses the camera's h/v offset,
# which no other code touches, so it works during peeks, detail views and the
# drive. Glances and flinches add to the head's own yaw and pitch in
# main.update_head, and fade back to nothing by themselves.

var h
var cam: Camera3D
var trauma := 0.0       # 0..1; shake is trauma squared
var shake_scale := 1.0  # how far a full shake moves the view
var hold := 0.0         # seconds of a steady low rumble (storm, horde)
var hold_level := 0.0
var yaw := 0.0          # added to the head
var pitch := 0.0
var roll := 0.0
var breath := 0.0       # 0..1: a slow held-breath sway
var t := 0.0
var noise := FastNoiseLite.new()
var tw: Tween
var active := false
var enabled: bool:
	get: return h == null or h.get("pause_menu") == null or h.pause_menu.shake

func setup(host) -> void:
	h = host
	cam = h.camera
	noise.seed = 7
	noise.frequency = 2.2
	h.add_child(self)

# A hit, a slam, a gust. strength 0..1 adds to what is already shaking.
func shake(strength: float, scale := 0.06) -> void:
	if not enabled: return
	trauma = clampf(trauma + strength,0.0,1.0)
	shake_scale = maxf(shake_scale if trauma > 0.05 else 0.0,scale)

# A steady tremble for a while: the storm leaning on the camper, the horde
# going past outside.
func rumble(level: float, seconds: float) -> void:
	if not enabled: return
	hold = maxf(hold,seconds)
	hold_level = maxf(hold_level,level)

# The head jerks back from something at the glass.
func flinch() -> void:
	if not enabled: return
	shake(0.55,0.05)
	if playing: return   # in a cutscene the scene moves the head itself
	kill()
	tw = h.create_tween()
	tw.tween_property(self,"pitch",6.0,0.08).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(self,"roll",-2.5,0.08)
	tw.tween_property(self,"pitch",0.0,0.9).set_trans(Tween.TRANS_SINE)
	tw.parallel().tween_property(self,"roll",0.0,0.9)

# Look toward a sound: degrees, right is negative like the head's own yaw.
# The head goes slowly, holds, and drifts back.
func glance(deg: float, hold_s := 1.6) -> void:
	if not enabled: return
	kill()
	tw = h.create_tween().set_trans(Tween.TRANS_SINE)
	tw.tween_property(self,"yaw",deg,0.7).set_ease(Tween.EASE_IN_OUT)
	tw.parallel().tween_property(self,"pitch",-1.5,0.7)
	tw.tween_interval(hold_s)
	tw.tween_property(self,"yaw",0.0,1.4).set_ease(Tween.EASE_IN_OUT)
	tw.parallel().tween_property(self,"pitch",0.0,1.4)

# Hold your breath: a slow, shallow sway that stops when you breathe out.
func hold_breath(seconds: float) -> void:
	if not enabled: return
	var b: Tween = h.create_tween()
	b.tween_property(self,"breath",1.0,0.8)
	b.tween_interval(maxf(0.0,seconds-1.6))
	b.tween_property(self,"breath",0.0,0.8)

func kill() -> void:
	if tw != null and tw.is_valid(): tw.kill()

func calm() -> void:
	kill()
	trauma = 0.0
	hold = 0.0
	yaw = 0.0
	pitch = 0.0
	roll = 0.0
	breath = 0.0
	if cam != null:
		cam.h_offset = 0.0
		cam.v_offset = 0.0

func _process(delta: float) -> void:
	if cam == null: cam = h.camera
	if cam == null: return
	t += delta
	feel(delta)
	trauma = maxf(0.0,trauma - delta*1.1)
	var level := trauma*trauma
	if hold > 0.0:
		hold -= delta
		level = maxf(level,hold_level*(0.6 + 0.4*absf(noise.get_noise_2d(t*0.4,50.0))))
		if hold <= 0.0: hold_level = 0.0
	var sway := maxf(breath,0.8*fever_level)*0.006*sin(t*1.3)
	if level <= 0.0005 and absf(sway) < 0.00005:
		# Leave the lens alone when idle (item_anims.rattle uses it too).
		if active:
			active = false
			cam.h_offset = 0.0
			cam.v_offset = 0.0
		return
	active = true
	cam.h_offset = level*shake_scale*noise.get_noise_2d(t*9.0,0.0)
	cam.v_offset = level*shake_scale*noise.get_noise_2d(0.0,t*9.0) + sway

# ---------- v76 (Agge 2026-12-21): reactions as mini cutscenes ----------
# While one plays, the head is not yours: the HUD steps back, the view keys
# and the mouse do nothing, and the camera goes where your attention would
# go, at the speed it would go there. Then it gives the head back.
# Each kind of night has its own little choreography, with variants, and it
# always ends looking at the place where the night shows itself.

signal finished
var playing := false
var home: Transform3D
var home_fov := 68.0
var was_busy := false
var tunnel_rect: ColorRect
var flash_rect: ColorRect
var seat := Vector3(0.1,1.72,2.72)
var rng := RandomNumberGenerator.new()

const TUNNEL_SHADER := """shader_type canvas_item;
uniform sampler2D screen_texture : hint_screen_texture, filter_linear;
uniform float amount = 0.0;
void fragment() {
	vec2 d = SCREEN_UV - 0.5;
	float r = length(d * vec2(1.7, 1.0));
	float e = smoothstep(0.18, 0.78, r) * amount;
	vec2 px = SCREEN_PIXEL_SIZE * (1.0 + 7.0 * e);
	vec3 c = texture(screen_texture, SCREEN_UV).rgb * 0.2;
	c += texture(screen_texture, SCREEN_UV + vec2(px.x, 0.0)).rgb * 0.1;
	c += texture(screen_texture, SCREEN_UV - vec2(px.x, 0.0)).rgb * 0.1;
	c += texture(screen_texture, SCREEN_UV + vec2(0.0, px.y)).rgb * 0.1;
	c += texture(screen_texture, SCREEN_UV - vec2(0.0, px.y)).rgb * 0.1;
	c += texture(screen_texture, SCREEN_UV + px).rgb * 0.1;
	c += texture(screen_texture, SCREEN_UV - px).rgb * 0.1;
	c += texture(screen_texture, SCREEN_UV + vec2(px.x, -px.y)).rgb * 0.1;
	c += texture(screen_texture, SCREEN_UV + vec2(-px.x, px.y)).rgb * 0.1;
	c *= 1.0 - e * 0.8;
	COLOR = vec4(c, 1.0);
}"""

func overlays() -> void:
	if tunnel_rect != null and is_instance_valid(tunnel_rect): return
	tunnel_rect = ColorRect.new()
	var sh := Shader.new()
	sh.code = TUNNEL_SHADER
	var m := ShaderMaterial.new()
	m.shader = sh
	tunnel_rect.material = m
	tunnel_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	tunnel_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tunnel_rect.visible = false
	h.add_child(tunnel_rect)
	h.move_child(tunnel_rect,3)
	flash_rect = ColorRect.new()
	flash_rect.color = Color(0,0,0,0)
	flash_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	flash_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(flash_rect)
	h.move_child(flash_rect,4)

func tunnel(amount: float, time := 0.8) -> void:
	overlays()
	var m: ShaderMaterial = tunnel_rect.material
	tunnel_rect.visible = true
	var tt: Tween = h.create_tween()
	tt.tween_method(func(v): m.set_shader_parameter("amount",v),float(m.get_shader_parameter("amount") if m.get_shader_parameter("amount") != null else 0.0),amount,time).set_trans(Tween.TRANS_SINE)
	if amount <= 0.0: tt.tween_callback(func(): tunnel_rect.visible = false)

func blink(times := 1) -> void:
	overlays()
	var tt: Tween = h.create_tween()
	for i in times:
		tt.tween_property(flash_rect,"color",Color(0,0,0,1),0.07)
		tt.tween_interval(0.06)
		tt.tween_property(flash_rect,"color",Color(0,0,0,0),0.12)
		tt.tween_interval(0.08)

func lightning() -> void:
	overlays()
	var calm: bool = h.pause_menu != null and not h.pause_menu.flashes
	var tt: Tween = h.create_tween()
	tt.tween_property(flash_rect,"color",Color(0.9,0.94,1,0.25 if calm else 0.7),0.04)
	tt.tween_property(flash_rect,"color",Color(0.9,0.94,1,0.0),0.18)
	tt.tween_interval(0.09)
	tt.tween_property(flash_rect,"color",Color(0.9,0.94,1,0.18 if calm else 0.5),0.03)
	tt.tween_property(flash_rect,"color",Color(0.9,0.94,1,0.0),0.4)
	if h.sound != null: h.nightfx.later(0.5,func(): h.sound.play_fx("thunder",-3.0,rng.randf_range(0.7,0.9)))
	shake(0.25,0.03)

func wait(s: float) -> void:
	await h.get_tree().create_timer(s).timeout

# Turn the head (and lean the body a little) to look at a point.
func look(target: Vector3, time: float, fov := -1.0, at = null, trans := Tween.TRANS_SINE) -> void:
	if not playing: return
	var pos: Vector3 = at if at != null else seat
	var tf := Transform3D(Basis(),pos).looking_at(target,Vector3.UP)
	var tt: Tween = h.create_tween().set_parallel().set_trans(trans).set_ease(Tween.EASE_IN_OUT)
	tt.tween_property(cam,"transform",tf,time)
	if fov > 0.0: tt.tween_property(cam,"fov",fov,time)
	await tt.finished

# Fast: something made you look.
func snap(target: Vector3, fov := -1.0, at = null) -> void:
	shake(0.3,0.03)
	await look(target,0.16,fov,at,Tween.TRANS_QUAD)

func begin() -> bool:
	if playing or cam == null or not enabled_scenes(): return false
	playing = true
	rng.randomize()
	home = cam.transform
	home_fov = cam.fov
	seat = cam.position
	was_busy = h.animation_busy
	h.animation_busy = true
	if h.stage != null: h.stage.cinematic = true
	if h.get("peeking"): h.peeking = false
	return true

func end(fast := false) -> void:
	if not playing: return
	tunnel(0.0,0.6)
	var tt: Tween = h.create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tt.tween_property(cam,"transform",home,0.25 if fast else 0.7)
	tt.tween_property(cam,"fov",home_fov,0.25 if fast else 0.7)
	await tt.finished
	roll = 0.0
	# v0.99: whoever held the camera before may have let go while this played.
	# Putting "busy" back then locked the whole game for good.
	h.animation_busy = was_busy and h.animation_busy
	if h.stage != null: h.stage.cinematic = false
	playing = false
	finished.emit()

# Cutscenes can be turned off with "Camera shake" for people who get sick.
func enabled_scenes() -> bool:
	return enabled

# Camper landmarks (camper space; the cabin never moves).
const DOOR := Vector3(1.9,1.3,1.15)
const DOOR_LOW := Vector3(1.85,0.55,1.1)
const CURTAIN_FRONT := Vector3(-1.9,1.5,0.9)
const CURTAIN_BACK := Vector3(-1.85,1.5,-2.6)
const WALL_LOW_L := Vector3(-1.8,0.5,0.4)
const WALL_LOW_BACK := Vector3(-1.5,0.45,-3.0)
const REAR := Vector3(0.0,1.92,-4.43)
const HATCH := Vector3(0.11,2.62,-0.5)
const ROOF_BACK := Vector3(0.0,2.5,-3.2)
const FLOOR := Vector3(0.0,0.02,0.6)
const FLOOR_BACK := Vector3(-0.3,0.02,-2.2)
const WINDSHIELD := Vector3(0.0,1.75,5.4)

const SCENE := {
	"vandrere":"steps","tyv":"steps","raab":"steps","banken":"knock","r_door":"knock","r_final":"knock","f_rustle":"steps","f_stranger":"knock",
	"ulv":"animal","dyr":"animal","vildsvin":"animal","m_wolf":"animal","hund":"animal","f_crate":"steps","f_farm":"steps",
	"tag":"roof","m_bear":"roof","regn":"rain","laek":"rain","storm":"storm","hagl":"storm","gale":"storm",
	"under":"under","rotter":"under","hare":"under",
	"vindue":"face","m_woman":"face","m_woman2":"face","m_pointer":"face","m_child":"face",
	"lys":"lights","bil":"lights","skud":"shots","m_horde":"horde",
	"hjort":"watch","m_deer":"watch","m_stag1":"watch","m_stag2":"watch","m_stag3":"watch","ugle":"watch","f_roadkill":"watch",
	"stjerner":"calm","fred":"calm","stille":"calm","taage":"calm",
}

func has_scene(event: String) -> bool:
	return SCENE.has(event)

# The night's scene. lead = seconds of listening before the thing shows
# itself (the sound cue); show = how long it shows itself.
func night_scene(event: String, lead: float, show: float) -> void:
	if not SCENE.has(event) or not begin(): return
	var kind: String = SCENE[event]
	var end_at: Vector3 = REAR
	var focus_name: String = h.nightfx.EVENT_FOCUS.get(event,"") if h.nightfx != null else ""
	match focus_name:
		"curtains": end_at = CURTAIN_FRONT
		"door": end_at = DOOR
		"hatch": end_at = HATCH
		"floor": end_at = FLOOR
	var flip: bool = rng.randf() < 0.5
	match kind:
		"steps":
			# Footsteps go round the camper; the head follows them through the walls.
			hold_breath(lead+show)
			tunnel(0.35,1.2)
			var path: Array = [CURTAIN_FRONT,CURTAIN_BACK,REAR,DOOR] if not flip else [DOOR,REAR,CURTAIN_BACK,CURTAIN_FRONT]
			await look(path[0],0.9,60.0)
			await wait(maxf(0.2,lead*0.25))
			await look(path[1],maxf(0.8,lead*0.35),58.0)
			await look(path[2],0.9,54.0)
			tunnel(0.6,0.8)
			await look(path[3],1.0,50.0,seat+Vector3(0.12 if path[3].x > 0 else -0.12,-0.05,-0.1))
			await wait(0.4)
			await look(end_at,0.7,52.0)
			await wait(show)
		"knock":
			hold_breath(lead+show)
			await look(DOOR,0.6,62.0)
			tunnel(0.45,1.0)
			await wait(lead*0.4)
			# Lean in toward the door, very slowly.
			await look(DOOR,maxf(1.0,lead*0.6),46.0,seat+Vector3(0.22,-0.04,-0.25))
			shake(0.2,0.02)
			await wait(show)
		"animal":
			# Low along the wall: whatever it is, it's down at your knees.
			hold_breath(lead+show)
			var a: Vector3 = WALL_LOW_L if not flip else DOOR_LOW
			var b: Vector3 = WALL_LOW_BACK if not flip else WALL_LOW_L
			await look(a,0.8,60.0,seat+Vector3(0,-0.08,0))
			tunnel(0.4,1.0)
			await look(b,maxf(1.0,lead*0.6),56.0,seat+Vector3(0,-0.12,0))
			await wait(0.3)
			await snap(end_at if end_at != REAR else DOOR_LOW,52.0)
			flinch()
			await wait(show)
		"roof":
			hold_breath(lead+show)
			await look(HATCH,maxf(1.4,lead*0.6),64.0,seat+Vector3(0,-0.1,0.05))
			tunnel(0.4,1.0)
			await look(ROOF_BACK if not flip else HATCH+Vector3(0.6,0,0.8),maxf(1.2,lead*0.5),60.0,seat+Vector3(0,-0.12,0.05))
			shake(0.25,0.03)
			await look(end_at,0.8,60.0)
			await wait(show)
		"rain":
			await look(HATCH,1.6,66.0)
			await wait(lead*0.5)
			await look(end_at,1.0,62.0)
			await wait(show*0.8)
		"storm":
			# The camper leans on its springs in the gusts; lightning shows the cabin.
			rumble(0.22,lead+show+1.0)
			for i in int((lead+show)/1.7)+1:
				h.nightfx.later(0.4+i*1.7,func(): if playing: shake(0.35,0.05))
			await look(HATCH,1.2,64.0)
			lightning()
			await wait(lead*0.6)
			await look(REAR,1.1,58.0)
			lightning()
			await wait(show*0.8)
		"under":
			hold_breath(lead+show)
			await look(FLOOR,maxf(1.2,lead*0.5),62.0,seat+Vector3(0,0.02,0.05))
			tunnel(0.5,1.0)
			await look(FLOOR_BACK,maxf(1.0,lead*0.5),58.0)
			await snap(FLOOR+Vector3(0.5,0,0.4),56.0)
			await wait(show)
		"face":
			# You look out; something is already there. Blink, flinch, duck.
			await look(end_at,maxf(1.2,lead*0.7),44.0)
			await wait(lead*0.3)
			blink()
			flinch()
			await snap(end_at,40.0,seat+Vector3(0,0.02,0.15))
			await wait(0.5)
			tunnel(0.55,0.5)
			await look(end_at+Vector3(0,0.35,0),0.9,52.0,seat+Vector3(0,-0.42,0.1))
			await wait(show*0.7)
		"lights":
			await look(REAR,1.2,48.0)
			tunnel(0.3,1.0)
			await wait(lead*0.5)
			# Focus pull: the lens leans in on the light.
			await look(REAR,maxf(1.0,lead*0.5),30.0,seat+Vector3(0,0,-0.2))
			await wait(show*0.8)
		"shots":
			await snap(CURTAIN_FRONT,58.0)
			blink()
			# Get down.
			await look(CURTAIN_FRONT+Vector3(0,0.4,0),0.35,62.0,seat+Vector3(0,-0.48,0.1),Tween.TRANS_QUAD)
			tunnel(0.6,0.6)
			hold_breath(lead+show)
			await wait(lead)
			await look(end_at,1.6,54.0,seat+Vector3(0,-0.2,0.05))
			await wait(show*0.6)
		"horde":
			# Down, below the window line, while they go past.
			rumble(0.32,lead+show+1.0)
			await look(REAR+Vector3(0,0.5,0),0.45,60.0,seat+Vector3(0,-0.45,0.1),Tween.TRANS_QUAD)
			tunnel(0.7,0.8)
			hold_breath(lead+show)
			await wait(lead)
			await look(end_at,2.0,52.0,seat+Vector3(0,-0.22,0.05))
			await wait(show)
		"watch":
			await look(end_at,maxf(1.4,lead*0.6),50.0)
			await wait(lead*0.4)
			await look(end_at,maxf(1.0,show*0.5),36.0,seat+Vector3(0,0,-0.15))
			await wait(show*0.5)
		"calm":
			await look(HATCH if flip else WINDSHIELD,2.0,64.0)
			await wait(1.0)
	await end()

# A knock or a slam while you are awake in the day (the man at the door,
# a scare at the glass): short and sharp.
func startle(target: Vector3) -> void:
	if not begin(): return
	blink()
	flinch()
	await snap(target,52.0)
	await wait(0.9)
	await end()

# ---------- v76: injuries you can feel ----------
# Fever: the picture swims a little and runs warm, in slow waves, and the
# head sways. Nothing says so on screen; you see it.
const FEVER_SHADER := """shader_type canvas_item;
uniform sampler2D screen_texture : hint_screen_texture, filter_linear;
uniform float amount = 0.0;
uniform float t = 0.0;
void fragment() {
	vec2 uv = SCREEN_UV;
	float wave = sin(t * 0.9) * 0.5 + 0.5;
	float a = amount * (0.55 + 0.45 * wave);
	uv.x += sin(uv.y * 18.0 + t * 1.7) * 0.004 * a;
	uv.y += sin(uv.x * 14.0 - t * 1.3) * 0.003 * a;
	vec2 split = vec2(0.0018 * a, 0.0);
	vec3 c = vec3(texture(screen_texture, uv + split).r, texture(screen_texture, uv).g, texture(screen_texture, uv - split).b);
	vec2 d = SCREEN_UV - 0.5;
	float edge = smoothstep(0.25, 0.75, length(d * vec2(1.6, 1.0)));
	c = mix(c, c * vec3(1.12, 0.94, 0.82) + vec3(0.05, 0.01, 0.0), a * (0.5 + 0.5 * edge));
	c *= 1.0 - edge * a * 0.25;
	COLOR = vec4(c, 1.0);
}"""
var fever_rect: ColorRect
var fever_level := 0.0

func feel(delta: float) -> void:
	var s = h.get("survival")
	var want := 0.0
	if s != null and int(s.get("fever")) > 0 and not s.get("game_over"):
		want = 1.0
	fever_level = move_toward(fever_level,want,delta*0.25)
	if fever_level <= 0.0:
		if fever_rect != null: fever_rect.visible = false
		return
	if fever_rect == null or not is_instance_valid(fever_rect):
		fever_rect = ColorRect.new()
		var sh := Shader.new()
		sh.code = FEVER_SHADER
		var m := ShaderMaterial.new()
		m.shader = sh
		fever_rect.material = m
		fever_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		fever_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		h.add_child(fever_rect)
		h.move_child(fever_rect,3)
	fever_rect.visible = true
	var fm: ShaderMaterial = fever_rect.material
	fm.set_shader_parameter("amount",fever_level)
	fm.set_shader_parameter("t",t)


# Sprain: a few uneven steps, the view dipping on the bad side. Used when
# you walk between places outside, and when you get up for the door.
func limp(c: Camera3D = null, steps := 3) -> void:
	var s = h.get("survival")
	if s == null or int(s.get("sprain")) <= 0: return
	if c == null: c = cam
	var y0 := c.position.y
	var r0 := c.rotation_degrees.z
	var bad: float = 0.4 if bool(s.get("strapped")) else 1.0
	var tt: Tween = h.create_tween().set_trans(Tween.TRANS_SINE)
	for i in steps:
		tt.tween_property(c,"position:y",y0-0.11*bad,0.16).set_ease(Tween.EASE_OUT)
		tt.parallel().tween_property(c,"rotation_degrees:z",r0+4.5*bad,0.16)
		tt.tween_property(c,"position:y",y0,0.26).set_ease(Tween.EASE_IN_OUT)
		tt.parallel().tween_property(c,"rotation_degrees:z",r0,0.26)
		tt.tween_interval(0.12)
	await tt.finished

# v76: a quiet look at something, as a small cutscene: turn to it, lean in a
# little, stay a moment, give the head back. warm = eyes closed in the sun.
func peer(target: Vector3, fov := 46.0, hold_s := 2.2, warm := false) -> void:
	if not begin(): return
	await look(target,1.2,fov)
	if warm:
		overlays()
		var tt: Tween = h.create_tween()
		tt.tween_property(flash_rect,"color",Color(1.0,0.78,0.48,0.22),0.9)
		tt.tween_property(flash_rect,"color",Color(0.35,0.16,0.08,0.88),1.1)
		tt.tween_interval(hold_s)
		tt.tween_property(flash_rect,"color",Color(1.0,0.78,0.48,0.16),1.0)
		tt.tween_property(flash_rect,"color",Color(1.0,0.78,0.48,0.0),0.8)
		await tt.finished
	else:
		await wait(hold_s)
	await end()

# After a bad night the hands aren't steady in the morning: a fine tremble
# that fades over a few seconds.
func tremble(seconds := 4.0) -> void:
	if not enabled: return
	hold = maxf(hold,seconds)
	hold_level = maxf(hold_level,0.035)
