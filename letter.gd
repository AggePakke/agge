extends CanvasLayer
# v0.92: a letter is a piece of paper. It comes up close, you read it, you put
# it in the book. Nobody holds it.
var h
var sheet: Control
var open := false
var hint := "Click to keep it"

func read(host, text: String, from: String) -> void:
	h = host
	layer = 71
	h.add_child(self)
	open = true
	var dim := ColorRect.new()
	dim.color = Color(0.02,0.015,0.01,0.0)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.gui_input.connect(func(e): if e is InputEventMouseButton and e.pressed: away())
	add_child(dim)
	sheet = Control.new()
	sheet.size = Vector2(560,480)
	sheet.pivot_offset = sheet.size*0.5
	sheet.position = Vector2(360,760)
	sheet.rotation_degrees = -2.4
	sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(sheet)
	var back := Panel.new()
	back.add_theme_stylebox_override("panel",h.ui.paper(Color("d9cdb0"),Color("8a7a5a"),6))
	back.size = sheet.size
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sheet.add_child(back)
	# Folded in four, once.
	for r in [Rect2(8,238,544,3),Rect2(279,8,3,464)]:
		for i in 2:
			var fold := ColorRect.new()
			fold.position = r.position+Vector2(0,i*3) if r.size.x > r.size.y else r.position+Vector2(i*3,0)
			fold.size = r.size
			fold.color = Color(0.35,0.28,0.18,0.22) if i == 0 else Color(1,1,0.92,0.30)
			fold.mouse_filter = Control.MOUSE_FILTER_IGNORE
			sheet.add_child(fold)
	line(text,Rect2(48,44,464,350),27 if text.length() < 330 else 20,Color("2b2a33"))
	line(from,Rect2(48,396,464,40),24,Color("5b3a2e"),HORIZONTAL_ALIGNMENT_RIGHT)
	line(hint,Rect2(48,446,464,24),15,Color("8a7a5a"),HORIZONTAL_ALIGNMENT_CENTER)
	if h.sound != null: h.sound.yours("tear",-20.0,0.8)
	var t := create_tween()
	t.tween_property(sheet,"position:y",118.0,0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(dim,"color:a",0.55,0.4)

func line(t: String, r: Rect2, size: int, color: Color, side := HORIZONTAL_ALIGNMENT_LEFT) -> void:
	var l := Label.new()
	l.text = t
	l.add_theme_font_override("font",h.ui.font)
	l.add_theme_font_size_override("font_size",size)
	l.add_theme_color_override("font_color",color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.horizontal_alignment = side
	l.position = r.position
	l.size = r.size
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sheet.add_child(l)

func away() -> void:
	if not open: return
	open = false
	var t := create_tween()
	t.tween_property(sheet,"position:y",760.0,0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.tween_callback(queue_free)

func _input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo:
		if e.keycode in [KEY_ESCAPE,KEY_SPACE,KEY_ENTER,KEY_E]: away()
		get_viewport().set_input_as_handled()
