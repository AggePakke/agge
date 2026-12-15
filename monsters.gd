extends RefCounted
# Still Here v36: night events with the things out there (Agge's monster art).
# Each one is shown in the camper: a shape at the rear window, a shadow on the
# left curtains, scratching, a growl. Several of them carry over to later days:
#   - the antlered thing follows you while you stay at the same stop (3 nights)
#   - the pale woman returns if you answered her, and points at something
#   - the pointing man calls the others; ignore it and they come the next night
#   - meat from the sick deer, a bite from the sick wolf, claw marks from the bear
# Prepared items are offered with gear.offer(): they stay in the room and glow
# green under the mouse.

var s
var h
var ev

# Chain state
var stag_stage := 0        # 0 none, 1 seen at the trees, 2 at the window, 3 it came
var stag_stop := -1        # the stop where it found you
var stag_next := -1        # day it may come back after you drove away
var stag_day := -1         # the night it was last seen
var woman_met := 0         # 0 never, 1 you spoke to her, 2 she came back
var woman_day := -1
var pointer_called := -1   # day the pointing man called the others
var tainted := 0           # portions of sick deer meat in the fridge
var tainted_eaten := 0     # sick meat cooked or eaten since the last morning
var bite_days := 0         # days since the wolf bite (0 none)
var bear_marks := false    # the bear left claw marks: morning event
var bear_back := -1        # day the bear may come back for the smell

func setup(survival) -> void:
	s = survival
	h = survival.h
	ev = survival.ev

func handles(event: String) -> bool:
	return event.begins_with("m_")

# ---------- Choosing tonight ----------

# Chains win over the dice.
func forced() -> String:
	if pointer_called == h.day - 1: return "m_horde"
	if woman_met == 1 and h.day - woman_day >= 2 and s.roll(60): return "m_woman2"
	return ""

# Decided when night falls, after the day's driving: if you stayed where the
# antlered thing found you, it comes closer.
func override(event: String) -> String:
	if stag_stage in [1,2] and stag_stop == h.stop_number and stag_day < h.day:
		return "m_stag%d" % (stag_stage+1)
	return event

func add_weights(w: Dictionary) -> void:
	var d: int = h.day
	w["m_deer"] = 5 if d >= 2 else 0
	w["m_wolf"] = 6 if d >= 3 else 0
	w["m_bear"] = (5 if d >= 4 else 0) + (10 if bear_back > 0 and d >= bear_back and s.raw_meat > 0 else 0)
	if woman_met == 0: w["m_woman"] = 5 if d >= 3 else 0
	if stag_stage == 0 and d >= 4: w["m_stag1"] = 5
	elif stag_stage in [1,2] and stag_next > 0 and d >= stag_next: w["m_stag%d" % (stag_stage+1)] = 12
	w["m_pointer"] = 5 if d >= 3 else 0
	w["m_child"] = 4 if d >= 2 else 0
	w["m_freeze"] = 4 if h.water >= 6 else 0
	for k in w.keys():
		if w[k] <= 0: w.erase(k)

# ---------- Small helpers ----------

func card(title: String, body: String) -> void:
	s.show_card(title,body)

func choice(d: Dictionary) -> void:
	s.add_choice(d)

func hurt(lo: int, hi: int) -> int:
	return ev.hurt(lo,hi)

func lit() -> bool:
	return ev.lit()

func dog_line(warned: bool, text: String) -> String:
	return ("The dog is up before you are, growling at the dark. " + text) if warned else text

# Something seen through the glass: a sprite outside the rear window rises
# into view. The head turns to the window for a few seconds, then back, so the
# prepared items in the camper can be found. It stays out there, swaying, until
# the night's choice is made.
const WINDOW_VIEW := [Vector3(0.05,1.78,-2.55),Vector3(0.1,1.88,-4.6),46.0]

