extends Node
# Still Here v50: the jumpscares use real 3D figures now, built from the same
# angular zombie model as the house (zombie_model.gd), instead of flat
# sprites. A cold flash lights them for a moment, the hands slam the glass,
# the jaw drops, the head twitches. The peephole renders the head in its own
# little world and shows it through the fisheye.
# v87: the figures are the fourteen dead from undead.gd; the angular model is
# only the fallback when their files are missing.

var h
var rng := RandomNumberGenerator.new()
var holder: Node3D

func setup(host) -> void:
	h = host
	rng.randomize()

# ---- the kit zombie_model.gd builds with (same as house_phase's helpers) ----

func bx(at: Vector3, size: Vector3, mat: Material, parent: Node3D = null) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	node.mesh = mesh
	node.material_override = mat
	node.position = at
	(parent if parent != null else holder).add_child(node)
	return node

func cyl(at: Vector3, radius: float, height: float, mat: Material, rot: Vector3 = Vector3.ZERO, top: float = -1.0) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius if top < 0 else top
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = 14
	node.mesh = mesh
	node.material_override = mat
	node.position = at
	node.rotation_degrees = rot
	holder.add_child(node)
	return node

func flat(hex: String) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(hex)
	mat.roughness = 0.9
	return mat

func figure(parent: Node) -> Dictionary:
	holder = Node3D.new()
	parent.add_child(holder)
	if preload("res://undead.gd").available():
		var made: Dictionary = preload("res://undead.gd").make(rng)
		holder.add_child(made.root)
		made["holder"] = holder
		made.body.shade(Color(0.5,0.51,0.54))
		return made
	var model = preload("res://zombie_model.gd").new(self)
	var parts: Dictionary = model.build(rng.randi_range(0,2))
	holder.add_child(parts.root)
	parts["holder"] = holder
	darken(holder,0.5)
	return parts

# Out there it is night: the figure should be a dim shape until the flash.
func darken(node: Node, k: float) -> void:
	for c in node.get_children():
		if c.has_method("shade"):
			c.shade(Color(k,k*1.02,k*1.08))
			return
	for c in node.get_children():
		if c is MeshInstance3D and c.material_override is StandardMaterial3D:
			var m: StandardMaterial3D = c.material_override.duplicate()
			if m.shading_mode != BaseMaterial3D.SHADING_MODE_UNSHADED:
				m.albedo_color = Color(m.albedo_color.r*k,m.albedo_color.g*k*1.02,m.albedo_color.b*k*1.08)
			c.material_override = m
		darken(c,k)

# Hands flat on the glass either side of the face, jaw open, head cocked.
func pose_at_glass(p: Dictionary, reach: float) -> void:
	if p.has("body"):
		if reach >= 60: p.body.press()
		elif reach >= 30: p.body.play("Listen",0.0)
		else: p.body.play("Idle",0.0)
		p.head.rotation_degrees.z = rng.randf_range(-14,14)
		return
	p.arm_l.rotation_degrees = Vector3(reach*0.62,0,-28)
	p.arm_r.rotation_degrees = Vector3(reach*0.66,0,26)
	p.fore_l.rotation_degrees = Vector3(reach*0.7,0,10)
	p.fore_r.rotation_degrees = Vector3(reach*0.64,0,-10)
	p.jaw.rotation_degrees.x = 24
	p.head.rotation_degrees = Vector3(-6,0,rng.randf_range(-14,14))

# Where a figure stands so that its palms meet a pane and its face fills it,
# however tall it was. toward = the way it looks, +1 or -1 along z.
func at_pane(p: Dictionary, spot: Vector3, eye_y: float, pane_z: float, toward: float) -> Vector3:
	if not p.has("body"): return spot
	var size: float = p.holder.scale.y
	var far: float = p.body.press_reach()*p.holder.scale.z
	var eye: Vector3 = p.holder.global_transform.affine_inverse()*p.body.eye()
	# Facing +z it is turned around, so its own left is ours.
	return Vector3(spot.x+eye.x*p.holder.scale.x*toward,eye_y-eye.y*size,pane_z-toward*far)

func flash(parent: Node3D, at: Vector3, color: Color) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.light_color = color
	l.omni_range = 2.4
	l.light_energy = 0.0
	l.position = at
	parent.add_child(l)
	return l

# ---- v54: what makes a scare land ----
# Quiet first (the crickets stop, a breath on the other side of the wall),
# then everything at once: a white flash over the whole screen, the camera
# punched in, a slam and a shriek on top of the sting, a hard shake.
# Afterwards the glass keeps the hand prints until morning, so you see them
# every time you look that way.

var marks: Array = []

func screen_flash(color: Color, hold: float = 0.05) -> void:
	if h.pause_menu != null and not h.pause_menu.flashes: return
	var layer := CanvasLayer.new()
	layer.layer = 40
	h.add_child(layer)
	var r := ColorRect.new()
	r.color = color
	r.size = Vector2(1280,720)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(r)
	var t: Tween = h.create_tween()
	t.tween_interval(hold)
	t.tween_property(r,"color:a",0.0,0.22)
	t.tween_callback(layer.queue_free)

