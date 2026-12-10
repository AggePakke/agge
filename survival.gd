extends RefCounted
# Still Here v16 survival rules.
# One place for mood, the item pipeline, chance rolls, door visitors,
# the single passenger (trust, traits, hidden bites) and night events.
# Every chance shown to the player is computed by chance() so the
# number on the button and the actual roll always agree.

const ROSTER := [
	{"id":"asha","name":"Asha","sprite":"passenger_asha",
	 "intro":"Hallo? Jeg er sygeplejerske. Jeg har ikke spist siden i går.",
	 "story":"Jeg arbejdede på skadestuen i Viborg, til der ikke var mere strøm. Siden har jeg gået langs landevejen.",
	 "trait":"nurse","trait_text":"Sygeplejerske: forbindinger heler mere, og hun er bedre til at behandle bid.",
	 "weak":"worrier","weak_text":"Bekymrer sig: humøret falder lidt hver nat.","honest":0.85},
	{"id":"bent","name":"Bent","sprite":"passenger_beanie",
	 "intro":"Godaften. Jeg kan sætte snarer og rense fisk, hvis I har brug for det.",
	 "story":"Jeg boede i et sommerhus ved fjorden. Jeg har klaret mig på det, jeg kunne fange.",
	 "trait":"trapper","trait_text":"Fanger: finder ekstra mad ved stop og kan fange noget om morgenen.",
	 "weak":"hungry","weak_text":"Stor appetit: spiser to portioner om natten.","honest":0.6},
	{"id":"sofie","name":"Sofie","sprite":"passenger_braids",
	 "intro":"Jeg hørte motoren. Den lyder, som om der sidder noget løst i remskiven.",
	 "story":"Jeg var lærling på et værksted i Skive. Jeg kan lappe næsten alt med tape og ståltråd.",
	 "trait":"mechanic","trait_text":"Mekaniker: tape holder altid, og redningsskabe åbnes uden glasskår.",
	 "weak":"impatient","weak_text":"Utålmodig: mister tillid dobbelt så hurtigt.","honest":0.75},
	{"id":"karsten","name":"Karsten","sprite":"passenger_burgundy",
	 "intro":"Bare rolig. Jeg har stået vagt før. Jeg vil bare ind fra mørket.",
	 "story":"Jeg var vagt på et lager i Holstebro. Til sidst var der ikke mere at passe på.",
	 "trait":"guard","trait_text":"Vagt: bedre chancer mod trusler om natten.",
	 "weak":"temper","weak_text":"Kort lunte: skænderier opstår oftere.","honest":0.55},
	{"id":"jun","name":"Jun","sprite":"passenger_jun",
	 "intro":"Undskyld. Jeg har ikke set andre i tre dage. Må jeg tale med dig?",
	 "story":"Jeg var spejderleder. Jeg ved, hvor der er vand, og hvordan man er stille.",
	 "trait":"scout","trait_text":"Spejder: mere vand fra tanke og bedre til at være stille om natten.",
	 "weak":"cough","weak_text":"Hoster: en gammel forkølelse, der kan ligne noget værre.","honest":0.9},
	{"id":"mira","name":"Mira","sprite":"passenger_mira",
	 "intro":"Hej! Jeg så lyset. Er der plads til en mere? Jeg fylder ikke meget.",
	 "story":"Jeg kom fra rastepladsen. Vi var en hel gruppe, men de andre gik nordpå.",
	 "trait":"optimist","trait_text":"Optimist: humøret stiger hver nat.",
	 "weak":"loud","weak_text":"Snakker højt: søgninger larmer oftere.","honest":0.7},
	{"id":"henning","name":"Henning","sprite":"passenger_older_man",
	 "intro":"Jeg er for gammel til at sove i en grøft. Har du plads på gulvet?",
	 "story":"Jeg havde en gård ved Karup. Jeg ved, hvordan man holder varmen og samler regnvand.",
	 "trait":"farmer","trait_text":"Landmand: ingen kuldeskade ved utætheder og mere vand fra regn.",
	 "weak":"frail","weak_text":"Skrøbelig: drikker to liter om natten.","honest":0.8},
	{"id":"inger","name":"Inger","sprite":"passenger_older_woman",
	 "intro":"Jeg har piller i tasken. Jeg deler gerne, hvis jeg kan komme i ly.",
	 "story":"Jeg var apoteker i fyrre år. Jeg kan se, hvilke piller der stadig er gode.",
	 "trait":"pharmacist","trait_text":"Apoteker: finder oftere medicin, og forbindinger heler mere.",
	 "weak":"knees","weak_text":"Dårlige knæ: hjælper ikke med at barrikadere.","honest":0.85},
]

