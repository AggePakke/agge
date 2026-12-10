extends RefCounted
# Still Here v17 interface. Simple drawn shapes instead of panels:
# heart (health), face (mood), bolts (energy), a round day badge,
# warning icons only when food or water runs low, and an arrow-shaped
# wooden sign to end the day or drive on.

const INK := Color("f1e7cf")
const DIM := Color("b9ad93")
const WOOD := Color("6b4a2c")
const WOOD_DARK := Color("3a2716")
const WOOD_LIGHT := Color("8a6239")
const RED := Color("c8443a")
const GOLD := Color("f0c24f")
const TEAL := Color("7fe3cf")

var h
var hud: Control
var font: Font
var sign: Control
var sign_hover := false
var tip_rects := {}
var peephole_theme: Theme
var base_theme: Theme

func setup(host) -> void:
	h = host
	font = ThemeDB.fallback_font
	base_theme = make_theme()
	peephole_theme = make_peephole_theme()
	h.theme = base_theme
	h.hud_title.hide()
	h.status.hide()
	h.hud_hint.hide()
	h.hud_controls.hide()
	hud = Control.new()
	hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.draw.connect(func(): draw_hud())
	h.add_child(hud)
	build_sign()
	# Message: one centred line of plain text near the bottom, no box.
	var m: Label = h.message
	m.position = Vector2(190,652)
	m.size = Vector2(860,50)
	m.custom_minimum_size = Vector2(860,0)
	m.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	m.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	m.add_theme_font_size_override("font_size",18)
	outline(m,6)
	h.choices.position = Vector2(0,598)
	h.choices.size = Vector2(1280,40)
	h.choices.alignment = BoxContainer.ALIGNMENT_CENTER
	var tag: Label = h.hover_label
	tag.add_theme_font_size_override("font_size",17)
	tag.add_theme_color_override("font_color",Color("ffe6a8"))
	outline(tag,5)

func outline(l: Label, size: int) -> void:
	l.add_theme_constant_override("outline_size",size)
	l.add_theme_color_override("font_outline_color",Color(0.02,0.02,0.02,0.85))
	l.add_theme_constant_override("shadow_offset_x",0)
	l.add_theme_constant_override("shadow_offset_y",2)
	l.add_theme_color_override("font_shadow_color",Color(0,0,0,0.5))

func pill(bg: Color, radius: int = 18) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.set_corner_radius_all(radius)
	s.content_margin_left = 18
	s.content_margin_right = 18
	s.content_margin_top = 7
	s.content_margin_bottom = 7
	return s

func make_theme() -> Theme:
	var t := Theme.new()
	t.set_stylebox("normal","Button",pill(Color(0.05,0.05,0.05,0.62)))
	t.set_stylebox("hover","Button",pill(Color(0.10,0.08,0.05,0.85)))
	t.set_stylebox("pressed","Button",pill(Color(0.18,0.13,0.07,0.9)))
	t.set_stylebox("disabled","Button",pill(Color(0.05,0.05,0.05,0.35)))
	t.set_stylebox("focus","Button",StyleBoxEmpty.new())
	t.set_color("font_color","Button",INK)
	t.set_color("font_hover_color","Button",GOLD)
	t.set_color("font_pressed_color","Button",GOLD)
	t.set_color("font_disabled_color","Button",Color(0.55,0.52,0.46,0.7))
	t.set_constant("outline_size","Button",4)
	t.set_color("font_outline_color","Button",Color(0,0,0,0.7))
	t.set_font_size("font_size","Button",17)
	var tip := pill(Color(0.04,0.04,0.04,0.9),6)
	t.set_stylebox("panel","TooltipPanel",tip)
	t.set_color("font_color","TooltipLabel",INK)
	t.set_color("font_color","Label",INK)
	return t

func make_peephole_theme() -> Theme:
	var t := make_theme()
	for state in ["normal","hover","pressed","disabled"]:
		var s := StyleBoxFlat.new()
		s.bg_color = Color(0.0,0.02,0.02,0.88) if state != "disabled" else Color(0,0.02,0.02,0.45)
		s.border_color = TEAL if state == "hover" else Color(TEAL,0.25)
		s.set_border_width_all(1)
		s.content_margin_left = 18
		s.content_margin_right = 18
		s.content_margin_top = 9
		s.content_margin_bottom = 9
		t.set_stylebox(state,"Button",s)
	t.set_color("font_color","Button",TEAL)
	t.set_color("font_hover_color","Button",Color("c9fff3"))
	t.set_color("font_disabled_color","Button",Color(TEAL,0.35))
	t.set_constant("outline_size","Button",0)
	return t

func set_peephole(on: bool) -> void:
	h.choices.theme = peephole_theme if on else null
	h.choices.position = Vector2(0,590) if on else Vector2(0,598)
	h.message.add_theme_color_override("font_color",TEAL if on else INK)

# ---------- Shapes ----------

