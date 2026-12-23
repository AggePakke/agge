extends Node
# Still Here v69 (Agge): packing for a day out, like "60 Seconds".
# Before you go out yourself, or send your passenger out, you pick up to
# three things from the camper to take along. You click them where they are
# (the camper is the inventory). Each one helps in its own way out there,
# and each can be lost: worn out, dropped, or gone with someone who never
# came back. The dog counts as one of the three.
#
# Going out is a black screen, the door, footsteps going, a long quiet,
# footsteps coming back and the door. Now and then you come across a house
# on the way (raid_house.gd): thirty seconds inside while the dead in it
# come for you, with whatever you packed in your hand.

var s
var h

const SLOTS := 3
const HOUSE := preload("res://house_phase.gd")

# What each thing does out there. Keys:
#   odds   better chance the day goes well        house  more likely to find a house
#   wood   firewood carried home                  meat   game / raw meat
#   medicine  medicine cabinets in the dark      water  liters you can carry home
#   carry  one more thing in the bag              fight  hold your own if it turns bad
#   escape gets you out of one bad moment (used up)  fish  a catch, where there's water
#   cold   winter hurts less                      drink  you can drink what you find
#   food   finds food others miss
const PACK := {
	"Hatchet":{"wood":3,"fight":3},
	"Crowbar":{"pry":1,"fight":3,"carry":1},
	"Hand saw":{"wood":2,"fight":1},
	"Pocketknife":{"meat":1,"fight":1},
	"Flashlight":{"medicine":1,"house":5},
	"Binoculars":{"odds":8,"house":5},
	"Road map":{"odds":6,"house":10},
	"Rope":{"carry":1,"wood":1},
	"Snare":{"meat":2},
	"Fishing rod":{"fish":2},
	"Bucket":{"water":4},
	"Water bladder":{"water":6},
	"Canteen":{"water":2,"drink":1},
	"Water filter":{"drink":2},
	"Flare":{"escape":1},
	"Wool socks":{"cold":1},
	"Dog":{"food":1,"odds":8,"warn":1},
}

# The word on the item when you click it in the camper.
const ROLE := {
	"Hatchet":"firewood, and something to swing","Crowbar":"pry doors open, or swing it",
	"Hand saw":"firewood","Pocketknife":"cut meat, a last defense","Flashlight":"dark rooms and cellars",
	"Binoculars":"see trouble first","Road map":"know where to go","Rope":"carry more",
	"Snare":"catch something on the way","Fishing rod":"fish, if there's water","Bucket":"carry water home",
	"Water bladder":"carry a lot of water home","Canteen":"water on the way","Water filter":"drink what you find",
	"Flare":"one way out of trouble","Wool socks":"dry feet in the cold","Dog":"a nose, and a warning",
}

var packed: Array = []
var who := "me"          # "me" or "passenger"
var target := "anything"
var raids_enabled := true
var raid
var fade: ColorRect
var layer: CanvasLayer

func setup(survival) -> void:
	s = survival
	h = survival.h
	raids_enabled = DisplayServer.get_name() != "headless"
	layer = CanvasLayer.new()
	layer.layer = 6
	add_child(layer)
	fade = ColorRect.new()
	fade.color = Color(0,0,0,0)
	fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(fade)

# ---------------------------------------------------------------- what you have

func owned(label: String) -> bool:
	match label:
		"Dog": return s.dog_free()
		"Flashlight": return h.has_flashlight and h.flashlight_uses > 0
	return s.gear.has(label)

func area_of(label: String) -> Node3D:
	return s.gear.area_for(label)

func available() -> Array:
	var out := []
	for label in PACK:
		if owned(label) and area_of(label) != null: out.append(label)
	return out

static func bonus_of(pack: Array, key: String) -> int:
	var n := 0
	for label in pack: n += int(PACK.get(label,{}).get(key,0))
	return n

func bonus(key: String) -> int:
	return bonus_of(packed,key)

func weapon(pack: Array = packed) -> String:
	var best := ""
	var top := 0
	for label in pack:
		var f: int = int(PACK.get(label,{}).get("fight",0))
		if f > top:
			top = f
			best = label
	return best

func bag_words(pack: Array) -> String:
	var names := []
	for label in pack: names.append("the dog" if label == "Dog" else ("the " + label.to_lower()))
	if names.is_empty(): return "nothing"
	if names.size() == 1: return names[0]
	return ", ".join(names.slice(0,names.size()-1)) + " and " + names[-1]

