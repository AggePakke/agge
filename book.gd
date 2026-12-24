extends CanvasLayer
# Still Here v0.92 (Agge): one book for everything. A real thing: leather, two
# pages, cloth tabs. Turn it by the corners, the arrow keys or the wheel; past
# the last page of one tab the next one begins. No map, no distances and no
# "do this next": it holds what you have seen, heard and been told.
const Notes := preload("res://diary.gd")
const Keys := preload("res://keys.gd")
const TABS := ["Today","Journal","People","How to","Clippings"]
const CLOTH := ["8c2f24","3f5c46","7a5a2c","2f4d63","6a4a6e"]
const LEFT := Rect2(104,84,520,560)
const RIGHT := Rect2(656,84,520,560)
const INK := "2b211b"
const FADED := "72533b"
const MET_FIRST := ["water","homes","daylight","bucket","fire","door","phone","diary","outside","chance"]

var h
var tab := 0
var spread := 0
var turns := 0
var leaf: Control
var tabs_row: Control
var tools                 # diary.gd, for its little icons
var pages: Array = []
var busy := false

func open(host, start := -1) -> void:
	h = host
	layer = 66
	process_mode = Node.PROCESS_MODE_ALWAYS
	h.add_child(self)
	tools = Notes.new()
	tools.h = h
	var fresh: String = h.survival.story.fresh
	tab = start if start >= 0 else (4 if fresh == "clip" else (1 if h.survival.diary_unread else 0))
	h.survival.story.fresh = ""
	h.survival.diary_unread = false
	h.message.modulate.a = 0.0      # nothing sticks out below the book
	var dim := ColorRect.new()
	dim.color = Color(0.02,0.015,0.01,0.66)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	dim.gui_input.connect(func(e):
		if e is InputEventMouseButton and e.pressed:
			if e.button_index == MOUSE_BUTTON_RIGHT: close()
			elif e.button_index == MOUSE_BUTTON_WHEEL_DOWN: turn(1)
			elif e.button_index == MOUSE_BUTTON_WHEEL_UP: turn(-1))
	add_child(dim)
	tabs_row = Control.new()
	tabs_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(tabs_row)
	leaf = Control.new()
	leaf.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(leaf)
	pages = write(tab)
	if tab in [1,4]: spread = last_spread()
	build()
	offset = Vector2(0,60)
	var t := create_tween()
	t.tween_property(self,"offset:y",0.0,0.24).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	rustle()

func rustle() -> void:
	if h.sound != null: h.sound.yours("tear",-24.0,randf_range(0.82,0.95))

func last_spread() -> int: return maxi(0,(pages.size()-1)/2)

func close() -> void:
	if is_queued_for_deletion(): return
	tools.free()
	queue_free()
	h.message.modulate.a = 1.0

# ---------------------------------------------------------------- turning

func turn(way: int) -> void:
	if busy: return
	if spread+way >= 0 and spread+way <= last_spread():
		spread += way
	else:
		var to := tab+way
		if to < 0 or to >= TABS.size(): return
		tab = to
		pages = write(tab)
		spread = 0 if way > 0 else last_spread()
	flip(way)

func go(to: int) -> void:
	if busy or to == tab: return
	var way := 1 if to > tab else -1
	tab = to
	pages = write(tab)
	spread = last_spread() if tab in [1,4] else 0
	flip(way)

