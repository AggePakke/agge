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

func setup(host) -> void:
	h = host
	layer = 40
	h.add_child(self)
	h.intro_active = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	build()
	if h.music != null: h.music.play("title")

func label(text_value: String, size: int, color: Color) -> Label:
	var l := Label.new()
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
	return b

func build() -> void:
	dim = ColorRect.new()
	dim.color = Color(0.015,0.012,0.02,0.86)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	dim.theme = h.ui.base_theme
	add_child(dim)
	box = VBoxContainer.new()
	box.add_theme_constant_override("separation",10)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.add_child(box)
	title_label = label("STILL HERE",76,Color("e6d6aa"))
	title_label.add_theme_constant_override("outline_size",10)
	title_label.add_theme_color_override("font_outline_color",Color(0.05,0.02,0.02))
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
	h.intro_active = false
	queue_free()

func continue_run() -> void:
	close()
	if h.load_run(): return
	# The save could not be read: start fresh.
	h.start_intro(true)

func new_run(mode: String = "normal") -> void:
	preload("res://runs.gd").pending_mode = mode
	preload("res://save_game.gd").delete()
	close()
	h.start_intro(true)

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
	var hard := button(runs.MODES.hard,new_run.bind("hard"))
	hard.disabled = not runs.hard_open()
	hard.visible = not h.survival.demo()
	row(hard)
	if hard.visible: box.add_child(label("Less food, an early winter, more of them." if not hard.disabled else "Opens once you have lasted a while.",16,Color("8a7a60")))
	back_button()
	first.grab_focus.call_deferred()

func show_achievements() -> void:
	var runs = preload("res://runs.gd")
	var got: Array = runs.unlocked()
	clear_page()
	box.add_child(label("Achievements  %d / %d" % [got.size(),runs.ACH.size()],26,Color("cfa75a")))
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation",40)
	grid.add_theme_constant_override("v_separation",4)
	for a in runs.ACH:
		var on: bool = a[0] in got
		var n := label(("\u25c6  " if on else "\u25c7  ") + str(a[1]),19,Color("e8dcc0") if on else Color("6f6250"))
		n.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		n.custom_minimum_size = Vector2(300,0)
		grid.add_child(n)
		var d := label(str(a[2]),16,Color("a89878") if on else Color("5f5444"))
		d.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		grid.add_child(d)
	var c := CenterContainer.new()
	c.add_child(grid)
	box.add_child(c)
	back_button()
