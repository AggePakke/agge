extends RefCounted
# Still Here v33: things to spend the day's energy on, so no energy is left over
# for lack of anything to do. Inspired by the daily choices in Don't Sleep With
# The Fishes (fish, dive, talk, repair), with our own places and items.
#   Stop:      fish from the shore (with or without bait), go deep into the forest (3 energy)
#   Tool roll: work on the camper (wear), reinforce the door
#   Passenger: spend the afternoon together
#   Roof hatch: keep watch from the roof
# Odds stay internal: the cards only show the choices.

var s
var h

var hunt_day := -1
var trail_stop := -1   # where you have learned how the animals move
var last_miss := ""
var wear := 10          # 0 = runs like new, 100 = won't start
# v74: the camper wears in three places you can see and hear.
var tyre := 0           # a soft tire: the camper pulls, and drives cost more
var leak := 0           # the hatch seal: rain gets in
var fuel := 60          # v37: percent of a tank. Driving burns it; wrecks give it.
var fished_today := 0
var afternoon_day := -1
var sky_day := -1        # the day you last looked at the sky
var box_bent := 0        # how far the padlock has given
var forest_day := -1
var water_day := -1     # v58: lake water, once a day
var locked_box := false  # brought back from the forest, opened with energy

var pending_note := ""
var box_node: Node3D

func setup(survival) -> void:
	s = survival
	h = survival.h

func new_day() -> void:
	fished_today = 0

# The locked box is plain geometry (steel case, lid, hasp) on the floor by the kitchen.
func build_box() -> void:
	box_node = Node3D.new()
	box_node.position = Vector3(0.36,0,-1.35)
	box_node.rotation_degrees.y = -8
	h.world.add_child(box_node)
	for pair in [["lockbox","4d5a3a"],["lockbox_lid","3a4430"],["lockbox_steel","9a9484"]]:
		if not h.materials.has(pair[0]):
			var m := StandardMaterial3D.new()
			m.albedo_color = Color(pair[1])
			m.roughness = 0.7
			m.metallic = 0.25 if pair[0] == "lockbox_steel" else 0.1
			h.materials[pair[0]] = m
	h.box(Vector3(0,0.10,0),Vector3(0.44,0.20,0.28),"lockbox",box_node)
	h.box(Vector3(0,0.215,0),Vector3(0.46,0.04,0.30),"lockbox_lid",box_node)
	h.box(Vector3(0,0.205,0.152),Vector3(0.40,0.012,0.006),"lockbox_steel",box_node)
	h.box(Vector3(0,0.15,0.146),Vector3(0.06,0.09,0.012),"lockbox_steel",box_node)
	h.box(Vector3(0,0.10,0.152),Vector3(0.035,0.04,0.012),"trim",box_node)
	for x in [-0.245,0.245]:
		h.box(Vector3(x,0.16,0),Vector3(0.02,0.025,0.12),"lockbox_steel",box_node)
	var area: Node3D = h.hotspot("Locked box",Vector3.ZERO,Vector3(0.48,0.26,0.32))
	area.reparent(box_node,false)
	area.position = Vector3(0,0.12,0)
	area.set_meta("view","cabin")
	sync_box()

func sync_box() -> void:
	if box_node != null: box_node.visible = locked_box

# ---------- Card helpers ----------

func open_card(title: String, body: String, after: Callable = Callable()) -> void:
	h.clear_choices()
	s.morning_active = true
	h.event_active = true
	s.after_card = after
	s.show_card(title,body)
	s.result_title = title

# A choice that costs energy. "energy": n (or -1 for all of it).
func job(d: Dictionary) -> void:
	var need: int = d.get("energy",1)
	var all_of_it := need < 0
	if all_of_it: need = 2
	# v61: sick, the big jobs take a part of the day longer.
	if need >= 2 and s.sick > 0: need += 1
	var win: Callable = d.win
	var lose: Callable = d.get("lose",d.win)
	d.win = func():
		var spent := spend(-1 if all_of_it else need)
		return await win.call(spent)
	d.lose = func():
		var spent := spend(-1 if all_of_it else need)
		return await lose.call(spent)
	var cost_word := "all daylight" if all_of_it else ("%d daylight" % need)
	if not str(d.label).contains("energy"): d.label = "%s · %s" % [d.label,cost_word]
	var b: Button = s.add_choice(d)
	if h.energy < need:
		b.disabled = true
		b.text = d.label + "  · not enough daylight"

func spend(n: int) -> int:
	var spent := 0
	if n < 0: n = h.energy
	for i in n:
		if h.spend_energy(): spent += 1
	return spent

func back_choice(label: String = "Not now") -> void:
	s.add_choice({"label":label,"win":func():
		s.continue_night()
		return null})

func back_to_stop() -> Callable:
	return func():
		h.close_detail(true)
		h.open_stop()

# ---------- Fishing (stop) ----------

func water_card() -> void:
	# Close the door so what you can carry water in is seen in the camper.
	if h.detail_mode != "": h.close_detail(true)
	var creek: bool = h.outdoor.kind_for_stop() == "mountains"
	var body := "Cold water over stones." if creek else "Gray water behind the reeds."
	if s.seasons.winter: body += " Ice along the edge."
	if not creek and s.seasons.winter and s.gear.has("Fishing rod") and not s.gear.has("Hand saw"):
		body += " The lake is frozen thick. A rod alone won't get through it."
	open_card("The creek" if creek else "The lake",body,func(): pass)
	water_jobs()
	if not creek and can_fish() and s.gear.offer("Fishing rod"):
		s.add_choice({"label":"Go fishing","pct":-1,"hint":"1 daylight a try.","win":func():
			fish_card()
			return null})
	back_choice("Leave it")

