extends RefCounted
# Still Here v69 (Agge's list, ideas 3, 4, 5, 23, 24, 25, 26, 27): the things
# that stay with you.
#   - A polaroid above the door for everyone who rode with you and is gone.
#   - Your last camper, in the ditch, on a later run, with its last page.
#   - The radio loses its stations one by one.
#   - Cal's message, played again now and then: a little more static each
#     time, and one day a word you never heard before.
#   - A passenger who has to go asks for one last thing.
#   - Letters from a family that fled the same way, one stop ahead of you.
#   - The dog gets old.
#   - Your birthday.
# Polaroids hang on the wall; nothing in the camper moves.

const RECORDS := "user://records.cfg"

var s
var h
var gone: Array = []          # [{name, sprite}]
var photos: Array = []        # Sprite3D nodes
var wish_queue: Dictionary = {}
var left_behind := ""         # v69 (night list C12): what they left on the seat
var wreck_seen := false
var letters := 0
var stations_told := 4
var birthday := -1
var dog_old_told := false
var voicemail_plays := 0
var voicemail_day := -1
var repairs := 0              # v0.97: how often you have patched it up
var traces := {}              # what the trip has left on the walls

const LETTERS := [
	["A note on a windshield","Under the wiper of a station wagon, folded twice: \"Mom: we waited till dark. Going north on 71 like Dad said. Ruth has the cough again. Love, Ben.\""],
	["Chalk on a bridge","On the concrete, in a child's careful chalk: BEN + RUTH WERE HERE. A sun, a camper, an arrow pointing north."],
	["A page in a phone booth","A page torn from a school notebook, wedged in the door: \"Mom, Ruth is worse. We traded the radio for medicine. A man says there are boats at the narrows. Ben.\""],
	["Paint on a mailbox","In red paint, still tacky: RUTH O.K. NOW. BEN. NORTH."],
	["A last letter","Pinned to a pine by the road with a kitchen knife: \"If you're reading this and you're Mom, we made it to the water. A woman with a boat said she'd take kids first. Ruth went. I'm waiting for the next one. Ben.\""],
]

const WISHES := {
	"nurse":"\"There's a woman in Duluth. Mara. Tell her I didn't stop working. Promise.\"",
	"mechanic":"\"Keep the timing right. Don't let anyone else touch the engine. Promise me.\"",
	"farmer":"\"If you pass a farm with the gate open, close it for me. Somebody should.\"",
	"priest":"\"Say it for me tonight. You know the words. Just once.\"",
	"teen":"\"Don't tell my mom how it went. Tell her I was brave.\"",
	"":"\"Don't forget my name. That's all. Just don't forget it.\"",
}

func setup(survival) -> void:
	s = survival
	h = survival.h
	birthday = h.rng.randi_range(9,52)

# ---------------------------------------------------------------- polaroids

func remember(p: Dictionary, reason: String) -> void:
	if p.is_empty() or int(p.get("aboard",0)) < 2: return
	gone.append({"name":str(p.get("name","")),"sprite":str(p.get("sprite",""))})
	hang(gone.size()-1)
	if s.roll(45):
		var thing: Array = [["tape","a roll of tape they never used"],["batteries","two batteries in a sock"],["food","a can they were saving"],["matches","a matchbook from a diner"]][h.rng.randi() % 4]
		s.give(thing[0],1)
		left_behind = "On the seat where %s sat: %s." % [str(p.get("name","they")),thing[1]]
	if reason in ["turned","sent away","fever"]:
		wish_queue = {"name":str(p.get("name","")),"trait":str(p.get("trait",""))}

