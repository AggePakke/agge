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
	show("A fox","A fox by the step, thin, one paw held off the ground. It has seen you. It doesn't run.")
	fox_picture("Sit")
	option("Put down some food",func():
		s.change_mood(4)
		on("fox","fed")
		return "It waits until you are back inside. Then it eats like something that has forgotten how.",{"food":1})
	option("Throw a stone",func():
		on("fox","chased")
		return "You hit it. It makes a sound you'll hear again later.")
	option("Close the door",func():
		on("fox","left")
		return "When you look again there's nothing there but three prints and a drag.")

func fox_2(p: String) -> void:
	if p == "fed":
		show("The fox","It has found you again, a whole drive further on. It sits where the gravel ends, with all four paws down.")
		fox_picture("Sit")
		option("Feed it again",func():
			s.change_mood(4)
			on("fox","friend")
			return "It comes half a step closer than last time. That's all you're getting.",{"food":1})
		option("Not today",func():
			on("fox","fed")
			return "It looks at your hands, and then at the door, and then it goes.")
		return
	show("The fox","The fox is dragging a hare across the clearing. It's nearly too much for three legs.")
	fox_picture("Walk")
	option("Take the hare",func():
		s.give("raw_meat",1)
		on("fox","robbed")
		return "It lets go before you get there. It doesn't go far. It watches you carry it in.")
	option("Let it have it",func():
		on("fox","friend" if p == "left" else "chased")
		return "It gets the hare under the trees on the third try.")

func fox_3(p: String) -> void:
	match p:
		"friend":
			show("The fox","Scratching at the step, before light. When you open, the fox walks ten metres, stops, and looks back at you.")
			fox_picture("Look")
			work("Follow it",1,func():
				finish("fox","good")
				s.change_mood(6)
				return "Under a fallen spruce there's a hunter's cache nobody came back for. "+get_two("food",3,"matches",2))
			option("Stay inside",func():
				finish("fox","good")
				return "It waits for a while. Then it goes the way it was going to go anyway.")
		"fed":
			show("The fox","There's a hare on the step, laid straight, as if somebody had put it there with care.")
			option("Take it in",func():
				s.give("raw_meat",2)
				s.change_mood(4)
				finish("fox","good")
				return "You look for the fox. You don't see it, and you say thank you anyway.")
			option("Leave it for the fox",func():
				finish("fox","good")
				s.change_mood(5)
				return "In the evening it's gone. So are the tracks.")
		_:
			var lost: int = -s.give("food",-mini(2,h.food))
			show("The fox","The hatch by the step stands open. Teeth marks in the frame, and prints all over the floor. Three paws.")
			option("Clean up",func():
				finish("fox","bad")
				s.change_mood(-3)
				return ("It only took the food. Food -%d." % lost) if lost > 0 else "There was nothing to take. It had a good look, though.")
			option("Nail the hatch shut",func():
				finish("fox","bad")
				s.jobs.wear = maxi(0,s.jobs.wear-2)
				return "It holds. You find one red hair on the frame."+((" Food -%d." % lost) if lost > 0 else ""),{"scrap":1})

# ------------------------------------------------------------ the small cut

func nail_1(_p: String) -> void:
	show("A small cut","Something in the dark went into your palm last night. A nail, you think. It hardly bled.")
	option("Clean it and wrap it",func():
		finish("nail","good")
		return "It stings, and then it stops. Three days from now you'll have forgotten it.",{"bandages":1})
	option("Burn it clean",func():
		harm(3)
		on("nail","burned")
		return "You bite on your sleeve. It smells of supper.",{"matches":1})
	option("It's nothing",func():
		on("nail","left",2)
		return "You wipe it on your trousers.")

func nail_2(p: String) -> void:
	if p == "burned":
		show("Your hand","The burn has gone hard and yellow round the edge. Under it, it's quiet.")
		option("Leave it alone",func():
			finish("nail","good")
			return "It'll be a mark, and that's all it'll be.")
		return
	show("Your hand","You wake because it's beating. The skin round the cut is tight and hot, and you can't close your fist.")
	option("Take the pills",func():
		finish("nail","good")
		return "By evening you can bend your fingers again.",{"medicine":1})
	if h.owns("Pocketknife"):
		option("Cut it open",func():
			harm(6)
			if s.roll(75):
				finish("nail","good")
				return "A splinter of rust the length of a fingernail. After that it's only a hole."
			on("nail","bad",2)
			return "You can't find it. You stop when you can't see for water in your eyes.")
	option("Wait and see",func():
		on("nail","bad",2)
		return "You keep it above your heart. You read that somewhere.")

