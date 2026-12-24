extends RefCounted
# Still Here v18 interface. Hand-placed pixel icons (16x16, drawn at 3x)
# for health, hunger, thirst, mood and energy; a pixel wooden sign to end
# the day; pixel fonts and stepped-corner pixel boxes for speech and choices.

const PX := 3.0
# v35: the needs icons are the most important thing on screen; drawn at 4x.
const HUD_PX := 4.0
const INK := Color("efe3c6")
const DIM := Color("b3a68a")
const GOLD := Color("e9c46a")
const TEAL := Color("86e0c8")

const PAL := {
	"o":Color("1b1410"),
	"h":Color("a8433a"),"H":Color("d9806a"),"d":Color("6b2824"),
	"b":Color("5d8ea6"),"W":Color("b8dde2"),"B":Color("3b6278"),
	"s":Color("8f8a7e"),"S":Color("cfc8b6"),"r":Color("8a3f2c"),"R":Color("5c2a1f"),"Y":Color("cfa75a"),"y":Color("ead28f"),
	"e":Color("d8a93f"),"E":Color("f4dc86"),"k":Color("98712a"),
	"f":Color("caa264"),"F":Color("e3c38a"),"g":Color("8f6e3e"),
	"w":Color("7a5233"),"v":Color("9b6b40"),"V":Color("b98a55"),"n":Color("3a2716"),"t":Color("f3dfb0"),
	"O":Color("f0932f"),"Q":Color("ffb43a"),
}

const THERM := [
	"................",
	"......oooo......",
	".....oSSSSo.....",
	".....oShhSo.oo..",
	".....oShhSo.....",
	".....oShhSo.oo..",
	".....oShhSo.....",
	".....oShhSo.oo..",
	".....oShhSo.....",
	".....oShhSo.oo..",
	"....oShhhhSo....",
	"...oShhHhhhSo...",
	"...oShHHhhhSo...",
	"...oShhhhhdSo...",
	"....oSddddSo....",
	".....oooooo.....",
]
const HEART := [
	"................",
	"................",
	"...ooo....ooo...",
	"..oHHho..ohhdo..",
	".oHHhhhoohhhhdo.",
	".oHhhhhhhhhhhdo.",
	".ohhhhhhhhhhhdo.",
	".ohhhhhhhhhhhdo.",
	"..ohhhhhhhhhdo..",
	"...ohhhhhhhdo...",
	"....ohhhhhdo....",
	".....ohhhdo.....",
	"......ohdo......",
	".......oo.......",
	"................",
	"................",
]
const CAN := [
	"................",
	"................",
	"...oooooooooo...",
	"..oSSSSSSSSSSo..",
	"..osssssssssso..",
	"...oooooooooo...",
	"..oyYYYYYYYYro..",
	"..oyrrrrrrrrRo..",
	"..oyrYYyyYYrRo..",
	"..oyrYyyyyYrRo..",
	"..oyrrrrrrrrRo..",
	"..oyYYYYYYYYro..",
	"...oooooooooo...",
	"..osssssssssso..",
	"...oooooooooo...",
	"................",
]
const DROP := [
	"................",
	".......oo.......",
	"......obbo......",
	"......obbo......",
	".....obbbbo.....",
	".....obbbbo.....",
	"....obbbbbbo....",
	"...obWbbbbbbo...",
	"...obWbbbbbBo...",
	"..obWWbbbbbbBo..",
	"..obWbbbbbbbBo..",
	"..obbbbbbbbbBo..",
	"...obbbbbbbBo...",
	"....oBbbbBBo....",
	".....oooooo.....",
	"................",
]
const BOLT := [
	"................",
	".........oooo...",
	"........oEEeo...",
	".......oEEeo....",
	"......oEEeo.....",
	".....oEEeo......",
	"....oEEeeooooo..",
	"...oEeeeeeeeko..",
	"...ooooooeeko...",
	"........oeko....",
	".......oeko.....",
	"......oeko......",
	".....oeko.......",
	"....oko.........",
	"....oo..........",
	"................",
]

# v0.91: the camper itself, seen from the side.
# The sun off Codex' daylight arc, on its own.
const SUN := [
	"........QQ........",
	"........QQ........",
	"..Q.....QQ.....Q..",
	"...Q..........Q...",
	"....Q.oooooo.Q....",
	".....ootttEoo.....",
	"....ootttEEEoo....",
	"....otttEEEEEo....",
	"QQQ.ottEEEEEOo.QQQ",
	"QQQ.otEEEEEOOo.QQQ",
	"....oEEEEEOOOo....",
	"....ooEEEOOOoo....",
	".....ooEOOOoo.....",
	"....Q.oooooo.Q....",
	"...Q..........Q...",
	"..Q.....QQ.....Q..",
	"........QQ........",
	"........QQ........",
]

const VAN := [
	"................",
	"................",
	"..oooooooooooo..",
	".oFFFFFFFFFFFFo.",
	".ottttttttttttoo",
	".otoooootoooowBo",
	".otoBWbotoBboWBo",
	".otoBbbotoBbowbo",
	".otoooootoootwoo",
	".orrrrrrrrrrrrro",
	".orRrrrrrRrrrrro",
	".ottoootttoootto",
	".oooSsSoooSsSooo",
	"...osSso.osSso..",
	"....ooo...ooo...",
	"................",
]

const JERRY := [
	"................",
	"...oooooo.......",
	"...oSSSSo..ooo..",
	"..oooooooooyyo..",
	"..oHHHHHHHHhoo..",
	"..oHhhhhhhhhdo..",
	"..oHhHhhhhHhdo..",
	"..oHhhHhhHhhdo..",
	"..oHhhhHHhhhdo..",
	"..oHhhhHHhhhdo..",
	"..oHhhHhhHhhdo..",
	"..oHhHhhhhHhdo..",
	"..oHhhhhhhhhdo..",
	"..ohdddddddddo..",
	"...oooooooooo...",
	"................",
]

