extends RefCounted
# Still Here v0.98: the last page. How far you got, what ended it, the choice it
# came down to, who you met, and what the next road has that this one hadn't.
# One page out of the book, over the last thing you saw.

const INK := Color("3a3028")
const FADED := Color("7b6a52")
const RED := Color("8c2f24")
const UNLOCKS = preload("res://unlocks.gd")

var s
var h
var col: VBoxContainer
var live := []

func text(parent: Node, words: String, size: int, colour: Color, width := 0.0, side := HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l := Label.new()
	l.text = words
	l.add_theme_font_override("font",h.ui.font)
	l.add_theme_font_size_override("font_size",size)
	l.add_theme_color_override("font_color",colour)
	l.horizontal_alignment = side
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = width
	parent.add_child(l)
	return l

func head(parent: Node, words: String) -> void:
	text(parent,words,14,RED)

# The turn that weighed the most; of two equal ones the latest.
func weightiest() -> Dictionary:
	var best := {}
	for t in s.turns:
		if best.is_empty() or float(t.get("weight",1.0)) >= float(best.get("weight",1.0)): best = t
	return best

func face(parent: Node, p: Dictionary) -> void:
	var who: Node3D = preload("res://person.gd").from(p,1.0)
	if who == null: return
	var cell := VBoxContainer.new()
	cell.add_theme_constant_override("separation",0)
	parent.add_child(cell)
	var pic: SubViewport = preload("res://live.gd").new()
	h.add_child(pic)
	pic.stage(who,Vector2i(56,58))
	pic.lens(who.eye().y-0.04,0.95,30.0)
	live.append(pic)
	var r := TextureRect.new()
	r.texture = pic.get_texture()
	r.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.custom_minimum_size = Vector2(84,87)
	cell.add_child(r)
	text(cell,str(p.name),14,INK,84,HORIZONTAL_ALIGNMENT_CENTER)

func people(parent: Node) -> void:
	var rode: Array = s.run_stats.rode
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation",6)
	parent.add_child(row)
	var shown := 0
	for name in rode:
		if shown >= 5: break
		for p in s.ROSTER:
			if str(p.name) == str(name):
				face(row,p)
				shown += 1
				break
	if s.walker_idx >= 0 and s.walker_step >= 2 and shown < 5:
		var w: Dictionary = s.ROSTER[s.walker_idx].duplicate()
		if not s.walker_named: w.name = "The walker"
		face(row,w)
	var met := int(s.run_stats.met)
	var words := "Nobody rode with you." if rode.is_empty() else ("%s rode with you." % s.list_names(rode))
	words += "  Nobody ever knocked." if met == 0 else ("  %d knocked at the door." % met)
	if h.has_dog: words += "  There was a dog."
	if h.has_cat: words += "  There was a cat."
	text(parent,words,16,INK,520)

func show_page(reason: String, ending: String, title: String, photo: Image, record: String, found: String) -> void:
	var dead := ending == "death"
	var layer := CanvasLayer.new()
	layer.layer = 45
	h.add_child(layer)
	var dark := ColorRect.new()
	dark.color = Color(0.01,0.008,0.012,0.0)
	dark.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dark.theme = h.ui.base_theme
	layer.add_child(dark)
	var all := VBoxContainer.new()
	all.alignment = BoxContainer.ALIGNMENT_CENTER
	all.add_theme_constant_override("separation",14)
	all.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	all.modulate.a = 0.0
	dark.add_child(all)
	var both := HBoxContainer.new()
	both.alignment = BoxContainer.ALIGNMENT_CENTER
	both.add_theme_constant_override("separation",38)
	all.add_child(both)
	# Left: the photo, and the number.
	var left := VBoxContainer.new()
	left.alignment = BoxContainer.ALIGNMENT_CENTER
	left.add_theme_constant_override("separation",10)
	both.add_child(left)
	if photo != null and not photo.is_empty():
		var memory: Control = s.polaroid(photo)
		left.add_child(memory)
		if dead:
			var words := "Somewhere on 71"
			if h.has_dog and s.dog_with == "": words = "The dog was with me"
			elif not s.passenger.is_empty() and not s.away(): words = "With "+str(s.passenger.name)
			elif h.has_cat: words = "The cat stayed close"
			var pen := text(memory,words,19,INK,0,HORIZONTAL_ALIGNMENT_CENTER)
			pen.autowrap_mode = TextServer.AUTOWRAP_OFF
			pen.position = Vector2(8,273)
			pen.size = Vector2(270,32)
	text(left,("DAY %d" % h.day) if dead else title.to_upper(),54 if dead else 34,Color("c9563f") if dead else Color("e6d6aa"),300,HORIZONTAL_ALIGNMENT_CENTER)
	text(left,record,16,Color("a89878"),300,HORIZONTAL_ALIGNMENT_CENTER)
	text(left,found,16,Color("8a7a60"),300,HORIZONTAL_ALIGNMENT_CENTER)
	# Right: the page.
	var sheet := PanelContainer.new()
	var box: StyleBoxTexture = h.ui.paper(Color("d9caa3"),Color("a08c63"),10)
	box.content_margin_left = 30
	box.content_margin_right = 30
	sheet.add_theme_stylebox_override("panel",box)
	sheet.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	both.add_child(sheet)
	col = VBoxContainer.new()
	col.add_theme_constant_override("separation",5)
	sheet.add_child(col)
	head(col,"WHAT KILLED YOU" if dead else "HOW IT ENDED")
	text(col,reason,19,INK,540)
	gap(col)
	var turn := weightiest()
	if not turn.is_empty():
		head(col,"WHAT IT CAME DOWN TO")
		text(col,"Day %d: %s." % [int(turn.day),str(turn.text)],19,INK,540)
		var worn := ""
		if dead: worn = s.death_chain(false).split("The last nights:")[0].strip_edges()
		if worn != "": text(col,worn,16,FADED,540)
		gap(col)
	head(col,"WHO YOU MET")
	people(col)
	gap(col)
	head(col,"THE ROAD")
	var line_up: Array = s.timeline()
	var steps := []
	for t in line_up:
		if t != turn: steps.append("Day %d, %s." % [int(t.day),str(t.text)])
	text(col,"  ".join(steps.slice(maxi(0,steps.size()-3))) if not steps.is_empty() else "A short one.",15,FADED,540)
	var news: Array = UNLOCKS.fresh()
	if not news.is_empty():
		gap(col)
		head(col,"ON THE NEXT ROAD")
		var names := []
		for u in news: names.append(str(u[2]))
		text(col,".  ".join(names.slice(0,4))+".",16,INK,540)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation",16)
	all.add_child(row)
	for one in [["Try again",true],["Title screen",false]]:
		var b := Button.new()
		b.text = one[0]
		b.custom_minimum_size = Vector2(220,46)
		var again: bool = one[1]
		b.pressed.connect(func():
			if again: preload("res://title_screen.gd").skip_once = true
			h.get_tree().reload_current_scene())
		row.add_child(b)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var t: Tween = h.create_tween()
	t.tween_property(dark,"color:a",0.94,1.6)
	t.tween_property(all,"modulate:a",1.0,1.0)

func gap(parent: Node) -> void:
	var g := Control.new()
	g.custom_minimum_size.y = 6
	parent.add_child(g)