# Agge 2026-12-17: in winter the lake is ice. No fishing without a saw to cut a hole.
func can_fish() -> bool:
	if not s.gear.has("Fishing rod"): return false
	return not s.seasons.winter or s.gear.has("Hand saw")

func ice_wear() -> String:
	if not s.seasons.winter: return ""
	var worn: String = s.gear.wear("Hand saw")
	return "" if worn == "" else " " + worn

func fish_card() -> void:
	if not can_fish(): return
	var tries := "" if fished_today == 0 else " The fish have gone quiet where you already tried."
	var opening := "You saw a hole through the ice. Dark water underneath." if s.seasons.winter else "Something rises now and then."
	open_card("The lake","%s%s" % [opening,tries],func(): pass)
	var tired := fished_today*8
	var line_bonus := [s.gear.has("Paracord"),8,"good line"]
	var knife_bonus := [s.gear.has("Pocketknife"),4,"a sharp knife for bait"]
	var tide := [s.has_trait("tide"),14,"%s has asked them to come" % pname_or("someone")]
	var trapper := [s.has_trait("trapper"),10,"%s reads the water" % pname_or("someone")]
	var plain: Dictionary = s.chance(42-tired,[line_bonus,knife_bonus,tide,trapper]+s.seasons.mods())
	job({"label":"Fish without bait","pct":plain.pct,"reasons":plain.reasons,
		"hint":"Patience.",
		"win":func(_n): return catch(false) + rod_wear() + ice_wear(),"lose":func(_n): return miss() + rod_wear() + ice_wear()})
	if s.raw_meat > 0 or h.food > 0:
		var bait_cost := {"raw_meat":1} if s.raw_meat > 0 else {"food":1}
		var baited: Dictionary = s.chance(70-tired,[line_bonus,knife_bonus,tide,trapper]+s.seasons.mods())
		job({"label":"Fish with bait","cost":bait_cost,"pct":baited.pct,"reasons":baited.reasons,
			"hint":"Bait brings the bigger ones.",
			"win":func(_n): return catch(true) + rod_wear() + ice_wear(),"lose":func(_n): return miss() + rod_wear() + ice_wear()})
	back_choice("Leave the lake")

# v58 (Agge, sim): there's a lake behind every stop. Water is never the
# lottery it was, it's work: carry it, then boil it or gamble on your gut.
# v59 (Agge): water is a place you arrive at. Carrying it costs 1 energy,
# and what you carry it in decides how much. Whether you drink it as it is,
# boil it or filter it is a choice you make after, and costs nothing.
const VESSELS := [
	["Water bladder","the folding bladder",5],
	["Bucket","the bucket",4],
	["Pot","the pot",3],
	["Bottles","your empty bottles",0],
	["Enamel mug","the mug",1],
]

func vessel_liters(v: Array) -> int:
	var n: int = mini(s.bottles_empty,4) if v[0] == "Bottles" else int(v[2])
	if s.seasons.winter: n = maxi(1,n/2)
	return n

func has_vessel(v: Array) -> bool:
	if v[0] == "Bottles": return s.bottles_empty > 0
	return s.gear.has(v[0])

# v67 (Agge): water only goes as far as what you carry it in. 0 = nothing.
func carry() -> int:
	var best := 0
	for v in owned_vessels(): best = maxi(best,vessel_liters(v))
	return best

# v0.91 (Agge): one trip, everything you can carry it in. The two biggest, that
# is; you have to walk back with them.
func carry_all() -> int:
	var sizes := []
	for v in owned_vessels(): sizes.append(vessel_liters(v))
	sizes.sort()
	sizes.reverse()
	return mini(8,(int(sizes[0]) if sizes.size() > 0 else 0) + (int(sizes[1]) if sizes.size() > 1 else 0))

func owned_vessels() -> Array:
	var out := []
	for v in VESSELS:
		if has_vessel(v): out.append(v)
	return out

# Kept for old callers: the lake and creek cards now add the water choices.
func lake_water_jobs() -> void:
	water_jobs()

func water_jobs() -> void:
	if water_day == h.day:
		s.add_choice({"label":"You've carried all the water you can today","pct":-1,"win":func():
			s.continue_night()
			return null})
		return
	var own := owned_vessels()
	var shown := 0
	for v in own:
		if shown >= 3: break
		shown += 1
		s.gear.pending_item = v[0]
		var liters := vessel_liters(v)
		job({"label":"Fill %s" % v[1],"energy":1,
			"hint":"%s. Then boil it, filter it or drink it as it is." % ("A lot of water, heavy going" if liters >= 5 else ("A few liters" if liters >= 2 else "Not much, but it's something")),
			"win":func(_n): return fetched(v,liters),
			"lose":func(_n): return fetched(v,maxi(1,liters/2),true)})
	if own.is_empty():
		for label in ["Bucket","Pot","Water bladder"]: s.gear.offer(label)
	# Drinking is free. With nothing to carry it in, you can still drink here.
	s.add_choice({"label":"Drink from your hands","pct":60,
		"win":func(): return drink_raw(false),"lose":func(): return drink_raw(true)})

func drink_raw(sick: bool) -> String:
	var got: int = s.hydrate(30)
	h.update_status()
	var text := "You kneel at the edge and drink until your teeth ache."
	if sick:
		s.sick = maxi(s.sick,2)
		text += " An hour later your stomach turns. You'll be sick for a night or two."
	return text

