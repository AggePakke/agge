extends RefCounted
# Still Here v57: people are the hardest choices (Agge). You never knowingly
# take a bitten person, but you can see a wound through the peephole and not
# know what made it. Some visitors lie about who they are. And some nights
# ask you to choose between people: a mother and her sick boy, a passenger
# who has been hiding tins, a passenger with a fever and your last pills.

var s
var h
var ev
var gone_boy := false   # you turned the mother and boy away

const TITLES := {"p_mother":"A mother and a boy","p_hoard":"Tins in a bag","p_fever":"A fever","p_arc":"Something they want to ask","p_own":"Their night"}

# v69b (Agge): one night that belongs to each passenger, from their own
# story. Two ways to meet it; trust follows how you do.
# id: [title, what happens, [kind label, outcome], [hard label, outcome]]
const Who := preload("res://characters.gd")
static var OWN := {
	"asha":["The knocking","Asha is awake, staring at the door. \"At the hospital, the last night, they knocked like that. We didn't open.\" Nothing is knocking now.",
		["Sit with her until it passes","You sit by her. She talks about the ER until the words run out, and then she sleeps."],
		["Tell her it's over and go to sleep","\"It's over,\" you say. She doesn't answer. In the morning she's quieter."]],
	"bent":["The snare line","Walt can't sleep. \"My wife laughed at my snares. Forty years.\" He's turning an old wire loop in his hands.",
		["Ask him to teach you the knot","He shows you the knot three times, slow. He's smiling by the end."],
		["Tell him to put it away and sleep","He puts it away. The wire clicks in his pocket half the night."]],
	"casey":["The bridge","Casey is timing something in the dark, lips moving. \"Two days on foot. If I'd slept less it's a day and a half. If I'd checked the oil it's an hour.\"",
		["Ask who was waiting","Six names. Casey says each one slowly, then puts the watch away and sleeps."],
		["Say it wouldn't have mattered","\"You don't know that.\" The watch keeps ticking until morning."]],
	"karsten":["The warehouse","Marcus sits by the door with a flashlight off in his hand. \"Thunder Bay. They paid me to guard boxes. I let people in, at the end. I shouldn't have. Or I should've let more.\"",
		["Tell him he did right","He nods slowly. \"Maybe.\" He sleeps sitting up, by the door, like always."],
		["Tell him it doesn't matter now","\"No. I guess not.\" He doesn't sleep at all."]],
	"jun":["Quiet","Jun is breathing too fast. A cough, held down, then another. \"Scouts. We taught the kids to be quiet. I can't stop coughing.\"",
		["Give them some water and wait it out","It passes. Jun whispers thanks and lies back down, careful and small."],
		["Tell them to keep it down","They press the sleeve over their mouth and don't sleep. Neither do you."]],
	"mira":["The rest stop","Mira laughs in her sleep, then wakes crying. \"There were thirty of us at the rest stop. They went north without me. I was asleep.\"",
		["Promise you won't leave her","She holds you to it, half joking. Her jokes are better in the morning."],
		["Say nothing","She stops talking. In the morning she's loud again, louder than before."]],
	"henning":["The farm","Earl is at the window. \"Snow on the fields by now, at home. The cows'll be gone. Somebody let them out, I hope.\"",
		["Let him talk about the farm","He tells you about every one of them by name. He sleeps well after."],
		["Close the curtain","He lets you close it, and sits looking at the cloth."]],
	"inger":["Forty years","Doris has her pills laid out in rows on the blanket. \"Forty years. I knew every one. Now I keep counting them in case they changed.\"",
		["Help her count","You count together. Same as yesterday. She seems to need that."],
		["Tell her to put them away","She sweeps them into the bag in one move and doesn't look at you."]],
	"preben":["The counter","Frank has the knife out and a whetstone, and he's sharpening nothing. \"Everybody knew my sausages. Now there's nobody to sell them to.\"",
		["Tell him you'd buy them","He laughs, the first time. \"First one's free.\""],
		["Tell him to put the knife down","He puts it down. The grief stays where it was."]],
	"viggo":["The museum","Ellis is whispering names in Latin to the dark. \"Birds. All the birds in the hall. Does anyone feed museums?\"",
		["Ask about the birds","He tells you about a loon in the north gallery until you both fall asleep."],
		["Ask him to be quiet","He stops at once. The silence is worse."]],
	"ejnar":["The hammer","Gus is turning his hammer over and over. \"Fifty-one years. I built half the porches in Ely. I keep thinking: who's sitting on them now?\"",
		["Tell him somebody, somewhere","\"Somebody. Yes.\" He snores like a sawmill five minutes later."],
		["Tell him nobody","He sets the hammer down very gently, like it might break."]],
	"tove":["The studio","Ruth is drawing on the inside of the curtain with charcoal. A bakery. A window above it. \"I could smell the bread from my studio.\"",
		["Let her finish it","By morning there's a whole street on the curtain. It makes the camper feel bigger."],
		["Ask her to wipe it off","She wipes it off. Grey smudges stay on the cloth for days."]],
	"dale":["The truck","Dale is looking at the road behind. \"I left the truck on the highway with the engine running. Paper for Thunder Bay. It's probably still there.\"",
		["Ask him where he was going after","\"Home. Fort William. Mom's.\" He doesn't say more, but he sleeps."],
		["Tell him to stop looking back","He turns away from the window. His jaw stays tight."]],
	"kenzie":["The bus","Kenzie wakes up yelling a name. Then another. A whole team of names.",
		["Say the names back with her","You say them with her, one by one, until she's calm. She doesn't say thank you; she doesn't need to."],
		["Tell her it was a dream","\"It wasn't,\" she says, and turns to the wall."]],
	"tom":["The bell","Father Tom is kneeling on the floor. \"At the end, they came to the church because it had a bell. I rang it to call them. I don't know what else it called.\"",
		["Kneel with him","You don't pray, but you kneel. He seems lighter in the morning."],
		["Tell him God isn't listening","\"Maybe not.\" He keeps praying anyway, quieter, so you won't hear."]],
}

