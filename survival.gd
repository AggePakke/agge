extends RefCounted
# Still Here v16 survival rules.
# One place for mood, the item pipeline, chance rolls, door visitors,
# the single passenger (trust, traits, hidden bites) and night events.
# Every chance shown to the player is computed by chance() so the
# number on the button and the actual roll always agree.

const Who := preload("res://characters.gd")
static var ROSTER: Array = [
	{"id":"asha","name":"Asha","sprite":"passenger_asha",
	 "intro":"Hello? I'm a nurse. I haven't eaten since yesterday.",
	 "story":"I worked in the ER in Duluth until the power ran out. Since then I've been walking along the road.",
	 "story2":"The last night at the hospital we locked the doors from the inside. I still hear the knocking.",
	 "story3":"I had a brother in Minneapolis. If you ever drive that way... no. Forget it. It's been too long.",
	 "help":"heal","help_text":"Ask Asha to look at your wounds",
	 "wants":["blanket","hot_meal","medicine"],
	 "trait":"nurse","trait_text":"Nurse: bandages heal more, she treats bites better, and she checks a wound at the door with her own kit.",
	 "weak":"worrier","weak_text":"Worrier: mood drops a little every night.","honest":0.85},
	{"id":"bent","name":"Walt","sprite":"passenger_beanie",
	 "intro":"Evening. I can set snares and clean fish, if you need it.",
	 "story":"I lived in a cabin up on Lake Superior. I've got by on what I could catch.",
	 "story2":"My wife used to laugh at my snares. Now they're the only reason I'm alive.",
	 "story3":"There's a fish camp on Rainy Lake with a smokehouse. If the world ever calms down, that's where I'm going.",
	 "help":"snare","help_text":"Ask Walt to set a snare tonight",
	 "wants":["food","hot_meal","stove"],
	 "trait":"trapper","trait_text":"Trapper: finds extra food at stops, may catch something in the morning, and fishes for you.",
	 "weak":"hungry","weak_text":"Big appetite: eats two portions every night.","honest":0.6},
	# The rest of what Casey says is in characters.gd.
	{"id":"casey","name":"Casey","sprite":"passenger_mechanic",
	 "intro":"Shh. SHH. Not you. Her. ...She says you brake like a coward. She says I can get in.",
	 "story":"I ran a pit crew. Four tires in nineteen seconds. People think I'm good with cars. I just do what they tell me.",
	 "story2":"I can hear all of them. The dead ones by the road are the loudest. They want to know why.",
	 "story3":"Six people were waiting at the bridge. The truck said keep driving. So I kept driving. She's never been wrong, you know. She's never been wrong.",
	 "help":"fix","help_text":"Ask Casey to patch something together",
	 "wants":["batteries","music","water"],
	 "trait":"mechanic","trait_text":"Mechanic: tape always holds, wrecks give up more, and works on the engine for you. The engine asks for it.",
	 "weak":"impatient","weak_text":"Impatient: loses trust twice as fast.","honest":0.75},
	{"id":"karsten","name":"Marcus","sprite":"passenger_burgundy",
	 "intro":"Easy. I've stood guard before. I just want out of the dark.",
	 "story":"I was a guard at a warehouse in Thunder Bay. In the end there was nothing left to guard.",
	 "story2":"I let people in, at the warehouse. Too many. One of them was bitten.",
	 "story3":"I don't sleep much. Somebody has to listen. Might as well be me.",
	 "help":"watch","help_text":"Ask Marcus to keep watch tonight",
	 "wants":["food","stove","water"],
	 "trait":"guard","trait_text":"Guard: better odds against threats at night.",
	 "weak":"temper","weak_text":"Short fuse: arguments happen more often.","honest":0.55},
	{"id":"jun","name":"Jun","sprite":"passenger_jun",
	 "intro":"Sorry. I haven't seen anyone in three days. Can I talk to you?",
	 "story":"I was a scout leader. I know where to find water, and how to keep quiet.",
	 "story2":"Twelve kids on a camping trip when it started. We got every one of them to their parents.",
	 "story3":"I talk too much when I'm scared. You've probably noticed.",
	 "help":"water","help_text":"Ask Jun to find water",
	 "wants":["music","hot_meal","blanket"],
	 "trait":"scout","trait_text":"Scout: more water from tanks, quieter at night, and fetches water for you.",
	 "weak":"cough","weak_text":"Cough: an old cold that can look like something worse.","honest":0.9},
	{"id":"mira","name":"Mira","sprite":"passenger_mira",
	 "intro":"Hi! I saw your light. Is there room for one more? I don't take up much space.",
	 "story":"I came from the rest stop. There were a lot of us, but the others went north.",
	 "story2":"They went north without me. I was asleep. I tell myself they thought I was already gone.",
	 "story3":"If we find a working phone, I want to call my own voicemail. Just to hear what I used to sound like.",
	 "help":"cheer","help_text":"Ask Mira for a distraction",
	 "wants":["music","hot_meal","food"],
	 "trait":"optimist","trait_text":"Optimist: mood rises every night.",
	 "weak":"loud","weak_text":"Talks loudly: searches make noise more often.","honest":0.7},
	{"id":"henning","name":"Earl","sprite":"passenger_older_man",
	 "intro":"I'm too old to sleep in a ditch. Have you got room on the floor?",
	 "story":"I had a farm outside Brainerd. I know how to keep warm and catch rainwater.",
	 "story2":"I buried my dog behind the barn the second week. Best friend I ever had.",
	 "story3":"Rain comes from the west here. Anything that holds water, set it out before dark.",
	 "help":"forage","help_text":"Ask Earl to forage by the road",
	 "wants":["blanket","stove","water"],
	 "trait":"farmer","trait_text":"Farmer: no cold damage from leaks, more water from rain, and cuts firewood for you.",
	 "weak":"frail","weak_text":"Frail: drinks two liters every night.","honest":0.8},
	{"id":"inger","name":"Doris","sprite":"passenger_older_woman",
	 "intro":"I've got pills in my bag. I'll share them if I can come in from the cold.",
	 "story":"I was a pharmacist for forty years. I can tell which pills are still good.",
	 "story2":"People robbed the pharmacy the first night. I hid the good stuff in the ceiling.",
	 "story3":"My husband is in a nursing home in Hibbing. I don't want to know. I want to know.",
	 "help":"pills","help_text":"Ask Doris to sort her pills",
	 "wants":["blanket","water","stove"],
	 "trait":"pharmacist","trait_text":"Pharmacist: finds medicine more often, bandages heal more, and medicine works better with her dosing.",
	 "weak":"knees","weak_text":"Bad knees: can't help barricading.","honest":0.85},
	{"id":"preben","name":"Frank","sprite":"passenger_butcher_happy",
	 "poses":{"stand":"passenger_butcher_happy","sad":"passenger_butcher_sad","cross":"passenger_butcher_crossed",
		"sit":"passenger_butcher_sit","sitsad":"passenger_butcher_sitsad","sitcross":"passenger_butcher_sitcross"},
	 "intro":"Evening! Frank. I had the butcher shop in Ely. I can turn a rabbit into three dinners.",
	 "story":"Thirty years behind the counter. Everybody in town knew my sausages. Now nobody's left to buy them.",
	 "story2":"I gave the whole cold room away the first week. People queued around the block. I'd do it again.",
	 "story3":"My daughter was at college in Chicago. I tell myself the trains were still running when it started.",
	 "help":"butcher","help_text":"Ask Frank to prepare meat",
	 "wants":["hot_meal","stove","food"],
	 "trait":"butcher","trait_text":"Butcher: raw meat goes further and is always safe, and he can hunt small game.",
	 "weak":"grief","weak_text":"Grieving: mood drops at night unless you talked with him that day.","honest":0.8},
	{"id":"viggo","name":"Ellis","sprite":"passenger_scholar_happy",
	 "poses":{"stand":"passenger_scholar_happy","sad":"passenger_scholar_sad","cross":"passenger_scholar_crossed",
		"sit":"passenger_scholar_sit","sitsad":"passenger_scholar_sitsad","sitcross":"passenger_scholar_sitcross"},
	 "intro":"Good evening. Ellis. I worked at the county museum in Grand Rapids. I can read maps, plants and weather.",
	 "story":"Curator of natural history. Mushrooms, birds, old roads. Turns out that is useful now.",
	 "story2":"I locked myself in the archive for nine days. The papers kept me sane. Mostly.",
	 "story3":"Every place we pass has a story. Someone should write it down. I think that someone is you.",
	 "help":"study","help_text":"Ask Ellis to study the map",
	 "wants":["music","blanket","hot_meal"],
	 "trait":"scholar","trait_text":"Scholar: knows safe plants and mushrooms, reads the radio and maps, and reads road signs better.",
	 "weak":"clumsy","weak_text":"Clumsy: sometimes knocks over the water at night.","honest":0.9},
	{"id":"ejnar","name":"Gus","sprite":"passenger_farmer_happy",
	 "poses":{"stand":"passenger_farmer_happy","sad":"passenger_farmer_sad","cross":"passenger_farmer_crossed",
		"sit":"passenger_farmer_sit","sitsad":"passenger_farmer_sitsad","sitcross":"passenger_farmer_sitcross"},
	 "intro":"Gus. I built half the barns around here. I can make that door hold, if you let me in.",
	 "story":"Carpenter for fifty-one years. Never once used a nail gun. Hands and a hammer.",
	 "story2":"I boarded up my own house so well I couldn't get back in. Slept in the shed instead.",
	 "story3":"My hands shake now. But they still know where a beam wants to go.",
	 "help":"reinforce","help_text":"Ask Gus to reinforce the door",
	 "wants":["stove","food","blanket"],
	 "trait":"carpenter","trait_text":"Carpenter: barricades hold better, he reinforces the door without tape, and builds camper upgrades for you.",
	 "weak":"snorer","weak_text":"Snores: on bad nights the noise carries further.","honest":0.75},
	{"id":"tove","name":"Ruth","sprite":"passenger_painter",
	 "intro":"I'm Ruth. I paint. Used to, anyway. I haven't talked to anyone in a week.",
	 "story":"I had a studio above the bakery in Grand Marais. The smell of bread and turpentine. I miss both.",
	 "story2":"I painted every face I saw in the first month. So someone would remember them.",
	 "story3":"When this is over I want to paint the road. All of it. With you driving.",
	 "help":"paint","help_text":"Ask Ruth to paint",
	 "wants":["music","water","hot_meal"],
	 "trait":"painter","trait_text":"Painter: can black out the windows so lights don't draw anything in, and lifts your mood.",
	 "weak":"wanderer","weak_text":"Wanders: sometimes slips out at dawn and comes back hours later.","honest":0.7},
	# v57: Codex' new visitors. They only show up once their sprite is in art/.
	{"id":"dale","name":"Dale","sprite":"passenger_trucker",
	 "intro":"Easy. I drove a rig for thirty years. I know what a sick engine sounds like, and yours is sick.",
	 "story":"I was hauling paper to Thunder Bay when the radio went strange. I left the truck on the highway with the keys in it.",
	 "story2":"I used to sleep in the cab at truck stops. Every one of them is dark now. I counted eleven.",
	 "story3":"My daughter lives in Winnipeg. Lived. I keep saying it wrong.",
	 "help":"fix","help_text":"Ask Dale to look at the engine",
	 "wants":["hot_meal","food","stove"],
	 "trait":"mechanic","trait_text":"Mechanic: tape always holds, wrecks give up more, and works on the engine for you.",
	 "weak":"snorer","weak_text":"Snorer: the dead hear him some nights.","honest":0.8},
	{"id":"kenzie","name":"Kenzie","sprite":"passenger_teen",
	 "intro":"Don't shoot. I'm fast and I'm quiet and I don't eat much. Mostly true.",
	 "story":"Our hockey team was on a bus to a tournament in Fort Frances. I was the only one who ran the right way.",
	 "story2":"I kept the stick. I don't know why. It's not even a good stick.",
	 "story3":"Coach said if we ever got split up, meet at the rink. I don't think anyone's at the rink.",
	 "help":"water","help_text":"Ask Kenzie to scout for water",
	 "wants":["music","food","hot_meal"],
	 "trait":"scout","trait_text":"Scout: more water from tanks, quieter at night, and fetches water for you.",
	 "weak":"impatient","weak_text":"Impatient: loses trust twice as fast.","honest":0.7},
	{"id":"tom","name":"Father Tom","sprite":"passenger_priest",
	 "intro":"Peace be with you. Or at least, quiet. I'd settle for quiet.",
	 "story":"I had a small parish outside Ely. At the end, people came to the church because it had a bell, and the bell drew them in.",
	 "story2":"I rang it every hour for three days so people could find us. So could they.",
	 "story3":"I don't know what I believe anymore. I still say the words at night. It helps me, if nothing else.",
	 "help":"cheer","help_text":"Sit with Father Tom for a while",
	 "wants":["blanket","hot_meal","music"],
	 "trait":"optimist","trait_text":"Optimist: mood rises every night, and strangers at the door tell a priest the truth more often.",
	 "weak":"frail","weak_text":"Frail: needs twice the water.","honest":0.95}
] + Who.ROSTER

const EVENT_TITLES := {
	"regn":"Rain on the roof","laek":"The roof hatch leaks","vandrere":"Something at the door",
	"dyr":"Rummaging outside","stille":"A quiet night","fred":"The night passes","banken":"A knock at the door",
	"skaenderi":"An argument","forvandling":"The passenger has changed",
	"ulv":"A wolf in the clearing","kulde":"The cold comes in","rotter":"Scratching under the floor",
	"lys":"Headlights on the road","raab":"A voice in the woods","storm":"A storm","gale":"The storm","vildsvin":"Wild boar",
	"hjort":"A deer by the camper","vindue":"A face at the rear window","stjerner":"A clear sky",
	"soevnloes":"Sleepless","radiostemme":"A voice on the radio","hare":"Something small under the camper",
	"hagl":"Hail","mareridt":"A nightmare","koeleskab":"The fridge door at night","betro":"A confession",
	"taage":"Fog","ugle":"Eyes in the dark","bil":"An abandoned car",
	"tag":"Something on the roof","roeg":"Smoke","skud":"Gunshots","hund":"A dog barking",
	"strom":"The lights die","under":"Something under the camper","tyv":"A hand at the window",
	"m_deer":"The deer that doesn't blink","m_wolf":"Digging at the door","m_bear":"The camper rocks",
	"m_woman":"A pale woman at the glass","m_woman2":"She came back","m_stag1":"Antlers at the tree line",
	"m_stag2":"It followed you","m_stag3":"It's here","m_pointer":"The one who points",
	"m_child":"A child crying","m_freeze":"The water jug freezes","m_horde":"They came",
	"f_rustle":"Something on the step","f_crate":"A crate in the trees","f_stranger":"A voice outside",
	"f_roadkill":"Something hit on the road","f_cat":"The cat brought something","f_barrel":"A full rain barrel",
	"f_farm":"A light in a farmhouse","r_door":"Someone you know at the door","r_final":"They came back",
	"p_mother":"A mother and a boy","p_hoard":"Tins in a bag","p_fever":"A fever","p_arc":"Something they want to ask","p_own":"Their night",
	"t_count":"Knocking","t_vigil":"Awake",
	"l_ice":"Lights on the ice","l_herd":"They walk past","l_drift":"Under the snow"
}
const RADIO_HINTS := {
	"regn":"... showers over the Arrowhead tonight ... put something out for the water ...",
	"laek":"... strong wind and rain ... check roofs and hatches ...",
	"vandrere":"... groups moving along the country roads after dark ... turn off your lights ...",
	"dyr":"... wild animals moving towards settlements ... don't leave food outside ...",
	"stille":"... a calm night expected ... clear skies ...",
	"banken":"... survivors seeking shelter ... be careful who you let in ...",
	"ulv":"... wolf packs seen near the forests ... keep pets inside ...",
	"kulde":"... frost tonight, temperatures well below zero ...",
	"storm":"... gale warning for the west coast ... secure loose objects ...",
	"hagl":"... heavy showers with hail ...",
	"lys":"... vehicles moving at night ... not all of them are friendly ...",
	"vildsvin":"... wild boar in the fields ... do not approach ...",
	"taage":"... dense fog tonight ... visibility under thirty feet ...",
	"stjerner":"... clear skies, a cold and quiet night ...",
	"m_wolf":"... sick animals reported along the logging roads ... do not let them bite ...",
	"m_bear":"... bears coming down to the camps ... keep food sealed ...",
	"m_freeze":"... hard frost tonight, the coldest of the month ...",
	"m_horde":"... a large group moving east along the highway ...",
	"m_deer":"... deer acting strangely near the roads ... do not eat what you find ..."
}

var h
var mood := 60
var medicine := 1
var medkits := 0      # v66: a full kit treats a wound and sickness both
var matches := 2
var stove_day := -1
var noise := 0
var tonight := ""
var dog_fed_day := -1
var cat_day := -1
var radio_day := -1
var meal_day := -1
var talk_day := -1
var energy_debt := 0
# v57 (Agge): body warmth replaces the mood meter on the HUD. Mood still
# exists underneath, but it is only ever told in words.
var warmth := 75
var starving_nights := 0
var run_salt := 0   # v58: decides which stops have water
# Personal needs, 0-100. Supplies (fridge portions, jug litres) are separate.
var satiety := 70
var hydration := 75
const NIGHT_HUNGER := 26
const NIGHT_THIRST := 47
const ACTION_HUNGER := 3
const ACTION_THIRST := 3
var visitor := {}
var passenger := {}
var seen := []
var current_event := ""
var card: Control
var card_title: Label
var card_pic: TextureRect
var card_body: Label
var card_choices: HFlowContainer
var game_over := false
var live_choices := []
var sleep_pill: Button
var prepared_title: Label
var prepared_row: HFlowContainer
# v31: night and morning events, gear and talk live in their own files.
var ev
var monsters
var last_stop := -1      # v37: where we slept last night
var stay_nights := 0     # nights in a row at the same stop
var told_tier := 0
var gear
var result_title := ""
var morning_active := false
var raw_meat := 0
var wood := 0
# v0.94 (Agge): sticks light a fire, firewood keeps it going. Anybody can pick
# up sticks, so there is always a way to get started.
var sticks := 2
const STICK_CAP := 4
var wound := 0          # nights an untreated wound has festered (0 = none)
var talk_paid_day := -1
var sick := 0           # nights of stomach sickness left
# v75 (Agge): three kinds of hurt, each with its own cure. A cut wants a
# bandage, a fever wants medicine (and warmth), a sprained ankle wants
# strapping with tape. None of them is explained; the body says it.
var fever := 0          # nights of fever left
var sprain := 0         # days until the ankle holds
var strapped := false
var snare_set := false
var snare_stop := -1
var charm := false
var painted := false
var watch_night := -1
var reinforced_night := -1
var rain_bonus := 0
var stop_bonus := 0
# v68: a tip names the kind of place ahead ("house" for the farm note).
var next_kind := ""
var pharmacy_keys := false
var note_seen := false
var trader_coming := false
var dog_hurt := 0
var last_events := []
var talks_today := 0
var talk_topics_day := -1
var help_day := -1
var music_day := -1
var wash_day := -1
var write_day := -1
var scout_day := -1
var map_day := -1
var tea_day := -1
var walkie_day := -1
var wanderer_out := false
var log_lines := []
var jobs
var outing   # v69: packing and going out (expedition.gd)
var place   # v67: where you are, and what's left of it
var camp_fire_day := -1    # v67: a fire outside tonight keeps animals off
var fire_warm_day := -1    # v67: sat by it before bed
var stove_wood_day := -1   # v67: the stove only lasts the night on real wood
# v74 (Agge: prepare for winter): wood cut in the snow is wet. It hisses,
# smokes and gives half the heat until it has dried a night by a lit stove.
# Wood stacked before the snow stays dry.
var wet_wood := 0
var stove_wet_day := -1
var goals
var horde
var fortune   # v55: risk and reward nights
var seasons   # v56: winter
var pace      # v0.91: what comes when
var evening   # v56: before you sleep
var story     # v57: Cal
var scars     # v57: marks the nights leave on the camper
var rival     # v57: the one who keeps coming back
var people    # v57: wounds, liars, hard choices about people
var keep      # v69: polaroids, last wishes, letters, the old dog
var late      # v69b: nights only on the late, frozen road
var after_card: Callable
# v47: every run gets its own mix of nights. Some events lean common, some
# rare, some never come at all, and some runs are quieter than others.
var event_bias := {}
var peace_weight := 0
var visitor_rate := 20
var day_rate := 50
# v51: water you can carry or hand over. Bottles are filled from the tank.
var bottles_full := 0
# v53: camper upgrades and the scrap they are built from.
var upgrades := {}
var scrap := 0
var up
var bottles_empty := 0
# v49: the diary. Each morning gets a first-person page about the night.
var diary := []
var diary_unread := false
func diary_hints(i: int) -> Array:
	var hints: Array = preload("res://diary.gd").HINTS
	return hints[i] if i < hints.size() else []
var night_snap := {}
var night_choice := {}
var night_event := ""
var edge_day := -1   # v72: the figure at the edge of the peephole
var last_day_events := []
var rare_left := []

func setup(host) -> void:
	h = host
	roll_run_mix()
	tonight = pick_first_night()
	build_card()
	ev = preload("res://events.gd").new()
	ev.setup(self)
	rare_left = ev.rare.roll_run()
	monsters = preload("res://monsters.gd").new()
	monsters.setup(self)
	gear = preload("res://gear.gd").new()
	gear.setup(self)
	goals = preload("res://goals.gd").new()
	goals.setup(self)
	horde = preload("res://horde.gd").new()
	horde.setup(self)
	up = preload("res://upgrades.gd").new()
	up.setup(self)
	jobs = preload("res://dayjobs.gd").new()
	jobs.setup(self)
	pace = preload("res://pace.gd").new()
	pace.setup(self)
	outing = preload("res://expedition.gd").new()
	h.add_child(outing)
	outing.setup(self)
	fortune = preload("res://fortune.gd").new()
	fortune.setup(self)
	seasons = preload("res://seasons.gd").new()
	seasons.setup(self)
	evening = preload("res://evening.gd").new()
	evening.setup(self)
	place = preload("res://places.gd").new()
	place.setup(self)
	story = preload("res://story.gd").new()
	story.setup(self)
	scars = preload("res://scars.gd").new()
	scars.setup(self)
	rival = preload("res://rival.gd").new()
	rival.setup(self)
	run_salt = h.rng.randi()
	people = preload("res://people.gd").new()
	people.setup(self)
	late = preload("res://late.gd").new()
	late.setup(self)
	keep = preload("res://keepsakes.gd").new()
	keep.setup(self)
	block = preload("res://roadblock.gd").new()
	block.setup(self)
	gale = preload("res://gale.gd").new()
	gale.setup(self)
	quiet = preload("res://quiet.gd").new()
	quiet.setup(self)
	walker = preload("res://walker.gd").new()
	walker.setup(self)

# ---------- Item pipeline ----------

func amount(id: String) -> int:
	match id:
		"food": return h.food
		"water": return h.water
		"tape": return h.tape
		"bandages": return h.bandages
		"batteries": return h.batteries
		"dog_food": return h.dog_food
		"blankets": return h.blankets
		"medicine": return medicine
		"medkit": return medkits
		"matches": return matches
		"flashlight": return h.flashlight_uses if h.has_flashlight else 0
		"raw_meat": return raw_meat
		"wood": return wood
		"sticks": return sticks
		"scrap": return scrap
		"bottle": return bottles_full
		"empty_bottle": return bottles_empty
	return 0

func rng_int(a: int, b: int) -> int:
	return h.rng.randi_range(a,b)

func food_cap() -> int:
	return 16 if upgrades.has("rack") else 12

func bottle_cap() -> int:
	return 8 if upgrades.has("rack") else 6

func give(id: String, n: int) -> int:
	var before := amount(id)
	var cap: int = {"water":h.WATER_CAPACITY,"tape":3,"bandages":3,"batteries":3,"dog_food":3,"blankets":2,"medicine":3,"medkit":2,"matches":4,"flashlight":3,"raw_meat":4,"wood":6,"sticks":STICK_CAP,"bottle":bottle_cap()-bottles_empty,"empty_bottle":bottle_cap()-bottles_full,"scrap":10,"food":food_cap()}.get(id,99)
	var after := clampi(before + n,0,cap)
	if id == "raw_meat" and after < before and monsters != null: monsters.meat_removed(before-after)
	match id:
		"food": h.food = after
		"water": h.water = after
		"tape": h.tape = after
		"bandages": h.bandages = after
		"batteries": h.batteries = after
		"dog_food": h.dog_food = after
		"blankets": h.blankets = after
		"medicine": medicine = after
		"medkit": medkits = after
		"matches": matches = after
		"flashlight": h.flashlight_uses = after
		"raw_meat": raw_meat = after
		"sticks": sticks = after
		"wood":
			wood = after
			if after > before and seasons != null and seasons.winter: wet_wood += after - before
			wet_wood = clampi(wet_wood,0,wood)
		"bottle": bottles_full = after
		"scrap": scrap = after
		"empty_bottle": bottles_empty = after
	h.update_status()
	return after - before

const ITEM_NAMES := {
	"food":"food","water":"liters of water","tape":"tape","bandages":"bandage","batteries":"batteries",
	"dog_food":"dog food","blankets":"emergency blanket","medicine":"medicine","medkit":"medkit","matches":"matches","flashlight":"flashlight",
	"raw_meat":"raw meat","wood":"firewood","sticks":"sticks","bottle":"bottles of water","empty_bottle":"empty bottle","scrap":"scrap"
}

func cost_text(cost: Dictionary) -> String:
	var parts := []
	for id in cost:
		parts.append(("%d %s" % [cost[id],ITEM_NAMES[id]]) if cost[id] > 1 else ITEM_NAMES[id])
	return ", ".join(parts)

func can_pay(cost: Dictionary) -> bool:
	for id in cost:
		if amount(id) < cost[id]: return false
	return true

func pay(cost: Dictionary) -> void:
	for id in cost: give(id,-cost[id])

# ---------- Mood and chance ----------

func change_mood(delta: int) -> void:
	mood = clampi(mood + delta,0,100)
	h.update_status()