const EVENT_TITLES := {
	"regn":"Regn på taget","laek":"Taglugen lækker","vandrere":"Noget ved døren",
	"dyr":"Rumsteren udenfor","stille":"En stille nat","banken":"Det banker på",
	"skaenderi":"Et skænderi","forvandling":"Passageren har forandret sig"
}
const RADIO_HINTS := {
	"regn":"... byger over Midtjylland i nat ... sæt noget ud til vandet ...",
	"laek":"... kraftig blæst og regn ... tjek tage og luger ...",
	"vandrere":"... grupper bevæger sig langs landevejene efter mørkets frembrud ... sluk lyset ...",
	"dyr":"... vildt søger mod bebyggelser ... lad ikke mad stå ude ...",
	"stille":"... en rolig nat ventes ... klart vejr ...",
	"banken":"... overlevende søger ly ... vær forsigtig med, hvem I lukker ind ..."
}

var h
var mood := 60
var medicine := 1
var matches := 2
var noise := 0
var tonight := ""
var dog_fed_day := -1
var cat_day := -1
var radio_day := -1
var meal_day := -1
var talk_day := -1
var energy_debt := 0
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
	"food":"mad","water":"liter vand","tape":"tape","bandages":"forbinding","batteries":"batterier",
	"dog_food":"hundefoder","blankets":"nødtæppe","medicine":"medicin","matches":"tændstikker","flashlight":"lommelygte"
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
	if mood >= 75: return "Håbefuld"
	if mood >= 50: return "Rolig"
	if mood >= 25: return "Anspændt"
	return "Opgivende"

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
	all_mods.append([mood >= 75,5,"godt humør"])
	all_mods.append([mood < 25,-10,"dårligt humør"])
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
	var prefix := "Spanden" if label == "Spand" else "Gryden"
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
	var roll_text := "" if pct < 0 else ("" if success else "Uheld. ")
	var result = await callback.call()
	if result == null: return
	h.update_status()
	if h.health <= 0:
		end_run(str(result))
		return
	show_result(roll_text + str(result))

func show_result(text: String) -> void:
	show_card(EVENT_TITLES.get(current_event,"Natten"),text)
	sleep_pill.text = "Sov videre" if current_event != "" else "Fortsæt"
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
		h.message.text = "Larmen fra i dag har trukket noget til."
	if event == "laek" and h.day == 1: event = "regn"
	current_event = event
	h.event_active = true
	if not h.night: h.toggle_night()
	h.message.text = "Larmen fra i dag har trukket noget til." if event == "vandrere" and tonight != "vandrere" else ""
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
	return roll(100 if dog_ready() else 40)

func night_rain() -> void:
	h.play_rain()
	var farmer := 1 if has_trait("farmer") else 0
	show_card("Regn på taget","Regnen trommer mod taget. Hvis du stiller noget ud, kan du samle vand til dunken. Du kan også klikke på spanden eller gryden.")
	var bucket := chance(80,[[has_trait("farmer"),10,"Henning ved, hvor den skal stå"]])
	add_choice({"label":"Spanden ud","pct":bucket.pct,"reasons":bucket.reasons,
		"win":func(): return await rain_collect("Spand",4+farmer,false),
		"lose":func(): return await rain_collect("Spand",4+farmer,true)})
	add_choice({"label":"Gryden ud","hint":"%d liter" % (2+farmer),
		"win":func(): return await rain_collect("Gryde",2+farmer,false)})
	add_choice({"label":"Bliv indenfor og sov videre","sleep":true,"win":func():
		change_mood(2)
		return "Du bliver i varmen og lytter til regnen. Humør +2."})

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
	if tipped: return "Vinden vælter spanden. Du redder kun %d liter." % got
	return "Du fylder %d liter regnvand på dunken." % got

