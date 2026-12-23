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
	"winnie":[
		["There's a trail of crumbs from the fridge to the door, and out, and up to the trees. Something has eaten them, all the way back in.",{"food":-1,"mood":-2}],
		["Winnie has put bread on your pillow. A little pile, by the ear. \"In case one of you got hungry,\" she says.",{"mood":-3}],
		["There's a set of teeth in the sink. They aren't Winnie's. \"It coughs things up,\" she says.",{"scrap":1,"mood":-3}]],
	"smiley":[
		["Somebody has drawn a smile on every tin in the fridge. And on the cat's bowl. And, when you look in the mirror, on you.",{"mood":-3}],
		["There's a party hat on the table, and a slice of cake on a plate. It's fresh. You haven't passed a bakery that still had glass in it.",{"food":1,"mood":-2}],
		["The tape is gone. All four corners of your blanket are stuck to the seat. \"You kept moving,\" says Smiley.",{"tape":-1,"mood":-3}]],
	"marina":[
		["Your boots are full of water, right to the top. There's a minnow in the left one.",{"mood":-2}],
		["The windows are wet on the inside, and somebody has written on them with one finger, from top to bottom. DOWN HERE.",{"mood":-3}],
		["There's a fish on the worktop, still moving. \"It followed me,\" says Marina.",{"raw_meat":1,"mood":-1}]],
	"vince":[
		["There's a signed paper on the dashboard. You've sold Vince the camper for one dollar. It's your signature. The dollar is there too.",{"scrap":1,"mood":-3}],
		["The medicine is lighter than it was. Vince's smile is wider than it was. You wouldn't have thought there was room.",{"medicine":-1,"mood":-1}],
		["\"Great news!\" says Vince. \"I traded your flashlight batteries for THIS!\" It's a doorknob.",{"batteries":-1,"scrap":1}]],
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
	"winnie":["You wake up with crumbs all over you, and the door standing open. Winnie is on the step. \"Come and see, duckling,\" she says to the dark. \"I've put him out for you.\"",{"mood":-6}],
	"smiley":["You can't open your mouth. It's tape. It goes all the way round. Somebody has drawn on it. \"Now you're happy,\" says Smiley.",{"tape":-1,"mood":-6}],
	"marina":["You wake up coughing water. Marina has a wet hand flat over your nose and mouth. \"I wanted to see if you'd like it,\" she says.",{"health":-5,"mood":-4}],
	"vince":["\"So I found you a buyer,\" says Vince. There are boot prints by the door, going both ways. \"He wants to see you awake first.\"",{"mood":-6}],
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
	"winnie":"\"It wanted to look at you,\" says Winnie. \"I only came along to hold it up.\"",
	"smiley":"\"Smiled at you,\" says Smiley. \"All night. You didn't smile back.\"",
	"marina":"There's a wet patch on the floor by your seat, two feet, side by side. \"You were so far down,\" says Marina. \"I nearly came in after you.\"",
	"vince":"\"I was just closing!\" says Vince. \"You nodded! I've got it in writing that you nodded!\"",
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

# Is there somebody aboard who could be standing there tonight? Then the
# quiet night is theirs to have, now and then.
func can_stand() -> bool:
	return STANDS.has(id_of()) and h.survival.cast.visible() and int(here().get("aboard",0)) >= 2 and h.director.allowed("stand") and h.rng.randf() < 0.35

func stands_tonight(event: String) -> bool:
	if not event in ["stille","fred"]: return false
	if not STANDS.has(id_of()) or not h.survival.cast.visible(): return false
	if int(here().get("aboard",0)) < 2: return false
	return h.director.ok("stand",0.55 if distrusts() else 0.35)

# v86 (Agge: "ekstra uhyggelig"): it happens in steps, and you never see them
# move. Between two blinks they are somewhere else.
#   closer  a shape against the back window. Halfway. In your face.
#   back    their back is turned. Then it isn't.
#   empty   the bench is empty. So is the aisle. Then you look up.
#   glass   v89: they are outside, at the back window, looking in. The door
#           was locked. You blink, and there is nobody at the window.
#   match   v89: no light at all, only somebody breathing. Then a match.
const WAYS := ["closer","back","empty","glass","match"]
const FAR := Vector3(0.10,0.0,-3.05)
const MID := Vector3(0.12,0.0,-0.55)
# Clear of the back wall and the glass, whoever it is.
const OUTSIDE := Vector3(0.02,-0.12,-5.05)
const BED := Vector3(-0.72,1.05,-1.62)
var way := -1
var standing := false     # someone is on their feet in the aisle right now
var cold: OmniLight3D

