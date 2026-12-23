extends RefCounted
# Still Here v0.98: six stories in three parts that run beside the road. What you
# do in the first part comes back two or three mornings later, and once more
# after that. Together with the one that counts (haunt.gd), the four nights in
# tales.gd and the man who walks (walker.gd) that makes twelve.
#
#   fox     a thin fox by the step          nail   a small cut in your hand
#   leak    a stain on the ceiling          voice  a man on the radio, counting lights
#   car     somebody who ran out of petrol  tin    a biscuit tin tied with string
#
# At most two at a time, never two parts on the same morning. The cards say
# what you can do and what it takes, never what comes of it.

const IDS := ["fox","nail","leak","voice","car","tin"]
const FIRST := 4
const KEYS := ["order","live","due_new","last_day","faces","ended"]
const LID := Vector3(-0.62,1.247,4.42)      # the tin, on the dashboard
const DIAL := Vector3(1.42,1.20,0.08)

var s
var h
var rng := RandomNumberGenerator.new()
var order: Array = []        # not begun yet, next one first
var live := {}               # id -> {"part":1,"path":"fed","due":9}
var due_new := 5
var last_day := -9
var faces := {}              # id -> index in ROSTER: nobody else may use that face
var ended := {}              # id -> how it went
var things: Node3D           # what the stories leave standing in the camper
var forced := ""             # tests: "fox:2:fed"

func setup(survival) -> void:
	s = survival
	h = survival.h
	rng.randomize()
	reset()

func reset() -> void:
	order = IDS.duplicate()
	for i in range(order.size()-1,0,-1):
		var j := rng.randi_range(0,i)
		var a = order[i]
		order[i] = order[j]
		order[j] = a
	live = {}
	faces = {}
	ended = {}
	due_new = rng.randi_range(FIRST,FIRST+2)
	last_day = -9

func save_data() -> Dictionary:
	var d := {}
	for k in KEYS: d[k] = get(k)
	return d

func load_data(d: Dictionary) -> void:
	for k in KEYS:
		if d.has(k): set(k,d[k])
	sync()

func taken(i: int) -> bool:
	for k in faces:
		if int(faces[k]) == i: return true
	return false

func possible(id: String) -> bool:
	match id:
		"voice": return h.owns("Radio") and (s.no_cues or preload("res://unlocks.gd").open("voice"))
		"fox": return not s.seasons.winter and not h.has_dog
		"tin": return (s.no_cues or preload("res://unlocks.gd").open("tin")) and face(id) >= 0
		"car": return face(id) >= 0
	return true

# Somebody who isn't on the road for any other reason, now or later.
func face(id: String) -> int:
	if faces.has(id): return int(faces[id])
	var pool := []
	for i in s.ROSTER.size():
		if s.roster_ok(i) and not i in s.seen and str(s.ROSTER[i].id) != "henning" and str(s.passenger.get("id","")) != str(s.ROSTER[i].id): pool.append(i)
	if pool.size() < 6: return -1
	faces[id] = pool[rng.randi() % pool.size()]
	return int(faces[id])

func who(id: String) -> Dictionary:
	var i := face(id)
	return s.ROSTER[i] if i >= 0 else {}

# This morning's part, or false.
func card() -> bool:
	var id := ""
	if forced != "":
		var f := forced.split(":")
		forced = ""
		id = f[0]
		live[id] = {"part":int(f[1]) if f.size() > 1 else 1,"path":f[2] if f.size() > 2 else "","due":0}
	else:
		if h.day-last_day < 2 or (s.horde.active and s.horde.dist <= 1): return false
		for k in live:
			if h.day >= int(live[k].due) and (id == "" or int(live[k].due) < int(live[id].due)): id = k
		if id != "" and not possible(id):
			finish(id,"lost")
			return false
		if id == "" and h.day >= due_new and live.size() < 2:
			for k in order:
				if possible(k):
					id = k
					break
			if id != "":
				order.erase(id)
				live[id] = {"part":1,"path":"","due":h.day}
				due_new = h.day+rng.randi_range(4,6)
	if id == "": return false
	last_day = h.day
	var before: Dictionary = live[id].duplicate()
	call("%s_%d" % [id,int(live[id].part)],str(live[id].path))
	# Nothing chosen counts as nothing done: the story goes on from there.
	if live.has(id) and live[id].part == before.part: live[id].due = h.day+3
	return true