func punch(strength: float = 1.0) -> void:
	var cam: Camera3D = h.camera
	var fov0: float = cam.fov
	var t: Tween = h.create_tween()
	t.tween_property(cam,"fov",fov0 - 11.0*strength,0.05)
	t.tween_property(cam,"fov",fov0,0.45).set_trans(Tween.TRANS_SINE)
	h.anims.rattle(0.12*strength)
	if h.get("pov") != null: h.pov.flinch()

# v0.90 (Agge: "for predictable"): they all used to end in the same white flash,
# the same slam and the same scream, so after two of them you were waiting for
# it. Now each has only the sound it would make itself.
#   glass   weight against a pane       metal  weight against the door
#   breath  no blow at all, only air, much too near
#   none    nothing. The picture is enough.
func hit(strength: float = 1.0, what := "glass", where := "rear") -> void:
	h.sound.pulse = 1.0
	# "Fewer sudden scares": you still see it, but nothing goes off in your ear.
	if h.pause_menu != null and h.pause_menu.gentle:
		h.sound.put("creak",where,-8.0,0.7)
		return
	match what:
		"glass":
			h.sound.put("slam",where,2.0,1.15)
			h.sound.put("glass",where,-7.0,0.8)
			if rng.randf() < 0.3: screen_flash(Color(0.86,0.92,0.95,0.30*strength))
		"metal":
			h.sound.put("slam","door",3.0,0.8)
		"wall":
			h.sound.put("slam",where,2.0,0.7)
			h.sound.put("scrape",where,-6.0,0.6)
		"scream":
			h.sound.slam()
			h.sound.shriek()
		"breath":
			h.sound.put("breath",h.camera.global_position+Vector3(0.35,0,-0.1),5.0,0.75,"Close")
	if what in ["breath","none"]:
		if h.get("pov") != null: h.pov.shake(0.35*strength,0.03)
	else: punch(strength)

# v0.90: no recipe. Sometimes there is no warning at all, sometimes a long
# quiet, sometimes a sound from quite another place. Nothing ever tells you
# that it is about to happen, because the same things happen when it isn't.
var last_lead := ""
func lead_in(place := "rear") -> void:
	var ways := ["bare","long","wrong place","still","small"].filter(func(w): return w != last_lead)
	last_lead = ways[rng.randi()%ways.size()]
	match last_lead:
		"bare": await wait(rng.randf_range(0.5,1.4))
		"long": await wait(rng.randf_range(5.0,9.5))
		"wrong place":
			await wait(rng.randf_range(0.8,2.0))
			h.sound.put("creak",["roof","floor","bench"][rng.randi()%3],-9.0,0.8)
			await wait(rng.randf_range(1.0,3.6))
		"still":
			h.sound.home(0.0)
			await wait(rng.randf_range(2.5,6.0))
			h.sound.home(1.0)
		"small":
			await wait(rng.randf_range(1.2,2.8))
			if h.get("pets") != null: h.pets.notice(h.pets.PLACES[place],1,place)
			await wait(rng.randf_range(0.6,2.4))

# Hands on the glass, one after another, and nobody there.
func patter(spots: Array, facing: float) -> void:
	for i in spots.size():
		mark(spots[i],facing,i%2 == 1)
		h.sound.play_fx("pat",-9.0+i*1.5,rng.randf_range(0.8,1.0))
		h.anims.rattle(0.006+0.004*i)
		await h.get_tree().create_timer(maxf(0.12,0.75-i*0.13)).timeout

# A dark smeared hand on the glass; the fingers drag down a little.
var print_tex: ImageTexture
func hand_texture() -> ImageTexture:
	if print_tex != null: return print_tex
	var img := Image.create(32,40,false,Image.FORMAT_RGBA8)
	img.fill(Color(0,0,0,0))
	var ink := Color(0.2,0.08,0.06,0.92)
	for y in range(18,34):
		for x in range(7,25):
			var dx := (x-16.0)/9.0
			var dy := (y-26.0)/8.5
			if dx*dx+dy*dy < 1.0 and randf() > 0.12: img.set_pixel(x,y,ink)
	for f in [[8,10],[12,4],[17,3],[22,7]]:
		for y in range(f[1],20):
			for x in range(f[0],f[0]+3):
				if randf() > 0.15: img.set_pixel(x,y,ink)
	for x in range(25,28):
		for y in range(20,27): img.set_pixel(x,y,ink)
	# Drags and drips under the palm.
	for d in [[10,34,39],[15,33,40],[20,34,38]]:
		for y in range(d[1],d[2]): img.set_pixel(d[0],y,Color(ink.r,ink.g,ink.b,ink.a*0.8))
	print_tex = ImageTexture.create_from_image(img)
	return print_tex

func mark(at: Vector3, facing: float, flip: bool) -> void:
	var sp := Sprite3D.new()
	# v62: Codex' two hand prints when the file is there.
	if ResourceLoader.exists("res://art/handprints_glass.png"):
		sp.texture = load("res://art/handprints_glass.png")
		sp.pixel_size = 0.42/sp.texture.get_width()
	else:
		sp.texture = hand_texture()
		sp.pixel_size = 0.0075
	sp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	sp.shaded = false
	sp.flip_h = flip
	sp.position = at
	sp.rotation_degrees = Vector3(0,facing,rng.randf_range(-12,12))
	h.world.add_child(sp)
	marks.append(sp)

