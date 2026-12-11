extends RefCounted
# Still Here v16 survival rules.
# One place for mood, the item pipeline, chance rolls, door visitors,
# the single passenger (trust, traits, hidden bites) and night events.
# Every chance shown to the player is computed by chance() so the
# number on the button and the actual roll always agree.

const ROSTER := [
	{"id":"asha","name":"Asha","sprite":"passenger_asha",
	 "intro":"Hello? I'm a nurse. I haven't eaten since yesterday.",
	 "story":"I worked in the A&E in Viborg until the power ran out. Since then I've been walking along the road.",
	 "trait":"nurse","trait_text":"Nurse: bandages heal more, and she is better at treating bites.",
	 "weak":"worrier","weak_text":"Worrier: mood drops a little every night.","honest":0.85},
	{"id":"bent","name":"Bent","sprite":"passenger_beanie",
	 "intro":"Evening. I can set snares and clean fish, if you need it.",
	 "story":"I lived in a summer house by the fjord. I've got by on what I could catch.",
	 "trait":"trapper","trait_text":"Trapper: finds extra food at stops and may catch something in the morning.",
	 "weak":"hungry","weak_text":"Big appetite: eats two portions every night.","honest":0.6},
	{"id":"sofie","name":"Sofie","sprite":"passenger_braids",
	 "intro":"I heard your engine. Sounds like something's loose on the pulley.",
	 "story":"I was an apprentice at a garage in Skive. I can patch almost anything with tape and wire.",
	 "trait":"mechanic","trait_text":"Mechanic: tape always holds, and rescue cabinets open without broken glass.",
	 "weak":"impatient","weak_text":"Impatient: loses trust twice as fast.","honest":0.75},
	{"id":"karsten","name":"Karsten","sprite":"passenger_burgundy",
	 "intro":"Easy. I've stood guard before. I just want out of the dark.",
	 "story":"I was a guard at a warehouse in Holstebro. In the end there was nothing left to guard.",
	 "trait":"guard","trait_text":"Guard: better odds against threats at night.",
	 "weak":"temper","weak_text":"Short fuse: arguments happen more often.","honest":0.55},
	{"id":"jun","name":"Jun","sprite":"passenger_jun",
	 "intro":"Sorry. I haven't seen anyone in three days. Can I talk to you?",
	 "story":"I was a scout leader. I know where to find water, and how to keep quiet.",
	 "trait":"scout","trait_text":"Scout: more water from tanks and better at keeping quiet at night.",
	 "weak":"cough","weak_text":"Cough: an old cold that can look like something worse.","honest":0.9},
	{"id":"mira","name":"Mira","sprite":"passenger_mira",
	 "intro":"Hi! I saw your light. Is there room for one more? I don't take up much space.",
	 "story":"I came from the rest stop. There were a lot of us, but the others went north.",
	 "trait":"optimist","trait_text":"Optimist: mood rises every night.",
	 "weak":"loud","weak_text":"Talks loudly: searches make noise more often.","honest":0.7},
	{"id":"henning","name":"Henning","sprite":"passenger_older_man",
	 "intro":"I'm too old to sleep in a ditch. Have you got room on the floor?",
	 "story":"I had a farm near Karup. I know how to keep warm and catch rainwater.",
	 "trait":"farmer","trait_text":"Farmer: no cold damage from leaks, and more water from rain.",
	 "weak":"frail","weak_text":"Frail: drinks two litres every night.","honest":0.8},
	{"id":"inger","name":"Inger","sprite":"passenger_older_woman",
	 "intro":"I've got pills in my bag. I'll share them if I can come in from the cold.",
	 "story":"I was a pharmacist for forty years. I can tell which pills are still good.",
	 "trait":"pharmacist","trait_text":"Pharmacist: finds medicine more often, and bandages heal more.",
	 "weak":"knees","weak_text":"Bad knees: can't help barricading.","honest":0.85},
]

const EVENT_TITLES := {
	"regn":"Rain on the roof","laek":"The roof hatch leaks","vandrere":"Something at the door",
	"dyr":"Rummaging outside","stille":"A quiet night","banken":"A knock at the door",
	"skaenderi":"An argument","forvandling":"The passenger has changed"
}
const RADIO_HINTS := {
	"regn":"... showers over central Jutland tonight ... put something out for the water ...",
	"laek":"... strong wind and rain ... check roofs and hatches ...",
	"vandrere":"... groups moving along the country roads after dark ... turn off your lights ...",
	"dyr":"... wild animals moving towards settlements ... don't leave food outside ...",
	"stille":"... a calm night expected ... clear skies ...",
	"banken":"... survivors seeking shelter ... be careful who you let in ..."
}

var h
var mood := 60
var medicine := 1
var matches := 2
var stove_day := -1
var noise := 0
var tonight := ""
var dog_fed_day := -1
var cat_day := -1
var radio_day := -1
var meal_day := -1
var talk_day := -1
var energy_debt := 0
# Personal needs, 0-100. Supplies (fridge portions, jug litres) are separate.
var satiety := 70
var hydration := 75
const NIGHT_HUNGER := 24
const NIGHT_THIRST := 30
const ACTION_HUNGER := 4
const ACTION_THIRST := 6
var visitor := {}
var passenger := {}
var seen := []
var current_event := ""
var card: Control
var card_title: Label
var card_body: Label
var card_choices: HBoxContainer
var game_over := false
var live_choices := []
var sleep_pill: Button

func setup(host) -> void:
	h = host
	tonight = "banken"
	visitor = new_visitor()
	build_card()

# ---------- Item pipeline ----------

func amount(id: String) -> int:
	match id:
		"food": return h.food
		"water": return h.water
		"tape": return h.tape
		"bandages": return h.bandages
		"batteries": return h.batteries
		"dog_food": return h.dog_food
		"blankets": return h.blankets
		"medicine": return medicine
		"matches": return matches
		"flashlight": return h.flashlight_uses
	return 0