func setup(survival) -> void:
	s = survival
	h = survival.h
	ev = survival.ev
	OWN.merge(Who.OWN)
	s.GIFTS.merge(Who.GIFTS)

func handles(event: String) -> bool:
	return event.begins_with("p_")

# ---------- visitors: wounds and lies ----------

const WOUND_SPOTS := ["arm","shoulder","neck","head","face"]

# Called when a visitor is made. A bite is often visible, but so are cuts,
# burns and scrapes: the wound tells you something, never everything.
func dress(v: Dictionary) -> void:
	v.wound = ""
	if v.bitten:
		if s.roll(70): v.wound = ["arm","arm","shoulder","neck","neck"][h.rng.randi() % 5]
	elif s.roll(25):
		v.wound = WOUND_SPOTS[h.rng.randi() % WOUND_SPOTS.size()]
	v.wound_style = "bandage" if h.rng.randf() < 0.6 else "blood"
	v.wound_checked = false
	v.confessed = false
	# A few claim to be what they aren't, to get a seat.
	v.liar = not v.bitten and s.roll(15)
	v.liar_known = false

const WOUND_SEEN := {
	"arm":["A strip of shirt is tied around one upper arm, dark in the middle.","There's blood on one sleeve, dried brown at the edges."],
	"shoulder":["Something is packed under the jacket at the shoulder. It's soaked through.","The jacket is torn at the shoulder, and the shirt under it is dark."],
	"face":["Three scratches run down one cheek, fresh and swollen.","There's a raw scrape across one cheek, and blood dried into the collar."],
	"neck":["A scarf is wound high around the neck, and there's a stain on it.","A dressing is taped under one ear."],
	"head":["A cut runs along the hairline, black with dried blood.","There's a bandage around the head, clean on one side."]}
const WOUND_STORY_TRUE := {
	"arm":"\"Barbed wire. I went over a fence too fast.\"","shoulder":"\"Broke a window to get into a store. Stupid.\"",
	"face":"\"I fell in a ditch in the dark. Branches.\"","neck":"\"A branch. I walked into it.\"","head":"\"Hit my head getting out of a car.\""}
const WOUND_STORY_LIE := ["\"It's nothing. A dog. A normal dog.\"","\"Glass. It's glass.\" They don't meet your eye.","\"I don't remember. Does it matter?\""]

