extends RefCounted
# Still Here v0.98: the same night isn't always the same night.
#
#   more(event)      a third good answer where a night only had one or two. An
#                    answer is a thing in the camper, clicked where it stands.
#   version(event)   the common nights come in several versions. The heading and
#                    the first sound are different, and what works is different
#                    too. Nobody says so; whoever has been here before hears it.
#   fresh(weights)   nothing comes back in the same run until the other nights
#                    of its kind have had their turn.

var s
var h
var used := {}            # event -> how many times this run
var turns := {}           # event -> which version comes next
var now := ""             # "lys:1", for the tests
var forced := -1

func setup(survival) -> void:
	s = survival
	h = survival.h

func reset() -> void:
	used = {}
	turns = {}

func save_data() -> Dictionary: return {"used":used,"turns":turns}
func load_data(d: Dictionary) -> void:
	used = d.get("used",{})
	turns = d.get("turns",{})

# ------------------------------------------------------------- no repeats

const STORY_NIGHTS := ["fred","stille","regn","banken","forvandling","skaenderi"]

func note(event: String) -> void:
	used[event] = int(used.get(event,0))+1

# Quiet nights and bad nights take turns among themselves, so a run doesn't
# get worse just because the kind ones are used up. Ordinary rain may repeat:
# it is how you get water.
func fresh(weights: Dictionary) -> void:
	for calm in [true,false]:
		var kind := []
		var sum := 0
		for k in weights:
			if int(weights[k]) <= 0 or k in STORY_NIGHTS or str(k).begins_with("t_") or (k in s.CALM_EVENTS) != calm: continue
			kind.append(k)
			sum += int(weights[k])
		if kind.size() < 2: continue
		var least := 999
		for k in kind: least = mini(least,int(used.get(k,0)))
		var left := kind.filter(func(k): return int(used.get(k,0)) == least)
		if left.size() == kind.size(): continue
		var got := 0
		for k in left: got += int(weights[k])
		for k in kind:
			if k in left: weights[k] = maxi(1,roundi(float(weights[k])*float(sum)/float(got)))
			else: weights.erase(k)

# ------------------------------------------------------------- small tools

func answer(what: String) -> Dictionary:
	for c in s.live_choices:
		if str(c.get("label","")).containsn(what): return c
	return {}

func tune(what: String, by: int) -> void:
	var c := answer(what)
	if not c.is_empty() and int(c.get("pct",-1)) >= 0: c.pct = clampi(int(c.pct)+by,5,95)

func turn(what: String, pct: int, win = null, lose = null) -> void:
	var c := answer(what)
	if c.is_empty(): return
	if lose != null: c["lose"] = lose
	elif not c.has("lose"): c["lose"] = c.win
	if win != null: c["win"] = win
	c["pct"] = pct

func title(t: String, fx := "", db := -8.0, pitch := 1.0) -> void:
	s.card_title.text = t.to_upper()
	s.result_title = t
	if fx != "" and not s.no_cues and h.sound != null: h.sound.yours(fx,db,pitch)

func with(item: String, label: String, pct: int, win: Callable, lose: Callable) -> void:
	if s.gear.offer(item): s.ev.choice({"label":label,"item":item,"pct":pct,"win":win,"lose":lose})

func spend(cost: Dictionary, label: String, pct: int, win: Callable, lose: Callable) -> void:
	if s.can_pay(cost): s.ev.choice({"label":label,"cost":cost,"pct":pct,"win":win,"lose":lose})

func hurt(a: int, b: int) -> int: return s.ev.hurt(a,b)

# ------------------------------------------------------ one more way out

