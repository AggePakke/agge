extends RefCounted
# Still Here v67 (Agge): driving doesn't hand you anything. It takes you to a
# new PLACE. Each place has what it has: fish in the lake, dead wood, a
# farmhouse with a few rooms, a game trail, maybe a wreck with fuel in it.
# Every job you do there takes a little of it, and it doesn't come back. You
# stay until the place is used up or the horde is too close, then you drive.
# Early places are rich; later ones have been picked over, and winter thins
# everything out. Nothing about it is a number on the screen.

var s
var h
var stop := -999
var kind := "lake"
var stock := {}
var arrived_day := 0
var boost := 0.0

const KIND_NAMES := {"lake":"a lake","mountains":"a creek under the mountains","house":"an empty farm","woods":"a logging road in the woods"}
# What you see from the driver's seat when you pull in.
const PLATES := {"lake":"","mountains":"stop_creek_crossing","house":"stop_ranger_station","woods":"forrude"}

func setup(survival) -> void:
	s = survival
	h = survival.h

# How much a place still has to give: falls with the days, and with winter.
func richness() -> float:
	var r := 1.15 - 0.016*float(h.day - 1)
	if s.seasons != null and s.seasons.winter: r -= 0.2
	return clampf(r + boost,0.35,1.5)

func n(lo: int, hi: int) -> int:
	return maxi(0,int(round(h.rng.randi_range(lo,hi)*richness())))

func ensure() -> void:
	if stop != h.stop_number: arrive()

# Same roll as outdoor_stop.roll_kind(), for runs without the outdoor scene
# (the balance simulator), so it doesn't play every stop at a lake.
func roll_kind() -> String:
	# v68: a seeded generator, not hash() of a short string: that hash
	# counts up by one per stop, which gave long runs of the same place kind.
	var gen := RandomNumberGenerator.new()
	gen.seed = int(s.run_salt) * 7919 + h.stop_number * 104729 + 17
	var r: int = gen.randi_range(0,99)
	if r < 25: return "lake"
	if r < 45: return "mountains"
	if r < 72: return "house"
	return "woods"

func arrive() -> void:
	stop = h.stop_number
	arrived_day = h.day
	# v68: whoever stood at the last place's door stays there.
	s.visitor = {}
	kind = h.outdoor.roll_kind() if h.outdoor != null else roll_kind()
	# v68 (continuity): what you learned on the road is true. A tip about a
	# better place (smoke on the horizon, a map route, pharmacy keys, a note
	# about a farm) makes the next place richer, or a certain kind of place.
	boost = 0.25*float(s.stop_bonus)
	s.stop_bonus = 0
	var told: String = s.next_kind
	if told != "":
		kind = told
		s.next_kind = ""
	var winter: bool = s.seasons != null and s.seasons.winter
	stock = {"wood":n(3,6),"fish":0,"game":0,"forage":0,"rooms":[],"barrel":0,"wreck":0}
	match kind:
		"lake":
			stock.fish = n(3,6)
			stock.forage = 0 if winter else n(0,2)
		"mountains":
			stock.fish = n(1,3)
			stock.game = n(1,2)
		"house":
			var rooms := ["kitchen","cellar","barn"]
			rooms.shuffle()
			stock.rooms = rooms.slice(0,2 if richness() < 0.7 else 3)
			stock.barrel = 0 if winter else 2
			stock.wood = n(2,4)
		"woods":
			stock.wood = n(5,8)
			stock.game = n(2,4)
			stock.forage = 0 if winter else n(1,3)
	if told == "house":
		# The tip was right: the barrel is there, and the cellar is too.
		stock.barrel = 2
		if not "cellar" in stock.rooms: stock.rooms.append("cellar")
	if h.rng.randf() < 0.5: stock.wreck = n(14,30)
	set_windshield()

# v68: the rival got here first. Half of everything is gone.
func plunder() -> void:
	for k in ["wood","fish","game","forage","barrel","wreck"]:
		stock[k] = int(stock.get(k,0))/2
	var rooms: Array = stock.get("rooms",[])
	if rooms.size() > 1: rooms.resize(1)

func left(key: String) -> int:
	if key == "rooms": return (stock.get("rooms",[]) as Array).size()
	return int(stock.get(key,0))

func take(key: String, amount: int = 1) -> int:
	var have := left(key)
	var got := mini(have,amount)
	if key != "rooms": stock[key] = have - got
	return got

func has_water() -> bool:
	return kind in ["lake","mountains"] or left("barrel") > 0