func fetched(v: Array, n: int, slipped: bool = false) -> Variant:
	water_day = h.day
	var frozen: bool = s.seasons.winter
	s.sfx("chop" if frozen else "splash")
	var where: String = ("Slush in %s." % v[1]) if frozen else (v[1].substr(0,1).to_upper() + v[1].substr(1) + ", full.")
	if slipped: where += " The bank gives way under you and half of it goes back in."
	treat_card(where,n)
	return null

func treat_card(where: String, n: int) -> void:
	open_card("Water",where + "\nIt looks clear enough. Most water up here is clean. Most.",back_to_stop())
	var g = s.gear
	var hot: bool = s.stove_day == h.day
	# Boiling takes the pot, a flame and an hour: 1 energy. The pot never breaks.
	if (hot or g.can_light()) and g.offer("Pot"):
		job({"label":"Boil it in the pot","pct":-1,
			"hint":"Safe. An hour by the stove." + ("" if hot else " Lit with %s." % g.fire_word()),
			"win":func(_n): return pour(n,"boil"),
			"lose":func(_n): return "The pot boils over and you burn your fingers getting it off. " + pour(maxi(1,n-1),"boil")})
	elif not g.has("Pot"):
		g.offer("Pot")
	# The filter costs nothing, but it wears out.
	if g.offer_any(["Gravity filter","Water filter"]):
		s.add_choice({"label":"Run it through the filter","pct":-1,
			"win":func(): return pour(n,"filter"),
			"lose":func(): return "The filter clogs halfway, and you squeeze the rest through by hand. " + pour(maxi(1,n/2),"filter")})
	if g.offer("Water tablets"):
		s.add_choice({"label":"Drop in a tablet","pct":-1,
			"win":func(): return pour(n,"tablet"),
			"lose":func(): return "The tablet is old and crumbles. You use it anyway. " + pour(n,"tablet",false,s.roll(30))})
	s.add_choice({"label":"Drink your fill, pour the rest in as it is","pct":75,
		"hint":"Free. Your stomach takes the gamble.",
		"win":func(): return pour(n,"raw",true),"lose":func(): return pour(n,"raw",true,true)})
	s.add_choice({"label":"Pour it in as it is","pct":75,
		"hint":"Free. Drink it later.",
		"win":func(): return pour(n,"raw"),"lose":func(): return pour(n,"raw",false,true)})

func pour(n: int, how: String, drink: bool = false, sick: bool = false) -> String:
	var lines := []
	s.sfx("pour")
	if how == "boil" and s.stove_day != h.day:
		if s.gear.light_fire():
			s.stove_day = h.day
		else:
			lines.append("The fire won't take, so it goes in as it is.")
			how = "raw"
			sick = s.roll(25)
	match how:
		"boil": lines.append("It bubbles on the stove until it's safe.")
		"fire": lines.append("It boils over the fire until it's safe.")
		"filter":
			lines.append("You run the water through the filter. Now it is safe to drink.")
			for f in ["Gravity filter","Water filter"]:
				if s.gear.has(f):
					var worn: String = s.gear.wear(f)
					if worn != "": lines.append(worn)
					break
		"tablet":
			s.gear.use_up("Water tablets")
			lines.append("You drop in a tablet and wait half an hour. Now the water is safe to drink.")
		_: lines.append("Cold, and clean as far as you can tell.")
	if drink and n > 0:
		n -= 1
		s.hydrate(45)
		lines.append("You drink your fill right there.")
	var got: int = s.give("water",n)
	if got > 0: lines.append("Water +%d." % got)
	elif n > 0: lines.append("The tank is full. The rest stays here.")
	if sick:
		s.sick = maxi(s.sick,2)
		lines.append("An hour later your stomach says otherwise. You'll be sick for a night or two.")
	h.update_status()
	return " ".join(lines)

func pname_or(fallback: String) -> String:
	return s.passenger.name if not s.passenger.is_empty() and not s.away() else fallback

func rod_wear() -> String:
	var worn: String = s.gear.wear("Fishing rod")
	return "" if worn == "" else " " + worn

func catch(baited: bool) -> String:
	fished_today += 1
	s.place.take("fish")
	var r: float = h.rng.randf()
	# Rare: the line snags something that isn't a fish.
	if r < 0.04:
		var loot: String = s.ev.random_loot(2)
		return "The line snags on a sunken backpack. Inside, wrapped in plastic: %s." % loot
	var big: bool = baited and r < 0.40 or (not baited and r < 0.12)
	var got: int = s.give("raw_meat",2 if big else 1)
	s.change_mood(4)
	if got == 0:
		s.give("food",1)
		return "You catch a fat trout. There is no room for it in the fridge, so you eat half of it on the shore. Food +1. Mood +4."
	if big: return "A big pike, heavy and furious. Raw meat +%d. Mood +4." % got
	return "You catch a small perch. Raw meat +%d. Mood +4." % got

func miss() -> String:
	fished_today += 1
	if h.rng.randf() < 0.06:
		var dmg: int = s.ev.hurt(6,12)
		return "Nothing bites. Then something in the reeds does. You get away from the shore with a torn hand. Health -%d." % dmg
	if h.rng.randf() < 0.3:
		s.change_mood(2)
		return "Nothing bites, but the quiet does you good. Mood +2."
	return "You wait a long time, but nothing bites today."

# ---------- The forest (stop, 3 energy) ----------

var take_dog := true

# v67: a car in the ditch at this place. Fuel, maybe a little scrap.
func siphon() -> void:
	var p = s.place
	if p.left("wreck") <= 0 or not h.spend_energy(): return
	var got: int = p.take("wreck",99)
	if s.has_trait("mechanic"): got = int(got*1.4)
	var text := "You work the hose into the tank and suck until you taste it. %s" % fuel_after(got)
	if s.roll(45):
		var sc: int = s.give("scrap",s.rng_int(1,2))
		if sc > 0: text += " You pull scrap loose from the bodywork, too."
	if h.day >= 4 and s.roll(10):
		var part: String = s.goals.find_part()
		if part != "": text += " " + part
	s.noise += 1
	h.update_status()
	h.message.text = text
	h.clear_choices()
	h.button("Close",h.clear_choices,h.choices)

