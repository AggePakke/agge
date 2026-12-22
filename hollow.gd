extends RefCounted

var history := {"day":-1,"last":-5,"recent":[],"watch":0,"voice":"","visitor":"","hurt":0,"hp":100,"scar":false}
var grade := ShaderMaterial.new()
var clock := 0.0
var quiet := 12.0
var current := ""
var elapsed := 0.0
var step := 0
var image: Node3D
var audio: AudioStreamPlayer3D
var room_tone: AudioStreamPlayer3D
var next_sound := 7.0
var where := ""
var caption: Label
var memory: Sprite3D
var scratch: Sprite3D
var prints: Sprite3D
var film: Array[MeshInstance3D] = []
var dial_light: OmniLight3D
var wild := preload("res://hollow_wild.gd").new()
var rng := RandomNumberGenerator.new()
var extras: Array[Sprite3D] = []
var previous_view := ""
var previous_drive := false
var delayed_knock := false
var last_interaction := ""
var moving: Node3D
var rest := Vector3.ZERO
var age := 0
var saved_scale := Vector3.ONE
var radio: Node3D

func setup(h,container: SubViewportContainer) -> void:
	var sh := Shader.new()
	sh.code = """
shader_type canvas_item;
uniform float chill=0.0;
uniform float darkness=0.0;
uniform float adapt=1.0;
uniform float tension=0.0;
uniform float seconds=0.0;
void fragment(){
	vec4 src=texture(TEXTURE,UV);
	vec3 rgb=src.rgb;
	float l=dot(rgb,vec3(0.25,0.65,0.10));
	float edge=smoothstep(0.20,0.72,length(UV-0.5));
	float amber=smoothstep(0.01,0.28,rgb.r-rgb.b);
	rgb=mix(rgb,vec3(l),chill*(0.22+amber*0.23)+0.05);
	rgb*=mix(vec3(1.0),vec3(0.89,0.985,1.055),chill);
	rgb*=1.0-edge*(0.08+chill*0.16+darkness*0.10+tension*0.28);
	rgb*=(1.0-0.20*(1.0-adapt))*(1.0-0.86*tension);
	rgb+=vec3(0.015,0.025,0.036)*darkness*(1.0-smoothstep(0.0,0.28,l));
	vec2 px=floor(UV*vec2(640.0,360.0));
	float dust=fract(sin(dot(floor((px+vec2(seconds*1.6,seconds*3.0))/8.0),vec2(35.2,12.1)))*2458.7);
	if(dust>0.987 && mod(floor(px.x+seconds*1.6),8.0)<1.0 && mod(floor(px.y+seconds*3.0),8.0)<1.0)
		rgb+=vec3(0.10,0.095,0.08)*chill*(1.0-darkness)*(1.0-edge);
	COLOR=(chill==0.0 && tension==0.0) ? src : vec4(rgb,src.a);
}
"""
	grade.shader = sh
	container.material = grade
	audio = speaker(h)
	room_tone = speaker(h)
	caption = Label.new()
	caption.position = Vector2(220,545)
	caption.size = Vector2(840,40)
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caption.add_theme_font_size_override("font_size",19)
	caption.add_theme_color_override("font_color",Color("d4d7cb"))
	caption.add_theme_color_override("font_outline_color",Color("141918"))
	caption.add_theme_constant_override("outline_size",5)
	caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
	caption.visible = false
	h.add_child(caption)
	scratch = card(h,h.world,"glass_crack",Vector3(0.39,1.83,-4.487),0.29,Color(0.76,0.84,0.85,0.44))
	memory = card(h,h.world,"wooden_bird_charm",Vector3(-1.88,1.68,-0.05),0.16,Color("ada497"))
	for pane in h.dusk.panes:
		var overlay: MeshInstance3D = h.dusk.plane(h.world,pane.mesh.size,pane.position+Vector3(0,0,0.002 if pane.position.z<0 else -0.002))
		var frost := Shader.new()
		frost.code = """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
uniform float ice;
void fragment(){
	vec2 p=floor(UV*vec2(270.0,112.0));
	float n=fract(sin(dot(floor(p/3.0),vec2(5.3,1.71)))*492.3);
	float d=min(min(UV.x,1.0-UV.x)*1.8,min(UV.y,1.0-UV.y));
	float rim=1.0-smoothstep(0.01,0.08+n*0.09,d);
	ALBEDO=vec3(0.64,0.74,0.79);
	ALPHA=rim*(0.11+ice*(0.12+0.29*n));
}
"""
		var mat := ShaderMaterial.new()
		mat.shader = frost
		overlay.material_override = mat
		overlay.visible = false
		film.append(overlay)
	for a in h.interactables:
		if a.get_meta("label","")=="Radio":
			radio = a
			dial_light = OmniLight3D.new()
			dial_light.omni_range = 0.37
			dial_light.light_color = Color("c07937")
			dial_light.position = Vector3(0,0.04,0.1)
			a.add_child(dial_light)
		if a.get_meta("view","")=="fridge": continue
		for child in a.get_children():
			if child is Sprite3D and child.texture and not child in h.dusk.pickups and child.shaded and not child.region_enabled and child.pixel_size*child.texture.get_height()<0.76 and a.get_meta("label","") not in ["Lantern","Visitor"]:
				child.shaded = false
				extras.append(child)

