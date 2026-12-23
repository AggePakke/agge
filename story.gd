extends RefCounted
# Still Here v57: a story to follow (Agge). Your brother Cal left a voicemail
# before the lines went down: drive north, find Whitefish Island, he will
# wait there and leave marks on the way. The run is still chance, but the
# beats come in order, each inside a window of days that moves every run:
# his mark on a sign, his jacket and a note, his voice on the radio, his
# empty car, a last note at the shore. What became of him is decided when
# the run begins and only shown at the end.

var s
var h
var step := 0           # next beat to show
var next_day := 0       # earliest day for it
var fate := ""          # "alive", "turned", "gone"
var heard := false
var found_car := false
# v0.92: everything the phone ever said [day, who, "cal"/"me"/..., words], and
# what you told the neighbour on the campsite the day before ("gave","lied").
var phone := []
var neighbour := ""
var neighbour_met := false
var clips := []         # what you kept: {day, kind, title, text}
var traces := []        # every sign of Cal, one line each
var folk := []          # everyone met: {id, name, sprite, day, says, notes}
var fresh := ""         # which part of the book is new
var letter := []        # a letter waiting to be read [words, from]
var phone_day := 0      # the last morning the phone had something
var next_sign := 0
var signs_seen := 0
var letters_used := []
var traces_used := []
var news_used := []
var tells := ["breath","arm"]   # the two signs that mean something this run (people.gd)
var false_tell := "light"       # and the one a caller swears by
var tells_told := 0

const BEATS := [
	# [min day, max day, kind]
	[3,6,"mark"],
	[6,11,"jacket"],
	[10,16,"radio"],
	[15,22,"car"],
	[22,40,"shore"],
	[26,44,"fresh"],
	[32,50,"camp"],
]

func setup(survival) -> void:
	s = survival
	h = survival.h
	var r: float = h.rng.randf()
	fate = "alive" if r < 0.5 else ("turned" if r < 0.75 else "gone")
	next_day = h.rng.randi_range(BEATS[0][0],BEATS[0][1])
	var before: Dictionary = preload("res://prologue.gd").carry
	phone = before.get("phone",[]).duplicate(true)
	neighbour = str(before.get("neighbour",""))
	neighbour_met = false
	clips.clear()
	traces.clear()
	letter = []
	phone_day = 0
	next_sign = 0
	signs_seen = 0
	letters_used.clear()
	traces_used.clear()
	news_used.clear()
	var signs: Array = preload("res://people.gd").SIGNS.duplicate()
	for i in range(signs.size()-1,0,-1):
		var j: int = h.rng.randi() % (i+1)
		var t = signs[i]
		signs[i] = signs[j]
		signs[j] = t
	tells = signs.slice(0,2)
	false_tell = signs[2]
	tells_told = 0
	folk = before.get("folk",[]).duplicate(true)
	fresh = ""

# The opening, after you get away from the house.
const VOICEMAIL := [
	"It's Cal. Don't call back, the lines are going down.",
	"The dead are getting up. One bite and you're one of them, so don't let anybody in who's been bitten.",
	"I'm driving to Whitefish Island, up north. There are people there, and those things can't cross the water.",
	"Take the camper and drive north on 71. I'll paint a C and an arrow along the road, so you can follow me.",
	"I'll wait for you. Bring the dog. Bring-"]

# The phone as a thing is for people; tests that press buttons get the card.
func real_phone() -> bool:
	return h.get_tree().current_scene == h or OS.get_environment("STILL_HERE_PHONE") == "1"

func hear_voicemail() -> void:
	s.morning_active = true
	h.event_active = true
	var p = h.phone_up()
	p.clock_text = "23:52"
	p.charge = 44
	p.signal_bars = 1
	h.message.text = ""
	await h.get_tree().create_timer(2.2).timeout
	await p.buzz(1)
	await p.voicemail("Cal",VOICEMAIL)
	while true:
		var pick: int = await p.choose(["Start the engine","Play it again"])
		if pick == 0: break
		s.change_mood(3)
		await p.replay()
	await p.sink()
	s.morning_active = false
	h.event_active = false
	h.v4.opening_drive()

