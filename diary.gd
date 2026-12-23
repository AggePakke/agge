extends Node
# Still Here v49: the diary, in the spirit of Don't Sleep With The Fishes.
# Every morning a short page, written as if by you, about the night, with
# small icons for what you gained or lost. compose() writes a page; book.gd
# shows it.

const OPEN := {
	"fred":["Nothing happened last night. I kept waiting for something to.","A whole night of nothing. I didn't trust it."],
	"stille":["A quiet night. The cat slept on my feet.","Quiet. I could almost forget."],
	"t_count":["I was awake in the night."],
	"t_vigil":["Something woke me."],
	"t_cal":["A voice in the night."],
	"t_earl":["Company in the night."],
	"t_glass":["I couldn't sleep."],
	"t_phone":["Something rang."],
	"regn":["Rain all night, hammering on the roof.","It rained. Water is water."],
	"laek":["The roof hatch leaked. Drip, drip, all night."],
	"vandrere":["They came to the door last night. More than one.","Footsteps around the camper. Dragging feet."],
	"dyr":["Something rummaged outside, all night."],
	"banken":["Someone knocked on the door in the dark.","Three knocks. A voice asking if anyone was home."],
	"skaenderi":["We argued last night. Loud enough to carry."],
	"forvandling":["They weren't themselves any more."],
	"ulv":["A wolf came right up to the door."],
	"kulde":["The cold got in. I couldn't feel my feet."],
	"rotter":["Rats under the floor, scratching."],
	"lys":["Headlights on the road. They slowed down by us."],
	"raab":["Someone was calling from the woods. Or something."],
	"storm":["A storm. I thought the camper would roll."],
	"vildsvin":["Wild boar, right outside. Big ones."],
	"hjort":["A deer stood by the camper for a long time."],
	"vindue":["There was a face at the rear window."],
	"stjerner":["Clear sky. More stars than I've ever seen."],
	"soevnloes":["I couldn't sleep. My head wouldn't stop."],
	"radiostemme":["A voice on the radio in the middle of the night."],
	"hare":["Something small was under the camper."],
	"hagl":["Hail. Like gravel thrown at the roof."],
	"mareridt":["Nightmares. Not mine, theirs. They screamed."],
	"koeleskab":["I heard the fridge door open in the night."],
	"betro":["They told me something last night. I can't unhear it."],
	"taage":["Fog so thick I couldn't see the road."],
	"ugle":["Eyes in the dark. Just an owl, I think."],
	"bil":["An abandoned car in the dark, doors open."],
	"tag":["Something walked on the roof last night."],
	"roeg":["Smoke on the wind. Something burning nearby."],
	"skud":["Gunshots, not far off."],
	"hund":["A dog barking somewhere, on and on."],
	"strom":["The lights died in the middle of the night."],
	"under":["Something was under the camper. I heard it breathing."],
	"tyv":["A hand at the window, feeling for the latch."],
	"m_deer":["A deer that didn't blink. I don't want to write about it."],
	"m_wolf":["Something dug at the door half the night."],
	"m_bear":["The whole camper rocked. Something huge."],
	"m_woman":["A pale woman stood at the glass. Just stood there."],
	"m_woman2":["She came back."],
	"m_stag1":["Antlers at the tree line. Too tall."],
	"m_stag2":["It followed us. I saw the antlers again."],
	"m_stag3":["It was here. Right here."],
	"m_pointer":["A man in the road, pointing at the camper. Pointing."],
	"m_child":["A child crying in the woods. I didn't go."],
	"m_freeze":["So cold the water jug froze."],
	"m_horde":["They came. All of them."],
}
const GOOD := ["It worked, this time.","Luck was with me.","It went better than I deserved.","Somehow it was enough."]
const BAD := ["It went wrong.","Bad luck. Or a bad idea.","I should have known better.","That was a mistake."]
const NOT_VERBS := ["Lights","Silent","Engine","Flare","Not","Barricade"]

# v60 (Agge): the first days of the diary teach, in my own words.
const HINTS := [
	["Note to self: food in the fridge, water in the tank on top of it. Count them every morning. They don't count themselves.",
		"Water won't come to me. When we stop, I step outside and look. A lake, a creek. Then something to carry it in, and boil it if I can."],
	["Note to self: the days are short. The sun up top shows how much light is left. Go to bed hungry, thirsty or cold, or have a bad night, and I sleep away the morning.",
		"Hauling water, boiling it, talking someone round: it all takes light. Drinking and eating don't."],
	["Note to self: listen before I open that door.",
		"The tools wear. When one cracks, it hasn't got long."],
	["Note to self: the dead can be fought off, if I have something in my hand. A scratch I can clean. A bite I can't.",
		"They're behind us on the road. Every time I drive, they fall back a little. Every night I stay, they come closer."],
]

