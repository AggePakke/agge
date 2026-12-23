extends RefCounted
# Still Here v41: one save per run, written every morning once the day has
# settled (like DSWTF). Death ends the run and deletes it. Records (longest
# run, runs played) are kept apart and survive.
#
# Only plain values are stored (numbers, text, lists, tables). Each object
# lists exactly which of its variables belong to the run, so screen state
# (open views, cards, cameras) never comes back half-restored.

const PATH := "user://run.save"
const RECORDS := "user://records.cfg"
const VERSION := 1

const MAIN_KEYS := ["water","food","energy","health","tape","bandages","batteries","dog_food","blankets",
	"dog_search_bonus","tool_charges","tools_packed","flashlight_uses","lantern_charge_day",
	"has_dog","has_cat","has_flashlight","stop_number","searched_stop","night_resolved","day"]
# Everything plain in these, apart from the listed screen state.
const SKIP := {
	"survival":["current_event","game_over","live_choices","result_title","morning_active","log_lines","past_counts","mood_rx","mood_rx2","night_hidden","night_phase","night_body","prepared","toasts"],
	"jobs":["pending_note"],
	"monsters":[],
	"gear":["pending_item","missing"],
	"goals":["shelf"],
	"horde":["figures","seen_today"],
	"fortune":[],
	"seasons":["snow"],
	"story":[],
	"talents":[],
	"scars":["nodes"],
	"rival":[],
	"people":["cache"],
	"place":["_lake","road_texture"],
}
const OUTDOOR_KEYS := ["camp_day","camp_stop","closed_day","fire_lit","fire_day","sat_day","searched_house","snare_set_day"]

var h

func _init(host) -> void:
	h = host

static func exists() -> bool:
	return not read_file().is_empty()

static func delete() -> void:
	for p in [PATH,PATH+".bak",PATH+".tmp"]:
		if FileAccess.file_exists(p): DirAccess.remove_absolute(ProjectSettings.globalize_path(p))

# Day and a few words for the title screen, without loading the run.
static func peek() -> Dictionary:
	var data := read_file()
	if data.is_empty(): return {}
	return {"day":data.get("main",{}).get("day",1),"saved":data.get("saved","")}

static func read_file() -> Dictionary:
	var v := read_one(PATH)
	if v.is_empty(): v = read_one(PATH+".bak")
	return v

static func read_one(path: String) -> Dictionary:
	if not FileAccess.file_exists(path): return {}
	var f := FileAccess.open(path,FileAccess.READ)
	if f == null: return {}
	var v = str_to_var(f.get_as_text())
	if typeof(v) != TYPE_DICTIONARY or v.get("version",0) != VERSION: return {}
	return v

static func plain(v) -> bool:
	match typeof(v):
		TYPE_NIL, TYPE_BOOL, TYPE_INT, TYPE_FLOAT, TYPE_STRING, TYPE_STRING_NAME: return true
		TYPE_ARRAY:
			for x in v:
				if not plain(x): return false
			return true
		TYPE_DICTIONARY:
			for k in v:
				if not plain(k) or not plain(v[k]): return false
			return true
	return false

func grab(obj: Object, skip: Array) -> Dictionary:
	var out := {}
	for p in obj.get_property_list():
		if not (p.usage & PROPERTY_USAGE_SCRIPT_VARIABLE): continue
		var key: String = p.name
		if key in skip: continue
		var v = obj.get(key)
		if plain(v): out[key] = v.duplicate(true) if v is Array or v is Dictionary else v
	return out

func pick(obj: Object, keys: Array) -> Dictionary:
	var out := {}
	for key in keys: out[key] = obj.get(key)
	return out

func put(obj: Object, values: Dictionary) -> void:
	var have := {}
	for p in obj.get_property_list(): have[p.name] = true
	for key in values:
		if not have.has(key): continue
		var cur = obj.get(key)
		var v = values[key]
		# Typed arrays need assign() rather than a plain set.
		if cur is Array and v is Array: (cur as Array).assign(v)
		elif cur is Dictionary and v is Dictionary:
			(cur as Dictionary).clear()
			(cur as Dictionary).merge(v)
		else: obj.set(key,v)