var h
var hud: Control
var font: Font
var font_bold: FontVariation
var mono: Font
var logo: Font
var sign: Control
var sign_hover := false
var tip_rects := {}
var peephole_theme: Theme
var base_theme: Theme
var icons := {}
var sky_icons := {}
var empty_icons := {}
var sign_tex: Texture2D
var sign_tex_hover: Texture2D

func setup(host) -> void:
	h = host
	# v35: Pixelify's "fi" ligature drew as "A" (the fire -> "the Are"); ligatures off.
	var plain := FontVariation.new()
	plain.base_font = load("res://fonts/StillHereText.ttf")
	plain.opentype_features = {TextServerManager.get_primary_interface().name_to_tag("liga"):0}
	font = plain
	font_bold = FontVariation.new()
	font_bold.base_font = font
	font_bold.variation_embolden = 0.55
	mono = load("res://fonts/VT323.ttf")
	# v0.100 (Agge): Pixelify's C, J and F were hard to tell apart in small
	# print. Everything you read is VT323 now, 30 % larger at the same size
	# (fonts/StillHereText.ttf, made from VT323). Pixelify is for the logo and
	# for painted signs.
	logo = load("res://fonts/PixelifySans.ttf")
	for pair in [["heart",HEART],["can",CAN],["drop",DROP],["bolt",BOLT],["jerry",JERRY],["therm",THERM],["van",VAN]]:
		var img := icon_image(pair[1])
		# v63 (Agge): finer 32x32 icons from art/hud_<name>.png when present
		# (Codex can replace those files with the same names).
		var path := "res://art/hud_%s.png" % pair[0]
		if ResourceLoader.exists(path):
			img = (load(path) as Texture2D).get_image()
			img.convert(Image.FORMAT_RGBA8)
		icons[pair[0]] = ImageTexture.create_from_image(img)
		empty_icons[pair[0]] = ImageTexture.create_from_image(faded(img))
		# v64: an optional hand-made empty version, art/hud_<name>_empty.png.
		var empty_path := "res://art/hud_%s_empty.png" % pair[0]
		if ResourceLoader.exists(empty_path):
			var ei: Image = (load(empty_path) as Texture2D).get_image()
			empty_icons[pair[0]] = ImageTexture.create_from_image(ei)
	sign_tex = ImageTexture.create_from_image(sign_image(false))
	sign_tex_hover = ImageTexture.create_from_image(sign_image(true))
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
	hud.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	hud.draw.connect(func(): draw_hud())
	h.add_child(hud)
	build_sign()
	build_diary_button()
	var m: Label = h.message
	m.position = Vector2(190,650)
	m.size = Vector2(860,50)
	m.custom_minimum_size = Vector2(860,0)
	m.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	m.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	m.add_theme_font_size_override("font_size",20)
	m.add_theme_font_override("font",font)
	m.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	RenderingServer.frame_pre_draw.connect(before_draw)
	note_box = paper(Color("d9c79c"),Color("8a6f48"),4)
	m.add_theme_stylebox_override("normal",note_box)
	m.add_theme_color_override("font_color",PENCIL)
	m.add_theme_color_override("font_shadow_color",Color(0,0,0,0))
	h.choices.position = Vector2(0,596)
	h.choices.size = Vector2(1280,40)
	h.choices.custom_minimum_size = Vector2(1280,0)
	h.choices.alignment = FlowContainer.ALIGNMENT_CENTER
	h.choices.add_theme_constant_override("h_separation",10)
	h.choices.add_theme_constant_override("v_separation",8)
	h.choices_base_y = 596.0
	var tag: Label = h.hover_label
	tag.add_theme_font_size_override("font_size",20)
	tag.add_theme_color_override("font_color",Color("ffe6a8"))
	tag.add_theme_font_override("font",font)
	tag.add_theme_color_override("font_color",PENCIL)
	tag.add_theme_color_override("font_shadow_color",Color(0,0,0,0))
	tag.add_theme_stylebox_override("normal",paper(Color("e6d6ad"),Color("8a6f48"),2))
	var bubble: PanelContainer = h.stage.dialogue
	bubble.add_theme_stylebox_override("panel",speech_box())
	h.stage.dialogue_text.add_theme_font_override("font",mono)
	h.stage.dialogue_text.add_theme_font_size_override("font_size",28)

# ---------- Pixel images ----------

var face_cache := {}
var plaque_box: StyleBoxTexture

func icon_image(rows: Array) -> Image:
	var img := Image.create(rows[0].length(),rows.size(),false,Image.FORMAT_RGBA8)
	for y in rows.size():
		var row: String = rows[y]
		for x in row.length():
			var ch := row[x]
			if PAL.has(ch): img.set_pixel(x,y,PAL[ch])
	return img

func faded(src: Image) -> Image:
	var img: Image = src.duplicate()
	for y in img.get_height():
		for x in img.get_width():
			var c := img.get_pixel(x,y)
			if c.a == 0: continue
			if c.is_equal_approx(PAL["o"]): continue
			var l := c.get_luminance()
			img.set_pixel(x,y,Color(l*0.30+0.06,l*0.28+0.06,l*0.26+0.06,0.9))
	return img

