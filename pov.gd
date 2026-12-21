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
	trauma = maxf(0.0,trauma - delta*1.1)
	var level := trauma*trauma
	if hold > 0.0:
		hold -= delta
		level = maxf(level,hold_level*(0.6 + 0.4*absf(noise.get_noise_2d(t*0.4,50.0))))
		if hold <= 0.0: hold_level = 0.0
	var sway := breath*0.006*sin(t*1.3)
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