func speaker(h) -> AudioStreamPlayer3D:
	var p := AudioStreamPlayer3D.new()
	p.unit_size = 2.8
	p.max_distance = 36
	p.max_db = -3
	h.world.add_child(p)
	return p

func play(h,key: String,at: Vector3,db := -11.0,pitch := 1.0) -> void:
	audio.global_position = h.camera.global_position+at
	audio.stream = h.sound.get_sound(key)
	audio.volume_db = db
	audio.pitch_scale = pitch
	audio.play()
	h.pets.heard(key,db)

func card(h,parent: Node3D,key: String,at: Vector3,height: float,tint: Color,picture: Texture2D = null) -> Sprite3D:
	var sprite := Sprite3D.new()
	sprite.texture = picture if picture != null else h.stage.load_picture(key)
	sprite.pixel_size = height/maxi(1,sprite.texture.get_height())
	sprite.shaded = false
	sprite.modulate = tint
	sprite.position = at
	sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	sprite.visible = false
	parent.add_child(sprite)
	return sprite

func scene(h) -> String:
	if h.outdoor.active: return "camp"
	if h.v4.driving: return "drive"
	if h.detail_mode!="": return h.detail_mode
	return "road" if h.looking_forward else "room"

func intensity(h) -> float:
	var s = h.survival
	var pressure := 0.09+minf(0.37,float(h.day)*0.009)
	if h.night: pressure += 0.15
	if h.energy<2: pressure += 0.08
	if s.mood<40: pressure += 0.14
	if s.passenger.is_empty() or s.away(): pressure += 0.05
	if h.has_cat or h.has_dog: pressure -= 0.04
	if s.horde.active: pressure += 0.20/float(maxi(1,s.horde.dist))
	if s.seasons.weather in ["fog","drizzle"]: pressure += 0.08
	if s.place.kind=="woods": pressure += 0.05
	return clampf(pressure,0.1,0.88)

