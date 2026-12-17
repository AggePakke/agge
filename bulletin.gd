extends CanvasLayer
const LINES = ["We interrupt this program with an emergency bulletin.", "A zombie outbreak has been confirmed in the city.", "These pictures came in from the hospital just minutes ago.", "The people you see here were pronounced dead this morning.", "An evacuation order is now in effect. Pack what you can carry.", "If you're still in the city, leave now."]
const TIMES = [2.3, 6.08, 9.64, 13.65, 17.41, 22.77]
var hp
var cam: Camera3D
var time := 0.0
var playback_time := 0.0
var off := -1.0
var movie: VideoStreamPlayer
var screen: Sprite3D
var book: Node3D
var glow: OmniLight3D
var warm: OmniLight3D
var sub: Label
var notes
var curtain: ColorRect
var hidden_items: Array = []
var running := true
var stage := "sofa"

func caption(parent: Node,words: String,at: Vector2,wh: Vector2,size: int):
	var l := Label.new()
	l.position = at
	l.size = wh
	l.text = words
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_override("font",hp.font)
	l.add_theme_font_size_override("font_size",size)
	l.add_theme_color_override("font_color",Color("f1e7cd"))
	parent.add_child(l)
	return l

func bar(parent: Node,at: Vector2,wh: Vector2,color: String):
	var b := ColorRect.new()
	b.position = at
	b.size = wh
	b.color = Color(color)
	parent.add_child(b)
	return b

func light(at: Vector3, tint: String, energy: float):
	var l := OmniLight3D.new()
	l.position = at
	l.light_color = Color(tint)
	l.light_energy = energy
	l.omni_range = 3.8
	hp.root.add_child(l)
	return l

func start(house):
	hp = house
	cam = hp.camera
	layer = 76
	hp.add_child(self)
	hp.layer.visible = false
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
	for a in hp.root.get_children():
		if a is Area3D and a.visible and (a.position.distance_to(Vector3(2,0.5,2.4))<0.92 or a.position.distance_to(Vector3(4.1,0.6,3.8))<0.86):
			hidden_items.append(a)
			a.hide()
	# The legacy TV has a separate emissive face and flicker lamp.
	# Let the movie supply the light and leave the glass dark after it ends.
	var lamp: OmniLight3D = hp.scare.tv
	if lamp:
		lamp.hide()
		var face: StandardMaterial3D = lamp.get_meta("screen")
		face.emission_enabled = false
		face.albedo_color = Color("19222c")
	movie = VideoStreamPlayer.new()
	movie.stream = load("res://art/north_channel.ogv")
	movie.volume_db = -3
	movie.position = Vector2(-900,-900)
	add_child(movie)
	movie.finished.connect(switch_off)
	movie.play()
	screen = Sprite3D.new()
	screen.texture = movie.get_video_texture()
	screen.position = Vector3(3.944,0.80,3.6)
	screen.rotation.y = -PI/2
	screen.pixel_size = 0.0014
	screen.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	screen.shaded = false
	hp.root.add_child(screen)
	glow = light(Vector3(3.66,0.87,3.58),"98cfff",0.9)
	warm = light(Vector3(1.6,1.8,1.83),"ffc686",0.52)
	book = Node3D.new()
	hp.root.add_child(book)
	book.position = Vector3(1.95,0.49,2.47)
	book.rotation.y = -0.22
	hp.bx(Vector3.ZERO,Vector3(0.33,0.035,0.245),hp.flat("67382a"),book)
	hp.bx(Vector3(0,0.005,0),Vector3(0.329,0.019,0.249),hp.flat("e5c597"),book)
	hp.bx(Vector3(0,0.019,-0.109),Vector3(0.332,0.008,0.024),hp.flat("332823"),book)
	hp.bx(Vector3(0,0.019,0.082),Vector3(0.331,0.006,0.011),hp.flat("30251c"),book)
	hp.bx(Vector3(0.055,0.019,-0.01),Vector3(0.084,0.003,0.13),hp.flat("ddc7a2"),book)
	for i in 3: hp.bx(Vector3(0.072-i*0.017,0.022,-0.01),Vector3(0.004,0.002,0.08-i*0.013),hp.flat("63513e"),book)
	bar(self,Vector2.ZERO,Vector2(1280,52),"110f0d")
	bar(self,Vector2(0,652),Vector2(1280,68),"110f0d")
	sub = caption(self,"",Vector2(0,654),Vector2(1280,55),26)
	caption(self,"Esc  Skip",Vector2(1100,8),Vector2(158,35),18).modulate.a = 0.75
	curtain = bar(self,Vector2.ZERO,Vector2(1280,720),"100e0b")
	frame(0.0)

