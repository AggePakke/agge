extends CanvasLayer
# Still Here v41: the title screen. The camper waits dimly behind it.
# Continue (when a run is saved), New run, Settings, Quit, and the record.

static var skip_once := false   # Try again / Restart go straight to the house

var h
var dim: ColorRect
var box: VBoxContainer
var t := 0.0
var title_label: Label
var flicker := 0.0
var scene: Node3D = null
var paper := false   # v73: the menu is written on a note

func setup(host) -> void:
	h = host
	layer = 40
	h.add_child(self)
	h.intro_active = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	# v69 (Agge): the house and the camper at dusk, seen from above.
	if h.world != null and h.camera != null:
		scene = preload("res://title_scene.gd").new()
		scene.setup(h)
	build()
	if h.music != null: h.music.play("title")

func label(text_value: String, size: int, color: Color) -> Label:
	var l := Label.new()
	if paper:
		# Ink on the note: light menu colours become pencil and ink.
		color = Color("5a3b26") if color.r > 0.75 and color.g < 0.7 else (Color("3a2c20") if color.v > 0.75 else Color("6a5842"))
	l.text = text_value
	l.add_theme_font_override("font",h.ui.font)
	l.add_theme_font_size_override("font_size",size)
	l.add_theme_color_override("font_color",color)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l

