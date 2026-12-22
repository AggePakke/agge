extends RefCounted
# v85 (Agge 2026-12-21: "alles personlighed virker for sød"): what the odd,
# mean and frightening passengers DO, not only what they say.
#
#   DEEDS   Something they did in the night. You find out in the morning. The
#           cost is small, and it's always theirs: once you know somebody, you
#           can see it coming.
#   DARK    The same, when they have stopped trusting you. These hurt a little.
#           Talk, share a meal or ask them to leave, and they stop.
#   STANDS  A quiet night. You open your eyes and they're standing in the aisle,
#           looking at you. You blink, and they're on the bench, asleep.
#   SEES    Raven, about tonight. She doesn't explain.
#
# All of it asks the director first, so it never comes on a schedule.

var h
var stood := ""       # who stood there last night, for the morning
var last_deed := ""
var saw_day := -9

const DARK_TRUST := 35

const DEEDS := {
	"casey":[
		["There's a neat row of bolts on the table. \"Those are spare,\" says Casey. They weren't spare yesterday.",{"scrap":2,"mood":-2}],
		["You wake up to Casey explaining you to the engine. It isn't flattering.",{"mood":-1}],
		["Casey has taped up something under the floor that wasn't broken. \"It was going to be,\" says Casey.",{"tape":-1,"trust":2}]],
	"dewey":[
		["Dewey made a sandwich in the night and forgot what he was doing. It's on the dashboard. It's got a battery in it.",{"batteries":-1,"mood":2}],
		["\"Yo, there was a guy in here last night,\" says Dewey. \"Super chill. He sat right there.\" The seat is wet.",{"mood":-2}],
		["Dewey is under the table. \"Yo. Don't tell the cat.\" You don't have to know what this is about.",{"mood":3}]],
	"lenny":[
		["Every label in the fridge has been turned to the wall. \"So they can't read us,\" says Lenny.",{"mood":-1}],
		["Lenny has taken the batteries out of something and buried them. He won't say what they heard.",{"batteries":-1}],
		["There's a note in your shoe. DON'T TRUST LENNY. It's in Lenny's handwriting. Lenny has the same note.",{"mood":-2}]],
	"billy":[
		["There are paw prints on the ceiling. \"Billy couldn't sleep, friend!\" says Billy.",{"mood":-2}],
		["Somebody drew a big smile on the window over your bunk. It's on the outside.",{"mood":-3}],
		["You wake up wearing two felt ears. \"NOW THERE ARE TWO OF US!\" says Billy.",{"mood":2}]],
	"mortimer":[
		["You wake up on your back with your hands folded and your hair combed.",{"mood":-3}],
		["There's a small wreath on the door. It's nicely made. \"One likes to have it ready,\" says Mortimer.",{"mood":-2}],
		["Mortimer has built a box out of what was lying around. He says it's for tools. It's your length.",{"scrap":-1,"mood":-2}]],
	"crystal":[
		["Crystal has written a list on the back of the map. THINGS WRONG WITH THIS CAMPER. You're one to four.",{"mood":-3}],
		["The last of the good water went into Crystal's hair. \"Some of us are still trying,\" she says.",{"water":-1}],
		["Crystal cut your hair while you slept. It's better. That's the worst part.",{"mood":1}]],
	"pearl":[
		["There's a pie on the worktop. There was no flour in the camper, and no fruit, and no meat. It's very good.",{"food":1,"mood":-2}],
		["Your sleeve is rolled up, and there's a little cross in pen on your upper arm. \"So I'll remember, dear,\" says Nana Pearl.",{"mood":-3}],
		["The knives are hanging in order of size. There's one more hook than there are knives.",{"mood":-2}]],
	"brock":[
		["Brock ate in the night. He left the empty tin on your chest.",{"food":-1}],
		["\"You sleep like a baby, bro,\" says Brock. \"Mouth open. I put a bolt in it. You didn't even wake up.\"",{"mood":-3}],
		["Brock did push-ups over you until three. He was counting. You were the floor.",{"mood":-2}]],
	"hank":[
		["There's a strip of cloth on the snare wire. It's from your jacket. \"Needed your scent on it,\" says Hank.",{"mood":-2}],
		["Hank was out all night. He came back with meat, and he won't say from what. \"Something slow,\" he says.",{"raw_meat":1,"mood":-2}],
		["There's a new little figure on the dashboard. It's running. It has your boots.",{"mood":-3}]],
	"raven":[
		["There are seven cups on the table. Raven is washing up. \"They couldn't stay,\" she says.",{"water":-1,"mood":-1}],
		["Your name is written in the wet on the window. From the outside. \"She's learning,\" says Raven.",{"mood":-3}],
		["Raven gives you a coin she found on your eyelid. \"I took the other one too,\" she says. \"You're welcome.\"",{"scrap":1,"mood":-2}]],
	"tiny":[
		["The bag has moved. Nobody says anything about it. Tiny is waiting to see if you will.",{"mood":-2}],
		["Tiny was out before dawn. There's a new wallet on the table, and no money in it, and a strip of pills. \"He remembered,\" says Tiny.",{"medicine":1,"mood":-2}],
		["Tiny has fixed the lock on the door. He gives you one of the two keys.",{"scrap":-1,"mood":-1}]],
	"joyce":[
		["There's a tag on your toe. Name, date, time. The time isn't filled in. \"It saves a minute,\" says Joyce.",{"mood":-3}],
		["You slept eleven hours. You never sleep eleven hours. \"You needed it,\" says Joyce, screwing the cap back on.",{"medicine":-1,"health":4}],
		["Joyce has sorted the medicine into two piles. One says US. One says ME.",{"mood":-2}]],
}

