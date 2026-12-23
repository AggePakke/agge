extends Node
# v72 (Agge 2026-12-18): the passenger should be a much bigger part of the
# game. There should always be something going on around them: a story that
# moves, real use, and somebody you can get tired of.
#
# During a calm day in the camper the passenger now and then does something
# you can see in the message line and on the HUD. Some moments are their trait
# helping (a dressed cut, a liter found, a rabbit cleaned), some are what they
# are like to live with (v0.96: that never costs you anything), and some are
# simply them: their story, their fear, what they remember. How often each kind
# comes depends on trust. A passenger who has ridden with you long enough and
# trusts you fully becomes bonded once: a gift, and they won't walk out.
# After each drive their own thread can surface at the new stop.
#
# Never a number in the text. The HUD shows what changed.
const GAP_MIN := 55.0
const GAP_MAX := 95.0
const PER_DAY := 3

const Who := preload("res://characters.gd")
var h
# v74: always the live survival, also when called from outside before _process ran.
var s:
	get: return h.survival if h != null else null
	set(_v): pass
var clock := 0.0
var next_at := 40.0
var enabled := true
var checked := false

func setup(host) -> void:
	h = host
	PERSONAL.merge(Who.PERSONAL)
	THREAD.merge(Who.THREAD)
	host.add_child(self)

static func wanted(host) -> bool:
	if OS.get_environment("STILL_HERE_COMPANY") == "1": return true
	return host.get_tree().current_scene == host

func calm() -> bool:
	if s == null: return false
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
	if present(): manners(delta)
	if not present() or not calm(): return
	clock += delta
	# v0.96: when there's something they can do for you, they say so.
	if clock > 6.0 and clock < next_at-4.0 and s.talents.asked_day != h.day and s.talents.bring_up(): return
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
	if h.get("voices") != null: h.voices.narrated(str(p.id),line)
	s.set_seat()

# ---------- v0.97: what they do with their hands ----------
var idle_at := 9.0
var checked_at := 0.0
func manners(delta: float) -> void:
	checked_at -= delta
	if checked_at <= 0.0:
		checked_at = 1.1
		s.cast.settle()
	if not calm(): return
	idle_at -= delta
	if idle_at > 0.0: return
	idle_at = randf_range(13.0,30.0)
	var pool := ["SitWindow","SitWindow"]
	if s.seasons.winter or s.warmth < 45: pool += ["SitWarm","SitWarm","SitWarm"]
	if h.energy <= 1: pool += ["SitDoze","SitDoze"]
	if s.mood >= 65 and int(s.passenger.trust) >= 60: pool.append("SitLaugh")
	if str(s.passenger.get("weak","")) == "grief" and randf() < 0.5: pool = ["SitCry"]
	s.cast.act(pool[randi() % pool.size()],randf_range(5.0,9.0))

# The moments in words have a body too.
const BODY := {"loud":"SitLaugh","snorer":"SitDoze","impatient":"SitPoint","worrier":"SitPoint","grief":"SitCry","frail":"SitDoze","knees":"SitShrug","hungry":"SitShrug","pills":"SitPoint"}

# ---------- what happens ----------