const HARD := ["rush","roof","lunge","blackout","cross","return","fire"]
func choices(h,view: String) -> Array:
	var pool: Array = ["quiet","twig","below","false"]
	var late: bool = h.night or h.energy<=2
	if view=="camp":
		pool = ["quiet","twig","eyes","steps"]
		if h.outdoor.fire_lit and h.day>=11: pool.append("fire")
		return pool
	if view=="drive": return ["cross"] if h.day>=11 else []
	if view=="hatch": return ["roof"] if h.day>=11 else []
	if view=="passenger": return ["lunge","stare"] if h.day>=11 else ["stare"]
	if view=="road":
		pool.append("mirror")
		if h.day>=11: pool.append("rush")
		return pool
	if view!="room": return []
	if h.day>=4:
		pool.append_array(["shade","steps","knock","radio","seat"])
		if h.has_cat or h.has_dog: pool.append("pets")
		if h.companion.visible: pool.append("stare")
		if history.voice!="": pool.append("voice")
	if h.day>=11 and late:
		pool.append_array(["extra","press","return"])
		if h.day>=21: pool.append("blackout")
		if h.day>=35 and history.watch>0: pool.append("following")
		if h.day>=51 and history.voice!="": pool.append("echo")
	return pool

func schedule(h,view: String) -> void:
	if history.day==h.day or h.day-history.last<2 or h.sound.hush>0 or h.day==h.sound.last_scare_day: return
	if h.day<4 and view=="camp": return
	var pool := choices(h,view)
	if pool.is_empty(): return
	if h.day<4: pool = ["twig","quiet","false"]
	for key in history.recent: pool.erase(key)
	if pool.is_empty(): return
	var key: String = pool[rng.randi_range(0,pool.size()-1)]
	if delayed_knock and view=="room": key = "knock"
	# v74: the director keeps the pauses and the rhythm across every scare.
	if h.get("director")!=null:
		if key in HARD and h.day<11: return
		if not h.director.ok("hollow_big" if key in HARD else "hollow",intensity(h)): return
		if key in HARD: h.sound.last_scare_day = h.day
	else:
		if rng.randf()>intensity(h): return
		if key in HARD:
			if h.day<11 or h.day-h.sound.last_scare_day<2: return
			h.sound.last_scare_day = h.day
	history.day = h.day
	history.last = h.day
	history.recent.append(key)
	if history.recent.size()>5: history.recent.pop_front()
	begin(h,key)

func reveal(h,key: String,at: Vector3,height: float,tone: Color,angle := 0.0) -> void:
	image = card(h,h.world,key,at,height,tone)
	image.rotation_degrees.y = angle
	image.visible = true

# A face close up, alive, on a small picture.
func face_picture(h) -> Texture2D:
	var live = preload("res://live.gd").new()
	h.add_child(live)
	var dead = preload("res://undead.gd").make(rng,0.88).root
	dead.rotation_degrees.y = 180
	live.stage(dead,Vector2i(72,56))
	live.night(true)
	live.lens(dead.eye().y,0.62,38.0)
	h.get_tree().create_timer(6.0).timeout.connect(live.queue_free)
	return live.get_texture()

# v87: the same moment with one of the fourteen dead, eyes at the given height.
func reveal_dead(h,at: Vector3,eye_y: float,size: float,tone: Color,angle: float,clip: String) -> bool:
	var undead = preload("res://undead.gd")
	if not undead.available(): return false
	var z = undead.make(rng,size).root
	h.world.add_child(z)
	z.play(clip,0.0)
	z.player.advance(0.4)
	z.unlit(tone)
	z.position = Vector3(at.x,eye_y-z.eye().y,at.z)
	z.rotation_degrees.y = angle
	image = z
	return true