func give(id: String, n: int) -> int:
	var before := amount(id)
	var cap: int = {"food":12,"water":h.WATER_CAPACITY,"tape":3,"bandages":3,"batteries":3,"dog_food":3,"blankets":2,"medicine":3,"matches":4,"flashlight":3}.get(id,99)
	var after := clampi(before + n,0,cap)
	match id:
		"food": h.food = after
		"water": h.water = after
		"tape": h.tape = after
		"bandages": h.bandages = after
		"batteries": h.batteries = after
		"dog_food": h.dog_food = after
		"blankets": h.blankets = after
		"medicine": medicine = after
		"matches": matches = after
		"flashlight": h.flashlight_uses = after
	h.update_status()
	return after - before

const ITEM_NAMES := {
	"food":"food","water":"litres of water","tape":"tape","bandages":"bandage","batteries":"batteries",
	"dog_food":"dog food","blankets":"emergency blanket","medicine":"medicine","matches":"matches","flashlight":"flashlight"
}

func cost_text(cost: Dictionary) -> String:
	var parts := []
	for id in cost:
		parts.append(("%d %s" % [cost[id],ITEM_NAMES[id]]) if cost[id] > 1 else ITEM_NAMES[id])
	return ", ".join(parts)

func can_pay(cost: Dictionary) -> bool:
	for id in cost:
		if amount(id) < cost[id]: return false
	return true

func pay(cost: Dictionary) -> void:
	for id in cost: give(id,-cost[id])

# ---------- Mood and chance ----------

func change_mood(delta: int) -> void:
	mood = clampi(mood + delta,0,100)
	h.update_status()

func mood_word() -> String:
	if mood >= 75: return "Hopeful"
	if mood >= 50: return "Calm"
	if mood >= 25: return "Tense"
	return "Hopeless"

func has_trait(id: String) -> bool:
	return not passenger.is_empty() and passenger.trait == id

func has_weakness(id: String) -> bool:
	return not passenger.is_empty() and passenger.weak == id

func dog_ready() -> bool:
	return dog_fed_day == h.day or dog_fed_day == h.day - 1

# mods: Array of [active: bool, delta: int, reason: String]
func chance(base: int, mods: Array) -> Dictionary:
	var pct := base
	var reasons := []
	var all_mods := mods.duplicate()
	all_mods.append([mood >= 75,5,"good mood"])
	all_mods.append([mood < 25,-10,"bad mood"])
	for m in all_mods:
		if m[0]:
			pct += m[1]
			reasons.append("%s %+d%%" % [m[2],m[1]])
	return {"pct":clampi(pct,5,98),"reasons":reasons}

func roll(pct: int) -> bool:
	return h.rng.randf()*100.0 < pct

# ---------- Event text (top of screen, no box) ----------

func build_card() -> void:
	card = Control.new()
	card.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var shade := TextureRect.new()
	var grad := Gradient.new()
	grad.set_color(0,Color(0,0,0,0.6))
	grad.set_color(1,Color(0,0,0,0))
	var tex := GradientTexture2D.new()
	tex.gradient = grad
	tex.fill_from = Vector2(0,0)
	tex.fill_to = Vector2(0,1)
	tex.width = 8
	tex.height = 64
	shade.texture = tex
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shade.stretch_mode = TextureRect.STRETCH_SCALE
	shade.position = Vector2(0,0)
	shade.size = Vector2(1280,330)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(shade)
	var box := VBoxContainer.new()
	box.position = Vector2(190,74)
	box.size = Vector2(900,0)
	box.add_theme_constant_override("separation",12)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(box)
	card_title = Label.new()
	card_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	card_title.add_theme_font_size_override("font_size",15)
	card_title.add_theme_color_override("font_color",Color("e0b55a"))
	h.ui.outline(card_title,4)
	box.add_child(card_title)
	card_body = Label.new()
	card_body.custom_minimum_size.x = 900
	card_body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	card_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	card_body.add_theme_font_size_override("font_size",22)
	h.ui.outline(card_body,6)
	box.add_child(card_body)
	card_choices = HBoxContainer.new()
	card_choices.alignment = BoxContainer.ALIGNMENT_CENTER
	card_choices.add_theme_constant_override("separation",12)
	box.add_child(card_choices)
	sleep_pill = Button.new()
	sleep_pill.position = Vector2(22,644)
	sleep_pill.icon = moon_icon()
	sleep_pill.add_theme_constant_override("h_separation",10)
	sleep_pill.add_theme_font_size_override("font_size",17)
	card.add_child(sleep_pill)
	h.add_child(card)
	card.hide()

func moon_icon() -> Texture2D:
	var img := Image.create(22,22,false,Image.FORMAT_RGBA8)
	for y in 22:
		for x in 22:
			var p := Vector2(x+0.5,y+0.5)
			var inside := p.distance_to(Vector2(11,11)) < 9.0 and p.distance_to(Vector2(15,8)) > 7.5
			if inside: img.set_pixel(x,y,Color("f3e3a8"))
	return ImageTexture.create_from_image(img)

func show_card(title: String, body: String) -> void:
	live_choices.clear()
	for c in card_choices.get_children():
		card_choices.remove_child(c)
		c.queue_free()
	for con in sleep_pill.pressed.get_connections(): sleep_pill.pressed.disconnect(con.callable)
	sleep_pill.hide()
	sleep_pill.disabled = false
	card_title.text = title.to_upper()
	card_body.text = body
	card.show()

func hide_card() -> void:
	card.hide()

# A choice: {label, cost, pct (-1 = certain), reasons, win: Callable, lose: Callable, sleep: bool}
func add_choice(choice: Dictionary) -> Button:
	var cost: Dictionary = choice.get("cost",{})
	var text: String = choice.label
	if not cost.is_empty(): text += "  (" + cost_text(cost) + ")"
	if choice.get("pct",-1) >= 0: text += "   %d%%" % choice.pct
	var b := Button.new()
	if choice.get("sleep",false):
		b = sleep_pill
		sleep_pill.show()
	else:
		card_choices.add_child(b)
	b.text = text
	b.disabled = not can_pay(cost)
	if b.disabled: b.text += "  · mangler"
	var tips := []
	if choice.has("hint"): tips.append(choice.hint)
	tips.append_array(choice.get("reasons",[]))
	b.tooltip_text = "\n".join(tips)
	b.pressed.connect(func(): pick(choice))
	live_choices.append(choice)
	return b