func nail_3(_p: String) -> void:
	show("Your hand","There's a red line from your palm to the inside of your elbow. Yesterday it stopped at the wrist.")
	option("Everything in the first aid kit",func():
		harm(4)
		finish("nail","good")
		return "You draw a ring round the end of the line with a pen. In the evening it's still inside the ring.",{"medkit":1})
	option("Two of the pills",func():
		harm(7)
		finish("nail","good")
		return "You shake for a night. In the morning the line is paler.",{"medicine":2})
	option("Sweat it out",func():
		harm(rng.randi_range(18,26))
		s.mood = maxi(0,s.mood-6)
		h.energy = maxi(1,h.energy-3)
		h.update_status()
		finish("nail","bad")
		return "You lose half the day. When it lets go you're lying on the floor by the water jug, and you don't know how you got there.")

# --------------------------------------------------------------- the ceiling

func leak_1(_p: String) -> void:
	sync()
	show("A stain","A brown ring on the ceiling over the bench. It wasn't there yesterday. It's cold when you touch it.",Vector3(-0.75,2.7,-1.9),36.0)
	option("Tape over it",func():
		finish("leak","good")
		return "It's ugly, and it's dry.",{"tape":1})
	if h.owns("Bucket"):
		option("Put the bucket under it",func():
			on("leak","bucket")
			return "One drop. You count to nineteen. One drop.")
	option("Leave it",func():
		on("leak","left")
		return "It's a stain. There are worse stains.")

func leak_2(p: String) -> void:
	sync()
	if p == "bucket":
		show("The drip","You count to four now. The bucket's nearly full, and the ring has grown a second ring.",Vector3(-0.75,2.7,-1.9),36.0)
	else:
		show("The stain","The panel has started to sag. There's something black in the seam, and the cushions smell of cellar.",Vector3(-0.75,2.7,-1.9),36.0)
	work("Get up on the roof and seal it",1,func():
		finish("leak","good")
		var more := ""
		if p == "bucket": more = " And there's the bucket. Water +%d." % s.give("water",3)
		return "A split seam, as long as your foot. It takes the whole of your patience."+more,{"scrap":1})
	option("Tape over it",func():
		if s.roll(55):
			finish("leak","good")
			return "It takes most of the roll. It holds, for now, and for now is what there is."
		on("leak","left",2)
		return "The tape won't grip on wet wood. You press on it for a long time.",{"tape":1})
	option("Leave it",func():
		on("leak","left",2)
		return "You move the cushions to the other side.")

func leak_3(_p: String) -> void:
	h.sound.yours("creak",-3.0,0.6)
	s.jobs.wear = mini(100,s.jobs.wear+14)
	s.warmth = maxi(0,s.warmth-18)
	sync()
	show("The ceiling","It came down in the night. Not all of it. There's sky where the ring was, and wet wool on the bench.",Vector3(-0.75,2.7,-1.9),40.0)
	work("Board it up",2,func():
		s.jobs.wear = maxi(0,s.jobs.wear-8)
		finish("leak","bad")
		return "It takes the best of the day, and it'll never look like it did.",{"scrap":2})
	option("Stuff a blanket in it",func():
		finish("leak","bad")
		return "It's a good blanket. It was.",{"blankets":1})
	option("Live with it",func():
		s.jobs.wear = mini(100,s.jobs.wear+6)
		s.change_mood(-6)
		finish("leak","bad")
		return "At night you can hear them better.")

# ------------------------------------------------------- the man on the radio

func voice_1(_p: String) -> void:
	show("The radio","\"If you're on 71, leave a light in your window tonight,\" a man says. \"I'm up high. I'm only counting.\"",DIAL,32.0)
	option("Leave a light on",func():
		s.change_mood(3)
		on("voice","lit",2)
		return "You put it in the rear window and pull the curtain to on both sides of it.",{"batteries":1})
	option("Stay dark",func():
		on("voice","dark",2)
		return "So he can see the road. So he can see who has what.")

