extends RefCounted
# Still Here v31: the extra night events and the morning events.
# Every event is a card with a few choices. Odds come from survival.chance()
# so the number on the button is the real roll. Many outcomes also hide a
# small, rare twist (under 5%) inside the success or failure.

var s
var h

func setup(survival) -> void:
	s = survival
	h = survival.h

func start(event: String, warned: bool) -> void:
	match event:
		"ulv": wolf(warned)
		"kulde": cold()
		"rotter": rats()
		"lys": headlights()
		"raab": voice(warned)
		"storm": storm()
		"vildsvin": boar(warned)
		"hjort": deer()
		"vindue": window_face(warned)
		"stjerner": stars()
		"soevnloes": sleepless()
		"radiostemme": radio_voice()
		"hare": hare()
		"hagl": hail()
		"mareridt": nightmare()
		"koeleskab": fridge_thief()
		"betro": confession()
		"taage": fog(warned)
		"ugle": owl()
		"bil": abandoned_car()
		_: s.night_quiet()

# ---------- helpers ----------

func card(title: String, body: String) -> void:
	s.show_card(title,body)

func choice(d: Dictionary) -> void:
	s.add_choice(d)

func hurt(lo: int, hi: int) -> int:
	var dmg: int = h.rng.randi_range(lo,hi)
	h.health = maxi(0,h.health-dmg)
	h.update_status()
	return dmg

func pname() -> String:
	return s.passenger.name if not s.passenger.is_empty() else ""

func has_p() -> bool:
	return not s.passenger.is_empty()

func dog_ok() -> bool:
	return h.has_dog and s.dog_hurt == 0

func lit() -> bool:
	return h.stage.lantern_light.visible and not s.painted

func random_loot(n: int) -> String:
	var pool := ["food","water","bandages","batteries","matches","tape","medicine","blankets"]
	var got := []
	for i in n:
		var id: String = pool[h.rng.randi_range(0,pool.size()-1)]
		var amt := 2 if id == "water" else 1
		if s.give(id,amt) > 0: got.append(s.ITEM_NAMES[id])
	return ", ".join(got) if not got.is_empty() else "nothing you can carry"

func lose_random(n: int) -> String:
	var lost := []
	for id in ["food","water","batteries","tape","bandages","medicine"]:
		if lost.size() >= n: break
		if s.amount(id) > 0 and s.roll(60):
			s.give(id,-1)
			lost.append(s.ITEM_NAMES[id])
	return ", ".join(lost) if not lost.is_empty() else "nothing important"

# Light for going outside: flashlight battery, headlamp or a lightstick.
func light_label() -> String:
	if s.gear.has("Headlamp") and h.flashlight_uses > 0: return "headlamp"
	if s.gear.has("Lightsticks"): return "lightstick"
	if h.flashlight_uses > 0: return "flashlight"
	return ""

func spend_light(kind: String) -> void:
	match kind:
		"lightstick": s.gear.use_up("Lightsticks")
		"flashlight", "headlamp": s.give("flashlight",-1)

func light_mods(kind: String) -> Array:
	return [[kind == "headlamp",10,"the headlamp keeps your hands free"],[kind == "lightstick",-5,"the lightstick is dim"]]

# ---------- night events ----------

func wolf(warned: bool) -> void:
	var body := "A grey shape circles the camper in the moonlight. A wolf, thin and alone. It stops by the door and sniffs at the gap."
	if warned: body = "The dog's hackles rise. " + body
	card("A wolf in the clearing",body)
	var throw_food = s.chance(76,[[s.has_trait("butcher"),8,"Preben throws it far"],[warned,4,"you saw it coming"]])
	choice({"label":"Throw out food","cost":{"food":1},"pct":throw_food.pct,"reasons":throw_food.reasons,
		"hint":"Most wolves take the food and go.",
		"win":func():
			if s.roll(4):
				var thing := random_loot(1)
				return "The wolf snatches the food and trots off. At dawn a torn backpack lies on the step, as if it dragged it over in thanks. Inside: %s." % thing
			return "The wolf snatches the food out of the air and lopes off into the trees.",
		"lose":func(): return wolf_attack()})
	if s.raw_meat > 0:
		choice({"label":"Throw raw meat","cost":{"raw_meat":1},"pct":92,"reasons":["it smells the blood"],
			"win":func(): return "It takes the meat gently, almost politely, and disappears.",
			"lose":func(): return wolf_attack()})
	if h.dog_food > 0:
		var df = s.chance(80,[])
		choice({"label":"Throw dog food","cost":{"dog_food":1},"pct":df.pct,"reasons":df.reasons,
			"win":func(): return "It eats the dog food from the frozen grass and wanders off. The dog sulks.",
			"lose":func(): return wolf_attack()})
	if s.matches > 0:
		var torch = s.chance(68,[[s.gear.has("Rope"),5,"rope wrapped round a stick burns longer"]])
		choice({"label":"Wave a burning torch","cost":{"matches":1},"pct":torch.pct,"reasons":torch.reasons,
			"win":func(): return "Fire. It backs off, ears flat, and does not come back.",
			"lose":func():
				h.health = maxi(0,h.health-4)
				return "The torch gutters out and you burn your fingers. The wolf watches, then leaves on its own. Health -4."})
	var wait = s.chance(50,[[warned,10,"the dog barks it off"],[s.watch_night == h.day,10,"someone is on watch"],[lit(),-10,"the light shows you"]])
	choice({"label":"Wait it out","sleep":true,"pct":wait.pct,"reasons":wait.reasons,
		"win":func(): return "It loses interest after a while. You hear it howl, far off, near dawn.",
		"lose":func():
			s.energy_debt += 1
			s.change_mood(-6)
			return "It scratches and whines at the door until the sky goes grey. You don't sleep. 1 less energy tomorrow, mood -6."})

