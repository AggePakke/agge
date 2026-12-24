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
var music_volume := 0.6    # v69: 0..1, the sparse music
var sensitivity := 1.0     # multiplies mouse look in the house
var brightness := 1.0      # 0.8..1.3 on the 3D image
var fullscreen := false
var short_scenes := false  # v0.94: jobs you have seen before run faster
var shake := true          # camera rattles during events
var flashes := true        # v69: red and white screen flashes, lightning
const FRIGHTS := ["Off","Softer","Full"]
var fright := 2           # v0.97: 2 as meant, 1 seen but no bangs, 0 none of it
var gentle: bool:         # v0.90
	get: return fright < 2
var guidance := true       # v71: road-book pages the first time things happen
var suns := true          # v0.91: six suns; off = the arc from before
var contrast := false     # v0.98: pale paper, black ink
var big_text := false      # v69: larger card, message and button text
var colour_vision := 0     # v74: 0 normal, 1 red-green, 2 blue-yellow
var clear_hover := false   # v74: a stronger hover glow
var low_detail := false    # v74: for weak PCs: no shadows, fewer drops
var window_size := 0       # v69: index in SIZES, used when not fullscreen
const SIZES := [Vector2i(1280,720),Vector2i(1600,900),Vector2i(1920,1080),Vector2i(2560,1440)]
var waiting_action := ""   # v69: the key being changed
var key_buttons := {}
var size_button: Button

const CREDITS := "STILL HERE\n\nDesign and direction\nAgge\n\nArt\nAgge and Codex\n\nCode, systems and writing\nAgge, with Claude\n\nMade with Godot Engine\ngodotengine.org/license\n\nVoices: LibriSpeech dev-clean, Panayotov et al.,
from LibriVox readings (CC BY 4.0), cut up and changed

Fonts: Pixelify Sans and VT323 (SIL Open Font License)\n\nThank you for playing."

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

