extends CanvasLayer
# Still Here v46: the journal. What you have lived through, across all runs:
# endings found, nights survived (unknown ones show as "???"), records, and
# what this run has been like so far. Opened from the title screen and the
# Esc menu. Esc or Close shuts it.

var h
var dim: ColorRect

static func open_for(host) -> void:
	var j = load("res://journal.gd").new()
	j.setup(host)

func setup(host) -> void:
	h = host
	layer = 65
	process_mode = Node.PROCESS_MODE_ALWAYS
	h.add_child(self)
	build()

func label(text_value: String, size: int, color: Color, align := HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l := Label.new()
	l.text = text_value
	l.add_theme_font_override("font",h.ui.font)
	l.add_theme_font_size_override("font_size",size)
	l.add_theme_color_override("font_color",color)
	l.horizontal_alignment = align
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l

func build() -> void:
	var sg = preload("res://save_game.gd")
	var rec: Dictionary = sg.records()
	dim = ColorRect.new()
	dim.color = Color(0.02,0.015,0.02,0.88)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	dim.theme = h.ui.base_theme
	add_child(dim)
	var paper := PanelContainer.new()
	paper.add_theme_stylebox_override("panel",h.ui.stepped_box(Color("2a2118"),Color("7a5233")))
	paper.position = Vector2(90,40)
	paper.custom_minimum_size = Vector2(1100,600)
	dim.add_child(paper)
	var outer := VBoxContainer.new()
	outer.add_theme_constant_override("separation",10)
	paper.add_child(outer)
	outer.add_child(label("JOURNAL",34,Color("ead28f"),HORIZONTAL_ALIGNMENT_CENTER))
	outer.add_child(label("Runs: %d" % int(rec.runs),18,Color("a89878"),HORIZONTAL_ALIGNMENT_CENTER))
	var cols := HBoxContainer.new()
	cols.add_theme_constant_override("separation",36)
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	outer.add_child(cols)
	# Left: endings and this run.
	var left := VBoxContainer.new()
	left.custom_minimum_size = Vector2(380,0)
	cols.add_child(left)
	var endings: Array = rec.endings
	var all: Dictionary = preload("res://goals.gd").ENDINGS
	left.add_child(label("Endings  %d / %d" % [endings.size(),all.size()],22,Color("cfa75a")))
	for id in all:
		var found: bool = id in endings
		left.add_child(label(("·  " + all[id]) if found else "·  ???",18,Color("e8dcc0") if found else Color("6f6250")))
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0,14)
	left.add_child(gap)
	left.add_child(label("This run",22,Color("cfa75a")))
	left.add_child(label(run_text(),17,Color("e8dcc0")))
	# Right: nights.
	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cols.add_child(right)
	var seen: Array = rec.get("events",[])
	var titles: Dictionary = h.survival.EVENT_TITLES
	var known := 0
	for id in titles:
		if id in seen: known += 1
	right.add_child(label("Nights  %d / %d" % [known,titles.size()],22,Color("cfa75a")))
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation",14)
	grid.add_theme_constant_override("v_separation",2)
	right.add_child(grid)
	for id in titles:
		var on: bool = id in seen
		var l := label(str(titles[id]) if on else "???",14,Color("d8ccb0") if on else Color("5f5444"))
		l.autowrap_mode = TextServer.AUTOWRAP_OFF
		l.clip_text = true
		l.custom_minimum_size = Vector2(178,0)
		grid.add_child(l)
	# v69 (D): what you know about the world, gathered across runs.
	var lore = preload("res://lore.gd")
	var have: Array = lore.seen()
	var pieces := 0
	for i in lore.FRAGMENTS.size():
		if i in have: pieces += 1
	var lgap := Control.new()
	lgap.custom_minimum_size = Vector2(0,10)
	left.add_child(lgap)
	left.add_child(label("What you know  %d / %d" % [pieces,lore.FRAGMENTS.size()],22,Color("cfa75a")))
	var lgrid := GridContainer.new()
	lgrid.columns = 2
	lgrid.add_theme_constant_override("h_separation",14)
	lgrid.add_theme_constant_override("v_separation",2)
	left.add_child(lgrid)
	for i in lore.FRAGMENTS.size():
		var on: bool = i in have
		var l := label(str(lore.FRAGMENTS[i][0]) if on else "???",14,Color("d8ccb0") if on else Color("5f5444"))
		l.autowrap_mode = TextServer.AUTOWRAP_OFF
		l.clip_text = true
		l.custom_minimum_size = Vector2(178,0)
		if on:
			l.tooltip_text = str(lore.FRAGMENTS[i][1])
			l.mouse_filter = Control.MOUSE_FILTER_PASS
		lgrid.add_child(l)
	var close_b := Button.new()
	close_b.text = "Close"
	close_b.custom_minimum_size = Vector2(200,42)
	close_b.pressed.connect(close)
	var row := CenterContainer.new()
	row.add_child(close_b)
	outer.add_child(row)
	close_b.grab_focus.call_deferred()

func run_text() -> String:
	if h.intro_active and h.day <= 1: return "Not started yet."
	var s = h.survival
	var g = s.goals
	var lines := []
	if g.ferry_heard: lines.append("The ferry at Sioux Narrows. " + (g.last_hint if g.last_hint != "" else "Somewhere north."))
	else: lines.append("No word yet of anywhere safe.")
	if g.parts_line() != "": lines.append(g.parts_line())
	if g.pages.size() > 0: lines.append(["","A torn logbook page, folded in your pocket.","Two logbook pages. One piece is still missing.","The ranger's map, all of it."][mini(g.pages.size(),3)])
	if not s.passenger.is_empty():
		var p: Dictionary = s.passenger
		lines.append("%s %s." % [p.name,"is out searching" if s.away() else "rides with you"])
	lines.append("The dog is with you." if h.has_dog else "No dog.")
	return "\n".join(lines)

func close() -> void:
	queue_free()

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		close()
		get_viewport().set_input_as_handled()