func rain_click(label: String) -> void:
	if current_event != "regn" or not card.visible: return
	var prefix := "Put the bucket" if label == "Bucket" else "Put the pot"
	for c in live_choices:
		if str(c.label).begins_with(prefix):
			pick(c)
			return

func pick(choice: Dictionary) -> void:
	if h.animation_busy: return
	var cost: Dictionary = choice.get("cost",{})
	if not can_pay(cost): return
	pay(cost)
	var pct: int = choice.get("pct",-1)
	var success := pct < 0 or roll(pct)
	var callback: Callable = choice.win if success else choice.get("lose",choice.win)
	for c in card_choices.get_children():
		if c is Button: c.disabled = true
	sleep_pill.disabled = true
	var roll_text := "" if pct < 0 else ("" if success else "Bad luck. ")
	var result = await callback.call()
	if result == null: return
	h.update_status()
	if h.health <= 0:
		end_run(str(result))
		return
	show_result(roll_text + str(result))

func show_result(text: String) -> void:
	show_card(EVENT_TITLES.get(current_event,"The night"),text)
	sleep_pill.text = "Sleep" if current_event != "" else "Continue"
	sleep_pill.show()
	sleep_pill.pressed.connect(func(): continue_night())

func continue_night() -> void:
	hide_card()
	var was_event := current_event != ""
	current_event = ""
	if was_event: h.complete_night()

# ---------- Night ----------

func pick_tonight() -> String:
	if not passenger.is_empty() and passenger.bitten and passenger.infection >= 2: return "forvandling"
	if not passenger.is_empty() and passenger.trust < 35 and h.rng.randf() < (0.75 if has_weakness("temper") else 0.5): return "skaenderi"
	var weights := {"regn":22,"laek":14,"vandrere":22,"dyr":14,"stille":14}
	if passenger.is_empty() and visitor.is_empty(): weights["banken"] = 20
	var total := 0
	for k in weights: total += weights[k]
	var r: int = h.rng.randi_range(1,total)
	for k in weights:
		r -= weights[k]
		if r <= 0: return k
	return "stille"

func start_night() -> void:
	var event := tonight
	if event in ["regn","laek","stille","dyr","banken"] and noise > 0 and h.rng.randf() < noise*0.25:
		event = "vandrere"
		h.message.text = "Today's noise has drawn something in."
	if event == "laek" and h.day == 1: event = "regn"
	current_event = event
	h.event_active = true
	if not h.night: h.toggle_night()
	h.message.text = "Today's noise has drawn something in." if event == "vandrere" and tonight != "vandrere" else ""
	h.companion.set_meta("worried",true)
	var warn := dog_warning()
	match event:
		"regn": night_rain()
		"laek": night_leak()
		"vandrere": night_walkers(warn)
		"dyr": night_animal(warn)
		"stille": night_quiet()
		"banken": night_knock(warn)
		"skaenderi": night_argument()
		"forvandling": night_turned(warn)

func dog_warning() -> bool:
	if not h.has_dog: return false
	return roll(100 if dog_ready() else 40)

func night_rain() -> void:
	h.play_rain()
	var farmer := 1 if has_trait("farmer") else 0
	var has_bucket: bool = h.owns("Bucket")
	var has_pot: bool = h.owns("Pot")
	var body_text := "Rain drums on the roof."
	if has_bucket or has_pot: body_text += " Put something out and you can catch water."
	else: body_text += " You have nothing to catch it in."
	show_card("Rain on the roof",body_text)
	if has_bucket:
		var bucket := chance(80,[[has_trait("farmer"),10,"Henning knows where to put it"]])
		add_choice({"label":"Put the bucket out","pct":bucket.pct,"reasons":bucket.reasons,
			"win":func(): return await rain_collect("Bucket",4+farmer,false),
			"lose":func(): return await rain_collect("Bucket",4+farmer,true)})
	if has_pot:
		add_choice({"label":"Put the pot out","hint":"%d liter" % (2+farmer),
			"win":func(): return await rain_collect("Pot",2+farmer,false)})
	add_choice({"label":"Stay inside and sleep","sleep":true,"win":func():
		change_mood(2)
		return "You stay warm and listen to the rain. Mood +2."})

func rain_collect(item: String, liters: int, tipped: bool) -> String:
	var selected: Node3D
	for node in h.interactables:
		if node.get_meta("label") == item: selected = node
	if selected != null:
		h.animation_busy = true
		hide_card()
		await h.stage.cue_rain(selected)
		h.animation_busy = false
	if tipped: liters = 1
	var got := give("water",liters)
	if tipped: return "The wind knocks the bucket over. You save only %d litres." % got
	return "You pour %d litres of rainwater into the jug." % got

func night_leak() -> void:
	h.stage.show_leak()
	h.play_rain()
	show_card("The roof hatch leaks","Water drips from the roof hatch onto the rug. The cold creeps in. Without help you'll lose health and mood.")
	var tape := chance(75,[[has_trait("mechanic"),25,"Sofie seals it"]])
	add_choice({"label":"Tape the hatch","cost":{"tape":1},"pct":tape.pct,"reasons":tape.reasons,
		"win":func(): return await leak_fix(true,true),"lose":func(): return await leak_fix(true,false)})
	add_choice({"label":"Use the blanket","cost":{"blankets":1},"win":func():
		h.animation_busy = true
		hide_card()
		await h.stage.cue_leak(false)
		h.animation_busy = false
		return "The blanket keeps you warm. You sleep dry enough."})
	add_choice({"label":"Grit your teeth and sleep","sleep":true,"win":func(): return await leak_fix(false,false)})

