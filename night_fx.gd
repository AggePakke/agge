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

# v67 (Agge): you must SEE the night. The head turns to where it happens,
# close enough that a pair of eyes or a shadow can't be missed.
const FOCUS := {
	"rear":[Vector3(0.1,1.72,0.4),Vector3(0.4,1.9,-4.43),34.0],
	"curtains":[Vector3(0.35,1.62,0.9),Vector3(-1.9,1.45,-0.4),62.0],
	"door":[Vector3(-0.2,1.62,-0.2),Vector3(1.9,1.25,1.15),58.0],
	"hatch":[Vector3(0.1,1.72,2.2),Vector3(0.11,1.35,-0.5),66.0],
	"floor":[Vector3(0.1,1.62,0.9),Vector3(0.0,0.0,-1.4),64.0],
}
const EVENT_FOCUS := {
	"vandrere":"curtains","tyv":"curtains","ulv":"curtains","dyr":"curtains","vildsvin":"curtains","hjort":"curtains",
	"raab":"curtains","m_pointer":"curtains","m_horde":"curtains","m_child":"curtains",
	"vindue":"rear","m_woman":"rear","m_woman2":"rear","ugle":"rear","m_deer":"rear","m_stag1":"rear","m_stag2":"rear","m_stag3":"rear",
	"lys":"rear","bil":"rear","skud":"rear",
	"tag":"hatch","regn":"hatch","laek":"hatch","storm":"hatch","hagl":"hatch",
	"under":"floor","rotter":"floor","hare":"floor",
	"f_roadkill":"rear","f_crate":"curtains","f_farm":"curtains","f_stranger":"door","f_barrel":"hatch",
	"banken":"door","r_door":"door","r_final":"door","f_rustle":"door","m_wolf":"door","m_bear":"door",
}
var focused := false
func focus(event: String) -> void:
	var where: String = EVENT_FOCUS.get(event,"")
	if where == "" or h.detail_mode != "" or h.looking_forward: return
	if h.get("pov") != null and h.pov.playing: return   # v76: the cutscene has the head
	focused = true
	h.peek_frame(FOCUS[where])

func release() -> void:
	if not focused: return
	focused = false
	h.end_peek()