func wolf_attack() -> String:
	var dmg := hurt(12,22)
	var extra := ""
	if dog_ok() and s.roll(55):
		h.health = mini(100,h.health+dmg/2)
		s.dog_hurt = 2
		extra = " The dog throws itself between you. It saves you half the bite, but limps now."
	s.wound = maxi(s.wound,1)
	s.change_mood(-8)
	return "The wolf lunges as you open the door and catches your forearm before you kick it away. Health -%d, mood -8. Clean the bite.%s" % [dmg,extra]

func cold() -> void:
	card("The cold comes in","Frost creeps across the inside of the windows. Your breath clouds. It's going to be a long, cold night.")
	if s.gear.can_light():
		var with_wood: bool = s.wood > 0
		choice({"label":"Light the stove" + (" with firewood" if with_wood else ""),"hint":"Uses a match (or the lighter, or the fire steel)",
			"win":func():
				if not s.gear.light_fire(): return "Your fingers are too cold. The spark won't take. You shiver till morning. Health -%d." % hurt(5,5)
				s.stove_day = h.day
				h.set_stove(true)
				if with_wood:
					s.give("wood",-1)
					s.change_mood(6)
					return "The log catches and the stove roars all night. You sleep warm. Mood +6."
				s.change_mood(3)
				return "The stove ticks and glows. Warm enough. Mood +3."})
	choice({"label":"Wrap up in the blanket","cost":{"blankets":1},"win":func():
		s.change_mood(-1)
		return "The foil crackles every time you move, but you keep your warmth."})
	if s.gear.has("Wool socks"):
		var socks = s.chance(82,[])
		choice({"label":"Put on the wool socks","pct":socks.pct,"reasons":socks.reasons,
			"win":func(): return "Dry, thick wool. It makes all the difference.",
			"lose":func():
				h.health = maxi(0,h.health-4)
				return "The socks help, but the cold gets in everywhere else. Health -4."})
	if has_p() or h.has_dog or h.has_cat:
		var who := pname() if has_p() else ("the dog" if h.has_dog else "the cat")
		choice({"label":"Huddle up with %s" % who,"pct":90,"win":func():
			if has_p(): s.trust_change(4)
			s.change_mood(3)
			return "You share warmth under every coat you own. %s Mood +3." % ("Trust +4." if has_p() else ""),
			"lose":func():
				s.change_mood(-2)
				return "There isn't enough warmth for two. Neither of you sleeps much. Mood -2."})
	choice({"label":"Grit your teeth","sleep":true,"win":func():
		if s.has_trait("farmer"):
			s.change_mood(-2)
			return "Henning shows you how to sleep sitting up, knees in, coat over your head. You get through it. Mood -2."
		var dmg := hurt(5,7)
		s.change_mood(-5)
		if s.roll(15):
			s.sick = 2
			return "You shake all night and wake with a fever. Health -%d, mood -5. You're sick." % dmg
		return "You shake all night. Health -%d, mood -5." % dmg})

func rats() -> void:
	card("Scratching under the floor","Tiny claws scrabble under the floor, then inside the cupboard below the fridge. Rats. They're after the food.")
	if h.has_cat:
		choice({"label":"Let the cat hunt","pct":90,"win":func():
			s.change_mood(3)
			if s.roll(5): return "Crunch. Then silence. In the morning the cat proudly drops a rat, and a battery it found under the seat. Batteries +%d." % s.give("batteries",1)
			return "The cat goes still, then pounces. The scratching stops. Mood +3.",
			"lose":func(): return "The cat chases one into the wall. The other gets a portion of food. Food %d." % s.give("food",-1)})
	if s.gear.has("Snare"):
		var snare = s.chance(65,[[s.has_trait("trapper"),20,"Bent sets it"]])
		choice({"label":"Set the snare by the fridge","pct":snare.pct,"reasons":snare.reasons,
			"win":func(): return "Snap. Ugh. But the food is safe.",
			"lose":func(): return "They're too clever for the snare. Food %d." % s.give("food",-1)})
	if h.flashlight_uses > 0:
		choice({"label":"Shine the light and bang the floor","cost":{"flashlight":1},"pct":60,
			"win":func(): return "They scatter. You stack heavy things against the cupboard.",
			"lose":func(): return "They come right back as soon as it's dark. Food %d." % s.give("food",-1)})
	var ignore = s.chance(40,[])
	choice({"label":"Put a pillow over your head","sleep":true,"pct":ignore.pct,"reasons":ignore.reasons,
		"win":func(): return "They give up on the fridge door. Nothing is missing.",
		"lose":func():
			var lost = s.give("food",-2)
			s.change_mood(-3)
			return "In the morning the bottom of the fridge is chewed through. Food %d, mood -3." % lost})

func headlights() -> void:
	card("Headlights on the road","Headlights crawl along the road and slow down by the camper. An engine idles. Nobody gets out. Yet.")
	var hide = s.chance(72,[[lit(),-20,"the lantern is lit"],[s.painted,10,"the windows are painted black"],[s.has_trait("scout"),8,"Jun knows how to keep still"]])
	choice({"label":"Lights out, stay down","sleep":true,"pct":hide.pct,"reasons":hide.reasons,
		"win":func():
			h.stage.set_lantern(false)
			return "After a long minute, the car rolls on.",
		"lose":func():
			h.stage.set_lantern(false)
			var lost := lose_random(2)
			s.change_mood(-6)
			return "Someone tries every door. They get the side hatch open and grab what they can reach: %s. Mood -6." % lost})
	var kind := light_label()
	if kind != "":
		choice({"label":"Signal with the %s" % kind,"hint":"Could be help. Could be anything.","win":func():
			spend_light(kind)
			var r: float = h.rng.randf()
			if r < 0.30:
				var loot := random_loot(2)
				s.change_mood(6)
				return "An old couple in a Volvo. They share what they can spare: %s. Mood +6." % loot
			if r < 0.50:
				var dmg := hurt(6,10)
				var lost := lose_random(3)
				return "Three men get out. They take %s, and shove you into the door frame on the way. Health -%d." % [lost,dmg]
			if r < 0.53:
				s.trader_coming = true
				return "A woman leans out: \"I trade, mornings. Stay put.\" She drives on."
			return "The car speeds up and is gone. Maybe they were just as scared as you."})
	if s.gear.has("Walkie-talkie") and h.batteries > 0:
		choice({"label":"Call them on the walkie-talkie","cost":{"batteries":1},"win":func():
			var r: float = h.rng.randf()
			if r < 0.5:
				s.trader_coming = true
				return "A crackle: \"Heard you. We trade. We'll swing by after sunrise.\""
			if r < 0.65:
				s.noise += 2
				return "A voice answers, too friendly, asking how many of you there are. You switch it off. They know you're here now."
			return "Only static. The car moves on."})

