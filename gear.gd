extends RefCounted
# Still Here v31: what every loose item in the camper is good for.
# Gear is owned when its sprite is in the camper (main.owns). Consumables
# keep a use count; when the last use is gone the sprite disappears too.

var s
var h
var uses := {"Disposable camera":4,"Splint":1,"Tourniquet":1,"Water test strips":3,"Tinder":3,"Flare":1,"Lightsticks":3,"Rehydration salts":2,"Water tablets":4,"Storm lighter":6,"Sewing kit":4,"Closure strips":3,"Compression bandage":1,"Antiseptic":3,"Patch kit":3}

# v67 (Agge): fewer things, each with a clear use. These are gone from the
# game: not in the house, not in the camper, never asked for by an event.
const REMOVED := ["Pocket watch","Cassette player","Bird charm","Compass","Whistle","Map case","Notebook",
	"Disposable camera","Camera","Soap","Headlight bulb","Pressure gauge","Fuse box","Inhaler","Solar charger",
	"Walkie-talkie","Lightsticks","Paracord","Sewing kit","Tinder","Fire steel","Water test strips","Antiseptic",
	"Closure strips","Compression bandage","Splint","Tourniquet","First aid pouch","Rehydration salts",
	"Enamel bowl","Headlamp","Gravity filter",
	# v0.91: one filter, one thing to light with, one thing to carry water in.
	"Water tablets","Storm lighter","Canteen"]

const INFO := {
	"Rope":"Yellow rope. Ties the door shut on bad nights, holds the bucket down in a storm, and tows fallen trees.",
	"Paracord":"Paracord. Ties down the rain bucket and the hatch, and works as a door lashing.",
	"Snare":"A wire snare. Set it by the trees in the evening and check it in the morning. Also stops rats.",
	"Binoculars":"Binoculars. Scan the area once a day: spot what's coming tonight, or a better stop.",
	"Road map":"A road map. Every road you might take, and some that are gone.",
	"Map case":"A waterproof map case.",
	"Walkie-talkie":"A walkie-talkie. Costs a set of batteries to scan. Traders answer. So do others.",
	"Water tablets":"Purification tablets. Stream water is safe with them.",
	"Water filter":"A squeeze filter. Stream water and rusty tank water are safe with it.",
	"Gravity filter":"A gravity filter. Stream water and rusty tank water are safe with it.",
	"Water bladder":"A folding water bladder. You bring back more from tanks and streams.",
	"Fire steel":"A fire steel. Lights the stove and the pot without matches, if your hands are steady.",
	"Storm lighter":"A storm lighter. Lights anything, a few more times.",
	"Closure strips":"Wound closure strips. Pull a cut shut without a needle. A few left.",
	"Compression bandage":"A compression bandage. One good dressing for a bad wound.",
	"Hatchet":"A hatchet. The most firewood for the work, until the handle gives.",
	"Crowbar":"A crowbar. Pries open a locked box in one go, or it is the thing you swing when something gets in.",
	"Hand saw":"A folding saw. Cut firewood for the stove, clear fallen trees, and defend the rear window.",
	"Flare":"An emergency flare. One use. Scatters almost anything at night, but everyone hears it.",
	"Lightsticks":"Chemical lightsticks. Silent light for going outside at night.",
	"Wool socks":"Thick wool socks. Cold nights are easier, and dry feet lift your mood.",
	"Headlamp":"A headlamp. Hands-free light outside at night. Uses the flashlight batteries.",
	"Cassette player":"A cassette player with one tape. Music lifts your mood, and passengers love it.",
	"Notebook":"Your field notebook. Write every day; it helps on sleepless nights.",
	"Soap":"A bar of soap. Wash up with a liter of water: mood, and a cleaner wound.",
	"Enamel bowl":"An enamel bowl. Shared meals mean more, and it catches a little extra rain.",
	"Pocketknife":"A pocketknife. Frees snared animals, cuts meat, and a last defence at the window.",
	"Sewing kit":"A sewing kit. Stitch a wound closed, or mend your clothes.",
	"Whistle":"A rescue whistle. Signal from the hatch without opening the door.",
	"Rehydration salts":"Rehydration salts. Fixes thirst fast and settles a sick stomach.",
	"Compass":"A compass. You won't get lost going out at night.",
	"Pocket watch":"A pocket watch that still ticks. Traders would want it.",
	"Patch kit":"A tire patch kit. Fixes a flat in minutes.",
	"Pressure gauge":"A tire pressure gauge. Goes with the patch kit.",
	"Jumper cables":"Jumper cables. Pull power from an abandoned car's battery.",
	"Antiseptic":"Antiseptic. Cleans a wound for sure, and helps treat a bite.",
	"Bird charm":"A carved wooden bird. Somehow, things go a little better with it.",
	"Canteen":"A canteen. Fill it at streams for extra water.",
	"Cutting board":"The cutting board. Meat prepared on it goes further when you cook it.",
	"Solar charger":"A folding solar charger. Leave it in the windshield: on a good day it charges a set of batteries.",
	"Disposable camera":"A disposable camera. The flash scares wolves, boars and worse at night. Or keep a memory.",
	"Splint":"A folding splint. One use: set a bad sprain or fracture properly (+15 health).",
	"Tourniquet":"A tourniquet kit. Takes the worst out of one heavy injury, automatically.",
	"Water test strips":"Water test strips. Tells you if stream water is safe to drink.",
	"Tinder":"Waterproof tinder. With it the fire steel always lights, even when it's wet.",
	"Inhaler":"An inhaler. Helps you breathe through smoke.",
}