func play(event: String) -> void:
	var snd = h.sound
	focus(event)
	match event:
		"vandrere":
			shadows_pass(3,"passenger_older_man",1.75)
			sound_at(0.3,"steps",-8.0)
			later(3.0,func(): h.play_door_rattle())
			sound_at(3.0,"scrape",-8.0)
		"tyv":
			shadows_pass(1,"passenger_beanie",1.75)
			sound_at(1.6,"glass",-8.0)
			later(2.5,func(): h.play_door_rattle())
		"ulv":
			shadows_pass(1,"hund",0.85,1.4)
			sound_at(0.2,"howl",-10.0)
			sound_at(2.6,"growl",-6.0)
		"dyr":
			shadows_pass(1,"hund",0.7,0.9)
			sound_at(0.6,"scrape",-10.0)
			sound_at(1.8,"thump",-8.0)
			later(1.8,func(): h.anims.rattle(0.015))
		"vildsvin":
			shadows_pass(1,"hund",0.7,0.9)
			sound_at(0.4,"growl",-6.0,1.6)
			later(2.0,func():
				h.anims.rattle(0.04)
				h.anims.thud())
		"hjort":
			shadows_pass(1,"hund",1.1,2.2)
			sound_at(0.3,"steps",-16.0,1.3)
		"vindue":
			rear_face()
			sound_at(1.9,"glass",-6.0)
		"tag":
			thumps("roof",5)
			sound_at(0.2,"scrape",-8.0,0.7)
		"under":
			thumps("floor",4)
			sound_at(0.6,"scrape",-8.0,0.6)
		"lys", "bil":
			headlights()
			sound_at(0.1,"engine",-6.0)
		"strom": power_cut()
		"skud":
			gunshots()
			if h.get("pov") != null: later(0.4,func(): h.pov.glance(14.0,1.2))
			sound_at(0.4,"shot",-6.0)
			sound_at(1.4,"shot",-9.0,0.9)
		"storm", "hagl", "gale":
			storm()
			sound_at(0.8,"thunder",-4.0)
			if h.get("pov") != null:
				later(0.8,func(): h.pov.shake(0.35,0.04))
				h.pov.rumble(0.18,8.0)
			if event == "hagl": sound_at(0.2,"glass",-6.0,1.3)
		"regn":
			rain()
			# v71: the first night of a run is always rain, and on it someone
			# walks past in the dark. Nothing happens. That's the point.
			if h.day == 1: first_night_walker()
		"laek": leak()
		"banken":
			later(0.4,func(): h.anims.rattle(0.03))
			sound_at(0.3,"knock",-4.0)
		"raab":
			later(1.0,func(): shadows_pass(1,"passenger_asha",1.7,1.0))
			sound_at(0.3,"shriek",-20.0,0.6)
		"kulde", "m_freeze": frost()
		"rotter", "hare":
			sound_at(0.3,"squeak",-8.0,1.0 if event == "rotter" else 0.8)
			thumps("floor",2)
		"taage": fog()
		"ugle":
			eyes(Color("e8e070"),1.2)
			sound_at(0.6,"howl",-22.0,2.2)
		"m_deer", "m_stag1", "m_stag2", "m_stag3":
			eyes(Color("f2f2e8"),1.6 if event == "m_deer" else 2.1)
			sound_at(0.4,"steps",-12.0,0.8)
		"soevnloes":
			later(0.3,func(): h.anims.heartbeat())
		"radiostemme":
			later(0.3,func(): h.anims.radio_tune())
			sound_at(0.3,"bell",-8.0)
		"mareridt": sound_at(0.3,"shriek",-18.0,1.4)
		"roeg": smoke()
		"hund":
			for i in 3: sound_at(0.4+i*0.55,"growl",-10.0,2.4)
			later(0.3,func(): alert(true))
		"stjerner": moonlight()
		# v68: the luck nights are seen and heard too, not only told.
		"f_roadkill":
			headlights()
			sound_at(0.1,"engine",-6.0)
			later(1.2,func(): h.anims.thud())
			sound_at(1.2,"thump",-4.0)
		"f_crate":
			sound_at(0.2,"engine",-14.0,0.5)
			sound_at(2.2,"thump",-6.0,0.7)
			later(2.2,func(): h.anims.rattle(0.02))
		"f_stranger":
			sound_at(0.3,"steps",-12.0)
			later(0.6,func(): shadows_pass(1,"passenger_older_man",1.8,0.4))
			sound_at(2.4,"steps",-16.0)
		"f_barrel": rain()
		"f_farm": lamp_glow()
		"m_wolf":
			sound_at(0.3,"growl",-4.0)
			sound_at(1.2,"scrape",-6.0)
			later(1.4,func(): h.play_door_rattle())
		"m_bear":
			sound_at(0.2,"growl",-2.0,0.6)
			for i in 3: later(0.8+i*0.9,func():
				h.anims.rattle(0.07)
				h.anims.thud())
		"m_woman", "m_woman2":
			rear_face()
			sound_at(1.9,"glass",-6.0)
			sound_at(0.4,"breath",-10.0)
		"m_child":
			shadows_pass(1,"passenger_teen",1.15,0.6)
			sound_at(0.4,"shriek",-20.0,1.7)
		"m_pointer": shadows_pass(1,"passenger_older_man",1.9,0.5)
		"m_horde":
			shadows_pass(6,"passenger_older_man",1.75,1.1)
			sound_at(0.3,"steps",-4.0)
			for i in 4: later(1.5+i*0.7,func(): h.play_door_rattle())
			sound_at(1.5,"knock",-2.0,0.8)
		"forvandling":
			# v69: seen, not only heard: the lights die and something moves.
			power_cut()
			sound_at(0.4,"growl",-12.0,0.8)
			later(1.6,func(): h.anims.rattle(0.03))
			sound_at(1.6,"thump",-6.0,0.7)
		"r_door", "r_final":
			later(0.4,func(): h.play_door_rattle())
			sound_at(0.3,"knock",-4.0)
		"f_rustle":
			sound_at(0.3,"scrape",-12.0,1.4)
			later(0.9,func(): h.anims.rattle(0.012))
			later(1.2,func(): shadows_pass(1,"hund",0.6,1.6))
		"mareridt":
			# v69: a nightmare leaves a face at the glass for a heartbeat.
			later(1.0,func(): eyes(Color("d24a3a"),1.5))
			later(2.4,func(): clear_eyes())
		# v69 (Agge: nights are seen): the talking nights and the quiet
		# luck nights get a small thing to look at too.
		"l_herd":
			# v69b: the herd walking past, close, for a long time.
			shadows_pass(8,"passenger_older_man",1.75,0.35)
			for i in 5: sound_at(0.3+i*0.9,"steps",-8.0,0.8+0.05*i)
			later(2.5,func(): h.anims.rattle(0.02))
		"l_ice":
			eyes(Color("ffd27a"),1.05)
			moonlight()
		"l_drift":
			frost()
			sound_at(0.6,"scrape",-10.0,0.7)
			later(1.2,func(): thumps("floor",1))
		"skaenderi":
			lamp_glow()
			later(1.1,func(): h.anims.thud())
			sound_at(1.1,"thump",-6.0,1.1)
		"betro", "p_arc", "p_own":
			lamp_glow()
			sound_at(0.5,"breath",-18.0,1.1)
		"koeleskab":
			later(0.4,func(): thumps("floor",1))
			sound_at(0.4,"creak",-10.0,1.2)
			lamp_glow()
		"p_hoard":
			lamp_glow()
			sound_at(0.6,"tear",-12.0)
		"p_fever":
			lamp_glow()
			sound_at(0.3,"breath",-10.0,0.85)
			later(0.5,func(): h.anims.heartbeat())
		"p_mother":
			sound_at(0.3,"knock",-8.0,1.2)
			later(0.8,func(): shadows_pass(2,"passenger_teen",1.3,0.5))
		"f_cat":
			sound_at(0.3,"squeak",-10.0,1.3)
			later(1.0,func(): thumps("floor",1))


