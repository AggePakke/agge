extends RefCounted
# Still Here v69 (E): why you play again.
# - Three roads: a new road (normal), today's road (the same world for
#   everyone on the same date), the long dark (harder; opens once you have
#   lasted a while).
# - Each run starts a little differently (frost early, a cut arm, a low tank).
# - Achievements, kept in records.cfg [ach]. Steam can mirror them later
#   (the ids are stable).
# None of this tells the player what is best; it only changes the road.

const RECORDS := "user://records.cfg"

static var pending_mode := "normal"

const MODES := {
	"normal":"A new road",
	"daily":"Today's road",
	"weekly":"This week's road",
	"hard":"The long dark",
	"story":"The easy road",
}

# [id, title, description]
const ACH := [
	["first_night","The first night","Live through the first night."],
	["week","A week on the road","Wake up on the seventh day."],
	["month","Thirty mornings","Wake up on the thirtieth day."],
	["sixty","Still here","Wake up on the sixtieth day."],
	["winter","Through the snow","See the winter out to its tenth night."],
	["full_hands","Full hands","Leave a house with your bag full."],
	["put_down","Not today","Put one of them down inside a house."],
	["fish_camp","The fish camp","Find where Cal waited."],
	["whole_story","What you know","Find every piece of what happened."],
	["away","Across","Reach any way out."],
	["long_dark","The long dark","Reach a way out on the long dark."],
	["today","Today's road","Last ten days on today's road."],
	["good_dog","Good dog","Wake up on the twentieth day with the dog still with you."],
	["cat_person","The cat stayed","Wake up on the twentieth day with the cat still with you."],
	["company","Company","Keep one passenger aboard for two weeks."],
	["alone","On your own","Wake up on the twentieth day without ever taking anyone in."],
	["clean_hands","Clean hands","Wake up on the twentieth day without going into a single house."],
	["this_week","This week's road","Last ten days on this week's road."],
	["faces","Faces on the door","Five photos taped to the inside of the door."],
	["untouched","Nobody touched it","Find a room nobody got to first."],
	["warm_ashes","Warm ashes","Find a fire Cal left that morning."],
	["three_legs","Three legs","Stay friends with a fox."],
	["one_light","One light on 71","Be honest with the man who counts."],
	["kept_dry","Not yours","Hand something back the way you got it."],
	["cut_out","Scissors","Ask who was cut out of the photographs."],
	["full_house","Full house","A dog, a cat and a passenger, all at once."],
	["bare_shelves","Nothing in the fridge","Wake up with no food and no water, and go on."],
	["not_my_name","That isn't my name","Stay inside when something in the woods knows what you're called."],
	["raccoon","It was a raccoon","Smoke something small off your own roof."],
	["last_match","The last match","Light a fire with the only one you have."],
	["idle_day","A day off","End a day without having done a single thing."],
	["third_cup","Third cup","Sit still for three quiet moments in one run."],
	["small_hand","Small change","Put a tin in a small hand."],
	["bad_company","Bad company","Let somebody in who you knew was lying."],
	["ten_ends","Ten roads","Drive ten roads to their end."],
]

static func today() -> String:
	var d := Time.get_date_dict_from_system()
	return "%04d-%02d-%02d" % [d.year,d.month,d.day]

static func week() -> int:
	return int(Time.get_unix_time_from_system() / (7.0*86400.0))

static func seed_for(mode: String) -> int:
	if mode == "daily": return absi(hash("still-here-" + today()))
	if mode == "weekly": return absi(hash("still-here-week-" + str(week())))
	return absi(hash(str(Time.get_ticks_usec()) + str(Time.get_unix_time_from_system()) + str(randi())))

static func cfg() -> ConfigFile:
	var c := ConfigFile.new()
	preload("res://save_game.gd").safe_load(c,RECORDS)
	return c

# The long dark opens when you have lasted fifteen days or found a way out.
static func hard_open() -> bool:
	var c := cfg()
	return int(c.get_value("runs","best",0)) >= 15 or not (c.get_value("runs","endings",[]) as Array).filter(func(e): return e != "death").is_empty()

static func weekly_best() -> int:
	return int(cfg().get_value("weekly",str(week()),0))

static func record_weekly(days: int) -> void:
	var c := cfg()
	if days > int(c.get_value("weekly",str(week()),0)):
		c.set_value("weekly",str(week()),days)
		preload("res://save_game.gd").safe_save(c,RECORDS)

# v69 (Agge's idea 35): this week's rule. One rule per week, the same for everyone.
const WEEK_RULES := [
	["alone","Nobody rides with you."],
	["dry","The jug starts nearly empty."],
	["thin","The fridge starts empty."],
]
static func week_rule() -> Array:
	return WEEK_RULES[week() % WEEK_RULES.size()]

# v69 (Agge's idea 34): now and then the whole road is different.
# [id, the line on the title / first page]
const MUTATIONS := [
	["early_snow","The first snow comes early this year."],
	["no_radio","Every station is static."],
	["many","There are more of them on this road."],
	["full_tank","Someone filled the tank before you got there."],
]
static func mutation_for(seed_value: int) -> Array:
	var r := RandomNumberGenerator.new()
	r.seed = seed_value + 13
	if r.randf() >= 0.1: return []
	return MUTATIONS[r.randi() % MUTATIONS.size()]

# v69 (Agge's idea 33): who you were before. One thing you're good at, one you aren't.
const PASTS := [
	["nurse","I was a nurse, before. I know what to do with a wound. I never learned the woods."],
	["hunter","Dad taught me to hunt. The woods make sense to me. I left the house with almost no food."],
	["mechanic","I fixed engines for a living. This one will last. My knee won't."],
]
static func past_for(seed_value: int) -> Array:
	var r := RandomNumberGenerator.new()
	r.seed = seed_value + 29
	return PASTS[r.randi() % PASTS.size()]

static func daily_best() -> int:
	return int(cfg().get_value("daily",today(),0))

static func record_daily(days: int) -> void:
	var c := cfg()
	if days > int(c.get_value("daily",today(),0)):
		c.set_value("daily",today(),days)
		preload("res://save_game.gd").safe_save(c,RECORDS)

static func unlocked() -> Array:
	return cfg().get_value("ach","got",[])

# True the first time. The caller shows a quiet line.
static func unlock(id: String) -> bool:
	var c := cfg()
	var got: Array = c.get_value("ach","got",[])
	if id in got: return false
	got.append(id)
	c.set_value("ach","got",got)
	preload("res://save_game.gd").safe_save(c,RECORDS)
	return true

static func title_of(id: String) -> String:
	for a in ACH:
		if a[0] == id: return a[1]
	return id

# The start comes from its own little roll, so the title can tell today's
# road before it's driven.
static func start_for(seed_value: int) -> String:
	var r := RandomNumberGenerator.new()
	r.seed = seed_value + 7
	return str(STARTS[r.randi() % STARTS.size()][0])

const START_MOOD := {"plain":"A gray morning.","frost":"Frost this morning.","cut":"Broken glass on the floor.","low":"The needle near empty.","dry":"A dry morning."}

# Ways each run begins. [id, first line for the diary]
const STARTS := [
	["plain",""],
	["plain",""],
	["frost","Frost on the windshield when I got in. It's early for that. Winter isn't going to wait this year."],
	["cut","I cut my arm on the window getting out of the house. It needs looking after."],
	["low","The tank is lower than I thought. Dad's camper always drank gas."],
	["dry","I forgot to fill the jug before everything went wrong. There's not much in it."],
]