func night_leak() -> void:
	h.stage.show_leak()
	h.play_rain()
	show_card("Taglugen lækker","Vand drypper fra taglugen ned i tæppet. Kulden trækker ind. Uden hjælp mister du helbred og humør.")
	var tape := chance(75,[[has_trait("mechanic"),25,"Sofie tætner den"]])
	add_choice({"label":"Tape lugen","cost":{"tape":1},"pct":tape.pct,"reasons":tape.reasons,
		"win":func(): return await leak_fix(true,true),"lose":func(): return await leak_fix(true,false)})
	add_choice({"label":"Nødtæppet","cost":{"blankets":1},"win":func():
		h.animation_busy = true
		hide_card()
		await h.stage.cue_leak(false)
		h.animation_busy = false
		return "Nødtæppet holder varmen. Du sover tørt nok."})
	add_choice({"label":"Bid tænderne sammen og sov","sleep":true,"win":func(): return await leak_fix(false,false)})

func leak_fix(taped: bool, held: bool) -> String:
	h.animation_busy = true
	hide_card()
	await h.stage.cue_leak(taped)
	h.animation_busy = false
	if taped and held: return "Tapen holder. Du lukker lugen og lytter efter den næste dråbe."
	if has_trait("farmer"):
		change_mood(-3)
		return "Henning lægger sin frakke over jer begge. I klarer kulden. Humør -3."
	h.health = maxi(0,h.health-7)
	change_mood(-8)
	return ("Tapen slipper i vandet. " if taped else "") + "Kulden holder dig vågen. Helbred -7, humør -8."

func night_walkers(warned: bool) -> void:
	h.play_door_rattle()
	var lit: bool = h.stage.lantern_light.visible
	var intro := "Hunden knurrer lavt mod døren, et øjeblik før lyden kommer. " if warned else "Uden varsel skraber noget mod døren. "
	intro += "Skridt. Mere end ét sæt. Noget kradser langs pladen."
	if lit: intro += " Lanternen lyser stadig op bag gardinerne."
	show_card("Noget ved døren",intro)
	var helper := not passenger.is_empty()
	var quiet := chance(55,[[warned,15,"hunden advarede"],[lit,-20,"lanternen er tændt"],[has_trait("scout"),10,"Jun er god til at være stille"],[has_trait("guard"),10,"Karsten holder vagt"],[has_weakness("loud"),-10,"Mira hvisker for højt"]])
	add_choice({"label":"Sluk lyset og vær stille","sleep":true,"pct":quiet.pct,"reasons":quiet.reasons,
		"win":func():
			h.stage.set_lantern(false)
			change_mood(-3)
			return "Du slukker alt. Skridtene stopper, venter og fortsætter forbi. Humør -3.",
		"lose":func():
			h.stage.set_lantern(false)
			return walkers_break_in()})
	var bar := chance(80,[[warned,10,"hunden gav dig tid"],[has_trait("mechanic"),10,"Sofie forstærker"],[has_trait("guard"),10,"Karsten holder igen"],[has_weakness("knees"),-10,"Inger kan ikke hjælpe"],[helper and not has_weakness("knees"),5,"I er to om det"]])
	add_choice({"label":"Barrikadér","cost":{"tape":1},"pct":bar.pct,"reasons":bar.reasons,
		"win":func():
			change_mood(-2)
			return "Du taper låsen fast og presser kassen mod døren. Den rykker, men holder. Humør -2.",
		"lose":func(): return walkers_break_in()})
	add_choice({"label":"Kør væk","hint":"Koster 1 energi i morgen","pct":-1,"win":func():
		energy_debt += 1
		change_mood(-4)
		noise = 0
		return "Motoren brøler. Du kører i mørket, til skridtene er langt væk. I morgen har du 1 energi mindre. Humør -4."})

func walkers_break_in() -> String:
	var dmg: int = h.rng.randi_range(12,22)
	h.health = maxi(0,h.health-dmg)
	change_mood(-12)
	var lost := give("water",-h.rng.randi_range(1,3))
	var extra := ""
	if not passenger.is_empty() and roll(35):
		passenger.trust = clampi(passenger.trust-10,0,100)
		extra = " %s er rystet og giver dig skylden." % passenger.name
	return "Døren giver sig. Du skubber og slår, til de trækker sig. Helbred -%d, humør -12, og dunken mistede %d liter.%s" % [dmg,-lost,extra]