func flip(way: int) -> void:
	busy = true
	turns += 1
	rustle()
	build()
	var fold := ColorRect.new()
	fold.color = Color("c3b18b")
	var from := RIGHT if way > 0 else LEFT
	var to := LEFT if way > 0 else RIGHT
	fold.size = from.size
	fold.position = from.position
	fold.mouse_filter = Control.MOUSE_FILTER_IGNORE
	leaf.add_child(fold)
	var t := create_tween().set_trans(Tween.TRANS_SINE)
	if way > 0:
		t.tween_property(fold,"size:x",4.0,0.13).set_ease(Tween.EASE_IN)
		t.tween_property(fold,"position:x",to.position.x,0.13).set_ease(Tween.EASE_OUT)
		t.parallel().tween_property(fold,"size:x",to.size.x,0.13).set_ease(Tween.EASE_OUT)
	else:
		t.tween_property(fold,"position:x",from.end.x-4.0,0.13).set_ease(Tween.EASE_IN)
		t.parallel().tween_property(fold,"size:x",4.0,0.13).set_ease(Tween.EASE_IN)
		t.tween_property(fold,"position:x",to.position.x,0.001)
		t.tween_property(fold,"size:x",to.size.x,0.13).set_ease(Tween.EASE_OUT)
	t.tween_callback(func():
		fold.queue_free()
		busy = false)

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed:
		if not event.echo:
			if event.keycode == KEY_ESCAPE or Keys.is_key(event,"diary"): close()
			elif event.keycode in [KEY_RIGHT,KEY_PAGEDOWN] or Keys.is_key(event,"right"): turn(1)
			elif event.keycode in [KEY_LEFT,KEY_PAGEUP] or Keys.is_key(event,"left"): turn(-1)
			elif event.keycode >= KEY_1 and event.keycode <= KEY_5: go(event.keycode-KEY_1)
		get_viewport().set_input_as_handled()

# ---------------------------------------------------------------- drawing

func block(parent: Control, r: Rect2, color: String) -> ColorRect:
	var c := ColorRect.new()
	c.position = r.position
	c.size = r.size
	c.color = Color(color)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(c)
	return c

func words(parent: Control, t: String, r: Rect2, size: int, color := INK, center := false) -> float:
	var l := Label.new()
	l.text = t
	l.add_theme_font_override("font",h.ui.font)
	l.add_theme_color_override("font_color",Color(color))
	l.add_theme_constant_override("line_spacing",3)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if center: l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	# Long pages are written smaller, never cut.
	var high := 0.0
	while true:
		high = h.ui.font.get_multiline_string_size(t,HORIZONTAL_ALIGNMENT_LEFT,r.size.x,size,-1,3,TextServer.JUSTIFICATION_NONE).y+3.0*t.length()*size*0.5/r.size.x
		if high <= r.size.y or size <= 14: break
		size -= 1
	l.add_theme_font_size_override("font_size",size)
	l.position = r.position
	l.size = Vector2(r.size.x,high)
	parent.add_child(l)
	return high

func build() -> void:
	for c in leaf.get_children(): c.queue_free()
	for c in tabs_row.get_children(): c.queue_free()
	block(leaf,Rect2(88,72,1104,592),"2e1c15")
	block(leaf,Rect2(92,68,1096,592),"603a2b")
	block(leaf,Rect2(92,68,1096,4),"7d5140")
	for i in 3:
		block(leaf,Rect2(LEFT.position-Vector2(4-i,-6+i*2),LEFT.size),"8f7a56" if i%2 == 0 else "b9a67e")
		block(leaf,Rect2(RIGHT.position+Vector2(4-i,6-i*2),RIGHT.size),"8f7a56" if i%2 == 0 else "b9a67e")
	for r in [LEFT,RIGHT]:
		var paper := TextureRect.new()
		paper.texture = load("res://art/diary_paper.png")
		paper.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		paper.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		paper.position = r.position
		paper.size = r.size
		paper.mouse_filter = Control.MOUSE_FILTER_IGNORE
		leaf.add_child(paper)
	for i in 11:
		var y := 108+i*50
		block(leaf,Rect2(618,y,44,10),"3c2d23")
		block(leaf,Rect2(620,y+2,40,4),"b3a78c")
	for i in 2:
		var at := spread*2+i
		if at < pages.size(): page(pages[at],LEFT if i == 0 else RIGHT)
	corners()
	for i in TABS.size():
		var b := Button.new()
		b.text = TABS[i]
		b.focus_mode = Control.FOCUS_NONE
		var on := i == tab
		b.position = Vector2(128+i*190,24 if on else 34)
		b.size = Vector2(176,48 if on else 38)
		b.add_theme_font_override("font",h.ui.font)
		b.add_theme_font_size_override("font_size",22)
		for st in ["normal","hover","pressed"]:
			var box := StyleBoxFlat.new()
			box.bg_color = Color(CLOTH[i]).lightened(0.10 if st == "hover" and not on else 0.0).darkened(0.0 if on else 0.25)
			box.border_color = Color(CLOTH[i]).darkened(0.5)
			box.border_width_left = 4
			box.border_width_right = 4
			box.border_width_top = 4
			b.add_theme_stylebox_override(st,box)
		for k in ["font_color","font_hover_color","font_pressed_color"]: b.add_theme_color_override(k,Color("f0e4c4") if on else Color("cdbd99"))
		b.pressed.connect(go.bind(i))
		tabs_row.add_child(b)
	var x := Button.new()
	x.text = "Close"
	x.focus_mode = Control.FOCUS_NONE
	x.flat = true
	x.position = Vector2(1092,30)
	x.size = Vector2(90,34)
	x.add_theme_font_override("font",h.ui.font)
	x.add_theme_font_size_override("font_size",20)
	x.add_theme_color_override("font_color",Color("cdbd99"))
	x.pressed.connect(close)
	tabs_row.add_child(x)