func eye() -> Vector3:
	return h.world.get_viewport().get_camera_3d().global_position

# While the screen is still black.
func get_up(which := "") -> void:
	stood = id_of()
	if which != "": way = WAYS.find(which)
	else: way = (way+1) % WAYS.size() if way >= 0 else h.rng.randi() % WAYS.size()
	h.nightfall.hold = true
	light(0.0,0.0,0.0)
	match WAYS[way]:
		"closer": h.survival.cast.stand(eye(),FAR)
		"back": h.survival.cast.stand(eye(),MID,true)
		"empty","match": h.survival.cast.stand(eye(),Vector3(0.1,-9.0,2.0))
		"glass":
			h.set_rear_curtains(true)
			h.survival.cast.stand(eye(),OUTSIDE)

# What little there is to see by: from behind them, from behind you, all round.
func light(behind: float, front: float, around: float) -> void:
	var n = h.nightfall
	if n.rear == null: n.build(h)
	n.rear.light_energy = behind
	n.shaft.light_energy = behind*2.0
	n.moon.light_energy = front
	n.side.light_energy = 0.0
	h.env.environment.ambient_light_energy = around

func eyes(shut: bool, seconds: float) -> void:
	h.nightfx.ensure_screen()
	var t: Tween = h.create_tween()
	t.tween_property(h.nightfx.black,"color:a",1.0 if shut else 0.0,seconds)
	await t.finished

func fx(kind: String, db: float, pitch := 1.0) -> void:
	if h.sound != null: h.sound.play_fx(kind,db,pitch)

# Your eyes are open. So are theirs.
func scene() -> void:
	var cast = h.survival.cast
	var pov = h.pov
	var here_from := eye()
	if h.sound != null: h.sound.silence(15.0)
	# With "Camera shake" off the head stays put; the rest is the same.
	standing = true
	h.pets.home_now()
	h.pets.stare(FAR+Vector3(0,1.4,0),16.0)
	var held: bool = pov.begin()
	if held:
		pov.hold_breath(11.0)
		pov.tunnel(0.45,1.5)
	match WAYS[way]:
		"closer":
			light(1.5,0.0,0.010)
			if held: await pov.look(cast.face_now()-Vector3(0,0.25,0),2.6,40.0)
			await pov.wait(1.5)
			fx("creak",-9.0,0.8)
			await pov.wait(0.7)
			await eyes(true,0.10)
			cast.stand(here_from,MID)
			cast.face_you(here_from,0.0,0.16)
			light(1.0,0.10,0.014)
			if held: await pov.look(cast.face_now()-Vector3(0,0.2,0),0.05,42.0)
			await eyes(false,0.16)
			await pov.wait(1.7)
		"back":
			light(0.9,0.55,0.020)
			if held: await pov.look(cast.face_now()-Vector3(0,0.25,0),2.4,42.0)
			await pov.wait(2.0)
			fx("creak",-9.0,0.75)
			var t: Tween = h.create_tween()
			t.tween_method(func(v): light(0.9*v,0.55*v,0.020*v),1.0,0.0,0.9)
			await t.finished
			await pov.wait(0.6)
			cast.stand(here_from,MID)
			cast.face_you(here_from,0.0,-0.30)
			t = h.create_tween()
			t.tween_method(func(v): light(0.9*v,0.55*v,0.020*v),0.0,1.0,1.1)
			await t.finished
			await pov.wait(1.2)
		"glass":
			light(1.1,0.10,0.012)
			cast.face_you(here_from,0.0,0.10)
			if held: await pov.look(cast.face_now()-Vector3(0,0.05,0),2.6,24.0)
			await pov.wait(0.8)
			fx("glass",-7.0,0.7)
			await pov.wait(1.9)
			await eyes(true,0.10)
			cast.stand(here_from,Vector3(0.1,-9.0,2.0))
			await pov.wait(0.35)
			await eyes(false,0.14)
			await pov.wait(1.1)
			# The lock. From the inside or the outside, you can't tell.
			fx("lock",-6.0,0.8)
			if held: await pov.look(Vector3(1.9,1.25,1.15),0.8,48.0)
			await pov.wait(1.3)
			fx("creak",-8.0,0.7)
			h.set_rear_curtains(false)
			await pov.wait(0.6)
		"match":
			light(0.0,0.0,0.0)
			await pov.wait(1.2)
			fx("breath",-9.0,0.8)
			await pov.wait(2.2)
			fx("breath",-3.0,0.76)
			await pov.wait(1.8)
			fx("strike",-2.0,0.9)
		"empty":
			light(0.5,0.9,0.030)
			if held: await pov.look(BED,1.8,46.0)
			await pov.wait(1.3)
			if held: await pov.look(FAR+Vector3(0,1.2,0),1.7,48.0)
			await pov.wait(0.8)
			fx("creak",-10.0,0.7)
			if held: await pov.look(Vector3(1.9,1.25,1.15),1.5,52.0)
			await pov.wait(0.9)
	await eyes(true,0.09)
	await near(here_from,held)
	await eyes(true,0.12)
	# Back on the bench. Their face is still turned this way.
	standing = false
	if is_instance_valid(cold): cold.queue_free()
	cast.sit_down()
	cast.face_you(here_from)
	h.nightfall.hold = false
	await pov.wait(1.3)
	if held: await pov.end(true)
	await eyes(false,0.9)
	h.survival.change_mood(-3)