func mood_word() -> String:
	if mood >= 75: return "Hopeful"
	if mood >= 50: return "Calm"
	if mood >= 25: return "Tense"
	return "Hopeless"

func has_trait(id: String) -> bool:
	if passenger.is_empty() or passenger.trait != id or away(): return false
	# v57: a liar can't do what they said; a sick passenger can't do anything yet.
	return not passenger.get("liar",false) and int(passenger.get("sick_until",0)) <= h.day

func has_weakness(id: String) -> bool:
	return not passenger.is_empty() and passenger.weak == id and not away()

# v44: the passenger is out on an expedition.
func away() -> bool:
	return not passenger.is_empty() and int(passenger.get("away",0)) > 0

func dog_ready() -> bool:
	return dog_fed_day == h.day or dog_fed_day == h.day - 1

# mods: Array of [active: bool, delta: int, reason: String]
func chance(base: int, mods: Array) -> Dictionary:
	var pct := base
	var reasons := []
	var all_mods := mods.duplicate()
	all_mods.append([mood >= 75,5,"good mood"])
	all_mods.append([mood < 25,-10,"bad mood"])
	all_mods.append([charm,5,"luck"])
	all_mods.append([sick > 0,-5,"you feel sick"])
	all_mods.append([fever > 0,-8,"the fever"])
	for m in all_mods:
		if m[0]:
			pct += m[1]
			reasons.append(("helps: " if m[1] > 0 else "hurts: ") + who_did(str(m[2])))
	return {"pct":clampi(pct,5,95),"reasons":reasons}

# v68 (continuity): reason texts were written for one passenger per trait
# ("Dale seals it"). Several people share a trait, so put in the real name.
func who_did(text: String) -> String:
	if passenger.is_empty(): return text
	for p in ROSTER:
		var other: String = p.name
		if other == passenger.name or not text.contains(other): continue
		# Whole names only: "Earl" is not in "Early", nor "Hank" in "Thanks".
		var re := RegEx.create_from_string("\\b%s\\b" % other)
		if re.search(text) != null: return re.sub(text,str(passenger.name),true)
	return text

func roll(pct: int) -> bool:
	return h.rng.randf()*100.0 < pct

# ---------- Event text (top of screen, no box) ----------

func build_card() -> void:
	card = Control.new()
	card.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var shade := TextureRect.new()
	var grad := Gradient.new()
	grad.set_color(0,Color(0,0,0,0.6))
	grad.set_color(1,Color(0,0,0,0))
	var tex := GradientTexture2D.new()
	tex.gradient = grad
	tex.fill_from = Vector2(0,0)
	tex.fill_to = Vector2(0,1)
	tex.width = 8
	tex.height = 64
	shade.texture = tex
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shade.stretch_mode = TextureRect.STRETCH_SCALE
	shade.position = Vector2(0,0)
	shade.size = Vector2(1280,330)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(shade)
	var box := VBoxContainer.new()
	box.position = Vector2(190,94)
	box.size = Vector2(900,0)
	box.add_theme_constant_override("separation",12)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(box)
	card_title = Label.new()
	card_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	card_title.add_theme_font_size_override("font_size",15)
	card_title.add_theme_color_override("font_color",Color("8c2f24"))
	# v0.91: the text is on a sheet of paper, not on the picture.
	card_paper = PanelContainer.new()
	card_paper.add_theme_stylebox_override("panel",h.ui.paper(Color("ddcca2"),Color("8a6f48"),9))
	card_paper.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	card_paper.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(card_paper)
	card_box = box
	var sheet := VBoxContainer.new()
	sheet.add_theme_constant_override("separation",5)
	sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card_paper.add_child(sheet)
	card_title.add_theme_font_override("font",h.ui.font_bold)
	sheet.add_child(card_title)
	# v62: a picture for the rare sights (Codex' sprites), hidden otherwise.
	card_pic = TextureRect.new()
	card_pic.custom_minimum_size = Vector2(700,130)
	card_pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	card_pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	card_pic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	card_pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card_pic.hide()
	sheet.add_child(card_pic)
	card_body = Label.new()
	card_body.custom_minimum_size.x = 700
	card_body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	card_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	card_body.add_theme_font_size_override("font_size",22)
	card_body.add_theme_font_override("font",h.ui.font)
	card_body.add_theme_color_override("font_color",h.ui.PENCIL)
	sheet.add_child(card_body)
	# v35, "You are prepared": items that fit this event, as picture tiles.
	prepared_title = Label.new()
	prepared_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	prepared_title.add_theme_font_size_override("font_size",20)
	prepared_title.add_theme_color_override("font_color",Color("9fe08a"))
	prepared_title.add_theme_font_override("font",h.ui.font_bold)
	prepared_title.add_theme_stylebox_override("normal",h.ui.tape_style())
	prepared_title.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(prepared_title)
	prepared_row = HFlowContainer.new()
	prepared_row.alignment = FlowContainer.ALIGNMENT_CENTER
	prepared_row.custom_minimum_size.x = 900
	prepared_row.add_theme_constant_override("h_separation",10)
	prepared_row.add_theme_constant_override("v_separation",8)
	box.add_child(prepared_row)
	card_choices = HFlowContainer.new()
	card_choices.alignment = FlowContainer.ALIGNMENT_CENTER
	card_choices.custom_minimum_size.x = 900
	card_choices.add_theme_constant_override("h_separation",12)
	card_choices.add_theme_constant_override("v_separation",8)
	box.add_child(card_choices)
	sleep_pill = Button.new()
	sleep_pill.position = Vector2(22,644)
	sleep_pill.icon = moon_icon()
	sleep_pill.add_theme_constant_override("h_separation",10)
	sleep_pill.add_theme_font_size_override("font_size",17)
	card.add_child(sleep_pill)
	h.add_child(card)
	card.hide()

func moon_icon() -> Texture2D:
	var img := Image.create(22,22,false,Image.FORMAT_RGBA8)
	for y in 22:
		for x in 22:
			var p := Vector2(x+0.5,y+0.5)
			var inside := p.distance_to(Vector2(11,11)) < 9.0 and p.distance_to(Vector2(15,8)) > 7.5
			if inside: img.set_pixel(x,y,Color("f3e3a8"))
	return ImageTexture.create_from_image(img)

# v57 (Agge): mood has no meter any more, so it isn't counted in text either.
# "Health -7, mood -8." becomes "Health -7." and "Mood +6." disappears.
var mood_rx: RegEx
var mood_rx2: RegEx
var num_rx: RegEx
# v63 (Agge): no numbers for the body either. "Health -6" becomes words.
func health_words(sign_s: String, n: int) -> String:
	if sign_s == "+":
		if n <= 5: return "You feel a little better"
		if n <= 14: return "You feel better"
		return "You feel much better"
	if n <= 4: return "It hurts a little"
	if n <= 9: return "You're hurt"
	if n <= 19: return "You're badly hurt"
	return "You're very badly hurt"

# v67 (Agge): no numbers for supplies either. "Water +3." reads "Some water."
var res_rx: RegEx
func resource_words(text: String) -> String:
	if res_rx == null:
		res_rx = RegEx.new()
		res_rx.compile("(?i)\\b(dog food|raw meat|firewood|food|water|scrap|fuel|bandages|batteries|tape|matches|bandage|medicine|wood|daylight|emergency blanket|blankets?) ([+-])(\\d+)( \\(\\d+\\))?")
	var m := res_rx.search(text)
	var guard := 0
	while m != null and guard < 12:
		guard += 1
		var what := m.get_string(1).to_lower()
		var n := int(m.get_string(3))
		var rep := ""
		if m.get_string(2) == "-": rep = ("fewer " if what in ["batteries","bandages","matches","blankets"] else "less ") + what
		elif n == 0: rep = "no room for more " + what
		elif what.contains("blanket"): rep = "an emergency blanket" if n <= 1 else "a few blankets"
		elif what in ["batteries","bandages","matches"]: rep = ("a few " if n <= 3 else "plenty of ") + what
		elif what == "bandage": rep = "a bandage" if n <= 1 else "a few bandages"
		else: rep = ("a little " if n <= 1 else ("some " if n <= 3 else "plenty of ")) + what
		var before := text.substr(0,m.get_start()).strip_edges(false,true)
		if before == "" or before.ends_with(".") or before.ends_with("!") or before.ends_with("?") or before.ends_with("\"") or before.ends_with(":"):
			rep = rep[0].to_upper() + rep.substr(1)
		text = text.substr(0,m.get_start()) + rep + text.substr(m.get_end())
		m = res_rx.search(text)
	if zero_rx == null:
		zero_rx = RegEx.new()
		zero_rx.compile("(?i),?\\s*\\b(dog food|raw meat|firewood|food|water|scrap|fuel|bandages|batteries|tape|matches|medicine) 0\\b")
		count_rx = RegEx.new()
		count_rx.compile("\\b(\\d{1,2}) (?=[a-z])")
	text = zero_rx.sub(text,"",true)
	m = count_rx.search(text)
	guard = 0
	while m != null and guard < 12:
		guard += 1
		text = text.substr(0,m.get_start()) + number_word(int(m.get_string(1))) + " " + text.substr(m.get_end())
		m = count_rx.search(text)
	return text

var zero_rx: RegEx = null
var count_rx: RegEx = null
const NUMBER_WORDS := ["no","one","two","three","four","five","six","seven","eight","nine","ten","eleven","twelve"]
func number_word(n: int) -> String:
	return NUMBER_WORDS[n] if n >= 0 and n < NUMBER_WORDS.size() else "a lot of"

func words(text: String) -> String:
	# Keep "..." in speech; the clean-up below folds ".." into ".".
	return words_inner(text.replace("...","\u2026")).replace("\u2026","...")

func words_inner(text: String) -> String:
	text = resource_words(text)
	if num_rx == null:
		num_rx = RegEx.new()
		num_rx.compile("(?i)(^|[.,!?]\\s*|\\s+and\\s+|\\s+)(health|trust|hunger|thirst) ([+-])(\\d+)")
	var m := num_rx.search(text)
	var guard := 0
	while m != null and guard < 12:
		guard += 1
		var lead := m.get_string(1)
		var stat := m.get_string(2).to_lower()
		var rep := ""
		if stat == "health":
			var w := health_words(m.get_string(3),int(m.get_string(4)))
			if m.get_start() == 0: rep = w
			elif lead.strip_edges() == "" or lead.strip_edges() in [",","and"]: rep = ". " + w
			else: rep = lead + w
		else:
			rep = lead if lead.strip_edges() in [".","!","?"] else ""
		text = text.substr(0,m.get_start()) + rep + text.substr(m.get_end())
		m = num_rx.search(text)
	text = text.replace(". .",".").replace("..",".").replace(" .",".").replace(",.",".")
	if not text.containsn("mood"): return text
	if mood_rx == null:
		mood_rx = RegEx.new()
		mood_rx.compile("(?i)(,| and) mood [+-]\\d+(\\s+(now|more|each night|every night))?")
		mood_rx2 = RegEx.new()
		mood_rx2.compile("(?i)\\s*\\bmood [+-]\\d+(\\s+(now|more|each night|every night))?([.,]( and)?)?")
	var out := mood_rx.sub(text,"",true)
	out = mood_rx2.sub(out,"",true)
	out = out.replace("  "," ").replace(" .",".").replace("()","").replace("( )","").replace("..",".").strip_edges()
	if out.length() > 0: out = out[0].to_upper() + out.substr(1)
	return out

# v68: review only. With STILL_HERE_TEXTLOG set, every card and message is
# written to that file with what you had, so continuity can be checked.
var text_log := ""
func log_text(kind: String, text: String) -> void:
	if text_log == "":
		text_log = OS.get_environment("STILL_HERE_TEXTLOG")
		if text_log == "": text_log = "-"
	if text_log == "-" or text == "": return
	var f := FileAccess.open(text_log,FileAccess.READ_WRITE if FileAccess.file_exists(text_log) else FileAccess.WRITE)
	if f == null: return
	f.seek_end()
	var have := []
	for item in ["Bucket","Pot","Lantern","Radio","Fishing rod","Pocketknife","Hatchet","Hand saw","Crowbar","Snare","Rope","Flare","Binoculars"]:
		if h.owns(item): have.append(item)
	f.store_line("%s\td%d\tdog=%s cat=%s pass=%s flash=%s place=%s\t%s\t%s" % [kind,h.day,h.has_dog,h.has_cat,str(passenger.get("name","")),h.has_flashlight,place.kind if place != null else "",",".join(have),text.replace("\n"," ")])
	f.close()

func show_card(title: String, body: String) -> void:
	h.pines.reset_picture(self)
	log_text("CARD",title + " | " + words(body))
	fight_kind = ""
	live_choices.clear()
	for c in card_choices.get_children():
		card_choices.remove_child(c)
		c.queue_free()
	for con in sleep_pill.pressed.get_connections(): sleep_pill.pressed.disconnect(con.callable)
	sleep_pill.hide()
	sleep_pill.disabled = false
	card_title.text = title.to_upper()
	card_body.text = words(body)
	# v69 (Agge): one text at a time. The line at the bottom of the screen
	# goes quiet while a card is up; the card says what's happening.
	h.message.text = ""
	if card_pic != null: card_pic.hide()
	gear.reset_offers()
	clear_prepared()
	night_unprepared = false
	night_hidden.clear()
	# v65 (Agge): a night is like Don't Sleep with the Fishes. It just
	# happens; you see it and hear it. No text says what it is, what you could
	# do or what it will cost. Under the title: YOU ARE PREPARED (click the
	# thing you'd use, where it is) or YOU ARE NOT PREPARED, and you go back
	# to sleep and take what comes.
	if dswtf():
		night_body = words(body)
		card_body.text = ""
		if not night_final_queued:
			night_final_queued = true
			finalize_night.call_deferred()
	refresh_prepared()
	dress_card()
	card.show()

var card_paper: PanelContainer
var card_box: VBoxContainer
# By day a card is paper. What wakes you at night is one strip of black tape.
func dress_card() -> void:
	var dark := card_body.text == ""
	card_paper.add_theme_stylebox_override("panel",h.ui.tape_style() if dark else h.ui.paper(Color("ddcca2"),Color("8a6f48"),9))
	card_title.add_theme_color_override("font_color",Color("e8d9b4") if dark else Color("8c2f24"))
	card_body.visible = not dark

var night_phase := ""          # "choose" while a night is happening, "result" after
var night_body := ""
var night_hidden: Array = []
var night_unprepared := false
var night_final_queued := false
var night_short := false
# v66 (Agge): what came in the night leaves marks you find in the morning,
# outside at the camp: prints in the mud, something dragged.
var trace := {}
func trace_kind(e: String) -> String:
	if e in ["ulv","m_wolf","dyr","hund"]: return "paws"
	if e in ["vildsvin","hjort","m_deer","m_stag1","m_stag2","m_stag3"]: return "hooves"
	if e in ["vandrere","m_horde","tyv","banken","raab","vindue","m_woman","m_woman2","m_pointer","m_child","r_door","r_final"]: return "feet"
	if e in ["tag","under","m_bear"]: return "drag"
	return ""
var night_missing: Array = []   # v66: what was asked for and not there, for the diary
# Afterwards, in my own words, a hint of what kind of thing might have helped.
# Never the item, never a promise.
const MISSING_KIND := [
	[["Flare","Lightsticks","Flashlight","Headlamp","Lantern","Disposable camera"],["Light. Something bright might have kept it back.","It hated the dark less than I did. Next time, something bright."]],
	[["Whistle","Radio","Walkie-talkie","Cassette player"],["Noise, maybe. Something to send it somewhere else.","If I could have made a sound out there, away from me..."]],
	[["Rope","Paracord","Tape"],["The door. I need a way to hold the door.","Something to tie, something to brace. The latch isn't enough."]],
	[["Hatchet","Pocketknife","Crowbar","Hand saw"],["My hands were empty. They shouldn't be.","Something heavy by the bed. Just in case."]],
	[["Wool socks","Emergency blanket"],["Something warm. Anything warm.","I need more between me and the cold."]],
	[["Bucket","Pot","Enamel mug"],["All that water, and nothing to catch it in."]],
]
func missing_line() -> String:
	for kind in MISSING_KIND:
		for item in night_missing:
			if item in kind[0]:
				var lines: Array = kind[1]
				return lines[h.rng.randi() % lines.size()]
	return ""
# Nights about people (who knocks, who you ride with) still talk: those are
# choices about a person, not about what you are holding.
const TALK_NIGHTS := ["banken","skaenderi","forvandling","betro","koeleskab","gale"]
func talk_night(e: String) -> bool:
	return e in TALK_NIGHTS or e.begins_with("p_") or e.begins_with("r_") or e.begins_with("f_")

func dswtf() -> bool:
	return night_phase == "choose" and current_event != "" and not talk_night(current_event) and not outdoors()

const PASSIVE := ["stay","sleep","wait","ignore","keep","let ","lie","leave","go back","do nothing","hold","pull the","cover","hide","not now","just","turn over","stay put","pretend","close","shut","listen","sit","bury","go dark","put out","quiet"]
func finalize_night() -> void:
	night_final_queued = false
	if not dswtf() or not card.visible: return
	var fallback: Dictionary = {}
	if not sleep_pill.visible:
		var free := []
		for c in night_hidden:
			if can_pay(c.get("cost",{})) and not c.has("item"): free.append(c)
		for c in free:
			var l := str(c.label).to_lower()
			for w in PASSIVE:
				if l.begins_with(w):
					fallback = c
					break
			if not fallback.is_empty(): break
		if fallback.is_empty():
			for c in free:
				if c.get("cost",{}).is_empty() and int(c.get("pct",-1)) < 0:
					fallback = c
					break
		if fallback.is_empty() and not free.is_empty(): fallback = free[0]
		if fallback.is_empty():
			fallback = {"label":"Sleep","win":func(): return "You lie still until it's over."}
			live_choices.append(fallback)
		fallback["_night_sleep"] = true
		fallback.erase("_hidden")
		sleep_pill.show()
		sleep_pill.disabled = false
		sleep_pill.pressed.connect(func(): pick(fallback))
	sleep_pill.text = "Go back to sleep"
	var calm: bool = current_event in CALM_EVENTS or current_event == "fred"
	night_unprepared = prepared.is_empty() and not (calm and night_hidden.is_empty())
	if night_unprepared: night_missing = gear.missing.duplicate()
	refresh_prepared()

# First sentence only, on screen. The whole thing goes in the diary.
func first_sentence(text: String) -> String:
	var best := -1
	for mark in [". ","! ","? ",".\" ","!\" ","?\" "]:
		var i := text.find(mark)
		if i >= 0 and (best < 0 or i < best): best = i + mark.length() - 1
	return text if best < 0 else text.substr(0,best).strip_edges()

# The night's result told in the diary's own voice.
const I_VERBS := ["can","could","have","had","are","were","will","would","need","hear","see","know","make","run","pull","get","lose","find","try","feel","don't","didn't","wake","sleep","wait","keep","open","take","throw","put","hold","leave","stay","go","catch","think","lie","sit","swing","hurl","grab","drag","slam","fall","manage","barely","just","still","only","never","press","shove","jam","push","hit","fight","kick","duck","close","shut","listen","watch","stand","wrap","clean"]
static func diary_voice(text: String) -> String:
	var out := text.replace("You're","I'm").replace("you're","I'm").replace("You've","I've").replace("you've","I've")
	out = out.replace("Yourself","Myself").replace("yourself","myself").replace("Your ","My ").replace(" your "," my ")
	var words_a := out.split(" ")
	for i in words_a.size():
		var w: String = words_a[i]
		var bare := w.rstrip(".,!?;:")
		var tail := w.substr(bare.length())
		if bare == "You": words_a[i] = "I" + tail
		elif bare == "you":
			var nxt: String = words_a[i+1].to_lower().rstrip(".,!?;:") if i+1 < words_a.size() else ""
			words_a[i] = ("I" if tail == "" and (nxt in I_VERBS or nxt.ends_with("ed")) else "me") + tail
	return " ".join(words_a)

# v62: show one of the art/ sprites above the text, if it exists.
# v89: the same place, but the person is alive.
var card_live: SubViewport
func card_person(p: Dictionary) -> void:
	drop_card_live()
	var who: Node3D = preload("res://person.gd").from(p,0.82)
	if who == null or card_pic == null:
		card_picture(str(p.get("sprite","")))
		return
	card_live = preload("res://live.gd").new()
	h.add_child(card_live)
	card_live.stage(who,Vector2i(110,100))
	card_live.night(h.night)
	card_live.lens(who.eye().y-0.12,1.5,30.0)
	who.watch(card_live.cam.position,1.2)
	card_pic.texture = card_live.get_texture()
	card_pic.show()

func drop_card_live() -> void:
	if card_live != null and is_instance_valid(card_live): card_live.queue_free()
	card_live = null

func card_picture(key: String) -> void:
	if card_pic == null: return
	var path := "res://art/%s.png" % key
	if not ResourceLoader.exists(path): return
	card_pic.texture = load(path) as Texture2D
	card_pic.show()

func hide_card() -> void:
	h.pines.reset_picture(self)
	card.hide()
	clear_prepared()
	clear_sight()
	drop_card_live()

func clear_sight() -> void:
	if sight != null and is_instance_valid(sight):
		sight.queue_free()
		var hw = h.v4.highway if h.get("v4") != null else null
		if hw != null and hw.showing_camp: hw.window.set_deferred("render_target_update_mode",SubViewport.UPDATE_ONCE)
	sight = null

# v66 (Agge): a rare sight stands out there on the road, part of the
# landscape through the windshield, not a picture over the text.
var sight: Node3D
func road_sight(key: String, height: float, dist: float) -> void:
	if key == "rare_white_moose" and road_animal("moose",dist,Color(1.55,1.55,1.6)): return
	var path := "res://art/%s.png" % key
	if not ResourceLoader.exists(path): return
	var tex: Texture2D = load(path)
	# v75 (audit): after a drive the windshield shows the camp, drawn by its
	# own camera from the parking spot (north_drive.draw_camp). The sight has
	# to stand in that world, in front of that camera, or it is never seen.
	var hw = h.v4.highway if h.get("v4") != null else null
	var c = h.outdoor
	if hw != null and hw.showing_camp and c != null and c.root != null:
		var pose: Transform3D = c.parking_pose()
		var at: Vector3 = pose * Vector3(h.rng.randf_range(-2.2,2.2),0,2.72 + maxf(dist,10.0)) - c.ORIGIN
		at.y = 0.0
		sight = c.hp.sprite_at(tex,at,height,c.root)
		sight.layers = hw.PREVIEW_LAYER
		sight.modulate = Color(0.9,0.9,0.92)
		hw.window.render_target_update_mode = SubViewport.UPDATE_ONCE
		return
	sight = Sprite3D.new()
	sight.texture = tex
	sight.pixel_size = height/tex.get_height()
	sight.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	sight.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	sight.rotation_degrees.y = 180
	sight.position = Vector3(h.rng.randf_range(-1.2,1.8),-0.16+height*0.5,dist)
	sight.modulate = Color(0.86,0.88,0.9)
	h.world.add_child(sight)

# v89: an animal comes out of the trees, crosses in front of the windshield,
# stops half way to look at you, and goes on.
func road_animal(kind: String, dist: float, tone := Color(0.9,0.9,0.92)) -> bool:
	var one: Node3D = preload("res://creatures.gd").make(kind)
	if one == null: return false
	clear_sight()
	var hw = h.v4.highway if h.get("v4") != null else null
	var c = h.outdoor
	var camp: bool = hw != null and hw.showing_camp and c != null and c.root != null
	var frame := Transform3D(Basis(),Vector3(0,-0.16,0))
	if camp:
		frame = c.parking_pose()
		frame.origin -= c.ORIGIN
		c.root.add_child(one)
		for m in one.find_children("*","MeshInstance3D",true,false): m.layers = hw.PREVIEW_LAYER
		hw.window.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	else: h.world.add_child(one)
	one.shade(tone,true)
	sight = one
	var side := 1.0 if h.rng.randf() < 0.5 else -1.0
	var z := 2.72 + maxf(dist,10.0) if camp else dist
	var put := func(x: float):
		var at: Vector3 = frame*Vector3(x,0,z)
		if camp: at.y = 0.0
		one.position = at
	var heading: Vector3 = frame.basis*Vector3(-side,0,0)
	one.rotation.y = atan2(heading.x,heading.z)
	var pace: float = one.PACE[kind][0]
	put.call(side*4.4)
	one.play("Walk",0.0)
	var t := one.create_tween()
	t.tween_method(put,side*4.4,side*0.5,3.9/pace)
	t.tween_callback(func():
		one.play("Idle",0.5)
		one.watch(h.camera.global_position if not camp else c.ORIGIN+frame*Vector3(0,1.7,2.72)))
	t.tween_interval(4.5)
	t.tween_callback(func():
		one.look_away()
		one.play("Walk",0.5))
	t.tween_method(put,side*0.5,-side*6.5,7.0/pace)
	t.tween_callback(func():
		clear_sight()
		if camp and hw.showing_camp and not h.v4.driving: hw.window.render_target_update_mode = SubViewport.UPDATE_ONCE)
	return true