func on(id: String, path: String, days := 0) -> void:
	live[id] = {"part":mini(int(live.get(id,{"part":1}).part)+1,3),"path":path,"due":h.day+(days if days > 0 else rng.randi_range(2,3))}
	sync()

# What the last page says about it.
const SAID := {
	"fox:bad":"you made an enemy of a fox","fox:good":"you were good to a fox","nail:bad":"you said the cut was nothing",
	"leak:bad":"you let the stain on the ceiling be","voice:good":"you left a light on for a man you never met",
	"voice:bad":"you weren't honest with the man who counted lights","car:good":"you gave away what somebody else needed more",
	"car:bad":"you said you had nothing","tin:good":"you kept somebody's tin dry","tin:bad":"you opened a tin that wasn't yours",
}
const EARNS := {"fox:good":"three_legs","voice:good":"one_light","tin:good":"kept_dry"}

func finish(id: String, how: String) -> void:
	var key := id+":"+how
	if SAID.has(key): s.note_turn(h.day,SAID[key],3.0)
	if EARNS.has(key) and not h.night: s.ach(EARNS[key])
	live.erase(id)
	ended[id] = how
	sync()

func part(id: String) -> int: return int(live[id].part) if live.has(id) else 0

func show(title: String, body: String, look = null, fov := 40.0) -> void:
	s.result_title = title
	s.show_card(title,body)
	if look != null and not s.no_cues and h.get("pov") != null: h.pov.peer(look,fov,2.0)

func option(label: String, win: Callable, cost := {}, more := {}) -> void:
	var d := {"label":label,"win":win,"no_home":true}
	if not cost.is_empty(): d["cost"] = cost
	d.merge(more)
	s.add_choice(d)

func work(label: String, daylight: int, win: Callable, cost := {}) -> void:
	var d := {"label":label,"energy":daylight,"no_home":true,"win":func(_n): return win.call()}
	if not cost.is_empty(): d["cost"] = cost
	s.jobs.job(d)

# Two things worth having, by name, so the answer can say what you got.
const NAMES := {"food":"food","water":"water","bandages":"bandages","batteries":"batteries","medicine":"medicine","tape":"tape","matches":"matches","blankets":"a blanket","scrap":"scrap"}
func get_two(first: String, n: int, second: String, m: int) -> String:
	var got := []
	for one in [[first,n],[second,m]]:
		var k: int = s.give(one[0],one[1])
		if k > 0: got.append("%s +%d" % [str(NAMES[one[0]]).capitalize(),k])
	return ", ".join(got)+"." if not got.is_empty() else "You had no room for any of it."

func harm(n: int) -> void:
	h.health = maxi(1,h.health-n)
	h.update_status()

# ------------------------------------------------------------------ the fox

func fox_picture(clip: String) -> void:
	s.card_animal("fox",clip)

func fox_1(_p: String) -> void:
	show("A fox","A thin fox stands by the step. One of its paws is hurt. It sees you, but it doesn't run away.")
	fox_picture("Sit")
	option("Put down some food",func():
		s.change_mood(4)
		on("fox","fed")
		return "The fox waits until you are inside again. Then it eats all of it.",{"food":1})
	option("Throw a stone",func():
		on("fox","chased")
		return "You hit the fox. It screams and limps away.")
	option("Close the door",func():
		on("fox","left")
		return "When you look out again, the fox has limped away.")

func fox_2(p: String) -> void:
	if p == "fed":
		show("The fox","The same fox has followed you all the way here. Its paw is better now.")
		fox_picture("Sit")
		option("Feed it again",func():
			s.change_mood(4)
			on("fox","friend")
			return "The fox eats, and this time it comes a little closer.",{"food":1})
		option("Not today",func():
			on("fox","fed")
			return "The fox sees that you have no food for it, and leaves.")
		return
	show("The fox","The fox is dragging a hare across the clearing. The hare is almost too heavy for it.")
	fox_picture("Walk")
	option("Take the hare",func():
		s.give("raw_meat",1)
		on("fox","robbed")
		return "The fox lets go of the hare and watches you carry it inside.")
	option("Let it have it",func():
		on("fox","friend" if p == "left" else "chased")
		return "The fox drags the hare in under the trees and eats.")