func voice(warned: bool) -> void:
	card("A voice in the woods","Far off in the trees, someone is calling for help. Then nothing. Then again, closer to the road.")
	var kind := light_label()
	if kind != "":
		var go = s.chance(48,[[dog_ok(),10,"the dog comes with you"],[s.gear.has("Compass"),8,"the compass gets you back"]]+light_mods(kind))
		choice({"label":"Go out with the %s" % kind,"pct":go.pct,"reasons":go.reasons,"win":func():
			spend_light(kind)
			if s.roll(4) and s.visitor.is_empty() and s.passenger.is_empty():
				s.visitor = s.new_visitor()
				return "You find someone sitting against a birch, shaking. You walk them back. They'll be at the door when it's light."
			var loot := random_loot(2)
			s.change_mood(-2)
			return "You find only a backpack hanging on a branch, the owner long gone. Inside: %s. Mood -2." % loot,
			"lose":func():
				spend_light(kind)
				var dmg := hurt(10,16)
				if s.roll(30): s.wound = maxi(s.wound,1)
				s.change_mood(-6)
				return "It wasn't a person calling. They come out of the dark from both sides. You run. Health -%d, mood -6." % dmg})
	if s.gear.has("Whistle"):
		var whistle = s.chance(55,[])
		choice({"label":"Blow the whistle from the hatch","pct":whistle.pct,"reasons":whistle.reasons,
			"win":func():
				if s.roll(50): return "The calling stops. At dawn there is a tin of food on the step and a scratched note: THANKS. Food +%d." % s.give("food",1)
				return "The calling moves towards the sound, then away to the road. You hope they made it.",
			"lose":func():
				s.noise += 1
				return "Something else answers the whistle. Low, wet. You shut the hatch."})
	choice({"label":"Stay inside","sleep":true,"win":func():
		s.change_mood(-5)
		return "You lie awake listening until it stops. You'll never know. Mood -5."})

func storm() -> void:
	card("A storm","Wind slams into the side of the camper. Things clatter across the roof, and the whole cabin rocks on its springs.")
	if s.gear.has("Rope") or s.gear.has("Paracord"):
		choice({"label":"Tie everything down","pct":85,"win":func(): return "You lash the bucket, the awning and the hatch. The storm howls, but nothing goes.",
			"lose":func(): return "A gust rips the knot loose and the water can rolls away. Water %d." % s.give("water",-2)})
	choice({"label":"Tape the roof hatch","cost":{"tape":1},"pct":80,"win":func(): return "Tape in a big X across the hatch. It rattles but stays.",
		"lose":func():
			s.change_mood(-4)
			return "The tape tears and the hatch bangs open and shut all night. Mood -4."})
	var ride = s.chance(55,[[s.has_trait("carpenter"),10,"Ejnar wedged the loose things"]])
	choice({"label":"Ride it out","sleep":true,"pct":ride.pct,"reasons":ride.reasons,
		"win":func():
			if s.roll(4): return "In the morning a broken branch lies on the roof with a squirrel's stash of hazelnuts. Food +%d." % s.give("food",1)
			return "By dawn the wind drops. Branches everywhere, but nothing lost.",
		"lose":func():
			s.energy_debt += 1
			var lost = s.give("water",-2)
			s.change_mood(-4)
			return "The jug tips over in the dark and nobody sleeps. Water %d, mood -4, 1 less energy tomorrow." % lost})

func boar(warned: bool) -> void:
	card("Wild boar","Grunting and snapping branches. A wild boar is tearing up the ground by the wheels. It's enormous.")
	var still = s.chance(70,[[lit(),-10,"the light makes it nervous"],[warned,5,"you held the dog back"]])
	choice({"label":"Keep very still","sleep":true,"pct":still.pct,"reasons":still.reasons,
		"win":func(): return "It roots around for an hour and leaves a field of mud behind.",
		"lose":func():
			var dmg := hurt(5,9)
			return "It rams the camper. You're thrown against the shelf. Health -%d, water %d." % [dmg,s.give("water",-1)]})
	choice({"label":"Throw out food","cost":{"food":1},"pct":85,"win":func(): return "It snorts at the food, eats it, and trots off.",
		"lose":func():
			var dmg := hurt(4,8)
			return "It wants more and butts the door hard enough to bend the hinge. Health -%d." % dmg})
	var armed: bool = s.gear.has("Hand saw") or s.gear.has("Pocketknife") or h.owns("Tool roll")
	if armed:
		var hunt = s.chance(18,[[dog_ok(),10,"the dog corners it"],[s.has_trait("guard"),10,"Karsten helps"],[s.has_trait("butcher"),12,"Preben knows where to strike"],[s.gear.has("Rope"),5,"rope for its legs"]])
		choice({"label":"Try to take it down","hint":"Dangerous. A lot of meat.","pct":hunt.pct,"reasons":hunt.reasons,
			"win":func():
				var got = s.give("raw_meat",4)
				s.change_mood(6)
				return "It's over fast and ugly. You have more meat than you can carry. Raw meat +%d, mood +6. Cook it soon." % got,
			"lose":func():
				var dmg := hurt(18,28)
				s.wound = maxi(s.wound,1)
				if dog_ok() and s.roll(40): s.dog_hurt = 3
				return "The tusk opens your thigh before you get away. Health -%d. The wound needs cleaning." % dmg})