# Mornings two to four the phone still gets something. On the fifth it's glass.
func morning_phone() -> void:
	phone_day = h.day
	if h.day >= 5:
		if h.day == 5:
			clip("the phone","Dead","Held the button for a minute. Nothing. I put it in the glovebox, face down. Whitefish, Cal. I don't need a phone to know that.")
			h.message.text = "The phone is dead. There will be no more messages from Cal, but you know where he is going: Whitefish Island."
		return
	var m: Array = preload("res://signs.gd").PHONE[h.day]
	h.event_active = true
	var p = h.phone_up()
	p.charge = m[2]
	p.clock_text = m[3]
	p.signal_bars = 1 if h.day < 4 else 0
	await p.buzz(2)
	var words: Array = m[1].duplicate()
	if h.day == 2 and tells_told == 0:
		var t: Array = preload("res://signs.gd").TELLS[tells[0]]
		tells_told = 1
		words.append(["alert",str(t[1])])
		clip("the phone",str(t[0]),str(t[1]))
	await p.read(m[0],words)
	h.event_active = false
	if h.day == 4: h.message.text = "The phone is almost dead. Cal is on Whitefish Island. Look for the letter C along the road."

func show_letter() -> void:
	var l := letter.duplicate()
	letter.clear()
	preload("res://letter.gd").new().read(h,str(l[0]),str(l[1]))

func prologue() -> void:
	if real_phone():
		hear_voicemail()
		var first: String = s.apply_start()
		add_page("Cal","The dead are walking. One bite is enough. Cal has gone to Whitefish Island in the north, where they can't cross the water, and he is waiting for me there. He marks the road with a C and an arrow. The camper has to get me that far." + ((" " + first) if first != "" else "") + "\n\n" + " ".join(s.diary_hints(0)))
		return
	s.jobs.open_card("Voicemail","One bar of signal. One message, an hour old. Cal's voice, out of breath:\n\"It's me. Don't call back, the lines are going. Listen. Drive north on 71. There's an island on Lake of the Woods, Whitefish. A fire tower. They're taking people. I'll wait for you there, and I'll leave marks on the way so you know I made it. C, and an arrow. Bring the dog. Bring-\"\nThe message ends there.")
	s.add_choice({"label":"Play it again","win":func():
		s.change_mood(3)
		return "You play it until you know it by heart. North on 71. Whitefish. Mood +3."})
	s.add_choice({"label":"Start the engine","win":func():
		s.hide_card()
		s.morning_active = false
		h.event_active = false
		h.v4.opening_drive()
		return null})
	# v69 (B): the first page holds the first note to self, so day 1 has
	# something to go on before the first night.
	var start_line: String = s.apply_start()
	add_page("Cal","The dead are walking. One bite is enough. Cal has gone to Whitefish Island in the north, where they can't cross the water, and he is waiting for me there. He marks the road with a C and an arrow. The camper has to get me that far." + ((" " + start_line) if start_line != "" else "") + "\n\n" + " ".join(s.diary_hints(0)))

# Something to keep between the pages: a letter, a line off the radio.
func clip(kind: String, title: String, text: String) -> void:
	clips.append({"day":h.day,"kind":kind,"title":title,"text":text})
	fresh = "clip"
	s.diary_unread = true

func trace(text: String) -> void:
	traces.append("Day %d. %s" % [h.day,text])
	s.diary_unread = true

# Somebody told you their name. notes: what became of it.
func meet(p: Dictionary, note := "") -> void:
	if p.is_empty(): return
	for one in folk:
		if one.id == p.id:
			if note != "": one.notes.append("Day %d. %s" % [h.day,note])
			return
	folk.append({"id":p.id,"name":p.name,"sprite":p.get("sprite",""),"day":0 if h.before() else h.day,"says":p.get("intro",""),"notes":[note] if note != "" else []})

func add_page(title: String, text: String) -> void:
	fresh = ""
	s.diary.append({"day":h.day,"title":title,"text":text,"delta":{},"lost":[],"found":[]})
	s.diary_unread = true