func fox_3(p: String) -> void:
	match p:
		"friend":
			show("The fox","You hear scratching at the door. The fox is outside. It walks a little way, stops and looks back, as if you should follow.")
			fox_picture("Look")
			work("Follow it",1,func():
				finish("fox","good")
				s.change_mood(6)
				return "The fox leads you to supplies a hunter hid under a fallen tree. "+get_two("food",3,"matches",2))
			option("Stay inside",func():
				finish("fox","good")
				return "The fox waits for a while. Then it walks away.")
		"fed":
			show("The fox","There is a dead hare on the step. The fox has brought it for you.")
			option("Take it in",func():
				s.give("raw_meat",2)
				s.change_mood(4)
				finish("fox","good")
				return "You take the hare inside. You can't see the fox, but you say thank you.")
			option("Leave it for the fox",func():
				finish("fox","good")
				s.change_mood(5)
				return "In the evening the hare is gone, and so are the fox's tracks.")
		_:
			var lost: int = -s.give("food",-mini(2,h.food))
			show("The fox","The hatch by the step is open, and there are paw prints on the floor. The fox you hurt has been inside.")
			option("Clean up",func():
				finish("fox","bad")
				s.change_mood(-3)
				return ("The fox has stolen food. Food -%d." % lost) if lost > 0 else "The fox looked everywhere, but there was no food to steal.")
			option("Nail the hatch shut",func():
				finish("fox","bad")
				s.jobs.wear = maxi(0,s.jobs.wear-2)
				return "You nail the hatch shut. The fox can't get in again."+((" Food -%d." % lost) if lost > 0 else ""),{"scrap":1})

# ------------------------------------------------------------ the small cut

func nail_1(_p: String) -> void:
	show("A small cut","Last night you cut your hand, probably on a nail. It is only a small cut, but small cuts can get infected.")
	option("Clean it and wrap it",func():
		finish("nail","good")
		return "You clean the cut and put a bandage on it. It will heal in a few days.",{"bandages":1})
	option("Burn it clean",func():
		harm(3)
		on("nail","burned")
		return "You burn the cut clean with a hot knife. It hurts a lot, but it won't get infected.",{"matches":1})
	option("It's nothing",func():
		on("nail","left",2)
		return "You wipe the blood off on your jeans and forget about it.")

func nail_2(p: String) -> void:
	if p == "burned":
		show("Your hand","The burn on your hand is healing. It isn't infected.")
		option("Leave it alone",func():
			finish("nail","good")
			return "You will have a scar, but nothing worse.")
		return
	show("Your hand","You wake up because your hand hurts. The cut is infected. The skin is hot, and you can't close your fist.")
	option("Take the pills",func():
		finish("nail","good")
		return "The pills work. In the evening you can bend your fingers again.",{"medicine":1})
	if h.owns("Pocketknife"):
		option("Cut it open",func():
			harm(6)
			if s.roll(75):
				finish("nail","good")
				return "You cut the wound open and find a splinter of rust. Now it can heal."
			on("nail","bad",2)
			return "You cut the wound open, but you find nothing, and now it is bigger.")
	option("Wait and see",func():
		on("nail","bad",2)
		return "You do nothing and hope that it gets better by itself.")

func nail_3(_p: String) -> void:
	show("Your hand","The infection has spread. A red line goes from your hand all the way up to your elbow. This can kill you.")
	option("Everything in the first aid kit",func():
		harm(4)
		finish("nail","good")
		return "You use everything in the first aid kit. In the evening the red line has stopped growing.",{"medkit":1})
	option("Two of the pills",func():
		harm(7)
		finish("nail","good")
		return "You have a fever all night. In the morning the red line is getting smaller.",{"medicine":2})
	option("Sweat it out",func():
		harm(rng.randi_range(18,26))
		s.mood = maxi(0,s.mood-6)
		h.energy = maxi(1,h.energy-3)
		h.update_status()
		finish("nail","bad")
		return "The fever knocks you out for half the day. You wake up on the floor by the water jug, very weak.")