func clear_marks() -> void:
	for m in marks:
		if is_instance_valid(m): m.queue_free()
	marks.clear()


# v89: the night itself takes you to a window or to the door. No click, and
# no card: this is what a quiet night can be from day three. The director
# decides how often (survival.start_night), and always with days in between.
#   rear   something at the back glass. You get up and look. (rear, above)
#   lens   a small knock. You put your eye to the hole. (main.jump_peephole)
#   dark   the lantern goes out by itself. (blackout)
# The view is cut in a blink, never moved, so it also works for people who
# have turned "Camera shake" off.
var seeing := ""
func at(view: String) -> bool:
	return seeing == view or h.detail_mode == view

func wait(seconds: float) -> void:
	await h.get_tree().create_timer(seconds).timeout

func night(which := "") -> void:
	var open: Array = WAYS.keys().filter(func(k): return left(k))
	if open.is_empty() and which == "": return
	var what: String = which if which != "" else open[rng.randi()%open.size()]
	var cam: Camera3D = h.camera
	var home: Transform3D = cam.transform
	var fov: float = cam.fov
	h.nightfx.release()
	h.animation_busy = true
	h.stage.cinematic = true
	match what:
		"rear":
			h.sound.play_fx("scrape",-9.0,0.7)
			h.pets.notice(h.pets.PLACES["rear"],2,"rear")
			await wait(1.4)
			await turn_to(Vector3(0.2,1.85,-4.43),34.0,1.3)
			await wait(0.6)
			if await ask([["look","Pull the curtain aside"],["","Stay down"]],10.0) == "":
				await hidden("rear","scrape")
				await settle(home,fov)
				return
			await wait(0.4)
			await h.odd.eyes(true,0.30)
			h.sound.yours("creak",-14.0,0.9)
			h.set_rear_curtains(true)
			await wait(0.9)
			cam.transform = Transform3D(Basis.from_euler(Vector3(deg_to_rad(-1),0,0)),Vector3(0,1.94,-3.67))
			cam.fov = 49
			seeing = "rear"
			await h.odd.eyes(false,0.35)
			await rear()
			await wait(1.2)
			await h.odd.eyes(true,0.5)
			seeing = ""
			h.set_rear_curtains(false)
			h.survival.night_notes.append(["Something was at the back window. It left its hands on the glass.","I looked out of the back window last night. I won't do that again."][rng.randi()%2])
		"lens":
			h.sound.play_fx("knock",-15.0,0.85)
			h.pets.notice(h.pets.PLACES["door"],2,"door")
			await wait(1.6)
			await turn_to(Vector3(1.9,1.35,1.15),44.0,1.0)
			await wait(1.5)
			h.sound.play_fx("knock",-9.0,0.7)
			await wait(0.6)
			if await ask([["look","Put your eye to the peephole"],["","Stay down"]],10.0) == "":
				await hidden("door","rap")
				await settle(home,fov)
				return
			await wait(0.4)
			await h.odd.eyes(true,0.30)
			h.sound.yours("creak",-14.0,0.9)
			await wait(0.8)
			cam.transform = home
			h.guest.clear()
			h.guest.picture().texture = null
			h.show_lens()
			h.message.text = ""
			await h.odd.eyes(false,0.30)
			await h.jump_peephole()
			await wait(0.8)
			await h.odd.eyes(true,0.4)
			h.close_detail(true)
			h.survival.night_notes.append("A small knock in the night. I put my eye to the hole. Something had its eye there already.")
		"dark":
			await blackout()
			await h.odd.eyes(true,0.6)
	await settle(home,fov)
	h.survival.change_mood(-4)

# Back in the seat, and the night goes on.
func settle(home: Transform3D, fov: float) -> void:
	var cam: Camera3D = h.camera
	h.message.text = ""
	cam.transform = home
	cam.fov = fov
	await wait(0.7)
	await h.odd.eyes(false,1.1)
	h.stage.cinematic = false
	h.animation_busy = false

func turn_to(target: Vector3, fov: float, seconds: float) -> void:
	var cam: Camera3D = h.camera
	var to := cam.global_transform.looking_at(target,Vector3.UP).basis.get_rotation_quaternion()
	var t: Tween = h.create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t.tween_property(cam,"quaternion",to,seconds)
	t.tween_property(cam,"fov",fov,seconds)
	await t.finished

# Never the same one twice in a row. force = review scripts only.
var force := ""
var last_way := ""
# v0.97: and never the same one twice in a run. "" when they have all been.
func pick(place: String, ways: Array) -> String:
	if force != "": return force
	var pool: Array = h.director.fresh(place,ways)
	if pool.is_empty(): return ""
	last_way = pool[rng.randi() % pool.size()]
	h.director.use(place,last_way)
	return last_way

const WAYS := {"rear":["slam","rise","twice","hang","hands","mirror"],"lens":["far","eye","slam"],"dark":["window","inside","crawl"]}
func left(place: String) -> bool:
	return force != "" or not h.director.fresh(place,WAYS[place]).is_empty()

