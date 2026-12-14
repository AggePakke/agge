extends RefCounted
# Still Here v34: nights you can see, not only read. When a night event starts,
# the camper shows it: shadows walking past the curtains, a face at the rear
# window, thumps on the roof and under the floor, headlights sweeping the cabin,
# the lights dying, a muzzle flash, a storm shaking everything.
# Only existing art is used (passenger and dog sprites as silhouettes).

var h
var busy: Array = []

func setup(host) -> void:
	h = host

func play(event: String) -> void:
	match event:
		"vandrere": shadows_pass(3,"passenger_older_man",1.75)
		"tyv":
			shadows_pass(1,"passenger_beanie",1.75)
			later(2.5,func(): h.play_door_rattle())
		"ulv": shadows_pass(1,"hund",0.85,1.4)
		"dyr", "vildsvin": shadows_pass(1,"hund",0.7,0.9)
		"hjort": shadows_pass(1,"hund",1.1,2.2)
		"vindue": rear_face()
		"tag": thumps("roof",5)
		"under": thumps("floor",4)
		"lys", "bil": headlights()
		"strom": power_cut()
		"skud": gunshots()
		"storm", "hagl": storm()
		"banken": later(0.4,func(): h.anims.rattle(0.03))
		"raab": later(1.0,func(): shadows_pass(1,"passenger_asha",1.7,1.0))

func later(t: float, f: Callable) -> void:
	# v54: never call back into a game that was restarted (or freed) meanwhile.
	var host = h
	h.get_tree().create_timer(t).timeout.connect(func():
		if is_instance_valid(host) and host.is_inside_tree(): f.call())

func tw() -> Tween:
	return h.create_tween()

# ---------- Shadows on the left curtains ----------

# A dark shape slides along the outside of the curtains, as if someone (or
# something) walks past in the light of the lantern.
func shadows_pass(count: int, sprite: String, height: float, speed: float = 0.7) -> void:
	var tex: Texture2D = h.stage.load_picture(sprite)
	if tex == null: return
	# Only the part of the figure that rises above the lower curtain edge is
	# shown, so it reads as a shadow on the fabric and not on the bench.
	var tw_px := tex.get_width()
	var th_px := tex.get_height()
	var show := 0.55 if height > 1.3 else 0.5
	var px := height/th_px
	for i in count:
		var s := Sprite3D.new()
		s.texture = tex
		s.region_enabled = true
		s.region_rect = Rect2(0,0,tw_px,th_px*show)
		s.pixel_size = px
		s.modulate = Color(0.02,0.0,0.0,0.82)
		s.shaded = false
		s.transparent = true
		s.no_depth_test = false
		s.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		s.rotation_degrees.y = 90
		var halo := s.duplicate() as Sprite3D
		halo.pixel_size *= 1.07
		halo.modulate = Color(0,0,0,0.3)
		halo.rotation_degrees = Vector3.ZERO
		halo.position = Vector3(0,0,-0.004)
		s.add_child(halo)
		var vis_h := th_px*show*px
		var bottom := 1.27 if height > 1.3 else 1.25
		var y := bottom + vis_h*0.5
		# In front of the deepest pleats (x -1.92) so the folds do not hide it.
		s.position = Vector3(-1.905,y,-4.0)
		h.world.add_child(s)
		var dur := 7.5/speed
		var t := tw()
		t.tween_interval(float(i)*2.2)
		t.tween_property(s,"position:z",3.6,dur).from(-4.0)
		t.parallel().tween_method(func(v): s.position.y = y + 0.025*sin(v*18.0),0.0,1.0,dur)
		t.tween_callback(s.queue_free)

# ---------- A face at the rear window ----------

func rear_face() -> void:
	var tex: Texture2D = h.stage.load_picture("besoegende")
	if tex == null: tex = h.stage.load_picture("passenger_older_woman")
	if tex == null: return
	var s := Sprite3D.new()
	s.texture = tex
	s.pixel_size = 1.9/tex.get_height()
	# Unshaded and pale, so it reads through the dark glass and the rain.
	s.modulate = Color(0.66,0.76,0.64)
	s.shaded = false
	s.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	s.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	s.position = Vector3(0.18,0.25,-4.85)
	h.world.add_child(s)
	# The rear curtains are drawn at night: they slide open as it rises.
	h.set_rear_curtains(true)
	var t := tw()
	t.tween_interval(0.8)
	t.tween_property(s,"position:y",1.22,1.6).set_trans(Tween.TRANS_SINE)
	t.tween_property(s,"position:z",-4.66,0.25)
	t.tween_callback(func(): h.anims.rattle(0.02))
	t.tween_interval(2.4)
	t.tween_property(s,"position:y",0.0,1.2).set_trans(Tween.TRANS_SINE)
	t.tween_callback(s.queue_free)
	t.tween_callback(close_rear)

# ---------- Thumps ----------