func begin(h,key: String) -> void:
	cancel(h)
	current = key
	where = scene(h)
	elapsed = 0
	step = 0
	if key=="knock": delayed_knock = false
	if key=="following":
		reveal_dead(h,Vector3(0.04,0,-5.25),1.86,0.92,Color("67727a"),180,"Reach")
	if key=="echo":
		play(h,"knock",Vector3(3,0,-1),-13)
		caption.text = str(history.voice)+" is at the door again."
		caption.visible = true
	if key in ["quiet","false","return","fire","blackout","roof","lunge"]: h.sound.silence(3.2)
	match key:
		"twig": play(h,"creak",Vector3(4,0,-1),-13,1.32)
		"below": play(h,"scrape",Vector3(-1,-1.7,-3),-10,0.64)
		"steps": play(h,"steps",Vector3(3,0,-3),-9,0.88)
		"knock": play(h,"knock",Vector3(3,0,-1),-9)
		"mirror":
			# Somebody sits up behind you, and looks into the mirror too.
			image = card(h,h.get_meta("rear_view_mirror"),"",Vector3(0.04,0,-0.061),0.148,Color("ede6de"),face_picture(h))
			image.render_priority = 4
			image.rotation.y = PI
			image.visible = true
		"shade","press":
			# Flat against the cloth from the outside.
			var dead = preload("res://undead.gd").make(rng,0.88).root
			dead.play("Press" if current=="press" else "Reach",0.0)
			var live = preload("res://live.gd").new()
			h.add_child(live)
			live.stage(dead,Vector2i(110,120))
			live.profile(180.0,2.0)
			image = card(h,h.world,"",Vector3(-1.87,1.32,0.08),1.9,Color(0.025,0.027,0.032,0.64),live.get_texture())
			image.region_enabled = true
			image.region_rect = Rect2(0,0,110,72)
			image.rotation_degrees.y = 90
			image.visible = true
			image.tree_exiting.connect(live.queue_free)
			play(h,"breath",Vector3(-2,0,-2),-10,0.8)
		"extra","seat":
			# Someone sits at the far end of the bench. They look at you.
			var one: Node3D = preload("res://person.gd").make(["thin_man","drowned","grin","mask"][rng.randi()%4])
			h.world.add_child(one)
			one.play("Sit",0.0)
			one.position = Vector3(-0.62,0,-2.22)
			one.rotation_degrees.y = 90
			one.unlit(Color("545a60"))
			one.watch(h.camera.global_position,0.01 if current=="extra" else 0.9)
			image = one
		"pets":
			play(h,"growl" if h.has_dog else "squeak",Vector3(0,-1,-3),-16,0.79)
			# Both of them look at the same place, right behind you.
			h.pets.stare(h.camera.global_position+h.camera.global_basis.z*1.1,5.0)
		"stare","lunge":
			play(h,"breath",Vector3(-1,0,-2),-14,0.8)
		"voice","radio":
			play(h,"hiss",Vector3(1,0,-2),-16,0.82)
			caption.text = "It's "+str(history.voice)+".  Let me back in." if key=="voice" else "... "+last_interaction
			caption.visible = true
		"eyes":
			image = preload("res://creatures.gd").make("wolf",1.05)
			h.world.add_child(image)
			image.global_position = h.outdoor.root.global_position+Vector3(-3.1,0,8.0)
			image.shade(Color("333b42"),true)
			image.play("Idle",0.0)
			image.watch(h.camera.global_position)
			image.grip = 1.0
			image.rotation.y = atan2(3.1,-8.0)
			for side in [-1,1]:
				var dot := MeshInstance3D.new()
				var q := QuadMesh.new()
				q.size = Vector2(0.033,0.025)
				dot.mesh = q
				dot.material_override = h.dusk.ink(null,Color("d8b27f"))
				var skull := BoneAttachment3D.new()
				skull.bone_name = "head"
				image.bones.add_child(skull)
				skull.add_child(dot)
				skull.global_position = image.bones.global_transform*image.bones.get_bone_global_pose(image.bones.find_bone("head")).origin
				dot.global_position = image.eye()+image.global_basis*Vector3(0.045*side,0.05,0.16)

func cancel(h) -> void:
	if is_instance_valid(image): image.queue_free()
	image = null
	if is_instance_valid(moving): moving.position = rest
	moving = null
	if caption: caption.visible = false
	if current in ["stare","lunge"]: h.dusk.actors[0].offset.x = 0.0
	if current!="": audio.stop()
	current = ""
	grade.set_shader_parameter("tension",0.0)