func more(event: String) -> void:
	match event:
		"lys":
			spend({"blankets":1},"Hang the blanket over the windshield",90,
				func(): return "The people outside think the camper is empty, and after a while they leave. The blanket tore when you took it down.",
				func(): return "The blanket slides down, and they see you. They break in and take %s." % s.ev.lose_random(1))
			with("Walkie-talkie","Call them up",55,
				func(): return "\"There's a person in there,\" somebody says. They leave a bag for you on the step: %s." % s.ev.random_loot(1),
				func():
					s.noise += 1
					return "Nobody answers, but the car stops. They stay outside until morning, and you don't dare to sleep.")
		"raab":
			with("Pot","Beat three times on the pot",70,
				func():
					s.change_mood(4)
					return "You bang on the pot, and the voice follows the sound until it finds the road. Whoever it was is safe now.",
				func():
					s.noise += 1
					return "The voice stops. But something else has heard the pot, and now it is walking this way.")
			with("Flare","Send up a flare",75,
				func():
					s.gear.use_up("Flare")
					s.change_mood(5)
					return "The flare lights up the forest, and somebody waves with both arms. In the morning there is a thank-you gift on the step: %s." % s.ev.random_loot(1),
				func():
					s.gear.use_up("Flare")
					s.noise += 1
					return "The flare lights up the forest. The dead are standing between the trees, and now they know where you are.")
		"skud":
			spend({"blankets":1},"Cover the rear window",93,
				func(): return "Somebody shines a flashlight at the camper, but they see nothing inside and walk on.",
				func(): return "They see the curtain move and smash the window. The glass cuts you. Health -%d." % hurt(3,6))
			with("Binoculars","Find out where it came from",72,
				func():
					s.stop_bonus = 1
					return "Through the binoculars you see two people shooting on the ridge, but not at you. When they leave, they leave a bag behind.",
				func(): return "They see the light in your binoculars and shoot at the camper. You are hit by splinters. Health -%d." % hurt(5,9))
		"radiostemme":
			with("Walkie-talkie","Answer them",58,
				func():
					s.stop_bonus = 1
					s.change_mood(4)
					return "\"You're real,\" the voice says. She reads the last two numbers to you, and now you know where the food is.",
				func():
					s.noise += 1
					return "\"Say where you are,\" the voice says. Behind it somebody laughs. You turn the radio off. It was a trap.")
			with("Radio","Find the same voice on the big radio",66,
				func():
					s.stop_bonus = 1
					return "The voice is clearer on the big radio. You write the numbers down, and now you know where the food is.",
				func(): return "You turn the dial all night, but you don't find the voice again.")
			spend({"batteries":1},"Listen until it's light",82,
				func():
					s.stop_bonus = 1
					return "The message repeats all night. In the end you have all the numbers, and you know where the food is.",
				func(): return "The message repeats all night, but one number is always missing. You can't use it.")
		"vildsvin":
			with("Pot","Bang the pot",72,
				func(): return "The noise scares the boar. It runs off through the bushes.",
				func(): return "The noise makes the boar angry, and it rams the camper. You fall. Health -%d." % hurt(4,8))
			spend({"matches":1},"Hold a burning rag out of the door",80,
				func(): return "The boar is afraid of the fire and runs away.",
				func(): return "The boar attacks the fire, and you are the one holding it. Health -%d." % hurt(5,9))
		"storm":
			spend({"blankets":1},"Stuff a blanket round the hatch",84,
				func(): return "The blanket keeps the hatch tight, and no water gets in.",
				func(): return "The wind pulls the blanket out through the hatch, and the jug falls over. Water %d." % s.give("water",-1))
		"tag":
			spend({"matches":1},"Smoke it off the roof",78,
				func(): return "You hold a smoking rag up under the hatch. Something coughs on the roof, and then it climbs down.",
				func(): return "The smoke only fills the camper. You cough all night, and the thing on the roof stays. Health -%d." % hurt(4,7))
			with("Radio","Turn the radio up",48,
				func(): return "The thing on the roof stands still and listens to the music. When the song ends, it climbs down and leaves.",
				func():
					s.noise += 1
					return "The music calls another one. Now there are two of them on the roof.")
		"under":
			spend({"raw_meat":1},"Throw meat to the trees",88,
				func(): return "The thing under the camper crawls after the meat, and you are left alone.",
				func(): return "Another animal takes the meat. The thing under the floor stays and breaks a water pipe. Water %d." % s.give("water",-2))
		"vindue":
			spend({"raw_meat":1},"Throw raw meat out the door",74,
				func(): return "The face leaves the window to eat the meat, and it doesn't come back.",
				func(): return "It eats the meat and comes back. It breaks the window and claws you before you push it out. Health -%d." % hurt(6,10))
			with("Flare","Hold a flare up to the glass",86,
				func():
					s.gear.use_up("Flare")
					return "The dead can't stand the bright flare. It backs away from the window and disappears.",
				func():
					s.gear.use_up("Flare")
					return "The heat breaks the window, and it gets hold of you. Health -%d." % hurt(8,12))
		"soevnloes":
			with("Notebook","Write it down",88,
				func():
					s.change_mood(5)
					return "You write down everything you are worried about. After that you can sleep.",
				func(): return "You write down everything you are worried about. Reading it only makes it worse.")
			if h.has_cat: s.ev.choice({"label":"Let the cat lie on your chest","pct":80,"win":func():
				s.change_mood(5)
				return "The cat lies on your chest and purrs, and you sleep until it wants breakfast.",
				"lose":func(): return "The cat won't lie still, and it keeps you awake all night."})
		"m_woman2":
			with("Radio","Play her the same song",85,
				func():
					s.change_mood(3)
					return "She puts her hand on the window and listens. When the song is over, she is gone.",
				func(): return "It is the wrong song. She hits the window until it cracks, and the glass cuts you. Health -%d." % hurt(5,9))
			spend({"blankets":1},"Hang a blanket over the glass",76,
				func(): return "You hear her nails on the glass, but she can't see you, and in the end she leaves.",
				func():
					s.change_mood(-5)
					return "In the morning the blanket lies folded on the bench. You didn't do that. She has been inside.")
		"l_ice":
			spend({"matches":1},"Light a match in the window",78,
				func():
					s.change_mood(5)
					return "You hold a match up in the window. Out on the lake the lamps move up and down. They are greeting you.",
				func(): return "All the lamps turn towards your match. You blow it out and don't dare to move until they are gone.")
			with("Walkie-talkie","Ask who's out there",60,
				func(): return "\"The ice is too thin, don't walk on it,\" somebody says. They give you what they can't carry: %s." % s.ev.random_loot(1),
				func():
					s.change_mood(-4)
					return "Nobody answers. One by one, the lamps go out.")
		"l_herd":
			spend({"blankets":1},"Cover the windows and lie down",92,
				func(): return "The dead walk past the camper all night, but none of them know that you are inside.",
				func(): return "The dead lean against the wall until it bends, and a shelf falls on you. Health -%d." % hurt(6,10))

