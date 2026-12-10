extends RefCounted
# Still Here v16 interface: a shared theme, a compact needs panel,
# a bottom message strip and a floating hover tag.

const INK := Color("efe4c8")
const DIM := Color("a99f88")
const GOLD := Color("f2c77b")
const PANEL := Color(0.075,0.09,0.09,0.86)
const EDGE := Color("6f6148")

var h
var hud: PanelContainer
var day_label: Label
var values := {}
var bars := {}
var stones: Array[Panel] = []
var mood_caption: Label
var bottom: PanelContainer

func setup(host) -> void:
	h = host
	h.theme = make_theme()
	h.hud_title.hide()
	h.status.hide()
	build_hud()
	build_bottom()
	h.choices.position = Vector2(16,566)
	h.hover_label.add_theme_stylebox_override("normal",flat(Color(0.06,0.07,0.07,0.9),GOLD,1,6,4))
	h.hover_label.add_theme_font_size_override("font_size",16)
	h.hover_label.add_theme_color_override("font_color",Color("ffe2a1"))

func flat(bg: Color, border: Color, width: int, mx: int, my: int) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(width)
	s.set_corner_radius_all(3)
	s.content_margin_left = mx
	s.content_margin_right = mx
	s.content_margin_top = my
	s.content_margin_bottom = my
	return s

func card_style() -> StyleBoxFlat:
	var s := flat(Color(0.07,0.085,0.085,0.94),Color("8a7754"),2,22,18)
	s.shadow_color = Color(0,0,0,0.55)
	s.shadow_size = 10
	return s

func make_theme() -> Theme:
	var t := Theme.new()
	t.set_stylebox("normal","Button",flat(Color(0.10,0.12,0.115,0.92),EDGE,1,14,7))
	t.set_stylebox("hover","Button",flat(Color(0.17,0.16,0.12,0.96),GOLD,1,14,7))
	t.set_stylebox("pressed","Button",flat(Color(0.25,0.20,0.12,0.98),GOLD,2,14,7))
	t.set_stylebox("focus","Button",StyleBoxEmpty.new())
	t.set_stylebox("disabled","Button",flat(Color(0.08,0.09,0.09,0.6),Color(0.3,0.3,0.27),1,14,7))
	t.set_color("font_color","Button",INK)
	t.set_color("font_hover_color","Button",Color("ffe2a1"))
	t.set_color("font_pressed_color","Button",Color("ffe2a1"))
	t.set_color("font_disabled_color","Button",Color(0.5,0.48,0.42))
	t.set_stylebox("panel","TooltipPanel",flat(Color(0.06,0.07,0.07,0.95),GOLD,1,8,6))
	t.set_color("font_color","TooltipLabel",INK)
	t.set_color("font_color","Label",INK)
	t.set_color("font_shadow_color","Label",Color(0,0,0,0.6))
	t.set_constant("shadow_offset_x","Label",1)
	t.set_constant("shadow_offset_y","Label",1)
	return t

func small(text: String, color: Color = DIM, size: int = 12) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size",size)
	l.add_theme_color_override("font_color",color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l

func stat(row: HBoxContainer, key: String, caption: String, bar_color: Color = Color.TRANSPARENT) -> void:
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation",1)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(small(caption))
	var v := small("",INK,19)
	col.add_child(v)
	values[key] = v
	if bar_color.a > 0:
		var bar := ProgressBar.new()
		bar.show_percentage = false
		bar.custom_minimum_size = Vector2(86,5)
		bar.max_value = 100
		bar.add_theme_stylebox_override("background",flat(Color(1,1,1,0.10),Color.TRANSPARENT,0,0,0))
		bar.add_theme_stylebox_override("fill",flat(bar_color,Color.TRANSPARENT,0,0,0))
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		col.add_child(bar)
		bars[key] = bar
	row.add_child(col)

func divider(row: HBoxContainer) -> void:
	var line := ColorRect.new()
	line.color = Color(EDGE,0.7)
	line.custom_minimum_size = Vector2(1,38)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(line)

func build_hud() -> void:
	hud = PanelContainer.new()
	hud.position = Vector2(14,12)
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_theme_stylebox_override("panel",flat(PANEL,EDGE,1,14,8))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation",16)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(row)
	var title := VBoxContainer.new()
	title.add_theme_constant_override("separation",0)
	title.add_child(small("STILL HERE",GOLD,12))
	day_label = small("DAG 01",INK,22)
	title.add_child(day_label)
	row.add_child(title)
	divider(row)
	stat(row,"food","MAD")
	stat(row,"water","VAND")
	stat(row,"health","HELBRED",Color("b6574a"))
	stat(row,"mood","HUMØR",Color("c9a65a"))
	divider(row)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation",4)
	col.add_child(small("ENERGI"))
	var stone_row := HBoxContainer.new()
	stone_row.add_theme_constant_override("separation",5)
	for i in 3:
		var stone := Panel.new()
		stone.custom_minimum_size = Vector2(17,17)
		stone.mouse_filter = Control.MOUSE_FILTER_IGNORE
		stone_row.add_child(stone)
		stones.append(stone)
	col.add_child(stone_row)
	row.add_child(col)
	h.add_child(hud)

func build_bottom() -> void:
	bottom = PanelContainer.new()
	bottom.position = Vector2(14,620)
	bottom.custom_minimum_size = Vector2(1252,86)
	bottom.size = Vector2(1252,86)
	bottom.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var s := flat(PANEL,EDGE,1,16,9)
	bottom.add_theme_stylebox_override("panel",s)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation",4)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bottom.add_child(box)
	h.add_child(bottom)
	h.message.reparent(box,false)
	h.message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	h.message.custom_minimum_size = Vector2(1210,46)
	h.message.add_theme_font_size_override("font_size",17)
	h.message.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	h.hud_hint.reparent(box,false)
	h.hud_hint.add_theme_font_size_override("font_size",13)
	h.hud_hint.add_theme_color_override("font_color",DIM)
	h.hud_hint.text = "Mellemrum · vend sædet     Højre mus · kig     K · køkken     L · lommelygte     Esc · tilbage"

func update() -> void:
	if hud == null: return
	var s = h.survival
	day_label.text = "DAG %02d" % h.day
	values.food.text = "%d" % h.food
	values.water.text = "%d/%d L" % [h.water,h.WATER_CAPACITY]
	values.health.text = "%d" % h.health
	bars.health.value = h.health
	var mood: int = s.mood if s != null else 60
	values.mood.text = "%d · %s" % [mood,s.mood_word() if s != null else ""]
	bars.mood.value = mood
	values.food.add_theme_color_override("font_color",Color("e58a6f") if h.food <= 1 else INK)
	values.water.add_theme_color_override("font_color",Color("e58a6f") if h.water <= 2 else INK)
	for i in stones.size():
		var full: bool = i < h.energy
		var st := flat(Color("d9b46a") if full else Color(1,1,1,0.06),Color("f2d491") if full else Color(EDGE,0.8),1,0,0)
		st.set_corner_radius_all(9)
		stones[i].add_theme_stylebox_override("panel",st)

func process_hover() -> void:
	var tag: Label = h.hover_label
	if tag.text.is_empty():
		tag.hide()
		return
	tag.show()
	tag.size = Vector2.ZERO
	var mouse: Vector2 = h.get_global_mouse_position()
	var at := mouse + Vector2(18,16)
	at.x = minf(at.x,1270-tag.size.x)
	at.y = minf(at.y,600-tag.size.y)
	tag.position = at