# Dog-eared corners you can turn the page by.
func corners() -> void:
	for way in [-1,1]:
		var open_way: bool = (spread+way >= 0 and spread+way <= last_spread()) or (tab+way >= 0 and tab+way < TABS.size())
		if not open_way: continue
		var r: Rect2 = RIGHT if way > 0 else LEFT
		for i in 9:
			var w := 4.0*(9-i)
			var y: float = r.end.y-4.0*(i+1)
			var x: float = r.end.x-w if way > 0 else r.position.x
			block(leaf,Rect2(x,y,w,4),"6e5638")
			block(leaf,Rect2(x if way > 0 else x+w-4.0,y,4,4),"efe2c0")
		var b := Button.new()
		b.flat = true
		b.focus_mode = Control.FOCUS_NONE
		b.position = Vector2(r.end.x-110 if way > 0 else r.position.x,r.end.y-90)
		b.size = Vector2(110,90)
		b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		for st in ["normal","hover","pressed","focus"]: b.add_theme_stylebox_override(st,StyleBoxEmpty.new())
		b.pressed.connect(turn.bind(way))
		leaf.add_child(b)

func page(p: Dictionary, r: Rect2) -> void:
	var x := r.position.x+44
	var y := r.position.y+38
	var wide := r.size.x-88
	if p.has("small"): y += words(leaf,str(p.small),Rect2(x,y,wide,30),17,FADED)+2
	y += words(leaf,str(p.head),Rect2(x,y,wide,64),30,p.get("tone","7a3a2a"))+4
	block(leaf,Rect2(x,y,wide*0.62,3),"a58d62")
	y += 16
	if p.has("photo"):
		block(leaf,Rect2(x+2,y+4,wide*0.62,176),"79624c")
		block(leaf,Rect2(x,y,wide*0.62,176),"e1d5b9")
		var t := TextureRect.new()
		t.texture = p.photo
		t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		t.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		t.position = Vector2(x+8,y+8)
		t.size = Vector2(wide*0.62-16,140)
		t.mouse_filter = Control.MOUSE_FILTER_IGNORE
		leaf.add_child(t)
		if p.has("under"): words(leaf,str(p.under),Rect2(x+10,y+150,wide*0.62-16,24),16,FADED)
		y += 194
	var chips: Array = p.get("chips",[])
	var room: float = r.end.y-y-30-(56 if not chips.is_empty() or p.has("mark") else 0)
	for part in p.get("lines",[]):
		var used := words(leaf,str(part),Rect2(x,y,wide,room),int(p.get("size",23)))
		y += used+10
		room -= used+10
		if room < 24: break
	if p.has("then"):
		var half := r.position.y+288
		var second: Dictionary = p.then
		half += words(leaf,str(second.head),Rect2(x,half,wide,64),30,"7a3a2a")+4
		block(leaf,Rect2(x,half,wide*0.62,3),"a58d62")
		words(leaf,str(second.lines[0]),Rect2(x,half+16,wide,150),int(second.get("size",23)))
	if not chips.is_empty():
		var row := HFlowContainer.new()
		row.add_theme_constant_override("h_separation",16)
		row.position = Vector2(x,r.end.y-78)
		row.size = Vector2(wide-60,44)
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		leaf.add_child(row)
		for c in chips: row.add_child(c)
	if p.has("mark"): words(leaf,str(p.mark),Rect2(x,r.end.y-74,wide-70,40),21,"7a3a2a")