func night_animal(warned: bool) -> void:
	show_card("Rumsteren udenfor",("Hunden står allerede ved døren og knurrer. " if warned else "") + "Noget roder ved spanden og kasserne udenfor. Det lyder som et stort dyr.")
	var light := chance(70,[[warned,10,"hunden gør ad det"]])
	add_choice({"label":"Lommelygten","cost":{"flashlight":1},"pct":light.pct,"reasons":light.reasons,
		"win":func():
			if roll(35):
				give("food",1)
				return "Lyset skræmmer en ræv væk. Den har tabt en død due ved trappen. Mad +1."
			return "Lyset skræmmer en grævling væk. Den forsvinder ind mellem træerne.",
		"lose":func():
			give("food",-1)
			return "Dyret er ligeglad med lyset og river en pose mad med sig. Mad -1."})
	add_choice({"label":"Smid mad ud","cost":{"food":1},"win":func():
		return "Dyret tager maden og går. Resten af natten er stille."})
	var ignore := chance(60,[[warned,15,"hunden holder det på afstand"]])
	add_choice({"label":"Prøv at sove videre","sleep":true,"pct":ignore.pct,"reasons":ignore.reasons,
		"win":func(): return "Efter et stykke tid bliver der stille. Intet ser ud til at mangle.",
		"lose":func():
			var lost := give("water",-2)
			return "Om morgenen er spanden væltet, og dyret har bidt hul i en vandpose. Vand %d." % lost})

func night_quiet() -> void:
	var lit: bool = h.stage.lantern_light.visible
	var gain := 6 + (4 if lit else 0) + (4 if not passenger.is_empty() else 0)
	var body := "Ingen lyde udenfor. Katten kryber op ved siden af dig og spinder."
	if lit: body += " Lanternen giver et varmt skær."
	if not passenger.is_empty(): body += " %s fortæller om dengang før." % passenger.name
	show_card("En stille nat",body)
	add_choice({"label":"Sov videre","sleep":true,"win":func():
		change_mood(gain)
		return "Du sover bedre end i lang tid. Humør +%d." % gain})

func night_knock(warned: bool) -> void:
	if visitor.is_empty(): visitor = new_visitor()
	show_card("Det banker på",("Hunden logrer usikkert ved døren. " if warned else "") + "Tre forsigtige slag på døren. En stemme spørger, om der er nogen hjemme.")
	add_choice({"label":"Kig ud","win":func():
		hide_card()
		h.event_active = false
		h.open_peephole()
		return null})
	add_choice({"label":"Lad som om ingen er hjemme","sleep":true,"win":func():
		visitor = {}
		change_mood(-2)
		return "Efter lidt tid går skridtene væk. Du ved ikke, hvem det var. Humør -2."})

func night_argument() -> void:
	var p := passenger
	show_card("Et skænderi","%s er vred: \"Du bestemmer alt herinde. Jeg får ikke nok at spise.\" Tilliden er lav (%d)." % [p.name,p.trust])
	add_choice({"label":"Del ekstra mad","cost":{"food":1},"win":func():
		p.trust = clampi(p.trust+15,0,100)
		return "%s tager imod maden og falder til ro. Tillid +15." % p.name})
	var talk := chance(55,[[mood >= 50,10,"du er selv rolig"]])
	add_choice({"label":"Tal dem til ro","pct":talk.pct,"reasons":talk.reasons,
		"win":func():
			p.trust = clampi(p.trust+8,0,100)
			return "I får talt ud. %s nikker til sidst. Tillid +8." % p.name,
		"lose":func():
			trust_change(-10)
			change_mood(-5)
			return "Det ender i råb. %s vender ryggen til. Tillid -10, humør -5." % p.name})
	add_choice({"label":"Bed dem gå","win":func():
		var name: String = p.name
		remove_passenger()
		change_mood(-6)
		return "%s pakker sine ting og går ud i mørket. Humør -6." % name})