func at_window(key: String, height: float, hold: float, ghost := false, x := 0.18, head := 0.5, top := 2.24) -> void:
	var tex: Texture2D = h.stage.load_picture(key)
	if tex == null: return
	var sp := Sprite3D.new()
	sp.texture = tex
	sp.pixel_size = height/tex.get_height()
	sp.shaded = false
	sp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	if ghost:
		sp.transparent = true
		sp.modulate = Color(0.78,0.88,0.95,0.85)
	else:
		sp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
		sp.modulate = Color(0.62,0.66,0.6)
	# Put the head (at `head` of the width) in the middle of the window.
	var w := tex.get_width()*sp.pixel_size
	var rest_y := top-height*0.5
	sp.position = Vector3(x-(head-0.5)*w,rest_y-1.5,-4.85)
	h.world.add_child(sp)
	h.set_rear_curtains(true)
	# After the card is up (show_card resets any peek).
	h.peek_frame.call_deferred(WINDOW_VIEW)
	var t: Tween = h.create_tween()
	t.tween_interval(0.5)
	t.tween_property(sp,"position:y",rest_y,1.6).set_trans(Tween.TRANS_SINE)
	t.tween_property(sp,"position:z",-4.66,0.3)
	if not ghost: t.tween_callback(func(): h.anims.rattle(0.02))
	t.tween_interval(hold)
	t.tween_callback(func(): h.end_peek())
	await t.finished
	# Linger while the card is up.
	var clock := 0.0
	while is_instance_valid(sp) and h.event_active:
		await h.get_tree().create_timer(0.1).timeout
		clock += 0.1
		if not is_instance_valid(sp): return
		sp.position.x += sin(clock*1.3)*0.0015
		if ghost: sp.modulate.a = 0.62 + 0.22*sin(clock*2.0)
	if not is_instance_valid(sp): return
	var out: Tween = h.create_tween()
	out.tween_property(sp,"position:y",rest_y-1.6,1.2).set_trans(Tween.TRANS_SINE)
	out.tween_callback(sp.queue_free)
	out.tween_callback(func(): h.set_rear_curtains(false))

func shadow(key: String, height: float, speed: float, count := 1) -> void:
	h.nightfx.shadows_pass(count,key,height,speed)

# ---------- Sound (made in code, like the zombie groan) ----------

var player: AudioStreamPlayer
var cache := {}

func sound(kind: String, volume := -6.0) -> void:
	if player == null:
		player = AudioStreamPlayer.new()
		h.add_child(player)
	if not cache.has(kind): cache[kind] = make_sound(kind)
	player.stream = cache[kind]
	player.volume_db = volume
	player.play()

func make_sound(kind: String) -> AudioStreamWAV:
	var rate := 22050
	var length: float = {"growl":1.6,"wail":2.6,"scratch":1.4,"howl":2.4,"cry":2.2,"crack":0.5}.get(kind,1.0)
	var n := int(rate*length)
	var data := PackedByteArray()
	data.resize(n*2)
	var rng := RandomNumberGenerator.new()
	rng.seed = kind.hash()
	var ph := 0.0
	var lp := 0.0
	for i in n:
		var t := float(i)/rate
		var env := minf(1.0,t*6.0)*minf(1.0,(length-t)*2.5)
		var v := 0.0
		match kind:
			"growl":
				var f := 62.0 + 10.0*sin(t*9.0)
				ph = fmod(ph + f/rate,1.0)
				var raw := (ph*2.0-1.0)*0.5 + rng.randf_range(-1,1)*0.6*(0.5+0.5*sin(t*31.0))
				lp += (raw-lp)*0.07
				v = lp*2.2
			"wail":
				var f := 420.0 - 120.0*t/length + 14.0*sin(t*31.0)
				ph = fmod(ph + f/rate,1.0)
				v = sin(ph*TAU)*0.35 + rng.randf_range(-1,1)*0.05
			"howl":
				var f := 300.0 + 220.0*sin(minf(t/length,1.0)*PI) + 6.0*sin(t*28.0)
				ph = fmod(ph + f/rate,1.0)
				v = sin(ph*TAU)*0.4
			"cry":
				var f := 520.0 + 90.0*sin(t*7.0)
				ph = fmod(ph + f/rate,1.0)
				var gate := 0.5+0.5*sin(t*5.5)
				v = sin(ph*TAU)*0.3*gate + rng.randf_range(-1,1)*0.03
			"scratch":
				var burst := 1.0 if fmod(t*7.0,1.0) < 0.35 else 0.0
				var raw := rng.randf_range(-1,1)
				lp += (raw-lp)*0.5
				v = (raw-lp)*burst*0.9
			"crack":
				v = rng.randf_range(-1,1)*exp(-t*14.0)
		data.encode_s16(i*2,int(clampf(v*env,-1.0,1.0)*28000))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.data = data
	return wav

# ---------- Start ----------