func leak_fix(taped: bool, held: bool) -> String:
	h.animation_busy = true
	hide_card()
	await h.stage.cue_leak(taped)
	h.animation_busy = false
	if taped and held: return "The tape holds. You close the hatch and listen for the next drop."
	if has_trait("farmer"):
		change_mood(-3)
		return "Henning spreads his coat over you both. You get through the cold. Mood -3."
	h.health = maxi(0,h.health-7)
	change_mood(-8)
	return ("The tape won't stick in the wet. " if taped else "") + "The cold keeps you awake. Health -7, mood -8."

func night_walkers(warned: bool) -> void:
	h.play_door_rattle()
	var lit: bool = h.stage.lantern_light.visible
	var intro := "The dog growls low at the door, a moment before the sound. " if warned else "Without warning, something scrapes at the door. "
	intro += "Footsteps. More than one set. Something claws along the panels."
	if lit: intro += " The lantern still glows behind the curtains."
	show_card("Something at the door",intro)
	var helper := not passenger.is_empty()
	var quiet := chance(55,[[warned,15,"the dog warned you"],[lit,-20,"the lantern is lit"],[has_trait("scout"),10,"Jun is good at keeping quiet"],[has_trait("guard"),10,"Karsten keeps watch"],[has_weakness("loud"),-10,"Mira whispers too loudly"]])
	add_choice({"label":"Lights out, stay quiet","sleep":true,"pct":quiet.pct,"reasons":quiet.reasons,
		"win":func():
			h.stage.set_lantern(false)
			change_mood(-3)
			return "You kill every light. The steps stop, wait, then move on. Mood -3.",
		"lose":func():
			h.stage.set_lantern(false)
			return walkers_break_in()})
	var bar := chance(80,[[warned,10,"the dog gave you time"],[has_trait("mechanic"),10,"Sofie reinforces it"],[has_trait("guard"),10,"Karsten holds it shut"],[has_weakness("knees"),-10,"Inger can't help"],[helper and not has_weakness("knees"),5,"there are two of you"]])
	add_choice({"label":"Barricade","cost":{"tape":1},"pct":bar.pct,"reasons":bar.reasons,
		"win":func():
			change_mood(-2)
			return "You tape the latch and shove the crate against the door. It shudders, but holds. Mood -2.",
		"lose":func(): return walkers_break_in()})
	add_choice({"label":"Drive away","hint":"Costs 1 energy tomorrow","pct":-1,"win":func():
		energy_debt += 1
		change_mood(-4)
		noise = 0
		return "The engine roars. You drive into the dark until the steps are far behind. 1 less energy tomorrow. Mood -4."})

func walkers_break_in() -> String:
	var dmg: int = h.rng.randi_range(12,22)
	h.health = maxi(0,h.health-dmg)
	change_mood(-12)
	var lost := give("water",-h.rng.randi_range(1,3))
	var extra := ""
	if not passenger.is_empty() and roll(35):
		passenger.trust = clampi(passenger.trust-10,0,100)
		extra = " %s is shaken and blames you." % passenger.name
	return "The door gives. You shove and hit until they pull back. Health -%d, mood -12, and the jug lost %d litres.%s" % [dmg,-lost,extra]

func night_animal(warned: bool) -> void:
	show_card("Rummaging outside",("The dog is already at the door, growling. " if warned else "") + "Something is rooting through the bucket and boxes outside. It sounds like a large animal.")
	var light := chance(70,[[warned,10,"the dog barks at it"]])
	add_choice({"label":"Shine the flashlight","cost":{"flashlight":1},"pct":light.pct,"reasons":light.reasons,
		"win":func():
			if roll(35):
				give("food",1)
				return "The light scares off a fox. It dropped a dead pigeon by the step. Food +1."
			return "The light scares off a badger. It disappears into the trees.",
		"lose":func():
			give("food",-1)
			return "The animal ignores the light and drags off a bag of food. Food -1."})
	add_choice({"label":"Throw out food","cost":{"food":1},"win":func():
		return "The animal takes the food and leaves. The rest of the night is quiet."})
	var ignore := chance(60,[[warned,15,"the dog keeps it away"]])
	add_choice({"label":"Try to sleep","sleep":true,"pct":ignore.pct,"reasons":ignore.reasons,
		"win":func(): return "After a while it goes quiet. Nothing seems to be missing.",
		"lose":func():
			var lost := give("water",-2)
			return "In the morning the bucket is knocked over and a water bag is torn open. Water %d." % lost})

func night_quiet() -> void:
	var lit: bool = h.stage.lantern_light.visible
	var gain := 6 + (4 if lit else 0) + (4 if not passenger.is_empty() else 0)
	var body := "No sounds outside." + (" The cat curls up beside you, purring." if h.has_cat else "")
	if lit: body += " The lantern gives a warm glow."
	if not passenger.is_empty(): body += " %s talks about the time before." % passenger.name
	show_card("A quiet night",body)
	add_choice({"label":"Sleep","sleep":true,"win":func():
		change_mood(gain)
		return "You sleep better than you have in a long time. Mood +%d." % gain})

func night_knock(warned: bool) -> void:
	if visitor.is_empty(): visitor = new_visitor()
	show_card("A knock at the door",("The dog wags uncertainly at the door. " if warned else "") + "Three careful knocks. A voice asks if anyone is home.")
	add_choice({"label":"Look outside","win":func():
		hide_card()
		h.event_active = false
		h.open_peephole()
		return null})
	add_choice({"label":"Pretend no one's home","sleep":true,"win":func():
		visitor = {}
		change_mood(-2)
		return "After a while the footsteps leave. You'll never know who it was. Mood -2."})