# v0.91 (Agge): the big version of the siphon. Half a day, a lot of noise, and
# everything a wreck still has.
func strip_wreck() -> void:
	var p = s.place
	if p.left("wreck") <= 0 or h.energy < 3: return
	h.clear_choices()
	spend(3)
	var got: int = p.take("wreck",99)
	add_fuel(int(got*(1.6 if s.has_trait("mechanic") else 1.25)))
	var found := []
	if s.give("scrap",s.rng_int(2,4)) > 0: found.append("a pile of scrap")
	if s.roll(45) and s.give("batteries",1) > 0: found.append("a set of batteries")
	if s.roll(40) and s.give("tape",1) > 0: found.append("a roll of tape")
	if s.roll(22):
		var tool := find_gear()
		if tool != "": found.append("a %s under the seat" % tool.to_lower())
	if h.day >= 4 and s.roll(18):
		var part: String = s.goals.find_part()
		if part != "": found.append("something for a boat")
	var text := "You take the car apart, bolt by bolt. The tank first, then %s. %s" % [", ".join(found) if not found.is_empty() else "nothing else worth having",fuel_word()]
	s.noise += 2
	if s.roll(24):
		text += " Something was still belted in on the back seat. You notice too late. Health -%d." % s.ev.hurt(6,14)
		if s.roll(30): s.wound = maxi(s.wound,1)
	h.update_status()
	if h.ambush != null: await h.ambush.grab(text)
	h.message.text = text
	h.button("Close",h.clear_choices,h.choices)

# v0.91 (Agge): with something to do it with, you can go after what made the
# tracks. A long, slow job: most of a morning for a real meal, or for nothing.
const HUNTING := {"Hatchet":56,"Crowbar":46,"Pocketknife":40,"Hand saw":32}
func hunting_tool() -> String:
	for w in HUNTING:
		if s.gear.has(w): return w
	return ""

func hunt() -> String:
	var tool := hunting_tool()
	if tool == "" or h.energy < 3: return ""
	spend(3)
	hunt_day = h.day
	if h.anims != null: h.anims.held_use(tool,2)
	var dog: bool = h.has_dog and s.dog_hurt == 0
	var odds: Dictionary = s.chance(int(HUNTING[tool]),[[trail_stop == h.stop_number,18,"you know the trail"],[dog,14,"the dog"],[s.has_trait("trapper"),12,"a hunter"],[s.gear.has("Binoculars"),5,"binoculars"]]+s.seasons.mods())
	var worn: String = s.gear.wear(tool)
	var text := ""
	if s.roll(odds.pct):
		s.place.take("game")
		var got: int = s.give("raw_meat",s.rng_int(3,4))
		text = "You lie still in the wet grass for two hours, until a young deer comes close enough. You carry the meat home. Raw meat +%d." % got
	elif s.roll(35):
		text = "You wound a boar and follow it into the bushes. It turns around and attacks you. Health -%d." % s.ev.hurt(8,16)
		if s.roll(40): s.wound = maxi(s.wound,1)
	else:
		# Nothing in the bag, but you know the woods here better tomorrow.
		var misses := ["You follow the tracks for hours, but they end in the middle of a clearing.",
			"You get close to a deer, but a branch breaks under your boot and it runs.",
			"You lie still for hours, but the only animal that comes is a fox, and it sees you.",
			"Every trail you follow ends at old bones. Something else hunts here too."]
		misses.erase(last_miss)
		last_miss = misses[h.rng.randi() % misses.size()]
		text = last_miss + (" But now you know where the animals cross, and that will help next time." if trail_stop != h.stop_number else "")
		# v0.100 (Agge): a whole afternoon is never for nothing.
		if s.give("food",1) > 0: text += " On the way back you pick mushrooms you know are safe."
		elif s.give("sticks",1) > 0: text += " On the way back you gather some dry sticks."
		trail_stop = h.stop_number
	return (text + " " + worn).strip_edges()

func forest_card() -> void:
	if forest_day == h.day:
		h.message.text = "You've been out today. Your legs won't take it again."
		return
	open_card("Go out yourself","An old track, farms and cabins further in. It takes most of the day, and you may not come back whole. What do you look for?",back_to_stop())
	# v69 (Agge): first what you look for, then what you take along.
	# v0.98: the two you have least of, and anything. Three ways to go, or stay.
	var short := [["food",h.food/6.0],["water",h.water/12.0],["medicine",(s.medicine+h.bandages)/3.0],["fuel",s.jobs.fuel/60.0]]
	short.sort_custom(func(a,b): return a[1] < b[1])
	for target in [short[0][0],short[1][0],"anything"]:
		s.add_choice({"label":target.capitalize(),"no_home":true,"win":func():
			s.outing.pack_card("me",target)
			return null})
	back_choice("Stay near the camper")