func night_turned(warned: bool) -> void:
	var p := passenger
	show_card("Passageren har forandret sig",("Hunden gør pludselig ad %s. " % p.name if warned else "") + "%s trækker vejret tungt, og huden er grå. Øjnene følger dig uden at blinke. Biddet var der hele tiden." % p.name)
	var push := chance(50,[[warned,15,"hunden gav dig et forspring"],[h.flashlight.visible,5,"du kan se"]])
	add_choice({"label":"Skub %s ud af døren" % p.name,"pct":push.pct,"reasons":push.reasons,
		"win":func():
			remove_passenger()
			change_mood(-15)
			return "Du får skubbet dem ud og låst døren. Du hører dem banke længe. Humør -15.",
		"lose":func():
			remove_passenger()
			h.health = maxi(0,h.health-30)
			change_mood(-20)
			return "Det bliver et slagsmål i den smalle gang, før du får dem ud. Helbred -30, humør -20."})
	add_choice({"label":"Flygt ud til morgenen","pct":-1,"win":func():
		remove_passenger()
		h.health = maxi(0,h.health-10)
		change_mood(-12)
		energy_debt += 1
		return "Du venter i kulden ved vejen. Om morgenen er camperen tom. Helbred -10, humør -12, 1 energi mindre i morgen."})

# ---------- Overnight bookkeeping ----------

# Called by the sleep sequence once the night has passed. Returns the morning text.
func overnight() -> String:
	var lines := []
	var harm := 0
	if h.food > 0: give("food",-1)
	else:
		harm += 12
		change_mood(-8)
		lines.append("Du gik sulten i seng.")
	if h.water > 0: give("water",-1)
	else:
		harm += 20
		change_mood(-8)
		lines.append("Du har ikke drukket noget.")
	if h.stage.lantern_light.visible: change_mood(3)
	if not passenger.is_empty(): overnight_passenger(lines)
	else:
		change_mood(-3)
	if mood < 35 and roll(50):
		change_mood(4)
		lines.append("Katten sov på din mave. Humør +4.")
	if mood == 0:
		harm += 6
		lines.append("Du har svært ved at finde grunden til at stå op.")
	h.health = maxi(0,h.health-harm)
	if harm > 0: lines.append("Helbred -%d." % harm)
	h.energy = (2 if mood < 25 else 3) - energy_debt
	h.energy = maxi(h.energy,1)
	if energy_debt > 0: lines.append("Du er træt efter natten: %d energi i dag." % h.energy)
	elif mood < 25: lines.append("Dit humør er så lavt, at du kun har 2 energi i dag.")
	energy_debt = 0
	noise = 0
	if has_trait("trapper") and roll(30):
		give("food",1)
		lines.append("Bent har fanget en hare i sin snare. Mad +1.")
	tonight = pick_tonight()
	if passenger.is_empty() and visitor.is_empty() and roll(25):
		visitor = new_visitor()
		lines.append("Nogen står og venter uden for døren.")
	h.update_status()
	lines.push_front("Natten kostede %s." % ("1 mad og 1 liter vand for dig" + ("" if passenger.is_empty() else ", og %s spiste med" % passenger.name)))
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
		lines.append("%s fik ikke nok mad. Tillid -%d." % [p.name,30 if has_weakness("impatient") else 15])
	if h.water >= drink: give("water",-drink)
	else:
		trust_change(-10)
		lines.append("%s er tørstig." % p.name)
	if has_trait("optimist"): change_mood(4)
	if has_weakness("worrier"): change_mood(-2)
	if p.bitten:
		p.infection += 1
		if p.infection == 1: lines.append("%s sveder og siger, det bare er en forkølelse." % p.name)
		elif p.infection >= 2: lines.append("%s er grå i huden og ryster. Noget er meget galt." % p.name)
	elif has_weakness("cough"):
		lines.append("%s hoster igen i nat." % p.name)
	if p.trust < 10:
		var stolen := ""
		if roll(40):
			for id in ["batteries","tape","medicine","food"]:
				if amount(id) > 0:
					give(id,-1)
					stolen = " og tog %s med" % ITEM_NAMES[id]
					break
		lines.append("%s er gået i løbet af natten%s." % [p.name,stolen])
		remove_passenger()
		change_mood(-6)
	elif p.trust < 25:
		lines.append("%s virker fjern og taler om at klare sig alene." % p.name)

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
		h.message.text = "Der står ingen udenfor. Kun vinden i træerne."
		h.button("Tilbage [Esc]",h.close_detail,h.choices)
		return
	figure.texture = visitor_texture(visitor)
	var speaker: String = visitor.name if visitor.asked_who else "Fremmed"
	h.stage.show_visitor_dialogue(speaker,visitor.intro)
	door_buttons()

