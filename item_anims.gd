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
	# v70c (Agge): the match or lighter goes to the stove or the pot and lights it there.
	var tool := fire_item(what)
	if tool != "" and held_node == null:
		var cam_to: Vector3 = (h.camera.global_position-at).normalized()
		held_use(tool,1,at+cam_to*0.25+Vector3(0,0.05,0),true)
		await wait(1.6)
	if what == "steel": sparks(at,"ffd27a",28)
	elif what == "match": sparks(at,"ffb24a",8)
	flame_light(at,"ffae5a",2.6 if what == "match" else 1.8,0.9)

func steam(at: Vector3, seconds: float) -> void:
	var p := CPUParticles3D.new()
	p.position = at
	p.preprocess=.85
	p.amount = 21
	p.lifetime = 1.6
	p.direction = Vector3(0,1,0)
	p.spread = 12.0
	p.initial_velocity_min = 0.15
	p.initial_velocity_max = 0.3
	p.gravity = Vector3(0,0.12,0)
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.4
	var mesh := QuadMesh.new()
	mesh.size = Vector2(0.115,0.13)
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(.89,.87,.82,.34)
	var cloud:=Image.create(12,12,false,Image.FORMAT_RGBA8)
	for y in 12:
		for x in 12:
			var a:=clampf(1.-Vector2(x-5.5+sin(y),y-5.5).length()/5.7,0.,1.)
			cloud.set_pixel(x,y,Color(1.,1.,1.,floor(a*5.)/5.))
	m.albedo_texture=ImageTexture.create_from_image(cloud)
	m.texture_filter=BaseMaterial3D.TEXTURE_FILTER_NEAREST
	var fade:=Gradient.new()
	fade.colors=PackedColorArray([Color(1,1,1,.95),Color(1,1,1,0)])
	p.color_ramp=fade
	m.vertex_color_use_as_albedo=true
	p.emission_shape=CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents=Vector3(.058,.002,.058)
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
	var pot:Node3D=h.survival.gear.area_for("Pot")
	if not pot or not pot.is_visible_in_tree(): return
	if pot.has_node("Simmer"): return
	var gas:=Node3D.new()
	gas.name="Simmer"
	pot.add_child(gas)
	var blue:=StandardMaterial3D.new()
	blue.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	blue.albedo_color=Color("557794")
	var cone:=CylinderMesh.new()
	cone.radial_segments=5
	cone.top_radius=.003
	cone.bottom_radius=.014
	cone.height=.046
	for j in 17:
		var jet:=MeshInstance3D.new()
		jet.mesh=cone
		jet.material_override=blue
		jet.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var a:=TAU*j/17.
		jet.position=Vector3(.183*cos(a),-.097,.183*sin(a))
		gas.add_child(jet)
	var boil:=gas.create_tween()
	boil.tween_method(func(t:float):
		for j in 17:
			gas.get_child(j).scale.y=.86+.28*sin(t*24+j*12.7)
		,0.,4.8,4.8)
	boil.tween_callback(gas.queue_free)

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

var water_frames: Array[Texture2D] = []
var pours := {}

func bottle_change(first: int, count: int, filling: bool) -> void:
	if count <= 0 or first >= h.bottle_sprites.size(): return
	var empty: Texture2D = h.stage.load_picture("water_bottle_empty")
	var full: Texture2D = h.stage.load_picture("water_bottle_full")
	if empty == null or full == null or empty.get_size() != full.get_size(): return
	if water_frames.is_empty():
		var dry := empty.get_image()
		var wet := full.get_image()
		if dry == null or wet == null: return
		dry.convert(Image.FORMAT_RGBA8)
		wet.convert(Image.FORMAT_RGBA8)
		for i in range(1,10):
			var frame := dry.duplicate() as Image
			var y := roundi(dry.get_height()*(0.96 - i*0.075))
			frame.blit_rect(wet,Rect2i(0,y,wet.get_width(),wet.get_height()-y),Vector2i(0,y))
			water_frames.append(ImageTexture.create_from_image(frame))
	for index in range(maxi(0,first),mini(first+count,h.bottle_sprites.size())):
		var bottle: Sprite3D = h.bottle_sprites[index]
		if pours.has(index): pours[index].kill()
		var action := bottle.create_tween()
		pours[index] = action
		bottle.texture = empty if filling else full
		if index > first: action.tween_interval(0.13*(index-first))
		for step in water_frames.size():
			var frame := water_frames[step if filling else water_frames.size()-1-step]
			action.tween_callback(bottle.set.bind("texture",frame))
			action.tween_interval(0.065)
		action.tween_callback(finish_pour.bind(index))

func finish_pour(index: int) -> void:
	pours.erase(index)
	h.sync_bottles()

# ---------- Radio ----------

func radio_tune() -> void:
	var a: Node3D = h.survival.gear.area_for("Radio")
	if a == null: return
	var l := OmniLight3D.new()
	l.position = a.global_position + Vector3(-0.05,0.02,0.12)
	l.light_color = Color("ffcf7a")
	l.omni_range = 0.65
	l.light_specular = 0.12
	l.light_energy = 0.0
	h.world.add_child(l)
	var t := tw()
	for i in 10:
		t.tween_property(l,"light_energy",0.30+0.20*sin(i*2.7),0.08)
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

# ---------- v65: using an item ----------
# The thing comes up off its shelf toward you, does its job (a flare burns
# red, the camera flashes, a whistle shrieks), then goes back where it lives.
# The camper layout never changes: only the item you use moves, and only
# for a moment.

func item_sprite(item: String) -> Sprite3D:
	var area: Node3D = h.survival.gear.area_for(item)
	if area == null: return null
	for c in area.get_children():
		if c is Sprite3D: return c
	return null

