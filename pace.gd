extends RefCounted
# Still Here v0.91 (Agge 2026-12-22): what comes when.
# - Nights follow the order Don't Sleep with the Fishes uses: weather and small
#   trouble first, then somebody at the door, and the big things from about the
#   ninth night. Ice, hail and frost belong to the winter.
# - A first-time player gets the jobs over six days instead of all at once.
#   Whoever has woken up on a seventh day once has everything from the start.
# Nothing here tells the player what is wise.

# The first night an event can come. Not listed: from the first.
const NIGHT_FROM := {
	"rotter":2,"dyr":2,"taage":2,"soevnloes":2,"laek":2,"hare":2,"ugle":2,"hjort":2,"radiostemme":2,"mareridt":3,
	"f_rustle":3,"f_stranger":3,"f_farm":4,"f_crate":4,"hund":3,"banken":3,"storm":3,"koeleskab":3,"roeg":3,
	"vandrere":3,"vildsvin":4,"bil":4,"lys":4,"strom":4,"skud":4,"p_mother":4,"betro":4,"p_fever":4,"p_hoard":4,
	"ulv":5,"tyv":5,"raab":5,"tag":6,"vindue":6,"under":6,"t_vigil":4,
	"m_deer":8,"m_child":9,"m_woman":9,"m_wolf":9,"m_stag1":9,"m_pointer":10,"m_bear":10,"m_horde":7,"gale":7,
}
const WINTER_ONLY := ["kulde","hagl","m_freeze"]

# The first day a job can be done, for somebody new.
const JOB_FROM := {"wood":2,"fire":2,"hunt":2,"fish":3,"snare":3,"afternoon":3,"repair":4,"strip":4,"watch":4,"away":5,"build":5,"send":6}
# The page from the road book that comes with a new day.
const PAGES := {2:"day2",3:"day3",4:"day4",5:"day5",6:"day6"}

var s
var h
var easing := false      # true while this player still gets one thing at a time
var asked := false

func setup(survival) -> void:
	s = survival
	h = survival.h

func new_player() -> bool:
	if not asked:
		asked = true
		var env := OS.get_environment("STILL_HERE_PACE")
		if env != "": easing = env == "1"
		else:
			# Tests and the simulator play with everything open.
			easing = h.get_tree() != null and h.get_tree().current_scene == h and int(preload("res://runs.gd").cfg().get_value("runs","best",0)) < 6
	return easing

func night_open(event: String) -> bool:
	if event in WINTER_ONLY: return s.seasons != null and s.seasons.winter
	return h.day >= int(NIGHT_FROM.get(event,1))

func trim(weights: Dictionary) -> void:
	for k in weights.keys():
		if not night_open(str(k)): weights.erase(k)

# The first two nights teach. They can hurt, they can't end it.
func spare() -> bool:
	return h.night and h.day <= 2 and h.health <= 0 and not s.bitten

func job_open(job: String) -> bool:
	if h.day >= int(JOB_FROM.get(job,1)) or not new_player(): return true
	# Never behind a door when it's what you need.
	match job:
		"wood","fire": return s.warmth < 40
		"fish","hunt","snare": return h.food <= 1
		"repair": return s.jobs.wear >= 60
	return false

const NOT_YET := "You'd rather learn this place first. Maybe in a day or two."