func start(event: String, warned: bool) -> void:
	match event:
		"m_deer": deer(warned)
		"m_wolf": wolf(warned)
		"m_bear": bear(warned)
		"m_woman": woman()
		"m_woman2": woman_again()
		"m_stag1": stag_one(warned)
		"m_stag2": stag_two(warned)
		"m_stag3": stag_three(warned)
		"m_pointer": pointer(warned)
		"m_horde": horde(warned)
		"m_child": child()
		"m_freeze": freeze()
		_: s.night_quiet()

# ---------- The sick deer ----------

func deer(warned: bool) -> void:
	at_window("monster_deer",1.65,2.5,false,0.18,0.78)
	card("The deer that doesn't blink",dog_line(warned,"A young buck stands right behind the camper with its face to the glass. Its eyes are milk-white. Its side is open to the ribs, and it is still breathing."))
	choice({"label":"Close the curtains and leave it","sleep":true,"win":func():
		s.change_mood(-3)
		return "You hear it breathing against the glass for an hour. Then hooves, slow, into the trees. Mood -3."})
	if s.gear.offer_any(["Hand saw","Pocketknife"]):
		var kill = s.chance(70,[[warned,5,"the dog keeps it still"],[s.has_trait("butcher"),15,"Frank knows where to cut"]])
		choice({"label":"Put it down for the meat","pct":kill.pct,"reasons":kill.reasons,
			"hint":"Meat is meat. Is this meat?",
			"win":func():
				var got: int = s.give("raw_meat",3)
				tainted += got
				return "It doesn't fight. It just lies down. You carry the meat to the fridge. Raw meat +%d. It is gray near the wound." % got,
			"lose":func():
				var dmg := hurt(8,14)
				s.wound = maxi(s.wound,1)
				return "It wakes up all at once. The antler opens your arm before it bolts. Health -%d. Clean the wound." % dmg})
	if s.gear.offer("Flare"):
		choice({"label":"Light the flare at the glass","pct":95,"win":func():
			s.gear.use_up("Flare")
			s.noise += 1
			return "Red light. It flinches, but it doesn't run. It walks. Backwards, still looking at you. Noise +1.",
			"lose":func(): return "Nothing."})
	choice({"label":"Bang on the window","pct":60,"win":func(): return "It jerks its head and is gone in two leaps.",
		"lose":func():
			s.noise += 2
			s.change_mood(-4)
			return "It screams. A deer should not make that sound. Something far off answers. Noise +2, mood -4."})

# survival.give() calls this when raw meat leaves the fridge.
func meat_removed(n: int) -> void:
	var k := mini(tainted,n)
	tainted -= k
	tainted_eaten += k

func thrown_out(n: int) -> void:
	tainted_eaten = maxi(0,tainted_eaten-n)

# ---------- The sick wolf ----------

func wolf(warned: bool) -> void:
	shadow("monster_wolf",0.95,1.3)
	h.nightfx.later(1.5,func(): h.nightfx.thumps("floor",4))
	sound("growl",-4.0)
	card("Digging at the door",dog_line(warned,"Something low runs along the camper, then claws at the ground under the door. Panting. Wet. A wolf, but the smell is rot, and it doesn't stop to breathe."))
	var dark = s.chance(55,[[warned,10,"the dog warned you"],[lit(),-15,"the lantern shows you"],[s.reinforced_night == h.day,15,"the door is reinforced"]])
	choice({"label":"Kill the lights, keep still","sleep":true,"pct":dark.pct,"reasons":dark.reasons,
		"win":func(): return "The digging stops near three. You find the hole in the morning, two feet deep.",
		"lose":func(): return wolf_bite()})
	if s.raw_meat > 0:
		choice({"label":"Throw out raw meat","cost":{"raw_meat":1},"pct":85,"hint":"Away from the door.",
			"win":func():
				thrown_out(1)
				return "It tears into the meat and drags it off into the dark. You hear it eating for a long time.",
			"lose":func(): return wolf_bite()})
	if s.gear.offer_any(["Hand saw","Pocketknife"]):
		var fight = s.chance(45,[[s.has_trait("guard"),15,"Marcus holds the door"],[warned,5,"you saw it coming"]])
		choice({"label":"Open the door and fight it","pct":fight.pct,"reasons":fight.reasons,
			"win":func():
				s.change_mood(4)
				return "It comes in low and you're ready. It's over fast. You drag it far from the camper. Mood +4.",
			"lose":func(): return wolf_bite()})
	if s.gear.offer("Whistle"):
		choice({"label":"Blow the whistle through the vent","pct":60,"win":func():
			s.noise += 1
			return "It yelps at the sound and runs. The whistle carries a long way. Noise +1.",
			"lose":func(): return "It stops for a breath, then digs faster. " + wolf_bite()})
	ev.flash_choice(65,"The wolf")

