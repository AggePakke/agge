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
		button("New run",new_run),
		button("Journal",func(): preload("res://journal.gd").open_for(h)),
		button("Settings",func(): h.pause_menu.open_settings()),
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
	h.intro_active = false
	queue_free()

func continue_run() -> void:
	close()
	if h.load_run(): return
	# The save could not be read: start fresh.
	h.start_intro(true)

func new_run() -> void:
	preload("res://save_game.gd").delete()
	close()
	h.start_intro(true)
