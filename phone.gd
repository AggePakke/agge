extends CanvasLayer
# Still Here v0.92 (Agge): the phone is a thing. It buzzes, floats up in front
# of you (nobody holds it), lights the dark a little, and sinks again when you
# have read it. Everything it ever said is kept, so the book can show it.
# The battery is dead for good on the fifth day.
const BODY := Vector2(340,610)
const REST := Vector2(470,58)
const GONE := Vector2(470,760)
const DEAD_DAY := 5

signal closed

var h
var frame: Control
var column: VBoxContainer
var scroll: ScrollContainer
var older: TextureRect
var name_label: Label
var hint: Label
var shade: ColorRect
var glow: OmniLight3D
var open := false
var waiting := false
var next_click := false
var charge := 62
var signal_bars := 1
var clock_text := "18:41"
var wave: Control
var wave_on := false

func setup(host) -> void:
	h = host
	layer = 72
	visible = false
	h.add_child(self)
	shade = ColorRect.new()
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.color = Color(0.01,0.015,0.02,0.0)
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	shade.gui_input.connect(func(e): if e is InputEventMouseButton and e.pressed: next_click = true)
	add_child(shade)
	frame = Control.new()
	frame.size = BODY
	frame.position = GONE
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.draw.connect(draw_body)
	add_child(frame)
	name_label = text_label("",20,Color("e9e2cf"))
	name_label.position = Vector2(24,62)
	name_label.size = Vector2(292,30)
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	frame.add_child(name_label)
	scroll = ScrollContainer.new()
	scroll.position = Vector2(28,102)
	scroll.size = Vector2(284,408)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	scroll.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(scroll)
	column = VBoxContainer.new()
	column.custom_minimum_size = Vector2(284,0)
	column.add_theme_constant_override("separation",10)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	scroll.add_child(column)
	# Older messages fade out under the name instead of being cut in half.
	var fade := TextureRect.new()
	var ramp := GradientTexture2D.new()
	ramp.gradient = Gradient.new()
	ramp.gradient.set_color(0,Color("10181d"))
	ramp.gradient.set_color(1,Color("10181d00"))
	ramp.fill_to = Vector2(0,1)
	ramp.height = 32
	ramp.width = 4
	fade.texture = ramp
	fade.position = Vector2(26,102)
	fade.size = Vector2(288,34)
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(fade)
	older = fade
	older.visible = false
	hint = text_label("Click to go on",15,Color("7f8b93"))
	hint.position = Vector2(24,520)
	hint.size = Vector2(292,24)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	frame.add_child(hint)