func door_buttons() -> void:
	h.clear_choices()
	var v := visitor
	var who: Button = h.button("Hvem er du?",func(): ask_who(),h.choices)
	who.disabled = v.asked_who
	var bite: Button = h.button("Er du blevet bidt?",func(): ask_bite(),h.choices)
	bite.disabled = v.asked_bite
	var look: Button = h.button("Se nærmere",func(): look_closer(),h.choices)
	look.disabled = v.looked
	var invite: Button = h.button("Luk ind",func(): invite(),h.choices)
	invite.disabled = not passenger.is_empty()
	if invite.disabled: invite.tooltip_text = "Der er kun plads til én passager."
	h.button("Afvis",func(): refuse(),h.choices)
	h.button("Tilbage [Esc]",h.close_detail,h.choices)
	var info := "Døren er låst. Du kan spørge, se nærmere eller beslutte dig."
	if not passenger.is_empty(): info += " Der er allerede en passager i camperen."
	h.message.text = info

func ask_who() -> void:
	visitor.asked_who = true
	h.stage.show_visitor_dialogue(visitor.name,visitor.story)
	h.message.text = "%s · %s" % [visitor.name,visitor.trait_text]
	door_buttons()
	h.message.text = "%s · %s" % [visitor.name,visitor.trait_text]

func ask_bite() -> void:
	visitor.asked_bite = true
	var speaker: String = visitor.name if visitor.asked_who else "Fremmed"
	var line := "Nej. Du kan se mine hænder, hvis du vil."
	var note := "Svaret kommer hurtigt og roligt."
	if visitor.bitten:
		if roll(int(visitor.honest*60)):
			line = "... Ja. På underarmen. Det er ikke dybt, jeg lover det."
			note = "En tilståelse. Et bid bliver værre i løbet af et par nætter."
			visitor.clue = true
		else:
			line = "Nej! Nej, selvfølgelig ikke."
			if roll(50):
				note = "Stemmen knækker, og blikket flakker væk."
				visitor.clue = true
			else: note = "Svaret kommer hurtigt."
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
		note = "Under ærmet skimter du en mørk, våd forbinding. Det kan være et bid."
	elif visitor.bitten:
		note = "Du kan ikke se noget tydeligt%s." % (" i mørket. Med tændt lommelygte ville du se mere" if h.night and not h.flashlight.visible else "")
	else:
		note = "Tøjet er beskidt, men hænder og hals ser rene ud."
	door_buttons()
	h.message.text = note + "  (Chance for at se et bid: %d%%)" % clampi(find_pct,0,100)

func invite() -> void:
	if not passenger.is_empty(): return
	passenger = visitor.duplicate()
	passenger.trust = 50 if not visitor.clue else 40
	passenger.infection = 0
	visitor = {}
	set_seat()
	change_mood(6)
	var name: String = passenger.name
	var text := "Du åbner døren og lukker %s ind. %s Humør +6." % [name,passenger.trait_text]
	finish_door(text)

func refuse() -> void:
	var name: String = visitor.name if visitor.asked_who else "Den fremmede"
	var text := "%s går tilbage ud i mørket." % name if h.night else "%s går videre ad vejen." % name
	if visitor.clue:
		text += " Du tror, det var det rigtige."
	else:
		change_mood(-3)
		text += " Du føler dig skyldig. Humør -3."
	if roll(15):
		give("food",1)
		text += " Senere finder du en dåse foran døren. Mad +1."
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
		if a.get_meta("label","") == "Passager": area = a
	if passenger.is_empty():
		h.companion.visible = false
		if area != null: area.visible = false
		return
	var full := visitor_texture(passenger)
	if full != null:
		var img := full.get_image()
		var crop := img.get_region(Rect2i(0,0,img.get_width(),int(img.get_height()*0.56)))
		seat.texture = ImageTexture.create_from_image(crop)
		seat.pixel_size = 0.95 / crop.get_height()
		seat.position.y = 0.95*0.5 + 0.06
	h.companion.visible = true
	if area != null: area.visible = true

func remove_passenger() -> void:
	passenger = {}
	set_seat()

