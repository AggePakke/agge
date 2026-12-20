extends Node
# v72 (Agge 2026-12-18): the passenger should be a much bigger part of the
# game. There should always be something going on around them: a story that
# moves, real use, a bonus and a downside you can feel.
#
# During a calm day in the camper the passenger now and then does something
# you can see in the message line and on the HUD. Some moments are their trait
# helping (a dressed cut, a liter found, a rabbit cleaned), some are their
# weakness costing you (a tin eaten at the fridge, a spilled cup), and some are
# simply them: their story, their fear, what they remember. How often each kind
# comes depends on trust. A passenger who has ridden with you long enough and
# trusts you fully becomes bonded once: a gift, and they won't walk out.
# After each drive their own thread can surface at the new stop.
#
# Never a number in the text. The HUD shows what changed.
const GAP_MIN := 55.0
const GAP_MAX := 95.0
const PER_DAY := 3

var h
var s
var clock := 0.0
var next_at := 40.0
var enabled := true
var checked := false

func setup(host) -> void:
	h = host
	host.add_child(self)

static func wanted(host) -> bool:
	if OS.get_environment("STILL_HERE_COMPANY") == "1": return true
	return host.get_tree().current_scene == host

func calm() -> bool:
	if h.intro_active or h.animation_busy or h.turning or h.event_active or h.night: return false
	if h.stage != null and h.stage.cinematic: return false
	if s.card.visible or s.night_phase != "" or s.morning_active: return false
	if h.outdoor != null and h.outdoor.active: return false
	if h.detail_mode != "" or h.v4.driving: return false
	return h.choices.get_child_count() == 0

func present() -> bool:
	return not s.passenger.is_empty() and not s.away()

func _process(delta: float) -> void:
	if not checked:
		checked = true
		enabled = wanted(h)
	if not enabled or h.survival == null: return
	s = h.survival
	if not present() or not calm(): return
	clock += delta
	if clock < next_at: return
	clock = 0.0
	next_at = randf_range(GAP_MIN,GAP_MAX)
	var p: Dictionary = s.passenger
	if int(p.get("moment_day",-1)) != h.day:
		p.moment_day = h.day
		p.moments = 0
	if int(p.moments) >= PER_DAY: return
	p.moments = int(p.moments) + 1
	var line := moment()
	if line == "": return
	h.message.text = line
	s.set_seat()

# ---------- what happens ----------

func moment() -> String:
	var p: Dictionary = s.passenger
	var trust: int = int(p.trust)
	if not p.get("bonded",false) and trust >= 75 and int(p.get("aboard",0)) >= 4:
		return bond()
	var r := randf()
	# A trusting passenger helps more; a doubting one costs more.
	var help_odds := 0.18 + clampf((trust-40)/150.0,0.0,0.3)
	var cost_odds := 0.18 + clampf((50-trust)/120.0,0.0,0.3)
	if trust < 25 and r < 0.35: return strain()
	if r < help_odds: return gift()
	if r < help_odds + cost_odds: return flaw()
	return mood_line()

func name_of() -> String:
	return str(s.passenger.name)

# The trait at work. Small, plausible, and never every day.
func gift() -> String:
	var p: Dictionary = s.passenger
	var n := name_of()
	if int(p.get("gift_day",-9)) >= h.day - 1: return mood_line()
	if p.get("liar",false):
		p.gift_day = h.day
		return liar_line()
	var t: String = str(p.get("trait",""))
	var line := ""
	match t:
		"nurse":
			if h.health >= 95: return mood_line()
			h.health = mini(100,h.health+4)
			line = "%s takes your hand, turns it over and cleans a cut you hadn't noticed." % n
		"trapper":
			if s.give("raw_meat",1) <= 0: return mood_line()
			line = "%s comes back from the tree line with a rabbit and doesn't make a thing of it." % n
		"mechanic":
			s.give("scrap",1)
			line = "%s pries a bracket off the wreck of something outside. \"Never know.\"" % n
		"guard":
			s.change_mood(3)
			line = "%s walks a slow circle round the camper and comes back with nothing to report. It helps." % n
		"scout":
			if s.give("water",1) <= 0: return mood_line()
			line = "%s finds a seep under the roots and fills a bottle, slow drop by slow drop." % n
		"optimist":
			s.change_mood(5)
			line = "%s finds a song on the inside of your head and won't let it go. You're humming it too." % n
		"farmer":
			if s.give("wood",1) <= 0: return mood_line()
			line = "%s splits a dead branch over one knee and stacks it by the stove." % n
		"pharmacist":
			if int(p.get("pill_gift",0)) >= 2 or s.give("medicine",1) <= 0: return mood_line()
			p.pill_gift = int(p.get("pill_gift",0)) + 1
			line = "%s sorts the bottom of her bag and finds one more strip that's still good." % n
		"butcher":
			if s.raw_meat > 0:
				s.give("raw_meat",-1)
				s.give("food",2)
				line = "%s salts and smokes the meat over a tin lid. It will keep now." % n
			else:
				s.change_mood(2)
				line = "%s sharpens your knife without asking. It has never been this sharp." % n
		"scholar":
			s.change_mood(3)
			line = "%s reads the clouds out loud like a newspaper. Weather from the west." % n
		"carpenter":
			s.give("scrap",1)
			line = "%s planes the sticking cupboard door with a pocketknife. It closes quietly now." % n
		"painter":
			s.change_mood(4)
			line = "%s paints the view on the back of a cereal box and props it up by the sink." % n
		_:
			s.change_mood(2)
			line = "%s makes coffee out of almost nothing. It's terrible. You drink all of it." % n
	p.gift_day = h.day
	if h.sound != null: h.sound.sfx("pour" if t in ["scout"] else "tear",-14.0)
	return line