func deer() -> void:
	card("A deer by the camper","A deer steps out of the mist and grazes right below the window. It hasn't seen you.")
	choice({"label":"Just watch it","sleep":true,"win":func():
		s.change_mood(6)
		if s.roll(4):
			s.change_mood(4)
			return "A fawn steps out after it. For a while the world feels normal. Mood +10."
		return "You watch until it fades into the trees. Mood +6."})
	if s.gear.has("Rope") or s.gear.has("Snare"):
		var catch_it = s.chance(20,[[s.has_trait("trapper"),15,"Bent has done this before"]])
		choice({"label":"Try to catch it","pct":catch_it.pct,"reasons":catch_it.reasons,
			"win":func(): return "Your noose catches a hind leg. Raw meat +%d. Cook it soon." % s.give("raw_meat",3),
			"lose":func(): return "It bolts, and a hoof catches your chest. Health -%d." % hurt(6,10)})
	if dog_ok():
		choice({"label":"Let the dog chase it","pct":30,"win":func(): return "The dog comes back proud and bloody with a young one. Raw meat +%d." % s.give("raw_meat",2),
			"lose":func():
				if s.roll(50):
					s.dog_hurt = 2
					return "The dog comes back at dawn, limping and ashamed."
				return "The dog comes back at dawn, muddy and empty-mouthed."})

func window_face(warned: bool) -> void:
	card("A face at the rear window","Something taps against the rear window. A grey face presses against the glass, mouth moving, eyes milky.")
	var hide = s.chance(65,[[s.painted,10,"it can't see in"],[lit(),-15,"it sees the light"],[s.has_trait("scout"),10,"Jun keeps you still"],[warned,5,"the dog went quiet in time"]])
	choice({"label":"Draw the curtain and keep still","sleep":true,"pct":hide.pct,"reasons":hide.reasons,
		"win":func(): return "After a long time the tapping stops, and it slides away along the side of the camper.",
		"lose":func():
			var dmg := hurt(8,14)
			if s.roll(40): s.wound = maxi(s.wound,1)
			return "The glass cracks and a hand claws through the gap before you beat it back. Health -%d." % dmg})
	var tool := ""
	if s.gear.has("Hand saw"): tool = "hand saw"
	elif h.owns("Tool roll"): tool = "pry bar"
	elif s.gear.has("Pocketknife"): tool = "pocketknife"
	if tool != "":
		var end_it = s.chance(70,[[s.has_trait("guard"),10,"Karsten holds the window"],[s.has_trait("carpenter"),5,"Ejnar opens it just enough"],[tool == "pocketknife",-15,"a short blade"]])
		choice({"label":"End it with the %s" % tool,"pct":end_it.pct,"reasons":end_it.reasons,
			"win":func():
				s.change_mood(-4)
				if s.roll(4): return "You don't look at its face. In its jacket pocket: a full bottle of pills. Medicine +%d, mood -4." % s.give("medicine",1)
				return "You don't look at its face afterwards. Mood -4.",
			"lose":func():
				var dmg := hurt(10,14)
				s.wound = maxi(s.wound,1)
				return "Its teeth close on your sleeve and find skin. Health -%d. Clean it, now." % dmg})
	choice({"label":"Drive away","win":func():
		s.energy_debt += 1
		s.change_mood(-3)
		return "You drive until the face is far behind. 1 less energy tomorrow, mood -3."})

func stars() -> void:
	card("A clear sky","The clouds are gone. Through the roof hatch the sky is thick with stars, and everything is completely silent.")
	choice({"label":"Open the hatch and look","sleep":true,"win":func():
		var gain := 8
		var extra := ""
		if has_p():
			s.trust_change(5)
			extra = " %s lies beside you, naming the ones they know. Trust +5." % pname()
		if s.roll(4):
			gain += 6
			extra += " A shooting star crosses the whole sky. You make a wish."
		s.change_mood(gain)
		return "Cold air, and more stars than you've ever seen. Mood +%d.%s" % [gain,extra]})
	if s.gear.has("Binoculars"):
		choice({"label":"Scan the horizon with the binoculars","win":func():
			s.change_mood(5)
			if s.roll(50):
				s.stop_bonus = 1
				return "Far to the north: a thin line of chimney smoke. Someone still lives there. The next stop will be better. Mood +5."
			return "Only dark fields. But the moon, through the lenses, is beautiful. Mood +5."})

func sleepless() -> void:
	card("Sleepless","You can't sleep. Your thoughts go round and round: the house, the road, the people you didn't help.")
	if s.gear.has("Notebook"):
		choice({"label":"Write in the notebook","win":func():
			s.change_mood(6)
			s.log_lines.append("Day %d: couldn't sleep. Wrote instead." % h.day)
			return "You write until your hand cramps. It helps to put it somewhere. Mood +6."})
	if s.gear.has("Cassette player"):
		choice({"label":"Listen to the cassette","win":func(): return s.gear.play_music(true)})
	choice({"label":"Take a pill to sleep","cost":{"medicine":1},"win":func():
		s.change_mood(2)
		return "Heavy, dreamless sleep. Mood +2."})
	if has_p():
		choice({"label":"Whisper to %s" % pname(),"pct":75,"win":func():
			s.trust_change(5)
			s.change_mood(5)
			return "They're awake too. You talk until you both drift off. Trust +5, mood +5.",
			"lose":func():
				s.trust_change(-2)
				return "\"Go to sleep,\" they mutter. Trust -2."})
	var drift = s.chance(55,[[h.has_cat,10,"the cat purrs on your chest"]])
	choice({"label":"Stare at the ceiling","sleep":true,"pct":drift.pct,"reasons":drift.reasons,
		"win":func(): return "Somewhere near three, you finally drift off.",
		"lose":func():
			s.energy_debt += 1
			s.change_mood(-3)
			return "You see the window go grey. 1 less energy tomorrow, mood -3."})