func save() -> void:
	var s = h.survival
	var shown := []
	for a in h.interactables:
		shown.append([a.get_meta("label",""),is_instance_valid(a) and a.visible])
	var data := {
		"version":VERSION,
		"saved":Time.get_datetime_string_from_system(false,true),
		"main":pick(h,MAIN_KEYS),
		"hollow":h.hollow.history.duplicate(true),
		"last_scare":h.sound.last_scare_day,
		"director":h.director.save_data() if h.get("director") != null else {},
		"haunt":h.haunt.save_data() if h.get("haunt") != null else {},
		"tales":h.tales.save_data() if h.get("tales") != null else {},
		"nights":s.nights.save_data() if s.get("nights") != null else {},
		"strands":s.strands.save_data() if s.get("strands") != null else {},
		"calm":h.calm.save_data() if h.get("calm") != null else {},
		"survival":grab(s,SKIP.survival),
		"jobs":grab(s.jobs,SKIP.jobs),
		"monsters":grab(s.monsters,SKIP.monsters),
		"gear":grab(s.gear,SKIP.gear),
		"goals":grab(s.goals,SKIP.goals),
		"horde":grab(s.horde,SKIP.horde),
		"gale":s.gale.save_data() if s.get("gale") != null else {},
		"fortune":grab(s.fortune,SKIP.fortune),
		"seasons":grab(s.seasons,SKIP.seasons),
		"story":grab(s.story,SKIP.story),
		"scars":grab(s.scars,SKIP.scars),
		"rival":grab(s.rival,SKIP.rival),
		"talents":grab(s.talents,SKIP.talents),
		"people":grab(s.people,SKIP.people),
		"place":grab(s.place,SKIP.place),
		"keep":s.keep.to_save() if s.keep != null else {},
		"side":s.ev.side.to_save() if s.ev != null and s.ev.side != null else {},
		"outdoor":pick(h.outdoor,OUTDOOR_KEYS),
		"shown":shown,
		"rng":h.rng.state,
	}
	# v71: written to a side file first and then swapped in, with the last good
	# save kept as .bak, so a crash or power cut mid-write can't eat the run.
	var f := FileAccess.open(PATH+".tmp",FileAccess.WRITE)
	if f == null:
		push_warning("Could not save the run")
		return
	f.store_string(var_to_str(data))
	f.close()
	var real := ProjectSettings.globalize_path(PATH)
	if FileAccess.file_exists(PATH):
		DirAccess.remove_absolute(real+".bak")
		DirAccess.rename_absolute(real,real+".bak")
	DirAccess.rename_absolute(real+".tmp",real)