# The weakness at work.
func flaw() -> String:
	var p: Dictionary = s.passenger
	var n := name_of()
	if int(p.get("flaw_day",-9)) >= h.day - 1: return mood_line()
	var w: String = str(p.get("weak",""))
	var line := ""
	match w:
		"hungry":
			if s.give("food",-1) >= 0: return mood_line()
			line = "You catch %s at the fridge, eating out of a tin with two fingers, and doesn't stop." % n
		"frail":
			if s.give("water",-1) >= 0: return mood_line()
			line = "%s drinks straight from the jug, hands shaking, a long time." % n
		"clumsy":
			if s.give("water",-1) >= 0: return mood_line()
			line = "%s knocks the cup off the table. Water runs into the floor seams." % n
		"impatient":
			s.trust_change(-3)
			line = "%s drums on the window. \"Are we just going to sit here all day?\"" % n
		"temper":
			s.change_mood(-4)
			line = "%s slams the cupboard so hard the plates jump. Nobody says anything for a while." % n
		"worrier":
			s.change_mood(-3)
			line = "%s asks you again if the door is locked. Then again." % n
		"grief":
			if s.talk_topics_day == h.day: return mood_line()
			s.change_mood(-3)
			line = "%s holds an old photo up to the light and puts it back without a word." % n
		"cough":
			s.change_mood(-2)
			line = "%s coughs into a sleeve, long and wet. The dog lifts its head and watches." % n
		"loud":
			s.noise += 1
			line = "%s laughs at something, loud, and the sound goes a long way out there." % n
		"snorer":
			s.change_mood(-2)
			line = "%s dozes off sitting up, and the snoring rattles the window." % n
		"knees":
			s.change_mood(-1)
			line = "%s tries to stand, gives up, and rubs both knees. \"Give me a minute.\"" % n
		"wanderer":
			s.trust_change(-1)
			line = "The seat is empty. Then %s is back, wet to the shins. \"Just walking.\"" % n
		_:
			s.change_mood(-2)
			line = "%s won't stop pacing. Three steps, turn, three steps." % n
	p.flaw_day = h.day
	return line

# Someone who no longer trusts you starts looking after themselves.
func strain() -> String:
	var n := name_of()
	var r := randi() % 3
	if r == 0 and s.give("food",-1) < 0:
		return "A tin is missing from the fridge. %s's bag is buttoned shut." % n
	if r == 1:
		s.change_mood(-3)
		return "%s sits by the door with the bag on their knees, watching you, not the road." % n
	s.trust_change(-2)
	return "%s answers you in single words, if at all." % n

func liar_line() -> String:
	var n := name_of()
	return ["%s says they'll see to the stove, and then doesn't." % n,
		"%s takes the radio apart and puts it back together exactly as broken as it was." % n,
		"\"I'll do it later,\" %s says about the water. Later never comes." % n][randi() % 3]

