extends CanvasLayer
# Still Here v40: the Esc menu. Pauses the game (house, camper, timers that
# belong to nodes) and offers Resume, Settings, Controls, Restart and Quit.
# Settings are kept in user://settings.cfg and applied at start.

const PATH := "user://settings.cfg"

var h  # main
var dim: ColorRect
var panel: PanelContainer
var pages := {}
var is_open := false
var was_mouse := Input.MOUSE_MODE_VISIBLE
var confirm_label: Label
var confirm_action := ""
var confirm_note: Label
var settings_only := false   # opened from the title screen

# Values the rest of the game reads.
var volume := 0.8          # 0..1, master bus
var sensitivity := 1.0     # multiplies mouse look in the house
var brightness := 1.0      # 0.8..1.3 on the 3D image
var fullscreen := false
var shake := true          # camera rattles during events

func setup(host) -> void:
	h = host
	layer = 60
	process_mode = Node.PROCESS_MODE_ALWAYS
	h.add_child(self)
	load_settings()
	build()
	apply()

# ---------- UI ----------

func label(text_value: String, size: int, color: Color = Color("f3dfb0")) -> Label:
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
	b.custom_minimum_size = Vector2(260,44)
	b.add_theme_font_size_override("font_size",22)
	b.focus_mode = Control.FOCUS_ALL
	b.pressed.connect(action)
	return b

func page(name_value: String) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation",10)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	panel.add_child(v)
	pages[name_value] = v
	return v

func slider(parent: VBoxContainer, text_value: String, lo: float, hi: float, value: float, on_change: Callable) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation",14)
	var l := label(text_value,20)
	l.custom_minimum_size = Vector2(190,0)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	row.add_child(l)
	var s := HSlider.new()
	s.min_value = lo
	s.max_value = hi
	s.step = 0.05
	s.value = value
	s.custom_minimum_size = Vector2(230,28)
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	s.value_changed.connect(on_change)
	row.add_child(s)
	parent.add_child(row)

func toggle_row(parent: VBoxContainer, text_value: String, value: bool, on_change: Callable) -> void:
	var c := CheckButton.new()
	c.text = text_value
	c.button_pressed = value
	c.add_theme_font_size_override("font_size",20)
	c.toggled.connect(on_change)
	parent.add_child(c)

func build() -> void:
	dim = ColorRect.new()
	dim.color = Color(0.02,0.015,0.02,0.72)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	dim.theme = h.ui.base_theme
	add_child(dim)
	panel = PanelContainer.new()
	panel.add_theme_stylebox_override("panel",h.ui.stepped_box(Color("1e1612"),Color("7a5233")))
	panel.custom_minimum_size = Vector2(470,0)
	dim.add_child(panel)
	# Main page.
	var m := page("main")
	m.add_child(label("PAUSED",40,Color("ead28f")))
	m.add_child(label("Still Here",18,Color("9b8b70")))
	m.add_child(button("Resume",close))
	m.add_child(button("Journal",func(): preload("res://journal.gd").open_for(h)))
	m.add_child(button("Settings",show_page.bind("settings")))
	m.add_child(button("Controls",show_page.bind("controls")))
	m.add_child(button("Restart run",ask.bind("restart")))
	m.add_child(button("Quit game",ask.bind("quit")))
	# Settings.
	var s := page("settings")
	s.add_child(label("SETTINGS",34,Color("ead28f")))
	slider(s,"Volume",0.0,1.0,volume,func(v): volume = v; apply(); save_settings())
	slider(s,"Mouse speed",0.4,2.0,sensitivity,func(v): sensitivity = v; save_settings())
	slider(s,"Brightness",0.8,1.3,brightness,func(v): brightness = v; apply(); save_settings())
	toggle_row(s,"Fullscreen",fullscreen,func(on): fullscreen = on; apply(); save_settings())
	toggle_row(s,"Camera shake",shake,func(on): shake = on; save_settings())
	s.add_child(button("Back",show_page.bind("main")))
	# Controls.
	var c := page("controls")
	c.add_child(label("CONTROLS",34,Color("ead28f")))
	var lines := [
		["In the house","WASD move · Shift run · Mouse look\nE take / load · Q drop · F drive off"],
		["In the camper","Mouse to the edges or A/D: look around\nClick: use or look closer · Right-click: back\n1-8: fixed views · K kitchen · L flashlight"],
		["Anywhere","Esc: this menu"],
	]
	for pair in lines:
		c.add_child(label(pair[0],22,Color("cfa75a")))
		var body := label(pair[1],18,Color("e8dcc0"))
		c.add_child(body)
	c.add_child(button("Back",show_page.bind("main")))
	# Are you sure?
	var q := page("confirm")
	confirm_label = label("",24)
	q.add_child(confirm_label)
	confirm_note = label("",18,Color("c98a6a"))
	q.add_child(confirm_note)
	q.add_child(button("Yes",do_confirm))
	q.add_child(button("No",show_page.bind("main")))
	dim.visible = false