func face_image(mood: int) -> Image:
	var img := Image.create(16,16,false,Image.FORMAT_RGBA8)
	var c := Vector2(7.5,7.5)
	for y in 16:
		for x in 16:
			var d := Vector2(x,y).distance_to(c)
			if d < 6.4:
				var shade: Color = PAL["F"] if (x-y) < -2 and d < 4.5 else PAL["f"]
				if x+y > 19 and d > 3.5: shade = PAL["g"]
				img.set_pixel(x,y,shade)
			elif d < 7.4: img.set_pixel(x,y,PAL["o"])
	for p in [Vector2i(5,6),Vector2i(10,6),Vector2i(5,7),Vector2i(10,7)]: img.set_pixelv(p,PAL["o"])
	var mouth := []
	if mood >= 66: mouth = [Vector2i(4,9),Vector2i(5,10),Vector2i(6,11),Vector2i(7,11),Vector2i(8,11),Vector2i(9,11),Vector2i(10,10),Vector2i(11,9)]
	elif mood >= 40: mouth = [Vector2i(5,10),Vector2i(6,10),Vector2i(7,10),Vector2i(8,10),Vector2i(9,10),Vector2i(10,10)]
	elif mood >= 20: mouth = [Vector2i(4,11),Vector2i(5,10),Vector2i(6,10),Vector2i(7,10),Vector2i(8,10),Vector2i(9,10),Vector2i(10,10),Vector2i(11,11)]
	else: mouth = [Vector2i(4,12),Vector2i(5,11),Vector2i(6,10),Vector2i(7,10),Vector2i(8,10),Vector2i(9,10),Vector2i(10,11),Vector2i(11,12),Vector2i(4,5),Vector2i(11,5)]
	for p in mouth: img.set_pixelv(p,PAL["o"])
	return img

func sign_image(hover: bool) -> Image:
	var w := 64
	var hh := 20
	var img := Image.create(w,hh,false,Image.FORMAT_RGBA8)
	for y in hh:
		var limit := w - 1 - int(abs(float(y) - 9.5) * 0.9)
		for x in w:
			if x > limit: continue
			var edge: bool = y == 0 or y == hh-1 or x == 0 or x >= limit-1
			var plank: Color = PAL["V"] if hover else PAL["v"]
			if y == 6 or y == 13: plank = PAL["w"]
			if (x * 7 + y * 3) % 23 == 0: plank = PAL["w"]
			img.set_pixel(x,y,PAL["n"] if edge else plank)
	for p in [Vector2i(3,3),Vector2i(3,16)]: img.set_pixelv(p,PAL["n"])
	return img

func stepped_box(fill: Color, border: Color) -> StyleBoxTexture:
	# 12x12 box with stepped pixel corners.
	var img := Image.create(12,12,false,Image.FORMAT_RGBA8)
	for y in 12:
		for x in 12:
			var cx := mini(x,11-x)
			var cy := mini(y,11-y)
			if cx + cy < 2: continue
			var edge: bool = cx == 0 or cy == 0 or (cx + cy == 2)
			img.set_pixel(x,y,border if edge else fill)
	var s := StyleBoxTexture.new()
	s.texture = ImageTexture.create_from_image(img)
	s.texture_margin_left = 4
	s.texture_margin_right = 4
	s.texture_margin_top = 4
	s.texture_margin_bottom = 4
	s.content_margin_left = 18
	s.content_margin_right = 18
	s.content_margin_top = 8
	s.content_margin_bottom = 9
	return s

# ---------- Paper and cardboard (v0.91) ----------
# Agge: the text was ugly, hard to read and in the way. Nothing is written
# straight on the picture any more. What the game says is on paper, what you
# can do is on cardboard, and what the night says is on black tape.

const PENCIL := Color("2c2018")
const FADED := Color("8c7a5c")
var note_box: StyleBoxTexture
var tape_box: StyleBoxTexture

# v0.98: "High contrast" swaps every sheet for a paler (or darker) one.
var sheets := []      # [box, as it is, high contrast]
var contrast := false
func high_contrast(on: bool) -> void:
	contrast = on
	for one in sheets: one[0].texture = one[2] if on else one[1]

func paper(fill: Color, edge: Color, margin := 4, torn := true) -> StyleBoxTexture:
	var s := sheet(fill,edge,margin,torn)
	var pale := fill.lerp(Color("fff9e8"),0.8) if fill.get_luminance() > 0.12 else fill.darkened(0.6)
	sheets.append([s,s.texture,sheet(pale,edge.darkened(0.3),margin,torn).texture])
	if contrast: s.texture = sheets[-1][2]
	return s

func sheet(fill: Color, edge: Color, margin: int, torn: bool) -> StyleBoxTexture:
	var w := 48
	var tall := 24
	var img := Image.create(w,tall,false,Image.FORMAT_RGBA8)
	var gen := RandomNumberGenerator.new()
	gen.seed = 91
	for y in tall:
		for x in w:
			var bite := 0
			if torn: bite = 1 if (x*7+x/3) % 5 < 2 else 0
			if y < bite or y >= tall-bite or ((x == 0 or x == w-1) and (y*5) % 7 < 2): continue
			var c := fill
			if gen.randf() < 0.10: c = fill.darkened(0.045)
			elif gen.randf() < 0.05: c = fill.lightened(0.10)
			if y >= tall-2-bite: c = edge
			elif y == bite: c = fill.lightened(0.16)
			elif x <= 0 or x >= w-1: c = fill.darkened(0.12)
			img.set_pixel(x,y,c)
	var s := StyleBoxTexture.new()
	s.texture = ImageTexture.create_from_image(img)
	s.set_texture_margin_all(4)
	s.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_TILE
	s.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_TILE
	s.content_margin_left = 16
	s.content_margin_right = 16
	s.content_margin_top = 3+margin
	s.content_margin_bottom = 5+margin
	return s

