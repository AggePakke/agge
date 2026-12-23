extends RefCounted
# Still Here v67 (Agge): driving doesn't hand you anything. It takes you to a
# new PLACE. Each place has what it has: fish in the lake, dead wood, a
# farmhouse with a few rooms, a game trail, maybe a wreck with fuel in it.
# Every job you do there takes a little of it, and it doesn't come back. You
# stay until the place is used up or the horde is too close, then you drive.
# Early places are rich; later ones have been picked over, and winter thins
# everything out. Nothing about it is a number on the screen.

var s
var h
var stop := -999
var kind := "lake"
var stock := {}
var arrived_day := 0
var boost := 0.0

const KIND_NAMES := {"lake":"a lake","mountains":"a creek under the mountains","house":"an empty farm","woods":"a logging road in the woods","roadside":"a pull-off on the old highway","campground":"an old campground"}
# What you see from the driver's seat when you pull in.
const PLATES := ["woods","lake","mountains","house","roadside","campground"]

func setup(survival) -> void:
	s = survival
	h = survival.h

# How much a place still has to give: falls with the days, and with winter.
func richness() -> float:
	var r := 1.15 - 0.016*float(h.day - 1)
	if s.seasons != null and s.seasons.winter: r -= 0.2
	if s.gentle(): r += 0.12
	if s.hard(): r -= 0.2   # v69: the long dark has less to find
	return clampf(r + boost,0.3,1.5)

func n(lo: int, hi: int) -> int:
	return maxi(0,int(round(h.rng.randi_range(lo,hi)*richness())))

func ensure() -> void:
	if stop != h.stop_number: arrive()

# Same roll as outdoor_stop.roll_kind(), for runs without the outdoor scene
# (the balance simulator), so it doesn't play every stop at a lake.
func roll_kind(ahead:=0) -> String:
	# v68: a seeded generator, not hash() of a short string: that hash
	# counts up by one per stop, which gave long runs of the same place kind.
	var gen := RandomNumberGenerator.new()
	gen.seed = int(s.run_salt) * 7919 + (h.stop_number+ahead) * 104729 + 17
	var r: int = gen.randi_range(0,99)
	if r < 23: return "lake"
	if r < 42: return "mountains"
	if r < 62: return "house"
	if r < 80: return "woods"
	if r < 90: return "campground"
	return "roadside"

# v69 (C, Agge 14:32): sometimes the road splits. You never know what's at
# the end of either road; you get a sign, a few roofs, birds, and guess.
# Clues are right more often than not, never always.
var forks_enabled := true
const FORK_CHANCE := 45
const CLUES := {
	"lake":["a faded sign with a fish on it","gulls circling low over the trees","a boat trailer abandoned on the shoulder"],
	"mountains":["a sign for a scenic overlook","the road starting to climb","rocks fallen on the shoulder"],
	"house":["power lines running along it","a mailbox, the name half gone","fences, and a gate left open"],
	"woods":["a logging company sign","sawdust on the asphalt","the trees growing close and dark"],
	"roadside":["old asphalt, cracked and pale","a guardrail with a hole in it","a rest area sign with a board over it"],
	"campground":["a sign with a tent on it","numbered posts between the trees","a folding chair on its side by the road"],
}
const TRUE_CLUE := 65

func fork_gen(extra: int) -> RandomNumberGenerator:
	var gen := RandomNumberGenerator.new()
	gen.seed = int(s.run_salt) * 31 + h.stop_number * 977 + extra
	return gen

func fork_here() -> bool:
	return fork_gen(1).randi_range(0,99) < FORK_CHANCE

func fork_kinds() -> Array:
	var gen := fork_gen(5)
	var kinds := ["lake","mountains","house","woods","roadside","campground"]
	var a: String = roll_kind()
	var rest := kinds.filter(func(k): return k != a)
	var b: String = rest[gen.randi_range(0,rest.size()-1)]
	if gen.randf() < 0.5: return [b,a]
	return [a,b]

func clue_for(kind_value: String, gen: RandomNumberGenerator) -> String:
	var k := kind_value
	if gen.randi_range(0,99) >= TRUE_CLUE + (20 if s.has_trait("scholar") and not s.away() else 0):
		var others := CLUES.keys().filter(func(x): return x != kind_value)
		k = others[gen.randi_range(0,others.size()-1)]
	var list: Array = CLUES[k]
	return list[gen.randi_range(0,list.size()-1)]

func fork_card(go: Callable) -> void:
	var told: String = s.next_kind
	var mapped: bool = s.ev.side.map_lead
	if not fork_here() and told == "" and not mapped:
		go.call()
		return
	var pair := fork_kinds()
	if told != "" and not told in pair: pair[0] = told
	var gen := fork_gen(9)
	var left_seen := clue_for(pair[0],gen)
	var right_seen := clue_for(pair[1],gen)
	if left_seen == right_seen: right_seen = "nothing much at all"
	if told != "":
		if pair[0] == told: left_seen += ", the way the note said"
		else: right_seen += ", the way the note said"
	# v69 (Agge's idea 32): the dead man's circle. It says where, not what.
	var map_side := -1
	if mapped:
		s.ev.side.map_lead = false
		map_side = gen.randi_range(0,1)
		if map_side == 0: left_seen += ", the road circled on the map"
		else: right_seen += ", the road circled on the map"
	s.jobs.open_card("The road splits","To the left, %s. To the right, %s." % [left_seen,right_seen]+s.talents.fork(pair),func(): pass)
	for i in 2:
		var k: String = pair[i]
		s.add_choice({"label":"Take the left road" if i == 0 else "Take the right road","no_home":true,"win":func():
			s.next_kind = k
			s.ev.side.map_road = (i == map_side)
			s.hide_card()
			s.morning_active = false
			h.event_active = false
			s.after_card = Callable()
			go.call()
			return null})
	s.jobs.back_choice("Not yet")