# --------------------------------------------------------------- the ceiling

func leak_1(_p: String) -> void:
	sync()
	show("A stain","There is a wet, brown spot on the ceiling over the bench. The roof has started to leak.",Vector3(-0.75,2.7,-1.9),36.0)
	option("Tape over it",func():
		finish("leak","good")
		return "You put tape over the spot. It is ugly, but it stops the leak.",{"tape":1})
	if h.owns("Bucket"):
		option("Put the bucket under it",func():
			on("leak","bucket")
			return "You put the bucket under the spot. It catches the drops, but the roof still leaks.")
	option("Leave it",func():
		on("leak","left")
		return "You leave the spot alone. You have bigger problems.")

func leak_2(p: String) -> void:
	sync()
	if p == "bucket":
		show("The drip","The roof drips faster now. The bucket is almost full, and the wet spot is bigger.",Vector3(-0.75,2.7,-1.9),36.0)
	else:
		show("The stain","The ceiling is beginning to rot from the leak, and the cushions are wet.",Vector3(-0.75,2.7,-1.9),36.0)
	work("Get up on the roof and seal it",1,func():
		finish("leak","good")
		var more := ""
		if p == "bucket": more = " The bucket is full of clean rainwater. Water +%d." % s.give("water",3)
		return "You find a long crack in the roof and seal it. The leak is gone."+more,{"scrap":1})
	option("Tape over it",func():
		if s.roll(55):
			finish("leak","good")
			return "You use most of the tape. It holds for now."
		on("leak","left",2)
		return "The tape won't stick to the wet wood. The roof still leaks.",{"tape":1})
	option("Leave it",func():
		on("leak","left",2)
		return "You move the cushions away from the drip. The roof still leaks.")

func leak_3(_p: String) -> void:
	h.sound.yours("creak",-3.0,0.6)
	s.jobs.wear = mini(100,s.jobs.wear+14)
	s.warmth = maxi(0,s.warmth-18)
	sync()
	show("The ceiling","Part of the ceiling fell down in the night. There is a hole in the roof, and it lets in the rain and the cold.",Vector3(-0.75,2.7,-1.9),40.0)
	work("Board it up",2,func():
		s.jobs.wear = maxi(0,s.jobs.wear-8)
		finish("leak","bad")
		return "You spend most of the day putting boards over the hole. It is ugly, but it keeps the rain out.",{"scrap":2})
	option("Stuff a blanket in it",func():
		finish("leak","bad")
		return "You push a blanket into the hole. It keeps out the worst, but the blanket is ruined.",{"blankets":1})
	option("Live with it",func():
		s.jobs.wear = mini(100,s.jobs.wear+6)
		s.change_mood(-6)
		finish("leak","bad")
		return "You leave the hole as it is. It will be cold, and at night you can hear the dead outside.")

# ------------------------------------------------------- the man on the radio

func voice_1(_p: String) -> void:
	show("The radio","\"If you are on Highway 71, leave a light in your window tonight,\" a man says on the radio. \"I'm on a hill. I only want to count who is still alive.\"",DIAL,32.0)
	option("Leave a light on",func():
		s.change_mood(3)
		on("voice","lit",2)
		return "You put a light in the rear window. The man on the hill can see it, but others can see it too.",{"batteries":1})
	option("Stay dark",func():
		on("voice","dark",2)
		return "You leave the window dark. You don't trust a man who wants to know where everybody is.")