func voice_2(p: String) -> void:
	if p == "dark":
		show("The radio","\"Nothing on 71,\" he says. \"Four nights now.\" You can hear him put something down on a table.",DIAL,32.0)
		option("Leave a light on tonight",func():
			s.change_mood(3)
			on("voice","late",2)
			return "It's only a light. It's only one night.",{"batteries":1})
		option("Turn it off",func():
			on("voice","dark",2)
			return "You turn it off before he can say good night.")
		return
	show("The radio","\"Somebody on 71 left a light on.\" He laughs. \"Blink it tonight. Once for each of you. I've got food I can leave.\"",DIAL,32.0)
	var n: int = 1 + (0 if s.passenger.is_empty() or s.away() else 1)
	option("Blink it %s" % ("once" if n == 1 else "twice"),func():
		on("voice","true",2)
		return "Far up, on something you'd taken for a star, a light answers.")
	option("Blink it five times",func():
		on("voice","lied",2)
		return "It takes a while before he answers. Five, slowly, as if he's writing it down.")
	option("Leave it dark",func():
		on("voice","gone",2)
		return "He asks twice more. Then he plays a bit of music.")

func voice_3(p: String) -> void:
	match p:
		"true":
			show("The box","A crate by the road, under a lamp that's still warm. On the lid, in chalk: FOR THE LIGHT ON 71.")
			option("Take it in",func():
				s.change_mood(7)
				finish("voice","good")
				return "He has packed it as if it were going in the post. "+get_two("food",2,"batteries",2))
		"lied":
			show("The box","Two crates by the road, under a lamp. FOR THE FIVE OF YOU. On the radio he says he's down to tins of peas himself.")
			option("Take both",func():
				s.change_mood(-7)
				finish("voice","bad")
				return "It's more than you can eat in a week. The station's gone by evening. "+get_two("food",5,"medicine",1))
			option("Take one",func():
				s.change_mood(3)
				finish("voice","good")
				return "You rub out FIVE with your sleeve. "+get_two("food",2,"medicine",1))
		"late","gone":
			show("The radio","\"That's all from me,\" he says. \"The batteries go to the fridge now. Whoever you were: it was good to see you.\"",DIAL,32.0)
			option("Listen to the end",func():
				s.change_mood(4 if p == "late" else -3)
				finish("voice","good" if p == "late" else "bad")
				return "He says the names of the roads, one after the other, from the top. Then it's only air.")
		_:
			show("The radio","The station's still on. Nobody's talking. A chair creaks, slowly, back and forth, for as long as you listen.",DIAL,32.0)
			option("Turn it off",func():
				s.change_mood(-6)
				finish("voice","bad")
				return "You know what it is after a while. You keep the lights off that night too.")

# ----------------------------------------------------------- out of petrol

func car_1(_p: String) -> void:
	var p := who("car")
	show("Out of petrol","A car across the road, bonnet up. \"My brother's at the next crossing, and he's hurt. I only need enough to get there.\"")
	s.card_person(p)
	var b = s.add_choice({"label":"Give some of your fuel","no_home":true,"win":func():
		s.jobs.add_fuel(-12)
		s.change_mood(4)
		on("car","fuel")
		return "The engine catches on the fourth try. They forget to close the bonnet."})
	if b is Button and s.jobs.fuel < 24:
		b.disabled = true
		b.text = "Give some of your fuel  · you need it yourself"
	option("Give them a bandage",func():
		s.change_mood(2)
		on("car","bandage")
		return "They look at it, and at the road, and start to walk.",{"bandages":1})
	option("Say you have nothing",func():
		s.change_mood(-3)
		on("car","nothing")
		return "They look past you, at the shelves. \"No,\" they say. \"I can see that.\"")

func car_2(p: String) -> void:
	if p == "nothing":
		show("The same car","The same car, in the ditch, both doors open. Nobody in it. A coat on the back seat, folded.")
		work("Look through it",1,func():
			on("car","looted")
			return "Under the seat, what they were saving for the brother. "+get_two("medicine",1,"food",1))
		option("Leave it",func():
			on("car","nothing")
			return "You close one of the doors. You don't know why only one.")
		return
	show("A note","A page under your wiper, weighed down with a wheel nut. \"HE'S ALIVE. DON'T TAKE THE ROAD PAST THE MILL. THEY SLEEP IN IT.\"")
	option("Believe it",func():
		if s.horde.active: s.horde.dist = mini(6,int(s.horde.dist)+1)
		on("car",p)
		return "You go round. It costs you an hour, and in that hour you hear them, a long way off to the left.")
	option("Drive the way you were going",func():
		harm(5)
		s.jobs.wear = mini(100,s.jobs.wear+6)
		on("car",p)
		return "They were sleeping in it. You find out how fast this thing goes.")