# A choice: {label, cost, pct (-1 = certain), reasons, win: Callable, lose: Callable, sleep: bool}
func add_choice(choice: Dictionary) -> Button:
	var cost: Dictionary = choice.get("cost",{})
	var text: String = choice.label
	if not cost.is_empty() and not choice.get("hide_cost",false) and not text.to_lower().contains(cost_text(cost).to_lower()): text += "  (" + cost_text(cost) + ")"
	if gear.pending_item != "" and not choice.has("item"): choice["item"] = gear.pending_item
	gear.pending_item = ""
	if choice.has("item"): return add_item_tile(choice,text)
	# v64 (Agge): what you'd use has a home in the camper, so you click it
	# there instead of a button: food and raw meat at the fridge, matches on
	# their shelf, bottles on the table, bandages in the first aid kit.
	if not choice.get("sleep",false) and not choice.get("no_home",false):
		var home := resource_home(cost)
		if home != null:
			for name in ["Walkie-talkie","Radio","Flashlight","Lantern","Headlamp"]:
				var a: Node3D = gear.area_for(name)
				if text.containsn(name) and a != null and a.visible: home = a
		if home != null and (not dswtf() or can_pay(cost)): return register_prepared(home,choice,text)
	if dswtf() and not choice.get("sleep",false):
		# v65: at night you don't get a list. What you could have done stays
		# unsaid; going back to sleep picks the passive one of these.
		choice["_hidden"] = true
		night_hidden.append(choice)
		live_choices.append(choice)
		return silent_choice()
	var b: Button
	if choice.get("sleep",false):
		b = sleep_pill
		sleep_pill.show()
	else:
		b = Button.new()
		card_choices.add_child(b)
	b.text = text + daylight_tag(choice,text)
	b.disabled = not can_pay(cost)
	if b.disabled: b.text += "  · missing"
	# v64 (Agge): no hints about what is wise or what might happen; only
	# what it costs. You learn the rest by playing.
	var tips := []
	if choice.has("hint") and str(choice.hint).containsn("daylight"): tips.append(choice.hint)
	b.tooltip_text = "\n".join(tips)
	b.pressed.connect(func(): pick(choice))
	live_choices.append(choice)
	return b

# v0.91 (Agge): a choice says what it is and what it costs in daylight. Never
# what you might win or lose; you learn that by playing.
var daylight_rx: RegEx = null
func daylight_tag(choice: Dictionary, text: String) -> String:
	var hint := str(choice.get("hint",""))
	if text.containsn("daylight") or not hint.containsn("daylight"): return ""
	if daylight_rx == null:
		daylight_rx = RegEx.new()
		daylight_rx.compile("(?i)(\\d) daylight")
	var m := daylight_rx.search(hint)
	return "" if m == null else "  · %s daylight" % m.get_string(1)

func tile_style(border: Color, glow: Color, bg: Color) -> StyleBoxFlat:
	var st := StyleBoxFlat.new()
	st.bg_color = bg
	st.border_color = border
	st.set_border_width_all(2)
	st.shadow_color = glow
	st.shadow_size = 6 if glow.a > 0 else 0
	st.set_content_margin_all(6)
	return st

func item_texture(label: String) -> Texture2D:
	if h.stage.art.has(label) and h.stage.art[label] != null: return h.stage.art[label]
	return null

# v35b (Agge): no boxes. An owned item that fits the event stays where it is in
# the camper; it glints, glows softly green under the mouse, and you click it
# there (point, click and use). Where the camper can't be seen (driving, the
# camp outside, a close-up) it falls back to an ordinary button.
var prepared := {}   # area -> choice

func add_item_tile(choice: Dictionary, text: String) -> Button:
	var item: String = choice.item
	var area: Node3D = gear.area_for(item)
	# v64 (Agge): an item is never also a plain button. It stays where it is
	# and you go and click it, from whatever view you're in. Only outside at
	# the camp, where the camper can't be seen, is it a button.
	var in_room: bool = area != null and area.visible and not outdoors()
	if in_room and dswtf() and not can_pay(choice.get("cost",{})): in_room = false
	if not in_room:
		choice.erase("item")
		if not str(choice.label).to_lower().contains(item.to_lower()): choice.label = "%s (%s)" % [choice.label,item.to_lower()]
		return add_choice(choice)
	return register_prepared(area,choice,text)

func outdoors() -> bool:
	return h.detail_mode == "camp" or (h.get("outdoor") != null and h.outdoor.active)

const HOMES := {"food":"Fridge","raw_meat":"Fridge","matches":"Matches","bottle":"Bottles","bandages":"Bandages","medkit":"First aid","dog_food":"Dog food",
	"tape":"Tape","batteries":"Batteries","medicine":"Medicine"}
func resource_home(cost: Dictionary) -> Node3D:
	if cost.size() != 1 or outdoors() or card == null or not card.visible: return null
	var id: String = cost.keys()[0]
	if not HOMES.has(id): return null
	var area: Node3D = gear.area_for(HOMES[id])
	if area == null or not area.visible: return null
	return area

# Give proxy buttons the same lifetime as the rest of the choices.
func silent_choice() -> Button:
	var proxy := Button.new()
	proxy.hide()
	card_choices.add_child(proxy)
	return proxy

func register_prepared(area: Node3D, choice: Dictionary, text: String) -> Button:
	# A stand-in button that is never shown, so callers can still disable it.
	var b := silent_choice()
	b.disabled = not can_pay(choice.get("cost",{}))
	choice["_button"] = b
	choice["_text"] = (text + daylight_tag(choice,text)) if not b.disabled else text + "  · missing"
	if not prepared.has(area): prepared[area] = []
	prepared[area].append(choice)
	var names := []
	for c in prepared[area]: names.append(str(c._text))
	area.set_meta("prepared_label"," / ".join(names))
	live_choices.append(choice)
	refresh_prepared()
	return b

func pick_prepared(area: Node3D) -> void:
	if not prepared.has(area): return
	var list: Array = prepared[area]
	if list.size() > 1:
		# Several things to do with the same thing: say which, right there.
		for c in card_choices.get_children():
			if c.has_meta("picker"): c.queue_free()
		for choice in list:
			var pb := Button.new()
			pb.text = str(choice._text)
			pb.set_meta("picker",true)
			pb.disabled = (choice._button as Button).disabled
			pb.pressed.connect(func(): pick(choice))
			card_choices.add_child(pb)
			card_choices.move_child(pb,0)
		return
	var choice: Dictionary = list[0]
	var b: Button = choice.get("_button")
	if b != null and b.disabled:
		h.message.text = str(area.get_meta("prepared_label",""))
		return
	pick(choice)

func clear_prepared() -> void:
	h.end_peek()
	for area in prepared:
		if is_instance_valid(area): area.remove_meta("prepared_label")
	prepared.clear()

func refresh_prepared() -> void:
	prepared_row.visible = false
	prepared_title.visible = not prepared.is_empty() or night_unprepared
	if prepared.is_empty():
		prepared_title.text = "YOU ARE NOT PREPARED"
		prepared_title.add_theme_color_override("font_color",Color("c98b7a"))
	else:
		prepared_title.text = "YOU ARE PREPARED"
		prepared_title.remove_theme_color_override("font_color")

# v35: something walks out of the trees at the outdoor camp.
func threat_card(camp) -> void:
	h.clear_choices()
	morning_active = true
	h.event_active = true
	after_card = Callable()
	match str(camp.beast_kind):
		"wolf": show_card("Out of the trees","A wolf slinks out of the spruces, low and fast, straight for the fire. Its fur is falling out in patches and its eyes are white.")
		"bear": show_card("Out of the trees","Branches snap. A bear pushes out of the trees and stands up to smell the fire. Its ribs show through its side. It drops to all fours and comes on.")
		_: show_card("Out of the trees","A figure steps out between the spruces and starts towards the fire. Slow, dragging one foot. It has seen you.")
	if camp.beast_kind != "" and raw_meat > 0:
		add_choice({"label":"Throw it the raw meat","cost":{"raw_meat":raw_meat},"pct":85 if camp.beast_kind == "wolf" else 75,
			"hint":"All of it. It wants the smell.",
			"win":func():
				camp.threat_over(false)
				return "You hurl the meat as far as you can. It goes for it, and drags it off into the trees.",
			"lose":func():
				camp.threat_over(true)
				return "It ignores the meat and comes for you. You make the door. Health -%d." % ev.hurt(8,14)})
	result_title = "Out of the trees"
	# v60 (Agge): you can stand and fight one of the dead. It scratches; it rarely bites.
	if camp.beast_kind == "":
		fight_kind = "zombie"
		var w := weapon()
		if w != "": gear.offer(w)
		var f := chance(60 if w != "" else 35,[[has_trait("guard"),10,"Marcus stands with you"],[h.health < 40,-10,"you're weak"]])
		add_choice({"label":"Fight it" if w != "" else "Fight it with your hands","pct":f.pct,"reasons":f.reasons,
			"hint":"It's only one, and it's slow.",
			"win":func():
				camp.threat_over(false)
				var note := ""
				match w:
					"Crowbar":
						gear.lose("Crowbar")
						note = " The crowbar is bent past use. You leave it in the grass."
					"Hatchet", "Pocketknife":
						var worn: String = gear.wear(w)
						if worn != "": note = " " + worn
				return "It goes down in the grass by the fire and doesn't get up.%s" % note,
			"lose":func():
				camp.threat_over(true)
				return "It gets hold of you before it goes down. Health -%d." % ev.hurt(6,12)})
	add_choice({"label":"Back inside, now","hint":"Safe. The camp is over for today.","win":func():
		camp.threat_over(true)
		change_mood(-3)
		return "You leave everything where it is and pull the door shut. It stands by the fire until dark. Mood -3."})
	if gear.has("Flare"):
		add_choice({"label":"Light a flare","hint":"Uses the flare. Loud and bright.","pct":92,"reasons":["fire scares them"],
			"win":func():
				gear.use_up("Flare")
				noise += 1
				camp.threat_over(false)
				return "Red light hisses across the clearing. It stops, sways, and turns back into the trees.",
			"lose":func():
				gear.use_up("Flare")
				camp.threat_over(true)
				return "The flare sputters out in the wet grass. You run for the door. Health -%d." % ev.hurt(6,10)})
	if camp.fire_lit:
		var brand := chance(70,[[has_trait("guard"),10,"Marcus stands with you"]])
		add_choice({"label":"Swing a burning branch","hint":"Risky, but it hates the fire.","pct":brand.pct,"reasons":brand.reasons,
			"win":func():
				camp.threat_over(false)
				change_mood(-2)
				return "You pull a branch from the fire and swing it. It flinches from the flames and shuffles away. Mood -2.",
			"lose":func():
				camp.threat_over(true)
				if roll(25): wound = maxi(wound,1)
				return "It doesn't stop. Its hand closes on your sleeve before you tear free. Health -%d." % ev.hurt(10,16)})
	if gear.has("Hand saw") or gear.has("Pocketknife"):
		var fight := chance(40,[[has_trait("guard"),15,"Marcus fights with you"],[gear.has("Hand saw"),5,"the saw has reach"]])
		add_choice({"label":"Fight it","hint":"Very risky.","pct":fight.pct,"reasons":fight.reasons,
			"win":func():
				camp.threat_over(false)
				change_mood(-6)
				return "It's over fast and it's ugly. You drag it into the ditch. Mood -6.",
			"lose":func():
				camp.threat_over(true)
				if roll(30): wound = maxi(wound,1)
				return "You lose your footing. It gets its teeth into your coat before you break away. Health -%d." % ev.hurt(12,20)})

func rain_click(label: String) -> void:
	if current_event != "regn" or not card.visible: return
	var prefix := "Put the bucket" if label == "Bucket" else "Put the pot"
	for c in live_choices:
		if str(c.label).begins_with(prefix):
			pick(c)
			return

func pick(choice: Dictionary) -> void:
	if h.animation_busy: return
	var cost: Dictionary = choice.get("cost",{})
	if not can_pay(cost): return
	pay(cost)
	var pct: int = choice.get("pct",-1)
	# v47 (Agge): nothing you use is ever a sure thing. Items have their own
	# reliability; a flashlight beats a camera flash, but both can fail.
	var item: String = str(choice.get("item",""))
	if item != "":
		if pct < 0: pct = int(ITEM_RELIABILITY.get(item,88))
		pct = mini(pct,95)
	if pct >= 0: pct = clampi(pct + item_fit(choice),5,95)
	var success := pct < 0 or roll(pct)
	var at_night := dswtf()
	if night_event != "" and night_choice.is_empty():
		night_choice = {"label":"Sleep" if choice.get("_night_sleep",false) else str(choice.label),"ok":success,"rolled":pct >= 0,"item":item}
	var callback: Callable = choice.win if success else choice.get("lose",choice.win)
	if not success and not choice.has("lose"):
		callback = func(): return item_failed(item)
	for c in card_choices.get_children():
		if c is Button: c.disabled = true
	clear_prepared()
	prepared_title.visible = false
	sleep_pill.disabled = true
	# v65 (Agge): using something is something you see. The thing comes up
	# off its shelf and does its job; food goes out the door.
	if at_night and h.anims != null:
		if item != "": await h.anims.use_item(item)
		elif cost.has("food") or cost.has("raw_meat") or cost.has("dog_food"): await h.anims.throw_out()
		elif h.anims.item_for_cost(cost) != "": await h.anims.use_item(h.anims.item_for_cost(cost))
	var roll_text := "" if pct < 0 or at_night else ("" if success else "Bad luck. ")
	var result = await callback.call()
	if result == null: return
	night_short = false
	if at_night and night_phase == "choose":
		night_phase = "result"
		night_short = true
		night_choice["text"] = str(result)
		var hostile: bool = current_event in HOSTILE_EVENTS or current_event.begins_with("m_") or current_event in ZOMBIE_EVENTS
		if h.nightfx != null: h.nightfx.outcome(success,hostile,h.health < int(night_snap.get("health",h.health)))
	if night_event != "" and pct >= 0 and not success: bad_night = true
	if fight_note != "":
		result = str(result) + " " + fight_note
		fight_note = ""
	if bitten:
		result = str(result) + " " + BITE_LINE
		h.health = 0
	# v69 (Agge): no "what helped" tail. Less text, and you learn by playing.
	if at_night and pct >= 0 and not success and (current_event in HOSTILE_EVENTS or current_event.begins_with("m_") or current_event in ZOMBIE_EVENTS):
		# v0.91: what comes at night takes it out on the camper too.
		jobs.wear = mini(100,jobs.wear + h.rng.randi_range(3,7))
	if pace.spare(): h.health = 8
	h.update_status()
	if h.health <= 0:
		end_run(str(result))
		return
	show_result(roll_text + str(result))

const ITEM_RELIABILITY := {"Binoculars":90,"Notebook":95,"Cassette player":85,"Pocket watch":80,
	"Hand saw":82,"Wool socks":92,"Lightsticks":85,"Disposable camera":60,"Flare":88,"Rope":85,"Paracord":88,
	"Whistle":70,"Snare":65,"Patch kit":85,"Fishing rod":75,"Radio":80,"Walkie-talkie":75}

# v75 (Agge): in the dangerous evening and night events some things work far
# better than others, and some make it worse. Never explained, the same every
# run: the player who has been here before knows what to carry out of the house.
# Keys are item labels or the resource a choice spends.
const ITEM_FIT := {
	"vandrere":{"Rope":20,"Paracord":20,"tape":0,"Flare":-35,"Hatchet":-10,"Crowbar":-10,"Hand saw":-10,"Pocketknife":-15},
	"ulv":{"raw_meat":5,"matches":15,"food":-25,"dog_food":-5},
	"vildsvin":{"food":0},
	"tag":{"tape":5},
	"rotter":{"Snare":20,"flashlight":-20},
	"storm":{"Rope":10,"tape":-5},
	"kulde":{"Wool socks":10,"blankets":0},
	"m_deer":{"Flare":-10,"Hatchet":15},
	"m_wolf":{"raw_meat":8,"Hatchet":-15},
	"m_bear":{"raw_meat":7,"Flare":-25},
	"m_horde":{"Flare":8,"tape":-20},
	"m_stag2":{"Rope":20},
	"m_stag3":{"Hatchet":-10},
	"under":{"Flare":0},
}

func item_fit(choice: Dictionary) -> int:
	var table: Dictionary = ITEM_FIT.get(current_event,{})
	if table.is_empty(): return 0
	var item := str(choice.get("item",""))
	if table.has(item): return int(table[item])
	for k in choice.get("cost",{}):
		if table.has(k): return int(table[k])
	return 0

func item_failed(item: String) -> String:
	var plural := item.ends_with("s") and not item.ends_with("ss")
	var lines := ["The %s %s you down this time." % [item.to_lower(),"let" if plural else "lets"],
		"You fumble with the %s in the dark. %s" % [item.to_lower(),"They don't work." if plural else "It doesn't work."],
		"Nothing. The %s just %s enough tonight." % [item.to_lower(),"aren't" if plural else "isn't"]]
	var hostile: bool = current_event in HOSTILE_EVENTS or current_event.begins_with("m_")
	if hostile:
		var hurt: int = ev.hurt(3,7)
		return lines[h.rng.randi() % lines.size()] + " It costs you. Health -%d." % hurt
	change_mood(-2)
	return lines[h.rng.randi() % lines.size()] + " Mood -2."

func show_result(text: String) -> void:
	var title: String = result_title if result_title != "" else EVENT_TITLES.get(current_event,"The night")
	if night_short: text = first_sentence(words(text))
	show_card(title,text)
	sleep_pill.text = "Sleep" if current_event != "" else "Continue"
	sleep_pill.show()
	sleep_pill.pressed.connect(func(): continue_night())

func continue_night() -> void:
	hide_card()
	night_phase = ""
	night_short = false
	night_unprepared = false
	if h.nightfx != null: h.nightfx.clear()
	var was_event := current_event != ""
	current_event = ""
	result_title = ""
	if morning_active:
		morning_active = false
		h.event_active = false
		if after_card.is_valid():
			var next := after_card
			after_card = Callable()
			next.call()
	if was_event: h.complete_night()

# ---------- Night ----------

# v37: the world gets worse. Every five days, nights are more dangerous and
# the stops have less left on them.
func danger_tier() -> int:
	return clampi((h.day-1)/5,0,3)

const CALM_EVENTS := ["fred","stille","stjerner","hjort","ugle","hare","regn","taage","soevnloes","radiostemme","betro","t_count","t_vigil"]
# v60 (Agge): monsters and things you half-see cost you sleep and maybe a
# little blood. The dead are different: you can fight them off and get
# scratched, and now and then one bites. A bite ends the run.
const MONSTER_EVENTS := ["m_deer","m_stag1","m_stag2","m_stag3","m_woman","m_woman2","m_child","m_pointer","vindue","raab","mareridt","radiostemme","ugle"]
const ZOMBIE_EVENTS := ["vandrere","m_horde","tag","under"]
var fight_kind := ""
var fight_note := ""
var bad_night := false
var bitten := false

func attack_kind() -> String:
	if fight_kind != "": return fight_kind
	if current_event in ZOMBIE_EVENTS: return "zombie"
	if current_event in MONSTER_EVENTS: return "monster"
	return ""

func weapon() -> String:
	for w in ["Crowbar","Hatchet","Pocketknife"]:
		if gear.has(w): return w
	return ""

func zombie_fight(dmg: int) -> int:
	var w := weapon()
	if h.anims != null: h.anims.fight(w)
	var bite_pct: int = {"Crowbar":1,"Hatchet":1,"Pocketknife":2}.get(w,4)
	dmg = maxi(2,int(dmg*float({"Crowbar":0.4,"Hatchet":0.5,"Pocketknife":0.6}.get(w,0.75))))
	var lines := []
	match w:
		"Crowbar":
			gear.lose("Crowbar")
			lines.append("You swing the crowbar until it bends, and leave it where it fell.")
		"Hatchet": lines.append(("The hatchet does the work. " + gear.wear("Hatchet")).strip_edges())
		"Pocketknife": lines.append(("You stab at hands and faces with the pocketknife. " + gear.wear("Pocketknife")).strip_edges())
		_: lines.append("You fight it off with your bare hands.")
	if roll(30):
		wound = maxi(wound,1)
		lines.append("Teeth miss you, nails don't: a long scratch down your arm. Clean it.")
	if bite_pct > 0 and roll(bite_pct):
		bitten = true
	fight_note = " ".join(lines)
	return dmg

const BITE_LINE := "Then you see it on your forearm, under the torn sleeve: the half-moon of teeth. You know what it means. You sit down by the door and wait."
const HOSTILE_EVENTS := ["l_herd","vandrere","ulv","tyv","tag","under","vildsvin","raab","vindue","skud","m_deer","m_wolf","m_bear","m_woman","m_stag1","m_pointer","m_child","r_door","r_final"]

func roll_run_mix() -> void:
	note_seen = false
	pharmacy_keys = false
	next_kind = ""
	event_bias = {}
	peace_weight = h.rng.randi_range(8,30)
	visitor_rate = h.rng.randi_range(8,32)
	day_rate = h.rng.randi_range(35,65)

func bias_for(k: String) -> float:
	if not event_bias.has(k):
		var r: float = h.rng.randf()
		event_bias[k] = 0.0 if r < 0.15 else h.rng.randf_range(0.4,1.8)
	return float(event_bias[k])

# v68 (continuity): every drive in the dark goes somewhere new, burns fuel,
# wears the engine and pushes the horde back. Only with fuel and an engine.
func can_flee() -> bool:
	return jobs.fuel >= 8 and jobs.wear < 100

func night_drive() -> void:
	note_turn(h.day,"you drove off in the dark")
	jobs.after_drive()
	horde.on_drive()
	h.stop_number += 1
	h.searched_stop = false
	place.arrive()

# v68 (continuity): what you can cut meat with. Nothing else will do.
func blade() -> String:
	for b in ["Pocketknife","Hatchet","Hand saw"]:
		if gear.has(b): return b
	return ""

func pick_first_night() -> String:
	# v67 (Agge): the first night is always rain. It teaches the night.
	return "regn"

func pick_tonight() -> String:
	if not passenger.is_empty() and not away() and passenger.bitten and passenger.infection >= 2: return "forvandling"
	if not passenger.is_empty() and not away() and passenger.trust < 35 and h.rng.randf() < (0.75 if has_weakness("temper") else 0.5): return "skaenderi"
	var chained: String = monsters.forced()
	if chained != "": return chained
	# v69: the last nights at the fish camp have their own sounds.
	var fin: String = goals.final_night()
	if fin != "": return fin
	if omen != "":
		var o := omen
		omen = ""
		if pace.night_open(o): return o
	var weights := {"regn":15,"laek":8,"vandrere":15,"dyr":9,"stille":9,"ulv":10,"kulde":8,
		"lys":6,"raab":6,"storm":6,"vildsvin":6,"hjort":5,"vindue":8,"stjerner":5,"hare":6,"hagl":4,"taage":5,"ugle":5}
	if h.food > 0: weights["rotter"] = 7
	weights["soevnloes"] = 10 if mood < 40 else 4
	if h.owns("Radio") or h.owns("Walkie-talkie"): weights["radiostemme"] = 6
	if h.day >= 3: weights["bil"] = 4
	weights["tag"] = 6
	weights["roeg"] = 4
	weights["skud"] = 5
	weights["hund"] = 3 if h.has_dog else 6
	weights["strom"] = 5
	weights["under"] = 5
	if h.food > 0: weights["tyv"] = 5
	if passenger.is_empty() and visitor.is_empty(): weights["banken"] = h.rng.randi_range(6,22)
	weights["fred"] = peace_weight
	# v67: a fire outside keeps the animals back; the smoke draws the rest.
	if camp_fire_day == h.day:
		for k in ["ulv","dyr","vildsvin","hjort"]:
			if weights.has(k): weights[k] = int(weights[k]*0.35)
	if not passenger.is_empty():
		weights["mareridt"] = 7
		if passenger.trust < 50: weights["koeleskab"] = 7
		if passenger.trust >= 55 and not passenger.get("confessed",false): weights["betro"] = 8
	if has_weakness("snorer"): weights["vandrere"] += 8
	# v69 (night list B5): a rich place draws others too.
	if place != null and place.richness() >= 0.95:
		for k in ["vandrere","tyv","banken"]:
			if weights.has(k): weights[k] = int(weights[k]*1.35)
	# v69 (Agge's idea 15): storms keep the walkers down and bring the weather in.
	if seasons.weather == "storm":
		weights["storm"] = int(weights.get("storm",6))*4
		weights["vandrere"] = int(weights["vandrere"]/2)
	monsters.add_weights(weights)
	fortune.add_weights(weights)
	seasons.cold_weight(weights)
	rival.add_weights(weights)
	people.add_weights(weights)
	late.add_weights(weights)
	pace.trim(weights)
	for k in weights.keys():
		if k in ["fred","banken","forvandling","skaenderi","f_rustle","r_door","r_final"]: continue
		weights[k] = int(round(weights[k]*bias_for(k)))
	var tier := danger_tier()
	for k in weights.keys():
		if k in CALM_EVENTS and weights[k] > 0: weights[k] = maxi(1,int(weights[k]*(1.0-0.2*tier)))
		elif k in HOSTILE_EVENTS: weights[k] = int(weights[k]*(1.0+0.4*tier))
	for k in last_events:
		if weights.has(k): weights[k] = maxi(1,weights[k]/3)
	# v0.90: never the same night twice running.
	if not night_history.is_empty() and night_history[0] != "fred" and weights.size() > 6: weights.erase(night_history[0])
	streak_brake(weights)
	freshen(weights)
	var total := 0
	for k in weights: total += weights[k]
	var r: int = h.rng.randi_range(1,total)
	for k in weights:
		r -= weights[k]
		if r <= 0: return k
	return "stille"

# v57 (Agge): chance decides, but not twenty of the same kind in a row.
# Two or three quiet nights, or three bad ones, are fine; after that the
# odds lean the other way. Softly: it can still happen.
var night_history := []
func streak_brake(weights: Dictionary) -> void:
	var hostile_run := 0
	var calm_run := 0
	for e in night_history:
		if e in HOSTILE_EVENTS or str(e).begins_with("m_") or e in ["r_door","r_final"]:
			if calm_run > 0: break
			hostile_run += 1
		elif e in CALM_EVENTS or e == "fred":
			if hostile_run > 0: break
			calm_run += 1
		else: break
	for k in weights.keys():
		var hostile: bool = k in HOSTILE_EVENTS or str(k).begins_with("m_")
		# v0.90: a bad night needs a better one after it, or it stops meaning
		# anything. And the better ones are paid for a little later.
		if hostile_run >= 1 and hostile: weights[k] = maxi(1,int(weights[k]*[1.0,0.65,0.4,0.2][mini(hostile_run,3)]))
		elif calm_run >= 2:
			if hostile: weights[k] = int(weights[k]*(1.15 + 0.3*(calm_run-1)))
			elif k in CALM_EVENTS or k == "fred": weights[k] = maxi(1,int(weights[k]*0.6))
		# v69: the long dark has more of the nights that come for you.
		if hard() and hostile: weights[k] = int(weights[k]*1.8)