# How long the night plays before anything is written on the screen.
func lead_time(event: String) -> float:
	match event:
		"fred", "stille": return 0.6
		"vandrere", "m_horde", "vindue", "m_woman", "m_woman2", "storm", "hagl", "lys", "bil", "tag", "under": return 3.4
	if EVENT_FOCUS.has(event): return 3.2
	return 2.2

func sound_at(t: float, kind: String, db: float, pitch := 1.0) -> void:
	if h.sound == null: return
	later(t,func(): h.sound.play_fx(kind,db,pitch))

func later(t: float, f: Callable) -> void:
	# v54: never call back into a game that was restarted (or freed) meanwhile.
	var delay: Tween = h.create_tween()
	delay.tween_interval(t)
	delay.tween_callback(f)

func tw() -> Tween:
	return h.create_tween()

# ---------- Shadows on the left curtains ----------

# A dark shape slides along the outside of the curtains, as if someone (or
# something) walks past in the light of the lantern.
var curtain_shadows: Array[Sprite3D] = []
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
		curtain_shadows.append(s)
		var dur := 7.5/speed
		var t := s.create_tween()
		t.tween_interval(float(i)*2.2)
		t.tween_property(s,"position:z",3.6,dur).from(-4.0)
		t.parallel().tween_method(func(v): s.position.y = y + 0.025*sin(v*18.0),0.0,1.0,dur)
		t.tween_callback(s.queue_free)

# ---------- A face at the rear window ----------

var rng_dead := RandomNumberGenerator.new()
func rear_face() -> void:
	var tex: Texture2D = h.stage.load_picture("besoegende")
	if tex == null: tex = h.stage.load_picture("passenger_older_woman")
	if tex == null: return
	# v87: one of the dead rises behind the pane and lays its hands on it.
	var undead = preload("res://undead.gd")
	if undead.available():
		var z = undead.make(rng_dead,1.0).root
		h.world.add_child(z)
		z.rotation_degrees.y = 180
		z.unlit(Color(0.56,0.63,0.6))
		var off: float = z.press_reach()
		z.play("Reach",0.0)
		var top: float = 1.93-(z.eye().y-z.position.y)
		z.position = Vector3(0.1,top-1.3,-4.6-off)
		h.set_rear_curtains(true)
		var up := tw()
		up.tween_interval(0.8)
		up.tween_property(z,"position:y",top,1.6).set_trans(Tween.TRANS_SINE)
		up.tween_interval(0.25)
		up.tween_callback(func():
			z.press()
			h.anims.rattle(0.02))
		up.tween_interval(2.4)
		up.tween_property(z,"position:y",top-1.4,1.2).set_trans(Tween.TRANS_SINE)
		up.tween_callback(z.queue_free)
		up.tween_callback(close_rear)
		return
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