func layout() -> void:
	var vp := dim.get_viewport_rect().size
	panel.reset_size()
	panel.position = (vp-panel.size)*0.5

func show_page(name_value: String) -> void:
	if settings_only and name_value == "main":
		close()
		return
	for k in pages: pages[k].visible = k == name_value
	panel.reset_size()
	layout.call_deferred()
	# Keyboard focus on the first button of the page.
	for child in pages[name_value].get_children():
		if child is Button:
			child.grab_focus.call_deferred()
			break

func ask(action: String) -> void:
	confirm_action = action
	confirm_label.text = "Restart from the house?" if action == "restart" else "Quit Still Here?"
	confirm_note.text = "This run is lost." if action == "restart" else "The run was saved this morning. Today starts over."
	show_page("confirm")

func do_confirm() -> void:
	if confirm_action == "quit":
		get_tree().quit()
		return
	close()
	# v41: a restart throws the saved run away and goes straight to the house.
	preload("res://save_game.gd").delete()
	preload("res://title_screen.gd").skip_once = true
	if h.house != null and is_instance_valid(h.house): h.house.set_night(false)
	get_tree().reload_current_scene()

# ---------- Open / close ----------

func open() -> void:
	if is_open: return
	is_open = true
	was_mouse = Input.mouse_mode
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	dim.visible = true
	show_page("main")
	get_tree().paused = true

func close() -> void:
	if not is_open: return
	is_open = false
	settings_only = false
	dim.visible = false
	get_tree().paused = false
	Input.mouse_mode = was_mouse

func open_settings() -> void:
	open()
	settings_only = true
	show_page("settings")

func toggle() -> void:
	if is_open: close()
	else: open()

func _input(event: InputEvent) -> void:
	if not is_open: return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		if pages.main.visible: close()
		else: show_page("main")
		get_viewport().set_input_as_handled()

# ---------- Settings ----------

func apply() -> void:
	var bus := AudioServer.get_bus_index("Master")
	AudioServer.set_bus_volume_db(bus,linear_to_db(maxf(volume,0.001)))
	AudioServer.set_bus_mute(bus,volume <= 0.01)
	if h.env != null and h.env.environment != null:
		var e: Environment = h.env.environment
		e.adjustment_enabled = not is_equal_approx(brightness,1.0)
		e.adjustment_brightness = brightness
	var want := DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED
	if DisplayServer.get_name() != "headless" and DisplayServer.window_get_mode() != want:
		if not (want == DisplayServer.WINDOW_MODE_WINDOWED and DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_MAXIMIZED):
			DisplayServer.window_set_mode(want)

func load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(PATH) != OK: return
	volume = cfg.get_value("audio","volume",volume)
	sensitivity = cfg.get_value("input","sensitivity",sensitivity)
	brightness = cfg.get_value("video","brightness",brightness)
	fullscreen = cfg.get_value("video","fullscreen",fullscreen)
	shake = cfg.get_value("video","shake",shake)

func save_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("audio","volume",volume)
	cfg.set_value("input","sensitivity",sensitivity)
	cfg.set_value("video","brightness",brightness)
	cfg.set_value("video","fullscreen",fullscreen)
	cfg.set_value("video","shake",shake)
	cfg.save(PATH)