# One line for what you see when you look out. Words, not numbers.
func describe() -> String:
	var bits := []
	match kind:
		"lake":
			bits.append("A lake behind a strip of reeds." if left("fish") > 0 else "A flat gray lake. Nothing rises any more.")
		"mountains":
			bits.append("A creek runs cold and fast under the mountains.")
		"house":
			if left("rooms") > 0: bits.append("A farm, doors open. Nobody comes out.")
			else: bits.append("The farm you've already been through.")
		"woods":
			bits.append("A logging road into the spruce. Dead wood everywhere." if left("wood") > 2 else "A logging road into the spruce.")
	if kind != "woods" and left("wood") <= 0: bits.append("You've burned all the dry wood here.")
	if left("wreck") > 0: bits.append("A car sits in the ditch with its doors open.")
	return " ".join(bits)

# How picked-over it feels, for the morning: tells you when to move on.
func worn_line() -> String:
	var total := left("wood") + left("fish") + left("game") + left("forage") + left("rooms")*2 + left("barrel")
	if total <= 1: return "There's nothing left for you here."
	if total <= 4: return "This place is running thin."
	return ""

# ---------------------------------------------------------------- windshield

var road_texture: Texture2D
func set_windshield(driving: bool = false) -> void:
	var panel: MeshInstance3D = h.stage.windshield_landscape if h.stage != null else null
	if panel == null: return
	var m := panel.material_override as StandardMaterial3D
	if road_texture == null: road_texture = m.albedo_texture
	var tex: Texture2D = road_texture
	if not driving:
		var key: String = PLATES.get(kind,"")
		if key != "":
			var t: Texture2D = h.stage.load_picture(key)
			if t != null: tex = t
		elif kind == "lake":
			tex = lake_plate()
	m.albedo_texture = tex
	var q := panel.mesh as QuadMesh
	if q != null: q.size = Vector2(q.size.x,q.size.x*float(tex.get_height())/tex.get_width())

# The lake seen over the bonnet: the painted far shore, then open water.
var _lake: Texture2D
func lake_plate() -> Texture2D:
	if _lake != null: return _lake
	var W := 480
	var H := 300
	var img := Image.create(W,H,false,Image.FORMAT_RGBA8)
	var sky_top := Color("6f7d86")
	var sky_low := Color("a4adb0")
	for y in H:
		for x in W: img.set_pixel(x,y,sky_top.lerp(sky_low,clampf(y/150.0,0,1)))
	# Use the same shoreline as the clearing. Only the middle of the plate
	# is visible between the visor and dashboard.
	var far := preload("res://backdrops.gd").make("lake",11).get_image()
	far.resize(720,112,Image.INTERPOLATE_NEAREST)
	var horizon := 137
	img.blend_rect(far,Rect2i(120,0,W,112),Vector2i(0,horizon-112))
	var r := RandomNumberGenerator.new()
	r.seed = 9
	for y in range(horizon,H):
		var depth := y - horizon
		var reflected_y := horizon - 1 - mini(105,depth*2)
		var water := Color("778c92").lerp(Color("35464c"),floorf(depth/14.0)/12.0)
		var offset := r.randi_range(-2,2)
		for x in W:
			if x % 9 == 0: offset = r.randi_range(-3,3)
			var reflected := img.get_pixel(clampi(x+offset,0,W-1),reflected_y)
			var color := water.lerp(reflected,0.52*clampf(1.0-depth/59.0,0,1))
			img.set_pixel(x,y,color)
		for stripe in 12:
			var start := r.randi_range(0,W-1)
			var length := r.randi_range(2,12)
			var ripple := water.lightened(0.19) if stripe % 3 == 0 else water.darkened(0.12)
			img.fill_rect(Rect2i(start,y,mini(length,W-start),1),ripple)
	# A broken timber jetty at the left of the driver's view.
	for row in 11:
		var y := 153 + row*3
		var x := 170 - row*8
		var width := 24 + row*3
		img.fill_rect(Rect2i(x,y,width,3),Color("322f2c"))
		img.fill_rect(Rect2i(x,y,width,2),Color("796c57") if row%3 else Color("695e50"))
		if row % 4 == 0:
			for post in [x,x+width-3]:
				img.fill_rect(Rect2i(post,y-7,3,14),Color("35312d"))
				img.fill_rect(Rect2i(post,y-7,3,1),Color("a0967f"))
	for i in 150:
		var x := r.randi_range(0,104)
		if i % 2: x = W-1-x
		var height := r.randi_range(10,38)
		var foot := 193 + r.randi_range(0,9)
		var lean := r.randi_range(-7,7)
		for k in height:
			var px := clampi(x + roundi(float(lean)*k/height),0,W-1)
			img.set_pixel(px,foot-k,Color("303a2b") if k < height-3 else Color("786243"))
	_lake = ImageTexture.create_from_image(img)
	return _lake