func radio_voice() -> void:
	card("A voice on the radio","The speaker crackles by itself. A voice: \"...anyone receiving... we have food... grid reference...\" Then static.")
	if s.gear.has("Walkie-talkie") and h.batteries > 0:
		choice({"label":"Answer on the walkie-talkie","cost":{"batteries":1},"win":func():
			var r: float = h.rng.randf()
			if r < 0.55:
				s.trader_coming = true
				return "They answer. A trader, working the back roads. \"We'll find you in the morning.\""
			if r < 0.75:
				s.noise += 2
				return "Too many questions: how many, what supplies, which road. You stop answering. They know you're out here."
			return "Static. Then nothing."})
	if s.gear.has("Notebook") or s.gear.has("Road map"):
		var note = s.chance(70,[[s.has_trait("scholar"),20,"Viggo knows the grid"]])
		choice({"label":"Write down the grid reference","pct":note.pct,"reasons":note.reasons,
			"win":func():
				s.stop_bonus = 1
				return "You mark it on the map. A supply point near the next stop.",
			"lose":func(): return "You get half the numbers. They lead into a lake."})
	choice({"label":"Turn it off and sleep","sleep":true,"win":func(): return "You turn the dial to off. The silence is heavier now."})

func hare() -> void:
	card("Something small under the camper","A thin squealing comes from under the camper. Something small is caught in the spare wheel bracket.")
	var grab = s.chance(70,[[s.gear.has("Pocketknife"),10,"you can cut it free"],[s.has_trait("trapper") or s.has_trait("butcher"),10,"steady hands help"]])
	choice({"label":"Reach under and grab it","pct":grab.pct,"reasons":grab.reasons,
		"win":func():
			if not h.has_cat and s.roll(4):
				s.gear.adopt_cat()
				return "It's a kitten, skinny and furious. It bites you, then falls asleep in your coat. You have a cat now."
			return "A young hare, its leg broken. It's quick. Raw meat +%d. Cook it soon." % s.give("raw_meat",1),
		"lose":func():
			var dmg := hurt(3,5)
			if s.roll(30): s.wound = maxi(s.wound,1)
			return "Claws rake your wrist and it's gone into the dark. Health -%d." % dmg})
	choice({"label":"Free it and let it go","win":func():
		s.change_mood(4)
		return "It limps off into the grass. A small good thing. Mood +4."})
	choice({"label":"Leave it","sleep":true,"win":func():
		s.change_mood(-2)
		return "The squealing goes on for a long time, then stops. Mood -2."})

func hail() -> void:
	card("Hail","Hail hammers the roof like gravel. The roof hatch rattles in its frame and the noise is deafening.")
	choice({"label":"Tape the hatch","cost":{"tape":1},"pct":85,"win":func(): return "You tape the frame. The hatch holds.",
		"lose":func(): return "A crack spiders across the hatch and cold water trickles in. Health -%d." % hurt(4,4)})
	choice({"label":"Hold a blanket over it","cost":{"blankets":1},"pct":90,"win":func(): return "Your arms ache, but you stay dry.",
		"lose":func(): return "The blanket tears on the frame. Health -%d." % hurt(3,3)})
	if h.owns("Pot") or h.owns("Bucket"):
		choice({"label":"Fill the %s with hail" % ("pot" if h.owns("Pot") else "bucket"),"hint":"Hail is water","win":func():
			return "You scoop hail through the side door until your hands are numb. It melts into %d litres of clean water." % s.give("water",2)})
	var endure = s.chance(50,[])
	choice({"label":"Endure it","sleep":true,"pct":endure.pct,"reasons":endure.reasons,
		"win":func(): return "It passes. The hatch has a new dent, but it holds.",
		"lose":func():
			s.change_mood(-6)
			return "The hatch cracks. Water soaks the food shelf. Food %d, mood -6." % s.give("food",-1)})

func nightmare() -> void:
	var n := pname()
	card("A nightmare","%s screams in their sleep, thrashing against the seat. The sound carries a long way in the dark." % n)
	var calm = s.chance(80,[[s.passenger.trust >= 60,10,"they trust you"]])
	choice({"label":"Wake %s gently" % n,"pct":calm.pct,"reasons":calm.reasons,
		"win":func():
			s.trust_change(6)
			return "Their eyes snap open. Then they see it's you, and they grip your hand. Trust +6.",
		"lose":func():
			var dmg := hurt(2,4)
			s.trust_change(2)
			return "They lash out half-asleep and catch your cheek. Then they're sorry, very sorry. Health -%d, trust +2." % dmg})
	choice({"label":"Cover them with a blanket","cost":{"blankets":1},"win":func():
		s.trust_change(10)
		return "They settle under the blanket. In the morning they know who put it there. Trust +10."})
	choice({"label":"Let them be","sleep":true,"pct":70,"win":func(): return "It passes. They never mention it.",
		"lose":func():
			s.noise += 1
			s.change_mood(-3)
			return "Something outside heard it too. Footsteps circle the camper twice. Mood -3."})

func fridge_thief() -> void:
	var n := pname()
	card("The fridge door at night","The click of the fridge door wakes you. %s is crouched in front of it in the dark, eating fast." % n)
	var conf = s.chance(50,[[s.mood >= 50,10,"you stay calm"],[s.passenger.trust >= 40,10,"they still trust you a bit"]])
	choice({"label":"Confront them","pct":conf.pct,"reasons":conf.reasons,
		"win":func():
			s.trust_change(4)
			return "\"I'm sorry. I was so hungry.\" They put the tin back. You both know where you stand now. Trust +4.",
		"lose":func():
			s.trust_change(-10)
			s.change_mood(-4)
			return "It turns ugly. They keep the food. Food %d, trust -10, mood -4." % s.give("food",-1)})
	choice({"label":"Offer to share","cost":{"food":1},"win":func():
		s.trust_change(12)
		s.feed(15)
		return "You sit down on the floor beside them and eat together. Nobody says anything. Trust +12."})
	choice({"label":"Pretend to sleep","sleep":true,"win":func():
		s.trust_change(3)
		return "You let them. In the morning there's one portion less. Food %d. They're kinder to you today. Trust +3." % s.give("food",-1)})