# Black tape with a torn end, for what the night says.
func tape_style() -> StyleBoxTexture:
	if tape_box == null: tape_box = paper(Color("1a1714"),Color("0c0a09"),4)
	return tape_box

# The note at the bottom is only as wide as what is written on it.
var fitted := ""
var hush := 0
var hover_frame := -1      # in a house the note is put away, and stays so
func before_draw() -> void:
	if not is_instance_valid(h) or not is_instance_valid(h.message): return
	# An empty name tag lay in the corner of the title screen.
	if h.hover_label.text == "": h.hover_label.visible = false
	if Engine.get_process_frames() == hover_frame: fit_message()
	if hush > 0:
		hush -= 1
		if hush == 0: h.message.self_modulate.a = 1.0
	put_away()

# v0.99: a line stays as long as it takes to read, and then the paper goes.
# While there is something to answer, it stays.
var read_for := 0.0
var reading := ""
func put_away() -> void:
	var m: Label = h.message
	if m.text != reading:
		reading = m.text
		read_for = 0.0
		m.modulate.a = 1.0
	if reading == "" or h.survival == null or h.survival.no_cues or h.before() or h.intro_active: return
	if h.detail_mode != "" or h.choices.get_children().any(func(c): return c.visible and not c.is_queued_for_deletion()):
		m.modulate.a = 1.0
		read_for = minf(read_for,1.5)
		return
	read_for += h.get_process_delta_time()
	var enough := maxf(4.0,2.4+0.36*reading.split(" ",false).size())
	m.modulate.a = clampf(1.0-(read_for-enough)/0.6,0.0,1.0)
	if m.modulate.a <= 0.0: m.text = ""

func fit_message() -> void:
	var m: Label = h.message
	m.visible = m.text.strip_edges() != ""
	if not m.visible:
		fitted = ""
		return
	var size_now: int = m.get_theme_font_size("font_size")
	var key := "%d|%s" % [size_now,m.text]
	if key == fitted: return
	fitted = key
	# v0.98: a new sheet takes two frames to find its size. Nobody sees them.
	hush = 3
	h.message.self_modulate.a = 0.0
	var f: Font = m.get_theme_font("font")
	var widest := 0.0
	for line in m.text.split("\n"): widest = maxf(widest,f.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,size_now).x)
	var wide := clampf(widest+40.0,120.0,820.0)
	m.custom_minimum_size.x = wide
	m.size = Vector2(wide,0)
	m.position.x = 640.0-wide*0.5
	if m.position.x+wide > 1050.0: m.position.x = 1050.0-wide

# ---------- Themes ----------

func outline(l: Label, size: int) -> void:
	l.add_theme_font_override("font",font)
	l.add_theme_constant_override("outline_size",size)
	l.add_theme_color_override("font_outline_color",Color(0.03,0.02,0.02,0.92))
	l.add_theme_constant_override("shadow_offset_x",0)
	l.add_theme_constant_override("shadow_offset_y",3)
	l.add_theme_color_override("font_shadow_color",Color(0,0,0,0.45))

func make_theme() -> Theme:
	var t := Theme.new()
	t.default_font = font
	t.default_font_size = 18
	t.set_stylebox("normal","Button",paper(Color("b98f5e"),Color("6f4f30"),4,false))
	t.set_stylebox("hover","Button",paper(Color("dcb67c"),Color("a8433a"),4,false))
	t.set_stylebox("pressed","Button",paper(Color("e8c88e"),Color("a8433a"),4,false))
	t.set_stylebox("disabled","Button",paper(Color("6d5a44"),Color("46382a"),4,false))
	t.set_stylebox("focus","Button",StyleBoxEmpty.new())
	for k in ["font_color","font_hover_color","font_pressed_color","font_focus_color","font_hover_pressed_color"]: t.set_color(k,"Button",PENCIL)
	t.set_color("font_disabled_color","Button",Color("a8967a"))
	t.set_font_size("font_size","Button",19)
	# Switches and check boxes stay on the dark menu.
	for k in ["normal","hover","pressed","disabled","hover_pressed"]: t.set_stylebox(k,"CheckButton",stepped_box(Color(0.09,0.07,0.05,0.6) if k != "hover" else Color(0.16,0.11,0.07,0.9),Color("4b3624")))
	for k in ["font_color","font_pressed_color","font_focus_color"]: t.set_color(k,"CheckButton",INK)
	for k in ["font_hover_color","font_hover_pressed_color"]: t.set_color(k,"CheckButton",GOLD)
	t.set_stylebox("panel","TooltipPanel",stepped_box(Color(0.06,0.05,0.04,0.95),Color("4b3624")))
	t.set_color("font_color","TooltipLabel",INK)
	t.set_color("font_color","Label",INK)
	return t

func make_peephole_theme() -> Theme:
	var t := make_theme()
	t.default_font = mono
	t.set_stylebox("normal","Button",stepped_box(Color(0,0.02,0.02,0.9),Color(TEAL,0.35)))
	t.set_stylebox("hover","Button",stepped_box(Color(0,0.05,0.045,0.95),TEAL))
	t.set_stylebox("pressed","Button",stepped_box(Color(0,0.08,0.07,0.95),TEAL))
	t.set_stylebox("disabled","Button",stepped_box(Color(0,0.02,0.02,0.45),Color(TEAL,0.15)))
	for k in ["font_color","font_pressed_color","font_focus_color","font_hover_pressed_color"]: t.set_color(k,"Button",TEAL)
	t.set_color("font_hover_color","Button",Color("c9fff3"))
	t.set_color("font_disabled_color","Button",Color(TEAL,0.35))
	t.set_font_size("font_size","Button",24)
	return t