func night_argument() -> void:
	var p := passenger
	show_card("An argument","%s is angry: \"You decide everything in here. I'm not getting enough to eat.\" Trust is low (%d)." % [p.name,p.trust])
	add_choice({"label":"Share extra food","cost":{"food":1},"win":func():
		p.trust = clampi(p.trust+15,0,100)
		return "%s takes the food and calms down. Trust +15." % p.name})
	var talk := chance(55,[[mood >= 50,10,"you are calm yourself"]])
	add_choice({"label":"Calm them down","pct":talk.pct,"reasons":talk.reasons,
		"win":func():
			p.trust = clampi(p.trust+8,0,100)
			return "You talk it through. %s finally nods. Trust +8." % p.name,
		"lose":func():
			trust_change(-10)
			change_mood(-5)
			return "It ends in shouting. %s turns away. Trust -10, mood -5." % p.name})
	add_choice({"label":"Ask them to leave","win":func():
		var name: String = p.name
		remove_passenger()
		change_mood(-6)
		return "%s packs up and walks out into the dark. Mood -6." % name})

func night_turned(warned: bool) -> void:
	var p := passenger
	show_card("The passenger has changed",("The dog suddenly barks at %s. " % p.name if warned else "") + "%s is breathing heavily, skin grey. Their eyes follow you without blinking. The bite was there all along." % p.name)
	var push := chance(50,[[warned,15,"the dog gave you a head start"],[h.flashlight.visible,5,"you can see"]])
	add_choice({"label":"Push %s out the door" % p.name,"pct":push.pct,"reasons":push.reasons,
		"win":func():
			remove_passenger()
			change_mood(-15)
			return "You get them out and lock the door. They pound on it for a long time. Mood -15.",
		"lose":func():
			remove_passenger()
			h.health = maxi(0,h.health-30)
			change_mood(-20)
			return "It turns into a struggle in the narrow aisle before you get them out. Health -30, mood -20."})
	add_choice({"label":"Flee outside until dawn","pct":-1,"win":func():
		remove_passenger()
		h.health = maxi(0,h.health-10)
		change_mood(-12)
		energy_debt += 1
		return "You wait in the cold by the road. By morning the camper is empty. Health -10, mood -12, 1 less energy tomorrow."})

# ---------- Overnight bookkeeping ----------

# Called by the sleep sequence once the night has passed. Returns the morning text.
func need_word(v: int, kind: String) -> String:
	if kind == "food":
		if v >= 75: return "Full"
		if v >= 45: return "Fed"
		if v >= 25: return "Hungry"
		if v > 0: return "Very hungry"
		return "Starving"
	if v >= 75: return "Quenched"
	if v >= 45: return "Fine"
	if v >= 25: return "Thirsty"
	if v > 0: return "Parched"
	return "Dehydrated"

func health_word() -> String:
	if h.health >= 75: return "Healthy"
	if h.health >= 45: return "Bruised"
	if h.health >= 25: return "Hurt"
	return "Badly hurt"

func feed(points: int) -> int:
	var before := satiety
	satiety = clampi(satiety+points,0,100)
	h.update_status()
	return satiety-before

func hydrate(points: int) -> int:
	var before := hydration
	hydration = clampi(hydration+points,0,100)
	h.update_status()
	return hydration-before

# Called every time the player spends energy on something.
func on_action(extra_thirst: int = 0) -> void:
	satiety = maxi(0,satiety-ACTION_HUNGER)
	hydration = maxi(0,hydration-ACTION_THIRST-extra_thirst)

func damage(points: int) -> void:
	h.health = clampi(h.health-points,0,100)
	h.update_status()

# Energy for a new day, built from the body's state.
func morning_energy(lines: Array) -> int:
	var e := 3
	var good: bool = satiety >= 60 and hydration >= 60 and h.health >= 60 and mood >= 55 and energy_debt == 0
	if good:
		e += 1
		lines.append("You slept well, fed and rested: 4 energy today.")
	if satiety < 25:
		e -= 1
		lines.append("Hunger drags at you (-1 energy).")
	if hydration < 25:
		e -= 1
		lines.append("Your head pounds from thirst (-1 energy).")
	if h.health < 30:
		e -= 1
		lines.append("Your injuries slow you down (-1 energy).")
	if mood < 25:
		e -= 1
		lines.append("Your mood is so low it's hard to start (-1 energy).")
	if energy_debt > 0:
		e -= energy_debt
		lines.append("The night kept you awake (-%d energy)." % energy_debt)
	return clampi(e,1,4)

func overnight() -> String:
	var lines := []
	var harm := 0
	var heal := 0
	satiety = maxi(0,satiety-NIGHT_HUNGER)
	hydration = maxi(0,hydration-NIGHT_THIRST)
	if satiety == 0:
		harm += 12
		change_mood(-8)
		lines.append("You're starving. Health -12.")
	elif satiety < 25:
		change_mood(-3)
		lines.append("You went to bed hungry.")
	if hydration == 0:
		harm += 18
		change_mood(-8)
		lines.append("You're dehydrated. Health -18.")
	elif hydration < 25:
		change_mood(-3)
		lines.append("Your mouth is dry when you wake.")
	if satiety >= 45 and hydration >= 45 and energy_debt == 0:
		heal = 8 if h.stage.lantern_light.visible or mood >= 60 else 5
	if h.stage.lantern_light.visible: change_mood(3)
	if stove_day == h.day:
		change_mood(2)
		if heal > 0: heal += 3
		lines.append("The stove kept the cold out.")
		h.set_stove(false)
	if not passenger.is_empty(): overnight_passenger(lines)
	else:
		change_mood(-3)
	if h.has_cat and mood < 35 and roll(50):
		change_mood(4)
		lines.append("The cat slept on your chest. Mood +4.")
	if mood == 0:
		harm += 6
		lines.append("You struggle to find a reason to get up.")
	if harm == 0 and heal > 0 and h.health < 100:
		var healed: int = mini(heal,100-h.health)
		h.health += healed
		lines.append("Rest heals you. Health +%d." % healed)
	h.health = maxi(0,h.health-harm)
	h.energy = morning_energy(lines)
	energy_debt = 0
	noise = 0
	if has_trait("trapper") and roll(30):
		give("food",1)
		lines.append("Bent caught a hare in his snare. Food +1.")
	tonight = pick_tonight()
	if passenger.is_empty() and visitor.is_empty() and roll(25):
		visitor = new_visitor()
		lines.append("Someone is waiting outside the door.")
	h.update_status()
	var status_line := "Morning. %s, %s." % [need_word(satiety,"food"),need_word(hydration,"water").to_lower()]
	if not passenger.is_empty(): status_line += " %s ate from the fridge." % passenger.name
	lines.push_front(status_line)
	return " ".join(lines)