func wound_line(v: Dictionary) -> String:
	if str(v.get("wound","")) == "": return ""
	var l: Array = WOUND_SEEN[v.wound]
	return l[1 if v.wound_style == "blood" else 0]

func wound_story(v: Dictionary) -> String:
	if v.bitten:
		if s.roll(45): return WOUND_STORY_TRUE[v.wound]  # a practiced lie sounds true
		return WOUND_STORY_LIE[h.rng.randi() % WOUND_STORY_LIE.size()]
	if s.roll(20): return WOUND_STORY_LIE[h.rng.randi() % WOUND_STORY_LIE.size()]  # some are just ashamed
	return WOUND_STORY_TRUE[v.wound]

# Ask them to show it through the gap. Costs a bandage: they need one either
# way. You learn more, but never for certain.
func check_wound() -> void:
	var v: Dictionary = s.visitor
	if v.is_empty(): return
	# v69 (Agge): Asha checks it with her own ER kit; no bandage of yours.
	if not (s.has_trait("nurse") and not s.away()): s.give("bandages",-1)
	v.wound_checked = true
	var see: int = 70 + (15 if s.has_trait("nurse") else 0) - (25 if h.night and not h.flashlight.visible else 0)
	var note := ""
	if v.bitten:
		if s.roll(see):
			v.clue = true
			v.confessed = true
			note = "You pass a bandage through the gap and watch them unwrap it. The edges are a curve of small, deep marks. Teeth. They see you see it."
		else:
			v.clue = true
			note = "They turn away to change the dressing. You see red, swollen skin and nothing else. It could be anything."
	else:
		if s.roll(see + 10): note = "They unwrap it for you: a long, straight cut, clean edges. Not teeth. They wrap it again with your bandage, grateful."
		else: note = "In this light it's just dark skin and a darker line. You can't tell."
	s.door_buttons()
	h.message.text = note

# The wound is painted onto the visitor's own picture, so you can see it
# before anyone says a word. Painted only where the sprite has pixels.
var cache := {}

func wound_texture(tex: Texture2D, v: Dictionary) -> Texture2D:
	var w: String = str(v.get("wound",""))
	if tex == null or w == "": return tex
	var key := "%s|%s|%s|%s" % [str(tex.resource_path),str(tex.get_rid()),w,v.get("wound_style","")]
	if cache.has(key): return cache[key]
	var img: Image = tex.get_image()
	if img == null: return tex
	img = img.duplicate()
	if img.is_compressed(): img.decompress()
	img.convert(Image.FORMAT_RGBA8)
	var at := spot(img,w)
	if at.x >= 0: paint(img,at,str(v.get("wound_style","bandage")),w)
	var out := ImageTexture.create_from_image(img)
	cache[key] = out
	return out

# Where on the body: the peephole shows head to chest, so wounds sit there.
# A row at that height, then a point along its span.
func spot(img: Image, w: String) -> Vector2i:
	var hgt := img.get_height()
	var fy: float = {"arm":0.255,"shoulder":0.2,"neck":0.15,"head":0.045,"face":0.09}.get(w,0.25)
	var y := int(hgt*fy)
	var left := -1
	var right := -1
	for x in img.get_width():
		if img.get_pixel(x,y).a > 0.5:
			if left < 0: left = x
			right = x
	if left < 0: return Vector2i(-1,-1)
	var span := right - left
	var fx: float = {"arm":0.1,"shoulder":0.8,"neck":0.5,"head":0.6,"face":0.78}.get(w,0.5)
	return Vector2i(left + int(span*fx),y)