func hang(i: int) -> void:
	if i >= 5 or h.world == null: return
	var frame_tex: Texture2D = load("res://art/death_polaroid_frame.png") if ResourceLoader.exists("res://art/death_polaroid_frame.png") else null
	var sprite_name: String = gone[i].sprite
	var path := "res://art/%s.png" % sprite_name
	var pic_tex: Texture2D = load(path) if sprite_name != "" and ResourceLoader.exists(path) else null
	# Taped to the inside of the door, around the peephole, a little crooked.
	var spots := [Vector3(1.845,1.86,0.74),Vector3(1.845,1.86,1.42),Vector3(1.845,1.6,0.74),Vector3(1.845,1.6,1.42),Vector3(1.845,1.34,0.74)]
	var at: Vector3 = spots[i]
	var holder := Node3D.new()
	holder.position = at
	holder.rotation_degrees = Vector3(0,-90,[-4.0,3.0,-2.0,5.0,-3.0][i])
	h.world.add_child(holder)
	if pic_tex != null:
		var pic := Sprite3D.new()
		pic.texture = pic_tex
		pic.region_enabled = true
		var sz: Vector2 = pic_tex.get_size()
		pic.region_rect = Rect2(sz.x*0.18,sz.y*0.02,sz.x*0.64,sz.y*0.42)
		pic.pixel_size = 0.15/maxf(1.0,sz.x*0.64)
		pic.position = Vector3(0,0.015,0.002)
		pic.modulate = Color(0.92,0.86,0.76)
		pic.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		holder.add_child(pic)
	if frame_tex != null:
		var fr := Sprite3D.new()
		fr.texture = frame_tex
		fr.pixel_size = 0.21/maxf(1.0,float(frame_tex.get_width()))
		fr.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		holder.add_child(fr)
	photos.append(holder)

func restore_photos() -> void:
	for p in photos:
		if is_instance_valid(p): p.queue_free()
	photos.clear()
	for i in gone.size(): hang(i)

# ---------------------------------------------------------------- traces
# v0.97: the camper stays the camper, but you can see how far it has come. A
# gas station map nobody can read any more, the drawing that was in Ben and
# Ruth's letter, and silver tape where you have mended it. Flat on the wall,
# always in the same place, and once they're up they stay up.

func sync_traces() -> void:
	if h == null or h.world == null or h.get("fridge_door") == null: return
	trace("map",h.day >= 3,h.fridge_door,Vector3(0.036,0.29,-0.17),Vector3(0,90,4),0.25)
	trace("drawing",letters >= 1,h.fridge_door,Vector3(0.037,0.04,0.02),Vector3(0,90,-3),0.29)
	trace("tape",repairs >= 1,h.world,Vector3(2.011,1.98,0.18),Vector3(0,-90,12),0.30)
	trace("tape2",repairs >= 3,h.world,Vector3(2.011,0.98,2.10),Vector3(0,-90,-20),0.36)

func trace(id: String, up: bool, on: Node3D, at: Vector3, turn: Vector3, width: float) -> void:
	if not up:
		if traces.has(id): traces[id].visible = false
		return
	if traces.has(id):
		traces[id].visible = true
		return
	var img := picture(id)
	var m := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(width,width*img.get_height()/img.get_width())
	m.mesh = q
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = ImageTexture.create_from_image(img)
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	mat.roughness = 1.0
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	on.add_child(m)
	m.position = at
	m.rotation_degrees = turn
	traces[id] = m

func line(img: Image, a: Vector2, b: Vector2, c: Color) -> void:
	var n := int(maxf(absf(b.x-a.x),absf(b.y-a.y)))+1
	for i in n+1:
		var p := a.lerp(b,float(i)/n).round()
		if p.x >= 0 and p.y >= 0 and p.x < img.get_width() and p.y < img.get_height(): img.set_pixelv(Vector2i(p),c)