func overnight_passenger(lines: Array) -> void:
	var p := passenger
	var portions := 2 if has_weakness("hungry") else 1
	var drink := 2 if has_weakness("frail") else 1
	if h.food >= portions:
		give("food",-portions)
		p.trust = clampi(p.trust+3,0,100)
	else:
		trust_change(-15)
		lines.append("%s didn't get enough food. Trust -%d." % [p.name,30 if has_weakness("impatient") else 15])
	if h.water >= drink: give("water",-drink)
	else:
		trust_change(-10)
		lines.append("%s is thirsty." % p.name)
	if has_trait("optimist"): change_mood(4)
	if has_weakness("worrier"): change_mood(-2)
	if p.bitten:
		p.infection += 1
		if p.infection == 1: lines.append("%s is sweating and says it's just a cold." % p.name)
		elif p.infection >= 2: lines.append("%s is grey and shaking. Something is very wrong." % p.name)
	elif has_weakness("cough"):
		lines.append("%s was coughing again last night." % p.name)
	if p.trust < 10:
		var stolen := ""
		if roll(40):
			for id in ["batteries","tape","medicine","food"]:
				if amount(id) > 0:
					give(id,-1)
					stolen = " and took the %s" % ITEM_NAMES[id]
					break
		lines.append("%s left during the night%s." % [p.name,stolen])
		remove_passenger()
		change_mood(-6)
	elif p.trust < 25:
		lines.append("%s seems distant and talks about making it alone." % p.name)

func trust_change(delta: int) -> void:
	if passenger.is_empty(): return
	if delta < 0 and has_weakness("impatient"): delta *= 2
	passenger.trust = clampi(passenger.trust+delta,0,100)

# ---------- Visitors and passenger ----------

func new_visitor() -> Dictionary:
	var pool := []
	for i in ROSTER.size():
		if i not in seen: pool.append(i)
	if pool.is_empty():
		seen.clear()
		for i in ROSTER.size(): pool.append(i)
	var index: int = pool[h.rng.randi_range(0,pool.size()-1)]
	seen.append(index)
	var v: Dictionary = ROSTER[index].duplicate()
	v.bitten = h.rng.randf() < 0.3
	v.asked_who = false
	v.asked_bite = false
	v.looked = false
	v.clue = false
	return v

func visitor_texture(v: Dictionary) -> Texture2D:
	return h.stage.load_picture(v.sprite)

func open_door_view() -> void:
	var figure: TextureRect = h.peephole_picture.get_node("Visitor")
	var tint := Color(0.62,0.66,0.72) if h.night else Color.WHITE
	h.peephole_picture.get_node("Background").modulate = tint
	figure.modulate = tint
	if visitor.is_empty():
		figure.texture = null
		h.stage.hide_visitor_dialogue()
		h.message.text = "No one is outside. Just the wind in the trees."
		h.button("Back [Esc]",h.close_detail,h.choices)
		return
	figure.texture = visitor_texture(visitor)
	var speaker: String = visitor.name if visitor.asked_who else "Stranger"
	h.stage.show_visitor_dialogue(speaker,visitor.intro)
	door_buttons()

func door_buttons() -> void:
	h.clear_choices()
	var v := visitor
	var who: Button = h.button("Who are you?",func(): ask_who(),h.choices)
	who.disabled = v.asked_who
	var bite: Button = h.button("Have you been bitten?",func(): ask_bite(),h.choices)
	bite.disabled = v.asked_bite
	var look: Button = h.button("Look closer",func(): look_closer(),h.choices)
	look.disabled = v.looked
	var invite: Button = h.button("Let in",func(): invite(),h.choices)
	invite.disabled = not passenger.is_empty()
	if invite.disabled: invite.tooltip_text = "There's only room for one passenger."
	h.button("Turn away",func(): refuse(),h.choices)
	h.button("Back [Esc]",h.close_detail,h.choices)
	var info := "The door is locked. Ask, look closer, or decide."
	if not passenger.is_empty(): info += " You already have a passenger."
	h.message.text = info

func ask_who() -> void:
	visitor.asked_who = true
	h.stage.show_visitor_dialogue(visitor.name,visitor.story)
	h.message.text = "%s · %s" % [visitor.name,visitor.trait_text]
	door_buttons()
	h.message.text = "%s · %s" % [visitor.name,visitor.trait_text]

func ask_bite() -> void:
	visitor.asked_bite = true
	var speaker: String = visitor.name if visitor.asked_who else "Stranger"
	var line := "No. You can see my hands if you want."
	var note := "The answer comes quickly and calmly."
	if visitor.bitten:
		if roll(int(visitor.honest*60)):
			line = "... Yes. On my forearm. It's not deep, I promise."
			note = "A confession. A bite gets worse over a couple of nights."
			visitor.clue = true
		else:
			line = "No! No, of course not."
			if roll(50):
				note = "The voice cracks, and their eyes dart away."
				visitor.clue = true
			else: note = "The answer comes quickly."
	h.stage.show_visitor_dialogue(speaker,line)
	door_buttons()
	h.message.text = note

