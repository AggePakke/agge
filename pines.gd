extends RefCounted

const AIR := [
	["North Channel. June here. The phones are down. I'll read the names again.", "June on North Channel. The school buses left without their route signs.", "North Channel. June here. The board is lit up, but I can't get a line."],
	["North Channel. I'm still here. If you hear me, Tom, I got the kids.", "June again. Someone brought coffee to the studio. It's cold, but it's coffee.", "Tom, it's June. The kids keep asking when you'll be here."],
	["It's June. I've got a list of people at the rink. Give me a second.", "North Channel. No calls today. I'll stay until the generator cuts out.", "June here. I found Tom's record. I'll put it on after the names."],
	["June here. The studio's empty. You can hear the lake through the broken glass.", "North Channel. I've run out of names. I'm going to play Tom's record.", "North Channel. We moved the microphone down to the basement."],
	["A recording of June reads the same names twice. The tape catches.", "June's voice, mid-sentence. A click. The same sentence again.", "A needle skips. June starts reading the list from the top."],
	["North Channel's station chime plays to an empty studio.", "A strip of piano music, then the soft clunk of a tape running out.", "Three notes of the North Channel chime. Nothing after that."]]
func broadcast(day: int) -> String:
	var chapter := 0
	for boundary in [4,8,15,25,37]:
		if day>=boundary: chapter+=1
	return AIR[chapter][(day-1)%3]

func passenger(s) -> String:
	var p: Dictionary = s.passenger
	var name_value := str(p.name)
	if int(p.get("trust",50))<30: return name_value+" keeps a bag close to the door."
	if s.seasons.winter: return name_value+" breathes into a sleeve and wipes a circle in the frost."
	if s.seasons.weather in ["storm","drizzle"]: return name_value+" follows a drop of water down the glass."
	var habits := {
		"mechanic":" taps along with a rattle under the dash.",
		"guard":" checks the latch again.",
		"scout":" ties a knot in a shoelace with eyes closed.",
		"nurse":" checks a pulse by the clock.",
		"trapper":" works a kink out of a length of wire.",
		"optimist":" draws a little sun on the map.",
		"farmer":" rolls a seed between two fingers.",
		"pharmacist":" flattens an empty blister pack.",
		"butcher":" rubs an old scar across a thumb."}
	var trait_id := str(p.get("trait",""))
	if habits.has(trait_id) and s.h.day%2==1: return name_value+habits[trait_id]
	var moments := [" folds the map along the old creases."," checks the time on a watch that stopped."," hums a few notes, then starts again."," turns a faded ticket over and over."," counts the telephone poles going by." if s.h.v4.driving else " picks a pine needle out of a cuff."]
	return name_value+moments[posmod(name_value.hash()+s.h.day,moments.size())]

# Two existing story choices. Keep all input and focus on the original buttons.
var page: TextureRect
var original_layout := {}

func picture(s,key: String):
	var box: VBoxContainer = s.card_box
	if not box.visible or not s.card.visible: return
	var image: Image = s.h.stage.load_picture("pines_"+key).get_image()
	if key=="car": image = image.get_region(Rect2i(198,0,200,144))
	var photo: Control = s.polaroid(image)
	page = TextureRect.new()
	page.texture = load("res://art/diary_paper.png")
	page.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	page.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	page.position = Vector2(146,132)
	page.size = Vector2(988,456)
	s.card.add_child(page)
	s.card.move_child(page,box.get_index())
	page.add_child(photo)
	photo.position = Vector2(34,58)
	original_layout = {"pos":box.position,"size":box.size}
	# The diary page is the paper here.
	s.card_paper.add_theme_stylebox_override("panel",StyleBoxEmpty.new())
	box.position = Vector2(496,181)
	box.size = Vector2(580,0)
	for item in [s.card_title,s.card_body,s.card_choices,s.prepared_row,s.card_pic]:
		original_layout[item] = item.custom_minimum_size
		item.custom_minimum_size.x = 580
	for label in [s.card_title,s.card_body]:
		original_layout[str(label)] = [label.get_theme_color("font_color"),label.get_theme_constant("outline_size"),label.get_theme_font_size("font_size"),label.horizontal_alignment,label.get_theme_color("font_shadow_color")]
		label.add_theme_color_override("font_shadow_color",Color.TRANSPARENT)
		label.add_theme_constant_override("outline_size",0)
		label.add_theme_font_size_override("font_size",27 if label==s.card_title else 22)
		label.add_theme_color_override("font_color",Color("763d28") if label==s.card_title else Color("30261e"))
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	box.reset_size.call_deferred()
	fit_page.call_deferred(s,box,page)

func fit_page(s,box: VBoxContainer,current: TextureRect):
	if current!=page or not is_instance_valid(current): return
	box.size = Vector2(580,0)
	box.queue_sort()
	await box.get_tree().process_frame
	if current!=page or not is_instance_valid(current): return
	if box.size.x>600 or box.size.y>380:
		reset_picture(s)
	else:
		box.position.y = floor(360-box.size.y*0.5)

func reset_picture(s):
	if not is_instance_valid(page): return
	page.hide()
	page.queue_free()
	page = null
	var box: VBoxContainer = s.card_box
	for item in [s.card_title,s.card_body,s.card_choices,s.prepared_row,s.card_pic]:
		item.custom_minimum_size = original_layout[item]
	for label in [s.card_title,s.card_body]:
		var data: Array = original_layout[str(label)]
		label.add_theme_color_override("font_color",data[0])
		label.add_theme_constant_override("outline_size",data[1])
		label.add_theme_font_size_override("font_size",data[2])
		label.horizontal_alignment = data[3]
		label.add_theme_color_override("font_shadow_color",data[4])
	box.position = original_layout.pos
	box.size = original_layout.size
	original_layout.clear()