# ---------------------------------------------------------------- what it says

func write(which: int) -> Array:
	match which:
		0: return today()
		1: return journal()
		2: return people()
		3: return how_to()
	return clippings()

func day_word(d: int) -> String: return "Day %d" % d if d > 0 else "Thursday"

func today() -> Array:
	var s = h.survival
	var body := []
	var eats: String = {"Full":"I'm full","Fed":"I've eaten"}.get(s.need_word(s.satiety,"food"),"I'm "+s.need_word(s.satiety,"food").to_lower())
	var drinks: String = {"Quenched":"I'm not thirsty","Fine":"I'm not thirsty"}.get(s.need_word(s.hydration,"water"),"I'm "+s.need_word(s.hydration,"water").to_lower())
	body.append("%s. %s. It's %s in here." % [eats,drinks,s.warmth_word().to_lower()])
	if h.health < 75: body.append("%s. I can feel it when I climb the step." % s.health_word())
	body.append("%s in the fridge. The jug is %s." % [s.count_word(h.food,"tin"),s.tank_word()])
	body.append(("Sticks to light the stove, nothing to keep it going." if s.sticks > 0 else "Nothing to burn.") if s.wood <= 0 else ("Firewood by the stove, not much." if s.wood <= 2 else "Firewood stacked by the stove."))
	var with := []
	if not s.passenger.is_empty(): with.append(str(s.passenger.name)+(" is out there somewhere." if s.away() else " is on the bench."))
	if h.has_dog and h.has_cat: with.append("The dog has the floor. The cat has everything else.")
	elif h.has_dog: with.append("The dog sleeps by the door.")
	elif h.has_cat: with.append("The cat sleeps where it likes.")
	if with.is_empty(): with.append("Just me.")
	body.append(" ".join(with))
	var out := [{"head":day_word(0 if h.before() else h.day),"lines":body,"mark":"Cal. Whitefish Island. North on 71."}]
	out.append({"head":"On my mind","lines":mind()})
	return out

func upper(t: String) -> String: return t.substr(0,1).to_upper()+t.substr(1)

# Help that answers how it is going. It notices; it doesn't say what to do.
func mind() -> Array:
	var s = h.survival
	var out := []
	if s.satiety < 30 and h.food > 0: out.append("My stomach hurts, and there's food in the fridge. What am I saving it for?")
	elif h.food <= 0: out.append("The fridge is empty. I keep opening it anyway.")
	if s.hydration < 30 and h.water > 0: out.append("My head pounds. The jug isn't even empty.")
	elif h.water <= 2: out.append("I can see the bottom of the jug.")
	if s.wound > 0 and (h.bandages > 0 or s.medkits > 0): out.append("The cut is hot around the edges, and the bandage is still in its paper.")
	if s.warmth < 35: out.append("My breath shows in here. The stove has wood next to it and no fire in it." if s.wood > 0 else "My breath shows in here. Nothing left to burn.")
	if s.jobs.fuel < 15: out.append("The needle is lying down.")
	if s.jobs.condition() < 40: out.append("She rattles in places she didn't use to.")
	if s.mood < 25: out.append("I talked to the stove for a while. It's a good listener.")
	if s.horde != null and s.horde.active and out.size() < 4: out.append("There's dust behind us that isn't from us.")
	if out.is_empty(): out.append(["Nothing hurts. I don't trust it.","A good day. I'm writing it down so I can prove it.","Quiet. I counted everything twice and got the same number."][h.day % 3])
	return out.slice(0,4)