# v60 (Agge): tools wear out. Each has a hidden number of uses; near the end
# it shows a crack where it sits, and when it breaks it is gone from its place.
const DURABLE := {"Water filter":[6,10],"Gravity filter":[10,14],"Fishing rod":[8,14],"Hand saw":[8,12],
	"Hatchet":[6,10],"Pocketknife":[10,16],"Jumper cables":[3,6],"Snare":[5,9],"Fire steel":[12,18]}
var durability := {}
var cracked := {}

# Use a tool once. Returns "" or a line saying it cracked or broke.
func wear(label: String) -> String:
	if not DURABLE.has(label) or not has(label): return ""
	if not durability.has(label):
		var r: Array = DURABLE[label]
		durability[label] = h.rng.randi_range(r[0],r[1])
	durability[label] -= 1
	if durability[label] <= 0:
		durability.erase(label)
		cracked.erase(label)
		lose(label)
		return BROKE.get(label,"The %s breaks. It's no use any more." % label.to_lower())
	if durability[label] <= 2 and not cracked.has(label):
		cracked[label] = true
		show_crack(label)
		return "There's a crack in the %s now." % label.to_lower()
	return ""

const BROKE := {"Water filter":"The filter clogs and splits at the seam. You throw it away.",
	"Gravity filter":"The filter bag tears along the bottom. It's done.",
	"Fishing rod":"The rod snaps above the reel. You keep the line, but the rod is gone.",
	"Hand saw":"The saw blade snaps at the hinge.",
	"Hatchet":"The hatchet head flies off the split handle. It's gone in the brush.",
	"Pocketknife":"The knife blade snaps off at the hilt.",
	"Jumper cables":"One clamp melts. The cables are finished.",
	"Snare":"Something has torn the snare to pieces in the night.",
	"Fire steel":"The fire steel is worn down to a stub. It won't spark any more."}

# Paint a dark crack across the item's own picture, where it sits.
func show_crack(label: String) -> void:
	var a := area_for(label)
	if a == null: return
	for c in a.get_children():
		if c is Sprite3D and c.texture != null:
			var img: Image = c.texture.get_image()
			if img == null: return
			img = img.duplicate()
			if img.is_compressed(): img.decompress()
			img.convert(Image.FORMAT_RGBA8)
			var w := img.get_width()
			var hh := img.get_height()
			var dark := Color(0.06,0.04,0.03,1.0)
			var thick := maxi(2,w/12)
			# A main crack down the item and a short branch off it.
			for branch in [[w*0.4,0.1,0.9,1.0],[w*0.45,0.45,0.75,-1.0]]:
				var x: float = branch[0]
				for y in range(int(hh*branch[1]),int(hh*branch[2])):
					x += [-1.0,0.0,1.0,1.0][(y*7) % 4]*maxf(1.0,w/36.0)*float(branch[3])
					for t in thick:
						var px := clampi(int(x)+t,0,w-1)
						if img.get_pixel(px,y).a > 0.3: img.set_pixel(px,y,dark)
			c.texture = ImageTexture.create_from_image(img)
			return