# Painted over the sprite's own pixels and blended with them, with ragged
# edges, so it reads as part of the figure rather than a sticker.
func paint(img: Image, at: Vector2i, style: String, w: String) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = hash(w + style) + img.get_width()
	var cloth := Color(0.72,0.67,0.56)
	var blood := Color(0.33,0.06,0.04)
	var wet := Color(0.5,0.09,0.06)
	if w == "face":
		# Scratches: three short slanted lines.
		for k in 3:
			for t in 5:
				blot(img,at.x - 2 + k*2 + t/3,at.y - 2 + t,blood if t % 2 else wet,0.7)
		return
	var bw := 9 if w in ["arm","shoulder"] else (10 if w == "neck" else 8)
	var bh := 4 if w != "shoulder" else 5
	var x0 := at.x - bw/2
	var y0 := at.y - bh/2
	if style == "bandage":
		for yy in range(y0,y0+bh):
			for xx in range(x0,x0+bw):
				if (xx == x0 or xx == x0+bw-1) and r.randf() < 0.5: continue
				var c := cloth.darkened(0.18) if (yy == y0 or yy == y0+bh-1 or (xx+yy) % 3 == 0) else cloth
				blot(img,xx,yy,c,0.8)
	# The stain: an uneven blob, soaked darkest in the middle.
	var rad := 2.2 if style == "bandage" else 3.2
	for yy in range(at.y-4,at.y+5):
		for xx in range(at.x-5,at.x+6):
			var d: float = Vector2(xx-at.x,(yy-at.y)*1.4).length() + r.randf_range(-0.8,0.8)
			if d <= rad: blot(img,xx,yy,wet if d < rad*0.5 else blood,0.9)
	for k in range(1,3 + r.randi() % 3):
		blot(img,at.x + (1 if style == "blood" else 0),y0 + bh - 1 + k,blood,0.85)

func blot(img: Image, x: int, y: int, c: Color, amount: float) -> void:
	if not inside(img,x,y): return
	var under := img.get_pixel(x,y)
	var m := under.lerp(c,amount)
	m.a = under.a
	img.set_pixel(x,y,m)

func inside(img: Image, x: int, y: int) -> bool:
	return x >= 0 and y >= 0 and x < img.get_width() and y < img.get_height() and img.get_pixel(x,y).a > 0.5

# What gives a liar away, if you look closely enough.
const LIAR_TELLS := {
	"nurse":"They say nurse, but they look at the wound on their own hand like they don't know what to do with it.",
	"trapper":"They say they trap, but the boots are new and the hands are soft.",
	"mechanic":"They say mechanic, but there isn't a spot of grease under the nails.",
	"guard":"They say they guarded a warehouse. They flinch at every sound from the trees.",
	"scout":"They say they scout, but they've walked right up the middle of the road, loud.",
	"optimist":"The smile doesn't reach the eyes. It hasn't for a while.",
	"farmer":"They say farmer, but the hands are an office worker's.",
	"pharmacist":"They say pharmacist, but they call the pills \"the white ones\".",
	"butcher":"They say butcher, but there's no knife on them, not even a small one.",
	"scholar":"They say they know plants, then call the birch by the road an oak.",
	"carpenter":"They say carpenter. All ten fingers, no calluses.",
	"scream":"She says it opens all the way. She keeps a hand in front of it while she says it.",
	"faceless":"The strap's brand new. The price tag is still on the mask.",
	"tide":"The hair's wet. The puddle under her smells of tap water.",
	"sleepless":"He says he never sleeps. There's a pillow crease down one cheek.",
	"painter":"They say painter. There's no paint on them anywhere, not even the boots."}

func liar_tell(v: Dictionary) -> String:
	if not v.get("liar",false) or not v.get("asked_who",false): return ""
	if not s.roll(60): return ""
	return LIAR_TELLS.get(str(v.get("trait","")),"Something about their story doesn't fit what you see.")

# Once aboard, a liar can't do what they promised, and sooner or later it shows.
func overnight(lines: Array) -> void:
	var p: Dictionary = s.passenger
	if p.is_empty() or s.away(): return
	if p.get("liar",false) and not p.get("liar_known",false) and int(p.get("aboard",0)) >= 2 and s.roll(40):
		p.liar_known = true
		s.change_mood(-3)
		s.trust_change(-5)
		lines.append("%s couldn't do any of the things they said. \"I needed the seat. I'm sorry.\" Mood -3." % p.name)
	p.aboard = int(p.get("aboard",0)) + 1
	if h.get("odd") != null: h.odd.overnight(lines)

# ---------- v69 (F): what they need, and what became of them ----------