func voice_2(p: String) -> void:
	if p == "dark":
		show("The radio","\"I haven't seen one light on 71 for four nights,\" says the man on the radio. He sounds sad.",DIAL,32.0)
		option("Leave a light on tonight",func():
			s.change_mood(3)
			on("voice","late",2)
			return "You leave a light in the window for him tonight.",{"batteries":1})
		option("Turn it off",func():
			on("voice","dark",2)
			return "You turn the radio off. He won't know that you are here.")
		return
	show("The radio","\"Somebody on 71 left a light on!\" says the man on the radio. \"Blink tonight, once for each of you, and I'll leave food for you by the road.\"",DIAL,32.0)
	var n: int = 1 + (0 if s.passenger.is_empty() or s.away() else 1)
	option("Blink it %s" % ("once" if n == 1 else "twice"),func():
		on("voice","true",2)
		return "You blink the light. High up on a hill another light answers.")
	option("Blink it five times",func():
		on("voice","lied",2)
		return "You lie and blink five times. High up on a hill a light answers, five times.")
	option("Leave it dark",func():
		on("voice","gone",2)
		return "You don't answer. He asks two more times, and then he plays some music.")

func voice_3(p: String) -> void:
	match p:
		"true":
			show("The box","There is a box by the road. On the lid it says: FOR THE LIGHT ON 71. The man on the radio kept his promise.")
			option("Take it in",func():
				s.change_mood(7)
				finish("voice","good")
				return "You carry the box inside and open it. "+get_two("food",2,"batteries",2))
		"lied":
			show("The box","There are two boxes by the road. FOR THE FIVE OF YOU, it says. On the radio the man says that he has almost no food left himself.")
			option("Take both",func():
				s.change_mood(-7)
				finish("voice","bad")
				return "You take both boxes. In the evening there is nobody on the radio any more. "+get_two("food",5,"medicine",1))
			option("Take one",func():
				s.change_mood(3)
				finish("voice","good")
				return "You take one box and leave the other for somebody who needs it. "+get_two("food",2,"medicine",1))
		"late","gone":
			show("The radio","\"My batteries are almost empty,\" says the man on the radio. \"This is the last time you hear from me. It was good to see your light.\"",DIAL,32.0)
			option("Listen to the end",func():
				s.change_mood(4 if p == "late" else -3)
				finish("voice","good" if p == "late" else "bad")
				return "He says good night to every road he can see from his hill. Then the radio is silent.")
		_:
			show("The radio","The radio station is still on, but the man doesn't talk any more. You only hear a chair creaking, back and forth.",DIAL,32.0)
			option("Turn it off",func():
				s.change_mood(-6)
				finish("voice","bad")
				return "You understand that he is one of the dead now. You turn the radio off.")

# ----------------------------------------------------------- out of petrol

func car_1(_p: String) -> void:
	var p := who("car")
	show("Out of gas","A car blocks the road, and it has no gas. \"My brother is hurt,\" the driver says. \"I only need enough gas to get to him.\"")
	s.card_person(p)
	var b = s.add_choice({"label":"Give some of your fuel","no_home":true,"win":func():
		s.jobs.add_fuel(-12)
		s.change_mood(4)
		on("car","fuel")
		return "You give them some of your fuel. The car starts, and they drive off to help their brother."})
	if b is Button and s.jobs.fuel < 24:
		b.disabled = true
		b.text = "Give some of your fuel  · you need it yourself"
	option("Give them a bandage",func():
		s.change_mood(2)
		on("car","bandage")
		return "They take the bandage and start to walk towards their brother.",{"bandages":1})
	option("Say you have nothing",func():
		s.change_mood(-3)
		on("car","nothing")
		return "They look past you at your full shelves. They can see that you are lying.")

func car_2(p: String) -> void:
	if p == "nothing":
		show("The same car","You find the car of the person who needed gas. It is in the ditch, and there is nobody in it.")
		work("Look through it",1,func():
			on("car","looted")
			return "Under the seat you find what they had saved for their brother. "+get_two("medicine",1,"food",1))
		option("Leave it",func():
			on("car","nothing")
			return "You close the door of the car and leave it alone.")
		return
	show("A note","A page under your wiper, weighed down with a wheel nut. \"HE'S ALIVE. DON'T TAKE THE ROAD PAST THE MILL. THEY SLEEP IN IT.\"")
	option("Believe it",func():
		if s.horde.active: s.horde.dist = mini(6,int(s.horde.dist)+1)
		on("car",p)
		return "You stay away from the mill. Later you hear the dead, far away, down that road. The warning was true.")
	option("Go and see the mill for yourself",func():
		harm(9)
		on("car",p)
		return "You go to the mill, and it is full of the dead. You barely get away.")