func picture(id: String) -> Image:
	var r := RandomNumberGenerator.new()
	r.seed = hash(id)
	var img: Image
	match id:
		"map":
			img = Image.create(40,30,false,Image.FORMAT_RGBA8)
			img.fill(Color("84704c"))
			img.fill_rect(Rect2i(1,1,38,28),Color("bda977"))
			img.fill_rect(Rect2i(0,0,14,12),Color("a9b08a"))
			img.fill_rect(Rect2i(24,16,16,14),Color("a4ad8c"))
			img.fill_rect(Rect2i(26,3,9,6),Color("8fa6a8"))
			for i in 4: line(img,Vector2(r.randi_range(0,39),0),Vector2(r.randi_range(0,39),29),Color("9b7f62"))
			line(img,Vector2(0,21),Vector2(39,9),Color("a5553f"))
			for x in [13,26]: line(img,Vector2(x,0),Vector2(x,29),Color("ded3b0"))
			line(img,Vector2(0,15),Vector2(39,15),Color("ded3b0"))
			for i in 40:   # where somebody put a cup down
				var a := TAU*i/40.0
				img.set_pixelv(Vector2i(Vector2(12+6.5*cos(a),19+6.5*sin(a)).round()),Color("7d5b3c"))
			img.fill_rect(Rect2i(19,0,3,3),Color("9c3327"))
		"drawing":
			img = Image.create(40,30,false,Image.FORMAT_RGBA8)
			img.fill(Color("8c8670"))
			img.fill_rect(Rect2i(1,1,38,28),Color("e6e1cd"))
			for x in range(1,39): img.set_pixel(x,24+(1 if x%7 < 3 else 0),Color("5f8a4a"))
			img.fill_rect(Rect2i(5,13,17,9),Color("c8662f"))
			img.fill_rect(Rect2i(7,15,4,3),Color("88aebd"))
			img.fill_rect(Rect2i(13,15,3,3),Color("88aebd"))
			for x in [8,18]:
				img.fill_rect(Rect2i(x-1,21,3,3),Color("3b3a3f"))
			for k in 2:   # Ben, and Ruth, who is smaller
				var x := 27+k*6
				var top := 13+k*3
				img.fill_rect(Rect2i(x-1,top,3,3),Color("3f4a78") if k == 0 else Color("a63c55"))
				line(img,Vector2(x,top+3),Vector2(x,21),Color("3f4a78") if k == 0 else Color("a63c55"))
				line(img,Vector2(x-2,top+5),Vector2(x+2,top+5),Color("3b3a3f"))
				line(img,Vector2(x,21),Vector2(x-2,24),Color("3b3a3f"))
				line(img,Vector2(x,21),Vector2(x+2,24),Color("3b3a3f"))
			img.fill_rect(Rect2i(33,3,4,4),Color("dba62f"))
			for p in [[31,2],[38,8],[31,8],[38,1],[35,9]]: img.set_pixel(p[0],p[1],Color("dba62f"))
			for i in 2: img.fill_rect(Rect2i(i*36,0,4,2),Color("b9b08d"))
		_:
			# Two strips of duct tape, torn, not cut.
			img = Image.create(36,26,false,Image.FORMAT_RGBA8)
			img.fill(Color(0,0,0,0))
			for strip in 2:
				var y0 := 4+strip*11
				for x in range(2+strip*3,33-strip*2):
					for y in 7:
						if (x < 4+strip*3 or x > 30-strip*2) and r.randf() < 0.45: continue
						var c := Color("8d9494") if y in [0,6] else (Color("b3b8b4") if (x+y)%5 else Color("a2a8a6"))
						img.set_pixel(x,y0+y+(1 if strip == 1 and x > 18 else 0),c)
	return img

# ---------------------------------------------------------------- a last wish

func wish_card() -> bool:
	if wish_queue.is_empty(): return false
	var w := wish_queue
	wish_queue = {}
	var ask: String = WISHES.get(w.trait,WISHES[""])
	s.show_card("What %s asked" % w.name,"You keep hearing it. The last thing %s said before the door closed: %s" % [w.name,ask])
	s.add_choice({"label":"Promise, out loud","win":func():
		s.change_mood(5)
		s.story.add_page(w.name,"I said it out loud this morning, to nobody: I promise, %s. I wrote it here so it counts." % w.name)
		return "You say it to the empty seat. It helps more than it should."})
	s.add_choice({"label":"Say nothing","win":func():
		s.change_mood(-4)
		return "You don't say anything. The seat stays empty all day."})
	return true

# ---------------------------------------------------------------- mornings

func morning(lines: Array) -> void:
	if left_behind != "":
		lines.append(left_behind)
		left_behind = ""
	# v69 (night list C13): after a bad night the dog sleeps against you.
	var last: String = str(s.night_history[-1]) if not s.night_history.is_empty() else ""
	if h.has_dog and s.dog_hurt == 0 and (last in s.HOSTILE_EVENTS or last.begins_with("m_")) and s.roll(50):
		lines.append("The dog slept pressed against your legs all night.")
		s.change_mood(3)
	if h.day == birthday:
		if s.amount("food") > 0:
			lines.append("It's my birthday. I eat something sweet from the fridge and pretend.")
			s.change_mood(6)
		else:
			lines.append("It's my birthday. Nothing in the fridge to mark it with.")
		s.story.add_page("Birthday","Another year. I didn't think I'd see this one.")
	if h.day >= 40 and h.has_dog and not dog_old_told:
		dog_old_told = true
		lines.append("The dog sleeps more now. There's gray around its muzzle you never noticed.")
	# Cal's message, again. Never on the first days.
	if h.day >= 6 and h.day - voicemail_day >= 9 and h.rng.randf() < 0.35:
		voicemail_day = h.day
		voicemail_plays += 1
		lines.append(voicemail())