# Two buttons in the dark. "" when you did neither.
func ask(options: Array, seconds: float) -> String:
	if force != "": return str(options[0][0])
	var said := [""]
	var was: bool = h.stage.cinematic
	h.stage.cinematic = false
	h.clear_choices()
	for o in options: h.button(str(o[1]),func(): said[0] = str(o[0]),h.choices)
	for b in h.choices.get_children(): b.focus_mode = Control.FOCUS_NONE
	var left_s := seconds
	while said[0] == "" and left_s > 0.0:
		await h.get_tree().process_frame
		if h.pause_menu != null and h.pause_menu.is_open: continue
		left_s -= h.get_process_delta_time()
	h.clear_choices()
	h.stage.cinematic = was
	return said[0]

# You stayed where you were. It goes on for a while, and then it stops.
# Usually that is all.
func hidden(place: String, sound: String) -> void:
	for i in 2:
		h.sound.put(sound,place,-9.0+i*2.0,0.75)
		await wait(rng.randf_range(1.8,2.8))
	if h.director.habit("hide") and left("dark"):
		await blackout("inside")
		h.survival.night_notes.append("I stayed down and kept quiet, the way I always do. This time it was already inside.")
		return
	h.sound.walk(place,"woods" if place == "rear" else "woods_right",5,0.75,-12.0)
	await wait(2.6)
	h.survival.change_mood(-1)
	h.survival.night_notes.append(["Something was out there, close. I didn't look. I'll be wondering all day.","I heard it, and I stayed under the blanket. It went away. I think it went away."][rng.randi()%2])

# ---- rear window ----
# Three ways it can go, so you never know which: it slams up at once; it
# rises slowly and only stares, then lunges; or it comes, goes, and comes
# back on the other side when you think it's over.

# v89, three more:
#   it hangs down from the roof, upside down, and looks from side to side;
#   hands land on the glass one by one with nobody behind them, then it hits;
#   it stands behind YOU, and you only see it because the glass is a mirror.

func hanging() -> void:
	var p := figure(h.world)
	var root: Node3D = p.holder
	h.sound.play_fx("scrape",-8.0,0.6)
	h.nightfx.dust(Vector3(0.0,2.6,-3.9))
	await h.get_tree().create_timer(1.5).timeout
	if not at("rear"):
		root.queue_free()
		return
	p.body.play("Press",0.0)
	p.body.player.advance(0.0)
	var far: float = p.body.press_reach()
	root.rotation_degrees = Vector3(0,180,180)
	var eye: Vector3 = p.body.eye()-root.global_position
	var rest := Vector3(0.05-eye.x,1.96-eye.y,-4.66-far)
	p.body.play("Idle",0.0)
	var light := flash(h.world,Vector3(0.1,1.8,-4.05),Color("a8bccc"))
	root.position = rest+Vector3(0,0.9,0)
	var t: Tween = h.create_tween()
	t.tween_property(root,"position",rest,2.8).set_trans(Tween.TRANS_SINE)
	t.parallel().tween_property(light,"light_energy",0.55,2.4)
	t.tween_property(p.body,"look",48.0,0.7).set_trans(Tween.TRANS_SINE)
	t.tween_interval(0.5)
	t.tween_property(p.body,"look",-20.0,0.9).set_trans(Tween.TRANS_SINE)
	t.tween_property(p.body,"look",0.0,0.09)
	t.tween_interval(0.75)
	t.tween_callback(func():
		p.body.bang()
		light.light_energy = 1.7
		hit(1.1)
		mark(Vector3(-0.28,2.02,-4.49),180,false)
		mark(Vector3(0.28,1.98,-4.49),180,true))
	for i in 7:
		t.tween_callback(func(): p.head.rotation_degrees.z = rng.randf_range(-26,26))
		t.tween_interval(rng.randf_range(0.06,0.13))
	t.tween_property(root,"position",rest+Vector3(0,1.3,0),0.16)
	t.parallel().tween_property(light,"light_energy",0.0,0.16)
	await t.finished
	root.queue_free()
	light.queue_free()
	h.nightfx.thumps("roof",3)