func car_3(p: String) -> void:
	var one := who("car")
	if p in ["fuel","bandage"]:
		show("Two of them","The person you helped with gas knocks on the door. \"This is my brother,\" they say. He has his arm in a sling.")
		s.card_person(one)
		option("Say hello to him",func():
			s.change_mood(8)
			finish("car","good")
			if p == "fuel":
				var got: int = s.jobs.add_fuel(20)
				return "\"You helped us, so now we help you,\" they say, and give you a can of gas. %s" % ("It is more than you gave them." if got > 0 else "Your tank is already full, so you all just stand there laughing.")
			return "He shows you his arm with the bandage you gave him. "+get_two("food",2,"tape",1))
		return
	show("A face you know","The person you wouldn't help is sitting on your step. \"My brother is dead,\" they say. \"You had plenty. I saw it.\"")
	s.card_person(one)
	option("Say you're sorry",func():
		s.change_mood(-4)
		finish("car","bad")
		return "\"I know,\" they say. They sit there until it gets light, and then they leave.")
	option("Give them food for the road",func():
		s.change_mood(1)
		finish("car","good")
		return "They take the food and eat without a word. Then they leave.",{"food":2})
	option("Shut the door",func():
		s.jobs.wear = mini(100,s.jobs.wear+10)
		s.jobs.add_fuel(-10)
		finish("car","bad")
		return "You shut the door. Later you smell gas. They have cut a hole in your fuel tank.")

# ---------------------------------------------------------------- the tin

func tin_1(_p: String) -> void:
	sync()
	show("A cookie tin","Somebody has left a cookie tin on your step. On the lid it says: NOT YOURS. PLEASE KEEP IT DRY.",LID,34.0)
	option("Keep it dry",func():
		on("tin","kept")
		return "You put the tin on the dashboard, where it stays dry.")
	option("Open it",func():
		on("tin","opened")
		return "You open the tin. There are old photographs, a child's tooth, a wedding ring and %s" % get_two("batteries",2,"medicine",1))
	option("Leave it on the step",func():
		finish("tin","left")
		return "You leave the tin on the step. It isn't your problem.")

func tin_2(p: String) -> void:
	sync()
	if p == "opened":
		show("The tin","You look at the photographs from the tin. One person has been cut out of all of them.",LID,34.0)
		option("Put everything back",func():
			var paid := {"batteries":mini(2,h.batteries)}
			s.pay(paid)
			on("tin","mended")
			return "You put everything back and tie the string again.")
		option("Close the lid",func():
			on("tin","opened")
			return "You close the tin and put something heavy on top of it.")
		return
	show("The tin","There is a ticking sound from the tin. It wasn't there yesterday.",LID,28.0)
	option("Leave it alone",func():
		on("tin","kept")
		return "You leave the tin alone. In the evening the ticking has stopped.")
	option("Open it",func():
		on("tin","peeked")
		return "You open the tin. It is only an old watch, together with a ring and some photographs. You close it again.")
	option("Put it outside",func():
		finish("tin","left")
		return "You put the tin on a stump outside and close the door.")

func tin_3(p: String) -> void:
	var one := who("tin")
	sync()
	show("The owner","Somebody with a pair of scissors knocks on the door. \"I left a tin with you,\" they say. \"You looked like someone who would keep it dry.\"")
	s.card_person(one)
	option("Give it to them",func():
		if p in ["kept","mended"]:
			s.change_mood(6)
			finish("tin","good")
			return "They can see that you never opened it. \"Then this is for you,\" they say. "+get_two("medicine",2,"food",2)
		finish("tin","good" if p == "peeked" else "bad")
		if p == "peeked":
			s.change_mood(1)
			return "They can see that you opened it. \"I would have looked too,\" they say. "+get_two("food",1,"matches",1)
		s.change_mood(-5)
		return "They open the tin and see that something is missing. They look at you and leave without a word.")
	option("Say you never saw it",func():
		finish("tin","bad")
		s.change_mood(-3)
		s.jobs.wear = mini(100,s.jobs.wear+8)
		return "They know that you are lying. In the morning somebody has cut your seat covers to pieces with scissors.")
	option("Ask who they cut out",func():
		finish("tin","good" if p in ["kept","mended"] else "bad")
		s.change_mood(-2 if p in ["kept","mended"] else -6)
		s.ach("cut_out")
		return "\"Me,\" they say, and take the tin.")