func shot(from: Vector3,to: Vector3,fov: float):
	cam.global_position = hp.root.global_position+from
	cam.look_at(hp.root.global_position+to)
	cam.fov = fov

func switch_off():
	if off >= 0 or not running: return
	off = time
	screen.hide()
	screen.texture = null
	glow.light_energy = 0.0
	movie.paused = true
	sub.text = ""
	hp.h.sound.play_fx("shutter",-13,0.74)

func frame(dt: float):
	time += dt
	curtain.color.a = 1.0-smoothstep(0.0,0.8,time)
	var tv := Vector3(3.944,0.8,3.6)
	var seat := Vector3(0.75,1.14,2.48)
	var focus := smoothstep(0.75,3.8,time)
	shot(seat,Vector3(3.4,0.59,3.26).lerp(tv,focus),lerpf(49,8.35,focus))
	if off<0:
		glow.light_energy = 0.8+0.07*sin(time*25)
		playback_time = movie.stream_position
		sub.text = ""
		for i in TIMES.size():
			var until: float = TIMES[i+1]-0.18 if i+1<TIMES.size() else INF
			if playback_time>=TIMES[i] and playback_time<until: sub.text = LINES[i]
		if playback_time >= 25.20 or time>29.0: switch_off()
		return
	var t := time-off
	var tilt := smoothstep(0.45,2.4,t)
	var lift := smoothstep(2.65,3.85,t)
	book.position = Vector3(1.95,0.49,2.47).lerp(Vector3(1.42,0.87,2.47),lift)
	book.rotation.z = lift*0.96
	book.rotation.y = -0.22+lift*0.22
	shot(seat,tv.lerp(book.position,tilt),8.35+26*tilt+15*sin(tilt*PI))
	stage = "table"
	if t>0.38 and t<3.55: sub.text = "Cal left his road book on the table."
	else: sub.text = ""
	if t>=3.55 and notes==null:
		notes = preload("res://field_notes.gd").new()
		notes.setup(self,true)
		book.hide()
		hp.h.sound.play_fx("tear",-23,0.84)
	if notes:
		stage = "notes"
		if t>=10.5 and notes.page==0:
			notes.show_page(1)
			hp.h.sound.play_fx("tear",-22,0.91)
		if t>=18.3 and notes.page==1:
			notes.show_page(2)
			hp.h.sound.play_fx("tear",-22,0.95)
		if t>=25.8:
			notes.layer = 75
			curtain.color.a = smoothstep(25.8,26.35,t)
		if t>=26.35:
			notes.visible = false
			curtain.color.a = 1.0
			finish()

func _process(delta: float):
	if running: frame(delta)

func finish():
	if not running: return
	running = false
	movie.stop()
	for obj in [screen,glow,warm,book]: obj.queue_free()
	for a in hidden_items: a.show()
	hp.start_clock()
	hp.fade.color.a = 1.0
	hp.create_tween().tween_property(hp.fade,"color:a",0.0,0.32)
	queue_free()

func _input(e: InputEvent):
	if not running: return
	if e is InputEventKey and e.pressed and e.keycode==KEY_ESCAPE: finish()
	get_viewport().set_input_as_handled()