# What a visitor says they need. It comes from their weakness, so a careful
# player starts to hear who will cost what. A liar borrows someone else's.
const NEED_LINES := {
	"worrier":["\"A door that locks. Just one night where I'm not listening.\"","\"Somewhere quiet. I can't sleep out here, I keep hearing things.\""],
	"hungry":["\"Food. Anything. I haven't eaten since Tuesday.\"","\"I'd kill for a hot meal. Not literally. You know what I mean.\""],
	"impatient":["\"A ride north, and quick. Are you going or not?\"","\"Can we do this fast? They're never far behind.\""],
	"temper":["\"A ride. And don't look at me like that.\"","\"Just open the door. I'm not asking twice.\""],
	"cough":["\"Just a ride. Don't mind the cough, it's an old one.\"","\"Somewhere dry. This cold got into my chest weeks ago.\""],
	"loud":["\"A ride, a meal, someone to talk to, honestly, it's been days, you have no idea-\"","\"Company! God, it's good to hear a voice. Do you have room?\""],
	"frail":["\"Water, mostly. I get so thirsty these days.\"","\"Somewhere to rest. I'm not as strong as I used to be.\""],
	"knees":["\"Somewhere to sit down. My knees are finished.\"","\"A ride. I can't walk much further on these legs.\""],
	"grief":["\"I lost my wife on the road. I just can't be alone tonight.\"","\"Nothing. Someone to sit with. That's all.\""],
	"snorer":["\"Just somewhere to sleep. Fair warning, I'm told I snore like a chainsaw.\"","\"A bed, or a floor. My wife used to kick me awake. Sorry, that's a joke. Sort of.\""],
	"wanderer":["\"A ride, for a while. I don't stay anywhere long.\"","\"Just a ride. I get restless. I walk at dawn, it clears my head.\""],
	"clumsy":["\"A ride, please. Sorry, I- I dropped my- never mind.\"","\"Anything. I lost my pack in a creek. Fell in.\""],
}

func need_line(v: Dictionary) -> String:
	var weak := str(v.get("weak",""))
	if not v.get("liar",false) and Who.has(str(v.get("id","")),"need"): return Who.line(v,"need","")
	if v.get("liar",false):
		var others: Array = NEED_LINES.keys().filter(func(k): return k != weak)
		weak = str(others[h.rng.randi() % others.size()])
	var lines: Array = NEED_LINES.get(weak,["\"A ride. That's all.\""])
	return str(lines[h.rng.randi() % lines.size()])

# People you turned away stay on the same road. Now and then you pass what
# became of them. Nothing here is a reward; it's the cost, made visible.
var turned := []       # [{name, sprite, bitten, day, seen}]

func remember_refused(v: Dictionary) -> void:
	if v.is_empty() or not v.get("asked_who",false): return
	turned.append({"name":str(v.get("name","")),"bitten":bool(v.get("bitten",false)),"day":h.day,"seen":false})

# From goals.on_drive. Returns a roadside line or "".
func on_drive() -> String:
	for t in turned:
		# Someone who became your rival is still very much alive out there.
		if s.rival.state != "" and s.rival.name() == str(t.name): t.seen = true
		if t.seen or h.day < int(t.day) + 2 or not s.roll(30): continue
		t.seen = true
		var name := str(t.name)
		var line := ""
		if t.bitten:
			line = ["On the shoulder, walking the wrong way, a figure in %s's coat. It doesn't look up as you pass." % name,
				"In a ditch by the road, %s. What's left of them gets up when it hears the engine." % name][h.rng.randi() % 2]
			s.story.add_page(name,"I saw %s by the road. I was right not to open the door. It doesn't feel like it." % name)
		else:
			var r: int = h.rng.randi() % 3
			match r:
				0:
					line = "%s's pack lies torn open on the shoulder. No sign of %s." % [name,"them"]
					s.story.add_page(name,"%s's pack, torn open by the road. Maybe they got away. Maybe." % name)
					s.change_mood(-4)
				1:
					line = "A pickup going the other way, and in the back, %s. They see you. They don't wave." % name
					s.story.add_page(name,"%s found someone else. Someone who opened the door." % name)
				_:
					line = "A cross of two sticks by the road, and %s's cap on it. Someone buried them." % name
					s.story.add_page(name,"Someone buried %s by the road. I keep thinking about the door." % name)
					s.change_mood(-6)
		return line
	return ""

# ---------- nights ----------