func speech_box() -> StyleBoxTexture:
	var s := stepped_box(Color(0,0.015,0.015,0.93),Color(TEAL,0.45))
	s.content_margin_left = 26
	s.content_margin_right = 26
	s.content_margin_top = 18
	s.content_margin_bottom = 20
	return s

func set_peephole(on: bool) -> void:
	h.choices.theme = peephole_theme if on else null
	h.choices.position = Vector2(0,588) if on else Vector2(0,596)
	h.choices_base_y = 588.0 if on else 596.0
	h.message.add_theme_color_override("font_color",TEAL if on else PENCIL)
	h.message.add_theme_stylebox_override("normal",stepped_box(Color(0,0.015,0.015,0.9),Color(TEAL,0.35)) if on else note_box)
	fitted = ""
	h.message.add_theme_font_override("font",mono if on else font)
	h.message.add_theme_font_size_override("font_size",26 if on else (24 if h.pause_menu != null and h.pause_menu.big_text else 20))

# ---------- HUD ----------

func icon(name: String, at: Vector2, level: float, tex_full: Texture2D = null, tex_empty: Texture2D = null) -> void:
	var full: Texture2D = tex_full if tex_full != null else icons[name]
	var empty: Texture2D = tex_empty if tex_empty != null else empty_icons[name]
	var n := float(full.get_height())
	var px := 64.0/n
	var size := Vector2(64,64)
	hud.draw_texture_rect(empty,Rect2(at+Vector2(4,4),size),false,Color(0,0,0,0.55))
	hud.draw_texture_rect(empty,Rect2(at,size),false)
	level = clampf(level,0,1)
	if level <= 0: return
	var rows := ceili(n*level)
	var src := Rect2(0,n-rows,n,rows)
	hud.draw_texture_rect_region(full,Rect2(at+Vector2(0,(n-rows)*px),Vector2(n,rows)*px),src)

# v66: Codex' approved HUD art: art/hud_<name>_<1..6>.png, 44x44, stage 1
# lowest, 6 highest. Drawn at 2x with nearest filtering.
var stage_tex := {}
const STAGE_PX := 88.0
func stage_icon(name: String, level: float) -> Texture2D:
	var stage := clampi(ceili(clampf(level,0.0,1.0)*6.0),1,6)
	var key := "%s_%d" % [name,stage]
	if not stage_tex.has(key):
		var path := "res://art/hud_%s.png" % key
		stage_tex[key] = load(path) if ResourceLoader.exists(path) else null
	return stage_tex[key]

# v0.94: what is mended shows here, never on a body: the gauge swells a little
# while a wound is being dressed.
var gauge_shown := ""
var gauge_until := 0
func show_gauge(name: String) -> void:
	gauge_shown = name
	gauge_until = Time.get_ticks_msec()+3200

func staged(name: String, fallback: String, at: Vector2, level: float) -> float:
	if gauge_shown == name and Time.get_ticks_msec() < gauge_until:
		var beat := absf(sin(Time.get_ticks_msec()*0.006))
		hud.draw_circle(at+Vector2(STAGE_PX,STAGE_PX)*0.5,STAGE_PX*(0.44+0.10*beat),Color(0.86,0.30,0.22,0.30))
	var tex := stage_icon(name,level)
	if tex == null:
		icon(fallback,at,level)
		return 64.0
	var sz := Vector2(STAGE_PX,STAGE_PX)
	hud.draw_texture_rect(tex,Rect2(at+Vector2(3,3),sz),false,Color(0,0,0,0.5))
	hud.draw_texture_rect(tex,Rect2(at,sz),false)
	return STAGE_PX

# v0.92: on the day before, a gauge shows up the first time it matters.
func knows(gauge: String) -> bool:
	return not h.before() or h.prologue.knows(gauge)