func toggle_row(parent: Control, text_value: String, value: bool, on_change: Callable) -> void:
	var c := CheckButton.new()
	c.text = text_value
	c.button_pressed = value
	c.add_theme_font_size_override("font_size",20)
	c.toggled.connect(on_change)
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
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
	m.add_child(button("Credits",show_page.bind("credits")))
	if OS.is_debug_build(): m.add_child(button("Test nights",show_page.bind("nights")))
	m.add_child(button("Restart run",ask.bind("restart")))
	m.add_child(button("Quit game",ask.bind("quit")))
	# Settings.
	var s := page("settings")
	s.add_child(label("SETTINGS",34,Color("ead28f")))
	slider(s,"Volume",0.0,1.0,volume,func(v): volume = v; apply(); save_settings())
	slider(s,"Music",0.0,1.0,music_volume,func(v):
		music_volume = v
		if h.music != null: h.music.set_volume(v)
		save_settings())
	slider(s,"Mouse speed",0.4,2.0,sensitivity,func(v): sensitivity = v; save_settings())
	slider(s,"Brightness",0.8,1.3,brightness,func(v): brightness = v; apply(); save_settings())
	# v0.90: two columns; one had grown taller than the screen.
	var two := GridContainer.new()
	two.columns = 2
	two.add_theme_constant_override("h_separation",12)
	two.add_theme_constant_override("v_separation",8)
	s.add_child(two)
	toggle_row(two,"Fullscreen",fullscreen,func(on): fullscreen = on; apply(); save_settings())
	toggle_row(two,"Camera shake",shake,func(on): shake = on; save_settings())
	toggle_row(two,"Screen flashes",flashes,func(on): flashes = on; save_settings())
	toggle_row(two,"Shorter scenes",short_scenes,func(on): short_scenes = on; save_settings())
	toggle_row(two,"Larger text",big_text,func(on): big_text = on; apply_text(); save_settings())
	toggle_row(two,"High contrast",contrast,func(on): contrast = on; h.ui.high_contrast(on); save_settings())
	toggle_row(two,"Daylight as six suns",suns,func(on): suns = on; h.ui.update(); save_settings())
	toggle_row(two,"Low detail (weak PCs)",low_detail,func(on):
		low_detail = on
		if h.access != null: h.access.apply()
		save_settings())
	toggle_row(two,"Clear highlight",clear_hover,func(on):
		clear_hover = on
		if h.access != null: h.access.apply()
		save_settings())
	var fr := Button.new()
	fr.text = "Fright: " + FRIGHTS[fright]
	fr.add_theme_font_size_override("font_size",20)
	fr.pressed.connect(func():
		fright = (fright+2) % 3
		fr.text = "Fright: " + FRIGHTS[fright]
		save_settings())
	two.add_child(fr)
	var cv := Button.new()
	cv.text = "Color vision: " + str(preload("res://access.gd").MODES[colour_vision])
	cv.pressed.connect(func():
		colour_vision = (colour_vision + 1) % 3
		cv.text = "Color vision: " + str(preload("res://access.gd").MODES[colour_vision])
		if h.access != null: h.access.apply()
		save_settings())
	two.add_child(cv)
	toggle_row(two,"Road book tips",guidance,func(on):
		guidance = on
		if h != null and h.guide != null: h.guide.enabled = on; h.guide.dismiss()
		save_settings())
	size_button = button("",func():
		window_size = (window_size + 1) % SIZES.size()
		apply()
		save_settings()
		size_button.text = size_text())
	size_button.text = size_text()
	two.add_child(size_button)
	var logs := button("Saves and error log",func(): OS.shell_open(ProjectSettings.globalize_path("user://")))
	logs.tooltip_text = "Opens the folder with saves, settings and the logs folder. If something goes wrong, send us the newest file in logs."
	two.add_child(logs)
	s.add_child(button("Back",show_page.bind("main")))
	# Controls (v69: the keys can be changed).
	var c := page("controls")
	c.add_child(label("CONTROLS",34,Color("ead28f")))
	var keys = preload("res://keys.gd")
	var grid := GridContainer.new()
	grid.columns = 4      # two keys side by side: one long list ran off the screen
	grid.add_theme_constant_override("h_separation",18)
	grid.add_theme_constant_override("v_separation",6)
	for a in keys.ACTIONS:
		var l := label(str(a[1]),17,Color("e8dcc0"))
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		grid.add_child(l)
		var b := Button.new()
		b.custom_minimum_size = Vector2(150,26)
		b.add_theme_font_size_override("font_size",16)
		b.focus_mode = Control.FOCUS_ALL
		b.pressed.connect(func():
			waiting_action = str(a[0])
			key_buttons[a[0]].text = "Press a key")
		key_buttons[a[0]] = b
		grid.add_child(b)
	c.add_child(grid)
	c.add_child(label("Mouse: look and click · Right-click: back\n1-8: fixed views in the camper · Esc: this menu\nController: left stick moves the pointer · A: click · B: back\nShoulders: look left and right · Y: turn the seat · X: notebook · Start: this menu",15,Color("a89878")))
	c.add_child(button("Reset keys",func():
		keys.reset()
		refresh_keys()))
	c.add_child(button("Back",show_page.bind("main")))
	refresh_keys()
	# v0.90: straight to a night, to try it. Not in a release build.
	var nights := page("nights")
	nights.add_child(label("TEST NIGHTS",34,Color("ead28f")))
	nights.add_child(label("The one that counts",18,Color("9b8b70")))
	var counts := GridContainer.new()
	counts.columns = 2
	counts.add_theme_constant_override("h_separation",8)
	counts.add_theme_constant_override("v_separation",8)
	nights.add_child(counts)
	for i in 5:
		var names := ["1. One knock","2. One for each","3. By the curtain","4. One too many","5. The last night (it went well)"]
		counts.add_child(button(names[i],func(): try_night(i,0)))
	counts.add_child(button("5. The last night (it went badly)",func(): try_night(4,3)))
	# Two and two, so that the page and its Back button fit the screen.
	for b in counts.get_children(): b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nights.add_child(label("The four others",18,Color("9b8b70")))
	var rows := GridContainer.new()
	rows.columns = 4
	rows.add_theme_constant_override("h_separation",8)
	rows.add_theme_constant_override("v_separation",8)
	nights.add_child(rows)
	for one in [["Cal","t_cal"],["Neighbor","t_earl"],["Glass","t_glass"],["Phone","t_phone"]]:
		for i in 4: rows.add_child(button("%s %d%s" % [one[0],mini(i,2)+1," (bad)" if i == 3 else ""],func():
			h.tales.forced = "%s:%d%s" % [one[1],mini(i,2),":bad" if i == 3 else ""]
			try_night(-2,0)))
	nights.add_child(button("A night awake, drawn at random",func(): try_night(-1,0)))
	nights.add_child(button("The voices",func(): voice_test()))
	nights.add_child(button("Back",show_page.bind("main")))
	# Credits.
	var cr := page("credits")
	cr.add_child(label(CREDITS,18,Color("e8dcc0")))
	cr.add_child(button("Back",show_page.bind("main")))
	# Are you sure?
	var q := page("confirm")
	confirm_label = label("",24)
	q.add_child(confirm_label)
	confirm_note = label("",18,Color("c98a6a"))
	q.add_child(confirm_note)
	q.add_child(button("Yes",do_confirm))
	q.add_child(button("No",show_page.bind("main")))
	dim.visible = false

func try_night(which: int, heat: int) -> void:
	if h.night or h.event_active or h.animation_busy or h.turning or h.detail_mode != "" or h.intro_active: return
	close()
	if which >= 0:
		h.haunt.heat = heat
		h.haunt.forced_stage = which
		h.survival.tonight = "stille"
	elif which == -2: h.survival.tonight = "stille"
	else: h.survival.tonight = "t_vigil"
	h.tales.last_night = -9
	h.survival.last_stop = -1
	h.survival.noise = 0
	h.survival.evening.done_day = h.day
	if h.looking_forward: await h.turn_seat()
	h.next_day()