# ----------------------------------------------------------- the versions

const COUNT := {"lys":3,"raab":3,"skud":2,"radiostemme":2,"vildsvin":2,"storm":2,"tag":3,"under":2,"vindue":3,"tyv":2,"bil":2,"roeg":2,"ulv":2,"rotter":2,"hund":2,"vandrere":2}

# They take turns, from a place that is different in every run.
func version(event: String) -> void:
	now = event+":0"
	if not COUNT.has(event): return
	if not turns.has(event): turns[event] = h.rng.randi()%int(COUNT[event])
	var v: int = int(turns[event])%int(COUNT[event])
	turns[event] = v+1
	if forced >= 0: v = forced
	now = "%s:%d" % [event,v]
	match now:
		"lys:1":
			title("A car is honking outside","car_far",-6.0)
			tune("Kill the lights",18)
			turn("Signal",88,func():
				var loot: String = s.ev.random_loot(2)
				s.change_mood(6)
				return "It is a woman with two children, and their car won't start. You help them, and they give you %s." % loot)
			turn("Call them up",92)
		"lys:2":
			title("A car stops outside","door",-14.0,0.8)
			tune("Kill the lights",-22)
			turn("Signal",12,null,func():
				var dmg := hurt(7,11)
				return "They were waiting to see if anybody was here. They break in, kick you and take %s. Health -%d." % [s.ev.lose_random(3),dmg])
			turn("Call them up",15)
		"raab:1":
			title("A voice that knows your name","breath",-5.0,0.8)
			# Nobody out there knows it. Going out is the worst thing you can do.
			tune("Go out",-34)
			turn("whistle",25)
			turn("Stay inside",-1)
			var c := answer("Stay inside")
			if not c.is_empty(): c["win"] = func():
				s.change_mood(-2)
				s.ach("not_my_name")
				return "The voice calls one name after another. Yours was only the first."
		"raab:2":
			title("Two voices in the woods","branch",-6.0)
			tune("Go out",26)
			turn("whistle",90)
		"skud:1":
			title("Shots and people running","step",-3.0,1.2)
			tune("lie flat",-26)
			turn("Find out",88)
		"radiostemme:1":
			title("A child on the radio","m_cry",-16.0)
			# It isn't a child, and it isn't lost.
			turn("Answer them",10)
			turn("Listen until",40,null,func():
				s.change_mood(-7)
				return "Towards morning the child on the radio begins to describe the inside of your camper.")
			var c := answer("Turn it off")
			if not c.is_empty(): c["win"] = func(): return "You turn the radio off, but the voice goes on for a few seconds more."
		"vildsvin:1":
			title("A wild boar with young","squeak",-10.0)
			tune("Keep very still",18)
			tune("take it down",-12)
			turn("Bang the pot",20)
			tune("Throw out food",8)
		"storm:1":
			title("A storm from the north","thunder",-3.0,0.8)
			tune("Tape the roof",-28)
			tune("Tie everything",8)
			tune("Ride it out",-15)
			tune("Stuff a blanket",8)
		"tag:1":
			title("Something light on the roof","pat",-3.0,1.3)
			# Small feet, and quick. It only wants in out of the cold.
			tune("Stay under",30)
			turn("Smoke it",30,null,func():
				s.change_mood(-6)
				s.ach("raccoon")
				return "It screams and falls off the roof. It was only a raccoon, you think.")
			turn("Push it off",30)
		"tag:2":
			title("Several on the roof","thump",-3.0,0.8)
			tune("Stay under",-20)
			tune("Push it off",-30)
			tune("Tape the hatch",6)
			turn("radio up",15)
		"under:1":
			title("Something breathing under the camper","breath",-2.0,0.6)
			# Hurt, not dead. Meat calms it, wheels don't.
			tune("Wait for it",22)
			turn("Drive forward",25,func():
				s.noise += 1
				return "You drive a little forward, and the thing under the camper is left behind on the road.",func():
				s.jobs.wear = mini(100,s.jobs.wear+8)
				return "You drive, but it holds on and tears part of the exhaust off.")
			tune("Roll a flare",-30)
		"vindue:1":
			title("Two faces at the rear window","glass",-10.0)
			tune("Draw the curtain",-12)
			tune("End it",-35)
			tune("Throw raw meat",16)
		"vindue:2":
			title("A face you've seen before","rap",-6.0)
			tune("Draw the curtain",18)
			turn("flare up",40)
			var c := answer("End it")
			if not c.is_empty():
				var old: Callable = c.win
				c["win"] = func():
					s.change_mood(-5)
					return str(await old.call())+" You know that face. It is somebody you turned away at the door."
		"tyv:1":
			title("A small hand at the window","glass",-14.0,1.3)
			turn("Push a tin",96,func():
				s.change_mood(5)
				s.ach("small_hand")
				return "The small hand takes the tin. \"Thanks,\" says a child's voice.")
			turn("Grab the arm",35,null,func():
				s.change_mood(-8)
				return "It is a child's arm. The child bites you, and you let go.")
		"bil:1":
			title("An abandoned car that is still warm","motor",-12.0)
			tune("Go and check",-25)
			tune("Pull the battery",-12)
			tune("Siphon",-12)
		"roeg:1":
			title("Smoke and voices","fire",-8.0)
			turn("Wet a cloth",30)
			turn("binoculars",80,func():
				s.stop_bonus = 2
				return "Through the binoculars you see people taking boxes out of the burning house. They can't carry all of it, so you know where to stop next.")
		"ulv:1":
			title("Several wolves","howl",-5.0)
			tune("raw meat",-16)
			tune("Wait it out",-14)
			tune("torch",14)
		"rotter:1":
			title("Something bigger than a rat in here","squeak",-4.0,0.6)
			tune("cat hunt",-25)
			tune("snare",12)
			tune("Shine the light",20)
		"hund:1":
			title("A dog barking far away","bark",-14.0)
			tune("coax it",-20)
			tune("dog food",18)
		"vandrere:1":
			title("Somebody is knocking hard","rap",-2.0,0.8)
			tune("Kill the lights",10)
			tune("Barricade",8)
			tune("Fight at the door",-14)

func apply(event: String) -> void:
	if s.no_cues and OS.get_environment("STILL_HERE_NIGHTS") == "0": return
	more(event)
	version(event)