# ------------------------------------------------ what stands in the camper

func sync() -> void:
	if h == null or h.get("world") == null or DisplayServer.get_name() == "headless": return
	if things != null and is_instance_valid(things): things.queue_free()
	things = Node3D.new()
	h.world.add_child(things)
	if live.has("leak") or ended.get("leak","") != "": stain()
	if live.has("tin"): tin()

func stain() -> void:
	var how: String = ended.get("leak","")
	var at := Vector3(-0.75,2.771,-1.9)
	var size: float = 0.52+0.22*float(part("leak"))
	if how == "good": size = 0.66
	elif how == "bad": size = 1.0
	var im := Image.create(48,48,false,Image.FORMAT_RGBA8)
	var n := FastNoiseLite.new()
	n.seed = 7
	n.frequency = 0.07
	for y in 48:
		for x in 48:
			var r: float = Vector2(x-23.5,y-23.5).length()/23.5+n.get_noise_2d(x,y)*0.32
			if r > 0.94: continue
			var ring: float = smoothstep(0.62,0.90,r)
			im.set_pixel(x,y,Color(0.27-0.07*ring,0.18-0.05*ring,0.09,0.42+0.45*ring))
	flat(ImageTexture.create_from_image(im),Vector2(size,size*0.8),at)
	if how == "good":
		for k in 3: strip(at+Vector3(0,-0.004-0.001*k,(k-1)*0.17),Vector2(size*1.1,0.15),Color("8d8f8c"),4.0*(k-1))
	elif how == "bad":
		for k in 3: strip(at+Vector3(0,-0.012-0.002*k,(k-1)*0.20),Vector2(size*1.25,0.17),Color("6b4c31"),3.0*(k-1))
	elif part("leak") >= 3: strip(at+Vector3(0.05,-0.005,0),Vector2(0.55,0.34),Color("10141a"),14.0)

func flat(tex: Texture2D, size: Vector2, at: Vector3) -> void:
	var q := MeshInstance3D.new()
	var m := QuadMesh.new()
	m.size = size
	q.mesh = m
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = tex
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	mat.roughness = 1.0
	q.material_override = mat
	things.add_child(q)
	q.position = at
	q.rotation_degrees.x = 90

func strip(at: Vector3, size: Vector2, colour: Color, turn: float) -> void:
	var q := MeshInstance3D.new()
	var m := BoxMesh.new()
	m.size = Vector3(size.x,0.008,size.y)
	q.mesh = m
	var mat := StandardMaterial3D.new()
	mat.albedo_color = colour
	mat.roughness = 0.95
	q.material_override = mat
	things.add_child(q)
	q.position = at
	q.rotation_degrees.y = turn

func tin() -> void:
	var box := Node3D.new()
	things.add_child(box)
	box.position = LID
	box.rotation_degrees.y = 162
	var parts := [[Vector3(0.24,0.10,0.17),Vector3(0,0.05,0),"5d3a35"],[Vector3(0.25,0.025,0.18),Vector3(0,0.108,0),"77504a"],
		[Vector3(0.17,0.003,0.10),Vector3(0,0.122,0),"c9bd9c"],[Vector3(0.256,0.128,0.007),Vector3(0,0.062,0.02),"b7a27a"],[Vector3(0.007,0.128,0.186),Vector3(0.03,0.062,0),"b7a27a"]]
	for one in parts:
		var q := MeshInstance3D.new()
		var m := BoxMesh.new()
		m.size = one[0]
		q.mesh = m
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(one[2])
		mat.roughness = 0.7
		q.material_override = mat
		box.add_child(q)
		q.position = one[1]