# ---------------------------------------------------------------- the packing card

func pack_card(for_who: String, for_target: String, fresh: bool = true) -> void:
	who = for_who
	target = for_target
	if fresh: packed.clear()
	packed = packed.filter(func(l): return owned(l))
	var p: Dictionary = s.passenger
	var name: String = str(p.get("name","")) if who == "passenger" else ""
	h.clear_choices()
	s.morning_active = true
	h.event_active = true
	var title := "What do you take?" if who == "me" else "What does %s take?" % name
	# v69 (Agge): the bag is three slots you can see, not a sentence.
	var body := "Click things in the camper to pack them." if who == "me" else "Click things in the camper to give them to %s. They take some food and water too." % name
	s.show_card(title,body)
	show_slots(title)
	s.result_title = title
	for label in available():
		var area := area_of(label)
		var is_in: bool = label in packed
		var full: bool = packed.size() >= SLOTS and not is_in
		var text: String = ("Put back: %s" if is_in else "Take: %s") % label.to_lower()
		if label == "Dog": text = "The dog stays" if is_in else "The dog comes along"
		var choice := {"label":text,"no_home":true,"hint":ROLE.get(label,""),
			"win":func():
				if label in packed: packed.erase(label)
				elif packed.size() < SLOTS: packed.append(label)
				pack_card(who,target,false)
				return null}
		if full:
			choice["label"] = "Your bag is full"
		if area != null:
			var b: Button = s.register_prepared(area,choice,str(choice.label) + (" · " + str(ROLE.get(label,"")) if not full else ""))
			b.disabled = full
			if full: choice["_text"] = "Your bag is full"
	if who == "me":
		go_choice()
	else:
		var b: Button = s.add_choice({"label":"Send them","cost":{"food":2,"bottle":2},"hide_cost":true,"no_home":true,"win":func(): return send_passenger()})
		if b.disabled: b.text = "Send them · they need food and two bottles of water"
	s.add_choice({"label":"Not today","win":func():
		hide_slots()
		packed.clear()
		s.continue_night()
		return null})

# ---------------------------------------------------------------- the three slots

var slot_layer: CanvasLayer
var slot_title := ""

func show_slots(title: String) -> void:
	hide_slots()
	slot_title = title
	slot_layer = CanvasLayer.new()
	slot_layer.layer = 5
	h.add_child(slot_layer)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation",14)
	row.position = Vector2(640 - (SLOTS*96 + (SLOTS-1)*14)/2.0,440)
	slot_layer.add_child(row)
	for i in SLOTS:
		var label: String = packed[i] if i < packed.size() else ""
		var col := VBoxContainer.new()
		col.add_theme_constant_override("separation",4)
		row.add_child(col)
		var box := PanelContainer.new()
		box.custom_minimum_size = Vector2(96,96)
		box.add_theme_stylebox_override("panel",h.ui.stepped_box(Color(0.07,0.055,0.04,0.9),Color("e9c46a") if label != "" else Color("7a5233")))
		box.mouse_filter = Control.MOUSE_FILTER_STOP
		col.add_child(box)
		if label == "":
			col.add_child(Control.new())
			continue
		var tex: Texture2D = s.item_texture(label)
		if tex != null:
			var pic := TextureRect.new()
			pic.texture = tex
			pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			pic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			pic.custom_minimum_size = Vector2(80,80)
			pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
			box.add_child(pic)
		var name_label := Label.new()
		name_label.text = "Dog" if label == "Dog" else label
		name_label.add_theme_font_size_override("font_size",14)
		name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		name_label.add_theme_color_override("font_outline_color",Color.BLACK)
		name_label.add_theme_constant_override("outline_size",5)
		name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		col.add_child(name_label)
		var x := Button.new()
		x.text = "X"
		x.tooltip_text = "Put it back"
		x.add_theme_font_size_override("font_size",14)
		x.add_theme_color_override("font_color",Color("e07a5f"))
		x.custom_minimum_size = Vector2(24,24)
		x.size_flags_horizontal = Control.SIZE_SHRINK_END
		x.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		x.pressed.connect(unpack.bind(label))
		box.add_child(x)
	var watch := Timer.new()
	watch.wait_time = 0.25
	watch.autostart = true
	watch.timeout.connect(check_slots)
	slot_layer.add_child(watch)

func unpack(label: String) -> void:
	packed.erase(label)
	pack_card(who,target,false)