# No effect: just them, now, here.
func mood_line() -> String:
	var p: Dictionary = s.passenger
	var n := name_of()
	var id := str(p.get("id",""))
	var pool: Array = []
	if h.food <= 2: pool.append("%s opens the fridge, looks, and closes it again gently." % n)
	if h.water <= 4: pool.append("%s tips the jug to see how much is left, and doesn't say anything." % n)
	if h.health < 50: pool.append("%s watches you move and pretends not to." % n)
	if s.seasons.winter: pool.append("%s sits on both hands to keep them warm." % n)
	if s.mood < 30: pool.append("%s puts a hand on your shoulder on the way past. That's all." % n)
	if PERSONAL.has(id):
		var mine: Array = PERSONAL[id]
		var step := clampi(int(p.get("story_step",0)),0,mine.size()-1)
		# Deeper lines only once they've told you more.
		pool.append(mine[randi() % (step+1)])
	pool.append(s.h.pines.passenger(s))
	return pool[randi() % pool.size()]

const PERSONAL := {
	"asha":["Asha counts the bandages, then counts them again.","Asha tucks her hospital badge under her shirt when she thinks you're looking.","Asha writes a name on the fogged glass and wipes it away before it can run."],
	"bent":["Walt bends a wire into a snare loop, tests it, bends it back.","Walt talks to the lake through the window, like he's asking it for something.","Walt looks north for a long time. \"Rainy Lake's up there somewhere.\""],
	"sofie":["Tess listens to the camper creak and names each sound: hinge, strut, loose panel.","Tess adds a line to her list of cars that still run, then crosses one out.","Tess sits in the driver's seat with her hands on the wheel, not driving anywhere."],
	"karsten":["Marcus checks the door latch, the window latch, the door latch.","Marcus sleeps sitting up with his back to the wall.","Marcus stares at his own hands. \"I opened the door for them. Every single one.\""],
	"jun":["Jun ties and unties a bowline with eyes closed.","Jun tells you about the twelve kids again. You let him.","Jun hums the campfire song from the scout camp under his breath."],
	"mira":["Mira draws a smiley face in the dust on the dashboard.","Mira holds a dead phone to her ear and pretends to leave a message.","Mira asks if you think the others made it north. She doesn't wait for an answer."],
	"henning":["Earl reads the sky like a newspaper.","Earl hums a hymn his wife used to sing in the barn.","Earl whistles once, low, the way you'd call a dog that isn't there."],
	"inger":["Doris lines her pill bottles up by size, then by colour.","Doris reads the label of the same bottle out loud, slowly, to keep her eyes busy.","Doris asks what day it is. Then she asks what Hibbing is like now. You don't know."],
	"preben":["Frank wipes the counter in long butcher's strokes.","Frank tells you how his sausages were made. Again. You don't mind.","Frank holds his daughter's college letter like it might go off."],
	"viggo":["Ellis presses a leaf between two pages of the road atlas.","Ellis writes a few lines about the place in a little book. \"For later.\"","Ellis reads you an old entry from the museum's bird log, from memory."],
	"ejnar":["Gus runs a thumb along a joint in the wall and nods to himself.","Gus's hands shake until he picks up a tool. Then they don't.","Gus tells you how to frame a barn so it stands a hundred years."],
	"tove":["Ruth sketches your profile while you're not looking.","Ruth mixes ash and water on a plate and tries a new grey.","Ruth paints a face from memory and doesn't say whose it is."],
	"dale":["Dale listens to the engine idle in his head and frowns.","Dale counts truck stops on the map. All dark.","Dale starts to say \"my daughter lives\", and stops."],
	"kenzie":["Kenzie spins the hockey stick in her hands, flat, round, flat.","Kenzie taps the stick on the floor twice. A team thing.","Kenzie asks if rinks have generators. She already knows."],
	"tom":["Father Tom says something under his breath and crosses himself.","Father Tom listens for a bell that isn't there.","Father Tom says grace over a can of beans and means it."],
}

# ---------- bond ----------

const BOND := {
	"nurse":["Asha presses her spare penlight into your hand. \"You keep it. I'm staying.\"","medicine"],
	"trapper":["Walt gives you his good wire. \"Rainy Lake can wait. You can't.\"","raw_meat"],
	"mechanic":["Tess writes the camper into her list of cars that still run, and underlines it.","tape"],
	"guard":["Marcus hands you the key he wears round his neck. \"Whatever it opened is gone. Hold it anyway.\"","batteries"],
	"scout":["Jun gives you the compass from his scout jacket. \"I always know the way back. To you now.\"","water"],
	"optimist":["Mira makes you promise you'll both get somewhere with lights on. You promise.","food"],
	"farmer":["Earl gives you his seed packet. \"Someday someone plants these. Might as well be us.\"","wood"],
	"pharmacist":["Doris opens the ceiling stash she never told anyone about. One strip is for you.","medicine"],
	"butcher":["Frank shows you how to make one rabbit into three dinners. You'll never forget.","food"],
	"scholar":["Ellis writes your name in his little book, under a heading you can't read.","batteries"],
	"carpenter":["Gus hangs a new latch on the door with his own screws. \"Now it's home.\"","scrap"],
	"painter":["Ruth gives you the painting of the road. You're driving in it.","blankets"],
}