func draw_hud() -> void:
	if h.survival == null: return
	pulse_diary()
	tip_rects.clear()
	var s = h.survival
	var x := 10.0
	var y := 4.0
	# v57 (Agge): words, not numbers. The icons show your body; what you
	# have left lives in the fridge and the tank. A red mark when it's critical.
	var w := 0.0
	if knows("health"):
		w = staged("health","heart",Vector2(x,y),h.health/100.0)
		tip_rects["Health · %s. Rest heals you when fed, watered and warm." % s.health_word()] = Rect2(Vector2(x,y),Vector2(w,w))
		if h.health < 30: warn(Vector2(x+w-6,y+18))
		x += w + 6
	if knows("hunger"):
		w = staged("hunger","can",Vector2(x,y),s.satiety/100.0)
		tip_rects["Hunger · %s. %s in the fridge." % [s.need_word(s.satiety,"food"),s.count_word(h.food,"tin")]] = Rect2(Vector2(x,y),Vector2(w,w))
		if s.satiety < 20: warn(Vector2(x+w-6,y+18))
		x += w + 6
	if knows("water"):
		w = staged("water","drop",Vector2(x,y),s.hydration/100.0)
		tip_rects["Thirst · %s. The tank is %s." % [s.need_word(s.hydration,"water"),s.tank_word()]] = Rect2(Vector2(x,y),Vector2(w,w))
		if s.hydration < 25: warn(Vector2(x+w-6,y+18))
		x += w + 6
	if knows("warmth"):
		w = staged("warmth","therm",Vector2(x,y),s.warmth/100.0)
		tip_rects["Warmth · %s. %s" % [s.warmth_word(),s.warmth_hint()]] = Rect2(Vector2(x,y),Vector2(w,w))
		if s.warmth < 25: warn(Vector2(x+w-6,y+18))
		x += w + 14
	var arc_w := 0.0
	if knows("daylight"):
		# v61 (Agge): daylight. Six parts of the day, Dawn to Dusk. v66: Codex'
		# arc lights one more part as the day goes; dimmed when the light is gone.
		var left: int = h.energy
		var now: int = s.daylight_index(left)
		var left_word: String = "No daylight left" if left <= 0 else ("One part of the day left" if left == 1 else "%s parts of the day left" % ["","","Two","Three","Four","Five","Six"][mini(left,6)])
		var day_tex := stage_icon("daylight",(now+1)/6.0)
		arc_w = STAGE_PX
		if suns_on():
			arc_w = draw_suns(Vector2(x,y),left)
		elif day_tex != null:
			var dim := Color(0.45,0.5,0.75) if (h.night or left <= 0) else Color.WHITE
			hud.draw_texture_rect(day_tex,Rect2(Vector2(x,y)+Vector2(3,3),Vector2(arc_w,arc_w)),false,Color(0,0,0,0.5))
			hud.draw_texture_rect(day_tex,Rect2(Vector2(x,y),Vector2(arc_w,arc_w)),false,dim)
		else:
			arc_w = 236.0
			draw_daylight(Vector2(x,y),arc_w)
		tip_rects["Daylight · %s. %s. Most things take a part of the day. Eating and drinking don't." % [s.part_now(),left_word]] = Rect2(Vector2(x,y),Vector2(arc_w,STAGE_PX))
	if knows("fuel"):
		# v37: fuel, same reading as the needle on the dashboard.
		x += arc_w + 14
		var fuel: int = s.jobs.fuel
		w = staged("fuel","jerry",Vector2(x,y),fuel/100.0)
		tip_rects["Fuel · %s %s Siphon from wrecked cars at a stop." % [s.jobs.fuel_word(),s.jobs.drives_word()]] = Rect2(Vector2(x,y),Vector2(w,w))
		if fuel < 15: warn(Vector2(x+w-6,y+18))
	if knows("camper"):
		# v0.91 (Agge): how whole the camper is, the way the boat is shown in Don't
		# Sleep with the Fishes. The only number up here.
		x += w + 10
		var whole: int = s.jobs.condition()
		icon("van",Vector2(x,y+4),1.0)
		var tag_at := Rect2(Vector2(x-2,y+62),Vector2(68,25))
		if plate_box == null: plate_box = paper(Color("d9c79c"),Color("8a6f48"),0,false)
		hud.draw_style_box(plate_box,tag_at)
		var tone := PENCIL if whole >= 50 else (Color("8a4a12") if whole >= 25 else Color("9c1f16"))
		hud.draw_string(font_bold,tag_at.position+Vector2(0,19),"%d%%" % whole,HORIZONTAL_ALIGNMENT_CENTER,tag_at.size.x,19,tone)
		tip_rects["The camper · %s" % s.jobs.wear_word()] = Rect2(Vector2(x,y),Vector2(68,88))
		if whole < 25: warn(Vector2(x+62,y+18))
	# Day plaque, top right
	var plaque := Rect2(Vector2(1144,14),Vector2(122,52))
	if plaque_box == null: plaque_box = stepped_box(Color(0.09,0.07,0.05,0.82),Color("4b3624"))
	hud.draw_style_box(plaque_box,plaque)
	var label := "DAY %d" % h.day if not h.before() else "THU"
	hud.draw_string_outline(font_bold,plaque.position+Vector2(0,35),label,HORIZONTAL_ALIGNMENT_CENTER,plaque.size.x,26,4,Color(0,0,0,0.8))
	hud.draw_string(font_bold,plaque.position+Vector2(0,35),label,HORIZONTAL_ALIGNMENT_CENTER,plaque.size.x,26,INK)

var plate_box: StyleBoxTexture
# v0.91: six small suns, one for each part of the day. They go down behind the
# hills as the day is spent. Point at a job and the ones it takes blink.
# Settings has the old arc, so Agge can compare.
var price := 0
var price_rx: RegEx = null
var sun_down: Array = [0.0,0.0,0.0,0.0,0.0,0.0]

func suns_on() -> bool:
	return h.pause_menu == null or h.pause_menu.get("suns") != false

func watch_price() -> void:
	if price_rx == null:
		price_rx = RegEx.new()
		price_rx.compile("(\\d) daylight")
	var was := price
	price = 0
	# A job there isn't light enough left for is off the table.
	for b in h.choices.get_children():
		if b is Button and b.disabled and b.visible:
			var cost := price_rx.search(b.text)
			if cost != null and int(cost.get_string(1)) > h.energy: b.visible = false
	var over: Control = h.get_viewport().gui_get_hovered_control()
	if over is Button and not over.disabled:
		var m := price_rx.search(over.text)
		if m != null: price = int(m.get_string(1))
	elif over == sign and h.looking_forward and h.energy > 0: price = 1
	if h.interaction_visuals != null and price == 0 and h.survival != null and not h.survival.prepared.is_empty():
		var m := price_rx.search(h.hover_label.text)
		if m != null: price = int(m.get_string(1))
	if not suns_on(): return
	var dt: float = h.get_process_delta_time()
	var moving := price > 0 or was != price
	for i in 6:
		var want := 0.0 if i < h.energy and not h.night else 1.0
		if not is_equal_approx(sun_down[i],want):
			sun_down[i] = move_toward(sun_down[i],want,dt*1.6)
			moving = true
	if moving and hud != null: hud.queue_redraw()