func act(h,delta: float) -> void:
	elapsed += delta
	var t := elapsed
	var duration := 3.6
	if current in ["below","steps"]: audio.global_position = h.camera.global_position+Vector3(2.6*cos(t),-1.6 if current=="below" else -0.7,-3+t*1.6)
	if current=="following":
		image.position.x = 0.30-0.6*smoothstep(0.4,1.8,t)
		duration = 1.8
	if current=="echo" and t>1.6 and step==0:
		step = 1
		play(h,"knock",Vector3(-2,0,-1),-8,0.72)
		caption.text = "That came from inside."
	if current=="mirror": duration = 1.35
	if current=="extra": duration = 0.65
	if current=="eyes": duration = 1.12
	if current=="seat":
		duration = 1.2
	if current in ["shade","press"]:
		image.position.y = 1.72-0.30*smoothstep(1.6,2.4,t)
		image.modulate.a = 0.62*(1.0-smoothstep(2.0,2.6,t))
		if current=="press":
			for cloth in h.dusk.cloths: cloth.position.x += 0.085*exp(-absf(t-1.1)*9)
	if current in ["stare","lunge"] and h.companion.visible:
		h.dusk.actors[0].offset.x = 1.5*sin(PI*clampf(t/2.5,0,1))
	if current=="knock" and t>1.8 and step==0:
		step = 1
		play(h,"knock",Vector3(-3,0,-2),-6,0.72)
	if current=="quiet" and t>2.9 and step==0:
		step = 1
		play(h,"creak",Vector3(3,0,2),-11,1.4)
	if current in HARD:
		var delay := 2.67 if current=="return" else (0.34 if current in ["cross","rush"] else 1.36)
		if current=="blackout": grade.set_shader_parameter("tension",1.0 if t<delay else 0.12)
		if t>=delay and step==0:
			step = 1
			match current:
				"cross","rush":
					reveal_dead(h,Vector3(2,0,5.75),1.75,1.0,Color("635f60"),0,"Chase")
				"roof":
					# It lies on the roof and looks straight down through the hatch.
					reveal_dead(h,Vector3(0.1,0,-0.47),1.9,0.9,Color("b1bac1"),0,"Press")
					image.rotation_degrees = Vector3(-90,0,0)
					image.position += Vector3(0.1,2.93,-0.47)-image.eye()
				"fire": reveal(h,"monster_antlered",h.outdoor.root.global_position+Vector3(0,1.22,6.6),2.45,Color("ce9361"),180)
				"lunge","return","blackout":
					# Right in front of you, face to face, and the mouth opens.
					var ahead: Vector3 = -h.camera.global_basis.z
					reveal_dead(h,Vector3.ZERO,1.7,1.0,Color("a1aeae"),0,"Attack")
					image.rotation.y = atan2(ahead.x,ahead.z)
					image.position += h.camera.global_position+ahead*0.62+Vector3(0,-0.02,0)-image.eye()
					image.set_meta("near",h.camera.global_position)
			h.sound.slam(-5)
			h.sound.sting(-7)
		if step==1:
			var u := t-delay
			if current in ["cross","rush"]: image.position.x = 2.1-u*8
			elif image.has_meta("near"):
				var eye: Vector3 = image.get_meta("near")
				# Held at arm's length whatever the body does, or its chest
				# swings through your eyes.
				var ahead: Vector3 = -h.camera.global_basis.z
				image.position += eye+ahead*lerpf(0.62,0.44,clampf(u*2.0,0.0,1.0))+Vector3(0,-0.02,0)-image.eye()
			elif image is Sprite3D: image.scale = Vector3.ONE*lerpf(0.76,1.06,clampf(u*10.0,0,1))
			duration = delay+(0.76 if current=="fire" else 0.53)
	if t>duration: cancel(h)