func mirrored() -> void:
	# The picture of someone who would be standing at your shoulder.
	var live = preload("res://live.gd").new()
	h.add_child(live)
	var who: Node3D = null
	var known: String = preload("res://person.gd").key_of(h.survival.passenger) if h.survival.cast.visible() else ""
	if known != "" and rng.randf() < 0.5: who = preload("res://person.gd").make(known,0.84)
	else:
		who = preload("res://undead.gd").make(rng,0.88).root
		who.rotation_degrees.y = 180
	live.stage(who,Vector2i(118,62))
	live.night(true)
	var tall: float = who.eye().y
	live.lens(tall+0.02,2.6,30.0)
	var pane := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(1.18,0.62)
	pane.mesh = quad
	var m := StandardMaterial3D.new()
	m.albedo_texture = live.get_texture()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	m.albedo_color = Color(0.75,0.85,0.95,0.0)
	pane.material_override = m
	pane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pane.position = Vector3(0.0,1.93,-4.488)
	h.world.add_child(pane)
	var t: Tween = h.create_tween()
	t.tween_property(m,"albedo_color:a",0.42,2.2).set_trans(Tween.TRANS_SINE)
	t.tween_interval(0.7)
	# Each time the lamp dips it is a step nearer.
	for gap in [1.7,1.05,0.62]:
		t.tween_property(m,"albedo_color:a",0.02,0.08)
		t.tween_interval(0.16)
		t.tween_callback(func():
			live.cam.position.z = gap
			live.cam.position.y = tall+0.01
			h.sound.play_fx("creak",-12.0,0.8))
		t.tween_property(m,"albedo_color:a",0.40 if gap > 1.0 else 0.62,0.08)
		t.tween_interval(0.95)
	t.tween_callback(func(): h.sound.play_fx("breath",2.0,0.8))
	t.tween_interval(1.5)
	t.tween_callback(func():
		h.sound.sting(-5.0)
		punch(0.5))
	t.tween_property(m,"albedo_color:a",0.0,0.05)
	await t.finished
	pane.queue_free()
	live.queue_free()

func rear() -> void:
	await lead_in()
	if not at("rear"): return
	var form := pick("rear",WAYS.rear)
	if form == "": return
	match form:
		"hang":
			await hanging()
			return
		"mirror":
			await mirrored()
			return
		"hands":
			await patter([Vector3(0.42,1.76,-4.49),Vector3(-0.44,1.80,-4.49),Vector3(0.16,1.90,-4.49),Vector3(-0.12,1.96,-4.49)],180.0)
			if not at("rear"): return
	var p := figure(h.world)
	var root: Node3D = p.holder
	root.rotation_degrees.y = 180
	root.scale = Vector3.ONE*1.1
	var rest := at_pane(p,Vector3(0.0,0.08,-4.66),1.99,-4.56,1.0) if p.has("body") else Vector3(0.12,0.08,-4.66)
	var light := flash(h.world,Vector3(-0.2,2.1,-3.95) if p.has("body") else Vector3(-0.25,1.75,-4.42),Color("a8bccc"))
	var style := maxi(0,["slam","rise","twice"].find(form))
	var t: Tween = h.create_tween()
	if style == 1:
		# Rises slowly into the frame, dimly lit, and just looks at you.
		root.position = rest + Vector3(0.0,-1.3,-0.6)
		pose_at_glass(p,10)
		t.tween_property(root,"position",rest + Vector3(0,0,-0.6),2.4).set_trans(Tween.TRANS_SINE)
		t.parallel().tween_property(light,"light_energy",0.35,2.4)
		t.tween_interval(rng.randf_range(0.8,2.2))
		t.tween_property(root,"position",rest,0.07).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	else:
		root.position = rest + Vector3(rng.randf_range(-0.3,0.3),-1.3,0)
		pose_at_glass(p,40)
		t.tween_property(root,"position",rest,0.06).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(light,"light_energy",1.6,0.05)
	t.tween_callback(func():
		pose_at_glass(p,104)
		hit(1.0,"glass","rear")
		mark(Vector3(-0.3,1.9,-4.49),0,false)
		mark(Vector3(0.3,1.84,-4.49),0,true))
	for i in 8:
		t.tween_callback(func():
			p.head.rotation_degrees.z = rng.randf_range(-26,26)
			p.jaw.rotation_degrees.x = rng.randf_range(14,34))
		t.parallel().tween_property(light,"light_energy",rng.randf_range(0.4,1.6),0.05)
		t.tween_interval(rng.randf_range(0.06,0.14))
	t.tween_property(light,"light_energy",0.0,0.12)
	t.tween_property(root,"position",rest + Vector3(0,-1.4,0),0.2).set_trans(Tween.TRANS_SINE)
	await t.finished
	if style == 2 and at("rear"):
		# You think it's gone. Silence, then it's back, on the other side.
		h.sound.silence(3.0)
		await h.get_tree().create_timer(rng.randf_range(1.2,2.4)).timeout
		root.position = rest + Vector3(-0.55,-1.3,0)
		var t2: Tween = h.create_tween()
		t2.tween_property(root,"position",rest + Vector3(-0.4,0,0),0.05)
		t2.parallel().tween_property(light,"light_energy",1.8,0.04)
		t2.tween_callback(func():
			hit(1.2)
			mark(Vector3(-0.5,1.78,-4.49),0,false))
		t2.tween_interval(0.5)
		t2.tween_property(light,"light_energy",0.0,0.1)
		t2.tween_property(root,"position",rest + Vector3(-0.4,-1.4,0),0.18)
		await t2.finished
	root.queue_free()
	light.queue_free()

# ---- windshield, as you fall asleep ----