func add_weights(w: Dictionary) -> void:
	if h.day >= 4 and not gone_boy: w["p_mother"] = 3
	var p: Dictionary = s.passenger
	if not p.is_empty() and not s.away():
		if p.trust < 60 and h.food >= 2 and int(p.get("aboard",0)) >= 2 and not p.get("hoarded",false): w["p_hoard"] = 5
		if not p.bitten and int(p.get("aboard",0)) >= 2 and not p.get("fevered",false): w["p_fever"] = 3
		if int(p.get("aboard",0)) >= 3 and not p.get("own_done",false) and OWN.has(str(p.get("id",""))): w["p_own"] = 7
		if int(p.get("aboard",0)) >= 7 and p.trust >= 55 and not p.get("arc_done",false) and s.is_lift(p) == false: w["p_arc"] = 6

func card(title: String, body: String) -> void:
	s.result_title = title
	s.show_card(title,body)

func start(event: String, warned: bool) -> void:
	# The passenger nights need someone aboard; if they've gone, it's a quiet night.
	if event != "p_mother" and (s.passenger.is_empty() or s.away() or not s.passenger.has("trait")):
		s.night_quiet()
		return
	match event:
		"p_mother": mother()
		"p_hoard": hoard()
		"p_fever": fever()
		"p_arc": arc()
		"p_own": own()
		_: s.night_quiet()

func mother() -> void:
	card(TITLES.p_mother,"A woman at the door with a boy on her hip, burning up with fever. \"Not me. Just him. Please. I can walk.\" There's no room for both.")
	s.add_choice({"label":"Give the boy your medicine","cost":{"medicine":1},"hint":"It might be enough. It might be your last.","win":func():
		s.change_mood(8)
		s.remember("the boy at the door, and the pills you gave him",6)
		return "You pass the pills through the gap. She holds your hand through it longer than she needs to. In the morning they're gone, and the road is empty both ways. Mood +8."})
	s.add_choice({"label":"Give them food and water","cost":{"food":2,"water":2},"hint":"Not what she asked for.","win":func():
		s.change_mood(3)
		return "She takes it without a word. She'd hoped for more. So had you. Mood +3."})
	s.add_choice({"label":"Tell them there's no room","sleep":true,"win":func():
		gone_boy = true
		s.change_mood(-8)
		s.remember("the mother and the boy you left outside",-6)
		return "She doesn't argue. She just looks at you, and then walks. You lie awake a long time. Mood -8."})

func hoard() -> void:
	var p: Dictionary = s.passenger
	p.hoarded = true
	var n: int = mini(h.food,s.rng_int(2,3))
	s.give("food",-n)
	card(TITLES.p_hoard,"You get up for water and %s's bag is open. Inside, under a sweater: %d tins from your fridge. They're asleep, or pretending to be." % [p.name,n])
	s.add_choice({"label":"Wake them and ask why","hint":"They might have a reason.","win":func():
		if s.roll(55):
			s.give("food",n)
			s.trust_change(-3)
			return "\"In case you left me somewhere.\" They put the tins back themselves. It's quiet for a long time. Food back in the fridge."
		s.trust_change(-12)
		s.remember("the night you went through their bag",-4)
		return "They grab the bag first. \"They're mine now. You'd do the same.\" You get some back after shouting. Food +%d. Trust falls." % s.give("food",maxi(1,n-1))})
	s.add_choice({"label":"Put them back and say nothing","hint":"They'll know you saw.","win":func():
		s.give("food",n)
		if s.roll(60):
			s.trust_change(8)
			return "In the morning %s won't meet your eye, and then, quietly: \"Thank you.\" Food back in the fridge." % p.name
		return "In the morning the tins are gone from the fridge again. Food -%d." % -s.give("food",-n)})
	s.add_choice({"label":"Throw them out","hint":"There's only room for people you trust.","win":func():
		s.give("food",n)
		var name: String = p.name
		s.rival.on_thrown_out(p)
		s.remove_passenger()
		s.change_mood(-4)
		return "You open the door and wait. %s goes without a word, and without the tins. Mood -4. You hear their steps for a long time." % name})