func draw_suns(at: Vector2, left: int) -> float:
	var s = h.survival
	var cell := 40.0
	var wide := cell*6.0+12.0
	var back := Rect2(at+Vector2(0,16),Vector2(wide,56))
	if plaque_box == null: plaque_box = stepped_box(Color(0.09,0.07,0.05,0.82),Color("4b3624"))
	hud.draw_style_box(plaque_box,back)
	var tex: Texture2D = sky_icon("hud_sun")
	var ground := back.end.y-15.0
	for i in 6:
		var slot := Vector2(at.x+6.0+i*cell,back.position.y+6.0)
		# Winter days are shorter: those suns never came up.
		if i >= int(s.day_len):
			hud.draw_rect(Rect2(slot+Vector2(14,24),Vector2(12,3)),Color("3a4660"))
			continue
		var down: float = sun_down[i]
		var tall := 36.0*(1.0-down)
		if tall > 1.0 and tex != null:
			var glow := Color.WHITE
			# The suns a job would take are the last ones still up.
			if price > 0 and i >= left-price and i < left:
				glow = Color(1,1,1,1).lerp(Color(1.0,0.45,0.32,0.45),0.5+0.5*sin(Time.get_ticks_msec()/130.0))
			var tw := float(tex.get_width())
			var th := float(tex.get_height())
			hud.draw_texture_rect_region(tex,Rect2(Vector2(slot.x+2,ground-tall),Vector2(36,tall)),Rect2(0,0,tw,th*(1.0-down)),glow)
		hud.draw_rect(Rect2(Vector2(slot.x+2,ground),Vector2(36,3)),Color("7d5a34") if down < 0.5 else Color("453526"))
	return wide

func sky_icon(key: String) -> Texture2D:
	if not sky_icons.has(key): sky_icons[key] = ImageTexture.create_from_image(icon_image(SUN))
	return sky_icons[key]

func draw_daylight(at: Vector2, w: float) -> void:
	# v63 (Agge): a real sky arc in chunky pixels, Dawn to Dusk in the colours
	# of the day; used parts go dark, slept-away parts grey, winter dark navy.
	# The sun (or the moon at night) sits on the part you're in.
	var s = h.survival
	var now: int = s.day_len - h.energy
	var cell := 4.0
	var cx := at.x + w*0.5
	var cy := at.y + 60.0
	var rx := w*0.5 - 6.0
	var ry := 52.0
	var sky := [Color("c98a74"),Color("e6bf72"),Color("f3dc8c"),Color("e9b55e"),Color("d0794a"),Color("8a5e86")]
	var cols := int(w/cell)
	var rows := int(64.0/cell)
	var shadow := []
	for j in rows:
		for i in cols:
			var p := Vector2(at.x + i*cell + cell*0.5, at.y + j*cell + cell*0.5)
			if p.y > cy: continue
			var nx := (p.x-cx)/rx
			var ny := (cy-p.y)/ry
			var r := sqrt(nx*nx+ny*ny)
			var a := rad_to_deg(atan2(ny,nx))   # 180 (left) .. 0 (right)
			var rect := Rect2(Vector2(at.x+i*cell,at.y+j*cell),Vector2(cell,cell))
			if r > 1.0 or r < 0.58:
				if (r <= 1.09 and r > 1.0) or (r >= 0.5 and r < 0.58): hud.draw_rect(rect,PAL["o"])
				continue
			var part := clampi(int((180.0-a)/30.0),0,5)
			var edge := fmod(180.0-a,30.0)
			if (edge < 3.6 or edge > 26.4) and part > 0 and part < 6 and (180.0-a) > 3.0 and (180.0-a) < 177.0:
				hud.draw_rect(rect,PAL["o"])
				continue
			var col: Color = sky[part]
			if part >= s.day_len: col = Color("26354a")
			elif part < s.slept_late: col = Color("4a4658") if (i+j) % 3 else Color("3c3848")
			elif part < now: col = (sky[part] as Color).darkened(0.72)
			if r > 0.9 and col == sky[part]: col = col.lightened(0.18)
			elif r < 0.68 and col == sky[part]: col = col.darkened(0.12)
			hud.draw_rect(rect,col)
	# Horizon.
	hud.draw_rect(Rect2(Vector2(at.x,cy),Vector2(w,4)),PAL["o"])
	# Sun or moon on the current part.
	var key := "hud_moon" if (h.night or h.energy <= 0) else "hud_sun"
	if not sky_icons.has(key):
		var path := "res://art/%s.png" % key
		if not ResourceLoader.exists(path): return
		var img: Image = (load(path) as Texture2D).get_image()
		sky_icons[key] = ImageTexture.create_from_image(img)
	var tex: Texture2D = sky_icons[key]
	var part_now := clampi(now if key == "hud_sun" else 5,0,5)
	var ang := deg_to_rad(180.0 - (part_now*30.0 + 15.0))
	var c := Vector2(cx + rx*0.79*cos(ang), cy - ry*0.79*sin(ang))
	var sz := Vector2(40,40)
	hud.draw_texture_rect(tex,Rect2(c-sz*0.5+Vector2(3,3),sz),false,Color(0,0,0,0.45))
	hud.draw_texture_rect(tex,Rect2(c-sz*0.5,sz),false)

# v57: a red exclamation mark on the icon's right edge.
func warn(c: Vector2) -> void:
	var blink: float = 0.75 + 0.25*sin(Time.get_ticks_msec()/180.0)
	var r := Rect2(c-Vector2(5,9),Vector2(10,26))
	hud.draw_rect(r.grow(2),Color(PAL["o"],blink))
	hud.draw_rect(Rect2(c+Vector2(-3,-7),Vector2(6,14)),Color(0.86,0.16,0.12,blink))
	hud.draw_rect(Rect2(c+Vector2(-3,10),Vector2(6,5)),Color(0.86,0.16,0.12,blink))

# ---------- Wooden sign ----------