# v57: across runs, nights you've seen a lot come a little less often, and
# ones you've never seen a little more. Never by much.
var past_counts = null
func freshen(weights: Dictionary) -> void:
	if past_counts == null: past_counts = preload("res://save_game.gd").event_counts()
	if past_counts.size() < 8: return
	var total := 0
	for k in past_counts: total += int(past_counts[k])
	var avg: float = float(total)/past_counts.size()
	for k in weights.keys():
		if k in ["fred","banken"] or weights[k] <= 0: continue
		var c: int = int(past_counts.get(k,0))
		weights[k] = maxi(1,int(round(weights[k]*clampf(1.2 - 0.35*c/avg,0.75,1.2))))

# v0.90: a story that has been waiting for a quiet night, or a night where you
# lie awake and have to find out for yourself what it was. Otherwise: as it was.
func lie_awake(event: String) -> String:
	if h.get("haunt") == null or event.begins_with("t_"): return event
	var story_night: String = h.haunt.tonight(event)
	if story_night != "": return story_night
	if (no_cues and not h.haunt.sim) or h.day < 2 or event in h.haunt.KEEPS: return event
	if horde.active and horde.dist <= 0: return event
	var quiet_one: bool = event in CALM_EVENTS
	if event in ["stille","fred"] and h.odd.can_stand(): return event
	if not pace.night_open("t_vigil"): return event
	if h.director.ok("vigil",0.6 if quiet_one else 0.2): return "t_vigil"
	return event

func start_night() -> void:
	# v37: staying at the same stop night after night draws them in.
	if h.stop_number == last_stop: stay_nights += 1
	else: stay_nights = 0
	if stay_nights == 3: note_turn(h.day,"you stayed too long in one place")
	last_stop = h.stop_number
	var event: String = monsters.override(tonight)
	# v52: the horde decides at nightfall: if you didn't drive, it's here.
	if horde.arrives_tonight(): event = "m_horde"
	elif gale != null and gale.tonight(): event = "gale"
	var calm := ["fred","regn","laek","stille","dyr","banken","stjerner","hjort","taage","ugle","hare","hund","strom"]
	var draw_chance: float = noise*0.25 + stay_nights*0.3
	var drawn: bool = event in calm and draw_chance > 0 and h.rng.randf() < draw_chance
	var found_here: bool = drawn and stay_nights > 0 and noise == 0
	if drawn and not pace.night_open("vandrere"): drawn = false
	if drawn: event = "vandrere"
	if event == "laek" and h.day == 1: event = "regn"
	# v66 (Agge): the first night teaches the night. Rain, and the bucket or
	# the pot you carried out: YOU ARE PREPARED, click it where it stands.
	# v67 (Agge): ALWAYS rain on the first night. Without a bucket or a pot,
	# you are not prepared, and you lie there listening to clean water run off.
	if h.day == 1 and night_history.is_empty() and tonight == "regn": event = "regn"
	if not drawn: event = lie_awake(event)
	current_event = event
	night_event = event
	night_choice = {}
	night_snap = snapshot()
	night_cond = {"lit":h.stage.lantern_light.visible and not painted,"braced":reinforced_night == h.day,
		"watch":watch_night == h.day,"dog_fed":dog_ready(),"dog":h.has_dog and dog_hurt == 0,"stay":stay_nights,"noise":noise}
	preload("res://save_game.gd").note_event(event)
	result_title = ""
	if event in HOSTILE_EVENTS or event.begins_with("m_"): run_stats.bad_nights = int(run_stats.bad_nights) + 1
	elif event in CALM_EVENTS: run_stats.quiet_nights = int(run_stats.quiet_nights) + 1
	night_history.push_front(event)
	if night_history.size() > 8: night_history.resize(8)
	last_events.push_front(event)
	if last_events.size() > 2: last_events.resize(2)
	h.event_active = true
	# v65 (Agge): you lie down, the screen goes dark, and you wake to it.
	if not no_cues and h.nightfx != null: await h.nightfx.fall_asleep()
	if not h.night: h.toggle_night()
	h.message.text = ""
	night_notes.clear()
	night_missing.clear()
	trace = {"day":h.day+1,"kind":trace_kind(event)}
	# v74: a quiet night, and in the morning a second set of prints goes all
	# the way round the camper. Nothing else happened. Nothing you saw.
	if trace.kind == "" and event in CALM_EVENTS and h.get("director") != null and h.director.ok("footprints",0.3):
		trace = {"day":h.day+1,"kind":"feet","circle":true}
	if drawn: night_notes.append("They found me. I stayed in one place too long." if found_here else "All that noise yesterday drew something in.")
	# v85: some of them get up at night.
	var stands: bool = not no_cues and not drawn and h.get("odd") != null and h.odd.stands_tonight(event)
	if stands: h.odd.get_up()
	if not no_cues and h.nightfx != null: h.nightfx.wake()
	h.companion.set_meta("worried",true)
	if event.begins_with("t_"):
		night_phase = "awake"
		if event == "t_count": await h.haunt.play()
		elif no_cues: h.vigil.skip()
		else: await h.vigil.run(h.vigil.random_night)
		return
	var warn := dog_warning()
	# v56: you hear it before you see it.
	var cue: Array = night_cue(event)
	var scene: bool = not no_cues and not stands and h.get("pov") != null and h.pov.has_scene(event)
	var scene_started := false
	# v0.90: it always went sound, pause, sight, in the same time. Now and then
	# there is no sound first, and now and then it is only the camper.
	if not no_cues and not cue.is_empty() and h.day > 2:
		var way: float = h.rng.randf()
		if way < 0.22 and not talk_night(event): cue = []
		elif way < 0.38: cue[0] = "creak"
	if not cue.is_empty() and not no_cues:
		if warn and h.nightfx != null:
			h.nightfx.head_up()
			await h.get_tree().create_timer(0.9).timeout
		h.sound.silence(cue_wait + 1.0)
		h.sound.cue(cue[0])
		# v76 (Agge): the reaction is a mini cutscene. The head is not yours
		# until it's over; it follows the sound and ends where the night shows.
		if scene:
			scene_started = true
			h.pov.night_scene(event,cue_wait,h.nightfx.lead_time(event) + 0.6)
		if talk_night(event): h.message.text = str(cue[1])
		await h.get_tree().create_timer(cue_wait).timeout
	if warn and h.has_dog and h.anims != null:
		h.pets.notice(h.pets.PLACES[h.nightfx.watch_place()],2)
		if h.sound != null: h.sound.play_fx("growl",-10.0,1.3)
	night_phase = "choose"
	if scene and not scene_started: h.pov.night_scene(event,1.0,h.nightfx.lead_time(event) + 0.6)
	h.nightfx.play(event)
	# v69 (night list D15): some quiet nights aren't. Steps around the camper,
	# then nothing. No card says so.
	# v72: and the deeper into the run, the more often.
	if stands: await h.odd.scene()
	# v89: these used to wait for you to open a view at night, which you never
	# can. Now the quiet night comes and gets you.
	elif event in ["stille","fred"] and not no_cues and h.sound != null and h.sound.scare_ready(0.34):
		await h.scares().night()
	elif event in ["stille","fred"] and not no_cues and h.sound != null and (h.director.ok("silent",mini(30+h.day*2,65)/100.0) if h.get("director") != null else roll(mini(30+h.day*2,65))):
		h.nightfx.silent(h.day,h.rng)
	if not event in ["fred","stille","stjerner"]: h.nightfx.alert(event in HOSTILE_EVENTS or event.begins_with("m_") or event in ZOMBIE_EVENTS)
	if not no_cues and not talk_night(event): await h.get_tree().create_timer(h.nightfx.lead_time(event)).timeout
	if scene and h.pov.playing: await h.pov.finished
	# v67: the head goes back so the camper (and what you could use) is in view.
	h.nightfx.release()
	# v0.90: the low note used to play on bad nights only, so it told you which
	# kind it was. Now it is only the weather in your own head.
	if h.sound != null and not no_cues and h.rng.randf() < 0.25: h.sound.drone()
	if event == "m_horde" and h.get("pov") != null: h.pov.rumble(0.35,9.0)
	if monsters.handles(event):
		monsters.start(event,warn)
		return
	if fortune.handles(event):
		fortune.start(event,warn)
		return
	if rival.handles(event):
		rival.start_event(event,warn)
		return
	if people.handles(event):
		people.start(event,warn)
		return
	if late.handles(event):
		late.start(event,warn)
		return
	match event:
		"regn": night_rain()
		"laek": night_leak()
		"vandrere": night_walkers(warn)
		"dyr": night_animal(warn)
		"stille": night_quiet()
		"fred": night_peace()
		"banken": night_knock(warn)
		"skaenderi": night_argument()
		"forvandling": night_turned(warn)
		"gale": gale.start(warn)
		_: ev.start(event,warn)

# Review scripts and the headless simulator skip the pause (they can turn it back on).
var no_cues: bool = OS.has_environment("STILL_HERE_REVIEW_DIR") or DisplayServer.get_name() == "headless"
var cue_wait := 3.0

func night_cue(event: String) -> Array:
	cue_wait = h.rng.randf_range(1.3,6.2)
	match event:
		"tag","under","m_bear":
			return ["scrape",["Something drags along the underside of the camper.","The roof creaks, once, then again, further along.","The whole camper leans, very slightly, toward the door side."][h.rng.randi()%3]]
		"ulv","m_wolf","vildsvin","dyr":
			return ["scrape",["Claws on the step. Then breathing, low and wet.","Something circles the camper, close to the wall."][h.rng.randi()%2]]
		"vandrere","tyv","m_horde","banken","f_rustle","vindue","m_woman","m_child","m_pointer","forvandling","r_door","r_final","p_mother":
			return ["steps",["Gravel crunches outside. Slow steps.","Footsteps on the road. They stop. They start again, closer.","Someone is walking around the camper."][h.rng.randi()%3]]
	if event in HOSTILE_EVENTS: return ["steps","Something moves out there."]
	return []

func dog_warning() -> bool:
	# v87: Vince doesn't sleep. He'll tell you.
	if has_trait("sleepless"): return true
	if not h.has_dog or dog_hurt > 0: return false
	# v67 (Agge): the dog doesn't need feeding to warn you. Food is a bonus.
	# v69: an old dog hears a little later.
	return roll(int(92.0*(keep.dog_warn_scale() if keep != null else 1.0)))

# Shared modifiers for anything that threatens the camper at night.
func guard_mods(warned: bool) -> Array:
	return [[warned,10,"the dog warned you"],[has_trait("guard"),10,"Marcus keeps watch"],
		[watch_night == h.day,14,"someone is on watch"],[reinforced_night == h.day,15,"the door is reinforced"],
		[has_trait("carpenter"),5,"Gus checked the hinges"],[has_trait("sleepless"),10,"Vince is up anyway"],
		[has_trait("scream"),14,"Winnie opens her mouth"],[has_trait("faceless"),6,"Smiley goes out and stands with them"]] + up.guard_mods()

func lit_mod() -> Array:
	var lit: bool = h.stage.lantern_light.visible
	return [lit and not painted,-20,"the lantern is lit"]

func night_rain() -> void:
	h.play_rain()
	var farmer := 1 if has_trait("farmer") else 0
	var has_bucket: bool = h.owns("Bucket")
	var has_pot: bool = h.owns("Pot")
	var body_text := "Rain drums on the roof."
	if has_bucket or has_pot: body_text += " Put something out and you can catch water."
	else: body_text += " You have nothing to catch it in."
	show_card("Rain on the roof",body_text)
	var bonus := farmer + rain_bonus
	var tied: bool = gear.has("Rope") or gear.has("Paracord")
	var bowl := 1 if gear.has("Enamel bowl") else 0
	if has_bucket and has_pot:
		var both := chance(72,[[has_trait("farmer"),10,"Earl knows where to put it"],[tied,12,"you can tie them down"]])
		add_choice({"label":"Put everything out","item":"Bucket","hint":"%d liters if nothing tips over" % (6+bonus+bowl),"pct":both.pct,"reasons":both.reasons,
			"win":func(): return await rain_collect("Bucket",6+bonus+bowl,false),
			"lose":func(): return await rain_collect("Bucket",6+bonus,true)})
	if has_bucket:
		var bucket := chance(80,[[has_trait("farmer"),10,"Earl knows where to put it"],[tied,12,"the bucket is tied down"]])
		add_choice({"label":"Put the bucket out","item":"Bucket","pct":bucket.pct,"reasons":bucket.reasons,
			"win":func(): return await rain_collect("Bucket",4+bonus,false),
			"lose":func(): return await rain_collect("Bucket",4+bonus,true)})
	if has_pot:
		add_choice({"label":"Put the pot out","item":"Pot","hint":"%d liter" % (2+bonus),
			"win":func(): return await rain_collect("Pot",2+bonus,false)})
	if not has_bucket and not has_pot and (bowl > 0 or h.owns("Enamel mug")):
		add_choice({"label":"Hold the mug out of the window","item":"Enamel mug","hint":"1 liter, slowly","win":func():
			var got := give("water",1)
			return "Your arm goes numb, but you fill the mug again and again. Water +%d." % got})
	add_choice({"label":"Stay inside and sleep","sleep":true,"win":func():
		change_mood(2)
		return "You stay warm and listen to the rain. Mood +2."})

func rain_collect(item: String, liters: int, tipped: bool) -> String:
	var selected: Node3D
	for node in h.interactables:
		if node.get_meta("label") == item: selected = node
	if selected != null:
		h.animation_busy = true
		hide_card()
		await h.stage.cue_rain(selected)
		h.animation_busy = false
	rain_bonus = 0
	if tipped: liters = 1
	var got := give("water",liters)
	var word := item.to_lower()
	if tipped: return "The wind knocks the %s over. You save only %d liters." % [word,got]
	if roll(3):
		give("food",1)
		return "You pour %d liters of rainwater into the jug. A fat frog sits in the %s. Food +1." % [got,word]
	return "You pour %d liters of rainwater into the jug." % got

func night_leak() -> void:
	h.stage.show_leak()
	h.play_rain()
	show_card("The roof hatch leaks","Water drips from the roof hatch onto the rug. The cold creeps in. Without help you'll lose health and mood.")
	var tape := chance(75,[[has_trait("mechanic"),25,"Dale seals it"]])
	add_choice({"label":"Tape the hatch","cost":{"tape":1},"pct":tape.pct,"reasons":tape.reasons,
		"win":func(): return await leak_fix(true,true),"lose":func(): return await leak_fix(true,false)})
	add_choice({"label":"Use the blanket","cost":{"blankets":1},"win":func():
		h.animation_busy = true
		hide_card()
		await h.stage.cue_leak(false)
		h.animation_busy = false
		return "The blanket keeps you warm. You sleep dry enough."})
	add_choice({"label":"Grit your teeth and sleep","sleep":true,"win":func(): return await leak_fix(false,false)})

func leak_fix(taped: bool, held: bool) -> String:
	h.animation_busy = true
	hide_card()
	await h.stage.cue_leak(taped)
	h.animation_busy = false
	if taped and held: return "The tape holds. You close the hatch and listen for the next drop."
	if has_trait("farmer"):
		change_mood(-3)
		return "Earl spreads his coat over you both. You get through the cold. Mood -3."
	h.health = maxi(0,h.health-7)
	change_mood(-8)
	return ("The tape won't stick in the wet. " if taped else "") + "The cold keeps you awake. Health -7, mood -8."

func night_walkers(warned: bool) -> void:
	h.play_door_rattle()
	var lit: bool = h.stage.lantern_light.visible
	var intro := "The dog growls low at the door, a moment before the sound. " if warned else "Without warning, something scrapes at the door. "
	intro += "Footsteps. More than one set. Something claws along the panels."
	if lit: intro += " The lantern still glows behind the curtains."
	show_card("Something at the door",intro)
	var helper := not passenger.is_empty()
	var quiet := chance(55,[[warned,15,"the dog warned you"],lit_mod(),[has_trait("scout"),10,"Jun is good at keeping quiet"],[has_trait("guard"),10,"Marcus keeps watch"],[has_weakness("loud"),-10,"Mira whispers too loudly"],[has_weakness("snorer"),-10,"Gus snores"],[painted,10,"the windows are painted black"]])
	add_choice({"label":"Kill the lights, stay quiet","sleep":true,"pct":quiet.pct,"reasons":quiet.reasons,
		"win":func():
			h.stage.set_lantern(false)
			change_mood(-3)
			return "You kill every light. The steps stop, wait, then move on. Mood -3.",
		"lose":func():
			h.stage.set_lantern(false)
			return walkers_break_in()})
	var bar := chance(80,[[warned,10,"the dog gave you time"],[has_trait("mechanic"),10,"Dale reinforces it"],[has_trait("guard"),10,"Marcus holds it shut"],[has_trait("carpenter"),15,"Gus braces it"],[reinforced_night == h.day,15,"the door is reinforced"],[has_weakness("knees"),-10,"Doris can't help"],[helper and not has_weakness("knees"),5,"there are two of you"]])
	add_choice({"label":"Barricade","cost":{"tape":1},"pct":bar.pct,"reasons":bar.reasons,
		"win":func():
			change_mood(-2)
			await h.chores.boards(true)
			return "You tape the latch and shove the crate against the door. It shudders, but holds. Mood -2.",
		"lose":func(): return walkers_break_in()})
	if gear.offer_any(["Rope", "Paracord"]):
		var tie := chance(68,[[reinforced_night == h.day,15,"the door is reinforced"],[has_trait("carpenter"),10,"Gus knows the knots"],[warned,5,"you had time"]])
		add_choice({"label":"Tie the door shut","hint":"Rope around the handle and the seat frame","pct":tie.pct,"reasons":tie.reasons,
			"win":func():
				change_mood(-2)
				return "You loop the rope around the handle and haul it tight. The door bucks against it all night, but holds. Mood -2.",
			"lose":func(): return "The knot slips. " + walkers_break_in()})
	if has_trait("scream"):
		var howl := chance(86,[[warned,5,"you had time to cover your ears"]])
		add_choice({"label":"Open the hatch for Winnie","hint":"You'll hear it too","pct":howl.pct,"reasons":howl.reasons,
			"win":func():
				change_mood(-6)
				return "Winnie leans out, and the mouth opens, and goes on opening. The scraping stops. Then you hear feet, a lot of them, running. You didn't know they could run. Mood -6.",
			"lose":func(): return "The mouth opens. One of them only tilts its head, and opens its own. " + walkers_break_in()})
	if gear.offer("Flare"):
		add_choice({"label":"Throw a flare","hint":"Bright and loud. Uses the flare.","pct":93,"reasons":["a last resort"],
			"win":func():
				gear.use_up("Flare")
				noise += 1
				if roll(4):
					energy_debt += 1
					return "The flare lands in dry grass. The walkers scatter from the flames, and so do you: you drive until the glow is gone. You'll sleep late tomorrow."
				return "Red light floods the clearing. The figures stagger away from it, into the trees. The noise will carry, though.",
			"lose":func():
				gear.use_up("Flare")
				return "The flare fizzles in the wet. " + walkers_break_in()})
	if gear.offer_any(["Hatchet","Crowbar","Hand saw","Pocketknife"]) or h.owns("Tool roll"):
		var fight := chance(35,[[has_trait("guard"),15,"Marcus fights with you"],[has_trait("carpenter"),5,"Gus swings a mean plank"],[gear.has("Hand saw"),5,"the saw has reach"],[warned,5,"you were ready"]])
		add_choice({"label":"Fight at the door","hint":"Risky","pct":fight.pct,"reasons":fight.reasons,
			"win":func():
				change_mood(-5)
				if roll(4): return "You hold the door. When it's over, one of them had a full rucksack: %s. Mood -5." % ev.random_loot(2)
				return "You hold the doorway until there are no more of them. You don't sleep after that. Mood -5.",
			"lose":func(): return walkers_break_in()})
	ev.flash_choice(60,"The first one")
	if can_flee():
		add_choice({"label":"Drive away","hint":"You'll sleep late tomorrow","pct":-1,"win":func():
			night_drive()
			energy_debt += 1
			change_mood(-4)
			noise = 0
			return "The engine roars. You drive into the dark until the steps are far behind. You'll sleep late tomorrow. Mood -4."})

func walkers_break_in() -> String:
	var dmg: int = ev.hurt(8,16)
	change_mood(-12)
	var lost := give("water",-h.rng.randi_range(1,3))
	var extra := ""
	if not passenger.is_empty() and roll(35):
		passenger.trust = clampi(passenger.trust-10,0,100)
		extra = " %s is shaken and blames you." % passenger.name
	return "The door gives. You shove and hit until they pull back. Health -%d, mood -12, and the jug lost %d liters.%s" % [dmg,-lost,extra]

func night_animal(warned: bool) -> void:
	var outside := "the bucket and boxes" if h.owns("Bucket") else "the boxes by the step"
	show_card("Rummaging outside",("The dog is already at the door, growling. " if warned else "") + "Something is rooting through %s outside. It sounds like a large animal." % outside)
	var light := chance(70,[[warned,10,"the dog barks at it"]])
	add_choice({"label":"Shine the flashlight","cost":{"flashlight":1},"pct":light.pct,"reasons":light.reasons,
		"win":func():
			if roll(35):
				give("food",1)
				return "The light scares off a fox. It dropped a dead pigeon by the step. Food +1."
			return "The light scares off a badger. It disappears into the trees.",
		"lose":func():
			give("food",-1)
			return "The animal ignores the light and drags off a bag of food. Food -1."})
	add_choice({"label":"Throw out food","cost":{"food":1},"pct":88,"win":func():
		if roll(4):
			give("raw_meat",1)
			return "The animal takes the food. In the morning there is a dead rabbit by the step, as if in payment. Raw meat +1."
		return "The animal takes the food and leaves. The rest of the night is quiet.",
		"lose":func():
			give("food",-1)
			return "It eats what you threw, then comes back for more and tears open a bag by the step. Food -1."})
	if h.owns("Pot") or h.owns("Bucket"):
		var bang := chance(72,[[warned,8,"the dog barks along"]])
		add_choice({"label":"Bang the %s" % ("pot" if h.owns("Pot") else "bucket"),"pct":bang.pct,"reasons":bang.reasons,
			"win":func():
				if roll(30): noise += 1
				return "You hammer on the metal. Whatever it was crashes off into the undergrowth.",
			"lose":func():
				h.health = maxi(0,h.health-6)
				return "It isn't scared. It rams the door, and the bucket flies into your shin as you back away. Health -6."})
	ev.flash_choice(80,"The animal")
	var ignore := chance(60,[[warned,15,"the dog keeps it away"]])
	add_choice({"label":"Try to sleep","sleep":true,"pct":ignore.pct,"reasons":ignore.reasons,
		"win":func(): return "After a while it goes quiet. Nothing seems to be missing.",
		"lose":func():
			var lost := give("water",-2)
			if h.owns("Bucket"): return "In the morning the bucket is knocked over and a water bag is torn open. Water %d." % lost
			return "In the morning a water bag by the step is torn open. Water %d." % lost})

func night_quiet() -> void:
	var lit: bool = h.stage.lantern_light.visible
	var gain := 6 + (4 if lit else 0) + (4 if not passenger.is_empty() else 0)
	var body := "No sounds outside." + (" The cat curls up beside you, purring." if h.has_cat else "")
	if lit: body += " The lantern gives a warm glow."
	if not passenger.is_empty(): body += " %s talks about the time before." % passenger.name
	show_card("A quiet night",body)
	add_choice({"label":"Sleep","sleep":true,"win":func():
		change_mood(gain)
		return "You sleep better than you have in a long time. Mood +%d." % gain})

# v47 (Agge): peaceful nights where nothing at all happens.
func night_peace() -> void:
	var lines := ["Nothing. Just the wind and the engine ticking as it cools.",
		"The night passes. Nobody comes.","You lie awake listening, but there is nothing to hear.",
		"Quiet. For once, only quiet."]
	show_card("The night passes",lines[h.rng.randi() % lines.size()])
	add_choice({"label":"Sleep","sleep":true,"win":func():
		continue_night()
		return null})

func night_knock(warned: bool) -> void:
	if visitor.is_empty(): visitor = new_visitor()
	show_card("A knock at the door",("The dog wags uncertainly at the door. " if warned else "") + "Three careful knocks. A voice asks if anyone is home.")
	add_choice({"label":"Look outside","win":func():
		hide_card()
		h.event_active = false
		h.open_peephole()
		return null})
	add_choice({"label":"Pretend no one's home","sleep":true,"win":func():
		visitor = {}
		change_mood(-2)
		return "After a while the footsteps leave. You'll never know who it was. Mood -2."})

func night_argument() -> void:
	var p := passenger
	show_card("An argument","%s is angry: \"You decide everything in here. I'm not getting enough to eat.\" Trust is low (%d)." % [p.name,p.trust])
	add_choice({"label":"Share extra food","cost":{"food":1},"win":func():
		p.trust = clampi(p.trust+15,0,100)
		return "%s takes the food and calms down. Trust +15." % p.name})
	var talk := chance(55,[[mood >= 50,10,"you are calm yourself"]])
	add_choice({"label":"Calm them down","pct":talk.pct,"reasons":talk.reasons,
		"win":func():
			p.trust = clampi(p.trust+8,0,100)
			return "You talk it through. %s finally nods. Trust +8." % p.name,
		"lose":func():
			trust_change(-10)
			change_mood(-5)
			return "It ends in shouting. %s turns away. Trust -10, mood -5." % p.name})
	add_choice({"label":"Ask them to leave","win":func():
		var name: String = p.name
		remove_passenger()
		change_mood(-6)
		return "%s packs up and walks out into the dark. Mood -6." % name})

func night_turned(warned: bool) -> void:
	var p := passenger
	show_card("The passenger has changed",("The dog suddenly barks at %s. " % p.name if warned else "") + "%s is breathing heavily, skin gray. Their eyes follow you without blinking. The bite was there all along." % p.name)
	var push := chance(50,[[warned,15,"the dog gave you a head start"],[h.flashlight.visible,5,"you can see"]])
	add_choice({"label":"Push %s out the door" % p.name,"pct":push.pct,"reasons":push.reasons,
		"win":func():
			remove_passenger("turned")
			change_mood(-15)
			return "You get them out and lock the door. They pound on it for a long time. Mood -15.",
		"lose":func():
			remove_passenger("turned")
			h.health = maxi(0,h.health-30)
			change_mood(-20)
			return "It turns into a struggle in the narrow aisle before you get them out. Health -30, mood -20."})
	add_choice({"label":"Flee outside until dawn","pct":-1,"win":func():
		remove_passenger("turned")
		h.health = maxi(0,h.health-10)
		change_mood(-12)
		energy_debt += 1
		return "You wait in the cold by the road. By morning the camper is empty. Health -10, mood -12, you'll sleep late tomorrow."})