func moment() -> String:
	var p: Dictionary = s.passenger
	var trust: int = int(p.trust)
	if not p.get("bonded",false) and trust >= 75 and int(p.get("aboard",0)) >= 4:
		return bond()
	if h.get("odd") != null and randf() < 0.5:
		var seen: String = h.odd.sees()
		if seen != "": return seen
	var r := randf()
	# A trusting passenger helps more; a doubting one costs more.
	var help_odds := 0.18 + clampf((trust-40)/150.0,0.0,0.3)
	var cost_odds := 0.18 + clampf((50-trust)/120.0,0.0,0.3)
	if trust < 25 and r < 0.35: return strain()
	# v74: some days you disagree. Somebody has to give.
	if trust >= 20 and trust < 70 and h.day - int(p.get("conflict_day",-9)) >= 3 and r > 0.7:
		if conflict(): return ""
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
			line = "%s sorts the bottom of the bag and finds one more strip that's still good." % n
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
		"scream":
			s.noise = 0
			line = "%s calls once, out of the window. For the rest of the day nothing comes near the camper." % n
		"faceless":
			s.give("scrap",1)
			line = "%s comes back from the trees with something in his hand. Nothing out there looked up." % n
		"tide":
			if s.give("water",1) <= 0: return mood_line()
			line = "%s lets a hand hang over the jug. When you look, it's fuller." % n
		"sleepless":
			if s.give("batteries",1) <= 0: return mood_line()
			line = "%s sells you a battery you didn't know you had. You come out ahead, somehow." % n
		"painter":
			s.change_mood(4)
			line = "%s paints the view on the back of a cereal box and props it up by the sink." % n
		_:
			s.change_mood(2)
			line = "%s makes coffee out of almost nothing. It's terrible. You drink all of it." % n
			s.cast.act("SitDrink",0.0,"Enamel mug")
	line = Who.line(p,"trait",line)
	p.gift_day = h.day
	if h.sound != null: h.sound.sfx("pour" if t in ["scout"] else "tear",-14.0)
	return line

# What they are like to live with. v0.96 (Agge): it can get on your nerves,
# it never costs you anything off the shelves.
func flaw() -> String:
	var p: Dictionary = s.passenger
	var n := name_of()
	if int(p.get("flaw_day",-9)) >= h.day - 1: return mood_line()
	var w: String = str(p.get("weak",""))
	var line := ""
	match w:
		"hungry": line = "You catch %s at the fridge, reading the back of a tin, moving both lips." % n
		"frail": line = "%s sits down in the middle of saying something, and finishes it from there." % n
		"clumsy": line = "%s knocks the cup off the table. It bounces. It was empty." % n
		"impatient": line = "%s drums on the window. \"Are we just going to sit here all day?\"" % n
		"temper": line = "%s slams the cupboard so hard the plates jump. Nobody says anything for a while." % n
		"worrier": line = "%s asks you again if the door is locked. Then again." % n
		"grief": line = "%s holds an old photo up to the light and puts it back without a word." % n
		"cough": line = "%s coughs into a sleeve, long and wet. The dog lifts its head and watches." % n
		"loud": line = "%s laughs at something, loud, and then looks at the door." % n
		"snorer": line = "%s dozes off sitting up, and the snoring rattles the window." % n
		"knees": line = "%s tries to stand, gives up, and rubs both knees. \"Give me a minute.\"" % n
		"feeds": line = "%s is tearing up a page and dropping it out of the door, a bit at a time. Something outside is eating it." % n
		"masked": line = "%s is looking at you. Or asleep. There's no way to know." % n
		"damp": line = "%s is sitting in a puddle that wasn't there a minute ago." % n
		"pills": line = "%s has talked for forty minutes without breathing in." % n
		"wanderer": line = "The seat is empty. Then %s is back, wet to the shins. \"Just walking.\"" % n
		_:
			line = "%s won't stop pacing. Three steps, turn, three steps." % n
	line = Who.line(p,"flaw",line)
	if BODY.has(w): s.cast.act(BODY[w],6.0)
	if randf() < 0.5: s.change_mood(-2)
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