func check_slots() -> void:
	# The slots belong to the packing card; anything else closes them.
	if not s.morning_active or s.result_title != slot_title or not h.event_active: hide_slots()

func hide_slots() -> void:
	if slot_layer != null and is_instance_valid(slot_layer): slot_layer.queue_free()
	slot_layer = null

# ---------------------------------------------------------------- going out yourself

func need() -> int:
	return 4 + (1 if s.sick > 0 else 0)

func odds() -> Dictionary:
	var mods := [[h.energy > need(),6,"you'll have strength left"],
		[s.has_trait("scout"),10,"%s knows the trail" % s.jobs.pname_or("someone")],
		[s.wound > 0,-12,"your wound slows you down"],[h.health < 50,-10,"you're weak"]]
	var extra := bonus("odds")
	if extra > 0: mods.append([true,extra,"what you packed"])
	if s.seasons.winter and bonus("cold") > 0: mods.append([true,6,"dry feet"])
	return s.chance(64,mods+s.seasons.mods())

func go_choice() -> void:
	var n := need()
	var b: Button = s.add_choice({"label":"Set out · %d daylight" % n,"no_home":true,"win":func():
		s.result_title = "Back before dark"
		return await set_out()})
	if h.energy < n:
		b.disabled = true
		b.text = "Set out · %d daylight · not enough daylight" % n

func house_odds() -> int:
	var o := 22 + bonus("house")
	if s.place != null and s.place.kind == "house": o += 10
	if s.seasons.winter: o -= 8
	return clampi(o,8,45)

func set_out():
	hide_slots()
	var pack := packed.duplicate()
	s.jobs.spend(need())
	s.jobs.forest_day = h.day
	if "Dog" in pack: s.jobs.take_dog = true
	h.animation_busy = true
	s.hide_card()
	await leave_sound()
	var text := ""
	if raids_enabled and raid_ready() and s.roll(house_odds()):
		var got: Dictionary = await run_raid(pack)
		text = raid_text(got,pack)
	else:
		await get_tree().create_timer(1.6).timeout
		var go: Dictionary = odds()
		var win: bool = s.roll(go.pct)
		text = s.jobs.forest_win(4,target,"Dog" in pack,pack) if win else s.jobs.forest_lose(4,"Dog" in pack,pack)
		if not win: text = "Bad luck. " + text
	await come_back_sound()
	h.animation_busy = false
	packed.clear()
	return text

func raid_ready() -> bool:
	return h.world != null and h.camera != null

func leave_sound() -> void:
	if h.outdoor != null: h.outdoor.door_sound()
	var t := create_tween()
	t.tween_property(fade,"color:a",1.0,0.4)
	await t.finished
	if h.sound != null:
		await get_tree().create_timer(0.5).timeout
		h.sound.play_fx("powder" if s.seasons.winter else "steps",-10.0,0.95)
	await get_tree().create_timer(1.2).timeout

func come_back_sound() -> void:
	if h.sound != null:
		h.sound.play_fx("powder" if s.seasons.winter else "steps",-9.0,1.05)
		await get_tree().create_timer(1.0).timeout
	if h.outdoor != null: h.outdoor.door_sound()
	await get_tree().create_timer(0.5).timeout
	var t := create_tween()
	t.tween_property(fade,"color:a",0.0,0.6)
	await t.finished

# ---------------------------------------------------------------- the house

func run_raid(pack: Array) -> Dictionary:
	if raid == null:
		raid = preload("res://raid_house.gd").new()
		add_child(raid)
		raid.setup(h)
	fade.color.a = 0.0
	s.run_stats["raids"] = int(s.run_stats.get("raids",0)) + 1
	var got: Dictionary = await raid.run(pack)
	fade.color.a = 1.0
	return got