func text_label(t: String, size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_font_override("font",h.ui.font)
	l.add_theme_font_size_override("font_size",size)
	l.add_theme_color_override("font_color",color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l

# A thick, scratched phone in the game's own pixels: 4x4 blocks.
func draw_body() -> void:
	var b := BODY
	var steps := [[0,24],[4,12],[8,8],[12,4],[24,0]]
	for pass_index in 3:
		var inset: float = [0.0,4.0,12.0][pass_index]
		var tone: Color = [Color("0e1013"),Color("2a2f35"),Color("15181c")][pass_index]
		for st in steps:
			var cut_x := float(st[1])
			var cut_y := float(st[0])
			frame.draw_rect(Rect2(Vector2(inset+cut_x,inset+cut_y),b-Vector2(inset+cut_x,inset+cut_y)*2.0),tone)
	# Glass, speaker and button.
	frame.draw_rect(Rect2(20,32,300,524),Color("10181d"))
	frame.draw_rect(Rect2(20,32,300,64),Color("1a262d"))
	frame.draw_rect(Rect2(20,96,300,4),Color("2b3d46"))
	frame.draw_rect(Rect2(148,18,44,4),Color("3a4148"))
	frame.draw_rect(Rect2(144,568,52,20),Color("22272c"))
	frame.draw_rect(Rect2(152,574,36,8),Color("363d44"))
	# The crack from the corner.
	var p := Vector2(320,440)
	for i in 14:
		frame.draw_rect(Rect2(p,Vector2(4,4)),Color(0.62,0.72,0.75,0.35))
		p += Vector2(-4.0*[1,0,1,2][i%4],4.0*[1,2,1,0][(i*3)%4])
	# Status line.
	var f: Font = h.ui.font
	frame.draw_string(f,Vector2(30,52),clock_text,HORIZONTAL_ALIGNMENT_LEFT,-1,15,Color("9fb0b8"))
	for i in 4: frame.draw_rect(Rect2(214+i*7,50-i*4,5,4+i*4),Color("9fb0b8") if i < signal_bars else Color("37464e"))
	var low := charge <= 15
	frame.draw_rect(Rect2(254,38,30,14),Color("9fb0b8"))
	frame.draw_rect(Rect2(256,40,26,10),Color("10181d"))
	frame.draw_rect(Rect2(284,42,3,6),Color("9fb0b8"))
	frame.draw_rect(Rect2(257,41,24.0*charge/100.0,8),Color("d6503f") if low else Color("8fbf7a"))
	if wave_on:
		var t := Time.get_ticks_msec()*0.001
		for i in 34:
			var high := 4.0+26.0*absf(sin(t*5.1+i*0.9)*sin(t*1.7+i*0.35))
			frame.draw_rect(Rect2(34+i*8,482-high*0.5,4,high),Color("8fbf7a") if i%2 else Color("6d9a5c"))

func bubble(who: String, words: String) -> void:
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var box := PanelContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var st := StyleBoxFlat.new()
	st.bg_color = {"me":Color("3f6b52"),"sys":Color(0,0,0,0)}.get(who,Color("33434c"))
	st.set_content_margin_all(10 if who != "sys" else 2)
	st.set_corner_radius_all(0)
	box.add_theme_stylebox_override("panel",st)
	var l := text_label(words,19 if who != "sys" else 15,Color("eee8d8") if who != "sys" else Color("7f8b93"))
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(minf(214.0,h.ui.font.get_string_size(words,HORIZONTAL_ALIGNMENT_LEFT,-1,19).x+4.0) if who != "sys" else 280.0,0)
	if who == "sys": l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(l)
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if who == "me":
		row.add_child(gap)
		row.add_child(box)
	else:
		row.add_child(box)
		row.add_child(gap)
	column.add_child(row)
	row.modulate.a = 0.0
	var t := create_tween()
	t.tween_property(row,"modulate:a",1.0,0.18)
	await get_tree().process_frame
	await get_tree().process_frame
	scroll.scroll_vertical = int(column.size.y)
	older.visible = scroll.scroll_vertical > 0

# A picture in the thread.
func photo(who: String, tex: Texture2D) -> void:
	await bubble(who," ")
	var row: Node = column.get_child(column.get_child_count()-1)
	var box: PanelContainer = row.get_child(1 if who == "me" else 0)
	for c in box.get_children(): c.queue_free()
	var r := TextureRect.new()
	r.texture = tex
	r.custom_minimum_size = Vector2(216,150)
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(r)
	await get_tree().process_frame

func buzz(times := 2) -> void:
	for i in times:
		if h.sound != null: h.sound.play_fx("buzz",-9.0)
		if open:
			var t := create_tween()
			for k in 6: t.tween_property(frame,"position:x",REST.x+(3.0 if k%2 else -3.0),0.03)
			t.tween_property(frame,"position:x",REST.x,0.03)
		await get_tree().create_timer(0.55).timeout

func rise() -> void:
	open = true
	visible = true
	h.message.text = ""
	for c in column.get_children(): c.queue_free()
	hint.visible = false
	frame.position = GONE
	var t := create_tween()
	t.tween_property(frame,"position",REST,0.55).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(shade,"color:a",0.42,0.4)
	if glow == null and h.camera != null:
		glow = OmniLight3D.new()
		glow.light_color = Color("a9d4e8")
		glow.omni_range = 1.8
		glow.position = Vector3(0,-0.15,-0.55)
		h.camera.add_child(glow)
	if glow != null:
		glow.light_energy = 0.0
		create_tween().tween_property(glow,"light_energy",0.55,0.5)
	await t.finished

func sink() -> void:
	wave_on = false
	var t := create_tween()
	t.tween_property(frame,"position",GONE,0.4).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.parallel().tween_property(shade,"color:a",0.0,0.35)
	if glow != null: t.parallel().tween_property(glow,"light_energy",0.0,0.3)
	await t.finished
	visible = false
	open = false
	closed.emit()

func wait_click(limit := 0.0) -> void:
	next_click = false
	waiting = true
	hint.visible = true
	var spent := 0.0
	while not next_click and is_inside_tree():
		await get_tree().process_frame
		spent += get_process_delta_time()
		if limit > 0.0 and spent > limit: break
	hint.visible = false
	waiting = false

func _input(e: InputEvent) -> void:
	if not open: return
	if e is InputEventKey and e.pressed and not e.echo:
		if e.keycode in [KEY_SPACE,KEY_ENTER,KEY_E,KEY_ESCAPE]: next_click = true
		get_viewport().set_input_as_handled()

func _process(_d: float) -> void:
	if wave_on: frame.queue_redraw()

# Messages one at a time. thread: [["cal","text"],["me",...],["sys",...]].
# keep: write them down for the book.
func read(title: String, thread: Array, keep := true, last_hint := "Put it away") -> void:
	name_label.text = title
	frame.queue_redraw()
	await rise()
	hint.text = "Click to go on"
	for i in thread.size():
		var one: Array = thread[i]
		if one[0] == "me": await get_tree().create_timer(0.35).timeout
		elif one[0] != "sys" and h.sound != null: h.sound.play_fx("buzz",-13.0)
		await bubble(str(one[0]),str(one[1]))
		if keep: note(title,str(one[0]),str(one[1]))
		hint.text = last_hint if i == thread.size()-1 else "Click to go on"
		await wait_click(0.0 if i == thread.size()-1 or one[0] != "sys" else 1.2)
	await sink()

# A reply: the choices are buttons on the glass. Returns the index.
func ask(title: String, thread: Array, answers: Array) -> int:
	name_label.text = title
	frame.queue_redraw()
	await rise()
	hint.text = "Click to go on"
	for i in thread.size():
		if h.sound != null: h.sound.play_fx("buzz",-13.0)
		await bubble(str(thread[i][0]),str(thread[i][1]))
		note(title,str(thread[i][0]),str(thread[i][1]))
		if i < thread.size()-1: await wait_click()
	var pick: int = await choose(answers)
	await bubble("me",answers[pick])
	note(title,"me",answers[pick])
	return pick

# Buttons on the glass. Returns which one.
func choose(answers: Array) -> int:
	hint.visible = false
	var picked := [-1]
	var bar := VBoxContainer.new()
	bar.custom_minimum_size = Vector2(280,0)
	bar.add_theme_constant_override("separation",8)
	bar.position = Vector2(30,550-54*answers.size())
	frame.add_child(bar)
	scroll.size.y = bar.position.y-scroll.position.y-10
	for i in answers.size():
		var b := Button.new()
		b.text = answers[i]
		b.theme = h.ui.base_theme
		b.custom_minimum_size = Vector2(280,46)
		b.pressed.connect(func(): picked[0] = i)
		bar.add_child(b)
	await get_tree().process_frame
	scroll.scroll_vertical = int(column.size.y)
	older.visible = scroll.scroll_vertical > 0
	while picked[0] < 0 and is_inside_tree(): await get_tree().process_frame
	bar.queue_free()
	scroll.size.y = 408
	return picked[0]

var tape: Array = []
func replay() -> void:
	for c in column.get_children(): c.queue_free()
	wave_on = true
	for i in tape.size():
		await bubble("cal",str(tape[i]))
		await wait_click()
	wave_on = false
	frame.queue_redraw()

# Voicemail: the voice as a moving line, the words as it says them.
func voicemail(title: String, lines: Array) -> void:
	name_label.text = title
	tape = lines
	await rise()
	wave_on = true
	hint.text = "Click to go on"
	await bubble("sys","Voicemail  ·  an hour old")
	for i in lines.size():
		if h.voices != null: h.voices.speak("cal",str(lines[i]),"scared")
		await bubble("cal",str(lines[i]))
		note(title,"cal",str(lines[i]))
		if i == lines.size()-1: wave_on = false
		frame.queue_redraw()
		if i < lines.size()-1: await wait_click()

func log_book() -> Array:
	return h.survival.story.phone

func note(title: String, who: String, words: String) -> void:
	if h.survival == null or who == "sys": return
	log_book().append([0 if h.before() else h.day,title,who,words])