func forest_win(spent: int, target: String = "anything", dog: bool = false, pack: Array = []) -> String:
	forest_day = h.day
	var r: float = h.rng.randf()
	var lines := []
	# v55 (Agge): going out yourself is the big gamble, so it should pay.
	var mul := {"food":1.0,"water":1.0,"medicine":1.0}
	if target in mul:
		for k in mul: mul[k] = 1.8 if k == target else 0.5
	elif target == "fuel":
		for k in mul: mul[k] = 0.4
	# v67: the land empties as the days go; so do the farms out there.
	var rich: float = clampf(s.place.richness() + 0.15,0.5,1.2)
	var got := []
	var food: int = s.give("food",int(round((s.rng_int(1,2) + spent*0.5 + (1 if dog else 0))*mul.food*rich)))
	if food > 0: got.append("food")
	# v67: a fed dog has its nose to the ground.
	if dog and h.dog_search_bonus:
		h.dog_search_bonus = false
		if s.give("food",1) > 0: lines.append("The dog digs a sack of something out of a shed nobody else checked.")
	var water: int = s.give("water",int(round((s.rng_int(1,2) + spent*0.5)*(1.8 if target == "water" else 0.6)*rich)))
	if water > 0: got.append("sealed jugs of water")
	if target == "fuel":
		add_fuel(s.rng_int(16,30))
		got.append("a can of fuel")
		if s.give("scrap",s.rng_int(1,2)) > 0: got.append("scrap")
	if s.roll(int((20 + 10*spent + (25 if dog else 0))*(1.3 if target == "food" else 1.0))):
		var meat: int = s.give("raw_meat",s.rng_int(1,2))
		if meat > 0: got.append("raw meat")
	if s.roll(mini(int((15 + 12*spent)*mul.medicine),85)):
		if s.give("medicine",1) > 0: got.append("medicine")
	if r < 0.05:
		# Rare: a hunter's cabin that nobody came back to.
		lines.append("A hunter's cabin, door nailed shut from the inside. Nobody answers. In the pantry: %s." % s.ev.random_loot(2+spent))
		s.give("food",2)
		got.append("two jars of preserves")
	elif target == "anything":
		lines.append("You find an abandoned camp under the spruces. You bring back %s." % s.ev.random_loot(spent+1))
	else:
		lines.append(["You work through two empty farmhouses and a root cellar.","A row of cabins along a creek. Most are picked over, not all.","A hunting stand, a trailer, a collapsed barn. You go through all of it."][h.rng.randi()%3])
	# v69 (Agge): what you packed pays off out there.
	var extra := []
	var wood: int = s.outing.bonus_of(pack,"wood")
	if wood > 0 and s.place != null:
		if s.give("wood",s.place.take("wood",mini(wood,3))) > 0: extra.append("firewood")
	var jugs: int = s.outing.bonus_of(pack,"water")
	if jugs > 0 and s.give("water",jugs) > 0: extra.append("water from a farm pump")
	if s.outing.bonus_of(pack,"meat") > 0 and s.roll(30*s.outing.bonus_of(pack,"meat")):
		if s.give("raw_meat",1) > 0: extra.append("a rabbit")
	if s.outing.bonus_of(pack,"fish") > 0 and s.place != null and s.place.has_water() and s.roll(55):
		if s.give("raw_meat",1) > 0: extra.append("a fish")
	if s.outing.bonus_of(pack,"medicine") > 0 and s.roll(35):
		if s.give("medicine",1) > 0: extra.append("pills from a dark cellar")
	if s.outing.bonus_of(pack,"pry") > 0 and s.roll(50):
		if s.give("food",1) > 0: extra.append("tins from a locked pantry")
	if s.outing.bonus_of(pack,"carry") > 0:
		var more: String = s.ev.random_loot(s.outing.bonus_of(pack,"carry"))
		if more != "nothing you can carry": extra.append(more)
	if s.outing.bonus_of(pack,"drink") > 0: s.hydrate(25)
	got += extra
	if not got.is_empty(): lines.append("You carry home %s." % ", ".join(got))
	if dog: lines.append("The dog found the best of it.")
	for label in pack:
		if label == "Dog": continue
		var crack: String = s.gear.wear(label)
		if crack != "": lines.append(crack)
	var tool := find_gear()
	if tool != "" and h.rng.randf() < 0.25 + 0.1*spent:
		lines.append("In a shed on the way back: a %s. You take it." % tool.to_lower())
	if not locked_box and h.rng.randf() < 0.3:
		locked_box = true
		sync_box()
		lines.append("And a locked steel box, too heavy to open here. It's on the floor of the camper now.")
	if s.roll(8*spent):
		var part: String = s.goals.find_part()
		if part != "": lines.append(part)
	# Even a good day out leaves marks.
	if s.roll(25):
		var dmg: int = s.ev.hurt(3,8)
		lines.append("Scratched up on the way back. Health -%d." % dmg)
	if s.roll(15):
		lines.append(s.find_lore(["Nailed to a shed door, a page","In a mailbox by the road, a letter","Carved into a picnic table"][h.rng.randi()%3]))
	s.change_mood(5)
	lines.append("Mood +5.")
	return " ".join(lines)