# After each drive: maybe the next beat, as a note when you stop.
func on_drive() -> bool:
	if step >= BEATS.size(): return false
	var b: Array = BEATS[step]
	if h.day < next_day: return false
	if h.day < int(b[1]) and not s.roll(55): return false
	match str(b[2]):
		"mark":
			s.jobs.pending_note = "Somebody has painted an orange C and an arrow on a road sign. The arrow points north. Cal was here!"
			add_page("A mark","A C and an arrow on the back of a road sign. Orange paint. He made it this far.")
			trace("The first one: a C and an arrow, orange paint, on the back of a road sign.")
			s.change_mood(6)
		"jacket":
			s.jobs.pending_note = "Cal's green jacket hangs on a fence post by the road. There is a note in the pocket: \"I'm out of gas. I'm walking to the marina at Nestor Falls. There are boats there. -C\""
			add_page("His jacket","Cal's jacket at a gas station. He's on foot now, heading for a marina. I took the jacket.")
			trace("His green jacket on a fence post. He's on foot, heading for the marina at Nestor Falls.")
			letter = ["Low on gas. Walking to the marina at Nestor Falls. Boats there.","C"]
			clip("a note in his jacket","From Cal","Low on gas. Walking to the marina at Nestor Falls. Boats there. -C")
			s.goals.lead = 3
			s.change_mood(4)
		"radio":
			heard = false
			# v68 (continuity): without a radio of your own, the voice finds you
			# on someone else's.
			if h.owns("Radio"):
				s.jobs.pending_note = "The radio is quiet when you turn it on, but there's a new channel, very faint. Listen tonight."
			else:
				var line := radio_line(true)
				s.jobs.pending_note = "On a picnic table by the road, someone's battery radio is still on, turned to a channel you've never heard. " + line
		"car":
			car_card()
			advance()
			return true
		"shore":
			var t := "Nailed to a pine by the road, a plastic sleeve with a note inside: \"Made it to the shore. The marina boats are gone. Waiting at the old fish camp for a way across. If you get here, three flashes. -C\""
			if fate == "turned": t = "Nailed to a pine by the road, a plastic sleeve with a note inside: \"Made it to the shore. Boats are gone. Waiting at the old fish camp. Cut my hand on the ramp, it's nothing. Three flashes if you get here. -C\" The writing gets worse toward the end."
			if fate == "gone": t = "Nailed to a pine by the road, a plastic sleeve. The note inside is soaked through; you can read only \"-C\" and a date three weeks old."
			s.jobs.pending_note = t
			trace("A note in a plastic sleeve by the road. "+{"alive":"He's at the old fish camp.","turned":"He's at the old fish camp. He cut his hand.","gone":"Three weeks old."}[fate])
			add_page("The shore","Another note from Cal by the road." + {"alive":" He's waiting at a fish camp.","turned":" He's waiting at a fish camp. He cut his hand. He says it's nothing.","gone":" Three weeks old. I don't know what that means."}[fate])
		"fresh":
			# v69 (night list C14): close now. He was here this morning.
			match fate:
				"alive":
					s.ach("warm_ashes")
					s.jobs.pending_note = "A fire by the road, still warm. A C carved into the pine beside it, the wood still white. He was here this morning."
					trace("A fire, still warm. The C was cut this morning.")
					add_page("Warm ashes","His fire was still warm. I missed him by hours. Hours.")
					s.change_mood(6)
				"turned":
					s.ach("warm_ashes")
					s.jobs.pending_note = "A fire by the road, still warm. A C carved into the pine beside it, crooked, and a dark handprint on the bark under it."
					trace("A fire, still warm. A crooked C, and a dark handprint under it.")
					add_page("Warm ashes","His fire was still warm. There was blood on the tree. I tell myself it's from the cut on his hand.")
					s.change_mood(-3)
				_:
					s.jobs.pending_note = "A fire ring by the road, cold and old. Someone carved a C into the pine, but the cut has gone gray. Months, maybe."
					trace("An old C on a pine. The cut has gone gray.")
					add_page("Cold ashes","An old C on a tree. Old enough that it might not be his at all.")
		"camp":
			# v69 (D): the fish camp, at last. What you find there is his fate,
			# told before the end so the end can land.
			s.ach("fish_camp")
			if h.music != null: h.music.play("cal")
			match fate:
				"alive":
					s.jobs.pending_note = "A track off the road leads to the old fish camp. Cold fire pit, a tarp folded neatly. On the door, in orange paint: a C, and an arrow pointing out over the water. He found a boat."
					add_page("The fish camp","The fish camp. He was here, and he left over the water. The arrow points at the islands. He's ahead of me.")
					s.change_mood(10)
				"turned":
					s.jobs.pending_note = "A track off the road leads to the old fish camp. The door of the cabin is wired shut from the outside. A bandage in the grass, brown with old blood. On the door, in his handwriting: \"DON'T. Keep going. -C\" Something inside moves when it hears you. You don't open it."
					add_page("The fish camp","I found the fish camp. I didn't open the door. He told me not to, and I did what he said for once.")
					s.change_mood(-12)
				_:
					s.jobs.pending_note = "A track off the road leads to the old fish camp. Empty, and for a long time. No marks, no fire, no note. Whatever happened to Cal happened somewhere else."
					add_page("The fish camp","The fish camp is empty. No C, no arrow. Maybe he never got this far. Maybe he went another way.")
					s.change_mood(-4)
	advance()
	return false