# v68: a lamp carried from room to room, far off, seen as a warm patch
# moving on the curtains.
func lamp_glow() -> void:
	var l := OmniLight3D.new()
	l.light_color = Color("ffc070")
	l.light_energy = 0.0
	l.omni_range = 2.2
	l.position = Vector3(-2.3,1.5,-1.4)
	h.world.add_child(l)
	var t := tw()
	t.tween_property(l,"light_energy",1.4,0.8)
	t.tween_property(l,"position",Vector3(-2.3,1.5,0.4),2.4).set_trans(Tween.TRANS_SINE)
	t.tween_property(l,"light_energy",0.6,0.6)
	t.tween_property(l,"light_energy",1.2,0.8)
	later(6.0,func():
		var t2 := tw()
		t2.tween_property(l,"light_energy",0.0,1.2)
		t2.tween_callback(l.queue_free))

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
		l.light_energy = 2.5 if h.pause_menu == null or h.pause_menu.flashes else 0.6
		h.world.add_child(l)
		var k := tw()
		k.tween_property(l,"light_energy",0.0,0.25)
		k.tween_callback(l.queue_free))

# v86: only a shape, darker than the night behind it, with the rim of the moon.
var outside: Node3D
func window_man() -> void:
	window_gone()
	# v87: not a cut-out any more. It breathes.
	var undead = preload("res://undead.gd")
	if undead.available():
		var z = undead.make(rng_dead,0.95).root
		h.set_rear_curtains(true)
		h.world.add_child(z)
		z.rotation_degrees.y = 180
		z.unlit(Color(0.075,0.09,0.12))
		z.position = Vector3(-0.10,1.84-(z.eye().y-z.position.y),-5.05)
		outside = z
		overlays.append(z)
		return
	var tex: Texture2D = h.stage.load_picture("passenger_older_man")
	if tex == null: return
	h.set_rear_curtains(true)
	outside = Sprite3D.new()
	outside.texture = tex
	outside.pixel_size = 1.72/tex.get_height()
	outside.modulate = Color(0.045,0.055,0.075)
	outside.shaded = false
	outside.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	outside.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	outside.position = Vector3(-0.10,1.22,-4.95)
	h.world.add_child(outside)
	overlays.append(outside)

func window_gone() -> void:
	if outside != null and is_instance_valid(outside): outside.queue_free()
	outside = null

func close_rear() -> void:
	if h.detail_mode != "rear": h.set_rear_curtains(false)

# ---------- v65: sleep, wake and the rest of the night ----------

var screen: CanvasLayer
var under: CanvasLayer     # frost, fog, smoke: over the view but under the HUD and text
var black: ColorRect
var overlays: Array = []

func ensure_screen() -> void:
	if screen != null and is_instance_valid(screen): return
	screen = CanvasLayer.new()
	screen.layer = 5
	h.add_child(screen)
	under = CanvasLayer.new()
	under.layer = -1
	h.add_child(under)
	black = ColorRect.new()
	black.color = Color(0,0,0,0)
	black.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	screen.add_child(black)

# You lie down: the screen closes like eyes.
func fall_asleep() -> void:
	ensure_screen()
	var t := tw()
	t.tween_property(black,"color:a",1.0,1.1).set_trans(Tween.TRANS_SINE)
	t.tween_interval(1.3)
	await t.finished

# Something wakes you: two heavy blinks, then the dark camper.
func wake() -> void:
	ensure_screen()
	black.color.a = 1.0
	if h.sound != null: h.sound.play_fx("yawn",-16.0)
	var t := tw()
	t.tween_property(black,"color:a",0.45,0.5)
	t.tween_property(black,"color:a",0.95,0.25)
	t.tween_interval(0.25)
	t.tween_property(black,"color:a",0.0,1.0).set_trans(Tween.TRANS_SINE)

func overlay(color: Color) -> ColorRect:
	ensure_screen()
	var r := ColorRect.new()
	r.color = color
	r.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	under.add_child(r)
	overlays.append(r)
	return r

# Frost creeping in from the edges of the view; your breath shows.
var frost_tex: Texture2D
func frost() -> void:
	if frost_tex == null:
		var img := Image.create(160,90,false,Image.FORMAT_RGBA8)
		var r := RandomNumberGenerator.new()
		r.seed = 65
		var cells := {}
		for y in 90:
			for x in 160:
				var key := Vector2i(x/2,y/2)
				if not cells.has(key): cells[key] = r.randf_range(-1.0,1.0)
				var d := minf(minf(x,159-x)/160.0,minf(y,89-y)/90.0*0.9)
				var a := (0.12 - d)/0.12 + float(cells[key])*0.35 + r.randf_range(-0.1,0.1)
				var q := 0.0
				if a > 0.9: q = 0.7
				elif a > 0.6: q = 0.45
				elif a > 0.4: q = 0.2
				img.set_pixel(x,y,Color(0.84,0.92,1.0,q))
		frost_tex = ImageTexture.create_from_image(img)
	ensure_screen()
	var tr := TextureRect.new()
	tr.texture = frost_tex
	tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_SCALE
	tr.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tr.modulate.a = 0.0
	under.add_child(tr)
	overlays.append(tr)
	tw().tween_property(tr,"modulate:a",1.0,3.0)
	for i in 3: later(0.8+i*1.6,breath_puff)
	if h.sound != null: h.sound.play_fx("breath",-14.0,0.8)