# ---------- Overnight bookkeeping ----------

# Called by the sleep sequence once the night has passed. Returns the morning text.
func need_word(v: int, kind: String) -> String:
	if kind == "food":
		if v >= 75: return "Full"
		if v >= 45: return "Fed"
		if v >= 25: return "Hungry"
		if v > 0: return "Very hungry"
		return "Starving"
	if v >= 75: return "Quenched"
	if v >= 45: return "Fine"
	if v >= 25: return "Thirsty"
	if v > 0: return "Parched"
	return "Dehydrated"

func health_word() -> String:
	if h.health >= 75: return "Healthy"
	if h.health >= 45: return "Bruised"
	if h.health >= 25: return "Hurt"
	return "Badly hurt"

func feed(points: int) -> int:
	var before := satiety
	satiety = clampi(satiety+points,0,100)
	h.update_status()
	return satiety-before

func hydrate(points: int) -> int:
	var before := hydration
	hydration = clampi(hydration+points,0,100)
	h.update_status()
	return hydration-before

# Called every time the player spends energy on something.
func on_action(extra_thirst: int = 0) -> void:
	satiety = maxi(0,satiety-ACTION_HUNGER)
	hydration = maxi(0,hydration-ACTION_THIRST-extra_thirst)

func damage(points: int) -> void:
	h.health = clampi(h.health-points,0,100)
	h.update_status()

# ---------- Warmth ----------
# Where the night pulls you: the season, the weather, what happened, the
# holes in the camper; and what you did about it: stove, blankets, animals.
func overnight_warmth(lines: Array) -> void:
	# Both the game and the simulator advance the calendar before overnight().
	var evening := int(h.day) - 1
	var target := 68
	var why := []
	if seasons.winter:
		target -= 48
		why.append("winter")
	match seasons.weather:
		"wind": target -= 8
		"drizzle": target -= 6
		"heat": target += 18
	if night_event in ["kulde","m_freeze"]: target -= 18
	elif night_event in ["regn","laek","storm","hagl"]: target -= 8
	target -= 4*int(scars.marks.get("crack",0))
	# v63: insulation keeps some warmth in every night, not just on the cold ones.
	if up != null and up.has("insulation"):
		target += 12
		why.append("insulation")
	if stove_day == evening:
		# v67: kindling burns out in an hour. Wood lasts the night.
		target += (16 if stove_wet_day == evening else 30) if stove_wood_day == evening else 10
		why.append("stove")
		# A night by the stove dries a little of the wet wood.
		if wet_wood > 0: wet_wood -= 1
	if fire_warm_day == evening: target += 10
	if meal_day == evening: target += 8
	target += 7*mini(h.blankets,2)
	if h.has_dog and dog_hurt == 0: target += 5
	if h.has_cat: target += 3
	if not passenger.is_empty() and not away(): target += 3
	var before := warmth
	warmth = clampi(int(round(warmth*0.4 + target*0.6)),0,100)
	if warmth < 15:
		h.health = maxi(0,h.health-10)
		change_mood(-5)
		lines.append("You couldn't stop shivering all night. Health -10. Get the stove going.")
	elif warmth < 35:
		h.health = maxi(0,h.health-3)
		change_mood(-2)
		lines.append("A cold night. You wake stiff and slow. Health -3.")
	elif warmth > 85:
		hydration = maxi(0,hydration-8)
		lines.append("A hot, sticky night. You sweated through it, and you're thirstier for it.")
	elif before < 35 and warmth >= 50:
		lines.append("Warm, for once. You slept properly.")

func warmth_word() -> String:
	if warmth > 85: return "Too hot"
	if warmth >= 60: return "Warm"
	if warmth >= 35: return "Cool"
	if warmth >= 15: return "Cold"
	return "Freezing"

func warmth_hint() -> String:
	if warmth > 85: return "You'll get thirsty faster."
	if warmth < 35:
		var tips := ["Light the stove"]
		if h.blankets > 0: tips.append("use a blanket")
		if h.has_dog: tips.append("keep the dog close")
		return ", ".join(tips) + "."
	return "Nights take it, the stove gives it back."

func count_word(n: int, what: String) -> String:
	if n <= 0: return "No %ss" % what
	if n == 1: return "One %s" % what
	if n <= 3: return "A few %ss" % what
	if n <= 6: return "Several %ss" % what
	return "Plenty of %ss" % what

func tank_word() -> String:
	var f: float = float(h.water)/h.WATER_CAPACITY
	if h.water <= 0: return "empty"
	if f < 0.15: return "nearly empty"
	if f < 0.4: return "low"
	if f < 0.65: return "about half full"
	if f < 0.95: return "mostly full"
	return "full"

# Energy for a new day, built from the body's state.
# v61 (Agge): daylight instead of energy. The day has six parts, Dawn to
# Dusk. Your body doesn't take parts away, it makes you sleep late: hungry,
# thirsty, cold, hurt or after a bad night you wake further into the day.
# Winter takes the light from the end of the day.
const DAY_PARTS := ["Dawn","Morning","Midday","Afternoon","Evening","Dusk"]
var day_len := 6
var slept_late := 0
var dark_work_day := -1

func daylight_today() -> int:
	if not seasons.winter: return 6
	return 4 if h.day >= seasons.winter_day + 14 else 5

func daylight_index(remaining: int) -> int:
	# Spread shorter winter days over the same six positions on the sun arc.
	return clampi(roundi(5.0 * (day_len - remaining) / maxi(1,day_len - 1)),0,5)

func part_now() -> String:
	if h.night: return "Night"
	if h.energy <= 0: return "Dark"
	return DAY_PARTS[daylight_index(h.energy)]

func morning_energy(lines: Array) -> int:
	day_len = daylight_today()
	var late := 0
	var why := []
	if satiety < 25: why.append("hunger kept waking you")
	if hydration < 25: why.append("your head pounds from thirst")
	if warmth < 35: why.append("the cold was in your bones")
	if h.health < 30: why.append("your injuries ache")
	late += why.size()
	if bad_night: energy_debt = maxi(energy_debt,1)
	if energy_debt > 0:
		late += energy_debt
		why.append("the night kept you awake")
	late = mini(late,day_len-2)
	slept_late = late
	if late > 0:
		# v63: the morning line stays short; the reasons go in the diary.
		lines.append("You sleep until %s." % DAY_PARTS[daylight_index(day_len - late)].to_lower())
		var mine := {"hunger kept waking you":"Hunger kept waking me.","your head pounds from thirst":"My head pounds from thirst.",
			"the cold was in your bones":"The cold got into my bones.","your injuries ache":"Everything aches.","the night kept you awake":"The night kept me awake."}
		var said := []
		for w in why: said.append(mine.get(w,""))
		morning_notes.append("I slept late. " + " ".join(said))
	if day_len < 6: lines.append("Winter: the light goes early.")
	if sick > 0: lines.append("You're sick. Big jobs take longer today.")
	if fever > 0:
		late = mini(late+1,day_len-2)
		lines.append("Fever. Your legs are water and the light hurts.")
	return day_len - late

var night_notes: Array = []     # v65: what the night meant, for the diary
var morning_notes: Array = []   # v63: first-person morning lines for the diary page

func overnight() -> String:
	var lines := []
	morning_notes.clear()
	var harm := 0
	var heal := 0
	var hard_extra := 0
	satiety = maxi(0,satiety-NIGHT_HUNGER-seasons.night_hunger()-hard_extra)
	hydration = maxi(0,hydration-NIGHT_THIRST-seasons.night_thirst())
	# v57: hunger weakens you for days before it starts to really hurt.
	if satiety == 0:
		starving_nights += 1
		var bite := 3 if starving_nights <= 3 else 8
		harm += bite
		change_mood(-6)
		lines.append(("Your stomach has stopped asking. You're weak. Health -%d." if starving_nights <= 3 else "You're starving. Your hands shake. Health -%d.") % bite)
	else:
		starving_nights = 0
		if satiety < 25:
			change_mood(-3)
			lines.append("You went to bed hungry.")
	# Thirst is faster: three nights without water and you're in real trouble.
	if hydration == 0:
		harm += 18
		change_mood(-8)
		lines.append("You're dehydrated. Your head is splitting. Health -18.")
	elif hydration < 25:
		change_mood(-3)
		lines.append("Your lips are cracked and your head pounds. Drink today.")
	elif hydration < 55:
		lines.append("Your mouth is dry when you wake.")
	overnight_warmth(lines)
	if satiety >= 45 and hydration >= 45 and energy_debt == 0 and warmth >= 25:
		heal = 8 if h.stage.lantern_light.visible or mood >= 60 else 5
	if h.stage.lantern_light.visible: change_mood(3)
	if stove_day == h.day - 1:
		change_mood(2)
		if heal > 0: heal += 3
		if warmth >= 35: lines.append("The stove kept the cold out.")
		h.set_stove(false)
	if wound > 0:
		wound += 1
		if wound >= 3:
			harm += 8
			change_mood(-4)
			lines.append("The wound on your arm is hot and red. Health -8. It needs a clean dressing.")
			# v75: left long enough, a dirty wound brings a fever with it.
			if wound >= 4 and fever == 0: fever = 3
		else:
			lines.append("The scratch on your arm throbs.")
	if sick > 0:
		sick -= 1
		harm += 4
		hydration = maxi(0,hydration-12)
		satiety = maxi(0,satiety-8)
		lines.append("Your stomach cramps all night. Health -4, extra thirst and hunger." if sick > 0 else "The stomach cramps finally ease.")
	if h.get("haunt") != null: h.haunt.morning(lines)
	overnight_hurts(lines)
	if raw_meat > 0 and not has_trait("butcher") and roll(35):
		give("raw_meat",-1)
		lines.append("One piece of raw meat has gone bad.")
	if dog_hurt > 0:
		dog_hurt -= 1
		if dog_hurt == 0 and h.has_dog: lines.append("The dog is walking without a limp again.")
	if not passenger.is_empty(): overnight_passenger(lines)
	else:
		change_mood(-3)
	if h.has_cat and mood < 35 and roll(50):
		change_mood(4)
		lines.append("The cat slept on your chest. Mood +4.")
	if mood == 0:
		harm += 6
		lines.append("You struggle to find a reason to get up.")
	# v61: a fed, watered, warm-enough night still mends you a little, even
	# when the night also took something.
	if heal > harm and h.health < 100:
		var healed: int = mini(heal-harm,100-h.health)
		h.health += healed
		morning_notes.append("Fed, watered, warm enough. I mended a little in the night.")
	elif harm > heal:
		h.health = maxi(0,h.health-(harm-heal))
	h.energy = morning_energy(lines)
	energy_debt = 0
	# v76: after a bad night the view isn't steady for the first seconds.
	if bad_night and not no_cues and h.get("pov") != null: h.pov.tremble(5.0)
	bad_night = false
	noise = 0
	talks_today = 0
	jobs.new_day()
	seasons.morning(lines)
	jobs.morning_wear(lines,night_event in ["regn","storm","gale"])
	if h.ambience != null: h.ambience.morning(lines)
	if keep != null: keep.morning(lines)
	if ev != null and ev.side != null: ev.side.morning(lines)
	omen_morning(lines)
	if walker != null: walker.morning(lines)
	if has_trait("trapper") and place.left("game") > 0 and roll(30):
		place.take("game")
		give("raw_meat",1)
		lines.append("Walt caught a hare in his snare. Raw meat +1.")
	tonight = pick_tonight()
	if quiet != null: tonight = quiet.night(tonight)
	if stay_nights >= 1 and h.stop_number == last_stop:
		lines.append("More tracks around the camper than yesterday. Staying here is getting dangerous.")
	var tier := danger_tier()
	if tier > told_tier:
		told_tier = tier
		morning_notes.append(["","Fewer cars on the roads now, and more of them burned out. The nights are getting worse.","The stops are picked over. Things move in daylight now.","Hardly anything is left out there. Every night is a fight."][tier])
		lines.append("The world feels worse this morning.")
	horde.morning(lines)
	rival.morning(lines)
	up.morning(lines,night_event)
	if passenger.is_empty() and visitor.is_empty() and h.day >= 3 and roll(visitor_rate):
		visitor = new_visitor()
		lines.append("Someone is waiting outside the door.")
	h.update_status()
	var status_line := "Morning. %s, %s." % [need_word(satiety,"food"),need_word(hydration,"water").to_lower()]
	if not passenger.is_empty() and passenger.get("ate",false) and not away(): status_line += " %s ate from the fridge." % passenger.name
	lines.push_front(status_line)
	because_lines(lines)
	if night_event != "": scars.after_night(night_event,int(night_snap.get("health",h.health)) - h.health)
	if h.food == 0 and int(night_snap.get("food",1)) > 0: note_turn(h.day,"the fridge ran empty")
	if h.water == 0 and bottles_full == 0: note_turn(h.day,"the last of the water was gone")
	if wound > 0 and int(night_snap.get("health",0)) > 0 and not turns.any(func(t): return "wound" in t.text and h.day - int(t.day) < 8): note_turn(h.day,"a wound that wasn't cleaned")
	write_diary()
	return " ".join(lines)

func overnight_passenger(lines: Array) -> void:
	var p := passenger
	if away():
		p.away = int(p.away) - 1
		if p.away <= 0: expedition_return(lines)
		else: lines.append("No sign of %s yet." % p.name)
		return
	var portions := 2 if has_weakness("hungry") else 1
	var drink := 2 if has_weakness("frail") else 1
	if h.food >= portions:
		give("food",-portions)
		p.trust = clampi(p.trust+3,0,100)
		p["ate"] = true
	else:
		p["ate"] = false
		trust_change(-15)
		lines.append("%s didn't get enough food. Trust -%d." % [p.name,30 if has_weakness("impatient") else 15])
	if h.water >= drink: give("water",-drink)
	else:
		trust_change(-10)
		lines.append("%s is thirsty." % p.name)
	if has_trait("optimist"): change_mood(4)
	if has_weakness("worrier"): change_mood(-2)
	if has_weakness("grief") and talk_topics_day != h.day - 1:
		change_mood(-3)
		lines.append("%s sat awake all night, looking at you. \"I do so prefer a conversation,\" he says." % p.name if p.get("id","") == "mortimer" else "%s sat awake staring at an old photo." % p.name)
	if has_weakness("clumsy") and h.water > 0 and roll(12):
		give("water",-1)
		lines.append("%s knocked a cup over in the dark. Water -1." % p.name)
	if has_trait("painter"): change_mood(2)
	strange_nights(lines)
	if p.has("want") and p.want != "":
		p.want_days -= 1
		if p.want_days <= 0:
			trust_change(-6)
			lines.append("%s gave up waiting for what they asked for. Trust -6." % p.name)
			p.want = ""
	elif p.trust >= 35 and roll(35):
		# v68 (continuity): only ask for what this camper can give.
		var wants: Array = p.get("wants",["food"]).filter(func(w): return want_possible(w))
		if not wants.is_empty():
			p.want = wants[h.rng.randi_range(0,wants.size()-1)]
			p.want_days = 3
	if p.bitten:
		p.infection = int(p.get("infection",0)) + 1
		# v87: there's a mask in the way. The tape is all you get to see.
		if has_weakness("masked"): lines.append("The tape along %s's mask has come loose again. It's wet underneath." % p.name)
		elif p.infection == 1: lines.append("%s is sweating and says it's just a cold." % p.name)
		elif p.infection >= 2: lines.append("%s is gray and shaking. Something is very wrong." % p.name)
	elif has_weakness("cough"):
		lines.append("%s was coughing again last night." % p.name)
	people.overnight(lines)
	if passenger.is_empty(): return
	# v56: they remember what you did, and say so now and then.
	var mem: Array = p.get("memory",[])
	if h.food == 0: remember("the night there was nothing to eat",-3)
	if not mem.is_empty() and roll(20):
		var m: String = mem[h.rng.randi() % mem.size()]
		var ti: int = h.rng.randi()%3
		lines.append(["%s is quiet tonight. \"I keep thinking about %s.\"","%s brings up %s again, out of nowhere.","\"Do you remember %s?\" %s asks. You do."][ti] % ([m,p.name] if ti == 2 else [p.name,m]))
	# Warning signs before someone gives up on you.
	if p.trust >= 10 and p.trust < 40 and roll(35):
		lines.append(["%s counted the tins in the fridge when they thought you were asleep." % p.name,"%s sleeps with their bag packed and their boots on." % p.name,"%s has been looking at the road map a lot." % p.name][h.rng.randi()%3])
	# v74: before they walk, they pack. One day to change their mind.
	if p.trust < 10 and h.company != null and h.company.last_chance(lines): pass
	elif int(p.get("leaving_day",-1)) == h.day - 1 and p.trust < 20:
		p.erase("leaving_day")
		lines.append("The bag is gone from the door. So is %s." % p.name)
		rival.on_left(p)
		remove_passenger()
		change_mood(-6)
	elif p.trust < 10:
		var stolen := ""
		if roll(40):
			for id in ["batteries","tape","medicine","food"]:
				if amount(id) > 0:
					give(id,-1)
					stolen = " and took the %s" % ITEM_NAMES[id]
					break
		lines.append("%s left during the night%s." % [p.name,stolen])
		rival.on_left(p)
		remove_passenger()
		change_mood(-6)
	elif p.trust < 25:
		lines.append("%s seems distant and talks about making it alone." % p.name)
	if not passenger.is_empty(): set_seat()
	if not passenger.is_empty() and h.company != null:
		h.company.promise_check(lines)
		h.company.morning(lines,night_event)

# v87: Winnie, Smiley, Marina and Vince. What they give you and what they
# cost you both happen at night, and both have to be seen to be believed.
func strange_nights(lines: Array) -> void:
	var n := str(passenger.name)
	if has_trait("tide"):
		var more := give("water",2)
		if more > 0: lines.append("The jug is fuller than it was. The floor around it is wet. Water +%d." % more)
	if has_trait("faceless") and roll(40):
		var id: String = ["food","matches","batteries","scrap","bandages","tape"][h.rng.randi() % 6]
		var got := give(id,1 if id != "matches" else 3)
		if got > 0: lines.append(["%s was out among them all night. He's brought you something. %s +%d.","There are bootprints from the trees to the door, and %s sits very still at the end of them. %s +%d.","\"Nobody was using it,\" says %s. %s +%d."][h.rng.randi() % 3] % [n,str(ITEM_NAMES.get(id,id)).capitalize(),got])
	if has_weakness("feeds") and h.food > 0 and roll(35):
		give("food",-1)
		lines.append(["The door was open when you woke. %s was feeding the ducks. Food -1.","\"They were so hungry, duckling,\" says %s. There's an empty tin on the step, licked clean. Food -1."][h.rng.randi() % 2] % n)
	if has_weakness("masked"): change_mood(-2)
	if has_weakness("damp") and roll(35):
		var first: int = h.rng.randi() % 3
		for step in 3:
			var id: String = ["matches","batteries","wood"][(first+step) % 3]
			if amount(id) <= 0: continue
			var lost := give(id,-2 if id == "matches" else -1)
			lines.append("%s sat by the shelf last night, dripping. %s %d." % [n,{"matches":"The matches are soaked. Matches","batteries":"A battery has gone green. Batteries","wood":"The firewood is wet through. Wood"}[id],lost])
			break
	if has_weakness("pills"):
		if amount("medicine") > 0 and roll(22):
			give("medicine",-1)
			lines.append("%s is very, very cheerful this morning. Medicine -1." % n)
		elif roll(18):
			energy_debt += 1
			lines.append("%s talked until dawn. You bought two things. You don't have either of them." % n)

func remember(what: String, trust: int) -> void:
	if passenger.is_empty() or away(): return
	var mem: Array = passenger.get("memory",[])
	if what in mem: return
	mem.append(what)
	if mem.size() > 6: mem.pop_front()
	passenger.memory = mem
	trust_change(trust)

func trust_change(delta: int) -> void:
	if passenger.is_empty(): return
	if delta < 0 and has_weakness("impatient"): delta *= 2
	# v57: someone who promised to stay to the end doesn't walk out over a bad week.
	passenger.trust = clampi(passenger.trust+delta,15 if passenger.get("loyal",false) else 0,100)

# ---------- Visitors and passenger ----------

# v57: what this run was, for the last screen. Numbers live only there.
var run_stats := {"met":0,"rode":[],"lost":0,"bad_nights":0,"quiet_nights":0}

func new_visitor() -> Dictionary:
	run_stats.met = int(run_stats.met) + 1
	if walker != null: walker.choose()
	var old: Dictionary = neighbour_again()
	if not old.is_empty(): return old
	var pool := []
	for i in ROSTER.size():
		if i not in seen and roster_ok(i): pool.append(i)
	if pool.is_empty():
		seen.clear()
		for i in ROSTER.size():
			if roster_ok(i): pool.append(i)
	var index: int = pool[h.rng.randi_range(0,pool.size()-1)]
	seen.append(index)
	return person(index)

# v0.92 (Agge): what you told Earl about the tape comes back to the door.
func neighbour_again() -> Dictionary:
	if story.neighbour == "" or story.neighbour_met or h.day < 4 or not roll(60): return {}
	for i in ROSTER.size():
		if str(ROSTER[i].id) != "henning": continue
		if i == walker_idx or i in seen or not has_picture(i): return {}
		story.neighbour_met = true
		seen.append(i)
		var v := person(i)
		v.bitten = false
		if story.neighbour == "gave":
			v.intro = "I know that camper. The lake, in the rain. You gave me your tape."
			v.owes = true
		else:
			v.intro = "I know that camper. The lake, in the rain. No tape, you said."
			v.grudge = true
		return v
	return {}

# v57: a person can only come to the door once there's a picture of them.
func roster_ok(i: int) -> bool:
	return i != walker_idx and has_picture(i)   # v75: he walks; he never knocks as a stranger

func has_picture(i: int) -> bool:
	var sp: String = ROSTER[i].sprite
	return ResourceLoader.exists("res://art/%s.png" % sp) or FileAccess.file_exists("res://art/%s.png" % sp)

# v83: Tess is no longer in the game. A run saved with her goes on with Dale,
# the other mechanic, and keeps the trust you had built.
func replace_removed_people() -> void:
	var dale: Dictionary = {}
	for i in ROSTER.size():
		if ROSTER[i].id == "dale":
			dale = ROSTER[i]
			if walker_idx >= 0 and not has_picture(walker_idx): walker_idx = i
	for p in [passenger,visitor,rival.who]:
		if str(p.get("id","")) == "sofie": p.merge(dale,true)

# v44: one person from the roster, ready to be a visitor or a passenger.
func person(index: int) -> Dictionary:
	var v: Dictionary = ROSTER[index].duplicate()
	v.bitten = h.rng.randf() < 0.3
	v.asked_who = false
	v.asked_bite = false
	v.asked_need = false
	v.looked = false
	v.clue = false
	v.want = ""
	v.story_step = 0
	# v52: some only want a lift to somewhere down the road; others want to stay.
	if h.rng.randf() < 0.4:
		v.ride = "lift"
		v.lift_left = h.rng.randi_range(2,5)
		v.lift_to = LIFT_PLACES[h.rng.randi() % LIFT_PLACES.size()]
	else: v.ride = "follow"
	# Arms crossed hides the forearms: bitten visitors do it more often.
	var r: float = h.rng.randf()
	if v.bitten: v.pose = "cross" if r < 0.55 else ("sad" if r < 0.8 else "stand")
	else: v.pose = "cross" if r < 0.15 else ("sad" if r < 0.45 else "stand")
	if people != null: people.dress(v)
	return v

const LIFT_PLACES := ["Kenora","Fort Frances","Vermilion Bay","Nestor Falls","Ely","Rainy River","Sioux Lookout"]

func is_lift(p: Dictionary) -> bool:
	return str(p.get("ride","follow")) == "lift"

# After each drive: a passenger who only wanted a lift gets closer to home.
func lift_drive() -> void:
	if passenger.is_empty() or away() or not is_lift(passenger): return
	var p := passenger
	p.lift_left = int(p.lift_left) - 1
	if p.lift_left > 0: return
	var thanks := ""
	match h.rng.randi_range(0,3):
		0: thanks = "They leave you %s." % ev.random_loot(3)
		1: thanks = "They press %s into your hands." % ev.random_loot(2)
		2:
			give("medicine",1)
			thanks = "They leave a bottle of pills on the seat. Medicine +1."
		_:
			change_mood(10)
			thanks = "They hug you, which nobody has done in a long time. Mood +10."
	jobs.pending_note = "%s gets out at the turn for %s. \"This is me. Thank you.\" %s" % [p.name,p.lift_to,thanks]
	remove_passenger()

var cast := preload("res://cast_3d.gd").new()
var wardrobe:=preload("res://timber_cast.gd").new()
func visitor_texture(v: Dictionary) -> Texture2D:
	if v.has("poses"):
		var t: Texture2D = h.stage.load_picture(v.poses.get(v.get("pose","stand"),v.sprite))
		if t != null: return people.wound_texture(t,v)
	return people.wound_texture(wardrobe.dress(h.stage.load_picture(v.sprite),str(v.get("id",""))),v)

# Seated pose from how the passenger feels about you right now.
func seat_pose(p: Dictionary) -> String:
	if p.trust < 30 or (p.bitten and p.infection >= 1): return "sitcross"
	if p.trust < 50 or satiety < 30 or mood < 35 or p.get("want","") != "": return "sitsad"
	return "sit"