func passenger_menu() -> void:
	if passenger.is_empty(): return
	var p := passenger
	h.clear_choices()
	var mood_line := "stoler på dig" if p.trust >= 70 else ("er afventende" if p.trust >= 35 else "er mistroisk")
	h.message.text = "%s %s (tillid %d). %s" % [p.name,mood_line,p.trust,p.trait_text]
	var talk: Button = h.button("Snak",func(): talk_to(),h.choices)
	talk.disabled = talk_day == h.day
	h.button("Undersøg for bid · 1 energi",func(): inspect_passenger(),h.choices)
	h.button("Bed dem gå",func(): ask_to_leave(),h.choices)
	h.button("Luk",h.clear_choices,h.choices)

func talk_to() -> void:
	talk_day = h.day
	trust_change(4)
	change_mood(2)
	var p := passenger
	var line: String = p.story
	if p.bitten and p.infection >= 1: line = "Jeg har det fint. Det er bare feber. Lad være med at kigge sådan på mig."
	h.clear_choices()
	h.message.text = "%s: \"%s\" Tillid +4, humør +2." % [p.name,line]

func inspect_passenger() -> void:
	if not h.spend_energy(): return
	var p := passenger
	h.clear_choices()
	var pct: int = chance(75,[[h.flashlight.visible,10,"lommelygten er tændt"],[p.infection >= 1,15,"symptomerne er tydelige"]]).pct
	if p.bitten and roll(pct):
		show_card("Et bid","Du finder et halvhelet bid på %s' underarm. (Chance for at finde det: %d%%)" % [p.name,pct])
		var cure := chance(55 - p.infection*20,[[has_trait("nurse"),20,"Asha ved, hvad hun gør"],[has_trait("pharmacist"),15,"Inger doserer rigtigt"]])
		add_choice({"label":"Giv medicin","cost":{"medicine":1},"pct":cure.pct,"reasons":cure.reasons,
			"win":func():
				p.bitten = false
				p.infection = 0
				trust_change(15)
				return "Feberen falder over de næste timer. %s ser dig i øjnene og takker. Tillid +15." % p.name,
			"lose":func(): return "Medicinen hjælper ikke. Såret er stadig mørkt og varmt."})
		add_choice({"label":"Bed dem gå","win":func():
			var name: String = p.name
			remove_passenger()
			change_mood(-8)
			return "%s går uden et ord. Humør -8." % name})
		add_choice({"label":"Lad det være indtil videre","sleep":true,"win":func(): return "Du siger ingenting. Men du holder øje."})
		return
	trust_change(-6)
	h.message.text = "Du finder intet bid%s. %s tager det ilde op. Tillid -6. (Chance for at finde et bid: %d%%)" % [" du er sikker på" if p.bitten else "",p.name,pct]

func ask_to_leave() -> void:
	var name: String = passenger.name
	remove_passenger()
	change_mood(-5)
	h.clear_choices()
	h.message.text = "%s samler sine ting og går. Humør -5." % name

# ---------- Daytime item uses ----------

func pet_cat() -> void:
	if cat_day == h.day:
		h.message.text = "Katten har fået nok kærtegn for i dag."
		return
	cat_day = h.day
	change_mood(6)
	h.message.text = "Katten spinder i dit skød et stykke tid. Humør +6."

func listen_radio() -> void:
	if radio_day == h.day:
		h.message.text = "Radioen sender kun sus. Prøv igen i morgen."
		return
	radio_day = h.day
	change_mood(3)
	if roll(65) and RADIO_HINTS.has(tonight):
		h.message.text = "Radio: \"%s\" Humør +3." % RADIO_HINTS[tonight]
	else:
		h.message.text = "Radio: kun sus og et brudstykke af en gammel sang. Humør +3."

func cook_meal() -> void:
	h.clear_choices()
	if meal_day == h.day:
		h.message.text = "Du har allerede lavet varm mad i dag."
		return
	var cost := {"food":1,"water":1,"matches":1}
	if not can_pay(cost):
		h.message.text = "Varm mad kræver 1 mad, 1 liter vand og tændstikker. Du har %d tændstikker." % matches
		if h.detail_mode == "kitchen": h.button("Tilbage [Esc]",h.close_detail,h.choices)
		return
	pay(cost)
	meal_day = h.day
	change_mood(12)
	h.health = mini(100,h.health+5)
	var extra := ""
	if not passenger.is_empty():
		trust_change(6)
		extra = " %s spiser med. Tillid +6." % passenger.name
	h.update_status()
	h.message.text = "Gryden simrer, og camperen dufter af suppe. Humør +12, helbred +5.%s" % extra
	if h.detail_mode == "kitchen": h.button("Tilbage [Esc]",h.close_detail,h.choices)