func sync_cracks() -> void:
	for label in cracked: show_crack(label)

func setup(survival) -> void:
	s = survival
	h = survival.h

func area_for(label: String) -> Node3D:
	for a in h.interactables:
		if is_instance_valid(a) and a.get_meta("label","") == label: return a
	return null

func has(label: String) -> bool:
	if label == "Bird charm": return s.charm
	return h.owns(label) and uses.get(label,1) > 0

# v35, "You are prepared": events ask for items through offer(). An owned item
# marks the next choice as an item choice (shown as a tile with its picture);
# a missing one is listed greyed out, so you learn what would have helped.
var pending_item := ""
var missing: Array = []

func offer(label: String) -> bool:
	if label in REMOVED: return false
	if has(label):
		pending_item = label
		return true
	if not label in missing:
		missing.append(label)

	return false

func offer_any(labels: Array) -> bool:
	labels = labels.filter(func(l): return not l in REMOVED)
	if labels.is_empty(): return false
	for label in labels:
		if has(label):
			pending_item = label
			return true
	return offer(labels[0])

func reset_offers() -> void:
	pending_item = ""
	missing.clear()

func use_up(label: String) -> void:
	if not uses.has(label): return
	uses[label] = maxi(0,uses[label]-1)
	if uses[label] == 0: lose(label)

func lose(label: String) -> void:
	var a := area_for(label)
	if a != null: a.visible = false

func sync() -> void:
	var charm := area_for("Bird charm")
	if charm != null: charm.visible = s.charm

func can_light() -> bool:
	return s.matches > 0 or has("Storm lighter") or has("Fire steel")

# Uses a match first, then the lighter, then the fire steel (which can fail).
var last_fire := "match"

func light_fire() -> bool:
	if s.matches > 0:
		s.give("matches",-1)
		last_fire = "match"
		return true
	if has("Storm lighter"):
		use_up("Storm lighter")
		last_fire = "lighter"
		return true
	last_fire = "steel"
	if has("Fire steel"):
		if has("Tinder"):
			use_up("Tinder")
			return true
		return s.roll(75)
	return false

func fire_word() -> String:
	if s.matches > 0: return "a match"
	if has("Storm lighter"): return "the lighter (%s)" % left_word(uses["Storm lighter"])
	if has("Fire steel"): return "the fire steel" + (" and tinder" if has("Tinder") else "")
	return "nothing to light it with"

func adopt_dog() -> void:
	h.has_dog = true
	s.dog_fed_day = h.day
	var a := area_for("Dog")
	if a != null:
		a.visible = true
		a.remove_meta("intro_hidden")
	if h.v4.dog != null: h.v4.dog.visible = true

func adopt_cat() -> void:
	h.has_cat = true
	var a := area_for("Cat")
	if a != null:
		a.visible = true
		a.remove_meta("intro_hidden")
	if h.v4.cat != null: h.v4.cat.visible = true

func back() -> void:
	if h.detail_mode != "": h.button("Back [Esc]",h.close_detail,h.choices)
	else: h.button("Close",h.clear_choices,h.choices)

var clicked := ""
static func left_word(n: int) -> String:
	if n <= 1: return "the last one"
	if n <= 3: return "a few left"
	return "plenty left"
func done(text: String) -> void:
	# v66 (Agge): using something by day is something you see too.
	if clicked != "" and h.anims != null: h.anims.flourish(clicked)
	h.clear_choices()
	h.message.text = text
	h.update_status()
	back()

func play_music(at_night: bool = false) -> String:
	s.music_day = h.day
	var gain := 9 if at_night else 6
	s.change_mood(gain)
	var plays: int = s.get_meta("plays",0) + 1
	s.set_meta("plays",plays)
	var extra := ""
	if plays % 3 == 0:
		if h.batteries > 0:
			s.give("batteries",-1)
			extra = " The batteries are flat; you swap in a fresh set."
		else: extra = " The tape slows to a groan. It needs batteries."
	if not s.passenger.is_empty():
		s.trust_change(3)
		extra += " %s hums along. Trust +3." % s.passenger.name
	return "The one tape, side B. You know every word. Mood +%d.%s" % [gain,extra]