func open_door_view() -> void:
	var figure: TextureRect = h.peephole_picture.get_node("Visitor")
	var tint := Color(0.62,0.66,0.72) if h.night else Color.WHITE
	h.peephole_picture.get_node("Background").modulate = tint
	figure.modulate = tint
	if visitor.is_empty():
		h.clear_choices()
		h.guest.clear()
		figure.texture = null
		h.stage.hide_visitor_dialogue()
		h.message.text = "No one is outside. Just the wind in the trees."
		# v72: later in a run, now and then, someone stands far out at the
		# edge of the lens, half behind the frame. Look again and they're gone.
		if h.day >= 4 and edge_day != h.day and (h.director.ok("edge",mini(6+h.day,24)/100.0) if h.get("director") != null else roll(mini(6+h.day,24))):
			edge_day = h.day
			if h.guest.edge():
				h.message.text = "Just the wind in the trees."
				if h.sound != null: h.sound.play_fx("steps",-20.0,0.8)
				if h.nightfx != null: h.nightfx.head_up()
		h.button("Back [Esc]",h.close_detail,h.choices)
		return
	# v89: a figure that breathes and looks around. The few without a model
	# are still painted.
	if not h.guest.arrive(visitor):
		figure.texture = visitor_texture(visitor)
		figure.offset_left = -300
		figure.offset_right = 130
		figure.offset_top = -95.0
		figure.offset_bottom = 735.0
	var speaker: String = visitor.name if visitor.asked_who else "Stranger"
	h.stage.show_visitor_dialogue(speaker,visitor.intro)
	door_buttons()

func door_buttons() -> void:
	h.clear_choices()
	var v := visitor
	var who: Button = h.button("Who are you?",func(): ask_who(),h.choices)
	who.disabled = v.asked_who
	var bite: Button = h.button("Have you been bitten?",func(): ask_bite(),h.choices)
	bite.disabled = v.asked_bite
	var need: Button = h.button("What do you need?",func(): ask_need(),h.choices)
	need.disabled = v.get("asked_need",false)
	var look: Button = h.button("Look closer",func(): look_closer(),h.choices)
	look.disabled = v.looked
	if str(v.get("wound","")) != "" and v.looked:
		var asha: bool = has_trait("nurse") and not away()
		var cw: Button = h.button("Ask %s to check the wound" % passenger.name if asha else "Check the wound · 1 bandage",func(): people.check_wound(),h.choices)
		cw.disabled = v.get("wound_checked",false) or (h.bandages < 1 and not asha)
		cw.tooltip_text = "Pass a bandage through the gap and watch them change the dressing."
	var invite: Button = h.button("Give a lift" if is_lift(v) and v.asked_who else "Let in",func(): invite(),h.choices)
	invite.disabled = not passenger.is_empty() or v.get("confessed",false) or week_alone()
	if week_alone(): invite.tooltip_text = "Not this week."
	elif not passenger.is_empty(): invite.tooltip_text = "There's only room for one passenger."
	elif v.get("confessed",false): invite.tooltip_text = "You know what that wound is."
	h.button("Turn away",func(): refuse(),h.choices)
	h.button("Back [Esc]",h.close_detail,h.choices)
	var info := "The door is locked. Ask, look closer, or decide."
	if str(v.get("wound","")) != "" and not v.looked: info = "Something's wrong with them. Look closer, or decide."
	if not passenger.is_empty(): info += " You already have a passenger."
	h.message.text = info

func ask_who() -> void:
	visitor.asked_who = true
	var said: String = visitor.story
	story.meet(visitor)
	if visitor.get("owes",false):
		visitor.owes = false
		give("tape",1)
		give("food",2)
		said = "The hose held for three hundred miles. Here's your tape back, and something for the kindness."
		story.meet(visitor,"He brought my tape back, and two tins.")
	elif visitor.get("grudge",false): said = "The hose went outside Bemidji. I walked the rest. I'm not here to talk about tape."
	if is_lift(visitor): said += " I just need a ride to %s. It's not far. I'll make it worth it." % visitor.lift_to
	h.stage.show_visitor_dialogue(visitor.name,said)
	h.message.text = "%s · %s" % [visitor.name,visitor.trait_text]
	door_buttons()
	h.message.text = "%s · %s" % [visitor.name,visitor.trait_text]

func ask_need() -> void:
	visitor.asked_need = true
	var speaker: String = visitor.name if visitor.asked_who else "Stranger"
	h.stage.show_visitor_dialogue(speaker,people.need_line(visitor))
	door_buttons()
	h.message.text = ""

func ask_bite() -> void:
	visitor.asked_bite = true
	var speaker: String = visitor.name if visitor.asked_who else "Stranger"
	var line: String = Who.line(visitor,"bite_no","No. You can see my hands if you want.")
	var note := "The answer comes quickly and calmly."
	if visitor.bitten:
		# v69: people tell a priest the truth more often.
		var priest := 25 if str(passenger.get("id","")) == "tom" and not away() else 0
		if roll(int(visitor.honest*60) + priest):
			line = Who.line(visitor,"bite_yes","... Yes. It's not deep, I promise.")
			note = "A confession. You won't open the door for that."
			visitor.clue = true
			visitor.confessed = true
		else:
			line = Who.line(visitor,"bite_lie","No! No, of course not.")
			if roll(50):
				note = "The voice cracks, and their eyes dart away."
				visitor.clue = true
			else: note = "The answer comes quickly."
	if str(visitor.get("wound","")) != "" and not visitor.confessed: line += " " + people.wound_story(visitor)
	h.stage.show_visitor_dialogue(speaker,line)
	door_buttons()
	h.message.text = note

func look_closer() -> void:
	visitor.looked = true
	var find_pct := 65
	if h.night: find_pct = 30 if not h.flashlight.visible else 80
	if has_trait("nurse"): find_pct += 20
	var note := ""
	var wl: String = people.wound_line(visitor)
	if wl != "":
		# v57: a wound is plain to see. What made it isn't.
		note = wl + " " + ("It could be a bite. It could be anything." if not visitor.bitten or not roll(find_pct) else "They keep it turned away from you.")
		if visitor.bitten and note.ends_with("away from you."): visitor.clue = true
	elif visitor.bitten and roll(find_pct):
		visitor.clue = true
		note = "They keep one arm pressed against their side. They're sweating, though it isn't warm."
	elif visitor.bitten:
		note = "You can't make out anything clearly%s." % (" in the dark" if h.night and not h.flashlight.visible else "")
	else:
		note = "The clothes are dirty, but hands and neck look clean."
	var tell: String = people.liar_tell(visitor)
	if tell != "": note += " " + tell
	door_buttons()
	h.message.text = note

func invite() -> void:
	if not passenger.is_empty() or week_alone(): return
	passenger = visitor.duplicate()
	if not str(passenger.name) in run_stats.rode:
		run_stats.rode.append(str(passenger.name))
		if run_stats.rode.size() == 1 and h.music != null: h.music.play("company")
	passenger.trust = 50 if not visitor.clue else 40
	if str(visitor.id) == "henning" and story.neighbour != "": passenger.trust += 25 if story.neighbour == "gave" else -20
	passenger.infection = 0
	visitor = {}
	set_seat()
	change_mood(6)
	var name: String = passenger.name
	# v89: the dog and the cat want to know who that is.
	if h.get("pets") != null: h.pets.greet(h.pets.PLACES["door"])
	note_turn(h.day,"you let %s in" % name)
	story.meet(passenger,"Came aboard.")
	var text := "You open the door and let %s in. %s Mood +6. Click them to talk." % [name,passenger.trait_text]
	text += " " + boarding_gift()
	finish_door(text)

# v55 (Agge, like DSWTF): whoever climbs aboard brings something of their own.
# What it is depends on who they are; how much is luck, and now and then
# they have nothing left at all.
static var GIFTS := {"asha":[["bandages",1,1],["medicine",1,1]],"bent":[["raw_meat",1,2],["food",1,2]],
	"casey":[["tape",1,1],["scrap",1,3]],"karsten":[["batteries",1,2],["food",1,1]],"jun":[["bottle",1,2],["empty_bottle",1,2]],
	"mira":[["food",1,2],["matches",1,2]],"henning":[["food",2,3],["wood",1,2]],"inger":[["medicine",1,1],["bandages",1,1]],
	"preben":[["raw_meat",2,3]],"dale":[["scrap",2,3],["tape",1,1]],"kenzie":[["food",1,1],["matches",1,2]],"tom":[["blankets",1,1],["food",1,2]],"viggo":[["matches",1,2],["batteries",1,1]],"ejnar":[["wood",1,2],["scrap",1,2]],"tove":[["blankets",1,1],["food",1,1]]}
const GIFT_LINES := ["%s digs in a coat pocket and puts %s on the table. \"For the ride.\"","%s empties a backpack onto the floor: %s. \"It's all I've got.\"","%s hands you %s without a word."]

func boarding_gift() -> String:
	var p := passenger
	if roll(15): return "%s turns out empty pockets. \"Sorry. I've got nothing left.\"" % p.name
	var pool: Array = GIFTS.get(str(p.id),[["food",1,1]])
	var g: Array = pool[h.rng.randi() % pool.size()]
	var n := give(str(g[0]),rng_int(int(g[1]),int(g[2])))
	if n <= 0: return "%s offers you something, but you have no room for it." % p.name
	var what := "%d %s" % [n,ITEM_NAMES.get(g[0],g[0])]
	if Who.has(str(p.id),"gift"): return Who.fill(Who.line(p,"gift",""),what)
	return GIFT_LINES[h.rng.randi() % GIFT_LINES.size()] % [p.name,what] + " (+%s)" % what

func refuse() -> void:
	var name: String = visitor.name if visitor.asked_who else "The stranger"
	var text := "%s walks back into the dark." % name if h.night else "%s walks on down the road." % name
	if not visitor.bitten and Who.has(str(visitor.id),"refused"): text = Who.line(visitor,"refused","")
	if visitor.clue:
		text += " You think it was the right call."
		remember("how you saw the bite on %s before they did" % name.replace("The stranger","the stranger"),2)
	elif visitor.asked_who:
		remember("%s, the one you turned away at the door" % name,-3)
	if visitor.asked_who:
		note_turn(h.day,"you turned %s away" % name)
		story.meet(visitor,"I didn't open.")
	else:
		change_mood(-3)
		text += " You feel guilty. Mood -3."
	if roll(15):
		give("food",1)
		text += " Later you find a tin left by the door. Food +1."
	rival.on_refused(visitor)
	people.remember_refused(visitor)
	visitor = {}
	finish_door(text)

func finish_door(text: String) -> void:
	h.close_detail()
	h.message.text = text
	if current_event == "banken":
		h.event_active = true
		show_result(text)

func set_seat() -> void:
	# v73: their things on the table show where trust stands.
	if h.get("company") != null: h.company.call_deferred("sync_things")
	var seat: Sprite3D = h.companion.get_child(0)
	if cast.h == null: cast.setup(h)
	cast.face_away()
	var figure: bool = cast.seat({} if away() else passenger)
	seat.visible = not figure
	if seat.has_meta("blink"): seat.remove_meta("blink")
	var area: Node3D
	for a in h.interactables:
		if a.get_meta("label","") == "Passenger": area = a
	if passenger.is_empty() or away():
		h.companion.visible = false
		if area != null: area.visible = false
		return
	if area != null:
		area.position = cast.SOFA_EDGE + Vector3(-0.32,0.95,0) if figure else h.companion.position + Vector3.UP*0.62
		area.get_child(0).shape.size = Vector3(0.85,1.35,0.62) if figure else Vector3(0.70,1.15,0.35)
	if passenger.has("poses"):
		var pose_tex: Texture2D = h.stage.load_picture(passenger.poses[seat_pose(passenger)])
		if pose_tex != null:
			seat.texture = pose_tex
			seat.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			# Same scale as the standing sprites (224 px = 2.18 m in the 1.3x cabin).
			var sit_h := 2.18*pose_tex.get_height()/224.0
			seat.pixel_size = sit_h/pose_tex.get_height()
			seat.position.y = -0.80 + sit_h*0.5
			h.companion.visible = true
			if area != null: area.visible = true
			return
	var full := visitor_texture(passenger)
	if full != null:
		var img := full.get_image()
		var crop := img.get_region(Rect2i(0,0,img.get_width(),int(img.get_height()*0.56)))
		seat.texture = ImageTexture.create_from_image(crop)
		var key:String=passenger.get("id","")
		if wardrobe.lids.has(key) and passenger.get("wound","")=="":
			seat.set_meta("blink",[seat.texture,wardrobe.lids[key],4.6+posmod(key.hash(),37)*.085])
		seat.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		# Head to hips of an adult is ~0.9 m; the cabin is ~1.3x real scale.
		var tall := 1.22
		seat.pixel_size = tall / crop.get_height()
		seat.position.y = -0.06 + tall*0.5
	h.companion.visible = true
	if area != null: area.visible = true

# ---------- v44/v47: expeditions ----------
# A passenger goes out with a little food and water. How long they're gone
# is not up to you: anything from one night to four. Longer trips find more
# and risk more. If you drive on while they're out, they have to find you.
const TRIP_PLACES := ["the houses down the road","the gas station","the town","the clinic","the farms to the north","the school"]

func send_out(target: String, dog: bool = false):
	var p := passenger
	note_turn(h.day,"you sent %s out to search" % str(p.name))
	if dog: dog_leaves()
	var r: float = h.rng.randf()
	var d := 1 if r < 0.4 else (2 if r < 0.75 else (3 if r < 0.95 else 4))
	p.away = d
	p.away_days = d
	p.away_target = target
	p.away_where = TRIP_PLACES[h.rng.randi() % TRIP_PLACES.size()]
	p.away_stop = h.stop_number
	set_seat()
	return "%s packs a bag and heads for %s%s. \"Don't leave without me.\"" % [p.name,p.away_where," with the dog at their heel" if dog else ""]

func trip_for(days: int) -> Dictionary:
	return {"days":days,"risk":[0,6,12,20,28][days],"bite":[0,4,8,13,18][days]}

func expedition_card() -> void:
	var p := passenger
	h.clear_choices()
	morning_active = true
	h.event_active = true
	show_card("Send %s out" % p.name,"They'll take some food and two bottles of water. What should they look for? No telling when they'll be back.")
	result_title = "Send %s out" % p.name
	var skill: String = trip_skill_text(p)
	for target in ["food","water","medicine","anything"]:
		add_choice({"label":target.capitalize(),"no_home":true,
			"hint":"Look for %s. No promises." % target if target != "anything" else "Bring back whatever they find.",
			"reasons":["helps: %s" % skill] if skill != "" else [],
			"win":func():
				# v69 (Agge): then what they take along, the dog included.
				outing.pack_card("passenger",target)
				return null})
	add_choice({"label":"Not now","win":func():
		continue_night()
		return null})

# v55: the dog can go with them. It finds food and smells trouble, but then
# it isn't here to warn you at night, and it can get hurt out there.
func dog_free() -> bool:
	return h.has_dog and dog_hurt == 0 and dog_with == ""

func dog_card(target: String) -> void:
	h.clear_choices()
	show_card("Send %s out" % passenger.name,"The dog is watching the door. It would go with them, if you let it.")
	add_choice({"label":"Send the dog along","hint":"Finds more food and spots danger. It won't be here to warn you.",
		"win":func(): return send_out(target,true)})
	add_choice({"label":"Keep the dog here","hint":"It stays and keeps watch with you.",
		"win":func(): return send_out(target,false)})

var dog_with := ""   # v55: "" = here, "passenger" = out with them

func dog_leaves() -> void:
	dog_with = "passenger"
	h.has_dog = false
	if h.v4.dog != null: h.v4.dog.visible = false

func dog_returns() -> void:
	dog_with = ""
	h.has_dog = true
	if h.v4.dog != null: h.v4.dog.visible = true

# v55 (Agge): people are good at different things out there.
const TRIP_SKILL := {
	"nurse":{"medicine":1.5,"text":"knows which cabinets hold medicine"},
	"pharmacist":{"medicine":1.8,"text":"knows what the pills are"},
	"trapper":{"food":1.4,"meat":1.8,"text":"sets snares on the way"},
	"butcher":{"food":1.2,"meat":2.4,"text":"hunts, and brings back meat"},
	"scout":{"water":1.6,"risk":-6,"text":"finds water and keeps out of sight"},
	"guard":{"risk":-6,"text":"knows how to stay alive out there"},
	"mechanic":{"scrap":2.0,"part":1.5,"text":"strips wrecks for useful parts"},
	"carpenter":{"scrap":1.6,"text":"brings back scrap and nails"},
	"scholar":{"page":1.8,"part":1.3,"text":"reads maps, finds what others miss"},
	"farmer":{"food":1.5,"text":"knows where farms keep their stores"},
	"optimist":{"mood":1.0,"text":"comes back cheerful, whatever happens"},
	"painter":{"mood":1.0,"text":"sees things others walk past"},
	"scream":{"risk":-6,"text":"has a way of making them turn round"},
	"faceless":{"risk":-12,"scrap":1.4,"text":"walks right past them, and they let him"},
	"tide":{"water":2.0,"text":"always comes back with water, one way or another"},
	"sleepless":{"part":1.4,"food":1.2,"text":"doesn't stop to sleep, and talks people out of things"}}

func trip_skill(p: Dictionary, key: String) -> float:
	return float(TRIP_SKILL.get(str(p.get("trait","")),{}).get(key,1.0 if key != "risk" else 0.0))

func trip_skill_text(p: Dictionary) -> String:
	return str(TRIP_SKILL.get(str(p.get("trait","")),{}).get("text",""))

func trip_risk(trip: Dictionary) -> int:
	var r: int = trip.risk
	r += int(trip_skill(passenger,"risk"))
	if dog_with == "passenger": r -= 4
	r -= int(passenger.get("trust",50))/20
	# v69: a weapon, a map, binoculars: they come home more often.
	var pack: Array = passenger.get("away_pack",[])
	r -= outing.bonus_of(pack,"fight") + outing.bonus_of(pack,"odds")/3 + (3 if outing.bonus_of(pack,"escape") > 0 else 0)
	return maxi(2,r)

func expedition_return(lines: Array) -> void:
	var p := passenger
	var trip := trip_for(clampi(int(p.get("away_days",1)),1,4))
	trip.where = str(p.get("away_where","the houses down the road"))
	p.erase("away")
	var dog: bool = dog_with == "passenger"
	var moved: bool = h.stop_number != int(p.get("away_stop",h.stop_number))
	if moved and not roll(80 if p.trait == "scout" else (75 if dog else 55)):
		lines.append("%s never found the camper again. You moved on, and they went back to an empty road." % p.name)
		var gone_with: String = outing.passenger_back(p,false)
		if gone_with != "": lines.append(gone_with)
		dog_lost(lines)
		remove_passenger()
		change_mood(-10)
		return
	if roll(trip_risk(trip)):
		lines.append("%s never came back from %s." % [p.name,trip.where])
		var gone_with: String = outing.passenger_back(p,false)
		if gone_with != "": lines.append(gone_with)
		dog_lost(lines)
		remove_passenger()
		change_mood(-12)
		return
	var got := []
	var d: int = trip.days
	# v51: what they looked for tilts what they bring, but guarantees nothing.
	# v55: more food overall, people's skills, and the dog's nose.
	var target: String = str(p.get("away_target","anything"))
	var mul := {"food":1.0,"water":1.0,"medicine":1.0}
	if target in mul:
		for k in mul: mul[k] = 1.7 if k == target else 0.55
	var food: int = int(round((rng_int(1,2) + d + (1 if dog else 0))*(1.5 if target == "food" else mul.food)*trip_skill(p,"food")))
	# v57 (Agge): water is easier to find out there: streams, rain barrels, taps.
	var water: int = int(round((rng_int(2,4)+d)*(2.0 if target == "water" else maxf(mul.water,0.8))*trip_skill(p,"water")))
	if food > 0:
		food = give("food",food)
		if food > 0: got.append("food")
	if water > 0:
		water = give("water",water)
		if water > 0: got.append("water")
	var meat_odds := int((15 + 10*d + (25 if dog else 0))*trip_skill(p,"meat")*(1.3 if target == "food" else 1.0))
	if roll(mini(meat_odds,92)):
		var meat := give("raw_meat",rng_int(1,2) + (1 if trip_skill(p,"meat") > 2.0 else 0))
		if meat > 0: got.append("raw meat")
	if roll(25+10*d):
		if give("empty_bottle",1) > 0: got.append("an empty bottle")
	if d >= 2:
		for id in ["batteries","tape"]:
			if roll(int(55*(0.6 if target in mul else 1.0))):
				if give(id,1) > 0: got.append(ITEM_NAMES.get(id,id))
	if roll(int((20+10*d)*trip_skill(p,"scrap"))):
		var sc := give("scrap",rng_int(1,2))
		if sc > 0: got.append("scrap")
	# v69 (night list B7): only the long trips find the big things.
	if d >= 3 and roll(30):
		if roll(40):
			var part: String = goals.find_part()
			if part != "": lines.append(part.replace("You also find","They also found"))
		else:
			var tool: String = jobs.find_gear()
			if tool != "": got.append("a " + tool.to_lower())
	var med_chance := int((20*d)*mul.medicine*trip_skill(p,"medicine"))
	if roll(mini(med_chance,90)):
		var meds := 1 + (1 if d >= 3 and roll(50) else 0)
		give("medicine",meds)
		got.append("medicine")
		if roll(40):
			give("bandages",1)
			got.append("bandages")
	# v69: what you gave them pays off.
	var pack: Array = p.get("away_pack",[])
	var wood: int = outing.bonus_of(pack,"wood")
	if wood > 0 and give("wood",wood) > 0: got.append("firewood")
	var jugs: int = outing.bonus_of(pack,"water")
	if jugs > 0 and give("water",jugs) > 0: got.append("extra water")
	if outing.bonus_of(pack,"meat") + outing.bonus_of(pack,"fish") > 0 and roll(50):
		if give("raw_meat",1) > 0: got.append("raw meat")
	if outing.bonus_of(pack,"medicine") > 0 and roll(40):
		if give("medicine",1) > 0: got.append("pills from a cellar")
	if outing.bonus_of(pack,"pry") > 0 and roll(50):
		if give("food",1) > 0: got.append("tins from a locked pantry")
	if outing.bonus_of(pack,"carry") > 0:
		var more: String = ev.random_loot(outing.bonus_of(pack,"carry"))
		if more != "nothing you can carry": got.append(more)
	if got.is_empty(): got.append("nothing at all")
	var line := "%s is back from %s with %s." % [p.name,trip.where,", ".join(got)]
	var gear_line: String = outing.passenger_back(p,true)
	if gear_line != "": line += " " + gear_line
	if h.company != null:
		var story: String = h.company.trip_story(p)
		if story != "": line += " " + story
	if moved: line += " They followed your tire tracks for miles."
	if dog:
		line += " The dog found half of it, they say."
		if roll(6+4*d):
			dog_hurt = 2
			line += " It's limping on a hind leg."
		dog_returns()
	if trip_skill(p,"mood") > 0.0 and roll(60):
		change_mood(4)
		line += " They tell it like an adventure. Mood +4."
	if d >= 3 and roll(int(25*trip_skill(p,"page"))):
		var page: String = goals.find_page("search")
		if page != "": line += " " + page
	elif roll(int(10*d*trip_skill(p,"part"))):
		var part: String = goals.find_part()
		if part != "": line += " They also carried back " + part.trim_prefix("You also find ")
	if roll(trip.bite):
		p.bitten = true
		p.infection = 0
		line += " There's a tear in their sleeve and they keep that arm close."
	elif roll(15):
		line += " There's a tear in their sleeve. Snagged on a fence, they say."
	if roll(10*d):
		line += " They're limping and need to sleep."
		trust_change(-2)
	else:
		p.trust = clampi(int(p.trust)+8,0,100)
	lines.append(line)

func dog_lost(lines: Array) -> void:
	if dog_with != "passenger": return
	if roll(55):
		dog_returns()
		dog_hurt = 2
		lines.append("At dawn the dog comes back alone, muddy and shaking.")
	else:
		dog_with = ""
		lines.append("The dog didn't come back either.")
		change_mood(-8)

func remove_passenger(reason: String = "") -> void:
	if not passenger.is_empty(): note_turn(h.day,"%s was gone" % str(passenger.name))
	# v69: everyone who rode with you leaves a polaroid above the door.
	if keep != null: keep.remember(passenger,reason)
	story.meet(passenger,"Gone.")
	passenger = {}
	set_seat()

func passenger_menu() -> void:
	if passenger.is_empty(): return
	var p := passenger
	h.clear_choices()
	var mood_line := "trusts you" if p.trust >= 70 else ("is wary" if p.trust >= 35 else "is suspicious")
	var want_line := ""
	if p.get("want","") != "": want_line = " They asked for %s." % WANT_TEXT.get(p.want,"something")
	if is_lift(p): want_line += " Riding as far as %s." % p.lift_to
	h.message.text = "%s %s. %s%s" % [p.name,mood_line,p.trait_text,want_line]
	if h.company != null and h.company.leaving():
		h.company.leaving_menu()
		return
	# v0.91 (Agge): talking is free. Your time together is what costs.
	var talk: Button = h.button("Talk",func():
		talk_paid_day = h.day
		talk_menu(),h.choices)
	talk.disabled = talks_today >= 3
	if talk.disabled: talk.tooltip_text = "%s wants some quiet now." % p.name
	var help: Button = h.button(str(p.get("help_text","Ask for help")),func(): ask_help(),h.choices)
	help.disabled = help_day == h.day or p.trust < 40
	help.tooltip_text = "They don't trust you enough yet." if p.trust < 40 else "Once a day."
	for b in [talk,help]:
		if b.disabled: b.visible = false
	h.button("Time together",func(): together_menu(),h.choices)
	h.button("Decide",func(): decide_menu(),h.choices)
	if h.detail_mode == "passenger": h.button("Back [Esc]",h.close_detail,h.choices)
	else: h.button("Close",h.clear_choices,h.choices)

