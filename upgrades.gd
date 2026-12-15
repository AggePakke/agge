extends RefCounted
# Still Here v53: camper upgrades. Scrap (sheet metal, bolts, wire) turns up
# in wrecks and searches. At the rear shelves you can spend scrap, a few
# supplies and a day's work on lasting improvements. Building is a roll too:
# the tool roll and handy passengers help, a bad try wastes some scrap.

const LIST := {
	"door":{"name":"Steel-plated door","cost":{"scrap":3,"tape":1},"text":"Bolt sheet steel over the side door. Every night attack is easier to hold off."},
	"bars":{"name":"Bars on the windows","cost":{"scrap":3},"text":"Wire rebar across the windows. Hands at the glass get nowhere."},
	"rain":{"name":"Rain catcher on the roof","cost":{"scrap":2,"tape":1},"text":"A tarp funnel into the tank. Rainy nights fill it by themselves."},
	"rack":{"name":"Roof rack","cost":{"scrap":2},"text":"Room for more food and more bottles."},
	"engine":{"name":"Tune the engine","cost":{"scrap":2},"text":"Less fuel per drive, and the engine wears slower."},
	"insulation":{"name":"Insulate the walls","cost":{"scrap":1,"blankets":1},"text":"Foil and foam behind the panels. A little warmer every night, and the cold ones bite less."},
	"solar":{"name":"Solar panel on the roof","cost":{"scrap":2},"needs":"Solar charger","text":"Wire the solar charger to the roof. Now and then it charges a set of batteries."},
}

var s
var h

func setup(survival) -> void:
	s = survival
	h = survival.h

func has(id: String) -> bool:
	return s.upgrades.has(id)

# v60 (Agge, like DSWTF): every upgrade costs more than the last.
func built_count() -> int:
	return s.upgrades.size()

func cost_of(id: String) -> Dictionary:
	var c: Dictionary = LIST[id].cost.duplicate()
	c["scrap"] = int(c.get("scrap",0)) + built_count()
	return c

func energy_cost() -> int:
	return mini(3,1 + built_count()/2)

func menu() -> void:
	h.clear_choices()
	s.morning_active = true
	h.event_active = true
	s.after_card = Callable()
	var left := []
	for id in LIST:
		if not has(id): left.append(id)
	var built := []
	for id in s.upgrades: built.append(str(LIST[id].name).to_lower())
	var n: int = s.amount("scrap")
	var body := "%s scrap. Work that stays done, and each job is bigger than the last." % ("No" if n <= 0 else ("A little" if n <= 3 else ("Some" if n <= 6 else "A good pile of")))
	if not built.is_empty(): body += " Already done: %s." % ", ".join(built)
	s.show_card("Work on the camper",body)
	s.result_title = "Work on the camper"
	var odds: Dictionary = s.chance(70,[[h.owns("Tool roll"),20,"the tool roll"],[s.has_trait("mechanic") or s.has_trait("carpenter"),10,"%s helps" % str(s.passenger.get("name","someone"))],[h.health < 40,-10,"your hands shake"]])
	for id in left:
		var u: Dictionary = LIST[id]
		var need: String = u.get("needs","")
		if need != "" and not s.gear.has(need): continue
		var need_e := energy_cost()
		var b: Button = s.add_choice({"label":"%s · %d daylight" % [u.name,need_e],"cost":cost_of(id),"hint":u.text,"pct":odds.pct,"reasons":odds.reasons,
			"win":func():
				for i in need_e: h.spend_energy()
				s.upgrades[id] = true
				apply(id)
				return "Hours of work, scraped knuckles, and then it's done. %s" % u.text,
			"lose":func():
				for i in need_e: h.spend_energy()
				s.give("scrap",1)
				return "It won't fit. You've cut the wrong piece and wasted half the scrap. Some of it can be saved."})
		if h.energy < need_e: b.disabled = true
		# v69 (Agge): Gus was a carpenter for fifty years. He builds it.
		var gus: String = s.helper("carpenter")
		if gus != "":
			s.add_choice({"label":"Get %s to build the %s" % [gus,str(u.name).to_lower()],"cost":cost_of(id),"hint":u.text,
				"win":func():
					s.use_helper()
					s.upgrades[id] = true
					apply(id)
					return "%s works all day and won't let you help. \"Hold this. No, not like that.\" %s" % [gus,u.text]})
	s.add_choice({"label":"Not now","win":func():
		s.continue_night()
		return null})

func apply(id: String) -> void:
	h.update_status()
	if h.stage != null and h.stage.has_method("show_upgrade"): h.stage.show_upgrade(id)

# Guard bonuses for night attacks (added to survival.guard_mods).
func guard_mods() -> Array:
	return [[has("door"),15,"the steel-plated door"],[has("bars"),8,"bars on the windows"]]

# Morning effects, from survival.overnight().
func morning(lines: Array, night_event: String) -> void:
	if has("rain") and night_event in ["regn","storm","hagl","laek"]:
		var got: int = s.give("water",3)
		if got > 0: lines.append("The rain catcher ran all night. Water +%d." % got)
	if has("insulation"):
		s.change_mood(1)
	if has("solar") and s.gear.has("Solar charger") and s.roll(30):
		if s.give("batteries",1) > 0: lines.append("The solar panel charged a set of batteries.")