func bond() -> String:
	var p: Dictionary = s.passenger
	p.bonded = true
	p.loyal = true
	s.trust_change(5)
	s.change_mood(6)
	var t: String = str(p.get("trait",""))
	var b: Array = BOND.get(t,["%s says they're staying. Not for the ride. For you." % name_of(),"food"])
	s.give(b[1],1)
	if s.story != null: s.story.add_page(name_of(),"%s and I don't need to talk much anymore." % name_of())
	if h.sound != null: h.sound.sfx("tear",-12.0)
	return b[0]

# ---------- their thread on the road ----------
# After a drive, once they've told you enough, the new stop can hold
# something of theirs: a sign, a place, a thing. It moves the story along and
# it costs you nothing but a moment. Each passenger has three beats.

const THREAD := {
	"asha":["A hospital van in the ditch, back doors open. Asha goes through it with practiced hands and comes back quiet.",
		"A road sign: MINNEAPOLIS, with the distance shot out. Asha touches it as you pass.",
		"Spray paint on a barn: ER STAFF NORTH. Asha reads it three times and smiles for the first time."],
	"bent":["A rowboat upside down by the water. Walt knocks on the hull like a door.",
		"Smoke on the horizon, the thin kind from a smokehouse. Walt sits very straight.",
		"A carved sign by a turnoff: RAINY LAKE FISH CAMP. Walt doesn't ask you to stop. You see him memorise it."],
	"sofie":["A tow truck with the hook still down. Tess pats its fender like an old horse.",
		"A garage with the door rolled up and every bay empty. Tess goes quiet.",
		"Somebody's left a pickup with a note on the seat: IT RUNS. TAKE IT. Tess writes it on her list and leaves it for someone who needs it more."],
	"karsten":["A warehouse with the doors chained from outside. Marcus doesn't look at it.",
		"Someone has written THANK YOU MARCUS on a sheet of plywood by the road. It can't be him. He stares anyway.",
		"Marcus asks you to stop for a moment. He takes off his guard badge and leaves it on a fence post."],
	"jun":["A scout pennant tied to a guardrail, faded to pink. Jun salutes it.",
		"Twelve stones in a row by the road. Jun counts them twice.",
		"A trailhead board with a list of names pinned on it, crossed off one by one. All twelve of Jun's are crossed off. Safe."],
	"mira":["A rest stop like hers. Mira won't look at it.",
		"An arrow chalked on the road: NORTH, and a little smiley face. Mira laughs out loud.",
		"A phone booth with a dial tone. Mira calls her own voicemail and listens to her old self, and cries, and is fine."],
	"henning":["A red barn like his. Earl says the roof is wrong, but it's close.",
		"A dog's collar on a fence post. Earl holds it for a while and hangs it back.",
		"Rain barrels set out by someone, full. Earl nods. \"Somebody here knows.\""],
	"inger":["A pharmacy with the shutter torn off. Doris shakes her head at the mess.",
		"A bus sign: HIBBING. Doris asks you to slow down, then to keep going.",
		"A nursing home van, parked neatly, empty, a blanket folded on each seat. Doris decides that's a good sign."],
	"preben":["A butcher's sign, a pig in a chef's hat. Frank laughs until he coughs.",
		"A Chicago bus, burnt out. Frank won't get out of the camper.",
		"A train timetable nailed to a post, the first week's trains all marked RAN. Frank folds it into his wallet."],
	"viggo":["A historical marker no one has read in a year. Ellis reads it out, all of it.",
		"A museum poster for his own old exhibition. Ellis peels it off carefully.",
		"Ellis finds his name in a guestbook at a ranger cabin, from years ago. He adds today's date under it."],
	"ejnar":["A barn he built, he says. He knows by the joints.",
		"A house boarded up the way he'd do it. Gus says whoever lives there will make it.",
		"Gus carves his mark into the doorframe of the camper. Small, where only you'll see it."],
	"tove":["Grand Marais on a sign. Ruth wants to keep going.",
		"A wall covered in faces painted in house paint. One of them is hers. She didn't paint it.",
		"Ruth paints the camper on a rock by the road. For whoever comes after."],
	"dale":["A paper truck on its side. Dale reads the logo and nods.",
		"A truck stop with one light on. Dale doesn't trust it, and he's right.",
		"WINNIPEG on a sign. Dale says it right this time. Lives."],
	"kenzie":["A rink by the road, roof caved in. Kenzie gets out, stands at center ice, gets back in.",
		"A team bus like hers, empty, doors open. Kenzie leaves her stick in the luggage rack.",
		"Kenzie's jersey number chalked on a bridge. Someone else ran the right way."],
	"tom":["A church with the bell gone. Father Tom says that's for the best.",
		"Father Tom asks you to stop by a cross on the shoulder. He says the words.",
		"A bell, ringing far off, once. Father Tom doesn't say anything. He doesn't have to."],
}

