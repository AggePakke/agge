extends CanvasLayer
const Keys = preload("res://keys.gd")
const ORDER := ["move","take","load","leave","look","turn","homes","water","needs","daylight","end_day","prepared","door","drive","light","diary"]
const HEADINGS := ["Before we leave","The driveway","Inside the camper","Supplies","The day","Nightfall","On the road","After dark"]
var cards := {}
var page := 0
var auto := false
var holder: Control
var font: FontVariation
var returning: Callable
var locked := false

func setup(parent: Node, cinematic: bool, on_return := Callable()) -> void:
	auto = cinematic
	returning = on_return
	layer = 81
	parent.add_child(self)
	var f := FontFile.new()
	f.data = load("res://fonts/StillHereText.ttf").data
	f.antialiasing = TextServer.FONT_ANTIALIASING_NONE
	f.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_DISABLED
	f.hinting = TextServer.HINTING_NONE
	f.oversampling = 1.0
	font = FontVariation.new()
	font.base_font = f
	font.spacing_space = 2
	for entry in JSON.parse_string(FileAccess.get_file_as_string("res://data/tutorial_cards.json")):
		cards[entry.id] = entry
	var dim := ColorRect.new()
	dim.color = Color(0.035,0.026,0.02,0.67)
	dim.size = Vector2(1280,720)
	add_child(dim)
	show_page(0)

func block(at: Vector2, wh: Vector2, color: String):
	var rect := ColorRect.new()
	rect.position = at
	rect.size = wh
	rect.color = Color(color)
	holder.add_child(rect)

func picture(file: String,at: Vector2,wh: Vector2):
	var tex := TextureRect.new()
	tex.texture = load("res://art/"+file+".png")
	tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tex.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	tex.position = at
	tex.size = wh
	holder.add_child(tex)

func ink(words: String,at: Vector2,sz: int,color := "2b211b",limit := 220):
	var l := Label.new()
	l.text = words
	l.position = at
	l.add_theme_font_override("font",font)
	while sz>8 and font.get_string_size(words,HORIZONTAL_ALIGNMENT_LEFT,-1,sz).x>limit: sz -= 1
	l.add_theme_font_size_override("font_size",sz)
	l.add_theme_color_override("font_color",Color(color))
	holder.add_child(l)

func memory_page():
	var paper := Vector2(59,105)
	block(paper,Vector2(207,133),"79624c")
	block(paper-Vector2(2,2),Vector2(207,133),"e1d5b9")
	picture("forrude",paper+Vector2(5,5),Vector2(192,108))
	block(paper+Vector2(72,-7),Vector2(58,13),"b9a57a")
	ink("Last summer. Just us.",Vector2(74,220),12)
	ink("A note from Cal",Vector2(346,112),17)
	ink("I'll leave my initial and an",Vector2(346,146),13)
	ink("arrow where the road forks.",Vector2(346,163),13)
	ink("Same as when we were kids.",Vector2(346,191),13)
	ink("Cal",Vector2(346,218),16,"714631")
	ink("C",Vector2(490,209),26,"714631")
	block(Vector2(511,223),Vector2(42,3),"714631")
	for i in 9:
		for sign_at in [-1,1]:
			block(Vector2(552-i,223+i*sign_at),Vector2(3,3),"714631")