func forest_lose(spent: int, dog: bool = false, pack: Array = []) -> String:
	forest_day = h.day
	var r: float = h.rng.randf()
	var dog_line := ""
	# v69: a weapon or a flare changes how a bad day ends; and you may lose things.
	var fight: int = s.outing.bonus_of(pack,"fight")
	var flare: bool = s.outing.bonus_of(pack,"escape") > 0
	var gone: Array = s.outing.lose_some(pack,25)
	var tail := ""
	if not gone.is_empty(): tail = " You lost %s out there." % s.outing.bag_words(gone)
	if flare and r < 0.45 and not "Flare" in gone:
		s.gear.use_up("Flare")
		return "They come out of the ferns, three of them. You strike the flare and they reel back from it, and you run.%s" % tail
	if dog and s.roll(35):
		s.dog_hurt = 2
		dog_line = " The dog took a bite on the shoulder getting you out."
	if r < 0.45:
		var lo := (12 if not dog else 9) - fight*2
		var hi := (22 if not dog else 16) - fight*3
		var dmg: int = s.ev.hurt(maxi(lo,3),maxi(hi,6))
		if h.rng.randf() < (0.5 if fight == 0 else 0.3): s.wound = maxi(s.wound,1)
		var held: String = s.outing.weapon(pack)
		var how := "You run until your lungs burn and lose the trail." if held == "" else "You swing the %s at the first one and run until your lungs burn." % held.to_lower()
		return "They come out of the ferns, three of them. %s Health -%d.%s%s%s" % [how,dmg," A gash on your leg needs cleaning." if s.wound > 0 else "",dog_line,tail]
	if r < 0.75:
		s.change_mood(-6)
		var crumbs: int = s.give("food",1 if dog or s.roll(40) else 0)
		return "Hours of wet moss and fallen trees, and every camp is already picked clean. Mood -6.%s%s" % [" One tin in a mailbox. Food +1." if crumbs > 0 else "",tail]
	var loot: String = s.ev.random_loot(1)
	var dmg: int = s.ev.hurt(4,9)
	return "You twist an ankle on the way back but limp home with %s. Health -%d.%s%s" % [loot,dmg,dog_line,tail]

# Gives a piece of gear the camper doesn't have yet. Returns its label, or "".
func find_gear() -> String:
	var pool := ["Rope","Flare","Water filter","Binoculars","Pocketknife","Snare","Hand saw","Hatchet","Fishing rod","Wool socks","Water bladder","Jumper cables","Patch kit","Bucket","Pot"]
	pool.shuffle()
	for label in pool:
		if s.gear.has(label): continue
		var a: Node3D = s.gear.area_for(label)
		if a == null: continue
		a.visible = true
		if s.gear.uses.has(label): s.gear.uses[label] = maxi(s.gear.uses[label],2)
		return label
	return ""

# ---------- The locked box (by the kitchen) ----------

func box_card() -> void:
	open_card("The locked box","A steel box with a rusty padlock. It rattles when you tip it.")
	var mods := [[s.gear.has("Pocketknife"),6,"the knife for leverage"],[s.has_trait("mechanic"),12,"%s knows locks" % pname_or("someone")]]
	var pry: Dictionary = s.chance(mini(95,62+box_bent),mods)
	# v60 (Agge): the crowbar opens it in one go, for free, and bends doing it.
	if s.gear.offer("Crowbar"):
		s.add_choice({"label":"Crowbar it open","hint":"No daylight. The crowbar won't survive it.",
			"win":func():
				s.gear.lose("Crowbar")
				locked_box = false
				sync_box()
				return ("The hasp tears off with a shriek and the crowbar bends double. You leave it on the floor. Inside: %s. " % s.ev.random_loot(3)) + s.goals.find_page("box"),
			"lose":func():
				s.gear.lose("Crowbar")
				return "The crowbar slips off the hasp and snaps at the bend. The box is still shut."})
	job({"label":"Pry it open","pct":pry.pct,"reasons":pry.reasons,
		"win":func(_n):
			locked_box = false
			sync_box()
			return ("You get the lid open. Inside: %s. " % s.ev.random_loot(3)) + s.goals.find_page("box"),
		"lose":func(_n):
			box_bent += 25
			return "The padlock holds, but it is bent now. The next try will be easier."})
	if h.energy >= 2:
		job({"label":"Take your time with it","energy":2,"pct":-1,
			"win":func(_n):
				locked_box = false
				sync_box()
				return ("You work the hinge pins out one by one. Inside: %s. " % s.ev.random_loot(3)) + s.goals.find_page("box")})
	back_choice("Leave it")

# ---------- The camper itself (tool roll) ----------

func wear_word() -> String:
	if wear < 25: return "The camper runs well."
	if wear < 50: return "The engine sounds a little rough."
	if wear < 75: return "The camper is struggling: a rattle underneath, a smell of hot oil."
	return "The camper is close to breaking down."

func tools_menu() -> void:
	h.clear_choices()
	var box := " There's a locked box on the floor." if locked_box else ""
	h.message.text = "The tool roll. %s%s%s" % [wear_word(),body_word(),box]
	var fix: Button = h.button("Repair the camper",func(): repair_card(),h.choices)
	# v0.91 (Agge): engine, tires and hatch are one job now, done in one of
	# three sizes. The buttons said almost the same thing three times.
	fix.visible = s.pace.job_open("repair")
	fix.disabled = h.energy <= 0 or (wear <= 0 and tyre < 30 and leak < 30)
	var door: Button = h.button("Reinforce the door · 1 daylight",func(): reinforce(),h.choices)
	door.disabled = h.energy <= 0 or h.tape <= 0 or s.reinforced_night == h.day
	door.tooltip_text = "Needs a roll of tape."
	if locked_box:
		var b: Button = h.button("Open the locked box",func(): box_card(),h.choices)
		b.disabled = h.energy <= 0
	if s.get("gale") != null: s.gale.tools_buttons()
	h.button("Close",h.clear_choices,h.choices)

# How whole the camper is, in percent. At nothing it won't start.
func condition() -> int:
	return clampi(100-wear,0,100)

# [label, daylight, engine, tires, hatch, what goes wrong costs this much more]
const REPAIRS := [["A quick fix",1,14,0,0],["A proper repair",2,34,50,0],["Take it all apart",3,62,100,100]]