func on_drive() -> String:
	if s == null: s = h.survival
	if not present(): return ""
	var p: Dictionary = s.passenger
	var id := str(p.get("id",""))
	if not THREAD.has(id) or p.get("liar",false): return on_arrive()
	var beat: int = int(p.get("thread",0))
	if beat >= 3: return on_arrive()
	# They have to have told you enough, and trust you enough to show it.
	if int(p.get("story_step",0)) < beat or int(p.trust) < 30 + beat*12: return on_arrive()
	if int(p.get("thread_day",-9)) >= h.day - 1 or not s.roll(45): return on_arrive()
	p.thread = beat + 1
	p.thread_day = h.day
	var line: String = THREAD[id][beat]
	s.trust_change(4)
	s.change_mood(3 if beat < 2 else 6)
	if s.story != null: s.story.add_page(name_of(),line)
	return line

# ---------- they react: the morning after, and the place you stop ----------

func morning(lines: Array, event: String) -> void:
	if s == null: s = h.survival
	if not present() or event == "": return
	var p: Dictionary = s.passenger
	var n := name_of()
	var trust: int = int(p.trust)
	var line := ""
	if event in s.HOSTILE_EVENTS or event.begins_with("m_"):
		if s.has_trait("guard") or s.has_weakness("temper"):
			line = ["%s sat up all night by the door with one hand on the latch." % n,"%s is already up, checking the marks on the door in daylight." % n][randi()%2]
		elif s.has_weakness("worrier") or s.has_weakness("grief"):
			line = "%s's hands are still shaking at breakfast. They won't say why." % n
			s.change_mood(-2)
		elif trust >= 60:
			line = "%s finds your eyes over the cold coffee. \"We made it. Again.\"" % n
			s.change_mood(2)
		else:
			line = "%s looks at the door, then at you, like they're doing a sum." % n
			s.trust_change(-2)
	elif event in s.CALM_EVENTS and randf() < 0.4:
		line = ["%s slept the whole night through for once, and says so twice." % n,
			"%s is up first and has the kettle going." % n,
			"%s says they dreamt of a kitchen with all the lights on." % n][randi()%3]
		s.change_mood(1)
	if line != "": lines.append(line)

const PLACE := {
	"lake":["%s goes down to the water and just looks at it for a while.","%s skips a flat stone. It goes a long way. Nobody claps.","%s washes their face in the lake and comes back looking younger."],
	"mountains":["%s cups their hands at the creek and drinks like it's the first time.","%s says the mountains make them feel small, and that it helps.","%s listens to the creek. \"Sounds like traffic. Remember traffic?\""],
	"house":["%s looks at the house a long time. \"Somebody grew up in there.\"","%s won't go near the house until you do.","%s counts the windows on the house. Twice."],
	"woods":["%s doesn't like the woods here. Too close. Too quiet.","%s finds a deer trail and follows it with their eyes into the dark.","%s stands at the tree line and listens, then comes back and doesn't say."],
}

func on_arrive() -> String:
	if s == null: s = h.survival
	if not present() or randf() > 0.4: return ""
	var kind: String = str(s.place.kind) if s.place != null else ""
	if not PLACE.has(kind): return ""
	var pool: Array = PLACE[kind]
	if s.seasons.winter: pool = ["%s stamps the snow off their boots and stares at the white.","%s breathes out and watches it hang there."]
	return pool[randi() % pool.size()] % name_of()