# Over you, breathing. A little cold light from below and nothing behind it.
# v88 (Agge): they look down at you. You are lying down, so your eye is well
# below theirs, and as far below for a short one as for a tall one.
const BELOW := 0.60
func near(from: Vector3, held: bool) -> void:
	var cast = h.survival.cast
	# The mask is twice the size of a face.
	var mask := stood == "billy"
	var gap := 1.45 if mask else 1.10 if stood in ["tiny","brock","winnie","smiley"] else 0.92
	cast.stand(from,Vector3(from.x+0.02,0.0,from.z-gap),false,15.0 if mask else 8.0)
	cast.face_you(from,0.0,0.16)
	light(0.25,0.0,0.004)
	# The screen is black: let them settle, so the face is where it looks.
	await h.get_tree().process_frame
	await h.get_tree().process_frame
	var lying := from
	if held:
		lying.y = clampf(cast.face_middle().y-BELOW,0.80,from.y)
		cast.turn.eye = lying
		await h.get_tree().process_frame
		await h.get_tree().process_frame
	var face: Vector3 = cast.face_middle()
	if held: h.pov.tunnel(0.12,0.05)
	cold = OmniLight3D.new()
	var flame: bool = WAYS[way] == "match"
	cold.light_color = Color("ffab5c") if flame else Color("9db8d8")
	cold.light_energy = 1.15 if flame else 0.85
	cold.light_specular = 0.0
	cold.omni_range = 1.5
	h.world.add_child(cold)
	cold.global_position = face.lerp(lying,0.45)+Vector3(-0.15,-0.12,0.0)
	if held:
		await h.pov.look(face,0.05,46.0,lying)
		h.pov.shake(0.45,0.04)
	fx("breath",1.0,0.72)
	if h.sound != null: h.sound.sting(-9.0)
	await eyes(false,0.07)
	h.nightfx.later(1.25,func(): fx("breath",0.0,0.66))
	if held: await h.pov.look(face,2.3,37.0,lying)
	else: await h.pov.wait(2.3)
	# v89: you think that was it. One blink, and the head has gone over on one
	# side, and there is less room between you.
	if mask: return
	await eyes(true,0.05)
	cast.stand(from,Vector3(from.x+0.02,0.0,from.z-gap*0.84),false,8.0)
	cast.face_you(from,0.0,-0.52)
	cast.turn.eye = lying
	await h.get_tree().process_frame
	await h.get_tree().process_frame
	face = cast.face_middle()
	if is_instance_valid(cold): cold.global_position = face.lerp(lying,0.5)+Vector3(0.16,-0.10,0.0)
	if held: await h.pov.look(face,0.02,40.0,lying)
	fx("branch",-3.0,1.3)
	await eyes(false,0.04)
	if h.sound != null: h.sound.sting(-6.0)
	if held:
		h.pov.shake(0.5,0.05)
		await h.pov.look(face,1.5,33.0,lying)
	else: await h.pov.wait(1.5)

# ---------- Raven ----------

# Once in a while she tells you about tonight. "" when she has nothing.
func sees() -> String:
	if id_of() != "raven" or h.day - saw_day < 2 or h.get("pov") == null: return ""
	var kind: String = h.pov.SCENE.get(str(h.survival.tonight),"")
	if not SEES.has(kind): return ""
	saw_day = h.day
	return SEES[kind]