const DARK := {
	"casey":["The engine won't start until you've said sorry to it, out loud, twice. Casey listens with folded arms.",{"mood":-4}],
	"dewey":["\"Yo, Spoons says you're gonna leave me somewhere,\" says Dewey. He's sitting on the food box. He's been in it.",{"food":-1}],
	"lenny":["Lenny emptied the water you'd put aside. \"It had a taste of names,\" he says. He watches how you take it.",{"water":-2}],
	"billy":["You wake up because it's hard to breathe. The big soft head is lying on your chest. \"YOU WERE GOING TO SAY SOMETHING MEAN, FRIEND,\" it whispers.",{"mood":-6}],
	"mortimer":["You wake up under a sheet. It's over your face, and it's tucked in. \"Oh,\" says Mortimer. \"I do beg your pardon. I was so sure.\"",{"mood":-6}],
	"crystal":["\"I'm just being honest,\" says Crystal at breakfast, and is, for forty minutes. She knows exactly which things to say.",{"mood":-6}],
	"pearl":["There's a bandage on your arm, up near the shoulder. It's neat. It's fresh. \"Just a taste, dear,\" says Nana Pearl. \"To see how you're coming along.\"",{"health":-6,"mood":-4}],
	"brock":["\"Bro, you looked at me.\" You were asleep. You still get the bruise.",{"health":-6}],
	"hank":["\"Go for a walk,\" says Hank at first light. You say no. He looks at the clock, then at the tree line. \"Offer stands,\" he says.",{"mood":-6}],
	"raven":["\"I told them you don't want me here,\" says Raven. All night, one after the other, the cupboard doors come open.",{"mood":-5}],
	"tiny":["Your boots are side by side in front of the door, laces tied together. There's a page from the notebook in one of them. It has a number on it. \"That's what you're at,\" says Tiny.",{"mood":-5}],
	"joyce":["Your mouth is dry and there's a small round mark on your arm. \"I had to know if it still worked,\" says Joyce. \"It does. You're fine.\"",{"health":-5,"mood":-3}],
}

# In the morning, after they stood there.
const STANDS := {
	"lenny":"\"You talked for an hour,\" says Lenny, pale. \"You were standing right THERE.\" He points to where he stood.",
	"billy":"\"Billy didn't move all night, friend!\" says Billy, before you've asked.",
	"mortimer":"\"I only wanted to see whether you'd wake,\" says Mortimer. \"One never knows, until one stands there.\"",
	"pearl":"\"I was only looking in on you, dear,\" says Nana Pearl. \"I do it with all of mine.\"",
	"brock":"\"I could've,\" says Brock over breakfast. \"Any time, bro. Just so you know. I didn't.\"",
	"hank":"\"Four minutes,\" says Hank. \"That's how long it took you to feel it. Most folks never do.\"",
	"raven":"\"That wasn't me,\" says Raven. She looks worried. \"Did it say anything?\"",
	"tiny":"\"Couldn't sleep,\" says Tiny. That's all he says about it.",
	"joyce":"\"I was counting,\" says Joyce. \"You do nine a minute. It should be twelve.\"",
}

# By the kind of night (pov.SCENE).
const SEES := {
	"steps":"\"There'll be feet tonight,\" says Raven. \"More than there should be, for that many people.\"",
	"knock":"\"Somebody's practicing,\" says Raven. She taps three times on the table. \"Like that. For tonight.\"",
	"animal":"\"It's hungry too,\" says Raven, looking at the trees. \"It's been smelling us since this morning.\"",
	"roof":"Raven looks up at the ceiling for a long time. \"I'd hate to be that heavy,\" she says.",
	"rain":"\"They're going to cry on us tonight,\" says Raven. \"Put something out. They like that.\"",
	"storm":"\"Everything up there is angry,\" says Raven. \"It isn't about us. It won't help.\"",
	"under":"Raven lifts her feet off the floor and sits like that. \"Not yet,\" she says. \"Tonight.\"",
	"face":"\"Don't look out if it's looking in,\" says Raven. She won't say which window.",
	"lights":"\"Two eyes,\" says Raven. \"Very bright. No face.\"",
	"shots":"Raven puts her hands over her ears. There's no sound. \"Sorry,\" she says. \"Early.\"",
	"horde":"\"I can't hear any one of them,\" says Raven. \"That's how many there are.\"",
	"watch":"\"Something's coming to look at us tonight,\" says Raven. \"It only wants to look.\"",
	"calm":"\"Nobody's coming tonight,\" says Raven. She sounds a little hurt.",
}