# Turns what you carried out of the house into supplies, and says what happened.
func raid_text(got: Dictionary, pack: Array) -> String:
	var lines := []
	var carried: Array = got.get("carried",[])
	var supplies := {}
	var found_gear := []
	for label in carried:
		if HOUSE.SUPPLIES.has(label):
			var info: Array = HOUSE.SUPPLIES[label]
			supplies[info[1]] = supplies.get(info[1],0) + int(info[2])
		else:
			found_gear.append(label)
	var gave := []
	for id in supplies:
		var n: int = s.give(id,supplies[id])
		if n > 0: gave.append(s.ITEM_NAMES.get(id,id))
		elif n == 0: gave.append("no room for more " + str(s.ITEM_NAMES.get(id,id)))
	for label in found_gear:
		var a := area_of(label)
		if a != null and not a.visible:
			a.visible = true
			gave.append("a " + label.to_lower())
	lines.append(["A farmhouse behind a row of poplars, door ajar.","A cabin by the trail with its curtains drawn.","A house at the end of a gravel drive, one window broken."][h.rng.randi()%3])
	var dead: int = int(got.get("downed",0))
	if dead > 0: s.ach("put_down")
	if carried.size() >= 3 + int(bonus_of(pack,"carry")) and str(got.get("how","")) != "caught": s.ach("full_hands")
	if dead > 0: lines.append("You put %s down with the %s." % ["one of them" if dead == 1 else "some of them",str(got.get("weapon","hands")).to_lower()])
	if gave.is_empty(): lines.append("You came out with nothing.")
	else: lines.append("You came out with %s." % ", ".join(gave))
	if str(got.get("how","")) != "caught" and s.roll(40):
		lines.append(s.find_lore(["Under a magnet on the fridge, a note","On the kitchen table, a letter","Written on the wall by the door"][h.rng.randi()%3]))
	var dropped: Array = got.get("dropped",[])
	if not dropped.is_empty(): lines.append("You dropped the rest getting out.")
	var hurt: int = int(got.get("hurt",0))
	if hurt > 0:
		var dmg: int = s.ev.hurt(hurt,hurt)
		lines.append("Health -%d." % dmg)
		if got.get("wound",false): s.wound = maxi(s.wound,1)
	if got.get("dog_hurt",false):
		s.dog_hurt = 2
		lines.append("The dog is limping.")
	if got.get("bitten",false):
		s.bitten = true
	# What the trip home adds: firewood with an axe or a saw, a snare checked.
	var wood := bonus_of(pack,"wood")
	if wood > 0 and s.place != null:
		var w: int = s.give("wood",s.place.take("wood",mini(wood,3)))
		if w > 0: lines.append("You cut firewood on the way back.")
	for label in pack:
		if label == "Dog": continue
		var crack: String = s.gear.wear(label)
		if crack != "": lines.append(crack)
	for label in got.get("lost",[]):
		lose(label)
		lines.append("You left the %s in there." % label.to_lower())
	s.change_mood(4 if not gave.is_empty() else -3)
	return " ".join(lines)

# ---------------------------------------------------------------- losing things

func lose(label: String) -> void:
	match label:
		"Dog": return
		"Flashlight":
			h.has_flashlight = false
			h.flashlight_uses = 0
	s.gear.lose(label)

# On a bad day out, each thing in the bag has a chance to be lost.
func lose_some(pack: Array, chance: int) -> Array:
	var gone := []
	for label in pack:
		if label == "Dog": continue
		if s.roll(chance):
			lose(label)
			gone.append(label)
	return gone

# ---------------------------------------------------------------- the passenger

func send_passenger():
	hide_slots()
	s.result_title = "Gone for now"
	var p: Dictionary = s.passenger
	var pack := packed.duplicate()
	var dog := "Dog" in pack
	pack.erase("Dog")
	# What they take is gone from its place until they're back.
	for label in pack:
		var a := area_of(label)
		if a != null: a.visible = false
		if label == "Flashlight": h.has_flashlight = false
	var line: String = s.send_out(target,dog)
	p["away_pack"] = pack
	packed.clear()
	if not pack.is_empty(): line += " They take %s." % bag_words(pack)
	return line

# Called when the passenger comes back (or doesn't). Returns a line or "".
func passenger_back(p: Dictionary, came_back: bool) -> String:
	var pack: Array = p.get("away_pack",[])
	p.erase("away_pack")
	if pack.is_empty(): return ""
	if not came_back:
		for label in pack:
			if label == "Flashlight": h.flashlight_uses = 0
		return "%s went with them." % bag_words(pack).capitalize()
	var lost := []
	for label in pack:
		if s.roll(12):
			lost.append(label)
			if label == "Flashlight": h.flashlight_uses = 0
			continue
		var a := area_of(label)
		if a != null: a.visible = true
		if label == "Flashlight": h.has_flashlight = true
		s.gear.wear(label)
	if lost.is_empty(): return "They put %s back where it lives." % ("everything" if pack.size() > 1 else bag_words(pack))
	return "They come back without %s." % bag_words(lost)