func advance() -> void:
	step += 1
	if step < BEATS.size():
		var b: Array = BEATS[step]
		next_day = maxi(h.day + 2, h.rng.randi_range(int(b[0]),int(b[1])))

# The radio beat: Cal's voice, once, on the new channel.
func radio_line(now: bool = false) -> String:
	if (step < 3 and not now) or heard: return ""
	heard = true
	trace("His voice on the radio. He's waiting for a boat.")
	if h.music != null: h.music.play("cal")
	add_page("His voice","Cal on the radio. Alive, or he was when he said it. He's waiting for a boat.")
	s.change_mood(8)
	return "On the new channel, through the hiss, a voice you'd know anywhere: \"...if anyone from Bemidji is listening, I'm at the fish camp north of the narrows. I'm OK. I'm waiting for a boat. If you- if you hear this, it's Cal. I'm still waiting.\" Then static. Mood +8."

func car_card() -> void:
	found_car = true
	trace("His blue Corolla in the ditch. The keys were in it. No blood.")
	s.jobs.open_card("Cal's car","In the ditch past the bridge: Cal's blue Corolla, nose down, driver's door open. The keys are in it. No blood. On the passenger seat, a road atlas, and the old plaid blanket you gave him.",h.open_stop)
	h.pines.picture(s,"car")
	s.add_choice({"label":"Search the car","hint":"Whatever he left behind.","win":func():
		var lines := ["You sit in his seat for a minute before you can do anything."]
		var f: int = s.give("food",s.rng_int(1,2))
		if f > 0: lines.append("Two tins under the seat. Food +%d." % f)
		if not "story" in s.goals.pages:
			lines.append("In the atlas: " + s.goals.find_page("story").trim_prefix("You also find "))
		else:
			lines.append("In the atlas, the lake is circled in his handwriting.")
			s.goals.lead = 3
		add_page("His car","Cal's car in a ditch. Empty. Keys in it. He walked on from here.")
		return " ".join(lines)})
	s.add_choice({"label":"Take the blanket and go","win":func():
		s.give("blankets",1)
		s.change_mood(3)
		add_page("His car","Cal's car in a ditch. I only took the blanket. I couldn't look through his things.")
		return "It still smells of him, and of the dog. Emergency blanket +1. Mood +3."})

# A line for the endings.
func ending_line(id: String) -> String:
	match id:
		"island":
			match fate:
				"alive": return " On the dock, waving with both arms, is Cal." if step >= 3 else " Someone on the dock calls your name. It's Cal."
				"turned": return (" You know where Cal is. You don't tell them about the cabin." if step >= 7 else " In the tower's logbook, near the end, in Cal's handwriting: \"Bitten at the fish camp. Didn't tell them. Going back out so I don't-\" You stop reading.")
				_: return " You ask everyone for Cal. Nobody has seen him. You leave a C and an arrow on the dock, pointing at the tower, just in case."
		"ferry", "ferry_alone", "convoy":
			if step >= 7: return {"alive":" Somewhere out on the water, Cal made it across too. You're sure of it.","turned":" You don't talk about the fish camp. Not to anyone.","gone":" You never found out what happened to Cal."}[fate]
			return " You never found out what happened to Cal." if fate != "alive" else " On the far side, a list of names on a board. Cal's isn't on it. Somewhere north, he is still waiting at a fish camp."
	return ""
