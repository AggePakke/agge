extends RefCounted
# Still Here v0.99: what just changed, as pictures. The text tells what
# happened; it no longer ends every time in "Plenty of food. It hurts a
# little." The strip under the gauges watches the stores themselves, so it is
# always right, whatever scene or event gave or took.

const KEEP := 3.4
const SHOWN := ["health","food","raw_meat","water","wood","sticks","medicine","medkit","bandages","batteries","matches","tape","scrap","fuel","blankets","dog_food","bottle"]
const DRAWN := {
	"wood":["..............","..............",".....nnnnn....","...nnvvvvvnn..","..nvvvvvvvvfn.","..nvwvvwvvffn.","..nnnnnnnnnnnn",".nvvvvvnfffFfn","nvvwvvvnfggfgn","nvvvvwvnfgFfgn","nvwvvvvnfggfgn",".nnnnnnnnffnn.","..............",".............."],
	"batteries":["..............","......mmm.....",".....mMMMm....","....ffffffg...","....fFffffg...","....fFffffg...","....nnnnnnn...","....nvnnnnn...","....nvnnnnn...","....nvnWnnn...","....nvWWWnn...","....nvnWnnn...","....nnnnnnn...",".............."],
	"sticks":["............nn","...n......nvn.","...nvn...nvn..","....nvn.nvn...",".n...nvnvnn...",".nvn..nVvvvnn.","..nvvnvVnnvvvn","...nnvVvn.nnn.","....nVnnvn....","...nvn..nvn...","..nvn....nvn..",".nvn......nvn.",".nn........nn.",".............."],
	"raw_meat":["..............","....WWWWWW....","..WWrrrrrrWW..",".WrRRRRRRRRrW.","WrRRPPRRRRRRrW","WrRPRRPRRPPRrW","WrRPRRPRPRRRrW","WrRRPPRRRPRRrW",".WrRRRRRRRRrW.","..WrRRRRRRrW..","...WrrRRrrW...","....WWrrWW....","......WW......",".............."],
	"scrap":["..............",".....mmmm.....",".mm.mMMMMm.mm.",".mMmMMMMMMmMm.","..mMMMmmMMMm..",".mMMMm..mMMMm.","mMMMm....mMMMm","mMMMm....mMMMm",".mMMMm..mMMMm.","..mMMMmmMMMm..",".mMmMMMMMMmMm.",".mm.mMMMMm.mm.",".....mmmm.....",".............."],
}
const INKS := {"n":"3a2716","v":"8a5a36","w":"6d4428","V":"a8764a","f":"d9b27a","F":"efd3a0","g":"b98a55","r":"5a1a1c","R":"b4403c","P":"d97a6c","W":"f0e2d0","m":"3c4246","M":"8d979b"}

var h
var last := {}
var clock := 0.0
var day := 0
var strip: PanelContainer
var row: HBoxContainer
var live := {}          # key: [amount, seconds left, chip]
var tools

func setup(host) -> void:
	h = host
	tools = preload("res://diary.gd").new()
	tools.h = h
	strip = PanelContainer.new()
	var box := StyleBoxFlat.new()
	box.bg_color = Color(0.04,0.035,0.03,0.80)
	box.content_margin_left = 10
	box.content_margin_right = 12
	box.content_margin_top = 3
	box.content_margin_bottom = 3
	strip.add_theme_stylebox_override("panel",box)
	strip.position = Vector2(20,96)
	strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	strip.z_index = 20
	row = HBoxContainer.new()
	row.add_theme_constant_override("separation",16)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	strip.add_child(row)
	strip.hide()
	h.add_child(strip)

func icon(key: String) -> Texture2D:
	if DRAWN.has(key):
		if not h.ui.icons.has(key):
			var img := Image.create(14,14,false,Image.FORMAT_RGBA8)
			for y in 14:
				for x in 14:
					var ch: String = DRAWN[key][y][x]
					if INKS.has(ch): img.set_pixel(x,y,Color(INKS[ch]))
			h.ui.icons[key] = ImageTexture.create_from_image(img)
		return h.ui.icons[key]
	return tools.icon_for(key)

func look() -> Dictionary:
	var s = h.survival
	var now := {}
	for k in SHOWN: now[k] = h.health if k == "health" else (s.jobs.fuel if k == "fuel" else s.amount(k))
	for entry in h.stage.DECOR:
		if s.gear.has(entry[0]): now["@"+str(entry[0])] = 1
	return now

func silent() -> bool:
	return h.intro_active or h.before() or h.survival.game_over or h.health <= 0 or (h.night and not h.survival.card.visible)

func tick(delta: float) -> void:
	if h.survival == null or h.survival.card == null: return
	# A new day has its own list on the counter (ui.morning_chips).
	if h.day != day:
		day = h.day
		for k in live: live[k][2].queue_free()
		live.clear()
		last = look()
	var held: bool = (h.survival.card.visible or h.animation_busy) and not h.v4.driving
	for k in live.keys():
		if not held: live[k][1] -= delta
		live[k][2].modulate.a = clampf(live[k][1]/0.5,0.0,1.0)
		if live[k][1] <= 0.0:
			live[k][2].queue_free()
			live.erase(k)
	strip.visible = not live.is_empty() and h.ui.hud.visible
	strip.size = Vector2.ZERO
	# Under the gauges; at the bottom when a card hangs up there.
	strip.position = Vector2(640-strip.get_combined_minimum_size().x/2.0,662) if h.survival.card.visible else Vector2(20,96)
	clock -= delta
	if clock > 0.0: return
	clock = 0.12
	var now := look()
	if last.is_empty() or silent():
		last = now
		return
	# A new run, a loaded game, the house left behind: not something you got.
	var things := 0
	for k in now: things += int(str(k).begins_with("@") and not last.has(k))
	for k in last: things += int(str(k).begins_with("@") and not now.has(k))
	if things > 4:
		last = now
		return
	for k in now: note(k,int(now[k])-int(last.get(k,0)))
	for k in last:
		if not now.has(k): note(k,-1)
	last = now

func note(key: String, n: int) -> void:
	if n == 0: return
	# The tank goes down while you drive; you can see that on the gauge.
	if key == "fuel" and n < 0 and h.v4.driving: return
	var sum: int = n+(int(live[key][0]) if live.has(key) else 0)
	if live.has(key):
		live[key][2].queue_free()
		live.erase(key)
	if sum == 0: return
	var item := key.begins_with("@")
	var picture: Texture2D = h.stage.art.get(key.substr(1)) if item else icon(key)
	var word := (key.substr(1) if item else key.replace("_"," ")).to_lower() if picture == null else ""
	var mark := ("+" if sum > 0 else "-") if item or key in ["health","fuel"] else ("+%d" % sum if sum > 0 else str(sum))
	var chip: Control = tools.make_chip(picture,mark,word,sum > 0,h.ui.font)
	for l in chip.get_children():
		if l is Label: l.add_theme_color_override("font_color",Color("a9cf7c") if sum > 0 else Color("e4806a"))
	row.add_child(chip)
	# No more than fits beside the book.
	if live.size() >= 11:
		var old: String = live.keys()[0]
		live[old][2].queue_free()
		live.erase(old)
	live[key] = [sum,KEEP,chip]