func wolf_bite() -> String:
	var dmg := hurt(10,18)
	s.wound = maxi(s.wound,1)
	bite_days = 1
	s.change_mood(-8)
	var extra := ""
	if ev.dog_ok() and s.roll(50):
		s.dog_hurt = 2
		extra = " The dog gets between you and it, and pays for it."
	return "It gets its head under the door and its teeth into your ankle. Health -%d, mood -8. The bite is dark at the edges.%s" % [dmg,extra]

# ---------- The bear ----------

func bear(warned: bool) -> void:
	shadow("monster_bear",1.35,0.55)
	sound("growl",-1.0)
	for i in 3: h.nightfx.later(1.0+i*1.6,func(): h.anims.rattle(0.06))
	card("The camper rocks",dog_line(warned,"The whole camper tilts. Something big leans on the side wall and pushes. Through the curtain: a shoulder, higher than the window sill. Fur hanging off in strips."))
	var still = s.chance(50,[[not lit(),10,"it's dark inside"],[s.raw_meat == 0,15,"no meat smell"],[s.raw_meat > 1,-15,"it smells the meat"]])
	choice({"label":"Lie flat and don't move","sleep":true,"pct":still.pct,"reasons":still.reasons,
		"win":func(): return "It rocks the camper twice more, then shuffles off. You don't sleep, but you're alive.",
		"lose":func(): return bear_damage()})
	if s.raw_meat > 0:
		var all_meat: int = s.raw_meat
		choice({"label":"Throw all the raw meat out","cost":{"raw_meat":all_meat},"pct":88,
			"win":func():
				thrown_out(all_meat)
				return "You open the hatch an inch and throw it as far as you can. It goes for it. It stays till dawn, eating.",
			"lose":func(): return "It eats the meat and comes back for the rest. " + bear_damage()})
	if s.gear.offer("Flare"):
		choice({"label":"Light the flare and wave it","pct":80,"win":func():
			s.gear.use_up("Flare")
			s.noise += 1
			return "It rears up in the red light, and for a moment it's taller than the camper. Then it's gone. Noise +1.",
			"lose":func():
				s.gear.use_up("Flare")
				return "The flare sputters. " + bear_damage()})
	if s.gear.offer("Whistle"):
		choice({"label":"Blow the whistle, again and again","pct":50,"win":func(): return "It hates the sound. It swats the wall once and leaves.",
			"lose":func(): return bear_damage()})
	if s.can_flee():
		choice({"label":"Start the engine and drive","pct":70,"hint":"In the dark. Something will break.",
			"win":func():
				s.night_drive()
				s.jobs.wear = mini(100,s.jobs.wear+8)
				s.energy_debt += 1
				return "You drive blind for ten minutes and park on the shoulder. The camper groans under you. You'll sleep late tomorrow.",
			"lose":func():
				s.night_drive()
				s.jobs.wear = mini(100,s.jobs.wear+15)
				return "It hits the side as you pull out. Something under the floor snaps. The camper limps on. The camper took a bad beating."})

func bear_damage() -> String:
	bear_marks = true
	bear_back = h.day + 3
	s.jobs.wear = mini(100,s.jobs.wear+10)
	var lost: String = ev.lose_random(1)
	h.anims.rattle(0.08)
	return "A paw comes through the side window. Glass everywhere. It drags out what it can reach (%s) before it loses interest. The camper is damaged." % lost

# ---------- The pale woman ----------