func journal() -> Array:
	var out := []
	for p in h.survival.diary:
		var chips := []
		for k in p.get("delta",{}): chips.append(tools.chip(k,int(p.delta[k]),h.ui.font))
		for g in p.get("found",[]): chips.append(tools.chip_item(g,1,h.ui.font))
		for g in p.get("lost",[]): chips.append(tools.chip_item(g,-1,h.ui.font))
		out.append({"small":day_word(int(p.get("day",0))) if not (h.before() or str(p.title) == "By the lake") else "Thursday","head":str(p.title),"lines":[str(p.text)],"chips":chips.slice(0,7)})
	if out.is_empty(): out.append({"head":"Empty","lines":["Nothing written yet."]})
	return out

func people() -> Array:
	var st = h.survival.story
	var marks: Array = st.traces.duplicate()
	var out := [{"head":"Cal","photo":load("res://art/forrude.png"),"under":"Whitefish. Just us.","lines":["My brother. He signs with a C and an arrow, like when we were kids."],"tone":"7a3a2a"}]
	if marks.is_empty(): marks.append("Nothing yet. He said he'd leave marks.")
	for i in range(0,marks.size(),4):
		out.append({"head":"Signs of him","lines":marks.slice(i,i+4),"size":21})
	for one in st.folk:
		var lines := []
		if str(one.get("says","")) != "": lines.append("\"%s\"" % one.says)
		for n in one.notes.slice(-4): lines.append(str(n))
		var p := {"small":"Met on "+day_word(int(one.day)).to_lower() if int(one.day) > 0 else "Met on Thursday","head":str(one.name),"lines":lines}
		var face := portrait(str(one.get("sprite","")))
		if face != null: p["photo"] = face
		out.append(p)
	return out

func portrait(sprite: String) -> Texture2D:
	var path := "res://art/%s.png" % sprite
	if sprite == "" or not ResourceLoader.exists(path): return null
	var t: Texture2D = load(path)
	var cut := AtlasTexture.new()
	cut.atlas = t
	var w := float(t.get_width())
	cut.region = Rect2(w*0.18,0,w*0.64,w*0.36)
	return cut

func how_to() -> Array:
	var out := []
	var cards := {}
	for e in JSON.parse_string(FileAccess.get_file_as_string("res://data/tutorial_cards.json")): cards[e.id] = e
	var seen: Dictionary = h.guide.seen if h.guide != null else {}
	var lived: bool = h.before() or preload("res://prologue.gd").played()
	var order := []
	if lived: order.append_array(MET_FIRST)
	for id in ["look","turn","needs","end_day","prepared","drive","light"]+["day2","day3","day4","day5","day6"]:
		if seen.has(id) and not id in order: order.append(id)
	for id in seen.keys():
		if cards.has(id) and not id in order and not id in ["move","take","load","leave"]: order.append(id)
	for id in order:
		if not cards.has(id): continue
		var t: String = str(cards[id].text).replace("{move}",Keys.move_words())
		for key in ["use","drive","run","drop","turn","light"]: t = t.replace("{"+key+"}",Keys.name_of(key))
		out.append({"head":str(cards[id].title),"lines":[t.replace("\n"," ")],"size":25})
	if out.is_empty(): out.append({"head":"Empty","lines":["You learn as you go."]})
	# Two topics to a page.
	var paired := []
	for i in range(0,out.size(),2):
		var p: Dictionary = out[i]
		if i+1 < out.size(): p["then"] = out[i+1]
		paired.append(p)
	return paired

func clippings() -> Array:
	var st = h.survival.story
	var out := []
	var last := ""
	for m in st.phone:
		var key := "%d%s" % [int(m[0]),m[1]]
		var said: String = ("Me: " if m[2] == "me" else "")+str(m[3])
		if key == last and out.back().lines.size() < 7: out.back().lines.append(said)
		else: out.append({"small":day_word(int(m[0]))+", on the phone","head":str(m[1]),"lines":[said],"size":20,"day":int(m[0])})
		last = key
	for c in st.clips:
		out.append({"small":"%s, %s" % [day_word(int(c.day)),c.kind],"head":str(c.title),"lines":[str(c.text)],"day":int(c.day)})
	var n := 0
	for p in out:
		p["n"] = n
		n += 1
	out.sort_custom(func(a,b): return a.day < b.day or (a.day == b.day and a.n < b.n))
	if out.is_empty(): out.append({"head":"Empty","lines":["Nothing kept yet."]})
	return out