func look_closer() -> void:
	visitor.looked = true
	var find_pct := 65
	if h.night: find_pct = 30 if not h.flashlight.visible else 80
	if has_trait("nurse"): find_pct += 20
	var note := ""
	if visitor.bitten and roll(find_pct):
		visitor.clue = true
		note = "Under the sleeve you glimpse a dark, wet bandage. It could be a bite."
	elif visitor.bitten:
		note = "You can't make out anything clearly%s." % (" in the dark. With the flashlight on you'd see more" if h.night and not h.flashlight.visible else "")
	else:
		note = "The clothes are dirty, but hands and neck look clean."
	door_buttons()
	h.message.text = note + "  (Chance to spot a bite: %d%%)" % clampi(find_pct,0,100)

func invite() -> void:
	if not passenger.is_empty(): return
	passenger = visitor.duplicate()
	passenger.trust = 50 if not visitor.clue else 40
	passenger.infection = 0
	visitor = {}
	set_seat()
	change_mood(6)
	var name: String = passenger.name
	var text := "You open the door and let %s in. %s Mood +6." % [name,passenger.trait_text]
	finish_door(text)

func refuse() -> void:
	var name: String = visitor.name if visitor.asked_who else "The stranger"
	var text := "%s walks back into the dark." % name if h.night else "%s walks on down the road." % name
	if visitor.clue:
		text += " You think it was the right call."
	else:
		change_mood(-3)
		text += " You feel guilty. Mood -3."
	if roll(15):
		give("food",1)
		text += " Later you find a tin left by the door. Food +1."
	visitor = {}
	finish_door(text)

func finish_door(text: String) -> void:
	h.close_detail()
	h.message.text = text
	if current_event == "banken":
		h.event_active = true
		show_result(text)

func set_seat() -> void:
	var seat: Sprite3D = h.companion.get_child(0)
	var area: Node3D
	for a in h.interactables:
		if a.get_meta("label","") == "Passenger": area = a
	if passenger.is_empty():
		h.companion.visible = false
		if area != null: area.visible = false
		return
	var full := visitor_texture(passenger)
	if full != null:
		var img := full.get_image()
		var crop := img.get_region(Rect2i(0,0,img.get_width(),int(img.get_height()*0.56)))
		seat.texture = ImageTexture.create_from_image(crop)
		seat.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		# Head to hips of an adult is ~0.9 m; the cabin is ~1.3x real scale.
		var tall := 1.22
		seat.pixel_size = tall / crop.get_height()
		seat.position.y = -0.06 + tall*0.5
	h.companion.visible = true
	if area != null: area.visible = true

func remove_passenger() -> void:
	passenger = {}
	set_seat()

func passenger_menu() -> void:
	if passenger.is_empty(): return
	var p := passenger
	h.clear_choices()
	var mood_line := "trusts you" if p.trust >= 70 else ("is wary" if p.trust >= 35 else "is suspicious")
	h.message.text = "%s %s (trust %d). %s" % [p.name,mood_line,p.trust,p.trait_text]
	var talk: Button = h.button("Talk",func(): talk_to(),h.choices)
	talk.disabled = talk_day == h.day
	h.button("Check for bites · 1 energy",func(): inspect_passenger(),h.choices)
	h.button("Ask them to leave",func(): ask_to_leave(),h.choices)
	if h.detail_mode == "passenger": h.button("Back [Esc]",h.close_detail,h.choices)
	else: h.button("Close",h.clear_choices,h.choices)

func talk_to() -> void:
	talk_day = h.day
	trust_change(4)
	change_mood(2)
	var p := passenger
	var line: String = p.story
	if p.bitten and p.infection >= 1: line = "I'm fine. It's just a fever. Stop looking at me like that."
	h.clear_choices()
	h.message.text = "%s: \"%s\" Trust +4, mood +2." % [p.name,line]

func inspect_passenger() -> void:
	if not h.spend_energy(): return
	var p := passenger
	h.clear_choices()
	var pct: int = chance(75,[[h.flashlight.visible,10,"the flashlight is on"],[p.infection >= 1,15,"the symptoms are obvious"]]).pct
	if p.bitten and roll(pct):
		show_card("A bite","You find a half-healed bite on %s's forearm. (Chance to find it: %d%%)" % [p.name,pct])
		var cure := chance(55 - p.infection*20,[[has_trait("nurse"),20,"Asha knows what she's doing"],[has_trait("pharmacist"),15,"Inger gets the dose right"]])
		add_choice({"label":"Give medicine","cost":{"medicine":1},"pct":cure.pct,"reasons":cure.reasons,
			"win":func():
				p.bitten = false
				p.infection = 0
				trust_change(15)
				return "The fever drops over the next hours. %s looks you in the eye and thanks you. Trust +15." % p.name,
			"lose":func(): return "The medicine doesn't help. The wound is still dark and hot."})
		add_choice({"label":"Ask them to leave","win":func():
			var name: String = p.name
			remove_passenger()
			change_mood(-8)
			return "%s leaves without a word. Mood -8." % name})
		add_choice({"label":"Leave it for now","sleep":true,"win":func(): return "You say nothing. But you keep watch."})
		return
	trust_change(-6)
	h.message.text = "You find no bite%s. %s takes it badly. Trust -6. (Chance to find a bite: %d%%)" % [" you're sure of" if p.bitten else "",p.name,pct]

func ask_to_leave() -> void:
	var name: String = passenger.name
	remove_passenger()
	change_mood(-5)
	h.clear_choices()
	h.message.text = "%s gathers their things and leaves. Mood -5." % name

# ---------- Daytime item uses ----------

func pet_cat() -> void:
	if cat_day == h.day:
		h.message.text = "The cat has had enough attention for today."
		return
	cat_day = h.day
	change_mood(6)
	h.message.text = "The cat purrs in your lap for a while. Mood +6."

func listen_radio() -> void:
	if radio_day == h.day:
		h.message.text = "The radio only hisses. Try again tomorrow."
		return
	radio_day = h.day
	change_mood(3)
	if roll(65) and RADIO_HINTS.has(tonight):
		h.message.text = "Radio: \"%s\" Mood +3." % RADIO_HINTS[tonight]
	else:
		h.message.text = "Radio: only static and a fragment of an old song. Mood +3."