# v0.91: never more than a handful of buttons at once. What you do with a
# passenger is on one page, what you do about them on another.
func together_menu() -> void:
	if passenger.is_empty(): return
	h.clear_choices()
	h.message.text = "%s looks up." % passenger.name
	var meal: Button = h.button("Share a meal",func(): talk_meal(),h.choices)
	meal.visible = h.food > 0 and talks_today < 3
	meal.tooltip_text = "A tin from the fridge."
	var tea: Button = h.button("Make tea",func(): talk_tea(),h.choices)
	tea.visible = h.owns("Enamel mug") and tea_day != h.day and h.water > 0 and gear.can_light() and talks_today < 3
	tea.tooltip_text = "Water and a flame. Once a day."
	var afternoon: Button = h.button("Spend the afternoon · 2 daylight",func(): jobs.afternoon(),h.choices)
	afternoon.visible = pace.job_open("afternoon") and jobs.afternoon_day != h.day and h.energy >= 2
	h.button("Back",func(): passenger_menu(),h.choices)

func decide_menu() -> void:
	if passenger.is_empty(): return
	var p := passenger
	h.clear_choices()
	h.message.text = "%s doesn't know what you're thinking." % p.name
	var send: Button = h.button("Send out to search",func(): expedition_card(),h.choices)
	send.visible = pace.job_open("send") and p.trust >= 50 and not is_lift(p)
	send.tooltip_text = "No telling how long."
	h.button("Check for bites · 1 daylight",func(): inspect_passenger(),h.choices)
	h.button("Ask them to leave",func(): ask_to_leave(),h.choices)
	h.button("Back",func(): passenger_menu(),h.choices)

const WANT_TEXT := {
	"blanket":"a blanket of their own","food":"an extra portion of food","water":"two liters of water to wash with",
	"medicine":"something for the pain","batteries":"batteries for their flashlight","hot_meal":"a hot meal",
	"stove":"a warm night by the stove","music":"some music"
}
const WANT_COST := {"blanket":{"blankets":1},"food":{"food":1},"water":{"water":2},"medicine":{"medicine":1},"batteries":{"batteries":1}}

func want_possible(id: String) -> bool:
	match id:
		"music": return h.owns("Radio")
		"hot_meal": return h.owns("Pot")
	return true

func want_met(id: String) -> bool:
	match id:
		"hot_meal": return meal_day == h.day
		"stove": return stove_day == h.day
		"music": return music_day == h.day
	return can_pay(WANT_COST.get(id,{}))

func say(line: String, note: String = "") -> void:
	if h.get("voices") != null: h.voices.speak(str(passenger.id),line)
	h.message.text = "%s: \"%s\"%s" % [passenger.name,line,("  " + note) if note != "" else ""]

func talk_menu() -> void:
	if passenger.is_empty(): return
	var p := passenger
	h.clear_choices()
	if talks_today >= 3:
		say(Who.line(p,"tired","Can we just sit for a while?"))
		h.button("Back",func(): passenger_menu(),h.choices)
		return
	h.message.text = h.pines.passenger(self)+" What do you want to talk about?" + (" They're getting tired of talking." if talks_today >= 2 else "")
	h.button("How are you?",func(): talk_feelings(),h.choices)
	var step: int = p.get("story_step",0)
	if step < 3: h.button("Your story",func(): talk_story(),h.choices)
	if str(p.get("want","")) != "": h.button("Need anything?",func(): talk_need(),h.choices)
	if not p.get("asked_bite_today",-1) == h.day: h.button("Hiding something?",func(): talk_bite(),h.choices)
	h.button("Back",func(): passenger_menu(),h.choices)

func after_talk(trust: int, mood_delta: int) -> String:
	talks_today += 1
	talk_topics_day = h.day
	trust_change(trust)
	change_mood(mood_delta)
	set_seat()
	var parts := []
	if trust != 0: parts.append("Trust %+d" % trust)
	if mood_delta != 0: parts.append("mood %+d" % mood_delta)
	return (", ".join(parts) + ".") if not parts.is_empty() else ""

func talk_feelings() -> void:
	var p := passenger
	var line: String = Who.line(p,"fine","I'm all right. Better than out there.")
	if p.bitten and p.infection >= 1: line = Who.line(p,"fever","I'm fine. It's just a fever. Stop looking at me like that.")
	elif p.trust < 30: line = Who.line(p,"distrust","Honestly? I don't know if I can trust you.")
	elif satiety < 30: line = Who.line(p,"hungry","We're both hungry. I can hear your stomach from here.")
	elif p.get("want","") != "": line = Who.fill(Who.line(p,"want","I keep thinking about %s. Silly, I know."),WANT_TEXT.get(p.want,"something"))
	elif mood < 35: line = Who.line(p,"low","You look worse than I feel. Talk to me.")
	elif p.trust >= 70: line = Who.line(p,"happy","Good, actually. I'm glad it was your door I knocked on.")
	var note := after_talk(2,1)
	say(line,note)
	h.button("Back",func(): talk_menu(),h.choices)

func talk_story() -> void:
	var p := passenger
	var step: int = p.get("story_step",0)
	var needs: int = [0,40,60][step]
	h.clear_choices()
	if p.trust < needs:
		var note := after_talk(0,0)
		say(Who.line(p,"later","Maybe another time."),note)
	else:
		var key: String = ["story","story2","story3"][step]
		p.story_step = step + 1
		var note := after_talk(5,3)
		if step == 2:
			var page: String = goals.find_page("story")
			if page != "": note += " " + page
		say(str(p.get(key,p.story)),note)
		if step == 2 and roll(30):
			change_mood(4)
			h.message.text += " You feel closer to them. Mood +4."
		# v69 (night list C10): the end of their story comes with something from before.
		if step == 2:
			var tool: String = jobs.find_gear()
			if tool != "": h.message.text += " Afterwards they dig in their bag and put a %s on the shelf. \"I won't need it as much as you.\"" % tool.to_lower()
	h.button("Back",func(): talk_menu(),h.choices)

func talk_need() -> void:
	var p := passenger
	h.clear_choices()
	var want: String = p.get("want","")
	if want == "":
		say(Who.line(p,"nothing","Nothing. Just... keep driving."),after_talk(1,0))
		h.button("Back",func(): talk_menu(),h.choices)
		return
	say(Who.fill(Who.line(p,"ask","If you can, I'd really like %s."),WANT_TEXT.get(want,"something")),"Soon, if you can." if int(p.get("want_days",3)) <= 1 else "")
	var b: Button = h.button("Give it to them",func(): fulfil_want(),h.choices)
	b.disabled = not want_met(want)
	if WANT_COST.has(want): b.text += "  (" + cost_text(WANT_COST[want]) + ")"
	else: b.tooltip_text = {"hot_meal":"Cook a hot meal today first.","stove":"Light the stove today first.","music":"Play music today first (cassette player or radio)."}.get(want,"")
	h.button("Back",func(): talk_menu(),h.choices)

func fulfil_want() -> void:
	var p := passenger
	var want: String = p.get("want","")
	if want == "" or not want_met(want): return
	if WANT_COST.has(want): pay(WANT_COST[want])
	p.want = ""
	h.clear_choices()
	var note := after_talk(15,5)
	var gift := ""
	var r: float = h.rng.randf()*100.0
	if r < 4.0 and not charm:
		charm = true
		gear.sync()
		gift = " They press a small carved bird into your hand. \"For luck.\""
	elif r < 30.0:
		var pool := ["bandages","batteries","matches","tape","food"]
		var id: String = pool[h.rng.randi_range(0,pool.size()-1)]
		if give(id,1) > 0: gift = " Later they hand you something from their bag: %s +1." % ITEM_NAMES[id]
	say(Who.line(p,"thanks","Thank you. Really. I won't forget it."),note + gift)
	h.button("Back",func(): passenger_menu(),h.choices)

func talk_bite() -> void:
	var p := passenger
	p.asked_bite_today = h.day
	h.clear_choices()
	if p.bitten and roll(int(p.honest*55) + (15 if p.trust >= 60 else 0)):
		say(Who.line(p,"confess","...You're right. It was a dog, I think. Or I tell myself that."),"A confession. Medicine might still help.")
		after_talk(4,-2)
		p.confessed = true
	elif p.bitten:
		say(Who.line(p,"deny","No. I told you already."),"They pull their sleeve down. " + after_talk(-2,0))
	else:
		say(Who.line(p,"clean","Seriously? Again? Look at my arms, then."),"Nothing. They are hurt that you asked. " + after_talk(-4,0))
	h.button("Back",func(): talk_menu(),h.choices)

func talk_meal() -> void:
	if h.food <= 0: return
	give("food",-1)
	feed(25)
	h.clear_choices()
	var bowl: bool = gear.has("Enamel bowl")
	var note := after_talk(8 + (3 if bowl else 0),4)
	say(Who.line(passenger,"meal","I didn't know how hungry I was." if not bowl else "From a real bowl. Like at home."),note + " You eat too.")
	if p_want("food"):
		passenger.want = ""
		h.message.text += " That was what they wanted."
	h.button("Back",func(): talk_menu(),h.choices)

func p_want(id: String) -> bool:
	return not passenger.is_empty() and passenger.get("want","") == id

func talk_tea() -> void:
	if not gear.light_fire(): 
		h.message.text = "The flame won't take."
		return
	give("water",-1)
	tea_day = h.day
	hydrate(15)
	h.clear_choices()
	say(Who.line(passenger,"tea","Tea. Real tea. Where did you even find this?"),after_talk(6,5) + " Thirst eased.")
	h.button("Back",func(): talk_menu(),h.choices)

# v69 (Agge): passengers with a trade do that work for you, once a day,
# at no daylight. They must be aboard and trust you enough.
var perk_day := -1
func helper(skill: String) -> String:
	if passenger.is_empty() or away() or perk_day == h.day: return ""
	if int(passenger.get("trust",0)) < 40 or not has_trait(skill): return ""
	if passenger.get("liar",false): return ""   # a liar can't do what they claimed
	return str(passenger.name)

func use_helper() -> void:
	perk_day = h.day
	trust_change(1)

func ask_help() -> void:
	var p := passenger
	if help_day == h.day or p.trust < 40: return
	help_day = h.day
	h.clear_choices()
	if p.trust < 60 and roll(20):
		say(Who.line(p,"notoday","Not today. Ask me tomorrow."),"They don't trust you enough yet to go out of their way.")
		h.button("Back",func(): passenger_menu(),h.choices)
		return
	var text := ""
	match p.get("help",""):
		"heal":
			var healed: int = mini(12,100-h.health)
			h.health += healed
			wound = 0
			text = "Asha cleans and dresses your cuts properly. Health +%d, wounds treated." % healed
		"snare":
			snare_set = true
			snare_stop = h.stop_number
			text = "Walt sets a snare by the tree line. Check it in the morning, if you're still here."
		"fix":
			# v68: the tool roll never runs out; what wears is the camper.
			if jobs.wear > 0 and roll(70):
				jobs.wear = maxi(0,jobs.wear-15)
				text = "%s spends an hour under the hood with the tool roll. The engine sounds better for it." % passenger.name
			else:
				text = "%s finds a half roll of tape behind a loose dash panel. Tape +%d." % [passenger.name,give("tape",1)]
		"lure":
			# v87: they walk off after her voice.
			noise = 0
			stay_nights = maxi(0,stay_nights-1)
			if horde.active: horde.dist = mini(horde.dist+1,5)
			change_mood(-2)
			text = "Winnie walks out to the road and calls. Nothing you did today will draw anything here now. Mood -2."
		"visit":
			if roll(65): text = "Smiley walks off down the road and is back within the hour. In his arms: %s." % ev.random_loot(1)
			else: text = "Smiley walks off down the road and comes back with nothing. \"Moved,\" he says."
		"watch":
			watch_night = h.day
			text = "Marcus sits by the door with the lights off. \"Sleep. I'll wake you.\" Threats tonight are easier."
		"water":
			# v68 (continuity): only where there is water, in something to carry it.
			var can: int = jobs.carry()
			if not place.has_water(): text = "%s walks the ditches for an hour. \"Nothing. Not a puddle.\"" % passenger.name
			elif can <= 0: text = "%s finds the water, but there's nothing to carry it back in." % passenger.name
			elif roll(80): text = "%s comes back from the water with all you could carry. Water +%d." % [passenger.name,give("water",mini(can,3))]
			else:
				noise += 1
				text = "%s slips on the bank and spills most of it. Water +%d. That was loud." % [passenger.name,give("water",1)]
		"cheer":
			change_mood(10)
			text = "Father Tom tells you about the worst wedding he ever did, with a goat in it. You laugh until it hurts. Mood +10." if passenger.id == "tom" else "%s does impressions of people you both have never met. You laugh until it hurts. Mood +10." % passenger.name
		"forage":
			var r: float = h.rng.randf()
			if place.left("forage") > 0 and r < 0.65:
				place.take("forage")
				text = "Earl comes back with an armful of crab apples and nettles. Food +%d." % give("food",1)
			elif place.left("game") > 0 and r > 0.9:
				place.take("game")
				text = "Earl comes back with a hare from someone's old trap. Raw meat +%d." % give("raw_meat",1)
			else: text = "Earl comes back empty-handed. \"Somebody's been through here already.\"" if place.left("forage") <= 0 else "Earl comes back empty-handed. \"Not today.\""
		"pills":
			if roll(35): text = "Doris finds a strip of good pills in the lining of the bag. Medicine +%d." % give("medicine",1)
			else: text = "Doris sorts the pills by color and date. \"None of these are worth taking.\""
		"butcher":
			if raw_meat > 0:
				var n := raw_meat
				give("raw_meat",-n)
				var got := give("food",n*2)
				text = "Frank salts and smokes the meat over the stove pipe. %d raw meat becomes %d portions of food." % [n,got]
			elif place.left("game") > 0 and roll(45):
				place.take("game")
				text = "Frank comes back from the hedgerow with a pigeon and a grin. Raw meat +%d." % give("raw_meat",1)
			else: text = "Frank comes back with nothing. \"They know a butcher when they see one.\""
		"study":
			stop_bonus = 1
			text = "Ellis pores over the map. \"The next place has a back room. And tonight: %s\"" % RADIO_HINTS.get(tonight,"... calm, I think ...")
		"reinforce":
			reinforced_night = h.day
			text = "Gus braces the door with a cut seat slat and two hinges from the cupboards. It will hold better tonight."
		"paint":
			if not painted:
				painted = true
				text = "Ruth paints the insides of the windows black, leaving thin stars. Light no longer shows outside."
			else:
				change_mood(8)
				text = "Ruth paints you asleep in the driver's seat, in soot and coffee. Mood +8."
		_:
			change_mood(4)
			text = "They help where they can. Mood +4."
	trust_change(2)
	set_seat()
	text = who_did(text)
	# Nobody brags about coming back with nothing.
	var failed := false
	for w in ["empty-handed","Not a puddle","nothing to carry","spills most","None of these","comes back with nothing"]:
		if w in text: failed = true
	if not failed and Who.has(str(p.id),"help"): text += " " + Who.line(p,"help","")
	h.message.text = text
	h.button("Back",func(): passenger_menu(),h.choices)

func inspect_passenger() -> void:
	if not h.spend_energy(): return
	var p := passenger
	h.clear_choices()
	var pct: int = chance(75,[[h.flashlight.visible,10,"the flashlight is on"],[p.infection >= 1,15,"the symptoms are obvious"]]).pct
	if p.bitten and roll(pct):
		show_card("A bite","You find a half-healed bite on %s's forearm." % p.name)
		var cure := chance(55 - p.infection*20,[[has_trait("nurse"),20,"Asha knows what she's doing"],[has_trait("pharmacist"),15,"Doris gets the dose right"]])
		add_choice({"label":"Give medicine","cost":{"medicine":1},"pct":cure.pct,"reasons":cure.reasons,
			"win":func():
				p.bitten = false
				p.infection = 0
				trust_change(15)
				return "The fever drops over the next hours. %s looks you in the eye and thanks you. Trust +15." % p.name,
			"lose":func(): return "The medicine doesn't help. The wound is still dark and hot."})
		add_choice({"label":"Ask them to leave","win":func():
			var name: String = p.name
			remove_passenger("sent away")
			change_mood(-8)
			return "%s leaves without a word. Mood -8." % name})
		add_choice({"label":"Leave it for now","sleep":true,"win":func(): return "You say nothing. But you keep watch."})
		return
	trust_change(-6)
	h.message.text = "You find no bite%s. %s takes it badly. Trust -6." % [" you're sure of" if p.bitten else "",p.name]

func ask_to_leave() -> void:
	var name: String = passenger.name
	rival.on_thrown_out(passenger)
	remove_passenger()
	change_mood(-5)
	h.clear_choices()
	h.message.text = "%s gathers their things and leaves. Mood -5." % name

# ---------- Daytime item uses ----------

func pet_cat() -> void:
	if cat_day == h.day:
		h.message.text = "The cat has had enough attention for today."
		return
	cat_day = h.day
	h.anims.cat_purr()
	change_mood(6)
	h.message.text = "The cat purrs in your lap for a while. Mood +6."

# v69 (E): the road you chose at the title, and how this run began.
var mode := "normal"
var start_kind := "plain"
var past := ""
var mutation := ""
const RUNS := preload("res://runs.gd")

# Called by main.start_intro for a real run (tests keep the fixed seed).
func begin_run(m: String) -> void:
	mode = m
	if h.get("director") != null: h.director.reset()
	if h.get("haunt") != null: h.haunt.reset()
	if gale != null: gale.reset()
	if walker != null: walker.reset()
	h.rng.seed = RUNS.seed_for(m)
	story.setup(self)
	seasons.setup(self)
	horde.setup(self)
	run_salt = h.rng.randi()
	var fixed: bool = m in ["daily","weekly"]
	var sd: int = RUNS.seed_for(m) if fixed else h.rng.randi()
	start_kind = RUNS.start_for(sd)
	past = str(RUNS.past_for(sd)[0])
	var mu: Array = RUNS.mutation_for(sd)
	mutation = str(mu[0]) if not mu.is_empty() else ""

# From the prologue: the start's effect, and its line for the first page.
func apply_start() -> String:
	match start_kind:
		"frost": seasons.winter_day = maxi(12,seasons.winter_day - 7)
		"cut":
			wound = maxi(wound,1)
			h.health = maxi(40,h.health - 12)
		"low": jobs.fuel = maxi(1,int(jobs.fuel * 0.5))
		"dry": h.water = mini(h.water,4)
	var out := []
	for st in RUNS.STARTS:
		if st[0] == start_kind and str(st[1]) != "": out.append(str(st[1]))
	# v69 (Agge's idea 33): who you were before.
	match past:
		"nurse":
			give("bandages",2)
			give("medicine",1)
		"hunter": h.food = maxi(0,h.food-2)
	for p in RUNS.PASTS:
		if p[0] == past: out.append(str(p[1]))
	# v69 (Agge's idea 34): a different road now and then.
	match mutation:
		"early_snow": seasons.winter_day = maxi(12,seasons.winter_day - 10)
		"many": horde.rate += 5
		"full_tank": jobs.fuel = 100
	for mu in RUNS.MUTATIONS:
		if mu[0] == mutation: out.append(str(mu[1]))
	# v69 (Agge's idea 35): this week's rule.
	if mode == "weekly":
		match str(RUNS.week_rule()[0]):
			"thin": h.food = mini(h.food,1)
			"dry": h.water = mini(h.water,3)
	h.update_status()
	return " ".join(out)

# v69 (night list D16): some bad nights leave signs the morning before.
# What the sign means is for the player to learn; nothing says so.
var omen := ""
const OMENS := {
	"ulv":["Big paw prints in the mud, circling the camper twice.","Something has been at the trash bag. Long scratches in the dirt."],
	"vildsvin":["The ground along the road is torn up, rooted through overnight.","A musky smell by the back wheel."],
	"vandrere":["Footprints on the road, bare feet, going both ways.","A shoe in the ditch that wasn't there last night."],
	"tyv":["Someone's cigarette butts by the bushes. Fresh.","The fuel cap is scratched, as if someone tried it."],
}
func omen_morning(lines: Array) -> void:
	if omen != "" or h.day < 4 or not roll(14): return
	var keys := OMENS.keys()
	omen = keys[h.rng.randi() % keys.size()]
	var t: Array = OMENS[omen]
	lines.append(t[h.rng.randi() % t.size()])

func week_alone() -> bool:
	return mode == "weekly" and str(RUNS.week_rule()[0]) == "alone"

func hard() -> bool: return mode == "hard"

# A quiet line in the corner, once per achievement, ever.
func ach(id: String) -> void:
	if not RUNS.unlock(id): return
	log_text("ACH",id)
	if h.sound != null: h.sound.play_fx("toast",-14.0)
	if h.get_viewport() == null: return
	var layer := CanvasLayer.new()
	layer.layer = 60
	h.add_child(layer)
	var l := Label.new()
	l.text = "\u25c6  " + RUNS.title_of(id)
	l.add_theme_font_size_override("font_size",20)
	l.add_theme_color_override("font_color",Color("ead28f"))
	l.add_theme_color_override("font_outline_color",Color(0.04,0.02,0.02))
	l.add_theme_constant_override("outline_size",6)
	if h.ui != null and h.ui.font != null: l.add_theme_font_override("font",h.ui.font)
	l.position = Vector2(h.get_viewport_rect().size.x - 380,96 + 30*toasts)
	toasts += 1
	layer.tree_exiting.connect(toast_gone)
	l.size = Vector2(360,30)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	l.modulate.a = 0.0
	layer.add_child(l)
	var tw := layer.create_tween()
	tw.tween_property(l,"modulate:a",1.0,0.6)
	tw.tween_interval(3.0)
	tw.tween_property(l,"modulate:a",0.0,1.2)
	tw.tween_callback(layer.queue_free)

# v69 (I): the Steam demo is the first week. Export with the "demo" feature
# (or run with -- demo) and the road ends there.
const DEMO_DAYS := 7
func demo() -> bool:
	return OS.has_feature("demo") or "demo" in OS.get_cmdline_user_args()

func demo_end() -> void:
	game_over = true
	h.event_active = true
	hide_card()
	h.clear_choices()
	preload("res://save_game.gd").delete()
	var layer := CanvasLayer.new()
	layer.layer = 45
	h.add_child(layer)
	var dark := ColorRect.new()
	dark.color = Color(0.01,0.008,0.012,0.0)
	dark.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dark.theme = h.ui.base_theme
	layer.add_child(dark)
	var box := VBoxContainer.new()
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation",14)
	dark.add_child(box)
	for pair in [["A WEEK ON THE ROAD",46,Color("ead28f")],["The road goes on, north, toward the lake. Cal is still out there.",20,Color("e8dcc0")],["This is the end of the demo. Thank you for playing Still Here.",18,Color("a89878")]]:
		var l := Label.new()
		l.text = pair[0]
		l.add_theme_font_override("font",h.ui.font)
		l.add_theme_font_size_override("font_size",pair[1])
		l.add_theme_color_override("font_color",pair[2])
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		box.add_child(l)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation",20)
	box.add_child(row)
	var again := Button.new()
	again.text = "Title screen"
	again.custom_minimum_size = Vector2(220,46)
	again.pressed.connect(func(): h.get_tree().reload_current_scene())
	row.add_child(again)
	var quit_b := Button.new()
	quit_b.text = "Quit"
	quit_b.custom_minimum_size = Vector2(220,46)
	quit_b.pressed.connect(func(): h.get_tree().quit())
	row.add_child(quit_b)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if h.music != null: h.music.play("demo")
	layer.create_tween().tween_property(dark,"color:a",0.94,1.6)

var toasts := 0
func toast_gone() -> void: toasts = maxi(0,toasts-1)

func day_achievements() -> void:
	if h.day >= 2: ach("first_night")
	if h.day >= 7: ach("week")
	if h.day >= 30: ach("month")
	if h.day >= 60: ach("sixty")
	if h.day >= seasons.winter_day + 10: ach("winter")
	if mode == "daily" and h.day >= 10: ach("today")
	if mode == "weekly" and h.day >= 10: ach("this_week")
	if keep != null and keep.gone.size() >= 5: ach("faces")
	if h.day >= 20:
		if h.has_dog: ach("good_dog")
		if h.has_cat: ach("cat_person")
		if (run_stats.rode as Array).is_empty(): ach("alone")
		if int(run_stats.get("raids",0)) == 0: ach("clean_hands")
	if not passenger.is_empty() and int(passenger.get("aboard",0)) >= 14: ach("company")

# v69 (D): a piece of what happened, remembered across runs (lore.gd).
var lore_notes := []
func find_lore(where: String, kind: String = "note") -> String:
	var lore = preload("res://lore.gd")
	var frag: Array = lore.next_fragment(h.rng,kind)
	if lore.seen().size() >= lore.FRAGMENTS.size(): ach("whole_story")
	var line := "%s: \"%s\"" % [where,frag[1]]
	lore_notes.append(line)
	story.clip("on the radio" if kind == "voice" else "a note",str(frag[0]),str(frag[1]))
	return line

func listen_radio() -> void:
	if radio_day == h.day:
		h.message.text = "The radio only hisses. Try again tomorrow."
		return
	radio_day = h.day
	music_day = h.day
	h.anims.held_use("Radio")
	h.anims.radio_tune()
	# v74: now and then, between two stations, something that isn't one.
	var odd: String = h.uneasy.radio_line() if h.get("uneasy") != null else ""
	if odd != "":
		h.message.text = odd
		return
	change_mood(3)
	var goal_line: String = goals.radio_line()
	# v0.92: some evenings the news instead. It isn't always right.
	var news_line: String = preload("res://signs.gd").radio(story) if goal_line == "" and h.day < JUNE_LAST+6 and roll(30) else ""
	# v69: the stations go quiet one by one.
	var gone_note: String = keep.radio_note() if keep != null else ""
	if goal_line == "" and keep != null and keep.stations() == 0:
		h.message.text = "Radio: static on every station now. You leave it on anyway, low."
		return
	if gone_note != "" and gone_note != "dead" and goal_line == "":
		h.message.text = "Radio: %s You turn the dial past the hiss." % gone_note
		return
	if goal_line != "":
		h.message.text = "Radio: %s Mood +3." % goal_line
	elif radio_ahead < 2 and next_kind == "" and h.day >= 4 and h.day < JUNE_LAST and roll(14):
		# v74: once or twice a run, June passes on a call about a place up
		# the road. It's true: the next stop is that place.
		radio_ahead += 1
		var k: String = ["lake","house","woods","mountains"][h.rng.randi() % 4]
		next_kind = k
		h.message.text = "Radio, June: \"%s\" Mood +3." % JUNE_AHEAD[k]
	elif news_line != "":
		h.message.text = "Radio: \"%s\" Mood +3." % news_line
	elif roll(65) and RADIO_HINTS.has(tonight):
		h.message.text = radio_forecast()
	elif roll(35):
		h.message.text = find_lore("Radio, a voice through the static","voice")
	else:
		h.message.text = "Radio: "+h.pines.broadcast(h.day)+" Mood +3."