func woman() -> void:
	at_window("monster_pale_woman",1.8,3.0,true,0.18,0.5)
	sound("wail",-10.0)
	card("A pale woman at the glass","A woman stands behind the camper. You can see the trees through her. She says, quite clearly: \"Is it you? Let me see your face.\"")
	choice({"label":"Close the curtains","sleep":true,"win":func():
		s.change_mood(-4)
		return "She knocks once. Very softly. Then she's not there. Mood -4."})
	choice({"label":"Answer her","pct":65,"hint":"She seems to want something.",
		"win":func():
			woman_met = 1
			woman_day = h.day
			s.change_mood(-6)
			return "\"Not you,\" she says, disappointed, and turns to go. \"I'll look again.\" Mood -6.",
		"lose":func():
			woman_met = 1
			woman_day = h.day
			s.change_mood(-12)
			s.energy_debt += 1
			return "She leans in until her face fills the glass. You can't look away until the sky goes gray. Mood -12, you'll sleep late tomorrow."})
	if h.owns("Cassette player") or h.owns("Radio"):
		var item := "Cassette player" if h.owns("Cassette player") else "Radio"
		s.gear.offer(item)
		choice({"label":"Play her some music","pct":75,"win":func():
			woman_met = 1
			woman_day = h.day
			s.change_mood(5)
			return "She listens with her head on one side. When the song ends she's gone, and the cabin feels warmer. Mood +5.",
			"lose":func():
				s.change_mood(-5)
				return "The music warps and slows. She smiles. Mood -5."})

func woman_again() -> void:
	woman_met = 2
	at_window("monster_pale_woman_point",1.8,3.0,true,0.18,0.55)
	sound("wail",-8.0)
	var who := "at you"
	var suspicious: bool = not s.passenger.is_empty() and not s.away() and s.passenger.get("bitten",false)
	if not s.passenger.is_empty() and not s.away(): who = "past you, at %s" % s.passenger.name
	card("She came back","The pale woman is back at the glass. This time she doesn't speak. She points %s, and keeps pointing." % who)
	choice({"label":"Look where she points","win":func():
		if suspicious:
			s.passenger.infection = maxi(s.passenger.infection,1)
			return "%s is asleep with one sleeve pushed up. A bite mark, black at the edges. You didn't know. Now you do." % s.passenger.name
		if s.roll(55):
			var thing: String = ev.random_loot(2)
			s.change_mood(3)
			return "She's pointing at the stump behind the camper. In the morning you dig there: a sealed tin box. %s. Mood +3." % thing.capitalize()
		s.change_mood(-6)
		return "There's nothing there. Just your own reflection, pointing back. Mood -6."})
	choice({"label":"Close the curtains","sleep":true,"win":func():
		s.change_mood(-3)
		return "She taps on the glass until you hear her stop. You don't think she'll come again. Mood -3."})

# ---------- The antlered thing (three nights, if you stay) ----------

func stag_one(warned: bool) -> void:
	stag_stage = 1
	stag_stop = h.stop_number
	stag_day = h.day
	stag_next = h.day + h.rng.randi_range(3,5)
	shadow("monster_antlered",2.5,0.35)
	sound("crack",-6.0)
	card("Antlers at the tree line",dog_line(warned,"Branches break at the edge of the trees. Something with antlers stands there, too tall and too thin, and watches the camper until the moon goes in."))
	choice({"label":"Watch it back","sleep":true,"win":func():
		s.change_mood(-5)
		return "It doesn't move all night. In the morning there are deep hoof prints. They lead towards you, then stop. Mood -5. (It found you here. Staying might be a mistake.)"})
	if s.gear.offer("Binoculars"):
		choice({"label":"Look at it through the binoculars","win":func():
			s.change_mood(-8)
			return "A skull for a face. Moss growing out of the ribs. It's looking at the binoculars. Mood -8. (It found you here. Drive on tomorrow.)"})
	if s.gear.offer("Flare"):
		choice({"label":"Light the flare","pct":85,"win":func():
			s.gear.use_up("Flare")
			stag_stage = 0
			return "In the red light it turns and walks into the trees without hurry. You don't think it will follow.",
			"lose":func():
				s.gear.use_up("Flare")
				return "It steps into the red light, takes a long look at you, and steps back out."})

func stag_two(warned: bool) -> void:
	stag_stage = 2
	stag_stop = h.stop_number
	stag_day = h.day
	stag_next = h.day + h.rng.randi_range(2,4)
	at_window("monster_antlered",2.6,2.5,false,0.18,0.45,2.55)
	sound("crack",-3.0)
	card("It followed you",dog_line(warned,"The antlered thing is at the rear window. Its face is a deer's skull. Water drips from the moss on its antlers onto the glass. It's closer than it was."))
	choice({"label":"Turn off everything and wait","sleep":true,"pct":70,"win":func():
		s.change_mood(-6)
		return "It stands there till dawn. It doesn't try the door. Not yet. Mood -6. Drive on, far.",
		"lose":func():
			var dmg := hurt(6,10)
			return "The rear window cracks under one long finger. It's still there when you dare to look. Health -%d." % dmg})
	if s.gear.offer_any(["Rope","Paracord"]):
		choice({"label":"Lash the door handle to the frame","win":func():
			s.reinforced_night = h.day
			return "You tie it off three times. Near four, the handle turns, and the rope holds."})
	if s.gear.offer("Flare"):
		choice({"label":"Fire a flare at the window","pct":80,"win":func():
			s.gear.use_up("Flare")
			stag_stage = 0
			return "It shields its face from the red light, the first thing you've seen it do that looks afraid. It leaves for good.",
			"lose":func():
				s.gear.use_up("Flare")
				return "It doesn't even look at the flare. Only at you."})