static var PERSONAL := {
	"asha":["Asha counts the bandages, then counts them again.","Asha tucks her hospital badge under her shirt when she thinks you're looking.","Asha writes a name on the fogged glass and wipes it away before it can run."],
	"bent":["Walt bends a wire into a snare loop, tests it, bends it back.","Walt talks to the lake through the window, like he's asking it for something.","Walt looks north for a long time. \"Rainy Lake's up there somewhere.\""],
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
	"mechanic":["Dale writes the camper's name on a strip of tape and sticks it over the engine cover. \"Now it can't quit on us.\"","tape"],
	"guard":["Marcus hands you the key he wears round his neck. \"Whatever it opened is gone. Hold it anyway.\"","batteries"],
	"scout":["Jun gives you a compass, the glass worn cloudy. \"I always know the way back. To you now.\"","water"],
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
	var b: Array = Who.BOND[str(p.id)] if Who.BOND.has(str(p.id)) else BOND.get(t,["%s says they're staying. Not for the ride. For you." % name_of(),"food"])
	s.give(b[1],1)
	if s.story != null: s.story.add_page(name_of(),"%s and I don't need to talk much anymore." % name_of())
	if h.sound != null: h.sound.sfx("tear",-12.0)
	# Written for one person per trait; put in the real name.
	return s.who_did(b[0])

# ---------- their thread on the road ----------
# After a drive, once they've told you enough, the new stop can hold
# something of theirs: a sign, a place, a thing. It moves the story along and
# it costs you nothing but a moment. Each passenger has three beats.

static var THREAD := {
	"asha":["A hospital van in the ditch, back doors open. Asha goes through it with practiced hands and comes back quiet.",
		"A road sign: MINNEAPOLIS, with the distance shot out. Asha touches it as you pass.",
		"Spray paint on a barn: ER STAFF NORTH. Asha reads it three times and smiles for the first time."],
	"bent":["A rowboat upside down by the water. Walt knocks on the hull like a door.",
		"Smoke on the horizon, the thin kind from a smokehouse. Walt sits very straight.",
		"A carved sign by a turnoff: RAINY LAKE FISH CAMP. Walt doesn't ask you to stop. You see him memorise it."],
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
		line = Who.line(p,"bad_night",line)
	elif event in s.CALM_EVENTS and randf() < 0.4:
		line = ["%s slept the whole night through for once, and says so twice." % n,
			"%s is up first and has the kettle going." % n,
			"%s says they dreamt of a kitchen with all the lights on." % n][randi()%3]
		line = Who.line(p,"good_night",line)
		s.change_mood(1)
	if line != "": lines.append(line)

const PLACE := {
	"lake":["%s goes down to the water and just looks at it for a while.","%s skips a flat stone. It goes a long way. Nobody claps.","%s washes their face in the lake and comes back looking younger."],
	"roadside":["%s walks along the white line, one foot in front of the other.","%s stands in the middle of the road with both arms out. Nothing comes.","%s reads the closed sign out loud, and laughs at it."],
	"campground":["%s counts the pitches. \"We had number nine. Every summer.\"","%s zips the empty tent shut again. It seemed wrong to leave it open.","%s finds a kid's bucket by the pump and turns it the right way up."],
	"mountains":["%s cups their hands at the creek and drinks like it's the first time.","%s says the mountains make them feel small, and that it helps.","%s listens to the creek. \"Sounds like traffic. Remember traffic?\""],
	"house":["%s looks at the house a long time. \"Somebody grew up in there.\"","%s won't go near the house until you do.","%s counts the windows on the house. Twice."],
	"woods":["%s doesn't like the woods here. Too close. Too quiet.","%s finds a deer trail and follows it with their eyes into the dark.","%s stands at the tree line and listens, then comes back and doesn't say."],
}

func on_arrive() -> String:
	if s == null: s = h.survival
	if not present() or randf() > 0.4: return ""
	var kind: String = str(s.place.kind) if s.place != null else ""
	if not PLACE.has(kind): return ""
	if Who.has(str(s.passenger.id),"arrive") and randf() < 0.6: return Who.line(s.passenger,"arrive","")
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
	if h.food < 1 and Who.has(str(p.id),"empty_fridge"): return Who.line(p,"empty_fridge","")
	if h.food < 1:
		return "%s opens the fridge, looks for a long time and closes it again without a word." % n
	if h.water < 1:
		return "%s shakes the jug next to their ear and sets it down very gently." % n
	if s.noise >= 2:
		return "%s stands at the curtain a long while. \"We were loud today.\"" % n
	if h.health < 40:
		return "%s watches you lie down. \"You should let me look at that tomorrow.\"" % n
	if trust < 30:
		return "%s sleeps sitting up, boots on, the bedroll under one arm." % n
	if Who.has(str(p.id),"evening"): return Who.line(p,"evening","")
	if trust >= 75:
		return "%s says good night, and then, after a while, says it again." % n
	return "%s is already half asleep." % n

# ---------- v74: conflicts, a last chance, trip stories ----------

# A disagreement in the camper. Giving in costs something you can count;
# holding your ground costs trust. A hot temper takes "no" harder.
func conflict() -> bool:
	var p: Dictionary = s.passenger
	var n := name_of()
	var pool := []
	if h.water >= 6: pool.append("water")
	if h.food >= 3: pool.append("food")
	if s.amount("batteries") >= 1: pool.append("light")
	if s.stay_nights >= 2: pool.append("move")
	pool.append("back")
	var kind: String = pool[randi() % pool.size()]
	p.conflict_day = h.day
	var no_cost := 8 if s.has_weakness("temper") else 4
	var ask := ""
	var yes := ""
	var cost := {}
	match kind:
		"water":
			ask = "%s wants two liters to wash with. \"I can smell myself. I can't sleep like this.\"" % n
			yes = "Let them wash"; cost = {"water":2}
		"food":
			ask = "%s wants to eat now, not tonight. \"Rationing is for people with a plan.\"" % n
			yes = "Open a tin"; cost = {"food":1}
		"light":
			ask = "%s wants the lamp on all night. \"I need to see the door.\"" % n
			yes = "Leave the lamp on"; cost = {"batteries":1}
		"move":
			ask = "%s wants to leave this place. \"We've been here too long. They'll find us.\"" % n
			yes = "Promise to drive tomorrow"
		"back":
			ask = "%s wants to go back for something they left at the last stop. You both know what's behind you." % n
			yes = "Explain it to them · 1 daylight"
	h.message.text = ask
	h.clear_choices()
	var give_in: Button = h.button(yes,func():
		h.clear_choices()
		if kind == "back":
			if not h.spend_energy(): return
			s.trust_change(3)
			h.message.text = "It takes the afternoon. In the end %s nods, and stops looking down the road." % n
			return
		for id in cost: s.give(id,-int(cost[id]))
		if kind == "move":
			p.promise_drive = h.day + 1
			p.promise_stop = h.stop_number
		s.trust_change(6)
		h.message.text = "%s doesn't say thank you. They don't have to." % n
		h.update_status()
		s.set_seat(),h.choices)
	if kind == "back": give_in.disabled = h.energy <= 0
	h.button("Say no",func():
		h.clear_choices()
		s.trust_change(-no_cost)
		s.remember("the day you said no",0)
		h.message.text = ("%s slams the cupboard. The whole camper shakes." if s.has_weakness("temper") else "%s goes quiet and turns to the window.") % n
		s.set_seat(),h.choices)
	return true

# A promise to move on is remembered. Called in the morning.
func promise_check(lines: Array) -> void:
	var p: Dictionary = s.passenger
	var due := int(p.get("promise_drive",-1))
	if due < 0 or h.day <= due: return
	p.erase("promise_drive")
	if h.stop_number != int(p.get("promise_stop",h.stop_number)): return
	s.trust_change(-8)
	lines.append("\"You said we'd leave,\" %s says. They don't bring it up again." % name_of())

# The night before someone walks out, they pack. You get one day.
func last_chance(lines: Array) -> bool:
	var p: Dictionary = s.passenger
	if p.get("last_chance",false): return false
	p.last_chance = true
	p.leaving_day = h.day
	p.trust = 12
	lines.append("%s's bag is by the door, packed and buckled. They haven't gone. Not yet." % name_of())
	return true

func leaving() -> bool:
	return present() and int(s.passenger.get("leaving_day",-1)) == h.day

# Extra choices in the passenger menu on the day they might go.
func leaving_menu() -> void:
	var p: Dictionary = s.passenger
	var n := name_of()
	h.message.text = "%s sits by the door with the bag on their knees. \"Give me one reason.\"" % n
	var share: Button = h.button("Give them your share of food",func():
		h.clear_choices()
		s.give("food",-1)
		p.erase("leaving_day")
		s.trust_change(14)
		h.message.text = "%s eats slowly. The bag goes back under the seat." % n
		h.update_status()
		s.set_seat(),h.choices)
	share.disabled = h.food <= 0
	h.button("Tell them the truth · 1 daylight",func():
		if not h.spend_energy(): return
		h.clear_choices()
		p.erase("leaving_day")
		s.trust_change(10 if int(p.get("story_step",0)) >= 2 else 6)
		h.message.text = "You talk until the light goes. %s doesn't unpack, but they stay." % n
		s.set_seat(),h.choices).disabled = h.energy <= 0
	h.button("Let them go",func():
		h.clear_choices()
		s.ask_to_leave(),h.choices)

# What happened out there, told the way this person would tell it.
const TRIP_WEAK := {
	"hungry":["%s ate some of it on the way back. They don't hide it.","food",-1],
	"loud":["Something heard %s in a kitchen. They ran, and left a bag behind.","scrap",-1],
	"clumsy":["%s dropped a full bottle on the stairs. It's in the bag, empty.","water",-1],
	"knees":["%s couldn't get up into the attic. They're sure there was something up there.","",0],
	"frail":["%s had to rest every hundred yards. They drank most of what they found.","water",-1],
	"cough":["%s coughed in a cellar and something answered. They didn't stay to see what.","",0],
	"temper":["%s got into a shouting match with a man at a gas station. Nobody won.","mood",-3],
	"worrier":["%s didn't sleep out there. You can see it.","mood",-2],
	"grief":["%s found a house like theirs. They sat in it for an hour.","mood",-2],
	"snorer":["%s slept in a barn and woke up to something sniffing at the door.","",0],
	"impatient":["%s came back the short way, across the open field.","",0],
	"feeds":["%s fed something on the way home. It followed them for a mile.","food",-1],
	"masked":["%s came to a house with people in it. They won't be opening the door again for a while.","mood",-3],
	"damp":["Everything %s carried is wet through.","matches",-1],
	"pills":["%s tried a few of the pills, to check them.","medicine",-1],
	"wanderer":["%s went further than they said. They found more, and they worried you.","food",1],
}
const TRIP_TRAIT := {
	"trapper":"%s set snares on the way out and checked them on the way back.",
	"scout":"%s marked the houses they'd already searched with a chalk X.",
	"mechanic":"%s took the fuses out of a dead car, just in case.",
	"guard":"%s kept to the tree line the whole way.",
	"nurse":"%s went through every bathroom cabinet first.",
	"pharmacist":"%s read the labels twice before taking anything.",
	"farmer":"%s knew which cellars would be dry.",
	"butcher":"%s cleaned the meat before they carried it.",
	"carpenter":"%s fixed a gate on the way, so it would hold behind them.",
	"optimist":"%s found a radio that works for ten seconds at a time. They think it's funny.",
	"scholar":"%s wrote down every road sign they passed.",
	"painter":"%s drew a map of it on the back of a receipt.",
	"scream":"%s walked in the front door, opened her mouth, and had the house to herself.",
	"faceless":"%s stood in a room full of them until they left.",
	"tide":"%s went in by the flooded cellar. She said it was easier.",
	"sleepless":"%s went through eleven houses in one night, and sold something in two of them.",
}

func trip_story(p: Dictionary) -> String:
	var bits := []
	var tr := str(p.get("trait",""))
	if TRIP_TRAIT.has(tr) and not p.get("liar",false) and randf() < 0.6: bits.append(TRIP_TRAIT[tr] % str(p.name))
	var wk := str(p.get("weak",""))
	if TRIP_WEAK.has(wk) and randf() < 0.55:
		var row: Array = TRIP_WEAK[wk]
		var what: String = row[1]
		var n: int = row[2]
		if what == "mood": s.change_mood(n)
		elif what != "" and (n > 0 or s.amount(what) > 0): s.give(what,n)
		bits.append(str(row[0]) % str(p.name))
	return " ".join(bits)