func cook_meal() -> void:
	h.clear_choices()
	if meal_day == h.day:
		h.message.text = "You've already cooked today."
		return
	var cost := {"food":1,"water":1,"matches":1}
	if not can_pay(cost):
		h.message.text = "A hot meal needs 1 food, 1 litre of water and matches. You have %d boxes of matches." % matches
		if h.detail_mode == "kitchen": h.button("Back [Esc]",h.close_detail,h.choices)
		return
	pay(cost)
	meal_day = h.day
	change_mood(12)
	h.health = mini(100,h.health+5)
	feed(50)
	hydrate(10)
	var extra := ""
	if not passenger.is_empty():
		trust_change(6)
		extra = " %s eats with you. Trust +6." % passenger.name
	h.update_status()
	h.message.text = "The pot simmers and the camper smells of soup. Hunger filled, mood +12, health +5.%s" % extra
	if h.detail_mode == "kitchen": h.button("Back [Esc]",h.close_detail,h.choices)

func stove_menu() -> void:
	h.clear_choices()
	if stove_day == h.day:
		h.message.text = "The little stove ticks as it heats. It will keep the cold out tonight."
	else:
		h.message.text = "A small wood stove with a pile of dry branches. One match lights it: mood +8 now, and a warmer, better night's rest. Matches: %d." % matches
	h.button("Light the stove",func(): light_stove(),h.choices).disabled = stove_day == h.day or matches <= 0
	if h.detail_mode == "stove": h.button("Back [Esc]",h.close_detail,h.choices)
	else: h.button("Close",h.clear_choices,h.choices)

func light_stove() -> void:
	give("matches",-1)
	stove_day = h.day
	change_mood(8)
	h.set_stove(true)
	h.update_status()
	h.clear_choices()
	h.message.text = "The kindling catches. Orange light flickers across the floor. Mood +8."
	if h.detail_mode == "stove": h.button("Back [Esc]",h.close_detail,h.choices)

func pot_menu() -> void:
	h.clear_choices()
	h.message.text = "The pot. A hot meal costs 1 food, 1 litre of water and matches (%d left), and lifts mood and health." % matches
	h.button("Cook a hot meal",func(): cook_meal(),h.choices).disabled = meal_day == h.day or not can_pay({"food":1,"water":1,"matches":1})
	if h.detail_mode == "kitchen": h.button("Back [Esc]",h.close_detail,h.choices)
	else: h.button("Close",h.clear_choices,h.choices)

func medicine_menu() -> void:
	h.clear_choices()
	h.message.text = "%d bottles of medicine. Medicine can stop a bite if caught in time, or restore 20 health." % medicine
	var b: Button = h.button("Take a pill · +20 health",func():
		give("medicine",-1)
		h.health = mini(100,h.health+20)
		h.update_status()
		h.clear_choices()
		h.message.text = "The pain eases. Health +20.",h.choices)
	b.disabled = medicine <= 0 or h.health >= 100
	h.button("Back [Esc]",h.close_detail,h.choices)

func bandage_heal() -> int:
	var heal := 17
	if has_trait("nurse"): heal += 13
	if has_trait("pharmacist"): heal += 8
	return heal

# ---------- Stop search (loot tables) ----------

func search(which: int) -> String:
	var lines := []
	hydration = maxi(0,hydration-4)
	var noise_pct := 0
	match which:
		0:
			var r: float = h.rng.randf()
			var n := 1 if r < 0.2 else (2 if r < 0.7 else 3)
			if h.dog_search_bonus:
				n += 1
				h.dog_search_bonus = false
				lines.append("The dog sniffs out an extra portion.")
			if has_trait("trapper"): n += 1
			var got := give("food",n)
			lines.push_front("You put %d portions of food in the fridge." % got)
			if roll(30): lines.append("Matches +%d." % give("matches",1))
			if roll(12 + (15 if has_trait("pharmacist") else 0)): lines.append("A bottle of medicine behind the counter! Medicine +%d." % give("medicine",1))
			noise_pct = 30
		1:
			var liters: int = h.rng.randi_range(3,5) + (2 if has_trait("scout") else 0)
			var got := give("water",liters)
			lines.append("You fill %d litres into the water jug." % got)
			if roll(20):
				h.health = maxi(1,h.health-4)
				lines.append("The water tastes of rust. Health -4.")
			noise_pct = 15
		2:
			var table := [["tape",70],["bandages",60],["batteries",40],["dog_food",35],["blankets",25],["medicine",20 + (25 if has_trait("pharmacist") else 0)]]
			var found := []
			for entry in table:
				if roll(entry[1]) and give(entry[0],1) > 0: found.append(ITEM_NAMES[entry[0]])
			lines.append("Found: " + (", ".join(found) if not found.is_empty() else "nothing useful") + ".")
			if h.tools_packed and h.tool_charges > 0:
				h.tool_charges -= 1
				h.tools_packed = false
				lines.append("You get the door open with the packed tools.")
			elif has_trait("mechanic"):
				lines.append("Sofie gets the door open without breaking more glass.")
			elif roll(35):
				var injury := mini(8,h.health-1)
				h.health -= injury
				lines.append("You cut yourself on the glass. Health -%d." % injury)
			noise_pct = 45
	if has_weakness("loud"): noise_pct += 20
	if roll(noise_pct):
		noise += 1
		lines.append("That was loud. Something may have heard you. (Chance %d%%)" % noise_pct)
	if passenger.is_empty() and visitor.is_empty() and roll(30):
		visitor = new_visitor()
		lines.append("Someone saw you and follows you back to the camper.")
	h.update_status()
	return " ".join(lines)

func end_run(reason: String) -> void:
	game_over = true
	h.event_active = true
	current_event = ""
	show_card("The journey is over","%s\n\nYou lasted %d days." % [reason,h.day])
	var b := Button.new()
	b.text = "Try again"
	b.pressed.connect(func(): h.get_tree().reload_current_scene())
	card_choices.add_child(b)