func breath_puff() -> void:
	var cam: Camera3D = h.camera
	var p := CPUParticles3D.new()
	p.position = cam.global_position - cam.global_transform.basis.z*0.55 + Vector3(0,-0.24,0)
	p.amount = 14
	p.one_shot = true
	p.explosiveness = 0.4
	p.lifetime = 1.4
	p.direction = -cam.global_transform.basis.z
	p.spread = 18.0
	p.initial_velocity_min = 0.12
	p.initial_velocity_max = 0.25
	p.gravity = Vector3(0,0.05,0)
	var mesh := QuadMesh.new()
	mesh.size = Vector2(0.022,0.022)
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.9,0.94,1.0,0.16)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mesh.material = m
	p.mesh = mesh
	h.world.add_child(p)
	p.emitting = true
	later(2.0,p.queue_free)

func fog() -> void:
	var r := overlay(Color(0.7,0.74,0.76,0.0))
	var t := tw()
	t.tween_property(r,"color:a",0.32,3.0)
	t.tween_property(r,"color:a",0.22,2.5).set_trans(Tween.TRANS_SINE)

func smoke() -> void:
	var r := overlay(Color(0.32,0.3,0.28,0.0))
	tw().tween_property(r,"color:a",0.3,3.5)
	sound_at(1.4,"breath",-12.0,1.4)

func moonlight() -> void:
	var l := DirectionalLight3D.new()
	l.rotation_degrees = Vector3(-35,-60,0)
	l.light_color = Color("9fb4e8")
	l.light_energy = 0.0
	h.world.add_child(l)
	overlays.append(l)
	tw().tween_property(l,"light_energy",0.35,2.0)

# Water dripping from the roof hatch onto the floor.
func leak() -> void:
	var p := CPUParticles3D.new()
	p.position = Vector3(0.0,2.7,0.4)
	var hatch: Node3D = h.stage.hatch
	if hatch != null: p.position = hatch.global_position + Vector3(0,-0.05,0)
	p.amount = 6
	p.lifetime = 0.9
	p.direction = Vector3.DOWN
	p.spread = 3.0
	p.initial_velocity_min = 0.2
	p.initial_velocity_max = 0.4
	p.gravity = Vector3(0,-6,0)
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.012,0.03,0.012)
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.7,0.82,0.95,0.7)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mesh.material = m
	p.mesh = mesh
	h.world.add_child(p)
	p.emitting = true
	overlays.append(p)
	h.play_rain()
	for i in 4: sound_at(0.3+i*0.8,"drip",-8.0)

var raining := false
# v67: rain you can see: it pours past the door, and the hatch weeps.
func rain() -> void:
	var rm = h.stage.rain_mesh
	if rm != null:
		rm.emitting = true
		raining = true
	var p := CPUParticles3D.new()
	var hatch: Node3D = h.stage.hatch
	p.position = (hatch.global_position if hatch != null else Vector3(0.11,2.62,-0.5)) + Vector3(0.25,-0.06,0.2)
	p.amount = 10
	p.lifetime = 0.8
	p.direction = Vector3.DOWN
	p.spread = 2.0
	p.initial_velocity_min = 0.3
	p.initial_velocity_max = 0.5
	p.gravity = Vector3(0,-6,0)
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(0.3,0.0,0.25)
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.02,0.07,0.02)
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.72,0.84,0.97,0.8)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mesh.material = m
	p.mesh = mesh
	h.world.add_child(p)
	p.emitting = true
	overlays.append(p)
	# A puddle spreads on the floor under the hatch.
	var pud := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.4
	cm.bottom_radius = 0.4
	cm.height = 0.004
	cm.radial_segments = 12
	var pm := StandardMaterial3D.new()
	pm.albedo_color = Color(0.55,0.68,0.8,0.55)
	pm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	pm.metallic = 0.6
	pm.roughness = 0.1
	cm.material = pm
	pud.mesh = cm
	pud.position = Vector3(p.position.x,0.012,p.position.z)
	pud.scale = Vector3(0.05,1,0.05)
	h.world.add_child(pud)
	tw().tween_property(pud,"scale",Vector3(1,1,0.8),4.0)
	overlays.append(pud)
	if h.sound != null: h.play_rain()
	for i in 4: sound_at(0.4+i*0.7,"drip",-8.0)