func heart_points(c: Vector2, s: float) -> PackedVector2Array:
	var p := PackedVector2Array()
	for i in 40:
		var t := TAU*float(i)/40.0
		var x := 16.0*pow(sin(t),3)
		var y := -(13.0*cos(t) - 5.0*cos(2*t) - 2.0*cos(3*t) - cos(4*t))
		p.append(c + Vector2(x,y)*s/17.0)
	return p

func bolt_points(c: Vector2, s: float) -> PackedVector2Array:
	var raw := [Vector2(2,-10),Vector2(-6,1),Vector2(-0.5,1),Vector2(-3,10),Vector2(6,-2),Vector2(0.5,-2),Vector2(4,-10)]
	var p := PackedVector2Array()
	for v in raw: p.append(c + v*s/10.0)
	return p

func drop_points(c: Vector2, s: float) -> PackedVector2Array:
	var p := PackedVector2Array()
	p.append(c + Vector2(0,-1.15)*s)
	for i in 17:
		var a := PI*0.15 - PI*1.3*float(i)/16.0
		p.append(c + Vector2(cos(a),-sin(a))*s*0.72 + Vector2(0,0.18*s))
	return p

func fill_clip(poly: PackedVector2Array, level: float, color: Color) -> void:
	var r := Rect2(Vector2(-10000,0),Vector2(20000,10000))
	var top := 1e9
	var bottom := -1e9
	for v in poly:
		top = minf(top,v.y)
		bottom = maxf(bottom,v.y)
	var y := lerpf(bottom,top,clampf(level,0,1))
	var clip := PackedVector2Array([Vector2(-10000,y),Vector2(10000,y),Vector2(10000,10000),Vector2(-10000,10000)])
	for piece in Geometry2D.intersect_polygons(poly,clip):
		hud.draw_colored_polygon(piece,color)

func shape(poly: PackedVector2Array, fill: Color, level: float, empty: Color) -> void:
	hud.draw_colored_polygon(poly,empty)
	if level > 0: fill_clip(poly,level,fill)
	var closed := poly.duplicate()
	closed.append(poly[0])
	hud.draw_polyline(closed,Color(0.04,0.03,0.02,0.95),2.0,true)

func text(at: Vector2, value: String, size: int, color: Color, align := HORIZONTAL_ALIGNMENT_CENTER, width := 80.0) -> void:
	hud.draw_string_outline(font,at - Vector2(width*0.5 if align == HORIZONTAL_ALIGNMENT_CENTER else 0.0,0),value,align,width,size,5,Color(0,0,0,0.85))
	hud.draw_string(font,at - Vector2(width*0.5 if align == HORIZONTAL_ALIGNMENT_CENTER else 0.0,0),value,align,width,size,color)

func draw_hud() -> void:
	if h.survival == null: return
	tip_rects.clear()
	var s = h.survival
	# Health heart
	var heart_c := Vector2(40,40)
	shape(heart_points(heart_c,17),RED,h.health/100.0,Color(0.12,0.05,0.05,0.75))
	tip_rects["Helbred %d/100" % h.health] = Rect2(heart_c-Vector2(20,20),Vector2(40,40))
	# Mood face
	var face_c := Vector2(88,40)
	var mood: int = s.mood
	var face_col := Color("e2b65a").lerp(Color("7d8a96"),1.0-mood/100.0)
	hud.draw_circle(face_c,16,face_col)
	hud.draw_arc(face_c,16,0,TAU,40,Color(0.04,0.03,0.02,0.95),2.0,true)
	hud.draw_circle(face_c+Vector2(-5.5,-4),2.2,Color(0.1,0.07,0.05))
	hud.draw_circle(face_c+Vector2(5.5,-4),2.2,Color(0.1,0.07,0.05))
	var curve := (mood-50)/50.0*5.0
	var mouth := PackedVector2Array()
	for i in 9:
		var x := -7.0+14.0*i/8.0
		mouth.append(face_c+Vector2(x,6.0 + curve*(1.0-pow(x/7.0,2)) - curve*0.5))
	hud.draw_polyline(mouth,Color(0.1,0.07,0.05),2.2,true)
	tip_rects["Humør %d · %s" % [mood,s.mood_word()]] = Rect2(face_c-Vector2(18,18),Vector2(36,36))
	# Energy bolts
	var max_energy := maxi(3,h.energy)
	for i in max_energy:
		var c := Vector2(126+i*22,40)
		var full: bool = i < h.energy
		shape(bolt_points(c,17),GOLD,1.0 if full else 0.0,Color(0.1,0.09,0.06,0.7))
	tip_rects["Energi %d · hver handling koster 1" % h.energy] = Rect2(Vector2(112,20),Vector2(22*max_energy+6,40))
	# Low supply warnings, only when needed
	var wx := 126+max_energy*22+18
	if h.food <= 1:
		var c := Vector2(wx,40)
		hud.draw_rect(Rect2(c-Vector2(9,11),Vector2(18,22)),Color("a9a29a"))
		hud.draw_rect(Rect2(c-Vector2(9,4),Vector2(18,8)),Color("b9533f"))
		hud.draw_rect(Rect2(c-Vector2(9,11),Vector2(18,22)),Color(0.04,0.03,0.02),false,2.0)
		badge(c+Vector2(10,-11))
		tip_rects["Næsten ingen mad i køleskabet (%d)" % h.food] = Rect2(c-Vector2(14,14),Vector2(28,28))
		wx += 34
	if h.water <= 2:
		var c := Vector2(wx,42)
		shape(drop_points(c,13),Color("6fa9c9"),1.0,Color.TRANSPARENT)
		badge(c+Vector2(10,-13))
		tip_rects["Næsten tom vanddunk (%d L)" % h.water] = Rect2(c-Vector2(14,16),Vector2(28,30))
	# Day badge, top right
	var day_c := Vector2(1234,44)
	hud.draw_circle(day_c,27,Color("e7dcc2"))
	hud.draw_arc(day_c,27,0,TAU,48,Color(0.04,0.03,0.02),3.0,true)
	hud.draw_arc(day_c,22,0,TAU,48,Color(0.45,0.38,0.28),1.5,true)
	hud.draw_string(font,day_c+Vector2(-40,-5),"DAG",HORIZONTAL_ALIGNMENT_CENTER,80,10,Color(0.3,0.25,0.18))
	hud.draw_string(font,day_c+Vector2(-40,14),str(h.day),HORIZONTAL_ALIGNMENT_CENTER,80,22,Color(0.12,0.09,0.06))
	tip_rects["Dag %d" % h.day] = Rect2(day_c-Vector2(28,28),Vector2(56,56))