func use_item(item: String) -> void:
	if item in ["Bucket","Pot"]: return  # they have their own walk out into the rain
	if has_model(item):
		h.animation_busy = true
		var cam_at: Vector3 = h.camera.global_position - h.camera.global_transform.basis.z*0.6
		# v70d (Agge): at night the thing goes to where the trouble is: the flare
		# to the window, the crowbar to the door, the light to the curtains.
		var spot := night_spot()
		if spot != Vector3.INF and item in AT_THE_EVENT:
			if not item in ["Hatchet","Crowbar","Pocketknife","Hand saw","Flare","Matches","Storm lighter","Lighter","Binoculars","Fishing rod"]:
				item_effect(item,null,spot)
			await held_use(item,1,spot)
			h.animation_busy = false
			return
		# Sound and light that have no motion of their own still play.
		if not item in ["Hatchet","Crowbar","Pocketknife","Hand saw","Flare","Matches","Storm lighter","Lighter","Binoculars","Fishing rod"]:
			item_effect(item,null,cam_at)
		await held_use(item)
		h.animation_busy = false
		return
	var spr := item_sprite(item)
	var cam: Camera3D = h.camera
	h.animation_busy = true
	var home := Transform3D()
	var was_top := false
	if spr != null:
		home = spr.transform
		was_top = spr.top_level
		var start := spr.global_transform
		spr.top_level = true
		spr.global_transform = start
		var b := cam.global_transform.basis
		var target := cam.global_position - b.z*0.95 - b.y*0.2 + b.x*0.18
		var t := tw()
		t.tween_property(spr,"global_position",target,0.38).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		await t.finished
	var at: Vector3 = spr.global_position if spr != null else cam.global_position - cam.global_transform.basis.z*0.6
	await item_effect(item,spr,at)
	if spr != null and is_instance_valid(spr):
		var back: Transform3D = (spr.get_parent() as Node3D).global_transform * home
		var t2 := tw()
		t2.tween_property(spr,"global_position",back.origin,0.32).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		await t2.finished
		spr.top_level = was_top
		spr.transform = home
	h.animation_busy = false

func wait(sec: float) -> void:
	await h.get_tree().create_timer(sec).timeout

func fx(kind: String, db := -4.0, pitch := 1.0) -> void:
	if h.sound != null: h.sound.play_fx(kind,db,pitch)

func screen_flash(color: Color, peak: float, time: float) -> void:
	if h.pause_menu != null and not h.pause_menu.flashes: return
	var layer := CanvasLayer.new()
	layer.layer = 6
	h.add_child(layer)
	var r := ColorRect.new()
	r.color = Color(color.r,color.g,color.b,peak)
	r.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(r)
	var t := tw()
	t.tween_property(r,"color:a",0.0,time)
	t.tween_callback(layer.queue_free)

func item_effect(item: String, spr: Sprite3D, at: Vector3) -> void:
	match item:
		"Flare":
			fx("hiss",-2.0)
			sparks(at,"ff5030",40)
			flame_light(at,"ff3a22",7.0,2.4)
			screen_flash(Color(0.9,0.15,0.05),0.35,1.2)
			await wait(1.4)
		"Disposable camera":
			fx("shutter",0.0)
			await wait(0.15)
			screen_flash(Color.WHITE,1.0,0.55)
			await wait(0.7)
		"Flashlight", "Headlamp":
			if h.flashlight != null: flashlight_on()
			fx("shutter",-14.0,0.6)
			await wait(1.3)
		"Lantern":
			flame_light(at,"ffcf7a",3.0,1.6)
			await wait(1.0)
		"Lightsticks":
			fx("shutter",-16.0,0.4)
			flame_light(at,"58ff7a",3.0,2.5)
			await wait(1.0)
		"Whistle":
			fx("whistle",-3.0)
			if spr != null: shake_node(spr,0.01,6)
			await wait(1.3)
		"Radio", "Walkie-talkie", "Cassette player":
			fx("bell",-4.0)
			if item == "Radio": radio_tune()
			else: flame_light(at,"ffcf7a",1.0,1.2)
			await wait(1.4)
		"Crowbar", "Hatchet", "Pocketknife", "Hand saw", "Baseball bat":
			if spr != null:
				var t := tw()
				t.tween_property(spr,"rotation_degrees:z",spr.rotation_degrees.z+65.0,0.09)
				t.tween_property(spr,"rotation_degrees:z",spr.rotation_degrees.z,0.25)
				t.tween_property(spr,"rotation_degrees:z",spr.rotation_degrees.z+65.0,0.09)
				t.tween_property(spr,"rotation_degrees:z",spr.rotation_degrees.z,0.25)
			await wait(0.1)
			thud()
			rattle(0.05)
			await wait(0.35)
			thud()
			rattle(0.04)
			await wait(0.4)
		"Matches", "Lighter", "Fire steel":
			fx("strike",-4.0)
			if item == "Fire steel": sparks(at,"ffd27a",28)
			else: sparks(at,"ffb24a",8)
			flame_light(at,"ffae5a",2.4,1.0)
			await wait(1.0)
		"Rope", "Paracord", "Tape", "Duct tape":
			fx("tear",-4.0)
			if spr != null: shake_node(spr,0.02,4)
			await wait(0.8)
		"Binoculars":
			screen_flash(Color(0,0,0),0.6,0.8)
			await wait(0.9)
		_:
			sparks(at,"fff4c8",10)
			await wait(0.6)

func shake_node(n: Node3D, amount: float, times: int) -> void:
	var base := n.position
	var t := tw()
	for i in times:
		t.tween_property(n,"position",base+Vector3(randf_range(-amount,amount),randf_range(-amount,amount),0),0.04)
	t.tween_property(n,"position",base,0.04)

# Food (or meat for the animal) goes out the door: it opens a crack, a
# creak, a soft thump outside, and it shuts again.
func throw_out() -> void:
	h.animation_busy = true
	var hinge: Node3D = h.get_meta("side_door") if h.has_meta("side_door") else null
	if h.sound != null: h.sound.sfx("creak",-6.0)
	if hinge != null:
		var rest := hinge.rotation_degrees
		var t := tw()
		t.tween_property(hinge,"rotation_degrees",rest+Vector3(0,24,0),0.35).set_trans(Tween.TRANS_SINE)
		t.tween_interval(0.45)
		t.tween_callback(func(): fx("thump",-12.0,1.4))
		t.tween_property(hinge,"rotation_degrees",rest,0.2)
		t.tween_callback(func():
			thud()
			rattle(0.02))
		await t.finished
	else:
		await wait(0.8)
	h.animation_busy = false

