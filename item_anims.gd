extends RefCounted
# Still Here v34: small animations when you use things in the camper, so an
# action is something you see and not only a line of text. Eating and
# drinking stay plain on purpose.
#   flashlight_on   the beam stutters on, then sweeps the cabin
#   strike_flame    a match flares at the stove or the pot, sparks for the fire steel
#   pot_steam       steam rises from the pot while it cooks
#   heal            a slow red pulse at the screen edges and a heartbeat
#   dog_hop         the dog jumps up for its food
#   cat_purr        the cat stretches and settles
#   radio_tune      the dial glow flickers while the static rolls
#   tape_door       tape strips go up across the door and stay until morning
#   rattle          the whole cabin shakes (heavy hits on the camper)

var h
var vignette: ColorRect
var door_tape: Array = []

func setup(host) -> void:
	h = host

func tw() -> Tween:
	return h.create_tween()

# ---------- Flashlight ----------

func flashlight_on() -> void:
	var f: SpotLight3D = h.flashlight
	var base := 2.45
	var t := tw()
	f.light_energy = 0.0
	for e in [1.6,0.0,0.9,0.0,base]:
		t.tween_property(f,"light_energy",e,0.0)
		t.tween_interval(0.06)
	# Sweep the beam over the cabin, then back to centre.
	t.tween_property(f,"rotation_degrees",Vector3(-4,16,0),0.35).set_trans(Tween.TRANS_SINE)
	t.tween_property(f,"rotation_degrees",Vector3(-8,-14,0),0.55).set_trans(Tween.TRANS_SINE)
	t.tween_property(f,"rotation_degrees",Vector3.ZERO,0.35).set_trans(Tween.TRANS_SINE)

# ---------- Fire ----------

func flame_light(at: Vector3, color: String, peak: float, time: float) -> void:
	var l := OmniLight3D.new()
	l.position = at
	l.light_color = Color(color)
	l.omni_range = 2.2
	l.light_energy = 0.0
	h.world.add_child(l)
	var t := tw()
	t.tween_property(l,"light_energy",peak,0.08)
	t.tween_property(l,"light_energy",peak*0.45,0.25)
	for i in 4:
		t.tween_property(l,"light_energy",peak*randf_range(0.3,0.6),0.09)
	t.tween_property(l,"light_energy",0.0,time)
	t.tween_callback(l.queue_free)

func sparks(at: Vector3, color: String, count: int) -> void:
	var p := CPUParticles3D.new()
	p.position = at
	p.amount = count
	p.one_shot = true
	p.explosiveness = 0.9
	p.lifetime = 0.5
	p.direction = Vector3(0,1,0)
	p.spread = 70.0
	p.initial_velocity_min = 0.6
	p.initial_velocity_max = 1.4
	p.gravity = Vector3(0,-3.0,0)
	var mesh := BoxMesh.new()
	mesh.size = Vector3.ONE*0.012
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(color)
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mesh.material = m
	p.mesh = mesh
	h.world.add_child(p)
	p.emitting = true
	h.get_tree().create_timer(1.2).timeout.connect(p.queue_free)

func stove_pos() -> Vector3:
	if h.has_meta("stove"): return (h.get_meta("stove") as Node3D).global_position + Vector3(0,0.35,0)
	return Vector3(1.5,0.9,-3.6)

func pot_pos() -> Vector3:
	var a: Node3D = h.survival.gear.area_for("Pot")
	return a.global_position if a != null else Vector3(1.6,1.25,-1.6)

# what: "match", "lighter" or "steel"; where: "stove" or "pot"
func strike_flame(what: String, where: String) -> void:
	var at := stove_pos() if where == "stove" else pot_pos() + Vector3(0,0.05,0)
	if what == "steel": sparks(at,"ffd27a",28)
	elif what == "match": sparks(at,"ffb24a",8)
	flame_light(at,"ffae5a",2.6 if what == "match" else 1.8,0.9)

func steam(at: Vector3, seconds: float) -> void:
	var p := CPUParticles3D.new()
	p.position = at
	p.amount = 24
	p.lifetime = 1.6
	p.direction = Vector3(0,1,0)
	p.spread = 12.0
	p.initial_velocity_min = 0.15
	p.initial_velocity_max = 0.3
	p.gravity = Vector3(0,0.12,0)
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.4
	var mesh := QuadMesh.new()
	mesh.size = Vector2(0.07,0.07)
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.92,0.92,0.9,0.35)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mesh.material = m
	p.mesh = mesh
	h.world.add_child(p)
	p.emitting = true
	h.get_tree().create_timer(seconds).timeout.connect(func(): if is_instance_valid(p): p.emitting = false)
	h.get_tree().create_timer(seconds+2.0).timeout.connect(p.queue_free)

func pot_steam() -> void:
	steam(pot_pos()+Vector3(0,0.12,0),5.0)

# ---------- Healing ----------

func heal() -> void:
	if vignette == null:
		vignette = ColorRect.new()
		vignette.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var sh := Shader.new()
		sh.code = """
shader_type canvas_item;
uniform float strength = 0.0;
void fragment() {
	vec2 d = UV - vec2(0.5);
	float v = smoothstep(0.25, 0.75, length(d * vec2(1.4, 1.0)));
	COLOR = vec4(0.55, 0.02, 0.02, v * strength * 0.8);
}
"""
		var mat := ShaderMaterial.new()
		mat.shader = sh
		vignette.material = mat
		h.add_child(vignette)
	var mat2: ShaderMaterial = vignette.material
	var t := tw()
	for i in 2:
		t.tween_method(func(v): mat2.set_shader_parameter("strength",v),0.0,0.75,0.18)
		t.tween_method(func(v): mat2.set_shader_parameter("strength",v),0.75,0.1,0.45)
	t.tween_method(func(v): mat2.set_shader_parameter("strength",v),0.1,0.0,0.6)
	heartbeat()