# Puts the saved run into a freshly started camper (the house is skipped).
func load_run() -> bool:
	var data := read_file()
	if data.is_empty(): return false
	var s = h.survival
	put(h,data.main)
	h.hollow.history.merge(data.get("hollow",{}),true)
	h.sound.last_scare_day = int(data.get("last_scare",-10))
	if h.get("director") != null: h.director.load_data(data.get("director",{}))
	if h.get("haunt") != null: h.haunt.load_data(data.get("haunt",{}))
	if h.get("tales") != null: h.tales.load_data(data.get("tales",{}))
	if h.survival.get("nights") != null: h.survival.nights.load_data(data.get("nights",{}))
	if h.survival.get("strands") != null: h.survival.strands.load_data(data.get("strands",{}))
	if h.get("calm") != null: h.calm.load_data(data.get("calm",{}))
	put(s,data.survival)
	put(s.jobs,data.jobs)
	if s.get("gale") != null: s.gale.load_data(data.get("gale",{}))
	put(s.monsters,data.monsters)
	put(s.gear,data.gear)
	put(s.goals,data.get("goals",{}))
	put(s.horde,data.get("horde",{}))
	put(s.fortune,data.get("fortune",{}))
	put(s.seasons,data.get("seasons",{}))
	put(s.story,data.get("story",{}))
	put(s.scars,data.get("scars",{}))
	put(s.rival,data.get("rival",{}))
	put(s.talents,data.get("talents",{}))
	put(s.people,data.get("people",{}))
	s.replace_removed_people()
	put(s.place,data.get("place",{}))
	if s.keep != null: s.keep.from_save(data.get("keep",{}))
	if s.ev != null and s.ev.side != null: s.ev.side.from_save(data.get("side",{}))
	if s.rival.signed and s.rival.active(): s.rival.show_note()
	s.place.set_windshield()
	s.scars.sync()
	put(h.outdoor,data.outdoor)
	h.rng.state = data.get("rng",h.rng.state)
	var shown: Array = data.get("shown",[])
	for i in mini(shown.size(),h.interactables.size()):
		var a = h.interactables[i]
		if not is_instance_valid(a) or a.get_meta("label","") != shown[i][0]: continue
		a.visible = shown[i][1]
		if not a.visible: a.set_meta("intro_hidden",true)
	if h.v4.dog != null: h.v4.dog.visible = h.has_dog
	if h.v4.cat != null: h.v4.cat.visible = h.has_cat
	s.set_seat()
	s.gear.sync()
	s.gear.sync_cracks()
	s.jobs.sync_box()
	h.stage.sync_stock()
	h.update_fuel_gauge()
	h.update_status()
	return true

# ---------- Records ----------

# v74 (stability): records and settings are written to a side file and swapped
# in, keeping the last good copy; a file that won't parse falls back to it, so
# one bad write can't wipe every record and achievement.
static func safe_load(cfg: ConfigFile, path: String) -> int:
	var err := cfg.load(path)
	if err == OK or err == ERR_FILE_NOT_FOUND: return err
	push_warning("%s could not be read; using the backup" % path)
	cfg.clear()
	return cfg.load(path + ".bak")

static func safe_save(cfg: ConfigFile, path: String) -> int:
	var err := cfg.save(path + ".tmp")
	if err != OK: return err
	var real := ProjectSettings.globalize_path(path)
	if FileAccess.file_exists(path):
		var check := ConfigFile.new()
		if check.load(path) == OK:
			DirAccess.remove_absolute(real + ".bak")
			DirAccess.rename_absolute(real, real + ".bak")
		else:
			DirAccess.remove_absolute(real)
	return DirAccess.rename_absolute(real + ".tmp", real)

static func records() -> Dictionary:
	var cfg := ConfigFile.new()
	safe_load(cfg,RECORDS)
	return {"best":cfg.get_value("runs","best",0),"runs":cfg.get_value("runs","count",0),"endings":cfg.get_value("runs","endings",[]),"events":cfg.get_value("journal","events",[])}

# v46: the journal remembers every kind of night you've lived through.
static func note_event(id: String) -> void:
	var cfg := ConfigFile.new()
	safe_load(cfg,RECORDS)
	var seen: Array = cfg.get_value("journal","events",[])
	if id not in seen: seen.append(id)
	cfg.set_value("journal","events",seen)
	# v57: how often, across every run, so later runs can lean toward the new.
	var counts: Dictionary = cfg.get_value("journal","counts",{})
	counts[id] = int(counts.get(id,0)) + 1
	cfg.set_value("journal","counts",counts)
	safe_save(cfg,RECORDS)

static func event_counts() -> Dictionary:
	var cfg := ConfigFile.new()
	safe_load(cfg,RECORDS)
	return cfg.get_value("journal","counts",{})

static func record_run(days: int, ending: String = "") -> bool:
	var cfg := ConfigFile.new()
	safe_load(cfg,RECORDS)
	var best: int = cfg.get_value("runs","best",0)
	cfg.set_value("runs","count",int(cfg.get_value("runs","count",0))+1)
	var endings: Array = cfg.get_value("runs","endings",[])
	if ending != "" and ending not in endings: endings.append(ending)
	cfg.set_value("runs","endings",endings)
	var beat := days > best
	if beat: cfg.set_value("runs","best",days)
	safe_save(cfg,RECORDS)
	return beat