# v74: the radio as narrator. While June is on the air she reads the night's
# forecast and she's nearly always right. When she's gone, the emergency loop
# keeps playing a forecast that was recorded weeks ago.
const JUNE_LAST := 25
var radio_ahead := 0
var voices_heard: Array = []
var block_day := -9          # v75: the last road block
var block_poor := false      # v75: the logging track ends somewhere poorer
var went_back_day := -9      # v75: you turned back toward the horde today
var block                    # v75: roadblock.gd
var gale                     # v75: gale.gd, a storm seen coming that cannot be outrun
var quiet                    # v75: quiet.gd, a quiet day or two
var quiet_day := -20
var quiet_count := 0
var quiet_moment := ""
var walker                   # v75: walker.gd, the man walking north
var walker_idx := -1
var walker_step := 0
var walker_day := -10
var walker_kind := false
var walker_named := false
const JUNE_AHEAD := {
	"lake":"Somebody called in from up north. The lake road is clear, they say, and there are boats nobody's using.",
	"house":"A man called from a farm off the highway. He's leaving. He says the cellar's still full, for whoever wants it.",
	"woods":"A logger got through on the CB. The old logging camp up the road is empty. Dry, he says.",
	"mountains":"Someone on the ridge road says the overlook is quiet. You can see anything coming from up there."}

func radio_forecast() -> String:
	var june: bool = h.day < JUNE_LAST
	# v75: a storm on the way is on every station, June's or not.
	var g: String = gale.radio_line() if gale != null else ""
	if g != "": return "Radio, %s: \"%s\" Mood +3." % ["June reading the night's forecast" if june else "the emergency loop",g]
	var key: String = tonight
	if not roll(85 if june else 40):
		var keys: Array = RADIO_HINTS.keys()
		keys.erase(tonight)
		key = keys[h.rng.randi() % keys.size()]
	if june: return "Radio, June reading the night's forecast: \"%s\" Mood +3." % RADIO_HINTS[key]
	return "Radio, the emergency loop, the same flat voice as always: \"%s\" Mood +3." % RADIO_HINTS[key]

func cook_meal() -> void:
	h.clear_choices()
	if meal_day == h.day:
		h.message.text = "You've already cooked today."
		return
	var cost := {"food":1,"water":1}
	if not can_pay(cost) or not gear.can_light():
		h.message.text = "A hot meal needs food, water and a flame."
		if h.detail_mode == "kitchen": h.button("Back [Esc]",h.close_detail,h.choices)
		return
	if not gear.light_fire():
		h.message.text = "The fire steel only throws sparks. Try again."
		if h.detail_mode == "kitchen": h.button("Back [Esc]",h.close_detail,h.choices)
		return
	pay(cost)
	await h.chores.cook(gear.last_fire)
	meal_day = h.day
	change_mood(12)
	h.health = mini(100,h.health+5)
	feed(50)
	hydrate(10)
	var extra := ""
	if not passenger.is_empty():
		trust_change(6)
		extra = " %s eats with you. Trust +6." % passenger.name
		if p_want("hot_meal"): extra += " It was what they wanted."
	h.update_status()
	h.message.text = "The pot simmers and the camper smells of soup. Hunger filled, mood +12, health +5.%s" % extra
	if h.detail_mode == "kitchen": h.button("Back [Esc]",h.close_detail,h.choices)

func stove_menu() -> void:
	h.clear_choices()
	if stove_day == h.day:
		h.message.text = "The little stove ticks as it heats. It will keep the cold out tonight."
	else:
		h.message.text = "A small wood stove." + (" Firewood stacked beside it. It would burn all night." if wood > 0 else (" Only sticks beside it. They won't last the night." if sticks > 0 else " Nothing beside it to burn.")) + ("" if gear.can_light() else " Nothing to light it with.")
	h.button("Light the stove",func(): light_stove(),h.choices).disabled = stove_day == h.day or not gear.can_light() or not kindling()
	# v56: in winter, snow on the stove is water.
	if seasons.winter and seasons.melt_day != h.day and h.owns("Pot"):
		var melt: Button = h.button("Melt snow in the pot",func():
			seasons.melt_day = h.day
			var w := give("water",3)
			h.message.text = "A pot of snow becomes a little water that tastes of smoke. Water +%d." % w
			h.clear_choices()
			if h.detail_mode == "stove": h.button("Back [Esc]",h.close_detail,h.choices),h.choices)
		melt.disabled = not seasons.can_melt()
		melt.tooltip_text = "The stove has to be lit."
	if h.detail_mode == "stove": h.button("Back [Esc]",h.close_detail,h.choices)
	else: h.button("Close",h.clear_choices,h.choices)

func sfx(kind: String, volume := -4.0) -> void:
	if h.sound != null and h.sound.has_method("sfx"): h.sound.sfx(kind,volume)

func kindling() -> bool: return sticks > 0 or wood > 0

func light_stove() -> void:
	if not kindling(): return
	if not gear.light_fire():
		h.clear_choices()
		h.message.text = "The fire steel throws sparks, but the kindling won't catch. Try again."
		h.button("Light the stove",func(): light_stove(),h.choices).disabled = not gear.can_light()
		if h.detail_mode == "stove": h.button("Back [Esc]",h.close_detail,h.choices)
		return
	stove_day = h.day
	# A log can be shaved down when the sticks are gone.
	if sticks > 0: give("sticks",-1)
	else: give("wood",-1)
	if h.chores.on(): await h.chores.light_stove(gear.last_fire,mini(wood,2 if seasons.winter else 1))
	else: sfx("strike")
	var gain := 8
	var wet_note := ""
	if wood > 0:
		var burn := 2 if seasons.winter and wood >= 2 else 1
		var dry := wood - wet_wood
		var wet_burn := maxi(0,burn - dry)
		give("wood",-burn)
		# Dry wood goes first; give() trims wet_wood to what is left.
		wet_wood = clampi(wet_wood - wet_burn,0,wood)
		gain += 4
		stove_wood_day = h.day
		if wet_burn > 0:
			stove_wet_day = h.day
			gain -= 3
			wet_note = " The wet wood hisses and smokes. It won't give much heat."
	change_mood(gain)
	h.set_stove(true)
	h.update_status()
	h.clear_choices()
	h.message.text = "The sticks catch. Orange light flickers across the floor. Mood +%d.%s" % [gain,wet_note]
	if h.detail_mode == "stove": h.button("Back [Esc]",h.close_detail,h.choices)

func pot_menu() -> void:
	h.clear_choices()
	h.message.text = "The pot. A hot meal takes food, water and a flame." + (" Raw meat is cooked here before it's food." if raw_meat > 0 else "")
	h.button("Cook a hot meal",func(): cook_meal(),h.choices).disabled = meal_day == h.day or not can_pay({"food":1,"water":1}) or not gear.can_light()
	var meat: Button = h.button("Cook the raw meat",func(): gear.cook_meat(),h.choices)
	meat.disabled = raw_meat <= 0 or h.water <= 0 or not gear.can_light()
	if h.detail_mode == "kitchen": h.button("Back [Esc]",h.close_detail,h.choices)
	else: h.button("Close",h.clear_choices,h.choices)

# v75: the fever and the ankle, night by night.
func overnight_hurts(lines: Array) -> void:
	# A cold night with no fire can start a fever on its own.
	if fever == 0 and warmth < 15 and roll(25): fever = 2
	if fever > 0:
		var warm: bool = warmth >= 35
		fever = maxi(0,fever - (2 if warm else 1))
		h.health = maxi(1,h.health-5)
		hydration = maxi(0,hydration-10)
		change_mood(-3)
		lines.append("You sweat through the blanket and shake at the same time." if fever > 0 else "The fever broke in the night. You're weak, but it broke.")
		# Someone who cares sits with you.
		if not passenger.is_empty() and not away() and int(passenger.get("trust",0)) >= 40:
			h.health = mini(100,h.health+2)
			lines.append("%s kept a wet cloth on your forehead half the night." % passenger.name)
	if sprain > 0:
		sprain = maxi(0,sprain - (2 if strapped else 1))
		if sprain == 0:
			strapped = false
			lines.append("The ankle holds your weight again.")
		elif not strapped: lines.append("Your ankle is fat and purple. Out there, every step is slow.")

func ankle_mods() -> Array:
	return [[sprain > 0 and not strapped,-15,"your ankle"],[sprain > 0 and strapped,-5,"your strapped ankle"]]

# A bad blow can turn an ankle. Called where a fall or a struggle hurts you.
func maybe_sprain(pct: int) -> bool:
	if sprain > 0 or not roll(pct): return false
	sprain = 4
	strapped = false
	return true

func strap_ankle() -> void:
	if sprain <= 0 or strapped or h.tape <= 0: return
	give("tape",-1)
	strapped = true
	await h.chores.use("Tape",1,true)
	h.update_status()
	h.clear_choices()
	h.message.text = "You wind the tape tight round the ankle and under the heel. It will hold you."
	h.button("Back [Esc]",h.close_detail,h.choices)

# v66 (Agge): each thing has its job. The bottle of medicine is for
# sickness (cramps, fever: weak, hungry, thirsty). Bandages are for wounds.
# A full medkit does both.
func medicine_menu() -> void:
	h.clear_choices()
	h.message.text = "Medicine (%s). For sickness: fever, cramps, a bad stomach." % h.amount_word("Medicine")
	var had_fever: bool = fever > 0
	var fix: Button = h.button("Take the medicine",func():
		give("medicine",-1)
		await h.chores.use("Medicine",1,true)
		sick = 0
		fever = 0
		var doris: bool = has_trait("pharmacist") and not away()
		h.health = mini(100,h.health+(15 if doris else 5))
		h.update_status()
		h.clear_choices()
		h.message.text = ("Bitter. By noon the fever is down and you can think again." if had_fever else "Bitter. An hour later the cramps let go.") if not doris else "%s checks the dose twice and gives you something for the stomach too. By noon you feel human." % passenger.name
		h.button("Back [Esc]",h.close_detail,h.choices),h.choices)
	fix.disabled = medicine <= 0 or (sick <= 0 and fever <= 0)
	h.button("Back [Esc]",h.close_detail,h.choices)

func medkit_menu() -> void:
	h.clear_choices()
	h.message.text = "The medkit (%s). Dressings, pills, a needle. For anything." % h.amount_word("First aid")
	var fix: Button = h.button("Open the medkit",func():
		give("medkit",-1)
		await h.chores.use("First aid",1,true)
		wound = 0
		sick = 0
		fever = 0
		if sprain > 0: strapped = true
		h.health = mini(100,h.health+25)
		h.update_status()
		h.clear_choices()
		h.message.text = "You clean, dress and swallow what you need. You'll mend now."
		h.button("Back [Esc]",h.close_detail,h.choices),h.choices)
	fix.disabled = medkits <= 0 or (wound == 0 and sick == 0 and fever == 0 and (sprain == 0 or strapped) and h.health >= 100)
	h.button("Back [Esc]",h.close_detail,h.choices)

func bandage_heal() -> int:
	if wound > 0 and roll(75): wound = 0
	var heal := 17
	if has_trait("nurse"): heal += 13
	if has_trait("pharmacist"): heal += 8
	return heal

# ---------- Stop search (loot tables) ----------

const SNAP_IDS := ["food","water","bottle","empty_bottle","scrap","batteries","tape","bandages","medicine","medkit","matches","raw_meat","dog_food","blankets","wood","sticks"]

func snapshot() -> Dictionary:
	var snap := {"day":h.day,"health":h.health,"mood":mood,"fuel":jobs.fuel,"passenger":str(passenger.get("name","")),"dog":h.has_dog}
	for id in SNAP_IDS: snap[id] = amount(id)
	var owned := []
	for entry in h.stage.DECOR:
		if gear.has(entry[0]): owned.append(entry[0])
	snap["gear"] = owned
	return snap

func write_diary() -> void:
	if night_event == "" or night_snap.is_empty(): return
	var now := snapshot()
	var page: Dictionary = preload("res://diary.gd").compose(self,night_event,night_choice,night_snap,now)
	# v65: the screen only showed a line; the page has the whole night.
	var extra := []
	if night_choice.has("text"): extra.append(diary_voice(words(str(night_choice.text))))
	extra += night_notes
	var went_bad: bool = int(now.get("health",0)) < int(night_snap.get("health",0)) or not bool(night_choice.get("ok",true))
	if went_bad and not night_missing.is_empty():
		var ml := missing_line()
		if ml != "": extra.append(ml)
	if not extra.is_empty():
		page.text = str(page.text) + "\n\n" + " ".join(extra)
	if not morning_notes.is_empty(): page.text = str(page.text) + "\n\nThis morning: " + " ".join(morning_notes)
	if not lore_notes.is_empty():
		page.text = str(page.text) + "\n\nI keep thinking about it. " + " ".join(lore_notes)
		lore_notes.clear()
	diary.append(page)
	if diary.size() > 60: diary.pop_front()
	diary_unread = true
	night_event = ""
	night_snap = {}

# After waking up: maybe something happens in the camper.
func morning_event() -> void:
	if game_over or h.health <= 0: return
	day_achievements()
	if demo() and h.day > DEMO_DAYS:
		demo_end()
		return
	# v69 (G): music is rare. The first morning, then now and then.
	if h.music != null and (h.day == 2 or roll(10)): h.music.play("dawn")
	result_title = ""
	if wanderer_out: wanderer_out = false
	morning_active = true
	h.event_active = true
	if keep != null and keep.wish_card():
		result_title = card_title.text.capitalize()
		return
	if not ev.morning():
		morning_active = false
		h.event_active = false
		return
	result_title = card_title.text.capitalize()

# While driving to the next stop: sometimes the road has something for you.
func road_event() -> bool:
	# v67 (Agge): a drive is a drive, not a lottery. Now and then the road
	# itself has something on it.
	if game_over or h.health <= 0: return false
	if quiet != null and quiet.today(): return false
	if walker != null:
		walker.choose()
		morning_active = true
		h.event_active = true
		after_card = h.open_stop
		if walker.road():
			result_title = card_title.text
			return true
		morning_active = false
		h.event_active = false
		after_card = Callable()
	if not roll(22): return false
	result_title = ""
	morning_active = true
	h.event_active = true
	after_card = h.open_stop
	ev.road()
	result_title = card_title.text
	return true

var last_ending := ""

# v57: turning points, for the death report and the morning lines.
var night_cond := {}
var turns: Array = []
func note_turn(day: int, text: String) -> void:
	for t in turns:
		if t.text == text and h.day - int(t.day) < 6: return
	turns.append({"day":day,"text":text})
	if turns.size() > 20: turns.pop_front()

# The morning after a bad night: why it went the way it did.
func because_lines(lines: Array) -> void:
	if night_cond.is_empty() or night_snap.is_empty(): return
	var ev_id: String = night_event
	var hostile: bool = ev_id in HOSTILE_EVENTS or (ev_id.begins_with("m_") and ev_id != "m_freeze")
	var lost_hp: int = int(night_snap.get("health",h.health)) - h.health
	var out := []
	if hostile:
		if night_cond.lit: out.append("The lantern burned all night. Light carries.")
		if int(night_cond.stay) >= 2: out.append("You've been parked here too long. They learn where you are.")
		if int(night_cond.noise) >= 2: out.append("Yesterday was loud. Something followed the noise.")
		pass
		if night_cond.braced and lost_hp <= 0: out.append("The braced door held.")
		if night_cond.watch and lost_hp <= 0: out.append("Someone was awake when it mattered.")
	if lost_hp >= 12:
		note_turn(h.day-1,"the night of %s" % str(EVENT_TITLES.get(ev_id,"the dark")).to_lower() + (", with the lantern on" if night_cond.lit else ""))
	out.shuffle()
	if not out.is_empty(): lines.append(out[0])

# v74: "How it ended": the three to five turns that led here, in order.
func timeline() -> Array:
	var near := turns.filter(func(t): return h.day - int(t.day) <= 20)
	if near.size() < 3: near = turns.duplicate()
	return near.slice(maxi(0,near.size()-5))

func death_chain(with_start: bool = true) -> String:
	var parts := []
	# Where it started: the earliest turning point in the last two weeks.
	for t in turns:
		if not with_start: break
		if h.day - int(t.day) <= 14:
			parts.append("It started on day %d: %s." % [int(t.day),t.text])
			break
	if satiety < 25: parts.append("You hadn't eaten properly for days.")
	if hydration < 25: parts.append("You were badly dehydrated.")
	if sick > 0: parts.append("You were sick.")
	if fever > 0: parts.append("You had a fever.")
	if sprain > 0 and not strapped: parts.append("You could hardly walk.")
	if wound > 0: parts.append("A wound never healed.")
	if mood < 20: parts.append("You had stopped hoping.")
	var recent := []
	for i in range(diary.size()-1,maxi(-1,diary.size()-4),-1):
		var page: Dictionary = diary[i]
		var hurt: int = int(page.delta.get("health",0))
		if hurt < 0: recent.append("Day %d, %s (health %d)" % [int(page.get("day",0)),str(page.title).to_lower(),hurt])
	if not recent.is_empty(): parts.append("The last nights: " + "; ".join(recent) + ".")
	return " ".join(parts)

func run_summary() -> String:
	var rode: Array = run_stats.rode
	var who := "Nobody rode with you." if rode.is_empty() else ("Rode with you: %s." % ", ".join(rode))
	return "Strangers at the door: %d.  %s  Bad nights: %d.  Quiet ones: %d." % [int(run_stats.met),who,int(run_stats.bad_nights),int(run_stats.quiet_nights)]

func polaroid(img: Image) -> Control:
	img.convert(Image.FORMAT_RGBA8)
	var aspect := 176.0/160.0
	var w := img.get_width()
	var hh := img.get_height()
	var cw := int(minf(w,hh*aspect))
	var ch := int(cw/aspect)
	img = img.get_region(Rect2i((w-cw)/2,(hh-ch)/2,cw,ch))
	img.resize(176,160,Image.INTERPOLATE_NEAREST)
	for y in img.get_height():
		for x in img.get_width():
			var c := img.get_pixel(x,y)
			var l := c.r*0.3 + c.g*0.55 + c.b*0.15
			img.set_pixel(x,y,Color(l*1.08+0.05,l*0.98+0.04,l*0.82+0.03).lerp(c,0.25))
	var box := Control.new()
	var k := 1.3
	box.custom_minimum_size = Vector2(220,260)*k
	box.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var pic := TextureRect.new()
	pic.texture = ImageTexture.create_from_image(img)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	pic.position = Vector2(22,32)*k
	pic.size = Vector2(176,160)*k
	box.add_child(pic)
	var frame := TextureRect.new()
	frame.texture = load("res://art/death_polaroid_frame.png")
	frame.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	frame.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	frame.size = Vector2(220,260)*k
	box.add_child(frame)
	box.rotation_degrees = -3.0
	box.pivot_offset = box.custom_minimum_size*0.5
	return box

func end_run(reason: String, ending: String = "death", title: String = "") -> void:
	game_over = true
	last_ending = ending
	h.event_active = true
	current_event = ""
	hide_card()
	h.clear_choices()
	h.message.text = ""
	# v41: the run is over, so its save goes; the record stays.
	var sg = preload("res://save_game.gd")
	sg.delete()
	var best_before: int = int(sg.records().best)
	if h.music != null: h.music.play("ending")
	var beat: bool = sg.record_run(h.day,ending)
	# v69: the next run may find this camper in a ditch, with its last page.
	if ending == "death" and not diary.is_empty():
		var last_text: String = str(diary[-1].get("text","")).split("\n")[0]
		if last_text.length() > 180: last_text = last_text.substr(0,177) + "..."
		preload("res://keepsakes.gd").save_last_run(h.day,reason,last_text)
	if mode == "daily": RUNS.record_daily(h.day)
	if mode == "weekly": RUNS.record_weekly(h.day)
	if ending != "death":
		ach("away")
		if hard(): ach("long_dark")
	var record := "A new record." if beat and best_before > 0 else ("Longest run: %d days." % maxi(best_before,h.day))
	var found: int = (sg.records().endings as Array).size()
	# v66: the last thing you saw, as a faded polaroid (Codex' frame).
	var photo: Image = null
	if DisplayServer.get_name() != "headless" and h.get_viewport() != null and ResourceLoader.exists("res://art/death_polaroid_frame.png"):
		var vt: ViewportTexture = h.get_viewport().get_texture()
		if vt != null: photo = vt.get_image()
	# v42: a full-screen ending, faded in over the last view.
	var layer := CanvasLayer.new()
	layer.layer = 45
	h.add_child(layer)
	var dark := ColorRect.new()
	dark.color = Color(0.01,0.008,0.012,0.0)
	dark.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dark.theme = h.ui.base_theme
	layer.add_child(dark)
	var col := VBoxContainer.new()
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation",14)
	col.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	col.modulate.a = 0.0
	dark.add_child(col)
	var mk := func(text_value: String, size: int, color: Color) -> Label:
		var l := Label.new()
		l.text = text_value
		l.add_theme_font_override("font",h.ui.font)
		l.add_theme_font_size_override("font_size",size)
		l.add_theme_color_override("font_color",color)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size = Vector2(860,0)
		l.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		col.add_child(l)
		return l
	var dead := ending == "death"
	if photo != null and not photo.is_empty():
		var memory := polaroid(photo)
		col.add_child(memory)
		if dead:
			var words := "Somewhere on 71"
			if h.has_dog and dog_with=="": words = "The dog was with me"
			elif not passenger.is_empty() and not away(): words = "With "+str(passenger.name)
			elif h.has_cat: words = "The cat stayed close"
			var pen := Label.new()
			pen.text = words
			pen.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			pen.position = Vector2(8,273)
			pen.size = Vector2(270,32)
			pen.add_theme_font_override("font",h.ui.font)
			pen.add_theme_font_size_override("font_size",19)
			pen.add_theme_color_override("font_color",Color("3c3028"))
			memory.add_child(pen)
	mk.call("THE JOURNEY IS OVER" if dead else "ENDING",18,Color("9b8b70"))
	mk.call(("Day %d" % h.day) if dead else title.to_upper(),56,Color("c9563f") if dead else Color("e6d6aa"))
	mk.call(reason,22,Color("e8dcc0"))
	# v51: the death report: how it came to this, so the next run can learn.
	if dead:
		var line_up := timeline()
		if line_up.size() >= 2: col.add_child(timeline_row(line_up))
		var chain := death_chain(line_up.size() < 2)
		if chain != "": mk.call(chain,17,Color("b8a888"))
	mk.call(run_summary(),17,Color("b8a888"))
	mk.call("You lasted %d days. %s Endings found: %d of %d." % [h.day,record,found,goals.ENDINGS.size()],18,Color("a89878"))
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation",16)
	col.add_child(row)
	var again := Button.new()
	again.text = "Try again"
	again.custom_minimum_size = Vector2(220,46)
	again.pressed.connect(func():
		preload("res://title_screen.gd").skip_once = true
		h.get_tree().reload_current_scene())
	row.add_child(again)
	var to_title := Button.new()
	to_title.text = "Title screen"
	to_title.custom_minimum_size = Vector2(220,46)
	to_title.pressed.connect(func(): h.get_tree().reload_current_scene())
	row.add_child(to_title)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var t: Tween = h.create_tween()
	t.tween_property(dark,"color:a",0.94,1.6)
	t.tween_property(col,"modulate:a",1.0,1.0)

# RefCounted cannot collect cycles between the run and its event handlers.
# Release the owning links once the host leaves the scene tree.
func release_run() -> void:
	# Active choices can close over Story, including both voicemail buttons.
	live_choices.clear()
	night_hidden.clear()
	prepared.clear()
	night_choice = {}
	after_card = Callable()
	if ev != null:
		ev.days = null
		ev.rare = null
		ev.side = null
	ev = null
	monsters = null
	gear = null
	goals = null
	horde = null
	up = null
	jobs = null
	fortune = null
	seasons = null
	evening = null
	place = null
	story = null
	scars = null
	rival = null
	people = null
	late = null
	keep = null
	outing = null

func timeline_row(line_up: Array) -> Control:
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_theme_constant_override("separation",6)
	var head := Label.new()
	head.text = "HOW IT ENDED"
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	head.add_theme_font_override("font",h.ui.font)
	head.add_theme_font_size_override("font_size",15)
	head.add_theme_color_override("font_color",Color("9b8b70"))
	box.add_child(head)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation",8)
	box.add_child(row)
	var steps := line_up.duplicate()
	steps.append({"day":h.day,"text":"the end of the road","last":true})
	for i in steps.size():
		var st: Dictionary = steps[i]
		if i > 0:
			var arrow := Label.new()
			arrow.text = ">"
			arrow.add_theme_font_override("font",h.ui.font)
			arrow.add_theme_font_size_override("font_size",18)
			arrow.add_theme_color_override("font_color",Color("6e604c"))
			arrow.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			row.add_child(arrow)
		var cell := VBoxContainer.new()
		cell.custom_minimum_size = Vector2(150,0)
		cell.add_theme_constant_override("separation",2)
		var d := Label.new()
		d.text = "DAY %d" % int(st.day)
		d.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		d.add_theme_font_override("font",h.ui.font)
		d.add_theme_font_size_override("font_size",16)
		d.add_theme_color_override("font_color",Color("c9563f") if st.get("last",false) else Color("e6d6aa"))
		cell.add_child(d)
		var tx := Label.new()
		var words := str(st.text)
		tx.text = words.substr(0,1).to_upper() + words.substr(1)
		tx.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		tx.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		tx.custom_minimum_size = Vector2(150,0)
		tx.add_theme_font_override("font",h.ui.font)
		tx.add_theme_font_size_override("font_size",14)
		tx.add_theme_color_override("font_color",Color("b8a888"))
		cell.add_child(tx)
		row.add_child(cell)
	return box