# Two eyes outside the rear window, catching the light, blinking once.
var eye_pair: Node3D
var eye_motion: Tween

func clear_eyes() -> void:
	if eye_motion != null and eye_motion.is_valid():
		eye_motion.kill()
	eye_motion = null
	if is_instance_valid(eye_pair):
		eye_pair.queue_free()
		eye_pair = null
		close_rear()

func eye_texture(color: Color) -> Texture2D:
	var pattern := [
		"....dddddd...",
		"..ddaaaaiidd.",
		".daawwiiaiidd",
		"daaiwpPpiiiid",
		".daiiPPpiiid.",
		"..daiippidd..",
		"....ddddd...."
	]
	var inks := {"d": Color("121817"), "a": color.darkened(0.42), "i": color,
		"p": Color("463b24"), "P": Color("121510"), "w": Color("fffde1")}
	var image := Image.create(13,7,false,Image.FORMAT_RGBA8)
	image.fill(Color.TRANSPARENT)
	for y in pattern.size():
		for x in pattern[y].length():
			var pixel: String = pattern[y][x]
			if pixel != ".": image.set_pixel(x,y,inks[pixel])
	return ImageTexture.create_from_image(image)

func eyes(color: Color, height: float) -> void:
	clear_eyes()
	h.set_rear_curtains(true)
	var texture := eye_texture(color)
	var root := Node3D.new()
	# v67: at the glass, where you can't miss them (they used to sit below
	# the window, behind the wall).
	eye_pair = root
	root.position = Vector3(randf_range(-0.24,0.24),1.89 + (height-1.2)*0.1,-5.4)
	h.world.add_child(root)
	for side in [-1,1]:
		var q := MeshInstance3D.new()
		var mesh := QuadMesh.new()
		mesh.size = Vector2(0.117,0.063)
		var m := StandardMaterial3D.new()
		m.albedo_texture = texture
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		q.scale.x = -side
		mesh.material = m
		q.mesh = mesh
		q.position = Vector3(side*0.1,0,0)
		root.add_child(q)
	root.scale = Vector3(1,0.01,1)
	var t := tw()
	eye_motion = t
	t.tween_interval(0.6)
	t.tween_property(root,"scale:y",1.0,0.15)
	t.tween_interval(0.92)
	t.tween_property(root,"position:x",root.position.x+0.052,0.26).set_trans(Tween.TRANS_SINE)
	t.tween_interval(0.42)
	t.tween_property(root,"scale:y",0.05,0.08)
	t.tween_property(root,"scale:y",1.0,0.08)
	t.tween_interval(1.8)
	t.tween_property(root,"scale:y",0.01,0.2)
	t.tween_callback(root.queue_free)
	t.tween_callback(close_rear)

# How it ended, shown instead of told.
func outcome(ok: bool, hostile: bool, hurt: bool) -> void:
	if hurt or (hostile and not ok):
		var r := overlay(Color(0.55,0.0,0.0,0.0))
		var t := tw()
		# v69: with flashes off the red only seeps in and out, slowly.
		var calm: bool = h.pause_menu != null and not h.pause_menu.flashes
		t.tween_property(r,"color:a",0.18 if calm else 0.45,0.6 if calm else 0.06)
		t.tween_property(r,"color:a",0.0,0.9 if calm else 0.7)
		t.tween_callback(func():
			overlays.erase(r)
			r.queue_free())
		h.anims.rattle(0.06)
		h.anims.thud()
		if h.sound != null: h.sound.play_fx("thump",-2.0)
		later(0.5,func(): h.anims.heartbeat())
	elif hostile:
		# It goes away: steps fading off down the road.
		if h.sound != null: h.sound.play_fx("steps",-16.0,0.85)
		# v75: and you breathe out. The head drops a little and comes back.
		later(1.2,func():
			if h.sound != null: h.sound.breathe()
			if h.get("pov") != null:
				h.pov.calm()
				h.pov.glance(0.0,0.1))