# ---------- v73: their place at the table ----------
# What lies on the table at the passenger's end says where trust stands,
# without a number: a bedroll rolled tight and tied means they are ready to
# go; something of their own set out means they mean to stay. The first time
# either shows, one line in the message bar points it out.
const KEEPSAKE := {"nurse":"cracked_glasses","pharmacist":"cracked_glasses","scholar":"cracked_glasses",
	"optimist":"audio_cassette","painter":"audio_cassette","mechanic":"driving_goggles",
	"trapper":"driving_goggles","scout":"driving_goggles"}
const KEEPSAKE_WORD := {"cracked_glasses":"reading glasses","audio_cassette":"a cassette with no case",
	"driving_goggles":"old goggles","death_polaroid_frame":"an old photo"}
var things: Node3D
var bedroll: Sprite3D
var keepsake: Sprite3D
var shown_state := ""

func thing(key: String, at: Vector3, width: float) -> Sprite3D:
	var sp := Sprite3D.new()
	var path := "res://art/%s.png" % key
	if ResourceLoader.exists(path): sp.texture = load(path)
	if sp.texture != null:
		sp.pixel_size = width/sp.texture.get_width()
		sp.position = at + Vector3.UP*sp.texture.get_height()*sp.pixel_size*0.5
	sp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	sp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	sp.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	sp.shaded = true
	sp.double_sided = true
	sp.set_meta("label",key)
	things.add_child(sp)
	return sp

func state_now() -> String:
	if s == null or s.passenger.is_empty() or s.away(): return ""
	var p: Dictionary = s.passenger
	var trust: int = int(p.trust)
	if trust < 30 and not p.get("loyal",false): return "packed"
	if trust >= 60 or p.get("bonded",false): return "settled"
	return ""

func sync_things() -> void:
	if h == null or h.world == null: return
	if s == null: s = h.survival
	if things == null:
		things = Node3D.new()
		things.name = "PassengerThings"
		h.world.add_child(things)
		# The far end of the table, on the aisle side, past the bottles.
		bedroll = thing("gear_sleeping_bag_rolled",Vector3(-0.40,1.0525,-0.16),0.34)
		keepsake = thing("death_polaroid_frame",Vector3(-0.40,1.0525,-0.22),0.13)
	var st := state_now()
	bedroll.visible = st == "packed"
	keepsake.visible = st == "settled"
	if st == "settled":
		var key: String = KEEPSAKE.get(str(s.passenger.get("trait","")),"death_polaroid_frame")
		if str(keepsake.get_meta("label","")) != key:
			var t: Texture2D = load("res://art/%s.png" % key)
			keepsake.texture = t
			var w := 0.19 if key == "death_polaroid_frame" else 0.27
			keepsake.pixel_size = w/t.get_width()
			keepsake.position.y = 1.0525 + t.get_height()*keepsake.pixel_size*0.5
			keepsake.set_meta("label",key)
	var who := "" if s.passenger.is_empty() else str(s.passenger.get("id",""))
	var tag := who + ":" + st
	if st != "" and tag != shown_state and shown_state.begins_with(who + ":") and h.message != null and not h.night:
		var n := name_of()
		if st == "packed":
			h.message.text = "%s's bedroll is rolled tight and tied, on the table by the door." % n
		else:
			h.message.text = "%s has set %s out on the table. Like they mean to stay." % [n,KEEPSAKE_WORD.get(str(keepsake.get_meta("label","")),"something")]
	shown_state = tag

# ---------- v73: before you sleep, they react to the day ----------
func evening_line() -> String:
	if s == null or s.passenger.is_empty() or s.away(): return ""
	var p: Dictionary = s.passenger
	var n := name_of()
	var trust: int = int(p.trust)
	var portions := 2 if s.has_weakness("hungry") else 1
	if h.food < portions:
		return "%s opens the fridge, looks for a long time and closes it again without a word." % n
	if h.water < 1:
		return "%s shakes the jug next to their ear and sets it down very gently." % n
	if s.noise >= 2:
		return "%s stands at the curtain a long while. \"We were loud today.\"" % n
	if h.health < 40:
		return "%s watches you lie down. \"You should let me look at that tomorrow.\"" % n
	if trust < 30:
		return "%s sleeps sitting up, boots on, the bedroll under one arm." % n
	if trust >= 75:
		return "%s says good night, and then, after a while, says it again." % n
	return "%s is already half asleep." % n