func windshield() -> void:
	await lead_in("front")
	if rng.randf() < 0.45:
		await patter([Vector3(0.95,1.50,5.36),Vector3(-0.80,1.55,5.36),Vector3(0.55,1.70,5.36),Vector3(-0.30,1.80,5.36)],180.0)
		await h.get_tree().create_timer(rng.randf_range(0.5,1.3)).timeout
	var p := figure(h.world)
	var root: Node3D = p.holder
	# The painted view stands close behind the windshield: flattened a little,
	# the whole body fits in between.
	root.scale = Vector3(1.2,1.2,0.62) if p.has("body") else Vector3.ONE*1.2
	var rest := at_pane(p,Vector3(0.05,0.0,5.5),2.02,5.38,-1.0) if p.has("body") else Vector3(0.12,0.0,5.5)
	root.position = rest + Vector3(0,-1.4,0)
	pose_at_glass(p,36)
	var light := flash(h.world,Vector3(0.2,2.15,4.75) if p.has("body") else Vector3(0.3,1.7,5.3),Color("a8bccc"))
	var t: Tween = h.create_tween()
	t.tween_property(root,"position",rest,0.07).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(light,"light_energy",1.6,0.05)
	t.parallel().tween_property(h.camera,"rotation_degrees",Vector3(-4,180,0),0.1)
	t.tween_callback(func():
		pose_at_glass(p,108)
		hit(1.2,"glass","front")
		mark(Vector3(-0.34,1.72,5.36),180,false)
		mark(Vector3(0.52,1.68,5.36),180,true))
	for i in 9:
		t.tween_callback(func():
			p.head.rotation_degrees.z = rng.randf_range(-24,24)
			p.jaw.rotation_degrees.x = rng.randf_range(14,36))
		t.parallel().tween_property(light,"light_energy",rng.randf_range(0.4,1.6),0.05)
		t.tween_interval(rng.randf_range(0.07,0.13))
	# A second slam with both hands before it drops away.
	t.tween_callback(func():
		h.sound.slam(4.0)
		punch(0.7))
	t.tween_interval(0.25)
	t.tween_property(light,"light_energy",0.0,0.1)
	t.tween_callback(root.queue_free)
	t.tween_callback(light.queue_free)
	await t.finished

# ---- v56: low mood: something stands at the back of the camper ----
# For a fraction of a second, between two flickers of the lamp. Then nothing,
# and no hand prints: it was never there.

func glimpse() -> void:
	# v89: half the time it is someone you know. They're on the bench, too.
	var known: String = preload("res://person.gd").key_of(h.survival.passenger) if h.survival.cast.visible() else ""
	var double := known != "" and (force == "double" or rng.randf() < 0.5)
	var root: Node3D = null
	var tilt: Callable
	if double:
		var p = preload("res://person.gd").make(known)
		root = p
		h.world.add_child(p)
		tilt = func(angle): p.watch(h.camera.global_position,9.0,angle)
	else:
		var p := figure(h.world)
		root = p.holder
		root.rotation_degrees.y = 180
		tilt = func(angle): p.head.rotation_degrees.z = rad_to_deg(angle)
	root.visible = false
	# The flame dips, and it's there. It dips again: nearer, and its head has
	# gone over. The third time there is only the aisle.
	var n = h.nightfall
	n.hold = true
	for step in [[Vector3(0.12,0.0,-3.25),0.0,0.55],[Vector3(0.12,0.0,-1.55),0.55,0.40]]:
		n.snuff = 0.05
		h.odd.light(0.0,0.0,0.002)
		await wait(0.42)
		root.position = step[0]
		tilt.call(step[1])
		root.visible = true
		await wait(0.10)
		n.snuff = 0.75
		h.odd.light(0.7,0.9,0.045)
		await wait(step[2])
		n.snuff = 0.05
		h.odd.light(0.0,0.0,0.002)
		await wait(0.12)
		root.visible = false
		h.sound.play_fx("creak",-13.0,0.75)
		await wait(rng.randf_range(0.5,1.1))
	n.snuff = 1.0
	n.hold = false
	root.queue_free()
	h.sound.heart.volume_db = -6.0
	h.survival.night_notes.append("I saw %s standing in the aisle. %s was on the bench the whole time." % [h.survival.passenger.name,h.survival.passenger.name] if double else "There was someone at the back of the camper. There was no one at the back of the camper.")
	h.survival.change_mood(-2)

# ---- v55: you open the door and it is right there ----