func button(text_value: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = text_value
	b.custom_minimum_size = Vector2(300,46)
	b.add_theme_font_size_override("font_size",22)
	b.pressed.connect(action)
	if paper:
		# v73: words on the note, not grey slabs. Hover darkens them to red ink.
		b.custom_minimum_size = Vector2(340,38)
		b.add_theme_font_size_override("font_size",26)
		for st in ["normal","hover","pressed","focus","disabled"]:
			b.add_theme_stylebox_override(st,StyleBoxEmpty.new())
		b.add_theme_color_override("font_color",Color("3a2c20"))
		b.add_theme_color_override("font_hover_color",Color("9a2e22"))
		b.add_theme_color_override("font_focus_color",Color("9a2e22"))
		b.add_theme_color_override("font_pressed_color",Color("6e1c14"))
		b.add_theme_color_override("font_disabled_color",Color(0.35,0.3,0.25,0.45))
		b.mouse_entered.connect(func(): b.text = "- " + b.text.trim_prefix("- ") + " -")
		b.mouse_exited.connect(func(): b.text = b.text.trim_prefix("- ").trim_suffix(" -"))
	return b

func build() -> void:
	dim = ColorRect.new()
	dim.color = Color(0.015,0.012,0.02,0.86 if scene == null else 0.0)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	dim.theme = h.ui.base_theme
	add_child(dim)
	# v69 (Agge): menu on the left over a soft shadow, the scene on the right.
	if scene != null:
		var shade := TextureRect.new()
		var grad := GradientTexture2D.new()
		var g := Gradient.new()
		g.set_color(0,Color(0.01,0.01,0.02,0.82))
		g.set_color(1,Color(0.01,0.01,0.02,0.0))
		grad.gradient = g
		grad.fill_to = Vector2(1,0)
		shade.texture = grad
		shade.stretch_mode = TextureRect.STRETCH_SCALE
		shade.set_anchors_and_offsets_preset(Control.PRESET_LEFT_WIDE)
		shade.offset_right = 860
		shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
		dim.add_child(shade)
	paper = false
	box = VBoxContainer.new()
	box.add_theme_constant_override("separation",10)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	title_label = label("STILL HERE",76 if scene == null else 104,Color("e6d6aa"))
	title_label.add_theme_font_override("font",h.ui.logo)
	title_label.add_theme_constant_override("outline_size",10)
	title_label.add_theme_color_override("font_outline_color",Color(0.05,0.02,0.02))
	if scene != null:
		# v73 (Agge): the title over the dusk, the menu on a note pinned below.
		var col := VBoxContainer.new()
		col.alignment = BoxContainer.ALIGNMENT_CENTER
		col.add_theme_constant_override("separation",6)
		col.set_anchors_and_offsets_preset(Control.PRESET_LEFT_WIDE)
		col.offset_left = 60
		col.offset_right = 640
		dim.add_child(col)
		col.add_child(title_label)
		col.add_child(label("Keep them alive. Keep driving.",20,Color("9b8b70")))
		var gap0 := Control.new()
		gap0.custom_minimum_size = Vector2(0,14)
		col.add_child(gap0)
		var note := PanelContainer.new()
		var st := StyleBoxTexture.new()
		st.texture = load("res://art/diary_paper.png")
		st.content_margin_left = 40
		st.content_margin_right = 40
		st.content_margin_top = 30
		st.content_margin_bottom = 30
		note.add_theme_stylebox_override("panel",st)
		note.custom_minimum_size = Vector2(500,0)
		note.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		note.rotation_degrees = -1.6
		note.resized.connect(func(): note.pivot_offset = note.size*0.5)
		col.add_child(note)
		box.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
		box.add_theme_constant_override("separation",2)
		note.add_child(box)
		paper = true
	else:
		dim.add_child(box)
		box.add_child(title_label)
		box.add_child(label("Keep them alive. Keep driving.",20,Color("9b8b70")))
		var gap := Control.new()
		gap.custom_minimum_size = Vector2(0,26)
		box.add_child(gap)
	var info: Dictionary = preload("res://save_game.gd").peek()
	for b in [
		button("Continue  ·  Day %d" % int(info.day),continue_run) if not info.is_empty() else null,
		button("New run",pick_road),
		button("Journal",func(): preload("res://journal.gd").open_for(h)),
		button("Achievements",show_achievements),
		button("Settings",func(): h.pause_menu.open_settings()),
		button("Credits",func():
			h.pause_menu.open_settings()
			h.pause_menu.show_page("credits")),
		button("Quit",func(): get_tree().quit()),
	]:
		if b == null: continue
		var row := CenterContainer.new()
		row.add_child(b)
		box.add_child(row)
	var rec: Dictionary = preload("res://save_game.gd").records()
	var gap2 := Control.new()
	gap2.custom_minimum_size = Vector2(0,18)
	box.add_child(gap2)
	if int(rec.runs) > 0:
		box.add_child(label("Longest run: %d days   ·   Runs: %d" % [int(rec.best),int(rec.runs)],18,Color("8a7a60")))
	if not info.is_empty():
		box.add_child(label("A new run replaces the saved one.",16,Color("6f6250")))
	# Focus the first button for keyboard and pads.
	for row in box.get_children():
		if row is CenterContainer:
			(row.get_child(0) as Button).grab_focus.call_deferred()
			break

func _process(delta: float) -> void:
	# The title light is a bad bulb too.
	t += delta
	flicker -= delta
	if flicker <= 0.0:
		flicker = randf_range(0.05,2.5)
		var on := randf() > 0.12
		title_label.modulate = Color(1,1,1,1.0 if on else 0.35)

func close() -> void:
	if h.music != null: h.music.stop(2.0)
	if scene != null:
		scene.leave()
		scene = null
	h.intro_active = false
	queue_free()

func continue_run() -> void:
	close()
	if h.load_run(): return
	# The save could not be read: start fresh.
	h.start_intro(true)

func new_run(mode: String = "normal") -> void:
	preload("res://runs.gd").pending_mode = mode
	# v0.92 (Agge): the day before comes first. Once you know it you may skip it.
	if preload("res://prologue.gd").played(): pick_start()
	else: leave_for(true)

func leave_for(day_before: bool) -> void:
	preload("res://save_game.gd").delete()
	preload("res://prologue.gd").carry = {}
	close()
	if day_before: h.start_prologue()
	else: h.start_intro(true)

func pick_start() -> void:
	clear_page()
	box.add_child(label("Where does it start?",26,Color("cfa75a")))
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0,10)
	box.add_child(gap)
	# v0.100: the beginning is what explains the rest, so it comes first.
	var first := button("From the beginning",leave_for.bind(true))
	row(first)
	box.add_child(label("The day before. It shows you how everything works.",16,Color("8a7a60")))
	row(button("Skip to the house",leave_for.bind(false)))
	box.add_child(label("The evening the dead came.",16,Color("8a7a60")))
	yours()
	back_button()
	first.grab_focus.call_deferred()

