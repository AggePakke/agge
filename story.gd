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

# The opening, after you get away from the house.
func prologue() -> void:
	s.jobs.open_card("Voicemail","One bar of signal. One message, two days old. Cal's voice, out of breath:\n\"It's me. Don't call back, the lines are going. Listen. Drive north on 71. There's an island on Lake of the Woods, Whitefish. A fire tower. They're taking people. I'll wait for you there, and I'll leave marks on the way so you know I made it. C, and an arrow. Bring the dog. Bring-\"\nThe message ends there.")
	s.add_choice({"label":"Play it again","win":func():
		s.change_mood(3)
		return "You listen until the battery dies. North on 71. Whitefish. Mood +3."})
	s.add_choice({"label":"Start the engine","win":func():
		s.hide_card()
		s.morning_active = false
		h.event_active = false
		h.v4.opening_drive()
		return null})
	# v69 (B): the first page holds the first note to self, so day 1 has
	# something to go on before the first night.
	var start_line: String = s.apply_start()
	add_page("Cal","Cal left a message. North on 71, to an island with a fire tower. He'll leave marks: C and an arrow. I'm going." + ((" " + start_line) if start_line != "" else "") + "\n\n" + " ".join(s.diary_hints(0)))

func add_page(title: String, text: String) -> void:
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
			s.jobs.pending_note = "On the stop sign by the pumps, sprayed in orange: a C, and an arrow pointing north. The paint has run a little. Cal was here."
			add_page("A mark","A C and an arrow on a stop sign. Orange paint. He made it this far.")
			s.change_mood(6)
		"jacket":
			s.jobs.pending_note = "Hanging on a fence post by the road: Cal's green work jacket, the one with the burn on the sleeve. A note in the pocket: \"Low on gas. Walking to the marina at Nestor Falls. Boats there. -C\""
			add_page("His jacket","Cal's jacket at a gas station. He's on foot now, heading for a marina. I took the jacket.")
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
			add_page("The shore","Another note from Cal by the road." + {"alive":" He's waiting at a fish camp.","turned":" He's waiting at a fish camp. He cut his hand. He says it's nothing.","gone":" Three weeks old. I don't know what that means."}[fate])
		"fresh":
			# v69 (night list C14): close now. He was here this morning.
			match fate:
				"alive":
					s.ach("warm_ashes")
					s.jobs.pending_note = "A fire by the road, still warm. A C carved into the pine beside it, the wood still white. He was here this morning."
					add_page("Warm ashes","His fire was still warm. I missed him by hours. Hours.")
					s.change_mood(6)
				"turned":
					s.ach("warm_ashes")
					s.jobs.pending_note = "A fire by the road, still warm. A C carved into the pine beside it, crooked, and a dark handprint on the bark under it."
					add_page("Warm ashes","His fire was still warm. There was blood on the tree. I tell myself it's from the cut on his hand.")
					s.change_mood(-3)
				_:
					s.jobs.pending_note = "A fire ring by the road, cold and old. Someone carved a C into the pine, but the cut has gone gray. Months, maybe."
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
	if h.music != null: h.music.play("cal")
	add_page("His voice","Cal on the radio. Alive, or he was when he said it. He's waiting for a boat.")
	s.change_mood(8)
	return "On the new channel, through the hiss, a voice you'd know anywhere: \"...if anyone from Bemidji is listening, I'm at the fish camp north of the narrows. I'm OK. I'm waiting for a boat. If you- if you hear this, it's Cal. I'm still waiting.\" Then static. Mood +8."

func car_card() -> void:
	found_car = true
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
