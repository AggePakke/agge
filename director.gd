extends RefCounted
# v74 (Agge 2026-12-21): one place decides when something happens.
#
# Every scare and every uneasy moment asks the director first. It knows how
# tense the run is right now (the horde, your body, the last nights, how long
# you have stayed), and it keeps a rhythm: after a big fright comes a stretch
# of quiet, and a long calm slowly makes the next moment more likely. Each
# beat has its own pause in days and a limit per run, so nothing comes back
# on a schedule the player can learn, and nothing comes twice in a row.
#
# Kinds:
#   "big"   a jumpscare: something hits the glass, a face, the lights die.
#   "psych" something small and wrong: a figure that isn't there any more,
#           footprints, the dog staring at a window, a voice on the radio.
# A "big" beat silences everything for the rest of that day and calms the
# next; at most one "psych" beat a day, and never on the same day as a big one.

var h
var rng := RandomNumberGenerator.new()

# id: [kind, pause in days, most per run, first day]
const BEATS := {
	"jump":       ["big",   2, 99, 3],   # sound.scare_ready (rear, peephole, blackout)
	"hollow_big": ["big",   3, 99, 11],  # Codex' hollow: the hard ones
	"glimpse":    ["psych", 4, 99, 3],   # low mood: you start seeing things
	"vigil":      ["psych", 2, 99, 2],   # lying awake (vigil.gd)
	"ritual":     ["psych", 30, 1, 7],   # the lock clicks before you touch it
	"silent":     ["psych", 1, 99, 1],   # quiet nights that aren't
	"edge":       ["psych", 3, 99, 4],   # someone at the edge of the peephole
	"hollow":     ["psych", 2, 99, 4],   # Codex' hollow: the soft ones
	"tree_figure":["psych", 5, 6, 3],    # a figure in the trees, gone when you look again
	"footprints": ["psych", 6, 4, 5],    # a second set of prints round the camper
	"dog_stare":  ["psych", 4, 8, 2],    # the dog stares at one window
	"radio_voice":["psych", 6, 4, 6],    # a voice that isn't a station
	"odd":        ["psych", 3, 99, 2],   # what a strange passenger did in the night (odd.gd)
	"ambush":     ["big",   5, 4, 5],    # the safe things: door, dawn, fridge, turning round (ambush.gd)
	"stand":      ["big",   8, 3, 4],    # they're standing in the aisle, looking at you
}

var last := {}        # id -> day it last happened
var count := {}       # id -> times this run
var big_day := -10    # day of the last big beat
var psych_day := -10  # day of the last psych beat
# v0.97: the same fright never comes twice in a run. "place:way" -> day.
var used := {}
# What you do to feel safe, how often it has worked, and the once it doesn't.
var habits := {}      # habit -> times
var broken := {}      # habit -> the day it failed you
var log := []         # [day, id] for tests and the run summary

func setup(host) -> void:
	h = host
	rng.randomize()

# 0 = nothing presses on you, 1 = everything does.
func tension() -> float:
	var s = h.survival
	var t := 0.0
	if s != null:
		if s.horde.active: t += clampf(0.5 - 0.1*float(s.horde.dist),0.0,0.45)
		t += clampf((50.0 - float(s.mood))/100.0,0.0,0.3)
		t += clampf((40.0 - float(s.satiety))/160.0,0.0,0.15)
		t += clampf((40.0 - float(s.hydration))/160.0,0.0,0.15)
		t += minf(0.2,0.07*float(s.stay_nights))
	t += clampf((60.0 - float(h.health))/150.0,0.0,0.25)
	return clampf(t,0.0,1.0)

# How the odds lean today: quiet after a fright, slowly rising in a long calm,
# and easing off again when the player is already at the edge.
func lean(kind: String) -> float:
	var d: int = h.day
	var since_big := d - big_day
	var since_any := d - maxi(big_day,psych_day)
	var k := 1.0
	if since_big <= 1: k *= 0.35
	if since_any >= 3: k *= 1.0 + 0.2*minf(since_any-2,4)
	var t := tension()
	if kind == "big":
		# A little tension makes them land; too much and the player needs air.
		k *= 0.8 + 0.6*t if t < 0.7 else 0.7
	else:
		k *= 0.7 + 0.8*t
	return k

func allowed(id: String) -> bool:
	# v75: a quiet day is quiet.
	if h.get("survival") != null and h.survival.get("quiet_day") == h.day: return false
	if off(): return false
	if not BEATS.has(id): return true
	var b: Array = BEATS[id]
	var d: int = h.day
	if d < int(b[3]): return false
	if int(count.get(id,0)) >= int(b[2]): return false
	if d - int(last.get(id,-99)) < int(b[1]): return false
	if b[0] == "big" and d - big_day < 2: return false
	if b[0] == "psych" and (psych_day == d or big_day == d): return false
	if b[0] == "big" and psych_day == d and h.night == false: return false
	return true

# Ask for a beat. chance is the caller's own odds; the director bends them.
func ok(id: String, chance: float = 1.0) -> bool:
	if not allowed(id): return false
	var kind: String = BEATS[id][0] if BEATS.has(id) else "psych"
	if rng.randf() >= clampf(chance*lean(kind),0.0,0.95): return false
	note(id)
	return true

func note(id: String) -> void:
	var d: int = h.day
	last[id] = d
	count[id] = int(count.get(id,0)) + 1
	var kind: String = BEATS[id][0] if BEATS.has(id) else "psych"
	if kind == "big": big_day = d
	else: psych_day = d
	log.append([d,id])
	if log.size() > 200: log.pop_front()

# The ways of this place nobody has seen yet.
func fresh(place: String, ways: Array) -> Array:
	return ways.filter(func(w): return not used.has(place+":"+str(w)))

func use(place: String, way: String) -> void:
	used[place+":"+way] = h.day

# You hid, and it went away. You lit a match, and there was nothing. Four
# times it holds. Some time after that, once, it doesn't.
const HOLDS := 4
func habit(what: String) -> bool:
	habits[what] = int(habits.get(what,0))+1
	if broken.has(what) or int(habits[what]) <= HOLDS or h.day < 12 or off(): return false
	for k in broken: if h.day-int(broken[k]) < 5: return false
	if rng.randf() > 0.45: return false
	broken[what] = h.day
	return true

# Settings: 2 as it is meant, 1 without the bangs, 0 nothing of the kind.
func off() -> bool:
	return h.pause_menu != null and h.pause_menu.fright == 0

func save_data() -> Dictionary:
	return {"used":used,"habits":habits,"broken":broken,"last":last,"count":count,"big":big_day,"psych":psych_day}

func load_data(d: Dictionary) -> void:
	last = d.get("last",{})
	used = d.get("used",{})
	habits = d.get("habits",{})
	broken = d.get("broken",{})
	count = d.get("count",{})
	big_day = int(d.get("big",-10))
	psych_day = int(d.get("psych",-10))

func reset() -> void:
	last = {}
	count = {}
	used = {}
	habits = {}
	broken = {}
	big_day = -10
	psych_day = -10
	log = []
