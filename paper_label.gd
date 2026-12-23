extends Label
# v0.98: words in the houses lie on something too: a slip of paper, or a strip
# of black tape for what is urgent. The sheet is as wide as the words.
var host
var kind := "note"            # note, tape
var at := Vector2.ZERO        # the middle of the top edge, or the corner
var side := 0                 # 0 middle, -1 left corner, 1 right corner
var widest := 760.0
var key := ""
var wait := 0
var dressed := false

static func make(h, layer: Node, font: Font, size_: int, where: Vector2, what := "note", corner := 0) -> Label:
	var l = load("res://paper_label.gd").new()
	l.host = h
	l.kind = what
	l.at = where
	l.side = corner
	l.add_theme_font_override("font",font)
	l.add_theme_font_size_override("font_size",size_)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.process_priority = 100
	l.self_modulate.a = 0.0
	layer.add_child(l)
	return l

func _process(_d: float) -> void:
	if not dressed and host != null and host.get("ui") != null:
		dressed = true
		var dark := kind == "tape"
		add_theme_stylebox_override("normal",host.ui.paper(Color("1a1714"),Color("0c0a09"),4) if dark else host.ui.paper(Color("d9c79c"),Color("8a6f48"),4))
		add_theme_color_override("font_color",Color("f2e6c4") if dark else host.ui.PENCIL)
	var now := text+str(get_theme_font_size("font_size"))
	if now != key:
		key = now
		if text.strip_edges() == "":
			self_modulate.a = 0.0
			return
		var f: Font = get_theme_font("font")
		var fs := get_theme_font_size("font_size")
		var wide := 0.0
		for line in text.split("\n"): wide = maxf(wide,f.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,fs).x)
		wide = minf(ceilf((wide+30.0)/24.0)*24.0,widest)
		# A clock that ticks stays on the same strip.
		if self_modulate.a < 1.0 or wide != custom_minimum_size.x or get_line_count() > 1:
			wait = 2
			self_modulate.a = 0.0
		custom_minimum_size.x = wide
		size = Vector2(wide,0)
	elif wait > 0:
		wait -= 1
		size = Vector2(custom_minimum_size.x,0)
		if wait == 0 and text.strip_edges() != "": self_modulate.a = 1.0
	position = at-Vector2([0.0,size.x*0.5,size.x][side+1],0)
