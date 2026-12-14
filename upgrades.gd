extends RefCounted
# Still Here v53: camper upgrades. Scrap (sheet metal, bolts, wire) turns up
# in wrecks and searches. At the rear shelves you can spend scrap, a few
# supplies and a day's work on lasting improvements. Building is a roll too:
# the tool roll and handy passengers help, a bad try wastes some scrap.

const LIST := {
	"door":{"name":"Steel-plated door","cost":{"scrap":3,"tape":1},"text":"Bolt sheet steel over the side door. Every night attack is easier to hold off."},
	"bars":{"name":"Bars on the windows","cost":{"scrap":3},"text":"Weld rebar across the windows. Hands at the glass get nowhere."},
	"rain":{"name":"Rain catcher on the roof","cost":{"scrap":2,"tape":1},"text":"A tarp funnel into the tank. Rainy nights fill it by themselves."},
	"rack":{"name":"Roof rack","cost":{"scrap":2},"text":"Room for four more cans of food and two more bottles."},
	"engine":{"name":"Tune the engine","cost":{"scrap":2},"text":"Less fuel per drive, and the engine wears slower."},
	"insulation":{"name":"Insulate the walls","cost":{"scrap":1,"blankets":1},"text":"Foil and foam behind the panels. Cold nights hurt less, sleep is better."},
	"solar":{"name":"Solar panel on the roof","cost":{"scrap":2},"needs":"Solar charger","text":"Wire the solar charger to the roof. Now and then it charges a set of batteries."},
}

var s
var h

func setup(survival) -> void:
	s = survival
	h = survival.h

func has(id: String) -> bool:
	return s.upgrades.has(id)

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
	var body := "You have %d scrap. A day's work, and it stays done." % s.amount("scrap")
	if not built.is_empty(): body += " Already done: %s." % ", ".join(built)
	s.show_card("Work on the camper",body)
	s.result_title = "Work on the camper"
	var odds: Dictionary = s.chance(70,[[h.owns("Tool roll"),20,"the tool roll"],[s.has_trait("mechanic") or s.has_trait("carpenter"),10,"%s helps" % str(s.passenger.get("name","someone"))],[h.health < 40,-10,"your hands shake"]])
	for id in left:
		var u: Dictionary = LIST[id]
		var need: String = u.get("needs","")
		if need != "" and not s.gear.has(need): continue
		var b: Button = s.add_choice({"label":"%s · 2 energy" % u.name,"cost":u.cost,"hint":u.text + " A day's work: 2 energy.","pct":odds.pct,"reasons":odds.reasons,
			"win":func():
				h.spend_energy()
				h.spend_energy()
				s.upgrades[id] = true
				apply(id)
				return "Hours of work, scraped knuckles, and then it's done. %s" % u.text,
			"lose":func():
				h.spend_energy()
				h.spend_energy()
				s.give("scrap",1)
				return "It won't fit. You've cut the wrong piece and wasted half the scrap. Some of it can be saved."})
		if h.energy < 2: b.disabled = true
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
		if got > 0: lines.append("The rain catcher put %d L in the tank." % got)
	if has("insulation"):
		s.change_mood(1)
	if has("solar") and s.gear.has("Solar charger") and s.roll(30):
		if s.give("batteries",1) > 0: lines.append("The solar panel charged a set of batteries.")