static func compose(s, event: String, choice: Dictionary, before: Dictionary, now: Dictionary) -> Dictionary:
	var rng: RandomNumberGenerator = s.h.rng
	var lines := []
	var opens: Array = OPEN.get(event,["Last night: %s." % str(s.EVENT_TITLES.get(event,"something in the dark")).to_lower()])
	lines.append(opens[rng.randi() % opens.size()])
	if not choice.is_empty():
		var label := str(choice.label)
		var item := str(choice.get("item",""))
		if label.to_lower() == "sleep" or label.to_lower().begins_with("stay inside and sleep"): lines.append("I tried to sleep through it.")
		elif label.to_lower() == "continue": pass
		elif label.split(" ")[0] in NOT_VERBS: lines.append("\"%s.\" That was the plan." % label)
		elif label.to_lower().begins_with("not now") or label.to_lower().begins_with("just "): lines.append("I left it.")
		else: lines.append("I decided to %s." % (label.substr(0,1).to_lower() + label.substr(1)))
		if item != "" and not item in now.gear: lines.append("The %s is gone now." % item.to_lower())
		if choice.get("rolled",false):
			var pool: Array = GOOD if choice.ok else BAD
			lines.append(pool[rng.randi() % pool.size()])
	var delta := {}
	for k in ["health","fuel"] + Array(s.SNAP_IDS):
		var d: int = int(now.get(k,0)) - int(before.get(k,0))
		if d != 0: delta[k] = d
	if delta.get("health",0) <= -10: lines.append("I'm hurt. Writing hurts.")
	elif delta.get("mood",0) >= 6: lines.append("I feel a little more like myself.")
	if str(before.passenger) != "" and str(now.passenger) == "": lines.append("%s is gone." % before.passenger)
	elif str(before.passenger) == "" and str(now.passenger) != "": lines.append("%s rides with me now." % now.passenger)
	if before.dog and not now.dog: lines.append("The dog is gone.")
	var lost := []
	var found := []
	for g in before.gear:
		if not g in now.gear: lost.append(g)
	for g in now.gear:
		if not g in before.gear: found.append(g)
	# v57: the first days teach, in my own words, what matters.
	var d0: int = int(before.get("day",s.h.day))
	# v69: the first note is on the opening page; nights 1-3 carry the rest.
	if d0 >= 1 and d0 < HINTS.size():
		lines.append(" ".join(HINTS[d0]))
		if d0 == 2 and s.h.has_dog: lines.append("If the dog hears something, believe the dog.")
	return {"day":int(before.get("day",s.h.day)),"title":str(s.EVENT_TITLES.get(event,"The night")),"text":" ".join(lines),"delta":delta,"lost":lost,"found":found}

# ---------- Little icons for what a night gave and took (book.gd, ui.gd) ----------

var h

func icon_for(k: String) -> Texture2D:
	var ui = h.ui
	match k:
		"health": return ui.icons.get("heart")
		"food": return ui.icons.get("can")
		"water": return ui.icons.get("drop")
		"fuel": return ui.icons.get("jerry")
		"mood": return ui.face_cache.get(0, ui.icons.get("face"))
		"bottle": return h.stage.load_picture("water_bottle_full")
		"empty_bottle": return h.stage.load_picture("water_bottle_empty")
	var art := {"batteries":"Batteries","tape":"Tape","bandages":"Bandages","medkit":"First aid","medicine":"Medicine","matches":"Matches",
		"raw_meat":"","dog_food":"Dog food","blankets":"Emergency blanket","wood":"","sticks":""}
	var label: String = art.get(k,"")
	if label != "" and h.stage.art.has(label): return h.stage.art[label]
	if h.tally != null and h.tally.DRAWN.has(k): return h.tally.icon(k)
	return null

func chip(k: String, n: int, font: Font) -> Control:
	return make_chip(icon_for(k),("+%d" % n) if n > 0 else str(n),k.replace("_"," ") if icon_for(k) == null else "",n > 0,font)

func chip_item(label: String, n: int, font: Font) -> Control:
	var t: Texture2D = h.stage.art.get(label)
	return make_chip(t,"+" if n > 0 else "-",label.to_lower() if t == null else "",n > 0,font)

func make_chip(t: Texture2D, sign_text: String, word: String, good: bool, font: Font) -> Control:
	var box := HBoxContainer.new()
	box.add_theme_constant_override("separation",6)
	if t != null:
		var r := TextureRect.new()
		r.texture = t
		r.custom_minimum_size = Vector2(40,40)
		r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		r.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		box.add_child(r)
	var l := Label.new()
	l.text = sign_text + ((" " + word) if word != "" else "")
	l.add_theme_font_override("font",font)
	l.add_theme_font_size_override("font_size",24)
	l.add_theme_color_override("font_color",Color("2f6b2a") if good else Color("9a2e22"))
	box.add_child(l)
	return box