func voice_test() -> void:
	close()
	h.voices.audition()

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

func size_text() -> String:
	var v: Vector2i = SIZES[clampi(window_size,0,SIZES.size()-1)]
	return "Window: %d x %d" % [v.x,v.y]

func refresh_keys() -> void:
	var keys = preload("res://keys.gd")
	for k in key_buttons: key_buttons[k].text = keys.name_of(k)

func _input(event: InputEvent) -> void:
	if not is_open: return
	if waiting_action != "" and event is InputEventKey and event.pressed and not event.echo:
		if event.keycode != KEY_ESCAPE:
			preload("res://keys.gd").set_key(waiting_action,event.keycode)
		waiting_action = ""
		refresh_keys()
		get_viewport().set_input_as_handled()
		return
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
	if DisplayServer.get_name() != "headless" and not fullscreen and DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_WINDOWED:
		var want_size: Vector2i = SIZES[clampi(window_size,0,SIZES.size()-1)]
		var screen: Vector2i = DisplayServer.screen_get_size()
		if want_size.x <= screen.x and want_size.y <= screen.y and DisplayServer.window_get_size() != want_size:
			DisplayServer.window_set_size(want_size)
			DisplayServer.window_set_position(DisplayServer.screen_get_position() + (screen - want_size)/2)

# v69: one switch for reading comfort. The card text, the message line and
# every button grow a step; layouts already wrap, so nothing moves out of place.
func apply_text() -> void:
	if h.ui != null and h.ui.contrast != contrast: h.ui.high_contrast(contrast)
	var k := 1.2 if big_text else 1.0
	if h.ui != null and h.ui.base_theme != null:
		h.ui.base_theme.default_font_size = int(18*k)
		h.ui.base_theme.set_font_size("font_size","Button",int(18*k))
	var sv = h.survival
	if sv != null:
		if sv.card_body != null: sv.card_body.add_theme_font_size_override("font_size",int(22*k))
		if sv.card_title != null: sv.card_title.add_theme_font_size_override("font_size",int(15*k))
	if h.message != null and h.ui != null and h.choices.theme == null:
		h.message.add_theme_font_size_override("font_size",int(20*k))

static func flashes_on(host) -> bool:
	return host == null or host.pause_menu == null or host.pause_menu.flashes

func load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(PATH) != OK: return
	volume = cfg.get_value("audio","volume",volume)
	sensitivity = cfg.get_value("input","sensitivity",sensitivity)
	brightness = cfg.get_value("video","brightness",brightness)
	fullscreen = cfg.get_value("video","fullscreen",fullscreen)
	shake = cfg.get_value("video","shake",shake)
	short_scenes = bool(cfg.get_value("game","short_scenes",short_scenes))
	if h.chores != null:
		for k in cfg.get_value("game","scenes_seen",[]): h.chores.known[str(k)] = true
	flashes = cfg.get_value("video","flashes",flashes)
	suns = cfg.get_value("video","suns",suns)
	big_text = cfg.get_value("video","big_text",big_text)
	contrast = cfg.get_value("video","contrast",contrast)
	colour_vision = int(cfg.get_value("video","colour_vision",colour_vision))
	clear_hover = bool(cfg.get_value("video","clear_hover",clear_hover))
	fright = clampi(int(cfg.get_value("video","fright",1 if bool(cfg.get_value("video","gentle",false)) else 2)),0,2)
	low_detail = bool(cfg.get_value("video","low_detail",low_detail))
	guidance = cfg.get_value("game","guidance",guidance)
	window_size = cfg.get_value("video","window_size",window_size)
	music_volume = cfg.get_value("audio","music",music_volume)

# Which jobs have been watched to the end.
func remember_scenes(known: Dictionary) -> void:
	var cfg := ConfigFile.new()
	cfg.load(PATH)
	cfg.set_value("game","scenes_seen",known.keys())
	cfg.save(PATH)

func save_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.load(PATH)   # keeps the [keys] section
	cfg.set_value("audio","volume",volume)
	cfg.set_value("input","sensitivity",sensitivity)
	cfg.set_value("video","brightness",brightness)
	cfg.set_value("video","fullscreen",fullscreen)
	cfg.set_value("video","shake",shake)
	cfg.set_value("game","short_scenes",short_scenes)
	cfg.set_value("video","flashes",flashes)
	cfg.set_value("video","suns",suns)
	cfg.set_value("video","big_text",big_text)
	cfg.set_value("video","contrast",contrast)
	cfg.set_value("video","colour_vision",colour_vision)
	cfg.set_value("video","clear_hover",clear_hover)
	cfg.set_value("video","fright",fright)
	cfg.set_value("video","low_detail",low_detail)
	cfg.set_value("game","guidance",guidance)
	cfg.set_value("video","window_size",window_size)
	cfg.set_value("audio","music",music_volume)
	cfg.save(PATH)