# v49: a small book by the day plaque opens the diary. It glows when the
# night has left a new page.
const BOOK := [
	"................",
	"................",
	"..oooooooooooo..",
	".orrrrrrrrrrrRo.",
	".orRRRRRRRRRRro.",
	".orRttttttttRro.",
	".orRtnnnnnntRro.",
	".orRttttttttRro.",
	".orRtnnnnnttRro.",
	".orRttttttttRro.",
	".orRtnnnnnntRro.",
	".orRttttttttRro.",
	".orRRRRRRRRRRro.",
	".orrrrrrrrrrrro.",
	"..oooooooooooo..",
	"................",
]
var diary_button: TextureButton

func build_diary_button() -> void:
	diary_button = TextureButton.new()
	diary_button.texture_normal = ImageTexture.create_from_image(icon_image(BOOK))
	diary_button.ignore_texture_size = true
	diary_button.stretch_mode = TextureButton.STRETCH_SCALE
	diary_button.position = Vector2(1080,12)
	diary_button.size = Vector2(56,56)
	diary_button.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	diary_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	diary_button.tooltip_text = "The road book (J)"
	diary_button.pressed.connect(func(): open_diary())
	h.add_child(diary_button)

func open_diary() -> void:
	if h.intro_active or h.survival == null: return
	if h.has_node("Diary"): return
	if h.before() and h.prologue.step != "book": return
	var d = preload("res://book.gd").new()
	d.name = "Diary"
	d.open(h)

func pulse_diary() -> void:
	if diary_button == null or h.survival == null: return
	diary_button.visible = not h.has_node("Diary") and not h.intro_active and (not h.before() or h.prologue.step in ["book","leave","seat"])
	if h.survival.diary_unread or (h.before() and h.prologue.step == "book"):
		var w := 0.5 + 0.5*sin(Time.get_ticks_msec()/260.0)
		diary_button.modulate = Color(1.0,1.0,1.0).lerp(Color(1.6,1.45,0.9),w)
	else: diary_button.modulate = Color(0.85,0.85,0.85)

func build_sign() -> void:
	sign = Control.new()
	sign.position = Vector2(1066,636)
	sign.size = Vector2(64*PX,20*PX)
	sign.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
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
	return "DRIVE ON" if h.looking_forward else "END DAY"

func draw_sign() -> void:
	var size := Vector2(64,20)*PX
	sign.draw_texture_rect(sign_tex,Rect2(Vector2(PX,PX*1.5),size),false,Color(0,0,0,0.5))
	sign.draw_texture_rect(sign_tex_hover if sign_hover else sign_tex,Rect2(Vector2.ZERO,size),false)
	var label := sign_text()
	sign.draw_string_outline(font_bold,Vector2(14,39),label,HORIZONTAL_ALIGNMENT_CENTER,size.x-40,24,5,PAL["n"])
	sign.draw_string(font_bold,Vector2(14,39),label,HORIZONTAL_ALIGNMENT_CENTER,size.x-40,24,PAL["t"])

# ---------- Per frame ----------

func update() -> void:
	if hud != null: hud.queue_redraw()
	if sign != null: sign.queue_redraw()
	if h.has_method("sync_wood"): h.sync_wood()

func process_hover() -> void:
	hover_frame = Engine.get_process_frames()
	fit_message()
	if gauge_shown != "":
		if Time.get_ticks_msec() >= gauge_until: gauge_shown = ""
		hud.queue_redraw()
	watch_price()
	var tag: Label = h.hover_label
	var mouse: Vector2 = h.get_global_mouse_position()
	if tag.text.is_empty() and hud.visible:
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
	visible = visible and not (h.nightfx != null and h.nightfx.focused)
	hud.visible = visible
	var free: bool = h.detail_mode.is_empty() and not h.event_active and not h.animation_busy
	sign.visible = visible and free and not h.before()
	if visible and sign.visible: sign.queue_redraw()

# v57: the morning, at a glance: what the night gave and took, as icons.
var morning_row: HBoxContainer
func morning_chips() -> void:
	if h.survival == null or h.survival.diary.is_empty(): return
	var page: Dictionary = h.survival.diary.back()
	if int(page.get("day",0)) != h.day - 1: return
	if morning_row != null and is_instance_valid(morning_row): morning_row.get_parent().queue_free() if morning_row.get_parent() != h else morning_row.queue_free()
	var d = preload("res://diary.gd").new()
	d.h = h
	morning_row = HBoxContainer.new()
	morning_row.add_theme_constant_override("separation",18)
	morning_row.position = Vector2(26,552)
	morning_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var delta: Dictionary = page.get("delta",{})
	for k in delta:
		morning_row.add_child(d.chip(k,int(delta[k]),font))
	for g in page.get("lost",[]): morning_row.add_child(d.chip_item(str(g),-1,font))
	for g in page.get("found",[]): morning_row.add_child(d.chip_item(str(g),1,font))
	d.free()
	if morning_row.get_child_count() == 0:
		morning_row.queue_free()
		return
	# A dark strip behind it, so red and green read on the wood.
	var panel := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.04,0.035,0.03,0.78)
	sb.set_corner_radius_all(4)
	sb.content_margin_left = 12
	sb.content_margin_right = 12
	sb.content_margin_top = 4
	sb.content_margin_bottom = 4
	panel.add_theme_stylebox_override("panel",sb)
	panel.position = Vector2(20,548)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	morning_row.position = Vector2.ZERO
	panel.add_child(morning_row)
	h.add_child(panel)
	var t: Tween = h.create_tween()
	t.tween_interval(14.0)
	t.tween_property(panel,"modulate:a",0.0,1.5)
	t.tween_callback(panel.queue_free)