# Returns true if this label has its own use menu.
func click(label: String) -> bool:
	clicked = label
	if not INFO.has(label): return false
	h.clear_choices()
	h.message.text = INFO[label]
	match label:
		# v68 (continuity): the snare goes on a game trail outside, where the
		# place decides if there is game. Nothing happens from the shelf.
		"Snare":
			h.message.text = INFO[label] + " It goes on a game trail, outside."
		"Binoculars":
			var b: Button = h.button("Scan the area",func(): scan(),h.choices)
			b.disabled = s.scout_day == h.day
		"Road map":
			var b: Button = h.button("Plan the route",func():
				s.map_day = h.day
				var gain := 1 if s.roll(70) else 0
				s.stop_bonus = maxi(s.stop_bonus,gain)
				done("You trace a route past three villages and a rest stop that might not be picked clean." if gain > 0 else "Every road on the map is crossed out in pencil. You find nothing new."),h.choices)
			b.disabled = s.map_day == h.day
		# v68 (continuity): firewood comes from the place you're at, outside,
		# and the cutting costs daylight there. The tool just lives here.
		"Hand saw", "Hatchet", "Pocketknife":
			h.message.text = INFO[label] + " Firewood is cut outside, from what the place has."
		"Wool socks":
			var b: Button = h.button("Put on dry socks",func():
				s.set_meta("socks_day",h.day)
				s.change_mood(3)
				done("Dry wool socks. A small luxury. Mood +3."),h.choices)
			b.disabled = s.get_meta("socks_day",-1) == h.day
		"Canteen":
			h.show_water_choice()
			return true
	back()
	return true

func scan() -> void:
	s.scout_day = h.day
	var r: float = h.rng.randf()
	# v68: what you see are signs, the same ones you'd see from the roof.
	if r < 0.6 and s.jobs.WATCH_SIGHTS.has(s.tonight):
		done("Through the binoculars you watch the tree line. " + s.jobs.WATCH_SIGHTS[s.tonight])
	elif r < 0.85:
		s.stop_bonus = maxi(s.stop_bonus,1)
		s.next_kind = "house"
		done("A farmhouse with an unbroken window, a mile on. Next time you drive, that's where you'll go.")
	else:
		done("Fields, crows, an empty road. Nothing.")

func walkie() -> void:
	s.walkie_day = h.day
	s.give("batteries",-1)
	var r: float = h.rng.randf()
	if r < 0.35:
		s.trader_coming = true
		done("A crackly voice: \"Trader here. I'll pass your way tomorrow morning.\"")
	elif r < 0.55:
		done("Someone is reading out warnings: %s" % s.RADIO_HINTS.get(s.tonight,"\"... nothing tonight, stay safe ...\""))
	elif r < 0.65:
		s.noise += 1
		done("A voice asks where you are. You don't answer, but you've been heard.")
	else:
		done("Static on every channel. A dog barking, once, very far away.")

# Raw meat cooked in the pot: needs a flame and a litre of water.
func cook_meat() -> void:
	if s.raw_meat <= 0 or h.water <= 0 or not can_light(): return
	if not light_fire():
		done("The fire steel only throws sparks. Try again.")
		return
	s.give("water",-1)
	h.anims.strike_flame(last_fire,"pot")
	h.anims.pot_steam()
	var n: int = s.raw_meat
	s.give("raw_meat",-n)
	var per := 2
	var notes := []
	if h.owns("Cutting board") or has("Pocketknife"):
		per += 1
		notes.append("cut on the board, nothing goes to waste")
	if s.has_trait("butcher"):
		per += 1
		notes.append("Frank bones it like a pro")
	var got = s.give("food",n*per)
	s.change_mood(5)
	s.feed(15)
	var extra := (" (" + ", ".join(notes) + ")") if not notes.is_empty() else ""
	done("The meat stews in the pot until it falls apart. %d raw meat becomes %d portions of food%s. Mood +5." % [n,got,extra])