func voicemail() -> String:
	var parts := ["\"It's me.\"","\"Drive north on 71.\"","\"An island, Whitefish.\"","\"A fire tower.\"","\"I'll leave marks.\"","\"Bring the dog.\""]
	var keep := maxi(2,parts.size() - voicemail_plays)
	var heard := []
	for i in keep: heard.append(parts[i])
	var text := "You play Cal's message again. %s The rest is hiss now." % " ".join(heard)
	# The third time you hear the end of it.
	if voicemail_plays == 3:
		var fate: String = str(s.story.fate) if s.story != null else ""
		var tail: String = {"alive":"\"Bring- bring the blue blanket. It's cold here.\"","turned":"\"Bring- don't come close if I look wrong. Promise.\"","gone":"\"Bring- if I'm not there, don't wait.\""}.get(fate,"\"Bring-\"")
		text = "You play Cal's message again, with the phone hard against your ear. At the very end, under the hiss, words you never caught before: %s" % tail
	return text

# The old dog hears a little later.
func dog_warn_scale() -> float:
	return 0.85 if h.day >= 40 else 1.0

# ---------------------------------------------------------------- the radio

func stations() -> int:
	if s.mutation == "no_radio": return 0
	return clampi(4 - int((h.day - 1)/12),0,4)

# Returns a line when a station has gone since you last listened, "dead"
# when nothing is left, or "".
func radio_note() -> String:
	var now := stations()
	if now >= stations_told: return ""
	stations_told = now
	if now == 0: return "dead"
	return ["Static where the farm report was.","The station with the hymns is gone.","The man who read the road closures has stopped."][clampi(3-now,0,2)]

# ---------------------------------------------------------------- the road

# After a drive. True when it left a note for the stop.
func on_drive() -> bool:
	if s.jobs.pending_note != "": return false
	if not wreck_seen and h.day >= 3 and h.day <= 14 and h.rng.randf() < 0.2:
		var last := last_run()
		if not last.is_empty():
			wreck_seen = true
			s.jobs.pending_note = "In the ditch past the turn: a camper like yours. Same color, same dent in the step. The door is open. On the floor, a page from a journal, in your handwriting: \"%s\"" % str(last.page)
			s.story.add_page("The other camper","I found a camper like this one in the ditch. The page in it was mine. I don't know how.")
			return true
	if letters < LETTERS.size() and h.day >= 4 and h.rng.randf() < 0.16:
		var l: Array = LETTERS[letters]
		letters += 1
		s.jobs.pending_note = l[1]
		s.story.add_page(l[0],"Ben and Ruth again. Still ahead of me." if letters > 1 else "Two kids, Ben and Ruth, going north. Same road as me.")
		return true
	return false

static func save_last_run(day: int, reason: String, page: String) -> void:
	var cfg := ConfigFile.new()
	preload("res://save_game.gd").safe_load(cfg,RECORDS)
	cfg.set_value("last_run","day",day)
	cfg.set_value("last_run","reason",reason)
	cfg.set_value("last_run","page",page)
	preload("res://save_game.gd").safe_save(cfg,RECORDS)

static func last_run() -> Dictionary:
	var cfg := ConfigFile.new()
	if preload("res://save_game.gd").safe_load(cfg,RECORDS) != OK or not cfg.has_section("last_run"): return {}
	var page: String = str(cfg.get_value("last_run","page",""))
	if page == "": return {}
	return {"day":int(cfg.get_value("last_run","day",0)),"reason":str(cfg.get_value("last_run","reason","")),"page":page}

# ---------------------------------------------------------------- saving

func to_save() -> Dictionary:
	return {"gone":gone,"letters":letters,"stations":stations_told,"birthday":birthday,"dog_old":dog_old_told,"vm":voicemail_plays,"vm_day":voicemail_day,"wreck":wreck_seen,"repairs":repairs}

func from_save(d: Dictionary) -> void:
	gone = d.get("gone",[])
	letters = int(d.get("letters",0))
	stations_told = int(d.get("stations",4))
	birthday = int(d.get("birthday",birthday))
	dog_old_told = bool(d.get("dog_old",false))
	voicemail_plays = int(d.get("vm",0))
	voicemail_day = int(d.get("vm_day",-1))
	wreck_seen = bool(d.get("wreck",false))
	repairs = int(d.get("repairs",0))
	restore_photos()