func arrive() -> void:
	stop = h.stop_number
	arrived_day = h.day
	# v68: whoever stood at the last place's door stays there.
	s.visitor = {}
	kind = h.outdoor.roll_kind() if h.outdoor != null else roll_kind()
	# v68 (continuity): what you learned on the road is true. A tip about a
	# better place (smoke on the horizon, a map route, pharmacy keys, a note
	# about a farm) makes the next place richer, or a certain kind of place.
	boost = 0.25*float(s.stop_bonus)
	s.stop_bonus = 0
	var told: String = s.next_kind
	if told != "":
		kind = told
		s.next_kind = ""
	if s.ev != null and s.ev.side != null: s.ev.side.arrive_mapped()
	var winter: bool = s.seasons != null and s.seasons.winter
	stock = {"wood":n(3,6),"sticks":n(2,3),"fish":0,"game":0,"forage":0,"rooms":[],"barrel":0,"wreck":0,"tents":0}
	match kind:
		"lake":
			stock.fish = n(3,6)
			stock.forage = 0 if winter else n(0,2)
		"mountains":
			stock.fish = n(1,3)
			stock.game = n(1,2)
		"house":
			var rooms := ["kitchen","cellar","barn"]
			rooms.shuffle()
			stock.rooms = rooms.slice(0,2 if richness() < 0.7 else 3)
			stock.barrel = 0 if winter else 2
			stock.wood = n(2,4)
		"woods":
			stock.wood = n(5,8)
			stock.game = n(2,4)
			stock.forage = 0 if winter else n(1,3)
		"roadside":
			# Little of anything, but there is always a car.
			stock.wood = n(2,3)
			stock.wreck = n(20,36)
		"campground":
			stock.wood = n(3,5)
			stock.tents = 2
			stock.barrel = 0 if winter else 2
			stock.forage = 0
	if told == "house":
		# The tip was right: the barrel is there, and the cellar is too.
		stock.barrel = 2
		if not "cellar" in stock.rooms: stock.rooms.append("cellar")
	if h.rng.randf() < 0.42 and kind != "roadside": stock.wreck = n(14,30)
	stock.car = int(stock.wreck) > 0
	set_windshield()

# v68: the rival got here first. Half of everything is gone.
func plunder() -> void:
	for k in ["wood","sticks","fish","game","forage","barrel","wreck","tents"]:
		stock[k] = int(stock.get(k,0))/2
	var rooms: Array = stock.get("rooms",[])
	if rooms.size() > 1: rooms.resize(1)

func left(key: String) -> int:
	if key == "rooms": return (stock.get("rooms",[]) as Array).size()
	# v0.99: the frost takes what is still on the bushes, also where you already stand.
	if key == "forage" and s.seasons != null and s.seasons.winter: return 0
	return int(stock.get(key,0))

func take(key: String, amount: int = 1) -> int:
	var have := left(key)
	var got := mini(have,amount)
	if key != "rooms": stock[key] = have - got
	return got

func has_water() -> bool:
	return kind in ["lake","mountains"] or left("barrel") > 0

# One line for what you see when you look out. Words, not numbers.
func describe() -> String:
	var bits := []
	match kind:
		"lake":
			bits.append("You have stopped by a lake." if left("fish") > 0 else "You have stopped by a lake. There are no more fish in it.")
		"mountains":
			bits.append("You have stopped by a creek below the mountains.")
		"house":
			if left("rooms") > 0: bits.append("You have stopped at a farm. The door is open, but nobody comes out.")
			else: bits.append("You have stopped at a farm. You have already searched it.")
		"woods":
			bits.append("You have stopped on a forest road. There is a lot of dry wood here." if left("wood") > 2 else "You have stopped on a forest road.")
		"roadside":
			bits.append("You have stopped at a rest area by the old highway.")
		"campground":
			bits.append("You have stopped at a closed campground. Two tents are still standing." if left("tents") > 0 else "You have stopped at a closed campground.")
	if kind != "woods" and left("wood") <= 0: bits.append("There is no more dry wood here.")
	if left("wreck") > 0: bits.append("There is an abandoned car in the ditch." if kind == "roadside" else "Somebody has left a car here.")
	return " ".join(bits)

# How picked-over it feels, for the morning: tells you when to move on.
func worn_line() -> String:
	var total := left("wood") + left("fish") + left("game") + left("forage") + left("rooms")*2 + left("barrel") + left("tents")
	# You can't have worn out a place you've only just reached.
	if s.stay_nights == 0:
		if total <= 1: return "Somebody has already taken everything useful here."
		return "Somebody has searched this place before you." if total <= 4 else ""
	if total <= 1: return "There is nothing more to find here. It is time to drive on."
	if total <= 4: return "There isn't much left to find here."
	return ""

# ---------------------------------------------------------------- windshield

func set_windshield(driving: bool = false) -> void:
	if h.stage==null: return
	var panel: MeshInstance3D = h.stage.windshield_landscape
	if panel==null: return
	if driving: return
	var road: String = kind if kind in PLATES else "woods"
	h.v4.highway.park(h,road)
	panel.set_meta("route","north_%s_%d" % [road,int(s.seasons.winter)])