# v66: a daytime use, without holding the game up: the thing hops up off its
# shelf a little, does its effect, and settles.
func flourish(item: String) -> void:
	if has_model(item):
		held_use(item)
		return
	var spr := item_sprite(item)
	if spr == null: return
	var base := spr.position
	var t := tw()
	t.tween_property(spr,"position",base+Vector3(0,0.06,0),0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.tween_property(spr,"position",base,0.18).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	var at := spr.global_position
	match item:
		"Flare": flame_light(at,"ff3a22",3.0,1.2)
		"Disposable camera": screen_flash(Color.WHITE,0.8,0.4)
		"Whistle": fx("whistle",-6.0)
		"Matches", "Storm lighter", "Fire steel": sparks(at,"ffb24a",10)
		"Sewing kit", "Closure strips", "Compression bandage": fx("tear",-6.0)
		"Rehydration salts", "Water tablets": fx("pour",-8.0)
		"Cassette player", "Radio", "Walkie-talkie": fx("bell",-10.0)
		_: sparks(at+Vector3(0,0.05,0),"fff4c8",6)

# Food out of the fridge: a copy of the tin comes up toward you and is gone.
func lift_away(node: Node3D) -> void:
	if node == null: return
	var copy: Node3D = node.duplicate()
	h.world.add_child(copy)
	copy.global_transform = node.global_transform
	var cam: Camera3D = h.camera
	var target := cam.global_position - cam.global_transform.basis.z*0.5 - cam.global_transform.basis.y*0.25
	fx("tear",-10.0,0.8)
	var t := tw()
	t.tween_property(copy,"global_position",target,0.35).set_trans(Tween.TRANS_QUAD)
	t.parallel().tween_property(copy,"scale",copy.scale*0.6,0.35)
	t.tween_callback(copy.queue_free)

# ---------------------------------------------------------------- floating 3D items
# Agge 2026-12-17: a used item is a small 3D model that floats up in front of
# you and does its job on its own. No hands, ever. v70b (Agge: much better):
# it flies off its own shelf in an arc, hangs in the air breathing a little,
# winds up before a blow, leaves a pale streak through the air, hits with a
# shake and chips, overshoots and settles, then flies home. The shelf sprite
# is hidden while its model is out, so the thing is never in two places.

const WM := preload("res://weapon_models.gd")
const HOLD := Vector3(0.1,-0.16,-0.55)
const SWINGS := ["Hatchet","Crowbar","Pocketknife","Hand saw","Fishing rod","Flare"]
var held_node: Node3D = null
var hover: Node3D = null
var hover_tween: Tween = null
var trail_mesh: MeshInstance3D = null
var trail_pts: Array = []
var trail_tip := Vector3.ZERO
var trail_on := false

func has_model(item: String) -> bool:
	var m: Node3D = WM.model_for(item)
	if m == null: return false
	m.free()
	return true

func cam_local(world: Vector3) -> Vector3:
	return h.camera.global_transform.affine_inverse() * world

func bezier(a: Vector3, c: Vector3, b: Vector3, k: float) -> Vector3:
	return a.lerp(c,k).lerp(c.lerp(b,k),k)

var hold_pos := HOLD

# at: a point in the world where the thing does its work (the stove, the
# fire, the branch). Without it the thing floats in front of you.
func held_use(item: String, times := 1, at := Vector3.INF, look := false) -> bool:
	if h == null or h.camera == null: return false
	if held_node != null and is_instance_valid(held_node): return false
	var model: Node3D = WM.model_for(item)
	if model == null: return false
	held_node = model
	var cam: Camera3D = h.camera
	var world := at != Vector3.INF
	# The work point sits on the line from your eye to the target, close
	# enough to read: the tool is seen right over the stove, the fire or the
	# wood it works on, at a size you can make out. The head is not turned.
	if world:
		var dir: Vector3 = at - cam.global_position
		var dist := dir.length()
		if dist > 0.01:
			at = cam.global_position + dir/dist*clampf(dist*0.55,0.55,1.25)
	# The hover node floats and breathes; the model inside it does the work.
	hover = Node3D.new()
	if world:
		h.world.add_child(hover)
		hover.global_basis = cam.global_basis
		hold_pos = at
	else:
		cam.add_child(hover)
		hold_pos = HOLD
	hover.add_child(model)
	var key := OmniLight3D.new()
	key.light_color = Color("ffe2b8")
	key.omni_range = 1.1
	key.light_energy = 0.5 if h.night else 0.9
	key.position = Vector3(-0.2,0.25,0.3)
	key.shadow_enabled = false
	hover.add_child(key)
	var upright: bool = not item in ["Binoculars","Tape","Road map","Rope"]
	# Turned side-on, so the shape of the thing reads (the axe head, the blade).
	var base_rot := Vector3(-12,-58,-8) if upright else Vector3(0,-8,0)
	var size: float = {"Binoculars":1.0,"First aid":0.85,"Road map":0.85,"Canteen":1.0,"Lantern":1.1}.get(item,1.4)
	model.rotation_degrees = base_rot
	var spr := item_sprite(item)
	var spr_was := spr != null and spr.visible
	var below := HOLD + Vector3(0.05,-0.55,0.05)
	var from: Vector3 = cam.global_transform*below if world else below
	if spr_was:
		from = spr.global_position if world else cam_local(spr.global_position)
		spr.visible = false
	# Fly in from the shelf (or from below) in an arc, small to full size.
	var lift := cam.global_basis.y*0.18 if world else Vector3(0,0.18,0.1)
	var mid := from.lerp(hold_pos,0.5) + lift
	model.scale = Vector3.ONE*size*0.55
	hover.position = from
	var fly := 0.42 + (0.18 if world else 0.0)
	var t := tw()
	t.tween_method(func(k: float): hover.position = bezier(from,mid,hold_pos,k),0.0,1.0,fly).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(model,"scale",Vector3.ONE*size,fly).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(model,"rotation_degrees",base_rot,fly).from(base_rot+Vector3(0,120,25)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await t.finished
	if not item in ["Binoculars","Road map"]: start_hover()
	for i in times:
		if not is_instance_valid(model): break
		await motion(item,model,base_rot)
	stop_hover()
	if is_instance_valid(model):
		# Settle, then fly home.
		var home := from
		if spr_was and is_instance_valid(spr): home = spr.global_position if world else cam_local(spr.global_position)
		var mid2 := hover.position.lerp(home,0.5) + lift*0.7
		var start := hover.position
		var t2 := tw()
		t2.tween_method(func(k: float): hover.position = bezier(start,mid2,home,k),0.0,1.0,0.36).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
		t2.parallel().tween_property(model,"scale",Vector3.ONE*size*0.5,0.36).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		t2.parallel().tween_property(key,"light_energy",0.0,0.36)
		await t2.finished
	if is_instance_valid(hover): hover.queue_free()
	hover = null
	held_node = null
	if spr_was and is_instance_valid(spr): spr.visible = true
	return true

const AT_THE_EVENT := ["Flare","Flashlight","Lantern","Crowbar","Hatchet","Pocketknife","Hand saw","Rope","Tape","Duct tape","Binoculars"]
func night_spot() -> Vector3:
	if h.survival == null or not h.night or h.nightfx == null: return Vector3.INF
	var where: String = h.nightfx.EVENT_FOCUS.get(str(h.survival.current_event),"")
	if where == "" or not h.nightfx.FOCUS.has(where): return Vector3.INF
	var p: Vector3 = h.nightfx.FOCUS[where][1]
	var w: Node3D = h.world
	return w.global_transform*p if w != null else p

# Which model lights a fire, from gear.last_fire.
func fire_item(what: String) -> String:
	return {"match":"Matches","lighter":"Storm lighter"}.get(what,"")

func start_hover() -> void:
	if hover == null: return
	hover_tween = tw().set_loops()
	hover_tween.tween_property(hover,"position:y",hold_pos.y+0.012,0.9).set_trans(Tween.TRANS_SINE)
	hover_tween.parallel().tween_property(hover,"rotation_degrees:z",2.0,0.9).set_trans(Tween.TRANS_SINE)
	hover_tween.tween_property(hover,"position:y",hold_pos.y-0.008,0.9).set_trans(Tween.TRANS_SINE)
	hover_tween.parallel().tween_property(hover,"rotation_degrees:z",-1.5,0.9).set_trans(Tween.TRANS_SINE)

func stop_hover() -> void:
	if hover_tween != null and hover_tween.is_valid(): hover_tween.kill()
	hover_tween = null

# A pale streak behind the edge while it moves fast.
func trail_start(m: Node3D, tip: Vector3) -> void:
	trail_stop()
	trail_tip = tip
	trail_pts.clear()
	trail_mesh = MeshInstance3D.new()
	trail_mesh.mesh = ImmediateMesh.new()
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.vertex_color_use_as_albedo = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	trail_mesh.material_override = mat
	trail_mesh.top_level = true
	h.camera.add_child(trail_mesh)
	trail_mesh.global_transform = Transform3D.IDENTITY
	trail_on = true
	_trail_tick(m)

func _trail_tick(m: Node3D) -> void:
	while trail_on and is_instance_valid(m) and is_instance_valid(trail_mesh):
		var a: Vector3 = m.global_transform * trail_tip
		var b: Vector3 = m.global_transform * (trail_tip*0.55)
		trail_pts.append([a,b])
		if trail_pts.size() > 9: trail_pts.pop_front()
		var im: ImmediateMesh = trail_mesh.mesh
		im.clear_surfaces()
		if trail_pts.size() >= 2:
			im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
			for i in trail_pts.size():
				var al := float(i)/trail_pts.size()*0.45
				im.surface_set_color(Color(1,0.97,0.9,al))
				im.surface_add_vertex(trail_pts[i][0])
				im.surface_set_color(Color(1,0.97,0.9,0.0))
				im.surface_add_vertex(trail_pts[i][1])
			im.surface_end()
		await h.get_tree().process_frame

func trail_stop() -> void:
	trail_on = false
	if trail_mesh != null and is_instance_valid(trail_mesh):
		var dead := trail_mesh
		h.get_tree().create_timer(0.12).timeout.connect(func(): if is_instance_valid(dead): dead.queue_free())
	trail_mesh = null

func chips(at: Vector3, color: String, count: int) -> void:
	sparks(at,color,count)

func tip_pos(model: Node3D, up := 0.2) -> Vector3:
	return model.global_transform * Vector3(0,up,0)

func impact(m: Node3D, tip: Vector3, color: String, strength := 0.035) -> void:
	thud()
	rattle(strength)
	if is_instance_valid(m): chips(m.global_transform*tip,color,14)

func motion(item: String, m: Node3D, base: Vector3) -> void:
	var t := tw()
	match item:
		"Hatchet":
			# Wind back slowly, snap down, bite, hang a beat, pull free, settle.
			t.tween_property(m,"rotation_degrees",base+Vector3(55,-8,6),0.32).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN_OUT)
			t.parallel().tween_property(m,"position",Vector3(0.02,0.05,0.04),0.32).set_trans(Tween.TRANS_SINE)
			t.tween_callback(func(): trail_start(m,Vector3(0,0.36,-0.11)); fx("swing",-14.0,1.3))
			t.tween_property(m,"rotation_degrees",base+Vector3(-95,6,-4),0.085).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			t.parallel().tween_property(m,"position",Vector3(-0.03,-0.07,-0.09),0.085)
			t.tween_callback(func(): trail_stop(); impact(m,Vector3(0,0.36,-0.11),"c8a070"); fx("chop",-6.0))
			t.tween_interval(0.14)
			t.tween_property(m,"rotation_degrees",base+Vector3(-80,4,-2),0.1)
			t.tween_property(m,"rotation_degrees",base,0.38).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			t.parallel().tween_property(m,"position",Vector3.ZERO,0.38).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		"Crowbar":
			# The claw reaches forward and bites, then it heaves in three jerks.
			t.tween_property(m,"rotation_degrees",base+Vector3(-62,0,0),0.26).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			t.parallel().tween_property(m,"position",Vector3(0,0.02,-0.14),0.26).set_trans(Tween.TRANS_SINE)
			t.tween_callback(func(): thud())
			for k in 3:
				t.tween_property(m,"rotation_degrees",base+Vector3(-62+12*(k+1),0,(10.0 if k%2==0 else -8.0)),0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
				t.parallel().tween_property(m,"position",Vector3(0,0.02+0.012*(k+1),-0.14+0.02*(k+1)),0.12)
				t.tween_callback(func(): fx("creak",-12.0,1.4+0.2*k); rattle(0.018))
				t.tween_interval(0.06)
			t.tween_callback(func(): impact(m,Vector3(0,0.72,-0.15),"8a7a6a",0.04))
			t.tween_property(m,"rotation_degrees",base,0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			t.parallel().tween_property(m,"position",Vector3.ZERO,0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		"Pocketknife":
			# The blade turns to point, draws back, two quick thrusts.
			t.tween_property(m,"rotation_degrees",base+Vector3(-80,0,0),0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			for k in 2:
				t.tween_property(m,"position",Vector3(0.01,0.0,0.05),0.12).set_trans(Tween.TRANS_SINE)
				t.tween_callback(func(): trail_start(m,Vector3(0,0.2,0)))
				t.tween_property(m,"position",Vector3(-0.03,0.02,-0.2),0.06).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
				t.tween_callback(func(): trail_stop(); fx("tear",-8.0,1.3); rattle(0.015))
				t.tween_interval(0.06)
			t.tween_property(m,"position",Vector3.ZERO,0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			t.parallel().tween_property(m,"rotation_degrees",base,0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		"Hand saw":
			# Turned flat, long strokes that get shorter, dust falling.
			t.tween_property(m,"rotation_degrees",base+Vector3(-72,0,12),0.24).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			for k in 5:
				var reach := 0.12 - k*0.012
				t.tween_property(m,"position",Vector3(0,-0.03-0.004*k,-reach),0.13).set_trans(Tween.TRANS_SINE)
				t.tween_callback(func(): chips(m.global_transform*Vector3(0,0.3,-0.03),"d8b888",5); fx("chop",-14.0,1.7))
				t.tween_property(m,"position",Vector3(0,-0.03-0.004*k,0.03),0.13).set_trans(Tween.TRANS_SINE)
			t.tween_property(m,"rotation_degrees",base,0.32).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			t.parallel().tween_property(m,"position",Vector3.ZERO,0.32)
		"Fishing rod":
			# Rod tips back over your shoulder, whips forward, the float sails, lands, the tip nods.
			var line: Node3D = m.get_node_or_null("line")
			t.tween_property(m,"rotation_degrees",base+Vector3(40,-6,0),0.34).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN_OUT)
			if line != null: t.parallel().tween_property(line,"rotation_degrees:x",-40.0,0.34)
			t.tween_callback(func(): trail_start(m,Vector3(0,1.0,0)); fx("swing",-16.0,1.6))
			t.tween_property(m,"rotation_degrees",base+Vector3(-62,4,0),0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			if line != null: t.parallel().tween_property(line,"rotation_degrees:x",70.0,0.12)
			t.tween_callback(func(): trail_stop())
			if line != null: t.tween_property(line,"scale",Vector3(1,3.5,1),0.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
			else: t.tween_interval(0.5)
			t.tween_callback(func(): fx("splash",-8.0))
			for k in 2:
				t.tween_property(m,"rotation_degrees:x",base.x-55.0,0.18).set_trans(Tween.TRANS_SINE)
				t.tween_property(m,"rotation_degrees:x",base.x-48.0,0.18).set_trans(Tween.TRANS_SINE)
			if line != null:
				t.tween_property(line,"scale",Vector3.ONE,0.3)
				t.parallel().tween_property(line,"rotation_degrees:x",0.0,0.4).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
			t.parallel().tween_property(m,"rotation_degrees",base,0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		"Flare":
			# The cap twists off and drops, the striker scrapes, it catches and burns, and it waves.
			var cap: Node3D = m.get_node_or_null("cap")
			if cap != null:
				t.tween_property(cap,"rotation_degrees:y",220.0,0.25).set_trans(Tween.TRANS_SINE)
				t.tween_property(cap,"position",Vector3(0.06,0.18,0.02),0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
				t.parallel().tween_property(cap,"rotation_degrees:z",-160.0,0.18)
				t.tween_property(cap,"position",Vector3(0.1,-0.6,0.05),0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			t.tween_callback(func():
				fx("strike",-4.0,0.7)
				fx("hiss",-4.0)
				burn(m,Vector3(0,0.24,0),2.4)
				screen_flash(Color(0.9,0.15,0.05),0.25,1.0)
				flame_light(tip_pos(m,0.25),"ff3a22",5.0,2.0))
			t.tween_property(m,"position",Vector3(0,0.14,-0.04),0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			t.tween_property(m,"rotation_degrees:z",base.z+22.0,0.28).set_trans(Tween.TRANS_SINE)
			t.parallel().tween_property(m,"position:x",0.06,0.28).set_trans(Tween.TRANS_SINE)
			t.tween_property(m,"rotation_degrees:z",base.z-18.0,0.28).set_trans(Tween.TRANS_SINE)
			t.parallel().tween_property(m,"position:x",-0.05,0.28).set_trans(Tween.TRANS_SINE)
			t.tween_property(m,"position",Vector3.ZERO,0.3)
			t.parallel().tween_property(m,"rotation_degrees",base,0.3)
		"Matches":
			var stick: Node3D = m.get_node_or_null("stick")
			t.tween_property(m,"rotation_degrees",base+Vector3(0,30,-10),0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			if stick != null:
				t.tween_property(stick,"position:y",0.12,0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
				t.tween_property(stick,"position:x",0.03,0.06)
				t.tween_property(stick,"position:x",-0.03,0.07).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
				t.tween_callback(func():
					fx("strike",-4.0)
					sparks(stick.global_position+Vector3(0,0.05,0),"ffb24a",10)
					burn(stick,Vector3(0,0.055,0),1.3,0.4)
					flame_light(stick.global_position,"ffae5a",2.0,1.2))
				t.tween_property(stick,"position",Vector3(0,0.13,0),0.2).set_trans(Tween.TRANS_SINE)
				t.tween_interval(0.8)
			t.tween_property(m,"rotation_degrees",base,0.25)
		"Storm lighter", "Lighter":
			var lid: Node3D = m.get_node_or_null("lid")
			t.tween_property(m,"rotation_degrees",base+Vector3(0,25,0),0.15)
			if lid != null: t.tween_property(lid,"rotation_degrees:z",-125.0,0.09).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			t.tween_callback(func(): fx("strike",-8.0,2.0))
			t.tween_interval(0.12)
			t.tween_callback(func():
				fx("strike",-6.0,1.4)
				sparks(tip_pos(m,0.08),"ffb24a",8)
				burn(m,Vector3(0,0.085,0),1.0,0.45)
				flame_light(tip_pos(m,0.09),"ffae5a",2.2,1.2))
			t.tween_interval(0.9)
			if lid != null: t.tween_property(lid,"rotation_degrees:z",0.0,0.08)
			t.tween_callback(func(): fx("strike",-14.0,2.4))
			t.tween_property(m,"rotation_degrees",base,0.2)
		"Binoculars":
			t.tween_property(hover,"position",Vector3(0,-0.03,-0.3),0.45).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
			t.parallel().tween_property(m,"rotation_degrees",Vector3.ZERO,0.45)
			t.tween_callback(func(): screen_flash(Color(0,0,0),0.85,1.1))
			t.tween_interval(0.9)
			for k in 2:
				t.tween_property(hover,"rotation_degrees:y",6.0 if k == 0 else -6.0,0.35).set_trans(Tween.TRANS_SINE)
			t.tween_property(hover,"rotation_degrees:y",0.0,0.2)
			t.tween_property(hover,"position",HOLD,0.35).set_trans(Tween.TRANS_SINE)
			t.parallel().tween_property(m,"rotation_degrees",base,0.35)
		"Canteen", "Water bladder":
			# Cap side to you, tilt up as if someone drinks, a slosh, back down.
			t.tween_property(m,"position",Vector3(-0.06,0.07,0.03),0.38).set_trans(Tween.TRANS_SINE)
			t.parallel().tween_property(m,"rotation_degrees",base+Vector3(80,0,8),0.38).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			t.tween_callback(func(): fx("pour",-8.0))
			for k in 3:
				t.tween_property(m,"rotation_degrees:x",base.x+92.0,0.18).set_trans(Tween.TRANS_SINE)
				t.tween_property(m,"rotation_degrees:x",base.x+80.0,0.18).set_trans(Tween.TRANS_SINE)
			t.tween_property(m,"position",Vector3.ZERO,0.32).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			t.parallel().tween_property(m,"rotation_degrees",base,0.32).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		"Medicine":
			t.tween_property(m,"rotation_degrees",base+Vector3(0,0,-35),0.2)
			for k in 5:
				t.tween_property(m,"position",Vector3(0.025,0.03,0),0.055)
				t.tween_property(m,"position",Vector3(-0.02,-0.02,0),0.055)
			t.tween_callback(func(): fx("pour",-12.0,1.6))
			t.tween_property(m,"rotation_degrees",base+Vector3(0,0,140),0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			t.tween_callback(func(): sparks(tip_pos(m,0.11),"f4f4f0",4))
			t.tween_interval(0.3)
			t.tween_property(m,"rotation_degrees",base,0.3)
			t.parallel().tween_property(m,"position",Vector3.ZERO,0.3)
		"Bandages":
			# Down to the bottom of the view, where the wound is, and round and round it.
			var tail: Node3D = m.get_node_or_null("tail")
			var c0: Vector3 = hover.position
			var wrap_at := c0 + Vector3(-0.1,-0.07,0.05)
			t.tween_property(hover,"position",wrap_at,0.3).set_trans(Tween.TRANS_SINE)
			t.parallel().tween_property(m,"rotation_degrees",base+Vector3(0,0,90),0.3)
			t.tween_callback(func(): fx("tear",-6.0))
			t.tween_method(func(a: float):
				hover.position = wrap_at + Vector3(cos(a)*0.06,sin(a)*0.025,sin(a)*0.05)
				m.rotation_degrees.x = base.x + rad_to_deg(a)*1.5,0.0,TAU*3.0,1.4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
			if tail != null: t.parallel().tween_property(tail,"scale",Vector3(1,1,3.5),1.4)
			t.tween_callback(func(): fx("tear",-4.0,0.8))
			t.tween_interval(0.15)
			if tail != null: t.tween_property(tail,"scale",Vector3.ONE,0.2)
			t.parallel().tween_property(hover,"position",c0,0.3)
			t.parallel().tween_property(m,"rotation_degrees",base,0.3)
		"First aid":
			var lid2: Node3D = m.get_node_or_null("lid")
			# Down into your lap, tipped toward you, and open.
			t.tween_property(m,"position",Vector3(0.0,-0.1,0.06),0.3).set_trans(Tween.TRANS_SINE)
			t.parallel().tween_property(m,"rotation_degrees",base+Vector3(35,0,0),0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			t.tween_callback(func(): fx("knock",-14.0,2.0))
			if lid2 != null: t.tween_property(lid2,"rotation_degrees:x",-115.0,0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			t.tween_callback(func(): fx("tear",-8.0); sparks(tip_pos(m,0.13),"f4f0e8",6))
			t.tween_interval(0.7)
			if lid2 != null: t.tween_property(lid2,"rotation_degrees:x",0.0,0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			t.tween_callback(func(): thud())
			t.tween_property(m,"rotation_degrees",base,0.25)
			t.parallel().tween_property(m,"position",Vector3.ZERO,0.25)
		"Tape", "Duct tape":
			t.tween_property(m,"rotation_degrees:z",base.z+200.0,0.4).set_trans(Tween.TRANS_SINE)
			t.parallel().tween_property(m,"position",Vector3(0.0,0.03,-0.05),0.4)
			t.tween_callback(func(): fx("tear",-4.0))
			t.tween_property(m,"position",Vector3(0.05,0.02,-0.05),0.08)
			t.tween_property(m,"position",Vector3.ZERO,0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			t.parallel().tween_property(m,"rotation_degrees",base,0.3)
		"Rope_old", "Snare_old":
			t.tween_property(m,"rotation_degrees:y",base.y+540.0,0.9).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
			t.parallel().tween_property(m,"position:y",0.07,0.45).set_trans(Tween.TRANS_SINE)
			t.tween_callback(func(): fx("tear",-10.0,0.7))
			t.tween_property(m,"position:y",0.0,0.3).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
		"Water filter":
			# Down into the water, up, squeezed in pulses, clean drops falling.
			t.tween_property(m,"position",Vector3(0,-0.16,0.02),0.3).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
			t.tween_callback(func(): fx("splash",-10.0,1.4))
			t.tween_interval(0.35)
			t.tween_property(m,"position",Vector3(0,0.02,0),0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			for k in 3:
				t.tween_property(m,"scale",m.scale*Vector3(1.12,0.82,1.12),0.12).set_trans(Tween.TRANS_QUAD)
				t.tween_callback(func(): sparks(tip_pos(m,-0.01),"9ad0e8",5); fx("pour",-16.0,1.8))
				t.tween_property(m,"scale",m.scale,0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			t.tween_property(m,"position",Vector3.ZERO,0.2)
		"Water tablets":
			# A thumbless push: the bubble pops, a tablet drops into the water below and fizzes.
			var pill: Node3D = m.get_node_or_null("pill")
			t.tween_property(m,"rotation_degrees",base+Vector3(0,50,0),0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			if pill != null:
				t.tween_property(pill,"position:z",-0.02,0.08).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
				t.tween_callback(func(): fx("tear",-10.0,2.0))
				t.tween_property(pill,"position",Vector3(-0.017,-0.25,-0.05),0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
				t.parallel().tween_property(pill,"rotation_degrees",Vector3(260,40,0),0.45)
				t.tween_callback(func(): fx("bell",-14.0,2.4); sparks(pill.global_position,"f0f8ff",10))
				t.tween_interval(0.25)
				t.tween_callback(func(): pill.visible = false)
			t.tween_property(m,"rotation_degrees",base,0.25)
		"Batteries":
			# Up, a turn so the ends line up, and down one after the other into the torch: click, light.
			var b0: Node3D = m.get_node_or_null("b0")
			var b1: Node3D = m.get_node_or_null("b1")
			t.tween_property(m,"position",Vector3(0,0.05,0),0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			if b0 != null and b1 != null:
				t.tween_property(b0,"rotation_degrees:z",180.0,0.25)
				t.parallel().tween_property(b1,"rotation_degrees:z",-180.0,0.25)
				t.tween_property(b0,"position",Vector3(0,0.06,0),0.15)
				t.parallel().tween_property(b1,"position",Vector3(0,0.12,0),0.15)
				t.tween_property(b0,"position",Vector3(0,-0.3,0),0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
				t.tween_callback(func(): fx("knock",-12.0,2.2); b0.visible = false)
				t.tween_property(b1,"position",Vector3(0,-0.3,0),0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
				t.tween_callback(func(): fx("knock",-12.0,2.4); b1.visible = false)
			t.tween_callback(func(): fx("shutter",-12.0,0.8); flame_light(tip_pos(m,0.0),"fff0c8",2.0,0.8))
			t.tween_interval(0.5)
		"Patch kit":
			# The lid flips, a patch lifts out, turns over, slaps down and is rubbed flat.
			var lid3: Node3D = m.get_node_or_null("lid")
			var patch: Node3D = m.get_node_or_null("patch")
			t.tween_property(m,"rotation_degrees",base+Vector3(30,40,0),0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			if lid3 != null: t.tween_property(lid3,"rotation_degrees:x",-120.0,0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			t.tween_callback(func(): fx("knock",-14.0,2.6))
			if patch != null:
				t.tween_property(patch,"position",Vector3(-0.02,0.12,-0.02),0.25).set_trans(Tween.TRANS_SINE)
				t.parallel().tween_property(patch,"rotation_degrees:x",180.0,0.25)
				t.tween_property(patch,"position",Vector3(-0.02,0.12,-0.12),0.1).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
				t.tween_callback(func(): thud(); rattle(0.015))
				for k in 3:
					t.tween_property(patch,"position:x",0.01,0.08)
					t.tween_property(patch,"position:x",-0.04,0.08)
				t.tween_callback(func(): fx("tear",-14.0,1.6))
				t.tween_interval(0.2)
				t.tween_callback(func(): patch.visible = false)
			if lid3 != null: t.tween_property(lid3,"rotation_degrees:x",0.0,0.15)
			t.tween_callback(func(): fx("knock",-12.0,2.0))
			t.tween_property(m,"rotation_degrees",base,0.25)
		"Jumper cables":
			# The clamps bite twice, then touch: a crack of sparks.
			var c0: Node3D = m.get_node_or_null("c0")
			var c1: Node3D = m.get_node_or_null("c1")
			if c0 != null and c1 != null:
				var j0: Node3D = c0.get_node("jaw")
				var j1: Node3D = c1.get_node("jaw")
				for k in 2:
					t.tween_property(j0,"rotation_degrees:x",-40.0,0.1)
					t.parallel().tween_property(j1,"rotation_degrees:x",-40.0,0.1)
					t.tween_property(j0,"rotation_degrees:x",0.0,0.06).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
					t.parallel().tween_property(j1,"rotation_degrees:x",0.0,0.06).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
					t.tween_callback(func(): fx("knock",-14.0,2.8))
				t.tween_property(c0,"position:x",-0.004,0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
				t.parallel().tween_property(c1,"position:x",0.004,0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
				t.tween_callback(func():
					fx("strike",-2.0,2.2)
					sparks(c0.global_position+c0.global_basis.y*0.13,"bfe4ff",26)
					flame_light(c0.global_position+c0.global_basis.y*0.13,"a8d8ff",3.0,0.4)
					rattle(0.02))
				t.tween_property(c0,"position:x",-0.035,0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
				t.parallel().tween_property(c1,"position:x",0.035,0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		"Snare":
			# The noose is pulled: it snaps shut with a jerk, then is opened again.
			var loop: Node3D = m.get_node_or_null("loop")
			t.tween_property(m,"rotation_degrees",base+Vector3(0,45,0),0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			if loop != null:
				t.tween_property(loop,"scale",Vector3(1,0.35,0.35),0.07).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
				t.parallel().tween_property(m,"position:y",0.04,0.07)
				t.tween_callback(func(): fx("strike",-8.0,2.6); rattle(0.015))
				t.tween_property(m,"position:y",0.0,0.25).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
				t.tween_interval(0.25)
				t.tween_property(loop,"scale",Vector3.ONE,0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			t.tween_property(m,"rotation_degrees",base,0.25)
		"Rope":
			# The loose end flies out, whips round and a knot is yanked tight.
			var end: Node3D = m.get_node_or_null("end")
			if end != null:
				t.tween_property(end,"rotation_degrees",Vector3(0,0,140),0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
				t.parallel().tween_property(end,"scale",Vector3(1,2.0,1),0.3)
				t.tween_property(end,"rotation_degrees",Vector3(0,0,-70),0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
				t.tween_callback(func(): fx("swing",-14.0,1.8))
				t.tween_property(end,"rotation_degrees",Vector3(0,0,20),0.2)
			t.tween_property(m,"position",Vector3(0,0.03,0.03),0.06)
			t.tween_callback(func(): fx("tear",-6.0,0.7); rattle(0.012))
			t.tween_property(m,"position",Vector3.ZERO,0.25).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
			if end != null:
				t.tween_property(end,"rotation_degrees",Vector3.ZERO,0.25)
				t.parallel().tween_property(end,"scale",Vector3.ONE,0.25)
		"Road map":
			m.scale = Vector3(0.3,1,1)*0.85
			t.tween_property(m,"scale",Vector3.ONE*0.85,0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			t.parallel().tween_property(hover,"position",Vector3(-0.0,-0.12,-0.55),0.45).set_trans(Tween.TRANS_SINE)
			t.tween_callback(func(): fx("tear",-12.0,0.6))
			for k in 2:
				t.tween_property(hover,"rotation_degrees:x",4.0 if k == 0 else -3.0,0.5).set_trans(Tween.TRANS_SINE)
			t.tween_property(m,"scale",Vector3(0.3,1,1)*0.85,0.3)
			t.parallel().tween_property(hover,"position",HOLD,0.3)
			t.parallel().tween_property(hover,"rotation_degrees:x",0.0,0.3)
		"Lantern":
			t.tween_property(m,"position:y",0.09,0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			t.tween_callback(func(): fx("strike",-10.0,1.2); flame_light(tip_pos(m,0.09),"ffcf7a",3.0,1.6))
			for k in 2:
				t.tween_property(m,"rotation_degrees:z",base.z+8.0,0.35).set_trans(Tween.TRANS_SINE)
				t.tween_property(m,"rotation_degrees:z",base.z-6.0,0.35).set_trans(Tween.TRANS_SINE)
			t.tween_property(m,"position:y",0.0,0.3)
			t.parallel().tween_property(m,"rotation_degrees",base,0.3)
		"Flashlight":
			t.tween_property(m,"rotation_degrees",base+Vector3(-72,0,0),0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			t.tween_callback(func():
				fx("shutter",-14.0,0.6)
				flame_light(tip_pos(m,0.22),"fff0c8",2.5,1.0))
			for k in 2:
				t.tween_property(m,"rotation_degrees:y",base.y+14.0,0.3).set_trans(Tween.TRANS_SINE)
				t.tween_property(m,"rotation_degrees:y",base.y-10.0,0.3).set_trans(Tween.TRANS_SINE)
			t.tween_property(m,"rotation_degrees",base,0.25)
		_:
			t.tween_property(m,"rotation_degrees",base+Vector3(10,40,0),0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			t.tween_callback(func(): sparks(tip_pos(m,0.08),"fff4c8",6))
			t.tween_property(m,"rotation_degrees",base,0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await t.finished
	trail_stop()

# Flame and smoke on a node for a while (flare, match, lighter).
func burn(node: Node3D, at: Vector3, seconds: float, size := 1.0) -> void:
	if not is_instance_valid(node): return
	var p := CPUParticles3D.new()
	p.position = at
	p.amount = int(24*size)+6
	p.lifetime = 0.35
	p.direction = Vector3(0,1,0)
	p.spread = 18.0
	p.initial_velocity_min = 0.15*size
	p.initial_velocity_max = 0.4*size
	p.gravity = Vector3(0,0.6,0)
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.2
	var mesh := QuadMesh.new()
	mesh.size = Vector2.ONE*0.018*size
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mesh.material = m
	p.mesh = mesh
	var g := Gradient.new()
	g.set_color(0,Color("fff2b0"))
	g.set_color(1,Color(0.9,0.2,0.05,0.0))
	g.add_point(0.4,Color("ff6a2a"))
	p.color_ramp = g
	node.add_child(p)
	p.emitting = true
	# Timers live on the particles, so nothing calls into them once they're gone.
	var stop := Timer.new()
	stop.one_shot = true
	stop.wait_time = seconds
	p.add_child(stop)
	stop.timeout.connect(p.set_emitting.bind(false))
	var gone := Timer.new()
	gone.one_shot = true
	gone.wait_time = seconds+0.5
	p.add_child(gone)
	gone.timeout.connect(p.queue_free)
	stop.start()
	gone.start()

# A fight at night: whatever you grabbed swings on its own, or nothing at all.
func fight(weapon: String) -> void:
	if weapon == "":
		thud()
		rattle(0.06)
		return
	held_use(weapon,2)