func pot_menu() -> void:
	h.clear_choices()
	h.message.text = "Gryden. Varm mad koster 1 mad, 1 liter vand og tændstikker (%d tilbage) og giver humør og helbred." % matches
	h.button("Lav varm mad",func(): cook_meal(),h.choices).disabled = meal_day == h.day or not can_pay({"food":1,"water":1,"matches":1})
	if h.detail_mode == "kitchen": h.button("Tilbage [Esc]",h.close_detail,h.choices)
	else: h.button("Luk",h.clear_choices,h.choices)

func medicine_menu() -> void:
	h.clear_choices()
	h.message.text = "%d glas medicin. Medicin kan stoppe et bid, hvis det opdages i tide, eller give 20 helbred." % medicine
	var b: Button = h.button("Tag en pille · +20 helbred",func():
		give("medicine",-1)
		h.health = mini(100,h.health+20)
		h.update_status()
		h.clear_choices()
		h.message.text = "Smerterne letter. Helbred +20.",h.choices)
	b.disabled = medicine <= 0 or h.health >= 100
	h.button("Tilbage [Esc]",h.close_detail,h.choices)

func bandage_heal() -> int:
	var heal := 17
	if has_trait("nurse"): heal += 13
	if has_trait("pharmacist"): heal += 8
	return heal

# ---------- Stop search (loot tables) ----------

func search(which: int) -> String:
	var lines := []
	var noise_pct := 0
	match which:
		0:
			var r: float = h.rng.randf()
			var n := 1 if r < 0.2 else (2 if r < 0.7 else 3)
			if h.dog_search_bonus:
				n += 1
				h.dog_search_bonus = false
				lines.append("Hunden snuser en ekstra portion frem.")
			if has_trait("trapper"): n += 1
			var got := give("food",n)
			lines.push_front("Du lægger %d portioner mad i køleskabet." % got)
			if roll(30): lines.append("Tændstikker +%d." % give("matches",1))
			if roll(12 + (15 if has_trait("pharmacist") else 0)): lines.append("Et glas medicin bag disken! Medicin +%d." % give("medicine",1))
			noise_pct = 30
		1:
			var liters: int = h.rng.randi_range(3,5) + (2 if has_trait("scout") else 0)
			var got := give("water",liters)
			lines.append("Du fylder %d liter på vanddunken." % got)
			if roll(20):
				h.health = maxi(1,h.health-4)
				lines.append("Vandet smager af rust. Helbred -4.")
			noise_pct = 15
		2:
			var table := [["tape",70],["bandages",60],["batteries",40],["dog_food",35],["blankets",25],["medicine",20 + (25 if has_trait("pharmacist") else 0)]]
			var found := []
			for entry in table:
				if roll(entry[1]) and give(entry[0],1) > 0: found.append(ITEM_NAMES[entry[0]])
			lines.append("Udbytte: " + (", ".join(found) if not found.is_empty() else "ingenting brugbart") + ".")
			if h.tools_packed and h.tool_charges > 0:
				h.tool_charges -= 1
				h.tools_packed = false
				lines.append("Du får lågen op med det pakkede værktøj.")
			elif has_trait("mechanic"):
				lines.append("Sofie får lågen op uden at knuse mere glas.")
			elif roll(35):
				var injury := mini(8,h.health-1)
				h.health -= injury
				lines.append("Du skærer dig på glasset. Helbred -%d." % injury)
			noise_pct = 45
	if has_weakness("loud"): noise_pct += 20
	if roll(noise_pct):
		noise += 1
		lines.append("Det larmede. Noget kan have hørt dig. (Chance %d%%)" % noise_pct)
	if passenger.is_empty() and visitor.is_empty() and roll(30):
		visitor = new_visitor()
		lines.append("En person har set dig og følger efter til camperen.")
	h.update_status()
	return " ".join(lines)

func end_run(reason: String) -> void:
	game_over = true
	h.event_active = true
	current_event = ""
	show_card("Turen er slut","%s\n\nDu holdt ud i %d dage." % [reason,h.day])
	var b := Button.new()
	b.text = "Prøv igen"
	b.pressed.connect(func(): h.get_tree().reload_current_scene())
	card_choices.add_child(b)