func car_3(p: String) -> void:
	var one := who("car")
	if p in ["fuel","bandage"]:
		show("Two of them","A knock, three short. \"This is my brother,\" they say. He's leaning on the car behind them with his arm in a sling.")
		s.card_person(one)
		option("Say hello to him",func():
			s.change_mood(8)
			finish("car","good")
			if p == "fuel":
				var got: int = s.jobs.add_fuel(20)
				return "They've brought a can. \"We don't like owing.\" %s" % ("It's more than you gave." if got > 0 else "Your tank won't take it, so you all just stand there laughing.")
			return "He holds up the arm so you can see what you gave him. "+get_two("food",2,"tape",1))
		return
	show("A face you know","They're sitting on your step when you open. No car. No brother. \"You had plenty,\" they say. \"I counted.\"")
	s.card_person(one)
	option("Say you're sorry",func():
		s.change_mood(-4)
		finish("car","bad")
		return "\"I know,\" they say. They stay there until it gets light, and then they walk back the way you came.")
	option("Give them food for the road",func():
		s.change_mood(1)
		finish("car","good")
		return "They eat one of the tins right there, with their fingers, looking at you.",{"food":2})
	option("Shut the door",func():
		s.jobs.wear = mini(100,s.jobs.wear+10)
		s.jobs.add_fuel(-10)
		finish("car","bad")
		return "You hear them walk round the camper once. In the afternoon you smell the petrol.")

# ---------------------------------------------------------------- the tin

func tin_1(_p: String) -> void:
	sync()
	show("A biscuit tin","A biscuit tin on your step, tied with string. On the lid: NOT YOURS. PLEASE KEEP IT DRY. Something slides when you lift it.",LID,34.0)
	option("Keep it dry",func():
		on("tin","kept")
		return "You put it on the dashboard. You turn it so you can't read the lid.")
	option("Open it",func():
		on("tin","opened")
		return "Photographs. A child's tooth. A wedding ring. And %s" % get_two("batteries",2,"medicine",1))
	option("Leave it on the step",func():
		finish("tin","left")
		return "It's still there when you drive. You see it in the mirror for a long time.")

func tin_2(p: String) -> void:
	sync()
	if p == "opened":
		show("The tin","You've been looking at the photographs. In every one of them somebody has been cut out, neatly, with scissors.",LID,34.0)
		option("Put everything back",func():
			var paid := {"batteries":mini(2,h.batteries)}
			s.pay(paid)
			on("tin","mended")
			return "You tie the string the way it was. Almost the way it was.")
		option("Close the lid",func():
			on("tin","opened")
			return "You put something heavy on it.")
		return
	show("The tin","It's ticking. It wasn't ticking yesterday.",LID,28.0)
	option("Leave it alone",func():
		on("tin","kept")
		return "By evening it has stopped. That's not better.")
	option("Open it",func():
		on("tin","peeked")
		return "A wristwatch, a tooth, a ring and a lot of photographs. The watch runs when it's warm. You tie it up again.")
	option("Put it outside",func():
		finish("tin","left")
		return "You set it on a stump. It's still ticking when you close the door.")

func tin_3(p: String) -> void:
	var one := who("tin")
	sync()
	show("The owner","A knock. \"I left something with you.\" They're holding a pair of scissors. \"You looked like someone who'd keep it dry.\"")
	s.card_person(one)
	option("Give it to them",func():
		if p in ["kept","mended"]:
			s.change_mood(6)
			finish("tin","good")
			return "They feel the knot with one thumb and nod. \"Then this is for you.\" "+get_two("medicine",2,"food",2)
		finish("tin","good" if p == "peeked" else "bad")
		if p == "peeked":
			s.change_mood(1)
			return "They feel the knot. \"You looked,\" they say. \"I would've looked.\" "+get_two("food",1,"matches",1)
		s.change_mood(-5)
		return "They open it on the step and count. They count again. They don't say anything at all, and that's the last you see of them.")
	option("Say you never saw it",func():
		finish("tin","bad")
		s.change_mood(-3)
		s.jobs.wear = mini(100,s.jobs.wear+8)
		return "They look past you, at the dashboard, for quite a while. In the morning every seat cover on that side has been cut. Neatly.")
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