func repair_card() -> void:
	open_card("Under the hood",wear_word() + body_word())
	var fix: Dictionary = s.chance(80,[[s.has_trait("mechanic"),15,"%s knows engines" % pname_or("someone")],[s.gear.has("Fuse box"),6,"spare fuses"],[s.gear.has("Headlight bulb"),3,"a spare bulb"],[h.health < 40,-10,"your hands shake"]])
	for r in REPAIRS:
		var d := {"label":r[0],"energy":r[1],"pct":mini(95,int(fix.pct)+(0 if r[1] > 1 else 10)),"reasons":fix.reasons,"no_home":true,
			"win":func(_n): return await repaired(r,true),"lose":func(_n): return await repaired(r,false)}
		job(d)
	back_choice("Later")

func repaired(r: Array, well: bool) -> String:
	if s.keep != null: s.keep.repairs += 1
	await h.chores.repair(int(r[1]),well)
	var share := 1.0 if well else 0.35
	wear = maxi(0,wear - int((int(r[2]) + (10 if s.has_trait("mechanic") else 0))*share))
	tyre = maxi(0,tyre - int(int(r[3])*share))
	leak = maxi(0,leak - int(int(r[4])*share))
	if not well:
		var dmg: int = s.ev.hurt(3,6+int(r[1]))
		return "A bolt shears and the wrench slips into the fan housing. You fix a little. Health -%d. %s" % [dmg,wear_word()]
	var extra := ""
	if h.rng.randf() < 0.04*int(r[1]):
		s.give("batteries",1)
		extra = " Behind the battery, someone hid a spare set of batteries. Batteries +1."
	var did: String = ["Oil, a new fuse, a belt pulled tight.","Oil, belts, plugs, and the worst of the tires turned and patched.","You have it in pieces on a blanket all day, and it all goes back. Engine, tires, and the seal round the hatch."][int(r[1])-1]
	return "%s %s%s" % [did,wear_word(),extra]

func reinforce() -> void:
	h.clear_choices()
	if not h.spend_energy(): return
	s.give("tape",-1)
	s.reinforced_night = h.day
	await h.chores.boards()
	h.message.text = "You brace the door frame with a board from under the bench and tape over the gaps. The door holds better tonight."

# Called after every drive: the road wears the camper down.
# v37: fuel. One drive burns about a sixth of the tank, more if the engine is worn.
func drive_cost() -> int:
	if s.talents != null and s.talents.free_drive: return 0
	var c := 14 + (6 if wear >= 50 else 0)
	if s.up != null and s.up.has("engine"): c = int(c*0.75)
	# v69 (Agge's idea 15): driving in a storm costs.
	if s.seasons != null and s.seasons.weather == "storm": c += 6
	# v74: snow on the road: slower, thirstier, harder on the engine.
	if s.seasons != null and s.seasons.winter: c += 3
	if tyre >= 60: c += 3
	return c

# v57: how far the tank goes, in drives, not numbers.
func drives_word() -> String:
	var n: int = fuel / maxi(1,drive_cost()+2)
	if n <= 0: return "Not enough for another drive."
	if n == 1: return "Enough for one more drive."
	if n <= 3: return "Enough for a few more drives."
	return "A drive uses about an eighth of the tank."

func fuel_after(n: int) -> String:
	add_fuel(n)
	return fuel_word()

func fuel_word() -> String:
	if fuel <= 0: return "The tank is empty."
	if fuel < 15: return "The fuel light is on."
	if fuel < 35: return "Under a third of a tank."
	if fuel < 65: return "About half a tank."
	return "Most of a tank."

func add_fuel(n: int) -> int:
	var before := fuel
	fuel = clampi(fuel+n,0,100)
	h.update_fuel_gauge()
	h.update_status()
	return fuel-before

func after_drive() -> void:
	if not s.talents.free_drive: fuel = maxi(0,fuel - drive_cost() - h.rng.randi_range(0,4))
	s.talents.free_drive = false
	h.update_fuel_gauge()
	if fuel < 15: pending_note = "The fuel light came on as you pulled in."
	wear = mini(100,wear + h.rng.randi_range(8,14) + (2 if s.seasons.winter else 0) - (4 if s.up.has("engine") else 0) - (4 if s.past == "mechanic" else 0))
	wear = maxi(0,wear)
	# v69 (Agge's idea 16): a tired engine tells you before it quits.
	if h.sound != null and wear >= 50: h.sound.play_fx("tick",-10.0 if wear >= 70 else -16.0)
	tyre = mini(100,tyre + h.rng.randi_range(5,9) + (3 if s.seasons.winter else 0))
	if pending_note != "": pass
	elif tyre >= 85 and s.roll(tyre-55):
		# A flat on the shoulder. A patch kit or tape gets you rolling.
		if s.gear.has("Patch kit"):
			tyre = 20
			pending_note = "A bang, and the camper lurches onto the shoulder. You patch the tire%s. %s" % [" in the rain" if s.seasons.weather in ["drizzle","storm"] and not s.seasons.winter else " on your knees in the road",s.gear.wear("Patch kit")]
		elif s.amount("tape") > 0:
			s.give("tape",-1)
			tyre = 55
			pending_note = "A tire goes flat on the road. You wrap it in tape and drive the rest at walking speed. Tape -1."
		else:
			var lost := spend(1)
			tyre = 70
			pending_note = "A tire goes flat. You limp to the next stop on the rim, and it takes%s." % (" part of the day" if lost > 0 else " everything you had")
		if h.sound != null: h.sound.play_fx("thump",-6.0)
	elif wear >= 70 and s.roll(wear-45):
		wear = maxi(0,wear-10)
		# v60: the jumper cables get it going for free, while they last.
		if s.gear.has("Jumper cables"):
			pending_note = "The engine dies on a hill. You clamp the cables to a wreck's battery and it catches. %s" % s.gear.wear("Jumper cables")
		else:
			var lost := spend(1)
			pending_note = "The engine coughs and dies on a hill. You get it going again, but it costs you%s." % (" part of the day" if lost > 0 else " your nerves")
	elif wear >= 50: pending_note = "The engine sounds rough."
	elif tyre >= 60: pending_note = "The camper pulls to the right the whole way. A tire is going soft."