func dust(at: Vector3) -> void:
	var p := CPUParticles3D.new()
	p.position = at
	p.amount = 30
	p.one_shot = true
	p.explosiveness = 0.8
	p.lifetime = 1.4
	p.direction = Vector3(0,-1,0)
	p.spread = 40.0
	p.initial_velocity_min = 0.1
	p.initial_velocity_max = 0.4
	p.gravity = Vector3(0,-1.2,0)
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(0.5,0.02,0.5)
	var mesh := BoxMesh.new()
	mesh.size = Vector3.ONE*0.01
	var m := StandardMaterial3D.new()
	m.albedo_color = Color("a89a80")
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mesh.material = m
	p.mesh = mesh
	h.world.add_child(p)
	p.emitting = true
	later(2.0,p.queue_free)

func thumps(where: String, count: int) -> void:
	var t := tw()
	for i in count:
		t.tween_interval(0.5 + randf()*0.6)
		var z := lerpf(-2.5,1.5,float(i)/float(count))
		t.tween_callback(func():
			h.anims.rattle(0.035)
			h.anims.thud()
			if where == "roof":
				dust(Vector3(randf_range(-0.6,0.6),2.75,z))
				var hatch: Node3D = h.stage.hatch
				if hatch != null:
					var r := hatch.rotation_degrees.x
					var k := tw()
					k.tween_property(hatch,"rotation_degrees:x",r+4.0,0.05)
					k.tween_property(hatch,"rotation_degrees:x",r,0.12)
			elif h.v4.dog != null and h.has_dog:
				h.anims.hop(h.v4.dog,0.06,1))

# ---------- Lights ----------

func headlights() -> void:
	var l := SpotLight3D.new()
	l.light_color = Color("fff2d0")
	l.light_energy = 0.0
	l.spot_range = 14.0
	l.spot_angle = 22.0
	l.position = Vector3(5.5,1.3,6.5)
	h.world.add_child(l)
	l.look_at(Vector3(0,1.2,0))
	var t := tw()
	t.tween_interval(0.6)
	t.tween_property(l,"light_energy",5.0,0.4)
	t.parallel().tween_property(l,"position",Vector3(-5.5,1.3,6.5),2.6).set_trans(Tween.TRANS_SINE)
	t.parallel().tween_method(func(_v): l.look_at(Vector3(0,1.2,-1.0)),0.0,1.0,2.6)
	t.tween_property(l,"light_energy",0.0,0.4)
	t.tween_callback(l.queue_free)

func cabin_lights() -> Array:
	var out := []
	for n in h.world.find_children("*","Light3D",true,false):
		if n == h.flashlight: continue
		var p: Vector3 = (n as Node3D).global_position
		if absf(p.x) < 2.3 and p.z > -4.7 and p.z < 5.8 and p.y > 0.5 and n.light_energy > 0.05: out.append(n)
	return out

func power_cut() -> void:
	var lights := cabin_lights()
	var base := {}
	for l in lights: base[l] = l.light_energy
	var t := tw()
	for k in 7:
		var f := 0.0 if k%2 == 0 else randf_range(0.3,1.0)
		t.tween_callback(func():
			for l in lights:
				if is_instance_valid(l): l.light_energy = base[l]*f)
		t.tween_interval(randf_range(0.05,0.25))
	t.tween_callback(func():
		for l in lights:
			if is_instance_valid(l): l.light_energy = base[l]*0.05)
	# The power comes back by itself after a while; the event card decides the rest.
	t.tween_interval(6.0)
	t.tween_callback(func():
		for l in lights:
			if is_instance_valid(l): l.light_energy = base[l])

func gunshots() -> void:
	var t := tw()
	for i in 3:
		t.tween_interval(0.5 + randf()*0.8)
		t.tween_callback(func():
			var l := OmniLight3D.new()
			l.position = Vector3(6.0,2.0,randf_range(-2,4))
			l.light_color = Color("ffe0a0")
			l.omni_range = 12.0
			l.light_energy = 3.0
			h.world.add_child(l)
			var k := tw()
			k.tween_property(l,"light_energy",0.0,0.12)
			k.tween_callback(l.queue_free)
			h.anims.rattle(0.015))

func storm() -> void:
	var t := tw()
	for i in 6:
		t.tween_interval(0.6 + randf()*1.2)
		t.tween_callback(func(): h.anims.rattle(0.02 + randf()*0.03))
	# One lightning flash through every window.
	t.tween_callback(func():
		var l := DirectionalLight3D.new()
		l.rotation_degrees = Vector3(-50,30,0)
		l.light_color = Color("dfe8ff")
		l.light_energy = 2.5
		h.world.add_child(l)
		var k := tw()
		k.tween_property(l,"light_energy",0.0,0.25)
		k.tween_callback(l.queue_free))

func close_rear() -> void:
	if h.detail_mode != "rear": h.set_rear_curtains(false)
