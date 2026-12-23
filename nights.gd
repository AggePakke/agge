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
				func(): return "From outside there's nothing here but an old camper. They look for as long as it takes to smoke one cigarette. The blanket's torn where you nailed it.",
				func(): return "It slides down at the wrong moment. For a second you're looking right at each other. They take %s." % s.ev.lose_random(1))
			with("Walkie-talkie","Call them up",55,
				func(): return "\"Jesus,\" somebody says. \"There's a person in there.\" They leave a bag on the step: %s." % s.ev.random_loot(1),
				func():
					s.noise += 1
					return "No answer, but the engine stops. They sit out there and listen to you breathing.")
		"raab":
			with("Pot","Beat three times on the pot",70,
				func():
					s.change_mood(4)
					return "Three short. After a while, three short back, further off, and then further off. They've found the road.",
				func():
					s.noise += 1
					return "It stops calling. Something else has started to move.")
			with("Flare","Send up a flare",75,
				func():
					s.gear.use_up("Flare")
					s.change_mood(5)
					return "The whole wood goes red. Somebody stands up in it with both arms in the air. In the morning there's a thank you on the step: %s." % s.ev.random_loot(1),
				func():
					s.gear.use_up("Flare")
					s.noise += 1
					return "It lights up the trees. There are a good many of them, and none of them is calling.")
		"skud":
			spend({"blankets":1},"Cover the rear window",93,
				func(): return "A flashlight goes along the side of the camper and finds nothing worth stopping for.",
				func(): return "They see it move. The window comes in over you. Health -%d." % hurt(3,6))
			with("Binoculars","Find out where it came from",72,
				func():
					s.stop_bonus = 1
					return "Two flashes on the ridge, both pointing the other way. Whoever they were after, they've left something behind up there.",
				func(): return "The lens catches the light. The next one goes through the wall. Health -%d." % hurt(5,9))
		"radiostemme":
			with("Walkie-talkie","Answer them",58,
				func():
					s.stop_bonus = 1
					s.change_mood(4)
					return "\"You're real,\" the voice says. She reads you the last two numbers, slowly, twice.",
				func():
					s.noise += 1
					return "\"Say again,\" the voice says. \"Say where you are.\" Behind it, very low, somebody laughs.")
			with("Radio","Find the same voice on the big radio",66,
				func():
					s.stop_bonus = 1
					return "It's there too, clearer, on two stations at once. You write the numbers on your arm.",
				func(): return "You turn the dial all night. In the end you're not sure there was a voice.")
			spend({"batteries":1},"Listen until it's light",82,
				func():
					s.stop_bonus = 1
					return "It goes round. On the ninth time you have all the numbers.",
				func(): return "It goes round. There's a number missing, and it's the same one every time.")
		"vildsvin":
			with("Pot","Bang the pot",72,
				func(): return "It stands quite still, offended. Then it leaves, through a bush, without going round.",
				func(): return "It answers. The whole camper jumps. Health -%d." % hurt(4,8))
			spend({"matches":1},"Hold a burning rag out of the door",80,
				func(): return "It has smelled fire before. It's gone before the rag burns down.",
				func(): return "It smells the fire, and it doesn't like it, and you're holding it. Health -%d." % hurt(5,9))
		"storm":
			spend({"blankets":1},"Stuff a blanket round the hatch",84,
				func(): return "It hums, like a bottle when you blow across it. But it's dry.",
				func(): return "It gets sucked out through the gap in one go. You see it once more, high up. Water %d." % s.give("water",-1))
		"tag":
			spend({"matches":1},"Smoke it off the roof",78,
				func(): return "You hold a wet, burning rag up under the hatch. It coughs. That's the part you'll remember.",
				func(): return "The smoke stays with you. The thing on the roof does too. Health -%d." % hurt(4,7))
			with("Radio","Turn the radio up",48,
				func(): return "It listens. You'd swear it listens. When the song's over it climbs down.",
				func():
					s.noise += 1
					return "Now there are two of them up there.")
		"under":
			spend({"raw_meat":1},"Throw meat to the trees",88,
				func(): return "The dragging stops, turns round, and goes after it. It takes a long time to get there.",
				func(): return "Something else gets there first. The one under the floor stays. Water %d." % s.give("water",-2))
		"vindue":
			spend({"raw_meat":1},"Throw raw meat out the door",74,
				func(): return "The face goes, sideways. You hear it eat for longer than there was meat.",
				func(): return "It eats and comes back to the same place on the glass, wetter. This time it gets in as far as the shoulder. Health -%d." % hurt(6,10))
			with("Flare","Hold a flare up to the glass",86,
				func():
					s.gear.use_up("Flare")
					return "Its eyes don't close, but the rest of it goes backwards.",
				func():
					s.gear.use_up("Flare")
					return "The heat takes the glass, and then there's nothing between you. Health -%d." % hurt(8,12))
		"soevnloes":
			with("Notebook","Write it down",88,
				func():
					s.change_mood(5)
					return "You write until there's nothing left that has to be remembered before morning. Then you sleep.",
				func(): return "You read what you've written. You wish you hadn't.")
			if h.has_cat: s.ev.choice({"label":"Let the cat lie on your chest","pct":80,"win":func():
				s.change_mood(5)
				return "Nine pounds, exactly where it's heavy. You sleep like that until it wants breakfast.",
				"lose":func(): return "It has other plans tonight. You lie there and listen to them."})
		"m_woman2":
			with("Radio","Play her the same song",85,
				func():
					s.change_mood(3)
					return "She puts her hand flat on the glass while it lasts. When it's over there's only the hand, and then not that either.",
				func(): return "It's the wrong song. The glass cracks from one side to the other. Health -%d." % hurt(5,9))
			spend({"blankets":1},"Hang a blanket over the glass",76,
				func(): return "You hear her nails find the edge of it, and follow the edge, and give up.",
				func():
					s.change_mood(-5)
					return "In the morning it's folded, on the bench, on the inside.")
		"l_ice":
			spend({"matches":1},"Light a match in the window",78,
				func():
					s.change_mood(5)
					return "Out there one of the lamps goes up and down. Then the next one. It goes all the way across.",
				func(): return "They all turn towards you. You blow it out, and you count to three hundred.")
			with("Walkie-talkie","Ask who's out there",60,
				func(): return "\"Don't walk on it,\" somebody says. \"It holds the lamps. It won't hold you.\" They leave you what they can't carry: %s." % s.ev.random_loot(1),
				func():
					s.change_mood(-4)
					return "One by one, the lamps go out, from the far end.")
		"l_herd":
			spend({"blankets":1},"Cover the windows and lie down",92,
				func(): return "They go past until it's light. A shoulder, a sleeve, a shoulder. Not one of them stops.",
				func(): return "One of them leans on the wall to rest. Then one more. Then the wall gives a little. Health -%d." % hurt(6,10))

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
			title("Headlights, and a horn","car_far",-6.0)
			tune("Kill the lights",18)
			turn("Signal",88,func():
				var loot: String = s.ev.random_loot(2)
				s.change_mood(6)
				return "A woman, two children and a dead battery. You push, they start. They won't go before you've taken something: %s." % loot)
			turn("Call them up",92)
		"lys:2":
			title("Headlights, engine off","door",-14.0,0.8)
			tune("Kill the lights",-22)
			turn("Signal",12,null,func():
				var dmg := hurt(7,11)
				return "They were waiting to see if there was anybody. They take %s, and you get a boot in the ribs. Health -%d." % [s.ev.lose_random(3),dmg])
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
				return "It goes through all the names it has. Yours was only the first."
		"raab:2":
			title("Two voices in the woods","branch",-6.0)
			tune("Go out",26)
			turn("whistle",90)
		"skud:1":
			title("Shots, and running","step",-3.0,1.2)
			tune("lie flat",-26)
			turn("Find out",88)
		"radiostemme:1":
			title("A child on the radio","m_cry",-16.0)
			# It isn't a child, and it isn't lost.
			turn("Answer them",10)
			turn("Listen until",40,null,func():
				s.change_mood(-7)
				return "Towards morning it starts to describe the inside of your camper.")
			var c := answer("Turn it off")
			if not c.is_empty(): c["win"] = func(): return "You turn it off. It goes on for a few seconds more than it should."
		"vildsvin:1":
			title("Wild boar, and young","squeak",-10.0)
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
				return "It cries like a baby all the way down the ladder. A raccoon, you tell yourself. You're nearly sure.")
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
				return "You roll clear of it. It stays where it is and looks at the wheels.",func():
				s.jobs.wear = mini(100,s.jobs.wear+8)
				return "It takes hold of something under there, and it comes along. A good part of the exhaust doesn't.")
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
					return str(await old.call())+" It was one of the ones you didn't let in."
		"tyv:1":
			title("A small hand at the window","glass",-14.0,1.3)
			turn("Push a tin",96,func():
				s.change_mood(5)
				s.ach("small_hand")
				return "The fingers count it, turn it round and find the ring. \"Thanks,\" says somebody very small.")
			turn("Grab the arm",35,null,func():
				s.change_mood(-8)
				return "It's a child's arm. It bites you, and you let go, and you're glad you did.")
		"bil:1":
			title("An abandoned car, still warm","motor",-12.0)
			tune("Go and check",-25)
			tune("Pull the battery",-12)
			tune("Siphon",-12)
		"roeg:1":
			title("Smoke, and voices","fire",-8.0)
			turn("Wet a cloth",30)
			turn("binoculars",80,func():
				s.stop_bonus = 2
				return "They're not putting it out. They're carrying things out of the house, one box after the other, and they can't take it all.")
		"ulv:1":
			title("Wolves, more than one","howl",-5.0)
			tune("raw meat",-16)
			tune("Wait it out",-14)
			tune("torch",14)
		"rotter:1":
			title("Something bigger than a rat","squeak",-4.0,0.6)
			tune("cat hunt",-25)
			tune("snare",12)
			tune("Shine the light",20)
		"hund:1":
			title("A dog barking, further and further off","bark",-14.0)
			tune("coax it",-20)
			tune("dog food",18)
		"vandrere:1":
			title("Something at the door that knocks","rap",-2.0,0.8)
			tune("Kill the lights",10)
			tune("Barricade",8)
			tune("Fight at the door",-14)

func apply(event: String) -> void:
	if s.no_cues and OS.get_environment("STILL_HERE_NIGHTS") == "0": return
	more(event)
	version(event)