func can_drive() -> bool:
	if fuel < 8 and not s.talents.free_drive:
		h.message.text = "The engine turns over and dies. The tank is dry."
		return false
	if wear >= 100:
		h.message.text = "The camper won't start. Something in the engine has given up."
		return false
	return true

# ---------- With the passenger ----------

func afternoon() -> void:
	if s.passenger.is_empty() or afternoon_day == h.day or h.energy < 2: return
	spend(2)
	afternoon_day = h.day
	var p: Dictionary = s.passenger
	var gain := 13 + (4 if s.mood >= 60 else 0)
	s.trust_change(gain)
	s.change_mood(9)
	var lines := ["You spend the afternoon with %s: cards on the table, an old argument about music, a long silence that isn't awkward. Trust +%d. Mood +9." % [p.name,gain]]
	if p.get("bitten",false) and s.roll(35):
		lines.append("Once, when they reach for a card, they tug their sleeve down fast.")
	elif s.roll(6):
		lines.append("At the end, %s pushes %s over to you. \"I don't need it.\"" % [p.name,s.ev.random_loot(1)])
	h.clear_choices()
	h.message.text = " ".join(lines)
	h.update_status()

# ---------- Roof hatch ----------

# What you can see from the roof about the coming night.
const WATCH_SIGHTS := {
	"regn":"Clouds pile up in the west. Rain tonight.","laek":"Clouds pile up in the west. Rain tonight.",
	"vandrere":"Shapes drift slowly between the trees, heading this way.","ulv":"Big paw prints in the mud by the ditch.",
	"storm":"The treetops bend in long waves. Wind is coming.","kulde":"The sky is hard and clear. It will be a cold one.",
	"banken":"A lone figure walks the road toward the camper.","vildsvin":"Churned-up earth along the forest edge.",
	"hagl":"Heavy clouds with a sick yellow tinge.","taage":"Mist is already rising from the ditches.",
	"lys":"Far down the road, headlights flicker and go dark.","skud":"Gunshots, far to the north. Then nothing.",
	"roeg":"A column of smoke stands over the trees.","tyv":"Footprints circle the camper. They aren't yours.",
	"dyr":"Something has been digging by the trash cans.","rotter":"Droppings along the door sill.",
	"hjort":"Deer slip across the clearing at dusk.","ugle":"An owl watches you from a dead pine.",
	"raab":"Someone is shouting, far away in the forest.","bil":"A car without lights crawls along the ridge road.",
}

# v0.100 (Agge): the hatch cost daylight and gave nothing. Now it costs nothing
# and tells you the weather tonight, so you know if the bucket will do the work
# or if you have to fetch water yourself.
func sky_words() -> String:
	sky_day = h.day
	match str(s.tonight):
		"regn","laek": return "You look out of the roof hatch. Dark clouds are coming in from the west. It will rain tonight, and rain is free water if you have something to catch it in."
		"storm","gale","hagl": return "You look out of the roof hatch. The treetops are bending and the clouds are almost black. There is a storm coming tonight."
		"taage": return "You look out of the roof hatch. Fog is rising between the trees. Tonight you won't see far."
		"kulde","m_freeze": return "You look out of the roof hatch. The sky is clear and the air is already freezing. Tonight you will need the stove."
	return "You look out of the roof hatch. The sky is dry. It won't rain tonight, so water has to come from somewhere else."

# ---------- v74: tires and the hatch seal ----------

func body_word() -> String:
	var bits := []
	if tyre >= 60: bits.append("A rear tire is soft; you can see it bulge.")
	elif tyre >= 30: bits.append("The tires are worn smooth.")
	if leak >= 50: bits.append("The hatch seal has given up; there's a brown ring on the ceiling.")
	elif leak >= 30: bits.append("The hatch seal is cracking.")
	return (" " + " ".join(bits)) if not bits.is_empty() else ""

func patch_tyre() -> void:
	h.clear_choices()
	if not h.spend_energy(): return
	if s.gear.has("Patch kit"):
		tyre = 0
		await h.chores.use("Patch kit")
		h.message.text = "You jack it up, find the nail and plug the hole. %s" % s.gear.wear("Patch kit")
	else:
		s.give("tape",-1)
		tyre = maxi(0,tyre-40)
		await h.chores.use("Tape")
		h.message.text = "Tape won't hold for long, but it holds for now. Tape -1."
	if h.sound != null: h.sound.play_fx("hiss",-10.0)
	h.update_status()

func seal_hatch() -> void:
	h.clear_choices()
	if not h.spend_energy(): return
	s.give("tape",-1)
	leak = 0
	await h.chores.use("Tape")
	h.message.text = "You climb up and tape the seal all the way round. The brown ring stays, but the drip stops. Tape -1."
	h.update_status()

# Morning: rain and storms work on the seal; a bad seal costs a dry night.
func morning_wear(lines: Array, rained: bool) -> void:
	var wet: bool = rained or s.seasons.weather in ["storm","drizzle"]
	if wet: leak = mini(100,leak + h.rng.randi_range(10,18))
	if rained and leak >= 50:
		s.change_mood(-3)
		lines.append("The hatch dripped all night. The blankets on that side are wet.")
	elif rained and leak >= 30 and leak - 18 < 30:
		lines.append("There's a damp spot on the ceiling by the hatch this morning.")