func fever() -> void:
	var p: Dictionary = s.passenger
	p.fevered = true
	card(TITLES.p_fever,"%s is shaking under two blankets and too hot to touch. It's not a bite; you've checked, and checked again. It's just a fever, the kind that used to need a doctor." % p.name)
	s.add_choice({"label":"Give them your medicine","cost":{"medicine":1},"hint":"It will probably work.","win":func():
		s.trust_change(15)
		s.remember("the night you gave them your medicine",5)
		return "By morning the fever breaks. %s eats a little and looks at you differently. Trust +15." % p.name})
	var cool = s.chance(55,[[h.water >= 6,10,"there's water to spare"],[s.has_weakness("frail"),-20,"they're frail"]])
	s.add_choice({"label":"Cool them with wet cloths","cost":{"water":2},"pct":cool.pct,"reasons":cool.reasons,"hint":"Water instead of pills.","win":func():
		s.trust_change(6)
		return "You sit up all night wringing out cloths. Near dawn the fever lets go. Trust +6.",
		"lose":func():
			p.sick_until = h.day + 3
			return "The fever holds. %s will live, but they'll be no help for a few days." % p.name})
	s.add_choice({"label":"Let them sleep it off","sleep":true,"win":func():
		p.sick_until = h.day + 4
		s.trust_change(-6)
		return "They sweat through it alone. In the morning they're alive and very quiet. They won't be much help for a while."})

# ---------- the end of someone's road ----------
# After long enough together, a passenger tells you the thing they've been
# carrying, and asks for something. The road only goes one way, so it's
# always a goodbye of some kind, or a promise not to.
const ARC_ASK := ["There's a turn up ahead, north. My people had a cabin up there. I think I have to go and see. Alone.",
	"I keep thinking that if I stay, I'm the reason you run out. I want to go on by myself while I still can.",
	"I found a note on the last stop with a name on it. Someone I knew. They went west. I want to follow it."]

func own() -> void:
	var p: Dictionary = s.passenger
	p.own_done = true
	var o: Array = OWN.get(str(p.get("id","")),[])
	if o.is_empty():
		s.night_quiet()
		return
	card(str(o[0]),str(o[1]))
	s.add_choice({"label":str(o[2][0]),"win":func():
		s.trust_change(10)
		s.change_mood(4)
		s.remember("the night you sat up with them",3)
		return str(o[2][1])})
	s.add_choice({"label":str(o[3][0]),"sleep":true,"win":func():
		s.trust_change(-8)
		s.remember("the night you didn't listen",-3)
		return str(o[3][1])})

func arc() -> void:
	var p: Dictionary = s.passenger
	p.arc_done = true
	var ask: String = ARC_ASK[h.rng.randi() % ARC_ASK.size()]
	card(TITLES.p_arc,"%s sits up after the lantern is out. \"Can I tell you something?\" A long breath. \"%s\"" % [p.name,ask])
	s.add_choice({"label":"Let them go, with supplies","cost":{"food":2,"water":2},"hint":"A real goodbye.","win":func():
		var name: String = p.name
		s.remove_passenger()
		s.change_mood(6)
		s.give("scrap",2)
		return "In the morning you pack a bag for %s. They leave you what's left of their tools and walk off up the side road without looking back, which is how you know it was hard. Mood +6. Scrap +2." % name})
	var stay = s.chance(50,[[p.trust >= 75,20,"they trust you"],[h.food >= 6,10,"the fridge isn't empty"],[s.mood < 35,-15,"you look like you're breaking"]])
	s.add_choice({"label":"Ask them to stay","pct":stay.pct,"reasons":stay.reasons,"hint":"You need them. Maybe they need you.","win":func():
		s.trust_change(15)
		s.change_mood(5)
		p.loyal = true
		return "A long silence. \"Okay. Okay. Not yet.\" They lie back down. You think they'll stay to the end now. Trust +15.",
		"lose":func():
			var name: String = p.name
			s.remove_passenger()
			s.change_mood(-5)
			return "\"I'm sorry.\" In the morning their seat is empty and folded neat. %s took nothing that wasn't theirs. Mood -5." % name})
	s.add_choice({"label":"Say nothing","sleep":true,"win":func():
		s.trust_change(-8)
		return "You pretend to be asleep. After a while, so do they. Something has changed. Trust -8."})
