extends RefCounted
# Still Here v69 (D): what happened to the world, in pieces. One run never
# tells it all. Notes on kitchen tables in houses you raid, a page in a shed,
# a voice on the radio: each is a fragment you haven't seen before, if there
# is one left. They are remembered across runs (records.cfg [lore]) and kept
# in the journal. They never make a run easier; they only tell.

const RECORDS := "user://records.cfg"

const FRAGMENTS := [
	["The first week","Fever and then sleep, the nurses said. Nobody woke up from the sleep the way they went into it."],
	["Grand Forks","They closed the bridge at Grand Forks on a Tuesday. By Thursday the water was the only border left."],
	["Bemidji","Bemidji went quiet in one night. The radio towers kept playing the same ad until the power went."],
	["The dogs","The dogs knew first. Ours wouldn't go near my father for two days before he got sick."],
	["Noise","They follow noise more than light. A generator brought a hundred of them to the school in an afternoon."],
	["Cold","Winter won't save us. They keep walking in the snow, slower than we do, but they keep walking."],
	["The trucks","The army trucks went north, never south. Whatever they were taking people to, it's up there."],
	["Lake of the Woods","Islands. That's the plan everyone whispers. They can't swim, and boats don't run on fear."],
	["The fire tower","There's a ranger on Whitefish who still lights the stove every night so the smoke shows from the shore."],
	["Bites","A scratch is a scratch. A bite is the end. I have never seen anyone come back from one."],
	["The marina","Nestor Falls marina: every boat gone by the second week. People swam for the last one."],
	["Church","Pastor said to stay together in the church and pray. I hear the bell some nights. I don't go."],
	["Gas","Siphon early. By the time you need it, every tank on the road has been opened."],
	["The herd","They walk in herds now, along the highways. The highway is a river and we're the fish."],
	["Lily","If you find this, my name is Lily, I'm nine, and my mom is coming back.","note"],
	["Ferry","The Sioux Narrows ferry runs when it runs. Bring food. They don't take money any more."],
	["Quiet","Three nights of nothing. That's when you get careless. That's when they come."],
	["The last broadcast","This is the emergency broadcast system. Stay indoors. Do not travel. This message will repeat.","voice"],
]

static func seen() -> Array:
	var cfg := ConfigFile.new()
	cfg.load(RECORDS)
	return cfg.get_value("lore","seen",[])

static func mark(i: int) -> void:
	var cfg := ConfigFile.new()
	cfg.load(RECORDS)
	var list: Array = cfg.get_value("lore","seen",[])
	if not i in list: list.append(i)
	cfg.set_value("lore","seen",list)
	cfg.save(RECORDS)

# The next piece: one you haven't read, if any is left. Returns [title, text].
# kind "note" or "voice": a fragment tagged for the other one is skipped.
static func next_fragment(rng: RandomNumberGenerator, kind: String = "note") -> Array:
	var have := seen()
	var fresh := []
	var fits := []
	for i in FRAGMENTS.size():
		var tag: String = FRAGMENTS[i][2] if FRAGMENTS[i].size() > 2 else ""
		if tag != "" and tag != kind: continue
		fits.append(i)
		if not i in have: fresh.append(i)
	var pool: Array = fresh if not fresh.is_empty() else fits
	var i: int = pool[rng.randi_range(0,pool.size()-1)]
	mark(i)
	return FRAGMENTS[i]