func stag_three(warned: bool) -> void:
	stag_stage = 0
	h.nightfx.later(0.3,func(): h.nightfx.thumps("roof",6))
	at_window("monster_antlered",2.6,3.0,false,0.18,0.45,2.55)
	sound("growl",0.0)
	card("It's here",dog_line(warned,"You stayed. The door handle turns slowly. The camper dips as something very tall steps onto the step. Antlers scrape the roof."))
	var hold = s.chance(45,[[s.reinforced_night == h.day,25,"the door is reinforced"],[s.has_trait("guard"),10,"Marcus is at the door"],[warned,5,"the dog warned you"]])
	choice({"label":"Hold the door shut","pct":hold.pct,"reasons":hold.reasons,
		"win":func():
			s.energy_debt += 1
			return "You hold the handle with both hands until it lets go. Then it's gone. You'll sleep late tomorrow.",
		"lose":func():
			var dmg := hurt(18,28)
			s.wound = maxi(s.wound,1)
			s.change_mood(-12)
			return "The door bursts in far enough for an arm. Long fingers. You get it shut again, bleeding. Health -%d, mood -12." % dmg})
	if s.gear.offer("Flare"):
		choice({"label":"Open the door and shove the flare at it","pct":85,"win":func():
			s.gear.use_up("Flare")
			s.change_mood(6)
			return "The moss catches. It shrieks and crashes off into the trees, burning. You don't see it again. Mood +6.",
			"lose":func():
				s.gear.use_up("Flare")
				return "The flare falls in the wet grass. Health -%d before you get the door shut." % hurt(12,18)})
	if s.gear.offer_any(["Hand saw","Pocketknife"]):
		var fight = s.chance(30,[[s.has_trait("guard"),15,"Marcus fights with you"]])
		choice({"label":"Fight it at the door","pct":fight.pct,"reasons":fight.reasons,
			"win":func():
				s.change_mood(8)
				return "You go for the legs. It folds, and drags itself off, and never comes back. Mood +8.",
			"lose":func():
				s.wound = maxi(s.wound,1)
				return "It's so much stronger. Health -%d. You get the door shut on its arm." % hurt(20,30)})
	if s.can_flee():
		choice({"label":"Drive, now","pct":75,"hint":"In the dark, with it on the step.",
			"win":func():
				s.night_drive()
				s.jobs.wear = mini(100,s.jobs.wear+6)
				return "It falls off at the first bend. You drive till you're shaking too hard to steer. The camper took a beating.",
			"lose":func():
				s.night_drive()
				s.jobs.wear = mini(100,s.jobs.wear+15)
				return "It holds on for a long time, scraping. The rear window is gone when you stop. The camper took a bad beating. Health -%d." % hurt(6,10)})

# ---------- The one who points ----------