func confession() -> void:
	var p: Dictionary = s.passenger
	p.confessed = true
	if p.bitten:
		p.clue = true
		card("A confession","%s rolls up their sleeve in the lantern light. A bite, dark at the edges. \"I should have told you at the door.\"" % p.name)
		var cure = s.chance(55-p.infection*20,[[s.has_trait("nurse"),20,"Asha knows what to do"],[s.has_trait("pharmacist"),15,"Inger knows the dose"],[s.gear.has("Antiseptic"),10,"antiseptic first"]])
		choice({"label":"Give them medicine","cost":{"medicine":1},"pct":cure.pct,"reasons":cure.reasons,
			"win":func():
				p.bitten = false
				p.infection = 0
				s.trust_change(20)
				return "The fever breaks before dawn. \"You didn't have to.\" Trust +20.",
			"lose":func(): return "You do what you can. The wound is still hot. Keep watching them."})
		choice({"label":"Ask them to leave","win":func():
			var n: String = p.name
			s.remove_passenger()
			s.change_mood(-8)
			return "%s nods as if they'd expected it, and walks into the dark. Mood -8." % n})
		choice({"label":"Thank them for telling you","sleep":true,"win":func():
			s.trust_change(8)
			return "You sit with them until they fall asleep. Trust +8."})
		return
	card("A confession","%s can't sleep. \"Can I tell you something? I never told anyone.\"" % p.name)
	choice({"label":"Listen","sleep":true,"win":func():
		s.change_mood(5)
		s.trust_change(6)
		var r: float = h.rng.randf()
		if r < 0.03 and not s.charm:
			s.charm = true
			s.gear.sync()
			return "\"My father carved this. I want you to have it.\" A small wooden bird. (All chances +5%%) Trust +6, mood +5."
		if r < 0.13:
			s.stop_bonus = 2
			return "\"There's a cache. Under the sign at the next rest stop. I buried it the first week.\" Trust +6, mood +5."
		if r < 0.40:
			return "They talk about the one they left behind. In the morning they leave you a gift: %s. Trust +6, mood +5." % random_loot(1)
		return "They talk about the one they left behind. You just listen. Trust +6, mood +5."})
	choice({"label":"Tell them about your own past","win":func():
		s.change_mood(6)
		s.trust_change(6)
		return "You tell them about the house, and the person who used to live in it with you. Trust +6, mood +6."})

func fog(warned: bool) -> void:
	card("Fog","Fog presses against the windows so thick the world ends at the glass. Something big walks slowly past, very close.")
	var hold = s.chance(70,[[lit(),-15,"the light glows in the fog"],[s.painted,10,"the windows are dark"],[warned,5,"the dog stayed quiet"]])
	choice({"label":"Hold your breath","sleep":true,"pct":hold.pct,"reasons":hold.reasons,
		"win":func(): return "The footsteps fade. Whatever it was, it didn't care about you.",
		"lose":func():
			s.change_mood(-6)
			return "It bumps against the camper and stays there, breathing, for an hour. Mood -6."})
	var kind := light_label()
	if kind != "":
		var look = s.chance(50,[[s.gear.has("Compass"),5,"you won't get lost"]]+light_mods(kind))
		choice({"label":"Look with the %s" % kind,"pct":look.pct,"reasons":look.reasons,
			"win":func():
				spend_light(kind)
				if s.roll(4): return "A horse! A loose horse, saddle still on. In the saddlebags: %s. It walks off into the fog." % random_loot(2)
				s.change_mood(4)
				return "A horse. A loose, gentle horse. It snorts at you and wanders off. Mood +4.",
			"lose":func():
				spend_light(kind)
				return "It's one of them, and now it has seen the light. You slam the door just in time. Health -%d." % hurt(6,10)})

func owl() -> void:
	card("Eyes in the dark","Two yellow eyes on the bonnet. An owl stares at you through the windscreen, completely still.")
	choice({"label":"Stare back","sleep":true,"win":func():
		s.change_mood(4)
		if s.roll(4): return "It drops something on the bonnet before it flies: a mouse. And a shiny ring it must have found. Your mood lifts. Mood +4."
		return "It blinks first. Then it's gone without a sound. Mood +4."})
	choice({"label":"Tap the glass","win":func():
		if s.roll(30): s.noise += 1
		return "It flaps off, screeching. Something in the trees answers."})

func abandoned_car() -> void:
	card("An abandoned car","You noticed an abandoned car twenty metres back. Now its hazard lights are blinking in the dark. Someone, or something, turned them on.")
	var kind := light_label()
	if kind != "":
		var go = s.chance(55,[[dog_ok(),10,"the dog sniffs it first"]]+light_mods(kind))
		choice({"label":"Go and check it","pct":go.pct,"reasons":go.reasons,
			"win":func():
				spend_light(kind)
				if s.roll(4): return "In the boot: a sealed first aid kit. Bandages +%d, medicine +%d." % [s.give("bandages",2),s.give("medicine",1)]
				return "The car is empty. A short circuit. You take what's in the glovebox: %s." % random_loot(1),
			"lose":func():
				spend_light(kind)
				var dmg := hurt(8,12)
				if s.roll(25): s.wound = maxi(s.wound,1)
				return "Someone is still in the back seat. Was someone. Health -%d." % dmg})
	if h.owns("Tool roll") or s.gear.has("Jumper cables"):
		choice({"label":"Pull the battery","hint":"Batteries for the lantern and flashlight","pct":80,
			"win":func(): return "You get the battery out and rig it to charge your cells. Batteries +%d." % s.give("batteries",2),
			"lose":func(): return "The terminal sparks and your hand goes numb. Health -%d." % hurt(3,5)})
	choice({"label":"Leave it blinking","sleep":true,"win":func():
		s.change_mood(-2)
		return "Orange, dark. Orange, dark. All night. Mood -2."})