func show_page(which: int):
	page = clampi(which,0,HEADINGS.size()-1)
	var turning := is_instance_valid(holder) and auto
	if holder: holder.queue_free()
	holder = Control.new()
	holder.scale = Vector2(2,2)
	add_child(holder)
	block(Vector2(15,62),Vector2(610,236),"482d23")
	block(Vector2(18,65),Vector2(604,230),"704735")
	for i in 2:
		var x := 23+i*299
		block(Vector2(x,73),Vector2(295,216),"9c845e")
		picture("diary_paper",Vector2(x,69),Vector2(295,216))
		if auto and page==0: continue
		var id: String = ORDER[(page-1 if auto else page)*2+i]
		var item: Dictionary = cards[id]
		var existing := ResourceLoader.exists("res://art/tutorial_card_"+id+".png")
		var pos := Vector2(x+3,111)
		picture("tutorial_card_"+id if existing else "tutorial_card_blank",pos,Vector2(288,128))
		if not existing:
			var marks := {
				"move":["     ###    ","    #####   ","    #####   ","    ####    ","     ##     ","  ##        "," ####  ##   "," ####  ##   ","  ###       ","  ###       ","            ","   ##       ","   ##       "],
				"take":["    ####    ","   #    #   ","  ########  "," #        # "," # ###### # "," #        # ","###      ###","# # #### # #","# ##    ## #","# ##    ## #","### #### ###","  ########  "],
				"load":["    ####    ","   #    #   ","   #    #   "," ###    ### ","  #      #  ","   #    #   ","    #  #    ","#    ##    #","#          #","#          #","############","############"],
				"leave":["  ####      "," #    #     ","#  ##  #    ","#  ##  #    "," #     #    ","  ###   #   ","     #   #  ","      #   # ","       #   #","        #  #","         ## "],
				"water":["    ####    ","    ####    ","    #  #    ","   #    #   ","  #      #  ","  #  ##  #  ","  ###### #  ","  # ######  ","  # ######  ","  # ######  ","  # ######  ","   ######   "],
				"light":["     #######","     #    ##","     #    ##","     #######","      #  ## ","      #  ## ","     #  ##  ","    #  ##   ","   #  ##    ","  #  ##     "," #  ##      ","  ###       "],
				"turn":["    ####    ","  ##    ##  "," #        # ","##        ##","#          #","    #      #","   ##      #","  ######### "," #########  ","  ###       ","   ##       ","    #       "]}
			for row in marks[id].size():
				for col in marks[id][row].length():
					if marks[id][row][col]=="#": block(pos+Vector2(11+3*col,46+3*row),Vector2(3,3),"2b211b")
		if auto:
			var scraps := {
				"move":["Before a trip","A moment to look around","the house before the","packing starts."],
				"take":["Packing","Three spaces in the bag.","Some things take up","more room than others."],
				"load":["The driveway","The loading spot is marked","beside the camper. Only","what's loaded comes along."],
				"leave":["Departure","We can leave early from","the loading spot. When time","runs out, we go."],
			}
			var note: Array = scraps[id]
			ink(note[0],pos+Vector2(59,22),16)
			for k in 3: ink(note[k+1],pos+Vector2(59,48+k*16),12)
			continue
		ink(item.title,pos+Vector2(59,22),16)
		var words: String = item.text.replace("{move}",Keys.move_words())
		for key in ["use","drive","run","drop","turn","light"]:
			words = words.replace("{"+key+"}",Keys.name_of(key))
		var lines := words.split("\n")
		for j in lines.size(): ink(lines[j],pos+Vector2(59,44+j*14),12)
	if auto and page==0: memory_page()
	ink("CAL'S ROAD BOOK" if auto else "FIELD NOTES",Vector2(41,82),13,"72533b")
	ink((["In case we split up","Before we leave","At the camper"][page] if auto else HEADINGS[page]),Vector2(345,82),13,"72533b")
	if not auto:
		ink("North on 71  /  Whitefish Island",Vector2(41,96),9,"72533b")
	for j in 9:
		var y := 84+j*23
		block(Vector2(313,y),Vector2(15,5),"503e31")
		block(Vector2(314,y+1),Vector2(13,2),"af9f82")
	for j in (3 if auto else HEADINGS.size()): block(Vector2(348+14*j,262),Vector2(10,3),"74432d" if page==j else "b3a581")
	if auto:
		ink(["Lake of the Woods", "Getting ready", "Leaving home"][page],Vector2(42,255),12,"72533b")
		if page>0:
			var keys := [
				[Keys.move_words()+"  Walk", "Mouse  Look", Keys.name_of("run")+"  Run", Keys.name_of("use")+"  Take", Keys.name_of("drop")+"  Drop"],
				[Keys.name_of("use")+"  Load at camper", Keys.name_of("drive")+"  Drive off"]]
			var row: Array = keys[page-1]
			var width := 575.0/row.size()
			for k in row.size():
				var label: String = row[k]
				var w := minf(width-4,font.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,13).x)
				ink(label,Vector2(round(32+width*k+(width-w)*0.5),323),13,"eddcb9",int(width)-4)
	else:
		for spec in [["Earlier",40,-1],["Diary",185,0],["Later",505,1]]:
			var b := Button.new()
			b.position = Vector2(spec[1],248)
			b.size = Vector2(90,28)
			b.text = spec[0]
			b.flat = true
			b.add_theme_font_override("font",font)
			b.add_theme_font_size_override("font_size",13)
			for k in ["font_color","font_hover_color","font_focus_color","font_pressed_color"]: b.add_theme_color_override(k,Color("422919"))
			b.visible = page+int(spec[2]) in range(HEADINGS.size())
			b.pressed.connect(navigate.bind(spec[2]))
			holder.add_child(b)
	if turning:
		var fold := ColorRect.new()
		fold.color = Color("beac88")
		fold.size = Vector2(292,214)
		fold.position = Vector2(322,70)
		holder.add_child(fold)
		var paper_turn := fold.create_tween()
		paper_turn.tween_property(fold,"size:x",1.0,0.15)
		paper_turn.tween_property(fold,"position:x",26.0,0.14)
		paper_turn.parallel().tween_property(fold,"size:x",292.0,0.14)
		paper_turn.tween_callback(fold.queue_free)
		return
	holder.position = Vector2(0,20)
	var t := holder.create_tween()
	t.tween_property(holder,"position:y",0.0,0.23).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

func navigate(dir: int):
	if locked: return
	if dir==0:
		locked = true
		queue_free()
		if returning.is_valid(): returning.call()
	else: show_page(page+dir)

func _input(e: InputEvent):
	if auto or not (e is InputEventKey and e.pressed and not e.echo): return
	match e.keycode:
		KEY_LEFT: navigate(-1)
		KEY_RIGHT: navigate(1)
		KEY_ESCAPE: navigate(0)
		_:
			if Keys.is_key(e,"diary"): navigate(0)
	get_viewport().set_input_as_handled()