func badge(c: Vector2) -> void:
	hud.draw_circle(c,7,RED)
	hud.draw_arc(c,7,0,TAU,20,Color(0.04,0.03,0.02),1.5,true)
	hud.draw_string(font,c+Vector2(-10,4.5),"!",HORIZONTAL_ALIGNMENT_CENTER,20,13,Color.WHITE)

# ---------- Wooden arrow sign ----------

func build_sign() -> void:
	sign = Control.new()
	sign.position = Vector2(1066,640)
	sign.size = Vector2(196,58)
	sign.mouse_filter = Control.MOUSE_FILTER_STOP
	sign.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	sign.draw.connect(func(): draw_sign())
	sign.mouse_entered.connect(func():
		sign_hover = true
		sign.queue_redraw())
	sign.mouse_exited.connect(func():
		sign_hover = false
		sign.queue_redraw())
	sign.gui_input.connect(func(e):
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			if h.looking_forward: h.v4.drive()
			else: h.next_day())
	h.add_child(sign)

func sign_text() -> String:
	return "KØR VIDERE" if h.looking_forward else "SLUT DAGEN"

func draw_sign() -> void:
	var w := 182.0
	var hgt := 44.0
	var o := Vector2(4,8)
	var body := PackedVector2Array([o,o+Vector2(w-26,0),o+Vector2(w,hgt*0.5),o+Vector2(w-26,hgt),o+Vector2(0,hgt)])
	var shadow := PackedVector2Array()
	for v in body: shadow.append(v+Vector2(3,4))
	sign.draw_colored_polygon(shadow,Color(0,0,0,0.45))
	sign.draw_colored_polygon(body,WOOD_LIGHT if sign_hover else WOOD)
	for i in 3:
		var y := o.y + 9 + i*13
		sign.draw_line(Vector2(o.x+6,y),Vector2(o.x+w-34+ (8 if i == 1 else 0),y),Color(WOOD_DARK,0.35),1.0)
	var closed := body.duplicate()
	closed.append(body[0])
	sign.draw_polyline(closed,WOOD_DARK,3.0,true)
	for nail in [o+Vector2(9,9),o+Vector2(9,hgt-9)]:
		sign.draw_circle(nail,2.2,Color("2a1d12"))
	var label := sign_text()
	sign.draw_string_outline(font,o+Vector2(14,29),label,HORIZONTAL_ALIGNMENT_LEFT,-1,19,5,WOOD_DARK)
	sign.draw_string(font,o+Vector2(14,29),label,HORIZONTAL_ALIGNMENT_LEFT,-1,19,Color("ffe9b8") if sign_hover else Color("f3dcaa"))

# ---------- Per frame ----------

func update() -> void:
	if hud != null: hud.queue_redraw()
	if sign != null: sign.queue_redraw()

func process_hover() -> void:
	var tag: Label = h.hover_label
	var mouse: Vector2 = h.get_global_mouse_position()
	if tag.text.is_empty():
		for key in tip_rects:
			if tip_rects[key].has_point(mouse):
				tag.text = key
				break
	if tag.text.is_empty():
		tag.hide()
		return
	tag.show()
	tag.size = Vector2.ZERO
	var at := mouse + Vector2(18,16)
	at.x = minf(at.x,1270-tag.size.x)
	at.y = minf(at.y,700-tag.size.y)
	tag.position = at

func show_hud(visible: bool) -> void:
	hud.visible = visible
	var free: bool = h.detail_mode.is_empty() and not h.event_active and not h.animation_busy
	sign.visible = visible and free
	if visible and sign.visible: sign.queue_redraw()