# ---------- morning events ----------

func morning() -> bool:
	var day: int = h.day
	if s.snare_set:
		s.snare_set = false
		snare_check()
		return true
	if s.trader_coming:
		s.trader_coming = false
		trader()
		return true
	if s.has_weakness("wanderer") and s.roll(15):
		wanderer()
		return true
	if not s.roll(50) or day < 2: return false
	var pool := ["mushrooms","stream","tyre","tree","frost","note","tracks"]
	if dog_ok(): pool.append("dog")
	if s.roll(10): pool.append("trader")
	match pool[h.rng.randi_range(0,pool.size()-1)]:
		"mushrooms": mushrooms()
		"stream": stream()
		"tyre": flat_tyre()
		"tree": fallen_tree()
		"frost": frost()
		"note": note()
		"tracks": tracks()
		"dog": dog_find()
		"trader": trader()
	return true

func snare_check() -> void:
	var r: float = h.rng.randf()*100.0
	var good := 50.0 + (15.0 if s.has_trait("trapper") else 0.0) + (10.0 if s.has_trait("butcher") else 0.0)
	card("The snare","You walk out to the snare in the grey light.")
	if r < 4.0:
		choice({"label":"Look closer","win":func():
			s.change_mood(-3)
			return "The wire is wrapped around a hand. Just a hand. You reset the snare somewhere else. Mood -3."})
	elif r < 4.0 + good:
		choice({"label":"Take the catch","win":func():
			var n := 2 if s.roll(15) else 1
			return "A %s, still warm. Raw meat +%d. Cook it in the pot with a flame." % ["fat hare" if n == 2 else "rabbit",s.give("raw_meat",n)]})
	else:
		choice({"label":"Reset it","win":func():
			if s.gear.has("Snare") and s.roll(8):
				s.gear.lose("Snare")
				return "The snare is gone. Something chewed through the wire and took it."
			return "Empty. A few tufts of fur on the wire. Better luck tomorrow."})

func trader() -> void:
	card("A trader","A woman on a cargo bike with a trailer of jars and boxes rolls up to the camper. \"Morning. I trade. Fair deals only.\"")
	trade_buttons()

func trade_buttons() -> void:
	var deals := [
		["Food for medicine",{"food":2},"medicine",1],
		["Water for batteries",{"water":3},"batteries",1],
		["Tape for matches",{"tape":1},"matches",2],
		["Raw meat for bandages",{"raw_meat":2},"bandages",1],
		["Batteries for food",{"batteries":1},"food",2],
	]
	for d in deals:
		var deal: Array = d
		choice({"label":deal[0],"cost":deal[1],"win":func():
			var got = s.give(deal[2],deal[3])
			card("A trader","A handshake. %s +%d. \"Anything else?\"" % [s.ITEM_NAMES[deal[2]],got])
			trade_buttons()
			return null})
	if s.gear.has("Pocket watch"):
		choice({"label":"Trade the pocket watch","hint":"She loves old things","win":func():
			s.gear.lose("Pocket watch")
			card("A trader","She holds it to her ear and smiles. Food +%d, medicine +%d. \"Anything else?\"" % [s.give("food",3),s.give("medicine",1)])
			trade_buttons()
			return null})
	choice({"label":"Wave goodbye","win":func(): return "She pedals off down the road, jars clinking."})

func wanderer() -> void:
	var n := pname()
	card("An empty seat","%s's seat is empty. Their boots are gone. A note on the dashboard: BACK SOON." % n)
	choice({"label":"Wait for them","win":func():
		var r: float = h.rng.randf()
		if r < 0.6: return "Hours later they wander back, humming, with %s. \"I found a shed.\"" % random_loot(1)
		if r < 0.9: return "They come back at noon with nothing but wet boots and a sketch of a heron."
		s.trust_change(-5)
		return "They come back limping, a deep scratch down one arm. \"A dog. Just a dog.\" You hope so. Trust -5."})
	choice({"label":"Go and look for them","hint":"Costs 1 energy","win":func():
		if not h.spend_energy(): return "You're too tired to look. They come back on their own at noon."
		s.trust_change(8)
		return "You find them sketching by a stream. They're touched that you came. Trust +8, water +%d." % s.give("water",2)})

func mushrooms() -> void:
	card("Mushrooms","A ring of brown mushrooms has come up by the back wheel overnight. A few of them have white spots.")
	if s.has_trait("scholar"):
		choice({"label":"Ask Viggo which are safe","win":func():
			return "\"Those, yes. Those will kill you.\" He picks the good ones. Food +%d." % s.give("food",2)})
	var pick = s.chance(75,[[s.has_trait("farmer"),10,"Henning knows a few"]])
	choice({"label":"Pick and eat them","pct":pick.pct,"reasons":pick.reasons,
		"win":func():
			s.feed(20)
			return "Earthy and good, fried in the pot lid. Hunger eased, and food +%d for later." % s.give("food",1),
		"lose":func():
			s.sick = 2
			return "An hour later your stomach turns over. Some of them were the wrong kind. Health -%d. You're sick for a couple of days." % hurt(5,7)})
	choice({"label":"Leave them","win":func(): return "Better hungry than poisoned."})