func heartbeat() -> void:
	var rate := 22050
	var n := int(rate*1.4)
	var data := PackedByteArray()
	data.resize(n*2)
	for i in n:
		var t := float(i)/rate
		var v := 0.0
		for beat in [0.0,0.22,0.75,0.97]:
			var x: float = t-beat
			if x >= 0.0: v += sin(TAU*52.0*x)*exp(-x*22.0)*(1.0 if int(beat*10)%2 == 0 else 0.7)
		data.encode_s16(i*2,int(clampf(v,-1.0,1.0)*26000))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.data = data
	var p := AudioStreamPlayer.new()
	p.stream = wav
	p.volume_db = -4.0
	h.add_child(p)
	p.play()
	p.finished.connect(p.queue_free)

# ---------- Animals ----------

func hop(node: Node3D, height: float, times: int) -> void:
	if node == null: return
	var base := node.position
	var t := tw()
	for i in times:
		t.tween_property(node,"position",base+Vector3(0,height,0),0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		t.tween_property(node,"position",base,0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)

func dog_hop() -> void:
	hop(h.v4.dog,0.12,2)

func cat_purr() -> void:
	var c: Node3D = h.v4.cat
	if c == null: return
	var t := tw()
	t.tween_property(c,"scale",Vector3(1.12,0.86,1.0),0.25).set_trans(Tween.TRANS_SINE)
	t.tween_property(c,"scale",Vector3(0.96,1.06,1.0),0.3).set_trans(Tween.TRANS_SINE)
	t.tween_property(c,"scale",Vector3.ONE,0.3).set_trans(Tween.TRANS_SINE)

# ---------- Radio ----------

func radio_tune() -> void:
	var a: Node3D = h.survival.gear.area_for("Radio")
	if a == null: return
	var l := OmniLight3D.new()
	l.position = a.global_position + Vector3(-0.05,0.02,0.12)
	l.light_color = Color("ffcf7a")
	l.omni_range = 0.9
	h.world.add_child(l)
	var t := tw()
	for i in 10:
		t.tween_property(l,"light_energy",randf_range(0.2,1.2),0.08)
	t.tween_property(l,"light_energy",0.6,0.2)
	t.tween_interval(1.6)
	t.tween_property(l,"light_energy",0.0,0.6)
	t.tween_callback(l.queue_free)

# ---------- Tape on the door, the hits of the night ----------

func tape_door() -> void:
	clear_door_tape()
	var hinge: Node3D = h.get_meta("side_door") if h.has_meta("side_door") else null
	if hinge == null: return
	# Grey tape across the inside of the door and onto the frame: an X and a bar.
	var t := tw()
	for spec in [[1.5,28.0],[1.5,-28.0],[0.95,0.0]]:
		var strip: MeshInstance3D = h.box(Vector3(-0.142,spec[0],0.54),Vector3(0.008,0.075,0.02),"metal",hinge)
		strip.rotation_degrees.x = spec[1]
		var bm: BoxMesh = strip.mesh
		t.tween_method(func(v): bm.size = Vector3(0.008,0.075,v),0.02,1.3,0.28)
		door_tape.append(strip)

func clear_door_tape() -> void:
	for s in door_tape:
		if is_instance_valid(s): s.queue_free()
	door_tape.clear()

# A dull knock on the camper body.
var thud_wav: AudioStreamWAV
func thud() -> void:
	if thud_wav == null:
		var rate := 22050
		var n := int(rate*0.35)
		var data := PackedByteArray()
		data.resize(n*2)
		var r := RandomNumberGenerator.new()
		r.seed = 77
		for i in n:
			var t := float(i)/rate
			var v := sin(TAU*(55.0-25.0*t)*t)*exp(-t*14.0) + r.randf_range(-1,1)*exp(-t*40.0)*0.3
			data.encode_s16(i*2,int(clampf(v,-1.0,1.0)*28000))
		thud_wav = AudioStreamWAV.new()
		thud_wav.format = AudioStreamWAV.FORMAT_16_BITS
		thud_wav.mix_rate = rate
		thud_wav.data = data
	var p := AudioStreamPlayer.new()
	p.stream = thud_wav
	p.pitch_scale = randf_range(0.85,1.15)
	h.add_child(p)
	p.play()
	p.finished.connect(p.queue_free)

func rattle(strength: float = 0.05) -> void:
	# v36: shake the lens offset, not the position, so a shake never fights a
	# camera move (and never leaves the head somewhere else).
	if h.pause_menu != null and not h.pause_menu.shake: return
	var cam: Camera3D = h.camera
	var t := tw()
	for i in 6:
		t.tween_property(cam,"h_offset",randf_range(-1,1)*strength,0.04)
		t.parallel().tween_property(cam,"v_offset",randf_range(-1,1)*strength,0.04)
	t.tween_property(cam,"h_offset",0.0,0.06)
	t.parallel().tween_property(cam,"v_offset",0.0,0.06)