func pointer(warned: bool) -> void:
	at_window("monster_pointer",1.9,2.5,false,0.3,0.62)
	h.nightfx.later(5.0,func(): shadow("passenger_older_man",1.75,0.8,2))
	sound("growl",-6.0)
	card("The one who points",dog_line(warned,"A dead man in a flannel shirt stands behind the camper with one arm out, pointing at it. His mouth is open. Somewhere in the trees, something answers him."))
	var hide = s.chance(55,[[not lit(),10,"it's dark inside"],[s.painted,10,"the windows are blacked out"],[warned,5,"the dog warned you"]])
	choice({"label":"Kill the lights and hope","sleep":true,"pct":hide.pct,"reasons":hide.reasons,
		"win":func(): return "After an hour his arm drops. He wanders off. The answers in the trees stop.",
		"lose":func():
			pointer_called = h.day
			s.change_mood(-6)
			return "He keeps pointing until dawn. When you look out, he's still there, arm up, and there are tracks of many feet in the frost. They'll be back tonight. Mood -6."})
	if s.gear.offer_any(["Hand saw","Pocketknife"]):
		var quick = s.chance(65,[[s.has_trait("guard"),15,"Marcus goes with you"]])
		choice({"label":"Go out and silence him","pct":quick.pct,"reasons":quick.reasons,
			"win":func(): return "He doesn't turn from the camper even when you're beside him. It's quiet after.",
			"lose":func():
				pointer_called = h.day
				var dmg := hurt(8,14)
				return "He screams when you come close. Others answer. You get back inside. Health -%d. They'll come tomorrow night." % dmg})
	if s.can_flee():
		choice({"label":"Drive on in the dark","pct":80,"win":func():
			s.night_drive()
			s.energy_debt += 1
			return "You leave him pointing at an empty clearing. You'll sleep late tomorrow.",
			"lose":func():
				s.night_drive()
				s.jobs.wear = mini(100,s.jobs.wear+8)
				return "You clip something in the dark. The camper pulls left now. The camper took a beating."})

func horde(warned: bool) -> void:
	pointer_called = -1
	var from_road: bool = s.horde.active and s.horde.dist <= 0
	s.horde.after_attack()
	shadow("passenger_older_man",1.75,0.8,5)
	h.nightfx.later(2.0,func(): h.play_door_rattle())
	h.nightfx.later(3.5,func(): h.nightfx.thumps("roof",3))
	sound("growl",0.0)
	card("They came",dog_line(warned,("The horde from the road caught up with you. " if from_road else "They followed the pointing. ") + "Shapes pass the curtains one after another. Hands on the walls. Too many to count."))
	var dark = s.chance(45,[[s.reinforced_night == h.day,20,"the door is reinforced"],[warned,10,"the dog warned you"],[lit(),-15,"light leaks out"]])
	choice({"label":"Go dark until they pass","sleep":true,"pct":dark.pct,"reasons":dark.reasons,
		"win":func():
			s.change_mood(-6)
			return "It takes hours. They push and lean and move on. Mood -6.",
		"lose":func():
			var lost: String = ev.lose_random(2)
			return "They break the side window and pull out what they can reach (%s). Health -%d." % [lost,hurt(8,14)]})
	if s.gear.offer("Flare"):
		choice({"label":"Throw the flare far down the road","pct":85,"win":func():
			s.gear.use_up("Flare")
			return "They turn, one by one, and shuffle after the red light. You breathe again.",
			"lose":func():
				s.gear.use_up("Flare")
				return "Half of them go. The rest stay. Health -%d." % hurt(6,10)})
	if h.tape > 0:
		choice({"label":"Tape the door and window seams","cost":{"tape":1},"pct":70,"win":func(): return "The tape holds. The door holds. Morning comes.",
			"lose":func(): return "The window gives. Health -%d." % hurt(8,12)})
	if s.can_flee():
		choice({"label":"Drive through them","pct":65,"win":func():
			s.night_drive()
			s.jobs.wear = mini(100,s.jobs.wear+10)
			return "Bodies thump off the bumper. You don't stop. The camper took a beating.",
			"lose":func():
				s.night_drive()
				s.jobs.wear = mini(100,s.jobs.wear+18)
				return "Something goes under a wheel and the camper bucks. You get out, but it's badly hurt. The camper took a bad beating. Health -%d." % hurt(5,9)})

# ---------- A child crying ----------

func child() -> void:
	sound("cry",-8.0)
	card("A child crying","From the trees: a child crying. It goes on and on, the same way each time, like a sob that starts over.")
	choice({"label":"Stay inside","sleep":true,"win":func():
		s.change_mood(-6)
		return "It goes on for an hour. Then it stops in the middle of a breath. Mood -6."})
	var kind: String = ev.light_label()
	if kind != "":
		var go = s.chance(55,ev.light_mods(kind) + [[h.has_dog and s.dog_hurt == 0,10,"the dog goes with you"]])
		choice({"label":"Go and look, with the %s" % kind,"pct":go.pct,"reasons":go.reasons,
			"win":func():
				ev.spend_light(kind)
				var thing: String = ev.random_loot(2)
				return "A cassette recorder tied to a tree, the tape looping. Someone set a lure and never came back for it. Their pack is under the tree: %s." % thing,
			"lose":func():
				ev.spend_light(kind)
				at_window("monster_pointer",1.9,2.0,false,0.3,0.62)
				var dmg := hurt(10,16)
				return "It's a cassette recorder tied to a tree. It's bait, and the thing that set it is standing right behind you. You run. Health -%d." % dmg})
	if s.gear.offer_any(["Radio","Walkie-talkie"]):
		choice({"label":"Listen closer on the radio","win":func():
			s.change_mood(-2)
			return "The crying is on the radio too, on every band, perfectly in time. You switch it off. Mood -2."})