# v0.98: what earlier roads have left you. A click takes the next one.
func yours() -> void:
	var un = preload("res://unlocks.gd")
	for one in [["curtain","Curtains"],["bring","Bring along"]]:
		var what: String = one[0]
		var list: Array = un.choices(what)
		if list.size() < 2: continue
		var b := []
		var name := func() -> String:
			for c in list:
				if c[0] == un.chosen(what): return "%s:  %s" % [one[1],c[1]]
			return "%s:  %s" % [one[1],list[0][1]]
		b.append(button(name.call(),func():
			var at := 0
			for i in list.size():
				if list[i][0] == un.chosen(what): at = i
			un.choose(what,list[(at+1)%list.size()][0])
			(b[0] as Button).text = name.call()
			if what == "curtain": un.hang(h)))
		row(b[0])
		if what == "bring": box.add_child(label("It takes the place of one tin of food.",16,Color("8a7a60")))

# v69 (E): a page in place of the main buttons.
func clear_page() -> void:
	for c in box.get_children():
		if c == title_label: continue
		c.queue_free()

func row(b: Control) -> void:
	var r := CenterContainer.new()
	r.add_child(b)
	box.add_child(r)

func back_button() -> void:
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0,14)
	box.add_child(gap)
	var b := button("Back",func(): clear_page(); build_again())
	row(b)
	b.grab_focus.call_deferred()

func build_again() -> void:
	dim.queue_free()
	build()

func pick_road() -> void:
	var runs = preload("res://runs.gd")
	clear_page()
	box.add_child(label("Which road?",26,Color("cfa75a")))
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0,10)
	box.add_child(gap)
	var first := button(runs.MODES.normal,new_run.bind("normal"))
	row(first)
	box.add_child(label("A road nobody has driven before.",16,Color("8a7a60")))
	# v0.98: the same road, easier or harder.
	row(button(runs.MODES.story,new_run.bind("story")))
	box.add_child(label("The same road, kinder. For the people on it more than for the danger.",16,Color("8a7a60")))
	var hard := button(runs.MODES.hard,new_run.bind("hard"))
	hard.disabled = not runs.hard_open()
	hard.visible = not h.survival.demo()
	row(hard)
	if hard.visible: box.add_child(label("Less food, an early winter, more of them." if not hard.disabled else "Opens once you have lasted a while.",16,Color("8a7a60")))
	row(button(runs.MODES.daily,new_run.bind("daily")))
	var best: int = runs.daily_best()
	var mood: String = runs.START_MOOD.get(runs.start_for(runs.seed_for("daily")),"")
	var mu: Array = runs.mutation_for(runs.seed_for("daily"))
	if not mu.is_empty(): mood = str(mu[1])
	box.add_child(label("Everyone drives the same road today. " + mood + ("   Your best today: day %d" % best if best > 0 else ""),16,Color("8a7a60")))
	# v69 (Agge's idea 35): one road a week, with a rule.
	var weekly := button(runs.MODES.weekly,new_run.bind("weekly"))
	weekly.visible = not h.survival.demo()
	row(weekly)
	if weekly.visible:
		var wbest: int = runs.weekly_best()
		box.add_child(label(str(runs.week_rule()[1]) + ("   Your best this week: day %d" % wbest if wbest > 0 else ""),16,Color("8a7a60")))
	back_button()
	first.grab_focus.call_deferred()

func show_achievements() -> void:
	var runs = preload("res://runs.gd")
	var got: Array = runs.unlocked()
	clear_page()
	box.add_child(label("Achievements  %d / %d" % [got.size(),runs.ACH.size()],26,Color("cfa75a")))
	# v69: three columns of titles; what each one asks shows on hover.
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation",36)
	grid.add_theme_constant_override("v_separation",6)
	for a in runs.ACH:
		var on: bool = a[0] in got
		var n := label(("\u25c6  " if on else "\u25c7  ") + str(a[1]),18,Color("e8dcc0") if on else Color("6f6250"))
		n.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		n.custom_minimum_size = Vector2(260,0)
		n.mouse_filter = Control.MOUSE_FILTER_STOP
		n.tooltip_text = str(a[2])
		grid.add_child(n)
	var c := CenterContainer.new()
	c.add_child(grid)
	box.add_child(c)
	back_button()