func setup(host) -> void:
	h = host

func here() -> Dictionary:
	var s = h.survival
	return {} if s == null or s.passenger.is_empty() or s.away() else s.passenger

func id_of() -> String:
	return str(here().get("id",""))

func distrusts() -> bool:
	return int(here().get("trust",50)) < DARK_TRUST

# ---------- the night ----------

# Called for every night with somebody aboard; adds what you find at dawn.
func overnight(lines: Array) -> void:
	var id := id_of()
	if stood != "":
		if stood == id: lines.append(STANDS[id] + " Mood -3.")
		stood = ""
		return
	if not DEEDS.has(id) or int(here().get("aboard",0)) < 2: return
	if not h.director.ok("odd",0.6 if distrusts() else 0.4): return
	var line := deed(id,distrusts())
	if line != "": lines.append(line)

func deed(id: String, dark: bool) -> String:
	var pool: Array = DEEDS[id].filter(func(d): return d[0] != last_deed and possible(d[1]))
	if dark and DARK[id][0] != last_deed and possible(DARK[id][1]): pool = [DARK[id]]
	if pool.is_empty(): return ""
	var d: Array = pool[h.rng.randi() % pool.size()]
	last_deed = d[0]
	return d[0] + apply(d[1])

# Nobody can take what isn't there, and none of this can kill you.
func possible(cost: Dictionary) -> bool:
	for k in cost:
		if k in ["mood","trust"]: continue
		if k == "health":
			if h.health + int(cost[k]) < 20: return false
		elif int(cost[k]) < 0 and h.survival.amount(k) < -int(cost[k]): return false
	return true

func apply(cost: Dictionary) -> String:
	var s = h.survival
	var out := ""
	for k in cost:
		var n := int(cost[k])
		match k:
			"mood": s.change_mood(n)
			"trust": s.trust_change(n)
			"health": h.health = clampi(h.health+n,1,100)
			_: n = s.give(k,n)
		if n != 0: out += " %s %s%d." % [str(k).replace("_"," ").capitalize(),"+" if n > 0 else "",n]
	return out

# ---------- standing there ----------

func stands_tonight(event: String) -> bool:
	if not event in ["stille","fred"]: return false
	if not STANDS.has(id_of()) or not h.survival.cast.visible(): return false
	if int(here().get("aboard",0)) < 2: return false
	return h.director.ok("stand",0.55 if distrusts() else 0.35)

# While the screen is still black.
func get_up() -> void:
	stood = id_of()
	dim(true)
	h.survival.cast.stand(h.world.get_viewport().get_camera_3d().global_position)

# The lamps are all but out while they stand there, and back when you look again.
var lamps := {}
func dim(on: bool) -> void:
	if on:
		for l in [h.lamp,h.stage.cap_lamp,h.stage.lantern_light]:
			if l == null: continue
			lamps[l] = l.light_energy
			l.light_energy *= 0.38
	else:
		for l in lamps: l.light_energy = lamps[l]
		lamps.clear()

# Your eyes are open. So are theirs.
func scene() -> void:
	var fx = h.nightfx
	if h.sound != null: h.sound.silence(6.0)
	await h.get_tree().create_timer(1.1).timeout
	if h.get("pov") != null: await h.pov.peer(h.survival.cast.face_now(),40.0,2.8)
	else: await h.get_tree().create_timer(3.0).timeout
	fx.ensure_screen()
	var t: Tween = h.create_tween()
	t.tween_property(fx.black,"color:a",1.0,0.18)
	t.tween_interval(0.5)
	await t.finished
	h.survival.cast.sit_down()
	dim(false)
	t = h.create_tween()
	t.tween_property(fx.black,"color:a",0.0,0.6)
	await t.finished
	h.survival.change_mood(-3)

# ---------- Raven ----------

# Once in a while she tells you about tonight. "" when she has nothing.
func sees() -> String:
	if id_of() != "raven" or h.day - saw_day < 2 or h.get("pov") == null: return ""
	var kind: String = h.pov.SCENE.get(str(h.survival.tonight),"")
	if not SEES.has(kind): return ""
	saw_day = h.day
	return SEES[kind]