# ---------- The water jug freezes ----------

func freeze() -> void:
	card("The water jug freezes","A hard frost. Ice creeps up the inside of the windows, and the water jug starts to tick as the water in it turns to ice.")
	var losing: int = mini(h.water,h.rng.randi_range(3,6))
	choice({"label":"Let it freeze","sleep":true,"win":func():
		var lost: int = -s.give("water",-losing)
		return "The jug splits along the seam. %d liters of ice on the floor by morning." % lost})
	if h.blankets > 0: choice({"label":"Wrap the jug in the blanket","win":func():
		var lost: int = -s.give("water",-1)
		s.change_mood(-2)
		return "The jug keeps. You don't. A cold night without the blanket. Water -%d, mood -2." % lost})
	if s.gear.can_light():
		choice({"label":"Keep the stove going","win":func():
			if not s.gear.light_fire(): return "Your fingers are too cold. %d liters freeze." % -s.give("water",-losing)
			s.stove_day = h.day
			h.set_stove(true)
			return "You feed the stove every two hours. Nothing freezes. Not much sleep, either."})
	if true:
		choice({"label":"Take the jug into your sleeping bag","pct":70,"win":func():
			s.change_mood(-2)
			return "You sleep curled round twenty liters of nearly-ice. It keeps. Mood -2.",
			"lose":func():
				var lost: int = -s.give("water",-2)
				return "The cap leaks. You wake soaked. Water -%d, health -%d." % [lost,hurt(3,5)]})

# ---------- Mornings after ----------

func morning() -> bool:
	if tainted_eaten > 0:
		var portions := tainted_eaten
		tainted_eaten = 0
		if s.roll(mini(90,40+portions*15)):
			s.sick = maxi(s.sick,2)
			card("Bad meat","You wake with cramps and a sour taste. The meat from the white-eyed deer. It looked wrong. It was wrong.")
			if s.medicine > 0:
				choice({"label":"Take medicine","cost":{"medicine":1},"win":func():
					s.sick = 1
					return "It takes the edge off. One bad day instead of two."})
			choice({"label":"Drink and wait","win":func():
				h.health = maxi(0,h.health-6)
				h.update_status()
				return "You spend the morning bent double. Health -6. You're sick."})
			return true
	if bear_marks:
		bear_marks = false
		card("Claw marks","In daylight the side of the camper is scored with five long marks, deep in the metal. There's fur in the broken window frame.")
		choice({"label":"Patch the window","cost":{"tape":1},"win":func(): return "Tape and a piece of cardboard. It will do."})
		choice({"label":"Leave it","win":func():
			s.change_mood(-4)
			return "The wind whistles through the hole all day. Mood -4."})
		return true
	if bite_days > 0:
		bite_days += 1
		if bite_days == 3:
			bite_days = 0
			card("The bite","The bite on your ankle has turned dark and hot. The skin around it is shiny and tight.")
			if s.medicine > 0:
				choice({"label":"Take the medicine","cost":{"medicine":1},"pct":85,"win":func(): return "By evening the heat has gone out of it. You were lucky.",
					"lose":func():
						s.sick = maxi(s.sick,2)
						return "It helps, but not enough. Fever. You're sick."})
			if s.gear.offer("Antiseptic"):
				choice({"label":"Clean it out with antiseptic","pct":75,"win":func():
					s.gear.use_up("Antiseptic")
					return "It hurts more than the bite did. Then it starts to heal.",
					"lose":func():
						s.gear.use_up("Antiseptic")
						s.sick = maxi(s.sick,2)
						return "Too late for that. Fever by noon. You're sick."})
			choice({"label":"Hope it passes","pct":35,"win":func(): return "It passes. Somehow.",
				"lose":func():
					s.sick = maxi(s.sick,3)
					h.health = maxi(0,h.health-10)
					h.update_status()
					return "It doesn't pass. Fever, shaking, a red line up your leg. Health -10. You're sick."})
			return true
	return false
