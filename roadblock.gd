extends RefCounted
# Still Here v75 (Agge 2026-12-21): the road is blocked.
# Two wrecks across both lanes, or a spruce down over the road. The camper
# stops in front of it (visuals_v4.drive_now) and you choose:
#   - Clear it. Tools and the right passenger make it likely; bare hands don't.
#   - Take the logging track on: more fuel, a rougher place at the end.
#   - Turn back to the last side road. The camper makes a 180 and drives back
#     toward what's following you. How likely they catch you depends on how
#     close they were: right behind you, almost surely; days back, hardly.

signal done

var s
var h
var decided := ""
var failed := false   # v76: the clearing scene shows the fall

func setup(survival) -> void:
	s = survival
	h = survival.h

# At the start of a daytime drive. Not in the first days, never twice close
# together.
func roll() -> String:
	var forced := OS.get_environment("STILL_HERE_BLOCK")   # review only
	if forced == "none": return ""
	if forced != "": return forced
	if h.day < 6 or h.day - int(s.block_day) < 5 or s.game_over: return ""
	if s.quiet != null and s.quiet.today(): return ""
	if not s.roll(13): return ""
	s.block_day = h.day
	return "tree" if (s.seasons.winter or h.rng.randf() < 0.6) else "wrecks"

# How likely the horde catches a camper that turns back toward it.
func catch_pct() -> int:
	if not s.horde.active: return 3
	return int({0:99,1:95,2:60,3:30,4:8}.get(int(s.horde.dist),3))

func clear_odds(kind: String) -> Dictionary:
	var mods := []
	if kind == "tree":
		mods = [[s.gear.has("Hand saw"),40,"the saw"],[s.gear.has("Hatchet"),32,"the hatchet"],[s.gear.has("Rope") or s.gear.has("Paracord"),12,"a rope to the bumper"],
			[s.has_trait("carpenter"),20,"Ruth knows wood"],[s.has_trait("guard"),8,"two backs"],[h.health < 40,-15,"you're weak"]] + s.ankle_mods()
	else:
		mods = [[s.gear.has("Crowbar"),34,"the crowbar"],[s.gear.has("Rope") or s.gear.has("Paracord"),30,"a rope to the bumper"],
			[s.has_trait("mechanic"),22,"Marcus gets one rolling"],[s.has_trait("guard"),10,"two backs"],[h.health < 40,-15,"you're weak"]] + s.ankle_mods()
	return s.chance(15,mods)

func show(kind: String) -> void:
	decided = ""
	failed = false
	s.result_title = ""
	s.morning_active = true
	h.event_active = true
	s.after_card = func(): done.emit()
	var body := "Trees down across both lanes, torn out of the bank in the last storm. The ditches are deep on either side." if kind == "tree" \
		else "Two cars, wedged nose to tail across both lanes, doors open. The ditches are too deep to go around."
	s.show_card("The road is blocked",body)
	var odds := clear_odds(kind)
	var tool := ""
	for t in (["Hand saw","Hatchet","Rope","Paracord"] if kind == "tree" else ["Crowbar","Rope","Paracord"]):
		if s.gear.has(t):
			tool = t
			break
	var clear: Button = s.add_choice({"label":"Clear the road · 1 daylight","no_home":true,"risk":"hurt","pct":odds.pct,"reasons":odds.reasons,
		"win":func():
			h.energy = maxi(0,h.energy-1)
			decided = "clear"
			if tool != "": s.gear.wear(tool)
			h.update_status()
			if kind == "tree": return "It takes most of the afternoon. You cut the top free and drag it into the ditch. The road is open."
			return "You get the first car rolling and it tips into the ditch. The second one you push with the camper's bumper. The road is open.",
		"lose":func():
			h.energy = maxi(0,h.energy-1)
			decided = "detour"
			failed = true
			var dmg: int = s.ev.hurt(3,7)
			var ankle: bool = s.maybe_sprain(40)
			detour_cost()
			h.update_status()
			return ("It won't move. Your foot slips off the trunk and the ankle goes over. Health -%d. In the end you take the logging track around it." if ankle else "It won't move. Your back gives before it does. Health -%d. In the end you take the logging track around it.") % dmg})
	clear.disabled = h.energy <= 0
	s.add_choice({"label":"Take the logging track on","no_home":true,"risk":"uncertain","win":func():
		decided = "detour"
		detour_cost()
		return "The track is narrow and rutted. Branches drag along both sides of the camper for an hour."})
	s.add_choice({"label":"Turn back for the last side road","no_home":true,"risk":"hurt","win":func():
		decided = "back"
		return "You swing the camper around on the shoulder and drive back the way you came."})

func detour_cost() -> void:
	s.jobs.fuel = maxi(0,s.jobs.fuel - 8)
	s.jobs.wear = mini(100,s.jobs.wear + 8)
	s.jobs.tyre = mini(100,s.jobs.tyre + 6)
	s.block_poor = true
	h.update_fuel_gauge()

# After the drive: the logging track ends somewhere poorer.
func after_arrive() -> void:
	if s.block_poor:
		s.block_poor = false
		s.place.boost -= 0.3
