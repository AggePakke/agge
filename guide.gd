extends CanvasLayer
# v71 (Agge 2026-12-17): a brand-new player needs a little help with HOW the
# game is played, never with WHAT to choose. The first time something happens
# (the camper, the stop, outside, the first wake in the night, the peephole,
# a red mark...) a page torn from Cal's road book slides in at the side and
# says how that part works, in the words of tutorial_cards.json. Each page is
# shown once per player (records.cfg [guide]), and the whole thing can be
# switched off under Settings. It never says which choice is good.
const Keys = preload("res://keys.gd")
const RECORDS := "user://records.cfg"
const SEEN := "guide100"        # v0.100: new words, so everybody sees them once
const SHOW_FOR := 22.0

var h
var cards := {}
var seen := {}
var live: Array[String] = []
var note: PanelContainer
var title_label: Label
var body_label: Label
var showing := ""
var shown_at := 0.0
var clock := 0.0
var font: FontVariation
var enabled := true
var tween: Tween
var start_day := -1
var checked := false

func setup(host) -> void:
	h = host
	layer = 70
	host.add_child(self)
	for entry in JSON.parse_string(FileAccess.get_file_as_string("res://data/tutorial_cards.json")):
		cards[entry.id] = entry
	var cfg := ConfigFile.new()
	if preload("res://save_game.gd").safe_load(cfg,RECORDS) == OK and OS.get_environment("STILL_HERE_GUIDE_FRESH") != "1":
		for k in cfg.get_section_keys(SEEN) if cfg.has_section(SEEN) else []: seen[k] = true
	var f := FontFile.new()
	f.data = load("res://fonts/StillHereText.ttf").data
	f.antialiasing = TextServer.FONT_ANTIALIASING_NONE
	f.hinting = TextServer.HINTING_NONE
	font = FontVariation.new()
	font.base_font = f
	note = PanelContainer.new()
	var box := StyleBoxFlat.new()
	box.bg_color = Color("c9b68c")
	box.border_color = Color("6e5238")
	box.set_border_width_all(3)
	box.border_width_bottom = 5
	box.set_content_margin_all(12)
	box.shadow_color = Color(0,0,0,0.45)
	box.shadow_size = 6
	box.shadow_offset = Vector2(3,4)
	note.add_theme_stylebox_override("panel",box)
	note.custom_minimum_size = Vector2(380,0)
	note.position = Vector2(1280+20,96)
	note.mouse_filter = Control.MOUSE_FILTER_STOP
	note.gui_input.connect(func(e): if e is InputEventMouseButton and e.pressed: dismiss())
	add_child(note)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation",4)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	note.add_child(col)
	var head := Label.new()
	head.text = "CAL'S ROAD BOOK"
	head.add_theme_font_override("font",font)
	head.add_theme_font_size_override("font_size",11)
	head.add_theme_color_override("font_color",Color("7a5a3e"))
	col.add_child(head)
	title_label = Label.new()
	title_label.add_theme_font_override("font",font)
	title_label.add_theme_font_size_override("font_size",20)
	title_label.add_theme_color_override("font_color",Color("2b211b"))
	col.add_child(title_label)
	body_label = Label.new()
	body_label.add_theme_font_override("font",font)
	body_label.add_theme_font_size_override("font_size",16)
	body_label.add_theme_color_override("font_color",Color("3b2c20"))
	body_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body_label.custom_minimum_size = Vector2(356,0)
	col.add_child(body_label)
	note.visible = false

static func wanted(host) -> bool:
	if OS.get_environment("STILL_HERE_GUIDE") == "1": return true
	if host.get_tree().current_scene != host: return false
	return host.pause_menu == null or host.pause_menu.get("guidance") != false

func words(id: String) -> String:
	var t: String = str(cards[id].text).replace("{move}",Keys.move_words())
	for key in ["use","drive","run","drop","turn","light"]:
		t = t.replace("{"+key+"}",Keys.name_of(key))
	return t.replace("\n"," ")

const URGENT := ["prepared","door","outside"]

func want(id: String) -> void:
	if not cards.has(id): return
	live.append(id)

func remember(id: String) -> void:
	seen[id] = true
	var cfg := ConfigFile.new()
	preload("res://save_game.gd").safe_load(cfg,RECORDS)
	cfg.set_value(SEEN,id,true)
	preload("res://save_game.gd").safe_save(cfg,RECORDS)

func present(id: String) -> void:
	showing = id
	shown_at = clock
	remember(id)
	title_label.text = str(cards[id].title)
	body_label.text = words(id)
	note.visible = true
	note.reset_size()
	note.position = Vector2(1300,96)
	note.rotation = deg_to_rad(-1.2)
	if tween: tween.kill()
	tween = create_tween()
	tween.tween_property(note,"position:x",1280.0-note.size.x-22.0,0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if h.sound != null: h.sound.play_fx("tear",-22.0,0.9)

func dismiss() -> void:
	if showing == "": return
	showing = ""
	if tween: tween.kill()
	tween = create_tween()
	tween.tween_property(note,"position:x",1300.0,0.25).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_callback(func(): note.visible = false)

func quiet() -> bool:
	# Never over a scare, a fade or the title.
	return h.intro_active or h.animation_busy or h.turning or (h.stage != null and h.stage.cinematic)

func calm() -> bool:
	# Nothing else asks for the player's eyes: no card, no event, no night.
	var s = h.survival
	return not h.event_active and not s.card.visible and s.night_phase == "" and not h.night and not s.morning_active

func _process(delta: float) -> void:
	clock += delta
	if not checked:
		checked = true
		enabled = wanted(h)
	if not enabled or h.survival == null or h.before(): return
	live.clear()
	watch()
	if showing != "":
		# A page about a place goes when you leave it; any page goes after a while.
		var gone: bool = showing in URGENT and not showing in live
		var cut_in := false
		for id in live:
			if id in URGENT and id != showing and not seen.has(id): cut_in = true
		if gone or cut_in or clock - shown_at > SHOW_FOR: dismiss()
		return
	if clock < 1.0 or note.visible: return
	for id in live:
		if seen.has(id): continue
		if quiet() and not (id in URGENT and not h.intro_active and not h.turning):
			continue
		if true:
			present(id)
			return

func watch() -> void:
	var s = h.survival
	if h.intro_active: return
	if start_day < 0: start_day = h.day
	var outside: bool = h.outdoor != null and h.outdoor.active
	if outside: want("outside")
	if h.detail_mode == "peephole": want("door")
	if s.night_phase == "choose" and not s.prepared.is_empty(): want("prepared")
	if not calm() or outside: return
	if h.looking_forward:
		if h.choices.get_child_count() > 0: want("daylight")
		if h.day > start_day: want("drive")
		want("turn")
		return
	if h.detail_mode != "": return
	want("look")
	# v0.91: a new day, a new page, while the player is new.
	if s.pace.new_player() and s.pace.PAGES.has(h.day): want(s.pace.PAGES[h.day])
	if clock > 40.0: want("homes")
	if h.energy < 4 or h.day > start_day: want("daylight")
	if h.day > start_day:
		want("needs")
		want("diary")
	if h.energy <= 1: want("end_day")
	if h.water <= 4 or h.food <= 2: want("water")
	if h.energy <= 1 and h.day > start_day: want("light")
