extends CanvasLayer
# Still Here v0.100 (Agge): "you are thrown into it without knowing the danger,
# the story, the goal or why you choose as you do". On the first day of a run
# there is a page in your own hand that says what has happened, where you are
# going and why. A new player's first two days also have a short list: what to
# get done before dark, and what each thing is for. After that you know it, and
# the list never comes back. It is a tutorial; it doesn't say how to win.
const Prologue = preload("res://prologue.gd")
const PAGE := "The dead are walking, and they come for the living. One bite is enough to become one of them.\n\nCal is going to Whitefish Island, far to the north. The dead can't cross the water. He says he will wait for me, and he marks the road with a C and an arrow.\n\nThe camper is my home until I get there. By day I look for food, water, wood and fuel. When it gets dark, something may come, and I can only use what I have in here."
# [what to do, why]
const LISTS := {
	1:[["branches","Gather dry branches outside","for the stove"],["sky","Look out of the roof hatch","will it rain tonight?"],["fed","Eat and drink","hunger and thirst cost health"],["stove","Light the stove","the nights are cold"]],
	2:[["water","Fetch water, or drink what you have","you need some every day"],["branches","Have dry branches for tonight","for the stove"],["fed","Eat and drink","hunger and thirst cost health"],["drive","Drive on north when you are done here","Cal is waiting, and it isn't safe to stay long"]]}

var h
var note: Panel
var rows := {}
var shown_day := -1
var drove_from := -1

func setup(host) -> void:
	h = host
	layer = 9
	name = "FirstDays"
	h.add_child(self)

# The page, when the camper stops for the first time.
func page() -> void:
	if h.day != 1 or not h.survival.story.real_phone(): return
	var sheet = preload("res://letter.gd").new()
	sheet.hint = "Click to begin the first day"
	sheet.read(h,PAGE,"")
	await sheet.tree_exited

func wanted() -> bool:
	return LISTS.has(h.day) and h.guide != null and h.guide.enabled and not h.before() and not h.intro_active and h.survival.pace.new_player()

func done(id: String) -> bool:
	var s = h.survival
	match id:
		"branches": return s.sticks > 0 or s.wood > 0 or s.stove_day == h.day
		"sky": return s.jobs.sky_day == h.day
		"fed": return s.satiety >= 50 and s.hydration >= 50
		"stove": return s.stove_day == h.day
		"water": return s.jobs.water_day == h.day or h.water >= 6
		"drive": return drove_from >= 0 and h.stop_number > drove_from
	return false

func tick() -> void:
	if h.survival == null: return
	var show: bool = wanted() and not h.night and not h.event_active and not h.animation_busy and not h.turning and not h.v4.driving and not h.survival.card.visible and h.detail_mode in ["","camp","hatch"] and not h.has_node("Diary") and h.guide.showing == ""
	if show and shown_day != h.day: build()
	if note == null: return
	note.visible = show and shown_day == h.day
	if not note.visible: return
	for id in rows:
		var ok := done(id)
		var row: Label = rows[id]
		if ok and not row.get_meta("ok"):
			row.set_meta("ok",true)
			# Crossed out, like a list on paper.
			var line := ColorRect.new()
			line.color = Color("8c3d2f")
			line.position = Vector2(14,row.size.y*0.55)
			line.size = Vector2(row.get_minimum_size().x-12,2)
			line.mouse_filter = Control.MOUSE_FILTER_IGNORE
			row.add_child(line)
			row.add_theme_color_override("font_color",Color("7d6a4c"))
			if h.sound != null: h.sound.play_fx("tick",-20.0,1.2)

func build() -> void:
	shown_day = h.day
	drove_from = h.stop_number
	if note != null: note.queue_free()
	rows.clear()
	note = Panel.new()
	note.mouse_filter = Control.MOUSE_FILTER_IGNORE
	note.add_theme_stylebox_override("panel",h.ui.paper(Color("e2d3aa"),Color("8a7a5a"),4))
	add_child(note)
	var y := 10.0
	y = put("BEFORE DARK",y,20,Color("8c3d2f")).position.y+27.0
	for one in LISTS[h.day]:
		var row := put("- "+str(one[1]),y,18,Color("2b2a33"))
		row.set_meta("ok",false)
		rows[one[0]] = row
		y += 19.0
		put("   "+str(one[2]),y,16,Color("6e5a3c"))
		y += 23.0
	note.size = Vector2(326,y+8.0)
	note.position = Vector2(1280.0-326.0-14.0,92)
	note.rotation_degrees = 0.8

func put(t: String, y: float, size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_font_override("font",h.ui.font)
	l.add_theme_font_size_override("font_size",size)
	l.add_theme_color_override("font_color",color)
	l.add_theme_color_override("font_shadow_color",Color(0,0,0,0))
	l.position = Vector2(14,y)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	note.add_child(l)
	return l
