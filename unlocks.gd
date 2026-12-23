extends RefCounted
# Still Here v0.98: what one road leaves for the next. Nothing here makes it
# easier to stay alive: new faces, a thing to bring along (and one tin less),
# another colour on the curtains, two more stations and two more stories.
# Opened by living, by dying and by odd little things (runs.gd ACH).

const RECORDS := "user://records.cfg"
const RUNS = preload("res://runs.gd")

# [id, kind, what it is called, what opens it, how: "runs:1", "best:7", "ach:3" or an achievement]
const ALL := [
	["odd_ones","visitor","Four strangers nobody warned you about","Drive one road to its end.","runs:1"],
	["green","curtain","Green curtains","Drive one road to its end.","runs:1"],
	["notebook","bring","A notebook","Wake up on the fourth day.","best:4"],
	["late_host","radio","A station that only plays at night","Wake up on the seventh day.","best:7"],
	["tin","story","A story: the biscuit tin","Wake up on the seventh day.","best:7"],
	["blue","curtain","Blue curtains","Three achievements.","ach:3"],
	["socks","bring","Wool socks","Wake up on the twelfth day.","best:12"],
	["voice","story","A story: somebody counting lights","Drive two roads to their end.","runs:2"],
	["weather_boat","radio","A weather ship that hasn't been told","Drive three roads to their end.","runs:3"],
	["mustard","curtain","Yellow curtains","Six achievements.","ach:6"],
	["whistle","bring","A pair of binoculars","Wake up on the twentieth day.","best:20"],
	["striped","curtain","Linen curtains","Reach any way out.","away"],
]
const BRING := {"notebook":"Notebook","socks":"Wool socks","whistle":"Binoculars"}
const HUE := {"green":[0.34,0.62,0.86],"blue":[0.585,0.80,1.30],"mustard":[0.125,0.86,1.25],"striped":[0.08,0.14,1.05]}
const CURTAINS := [["red","Red"],["green","Green"],["blue","Blue"],["mustard","Yellow"],["striped","Linen"]]

static func reached(how: String) -> bool:
	var c := RUNS.cfg()
	if how.contains(":"):
		var a := how.split(":")
		var need := int(a[1])
		match a[0]:
			"runs": return int(c.get_value("runs","count",0)) >= need
			"best": return int(c.get_value("runs","best",0)) >= need
			"ach": return (c.get_value("ach","got",[]) as Array).size() >= need
	return how in (c.get_value("ach","got",[]) as Array)

static func open(id: String) -> bool:
	for u in ALL:
		if u[0] == id: return reached(u[4])
	return true

# What opened since last time somebody asked. Each is told once.
static func fresh() -> Array:
	var c := RUNS.cfg()
	var told: Array = c.get_value("unlocks","told",[])
	var out := []
	for u in ALL:
		if not u[0] in told and reached(u[4]):
			out.append(u)
			told.append(u[0])
	if not out.is_empty():
		c.set_value("unlocks","told",told)
		preload("res://save_game.gd").safe_save(c,RECORDS)
	return out

static func chosen(what: String) -> String:
	var v := str(RUNS.cfg().get_value("kit",what,"red" if what == "curtain" else ""))
	return v if v in ["","red"] or open(v) else ("red" if what == "curtain" else "")

static func choose(what: String, id: String) -> void:
	var c := RUNS.cfg()
	c.set_value("kit",what,id)
	preload("res://save_game.gd").safe_save(c,RECORDS)

static func choices(what: String) -> Array:
	var out := []
	if what == "curtain":
		for one in CURTAINS:
			if one[0] == "red" or open(one[0]): out.append(one)
	else:
		out.append(["","Nothing"])
		for u in ALL:
			if u[1] == "bring" and open(u[0]): out.append([u[0],BRING[u[0]]])
	return out

# --------------------------------------------------------- in the camper

# The cloth keeps its weave and its folds; only the dye is another. Every
# curtain in the camper is hung with the same few materials.
static var dyed := {}
static func hang(h) -> void:
	var id := chosen("curtain")
	for key in ["curtain","curtain_light","curtain_dark"]:
		if h.materials.has(key) and not h.materials[key].has_meta("own"): h.materials[key].set_meta("own",h.materials[key].albedo_texture)
	var own = h.materials.curtain.get_meta("own",null)
	if own == null: return
	for g in h.find_children("*","MeshInstance3D",true,false):
		for m in [g.material_override]+(range(g.mesh.get_surface_count()).map(func(i): return g.mesh.surface_get_material(i)) if g.mesh != null else []):
			if not m is StandardMaterial3D or m.albedo_texture == null: continue
			if m.albedo_texture == own or m.has_meta("dyed"):
				m.set_meta("dyed",true)
				m.albedo_texture = own if id == "red" else dye(own,id)

static func dye(own: Texture2D, id: String) -> Texture2D:
	if dyed.has(id): return dyed[id]
	var im := own.get_image()
	if im.is_compressed(): im.decompress()
	im.clear_mipmaps()
	im.convert(Image.FORMAT_RGBA8)
	var to: Array = HUE[id]
	for y in im.get_height():
		for x in im.get_width():
			var c := im.get_pixel(x,y)
			im.set_pixel(x,y,Color.from_hsv(to[0]+(c.h if c.h < 0.5 else c.h-1.0)*0.3,clampf(c.s*to[1],0,1),clampf(c.v*to[2],0,1)))
	im.generate_mipmaps()
	dyed[id] = ImageTexture.create_from_image(im)
	return dyed[id]

# What you took with you instead of a tin.
static func pack(s) -> String:
	var id := chosen("bring")
	if id == "" or not BRING.has(id): return ""
	var item: String = BRING[id]
	if s.gear.has(item): return ""
	var a: Node3D = s.gear.area_for(item)
	if a == null: return ""
	a.visible = true
	if s.gear.uses.has(item): s.gear.uses[item] = maxi(int(s.gear.uses[item]),2)
	if s.h.food > 0: s.h.food -= 1
	return "I had one hand free. I took the %s, not another tin." % item.to_lower()

# ------------------------------------------------------- the two stations

const HOST := [
	"\"It's ten past three and you're listening to nobody. This one's for the woman in the blue tent.\" A song starts. It's nearly right.",
	"\"No callers tonight. I'll read out the phone book. Aasen, Albert. Aasen, Dorothy.\" He gets as far as Aasen, Dorothy.",
	"\"If you're driving, crack a window. If you're not driving, don't.\"",
	"\"I've been asked to stop saying how many we are. So I'll say it's fewer.\"",
	"\"Tonight's quiz has one question, and it's: what was that?\" He leaves the microphone on while you both listen.",
	"\"I had a dog called Friday. That's all. I wanted to say his name to somebody.\"",
]
const SHIP := [
	"\"Weather ship Mercy, day two hundred and nine. Wind north-west, six. Relief is late.\"",
	"\"Weather ship Mercy. Wind north, four. We ask again: is anybody writing this down?\"",
	"\"Weather ship Mercy. No wind. The cook has started to set a place for the wind.\"",
	"\"Weather ship Mercy. A light in the south for eleven minutes. Logged as a star.\"",
	"\"Weather ship Mercy. Wind west, seven. We've voted, and we're staying at our post.\"",
	"\"Weather ship Mercy. Good visibility. There's nothing to see.\"",
]
static func station(day: int, night: bool) -> String:
	var pool := []
	if open("late_host"): pool.append(HOST)
	if open("weather_boat"): pool.append(SHIP)
	if pool.is_empty(): return ""
	var one: Array = pool[(day/2)%pool.size()]
	return one[(day*5+(2 if night else 0))%one.size()]