func tick(h,delta: float) -> void:
	clock += delta
	var s = h.survival
	var view := scene(h)
	var camp: bool = h.outdoor.active
	var available: bool = not h.event_active and h.health>0 and not s.game_over and not h.turning and (not h.animation_busy or view=="drive") and not h.stage.cinematic
	if camp: available = available and h.outdoor.zstate=="hidden" and not h.outdoor.walking and not h.outdoor.fishing and h.outdoor.station=="camp" and h.outdoor.dusk_woods.timer<0 and h.outdoor.dusk_woods.window_time<0
	if current!="" and (not available or view!=where): cancel(h)
	if current!="": act(h,delta)
	var outside := view in ["camp","stop"]
	grade.set_shader_parameter("chill",0.10 if outside else (0.42 if view=="fridge" else 0.94))
	grade.set_shader_parameter("darkness",1.0 if h.night else 0.0)
	grade.set_shader_parameter("seconds",clock)
	if not outside:
		grade.set_shader_parameter("chill",0.0)
		grade.set_shader_parameter("darkness",0.0)
	if view!=previous_view:
		if previous_view=="peephole" and h.night and h.day>=4: delayed_knock = true
		if view in ["fridge","kitchen","rear","hatch","storage"]:
			last_interaction = {"fridge":"You opened the fridge.","kitchen":"You stood at the sink.","rear":"You looked out. I saw you.","hatch":"You looked up.","storage":"You counted the bottles."}[view]
		if view in ["camp","drive","passenger","hatch","road"]: quiet = 0.85
		if view=="camp": wild.arrive(h)
		previous_view = view
	if last_interaction=="": last_interaction = "Still in the driver's seat."
	if camp: wild.tick(h,delta)
	var wet: bool = s.seasons.weather in ["drizzle","storm"] or h.stage.rain_mesh.emitting
	for pane in film:
		pane.visible = not camp and (wet or s.seasons.winter or s.seasons.weather=="fog")
		if pane.visible: pane.material_override.set_shader_parameter("ice",1.0 if s.seasons.winter else 0.15)
	next_sound -= delta
	if not available or h.sound.hush>0 or current!="":
		if room_tone.playing: room_tone.stop()
	elif next_sound<=0 and not s.no_cues:
		next_sound = rng.randf_range(9,24)
		var cue := ""
		var pitch := 1.0
		var point := Vector3(1.4,0.9,-1.7)
		if wet:
			cue = "drip"
			pitch = rng.randf_range(0.72,1.38)
			point = Vector3(rng.randf_range(-1.6,1.6),1.1,0.5)
		elif view=="drive" and h.water>0:
			cue = "splash"
			pitch = 0.59
		elif camp and h.night:
			cue = "howl"
			point = Vector3(-7,1,7)
		elif h.night and view=="room":
			cue = "creak"
			pitch = 0.56
		if cue!="":
			room_tone.stream = h.sound.get_sound(cue)
			room_tone.pitch_scale = pitch
			room_tone.global_position = h.camera.global_position+point
			room_tone.volume_db = -21
			room_tone.play()
	grade.set_shader_parameter("adapt",wild.adapt if camp else 1.0)
	if h.night and history.hp>h.health: history.scar = true
	history.hp = h.health
	scratch.visible = history.scar
	var name_now := str(s.passenger.get("name",""))
	if name_now=="" and history.visitor!="": history.voice = history.visitor
	history.visitor = name_now
	memory.visible = history.voice!=""
	if dial_light: dial_light.light_energy = (0.25+0.17*sin(clock*32)) if current=="radio" else 0.032
	for a in extras:
		if a.visible:
			var tint: Color = h.nightfall.subject(h,a.global_position) if h.nightfall.active else h.dusk.actors[0].modulate if h.companion.visible else (Color("8597aa") if h.night else Color("c8cfc9"))
			a.set_meta("dusk_base",tint)
			if h.interaction_visuals.highlighted_sprite!=a: a.modulate = tint
	if current=="" and available and not s.no_cues:
		quiet -= delta
		if quiet<0:
			quiet = rng.randf_range(24,43)
			schedule(h,view)