func stream() -> void:
	card("A stream","Behind the trees you hear running water. A clear stream, cold and fast.")
	var amount := 3 + (2 if h.owns("Canteen") else 0) + (2 if s.gear.has("Water bladder") else 0)
	var safe: bool = s.gear.has("Water filter") or s.gear.has("Gravity filter") or s.gear.has("Water tablets")
	if safe:
		choice({"label":"Fill up and filter it","hint":"%d litres" % amount,"win":func():
			if s.gear.has("Water tablets") and not s.gear.has("Water filter") and not s.gear.has("Gravity filter"): s.gear.use_up("Water tablets")
			s.hydrate(20)
			return "Clean, cold water. You drink your fill. Water +%d." % s.give("water",amount)})
	if h.owns("Pot") and s.gear.can_light():
		choice({"label":"Fill up and boil it","hint":"Safe, uses a flame","win":func():
			if not s.gear.light_fire(): return "The fire won't light. You carry the water back unboiled. Water +%d." % s.give("water",amount)
			s.hydrate(20)
			return "The pot bubbles on the stove. Safe to drink. Water +%d." % s.give("water",amount)})
	var raw = s.chance(75,[])
	choice({"label":"Fill up and drink it as it is","pct":raw.pct,"reasons":raw.reasons,
		"win":func():
			s.hydrate(20)
			return "It tastes of stone and moss. Water +%d." % s.give("water",amount),
		"lose":func():
			s.give("water",amount)
			s.sick = 2
			return "Something in the water disagrees with you. Water +%d, but you're sick." % amount})

func flat_tyre() -> void:
	card("A flat tyre","The camper leans to one side. The front left tyre is flat, a nail in the tread.")
	if s.gear.has("Patch kit"):
		var patch = s.chance(90,[[s.has_trait("mechanic"),8,"Sofie does it"]])
		choice({"label":"Use the patch kit","pct":patch.pct,"reasons":patch.reasons,
			"win":func(): return "Plug, glue, pump. Good as new." + (" The pressure gauge says it's perfect." if s.gear.has("Pressure gauge") else ""),
			"lose":func(): return "The first plug won't hold. The second does. It costs you the morning. %s" % ("Energy -1." if h.spend_energy() else "")})
	var fix = s.chance(60,[[h.owns("Tool roll"),15,"you have tools"],[s.has_trait("mechanic"),20,"Sofie knows how"]])
	choice({"label":"Change it by hand","hint":"Costs 1 energy","pct":fix.pct,"reasons":fix.reasons,
		"win":func():
			h.spend_energy()
			return "You change the wheel. Your back hurts, but you can drive. Energy -1.",
		"lose":func():
			h.spend_energy()
			return "The jack slips and the wheel crushes your fingers. Health -%d, energy -1." % hurt(4,7)})
	choice({"label":"Drive slowly on it","win":func():
		s.change_mood(-4)
		s.energy_debt += 1
		return "The rim grinds all day. Your nerves are shot. Mood -4, and 1 less energy tomorrow."})

func fallen_tree() -> void:
	card("A fallen tree","A pine has come down across the road in the night, right in front of the bonnet.")
	if s.gear.has("Hand saw"):
		choice({"label":"Saw through it","win":func():
			return "An hour of sawing. The road is clear, and you have firewood for the stove. Firewood +%d." % s.give("wood",2)})
	if s.gear.has("Rope") or s.gear.has("Paracord"):
		var pull = s.chance(70,[])
		choice({"label":"Tow it with the camper","pct":pull.pct,"reasons":pull.reasons,
			"win":func(): return "The rope creaks, the tree slides. You're through.",
			"lose":func():
				s.energy_debt += 1
				return "The rope snaps and whips the side mirror. You get round in the end. 1 less energy tomorrow."})
	var around = s.chance(60,[])
	choice({"label":"Drive around through the ditch","pct":around.pct,"reasons":around.reasons,
		"win":func(): return "Two wheels in the ditch, then back on the road. Your heart is pounding.",
		"lose":func():
			h.spend_energy()
			s.change_mood(-3)
			return "You get stuck and dig yourself out. Energy -1, mood -3."})

func frost() -> void:
	card("Frost","There's ice on the inside of the windows and your water bottle is frozen. Your fingers won't bend.")
	if s.gear.can_light():
		choice({"label":"Light the stove","win":func():
			if not s.gear.light_fire(): return "No spark. You stamp your feet until the blood comes back."
			s.stove_day = h.day
			h.set_stove(true)
			s.change_mood(8)
			return "The stove crackles and the windows run with water. Mood +8, and it will be warm tonight."})
	if s.gear.has("Wool socks"):
		choice({"label":"Put on the wool socks","win":func():
			s.change_mood(3)
			return "Warm feet, warm everything. Mood +3."})
	choice({"label":"Shake it off","win":func():
		s.change_mood(-3)
		return "You rub your hands and get going. Mood -3."})

func note() -> void:
	card("A note on the windscreen","Someone left a note under the wiper in the night. Neat handwriting: \"Farm 2 km north. Water pump works. Do NOT trust the man with the grey dog.\"")
	choice({"label":"Keep the note","win":func():
		s.stop_bonus = 1
		s.change_mood(3)
		return "Someone out here is still looking out for strangers. The next stop will be better. Mood +3."})

func tracks() -> void:
	card("Tracks","Paw prints in the frost circle the camper twice, then lead into the trees. Big ones.")
	choice({"label":"Keep something to throw tonight","win":func():
		if s.roll(50): s.tonight = "ulv"
		return "You set a portion aside by the door, just in case."})

func dog_find() -> void:
	card("The dog","The dog comes trotting back from the trees, very pleased with itself, carrying something.")
	choice({"label":"See what it brought","win":func():
		var r: float = h.rng.randf()*100.0
		if r < 3.0:
			s.stop_bonus = 2
			return "A ring of keys with a tag: PHARMACY - BACK DOOR. The next stop will be a lot better."
		if r < 55.0: return "A rabbit. Good dog. Raw meat +%d." % s.give("raw_meat",1)
		if r < 85.0:
			s.change_mood(3)
			return "An old trainer, chewed to bits. You laugh anyway. Mood +3."
		return "A torn first aid bag with one clean roll inside. Bandages +%d." % s.give("bandages",1)})
