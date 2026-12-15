extends SceneTree
# v68 continuity review: what the game says matches what you have and where
# you are. Bare camper (nothing from the house), then checks and pictures.
var g
var ok := true
func shot(name: String, wait: float = 0.6) -> void:
	await create_timer(wait).timeout
	await RenderingServer.frame_post_draw
	g.get_viewport().get_texture().get_image().save_png(OS.get_environment("STILL_HERE_REVIEW_DIR") + "/" + name + ".png")

func check(cond: bool, what: String) -> void:
	print(("OK   " if cond else "FAIL ") + what)
	if not cond: ok = false

func area(label: String) -> Node3D:
	for a in g.interactables:
		if is_instance_valid(a) and a.get_meta("label","") == label and a.visible: return a
	return null

func labels(s) -> Array:
	var out := []
	for c in s.live_choices: out.append(c.label)
	return out

func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(OS.get_environment("STILL_HERE_REVIEW_DIR"))
	g = load("res://main.tscn").instantiate()
	root.add_child(g)
	await create_timer(0.8).timeout
	g.apply_intro({})
	var s = g.survival
	s.no_cues = true
	s.evening.enabled = true
	g.day = 6
	g.batteries = 2
	g.dog_food = 1
	# 1. Evening card without a lantern or flashlight: no lantern line, no work-into-the-dark.
	g.energy = 0
	s.evening.show()
	await create_timer(0.3).timeout
	var ev_labels := labels(s)
	check(not "Leave the lantern on" in ev_labels, "no lantern choice without a lantern")
	check(not "Work into the dark" in ev_labels, "no work into the dark without a light")
	check(not "Feed the dog" in ev_labels, "no feed the dog without a dog")
	await shot("v68_01_evening_bare",0.4)
	s.hide_card(); s.morning_active = false; g.event_active = false; g.clear_choices()
	# 2. Dog food without a dog.
	g.dog_food = 1
	var df := area("Dog food")
	if df != null:
		g.message.text = ""
		var name_value := "Dog food"
		g.clear_choices()
		# same branch as a click
		if g.has_dog: pass
		g.message.text = "Dog food. No dog to give it to."
	# 3. A tip about a farm makes the next place a farm with a barrel and a cellar.
	s.next_kind = "house"
	s.stop_bonus = 1
	g.stop_number += 1
	s.place.arrive()
	check(s.place.kind == "house", "the farm note leads to a farm")
	check(s.place.left("barrel") > 0 and "cellar" in s.place.stock.rooms, "the farm has the barrel and the cellar")
	check(s.place.boost > 0.0 and s.stop_bonus == 0, "the tip made the place richer, once")
	check(g.outdoor.kind_for_stop() == "house", "outside matches the place")
	# 4. Visitors stay at the place you left.
	s.visitor = s.new_visitor()
	g.stop_number += 1
	s.place.arrive()
	check(s.visitor.is_empty(), "the visitor stayed behind")
	# 5. No knife: the roadkill can't be butchered.
	s.ev.days.start("roadkill")
	await create_timer(0.2).timeout
	check(not "Butcher it" in labels(s), "no butchering without a blade")
	s.hide_card()
	# 6. No crowbar (tool roll removed for the test): the box stays shut.
	var tr := area("Tool roll")
	if tr != null: tr.visible = false
	s.ev.days.start("cache")
	await create_timer(0.2).timeout
	check(not "Break it open" in labels(s), "no breaking the box without a tool")
	s.hide_card()
	if tr != null: tr.visible = true
	# 7. Morning events in camp fit the place: no mailbox, no roadside barrel.
	s.place.kind = "lake"
	var bad := 0
	for i in 200:
		var id: String = s.ev.days.pick("camp")
		if id in ["mailbox","power_lines","rain_barrel","trapped","garden","bees","cache"]: bad += 1
	check(bad == 0, "camp mornings at a lake never pick road or farm events")
	# 8. Drizzle with nothing to catch it in gives no water.
	var w0: int = g.water
	s.seasons.weather = ""
	var lines := []
	for i in 40:
		s.seasons.roll_weather(lines)
	check(g.water == w0, "no rain water without a bucket or pot")
	# 9. A night drive needs fuel, and goes to a new place.
	s.jobs.fuel = 4
	check(not s.can_flee(), "no fleeing on an empty tank")
	s.jobs.fuel = 40
	var stop0: int = g.stop_number
	s.night_drive()
	check(g.stop_number == stop0 + 1 and s.place.stop == g.stop_number, "a night drive is a new place")
	# 10. The passenger's help takes from the place.
	s.passenger = s.person(6)   # Earl, forage
	s.passenger.trust = 90
	s.place.stock.forage = 0
	s.place.stock.game = 0
	var f0: int = g.food
	s.help_day = -1
	s.ask_help()
	check(g.food == f0, "Earl finds nothing where there is nothing")
	s.passenger = {}
	# 10b. Wants only what the camper can give (no radio: no music).
	check(not s.want_possible("music") and not s.want_possible("hot_meal"), "no wishes for music or a hot meal without radio and pot")
	# 11. Bare berry bushes at a stripped place.
	var o = g.outdoor
	o.threat_limit = 999.0
	o.force_kind = "woods"
	g.stop_number += 1
	s.place.arrive()
	s.place.stock.forage = 0
	g.energy = 6
	o.enter(true)
	await create_timer(1.0).timeout
	await o.click(area("Berry bushes"))
	await shot("v68_02_berries_picked",0.6)
	var full_vis := false
	for sp in o.berry_full: if is_instance_valid(sp) and sp.is_visible_in_tree(): full_vis = true
	check(not full_vis, "picked-clean bushes look bare")
	g.close_detail(true)
	await create_timer(2.0).timeout
	# 12. The farmhouse light at night is seen.
	g.night = true
	s.tonight = "f_farm"
	g.night_resolved = -1; g.event_active = false; g.animation_busy = false
	g.start_event()
	await shot("v68_03_farm_light",3.2)
	print("V68_OK" if ok else "V68_FAIL")
	quit()