func clear() -> void:
	for shadow in curtain_shadows:
		if is_instance_valid(shadow): shadow.queue_free()
	curtain_shadows.clear()
	if outside != null:
		window_gone()
		close_rear()
	h.survival.cast.face_away()
	clear_eyes()
	settle()
	release()
	if raining and h.stage.rain_mesh != null: h.stage.rain_mesh.emitting = false
	raining = false
	for o in overlays:
		if is_instance_valid(o):
			if o is CPUParticles3D or o is Light3D or o is MeshInstance3D: o.queue_free()
			else:
				var t := tw()
				t.tween_property(o,"modulate:a",0.0,0.8)
				t.tween_callback(o.queue_free)
	overlays.clear()

# ---------- v66: the dog and the passenger react ----------
# Before anything is written, they show it: the dog gets up and turns to the
# door, the passenger sits up straight in the dark. They settle again when
# the night is over.
var alerted := {}
# v75 (Agge): a night should read without words. Something bad is out
# there: the lamp sags and stutters once, like the battery felt it too.
func lamp_dip() -> void:
	var lamp: OmniLight3D = h.lamp
	if lamp == null or (h.pause_menu != null and not h.pause_menu.flashes): return
	var base: float = lamp.light_energy
	var t := tw()
	t.tween_property(lamp,"light_energy",base*0.35,0.12)
	t.tween_property(lamp,"light_energy",base*0.9,0.08)
	t.tween_property(lamp,"light_energy",base*0.2,0.1)
	t.tween_interval(0.25)
	t.tween_property(lamp,"light_energy",base*0.8,0.9).set_trans(Tween.TRANS_SINE)

func alert(hostile: bool) -> void:
	if hostile: lamp_dip()
	var dog: Node3D = h.v4.dog
	if h.has_dog and dog != null and dog.visible and (not alerted.has(dog) or head_only):
		if not head_only: alerted[dog] = [dog.position,dog.rotation_degrees,dog.scale]
		head_only = false
		var t := tw()
		t.tween_property(dog,"position:y",dog.position.y+0.05,0.18).set_trans(Tween.TRANS_QUAD)
		t.parallel().tween_property(dog,"scale",Vector3(dog.scale.x,dog.scale.y*1.12,dog.scale.z),0.18)
		if hostile:
			t.tween_property(dog,"rotation_degrees:y",dog.rotation_degrees.y+160.0,0.35).set_trans(Tween.TRANS_SINE)
			# Hackles: a small tremble now and then.
			for i in 4:
				t.tween_property(dog,"position:x",dog.position.x+0.012,0.05)
				t.tween_property(dog,"position:x",dog.position.x,0.05)
				t.tween_interval(0.5)
		if h.sound != null and hostile: h.sound.play_fx("growl",-12.0,1.35)
	var p: Node3D = h.companion
	# A 3D figure sits on the bench; only the flat ones are lifted and tilted.
	if p != null and p.visible and not h.survival.cast.visible() and not alerted.has(p) and not h.survival.passenger.is_empty():
		alerted[p] = [p.position,p.rotation_degrees,p.scale]
		var t2 := tw()
		t2.tween_interval(0.6)
		t2.tween_property(p,"position:y",p.position.y+0.06,0.4).set_trans(Tween.TRANS_SINE)
		t2.parallel().tween_property(p,"rotation_degrees:z",p.rotation_degrees.z+(5.0 if hostile else 2.0),0.4)

# v69 (Agge's idea 8): the dog lifts its head a moment before the sound.
# A pose, not a movement: it just is that way now.
var head_only := false
func first_night_walker() -> void:
	later(2.6,func(): head_up())
	sound_at(2.8,"growl",-16.0,0.9)
	later(3.4,func():
		if h.detail_mode == "" and not h.looking_forward:
			focused = true
			h.peek_frame(FOCUS["curtains"]))
	later(4.0,func(): shadows_pass(1,"passenger_older_man",1.75,0.42))
	sound_at(4.2,"steps",-13.0,0.8)
	sound_at(9.0,"steps",-15.0,0.75)
	later(15.5,func():
		if focused: h.peek_frame(FOCUS["hatch"]))

func head_up() -> void:
	var dog: Node3D = h.v4.dog
	if not h.has_dog or dog == null or not dog.visible or alerted.has(dog): return
	alerted[dog] = [dog.position,dog.rotation_degrees,dog.scale]
	head_only = true
	dog.position.y += 0.04
	dog.scale = Vector3(dog.scale.x,dog.scale.y*1.1,dog.scale.z)