func door_lunge() -> void:
	h.animation_busy = true
	var cam: Camera3D = h.camera
	var saved: Transform3D = cam.transform
	var saved_fov: float = cam.fov
	var hinge: Node3D = h.get_meta("side_door")
	var probe := Transform3D(Basis(),Vector3(0.55,1.66,0.62)).looking_at(Vector3(3.6,1.4,1.1),Vector3.UP)
	var t: Tween = h.create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	t.tween_property(cam,"transform",probe,0.35)
	t.tween_property(cam,"fov",64.0,0.35)
	await t.finished
	var p := figure(h.world)
	var root: Node3D = p.holder
	root.rotation_degrees.y = 90
	root.scale = Vector3.ONE*1.08
	root.position = Vector3(2.75,-0.25,1.08)
	pose_at_glass(p,70)
	if p.has("body"):
		# Behind the door it stands and waits; no hand comes through the wood.
		p.body.play("Idle",0.0)
		root.position.x = 3.15
	var light := flash(h.world,Vector3(1.6,1.8,1.0),Color("a8bccc"))
	var door: Tween = h.create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	door.tween_property(hinge,"rotation_degrees:y",40.0,0.35)
	await door.finished
	await h.get_tree().create_timer(0.25).timeout
	var go: Tween = h.create_tween()
	if p.has("body"): go.tween_callback(func(): p.body.play("Reach",0.04,2.0))
	go.tween_property(root,"position",Vector3(2.3,0.0,1.08),0.08).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	go.parallel().tween_property(light,"light_energy",1.8,0.05)
	go.tween_callback(func():
		if not p.has("body"): pose_at_glass(p,110)
		hit(1.3,"scream"))
	for i in 6:
		go.tween_callback(func():
			p.head.rotation_degrees.z = rng.randf_range(-26,26)
			p.jaw.rotation_degrees.x = rng.randf_range(16,36))
		go.tween_interval(0.08)
	if p.has("body"): go.tween_property(root,"position:x",3.3,0.08)
	go.tween_property(hinge,"rotation_degrees:y",0.0,0.12)
	if p.has("body"): go.tween_callback(root.hide)
	else: go.parallel().tween_property(root,"position",Vector3(2.9,-0.2,1.08),0.15)
	go.tween_callback(func():
		h.sound.slam(3.0)
		h.anims.rattle(0.08))
	go.tween_property(light,"light_energy",0.0,0.1)
	await go.finished
	root.queue_free()
	light.queue_free()
	var back: Tween = h.create_tween().set_parallel()
	back.tween_property(cam,"transform",saved,0.4)
	back.tween_property(cam,"fov",saved_fov,0.4)
	await back.finished
	h.animation_busy = false

# ---- v54: the lights die while you sit there ----
# The lamps stutter and go out. In the dark, a flash shows a figure at the
# far end, at the rear window. Dark again. The next flash: it is gone. Then
# something hits the side of the camper right next to you.

func blackout(form := "") -> void:
	# The lantern gutters, catches, and goes out. Then you listen.
	h.sound.silence(12.0)
	var n = h.nightfall
	n.hold = true
	for k in 5:
		n.snuff = 0.0 if k%2 == 0 else rng.randf_range(0.2,0.8)
		h.odd.light(0.0,0.0,0.002 if k%2 == 0 else 0.02)
		await wait(rng.randf_range(0.05,0.2))
	n.snuff = 0.0
	h.odd.light(0.0,0.0,0.003)
	h.sound.breathe()
	await wait(rng.randf_range(1.6,2.8))
	if form == "":
		# In the dark there are two things you can do.
		var did: String = await ask([["look","Light the lantern again"],["","Shut your eyes and wait"]],9.0)
		if did == "":
			await wait(3.0)
			n.snuff = 1.0
			n.hold = false
			h.survival.night_notes.append("The lantern went out by itself. I shut my eyes and counted to a hundred. When I opened them it was burning.")
			return
		form = pick("dark",WAYS.dark)
		if form != "": h.survival.night_notes.append("The lantern went out by itself. I was not alone in the dark.")
	else: h.director.use("dark",form)
	if form == "":
		n.snuff = 1.0
		n.hold = false
		return
	if form in ["inside","crawl"]:
		await inside(form == "crawl")
		n.snuff = 1.0
		n.hold = false
		return
	var p := figure(h.world)
	var root: Node3D = p.holder
	root.rotation_degrees.y = 180
	root.position = at_pane(p,Vector3(rng.randf_range(-0.15,0.2),0.1,-4.66),1.86,-4.56,1.0)
	pose_at_glass(p,20)
	p.head.rotation_degrees.z = 18
	# The rear curtains are open. You closed them. Your eyes go to the window.
	h.set_rear_curtains(true)
	var cam: Camera3D = h.camera
	var saved_rot: Vector3 = cam.rotation_degrees
	var saved_fov: float = cam.fov
	var look: Tween = h.create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	look.tween_property(cam,"rotation_degrees",Vector3(1.4,2.6,0),0.7)
	look.tween_property(cam,"fov",22.0,0.7)
	await h.get_tree().create_timer(0.75).timeout
	var light := flash(h.world,Vector3(0,1.9,-4.15),Color("c8d8e8"))
	light.omni_range = 4.5
	for i in 2:
		light.light_energy = 4.0
		h.anims.rattle(0.01)
		await h.get_tree().create_timer(0.09).timeout
		light.light_energy = 0.0
		await h.get_tree().create_timer(0.12).timeout
	await h.get_tree().create_timer(rng.randf_range(1.4,2.4)).timeout
	root.visible = false
	light.light_energy = 4.0
	await h.get_tree().create_timer(0.1).timeout
	light.light_energy = 0.0
	await h.get_tree().create_timer(rng.randf_range(0.9,1.8)).timeout
	hit(1.3,"metal")
	h.play_door_rattle()
	var back: Tween = h.create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	back.tween_property(cam,"rotation_degrees",saved_rot,0.25)
	back.tween_property(cam,"fov",saved_fov,0.25)
	await h.get_tree().create_timer(0.55).timeout
	cam.fov = saved_fov
	cam.rotation_degrees = saved_rot
	n.snuff = 1.0
	n.hold = false
	mark(Vector3(-0.3,1.9,-4.49),0,false)
	mark(Vector3(0.28,1.8,-4.49),0,true)
	root.queue_free()
	light.queue_free()