func settle() -> void:
	for n in alerted:
		if not is_instance_valid(n): continue
		var v: Array = alerted[n]
		var t := tw()
		t.tween_property(n,"position",v[0],0.5).set_trans(Tween.TRANS_SINE)
		t.parallel().tween_property(n,"rotation_degrees",v[1],0.5)
		t.parallel().tween_property(n,"scale",v[2],0.5)
	alerted.clear()
	head_only = false

# v72 (night plan): quiet nights stop being safe to ignore. The later the run,
# the more often a quiet night has something in it that never becomes an event:
# a car that doesn't stop, one knock, someone walking past the curtain, the
# dog staring at the back window. Nothing happens. You still don't sleep.
func silent(day: int, rng: RandomNumberGenerator) -> void:
	var pool := ["steps"]
	if day >= 3: pool += ["lights","knock"]
	if day >= 6: pool += ["walker","stare"]
	if day >= 12: pool += ["walker","stare","lights"]
	# v86: things you only see, because of where the light comes from.
	if day >= 2: pool += ["crosses","lens"]
	if day >= 4: pool += ["window","window"]
	if h.get("odd") != null and h.odd.STANDS.has(h.odd.id_of()) and h.survival.cast.visible(): pool += ["turned","turned"]
	quiet_sight(pool[rng.randi() % pool.size()],rng)

# window   a cloud over the moon, and then somebody is standing at the back
#          window. Another cloud, and nobody is.
# crosses  a shadow goes over the whole camper. No steps.
# lens     the peephole goes dark for a while. Somebody is looking in.
# turned   the passenger's head has turned round to you. The rest of them sleeps.
func quiet_sight(what: String, rng: RandomNumberGenerator) -> void:
	match what:
		"window":
			later(1.0,func(): h.nightfall.cloud(h,func(): window_man()))
			later(2.4,func():
				if h.detail_mode == "" and not h.looking_forward:
					focused = true
					h.peek_frame(FOCUS["rear"]))
			later(6.2,func(): head_up())
			later(7.6,func(): h.nightfall.cloud(h,func(): window_gone(),1.6))
			later(11.5,func():
				if focused: h.peek_frame(FOCUS["hatch"]))
		"crosses":
			h.nightfall.passes(h,2.2,5.5,["passenger_older_man","passenger_beanie"][rng.randi()%2])
			later(3.6,func(): head_up())
		"lens":
			later(1.6,func():
				if h.detail_mode == "" and not h.looking_forward:
					focused = true
					h.peek_frame([Vector3(0.62,1.62,1.35),h.nightfall.spy,30.0]))
			later(3.8,func(): h.nightfall.covered = 4.2)
			sound_at(5.0,"breath",-9.0,0.7)
			later(9.5,func():
				if focused: h.peek_frame(FOCUS["hatch"]))
		"turned":
			later(1.8,func():
				if h.survival.cast.visible(): h.survival.cast.face_you(h.world.get_viewport().get_camera_3d().global_position,7.0))
		"steps":
			sound_at(1.2,"steps",-15.0)
			sound_at(5.5,"steps",-17.0,0.9)
		"lights":
			later(0.4,func(): headlights())
			later(1.2,func(): head_up())
		"knock":
			later(2.0,func(): head_up())
			sound_at(2.6,"knock",-9.0)
		"walker":
			later(1.6,func(): head_up())
			sound_at(1.8,"growl",-17.0,0.9)
			later(2.4,func():
				if h.detail_mode == "" and not h.looking_forward:
					focused = true
					h.peek_frame(FOCUS["curtains"]))
			later(3.0,func(): shadows_pass(1,["passenger_older_man","passenger_beanie","zombie_camp_hunched"][rng.randi()%3],1.75,0.4))
			sound_at(3.2,"steps",-14.0,0.8)
			later(13.0,func():
				if focused: h.peek_frame(FOCUS["hatch"]))
		"stare":
			later(0.8,func(): head_up())
			sound_at(1.0,"growl",-18.0,0.85)
			later(1.6,func():
				if h.detail_mode == "" and not h.looking_forward:
					focused = true
					h.peek_frame(FOCUS["rear"]))
			sound_at(6.0,"scrape",-16.0,0.7)
			later(11.0,func():
				if focused: h.peek_frame(FOCUS["hatch"]))