# v89: it is in here. Every time something flickers it is nearer, and you
# never see it take a step. Then the lamps come on and there is nobody.
# v0.97: crawl = it comes along the floor, and that is where you are looking.
func inside(crawl := false) -> void:
	var p := figure(h.world)
	var root: Node3D = p.holder
	var cam: Camera3D = h.camera
	var eye: Vector3 = cam.global_position
	root.rotation_degrees.y = 180
	root.visible = false
	p.body.play("Crawl" if crawl else "Idle",0.0)
	p.head.rotation_degrees.z = 0 if crawl else 16
	if h.get("pets") != null: h.pets.home_now()
	var saved_rot: Vector3 = cam.rotation_degrees
	var saved_fov: float = cam.fov
	var light := flash(h.world,Vector3.ZERO,Color("b9cbe0"))
	light.omni_range = 2.6
	var steps := [Vector3(0.05,0,-3.35),Vector3(0.12,0,-0.95),Vector3(0.10,0,0.95)]
	if crawl:
		steps = [Vector3(-0.06,0,-1.95),Vector3(0.0,0,-0.35),Vector3(0.10,0,1.0)]
		p.body.lift = true
		p.body.lifted = 1.0
		# The dog has backed into the corner behind it.
		if h.has_dog and h.get("pets") != null and h.pets.dog != null:
			h.v4.dog.position = Vector3(0.30,h.pets.DOG_HOME.y,-3.70)
			h.pets.dog.play("Growl",0.0)
	for i in steps.size():
		root.position = steps[i]
		var look := Transform3D(Basis(),eye).looking_at(Vector3(steps[i].x,0.42 if crawl else 1.62,steps[i].z+(0.35 if crawl else 0.0)),Vector3.UP).basis.get_euler()
		if crawl: h.sound.put("drag",steps[i],-3.0+i*2.0,1.1)
		var turn: Tween = h.create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
		turn.tween_property(cam,"rotation",look,0.5)
		turn.tween_property(cam,"fov",[34.0,44.0,52.0][i],0.5)
		await turn.finished
		light.global_position = steps[i]+(Vector3(0.40,1.25,1.0) if crawl else Vector3(0.45,1.95,0.95))
		root.visible = true
		for k in 2:
			light.light_energy = 1.5
			await h.get_tree().create_timer(0.09+0.05*i).timeout
			light.light_energy = 0.0
			await h.get_tree().create_timer(0.08).timeout
		root.visible = false
		h.sound.play_fx("creak",-9.0+i*2.0,0.8-0.08*i)
		await h.get_tree().create_timer(rng.randf_range(0.9,1.7)-0.25*i).timeout
	# The last one: no distance left at all.
	p.body.play("Attack",0.0)
	p.body.player.advance(0.12)
	var ahead := -cam.global_basis.z*0.58
	root.position += eye+(ahead+Vector3(0,-0.02,0) if crawl else Vector3(0,-0.03,-0.58))-p.body.eye()
	light.global_position = eye+Vector3(0.25,0.25,-0.1)
	light.light_energy = 1.8
	root.visible = true
	hit(1.4,"breath")
	await h.get_tree().create_timer(0.34).timeout
	light.light_energy = 0.0
	root.visible = false
	await wait(1.1)
	var back: Tween = h.create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	back.tween_property(cam,"rotation_degrees",saved_rot,0.5)
	back.tween_property(cam,"fov",saved_fov,0.5)
	await back.finished
	root.queue_free()
	light.queue_free()

# ---- peephole: the head in its own little world, shown through the lens ----

func peephole_texture() -> Array:
	var vp := SubViewport.new()
	vp.size = Vector2i(320,180)
	vp.own_world_3d = true
	vp.transparent_bg = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	h.add_child(vp)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0,0,0,0)
	e.ambient_light_color = Color("30383c")
	e.ambient_light_energy = 0.6
	env.environment = e
	vp.add_child(env)
	var p := figure(vp)
	var root: Node3D = p.holder
	pose_at_glass(p,100)
	p.jaw.rotation_degrees.x = 32
	p.head.rotation_degrees = Vector3(-14,18,-24)
	p.torso.rotation_degrees.x = 18
	var cam := Camera3D.new()
	cam.fov = 50
	cam.position = Vector3(0.12,1.72,-0.95)
	cam.rotation_degrees = Vector3(4,180,0)
	vp.add_child(cam)
	if p.has("body"):
		# The lens sits right in front of whoever came, at their own height.
		p.body.press()
		p.body.player.advance(0.0)
		cam.position = p.body.eye()+p.body.facing()*0.52+Vector3(0.04,-0.03,0)
		cam.look_at(p.body.eye()+Vector3(0,-0.03,0),Vector3(0.18,1,0))
		cam.fov = 58
	var key := OmniLight3D.new()
	key.position = Vector3(-0.6,1.5,-0.45)
	key.light_energy = 1.4
	key.omni_range = 2.0
	key.light_color = Color("d8e4e0")
	if p.has("body"):
		key.position = cam.position+Vector3(-0.22,0.2,0)
		key.light_energy = 1.7
	vp.add_child(key)
	return [vp,p,cam,key]
