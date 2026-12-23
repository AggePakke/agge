extends RefCounted
# Still Here v0.92 (Agge): the goal is never on the screen, but the world keeps
# bringing it up. Small signs of Cal, letters from people who met him, and the
# news: what the sickness does, the weather, the roads. Some of the news is
# wrong, and nobody says which. What you find is kept in the book.
# Order and chance live here; what has been used is stored in story.gd, so it
# follows the save.

# Small things along the road, by the kind of place ("" fits anywhere).
const TRACES := [
	["","A C and an arrow in orange on the back of a road sign. You only see it because you looked back."],
	["","Orange paint on a guardrail: an arrow, and a drip where he waited too long."],
	["","A bus shelter. Scratched into the bench: a C, and under it, HURRY UP."],
	["","A row of stones on the shoulder, laid out as an arrow. A child could have done it. You know it wasn't a child."],
	["","A mailbox with the flag up. Inside, nothing but a C drawn on the back of a gas receipt."],
	["","An empty beer can on a post, the brand he always buys. There's an arrow pressed into the tin."],
	["lake","A C cut into the planks of a jetty, and an arrow along the shore. The splinters are still pale."],
	["lake","A fish skeleton on a flat rock, picked clean, the head pointing north. He used to do that to annoy you."],
	["woods","A strip of orange tape around a birch, and a C in marker. The next birch has one too."],
	["woods","A log somebody sat on. Next to it, whittled down to nothing, a stick, and a C in the bark."],
	["mountains","On the rock wall by the lookout, as high as a tall man can reach: a C and an arrow."],
	["mountains","A pile of stones with a tin on top. In the tin, a C and an arrow on a page from a road atlas."],
	["campground","The number on site 14 has been painted over in orange: a C, and an arrow."],
	["campground","Three tin plates under the table, washed and stacked. A C scratched in the top one. He always did the dishes."],
	["roadside","Orange paint on the old asphalt, long as a car: a C, and an arrow that points up the road."],
	["house","A C in the dust on the kitchen window, drawn from the inside. An arrow. A smile."],
	["house","On the door frame, under the marks for how tall the children were: a C, and an arrow."],
]
# From people who met him: [where it was, what it says, who wrote it].
const LETTERS := [
	["In a jam jar on a fence post","A man with orange paint on his hands slept in our barn. He fixed the pump and wouldn't take anything for it. Said he had an island to get to.","Ruth"],
	["Taped inside a phone booth","The man drew me a C with a arrow. Its so somebody can find him he said. I am nine and I am waiting for my mom.","Lily"],
	["Under a stone on a gas pump","I gave him half a tank and he gave me his watch. I don't want it. It's in the drawer. If you're the one he keeps looking back for, take it.","Walt"],
	["Pinned to a clinic door","Stitched his thumb. He whistled the whole time, the same three notes. Gave his last tin to a kid outside. If you know him, tell him he's an idiot.","Nurse on duty"],
	["In a plastic sleeve on a motel door","A man sat against this door all night so the rest of us could sleep. He left before breakfast. Don't paint over the C.","Room 6"],
	["Nailed to a bridge rail","They say Whitefish takes you if you can do something. He can fix a motor. I can't do anything. I'm going anyway.","D."],
	["On the back of a church bulletin","DON'T GO TO WHITEFISH. My cousin heard it burned.\n\nIt didn't. That's the stove in the tower. I can see the smoke.","two different hands, the second one Cal's"],
]
# [first day, last day, title, words]
const NEWS := [
	[1,4,"It starts with sleep","It starts with sleep, the station says. If somebody sleeps through breakfast, put a door between you."],
	[1,5,"The roads","Highway 2 is shut at the river. 71 is open northbound. For now, says the man, and then he says it again."],
	[2,7,"Buses","Buses leave Bemidji for the north tomorrow at noon. One bag each."],
	[3,8,"A caller's advice","They can't see you if you stand still, a caller says. His cousin tried it."],
	[4,10,"Three flashes","A fishing boat saw a light on Whitefish Island last night. Three flashes, a pause, three flashes."],
	[6,13,"Still no buses","People are still waiting in Bemidji. June reads their names. It takes a while."],
	[8,14,"About standing still","The caller who said to stand still. June says: don't."],
	[8,18,"What June knows","Whitefish has a stove, a fire tower and a ranger. June says that's all she knows, and that it's more than most places have."],
	[9,20,"Garlic","A woman swears by garlic on the door handles. She's been safe for a week. She stops in the middle of a word."],
	[10,22,"Cold air","Cold air coming down over the lake. The man at the weather desk is in a tent, by the sound of it."],
	[13,28,"The shore towns","The ones from the shore towns walk into the lake up to the chest. They stand there. They don't swim."],
	[15,30,"A postcard","June reads a postcard: somebody keeps painting a letter C along 71. If it's you, she says, people are following it."],
	[18,40,"Boats only","No ferry goes to Whitefish. You bring your own boat, or you wave from the beach."],
]

# v0.96 (Agge): what the news teaches you to look for at the door. Two of these
# are true in any one run (story.tells); the phone brings the first, the radio
# or a notice by the road the second. Later a caller swears by a wrong one, and
# a few days after that June takes it back.
# [name in the book, on the phone, on the radio, on a pole]
const TELLS := {
	"breath":["How they breathe","Early signs: rapid, shallow breathing at rest. Do not let them in.","It goes for the lungs first, says a doctor. Watch the shoulders. If they breathe like they've been running, and they haven't, keep it shut.","IT STARTS IN THE LUNGS. WATCH HOW THEY BREATHE."],
	"arm":["What they hold on to","Early signs: guarding or hiding one arm. Do not let them in.","They look after the place where it got them, says a nurse from Duluth. Nobody holds on to a healthy arm.","ASK YOURSELF WHY THEY'RE HOLDING THAT ARM."],
	"light":["Where they look","Early signs: turning away from light. Do not let them in.","It gets into the eyes, the station says. They can't take light. They won't look at you for long either.","THEY CAN'T STAND THE LIGHT. SEE WHERE THEY LOOK."],
	"sway":["How they stand","Early signs: loss of balance. Do not let them in.","The balance goes before anything else, says a medic. Like somebody on a boat. Give them a minute and see if they stand still.","CAN THEY STAND STILL? LOOK TWICE."]}

# The second true sign, the wrong one, and June about the wrong one.
static func tell(st, on_pole := false) -> String:
	var d: int = st.h.day
	if st.tells_told < 2 and d >= 2+st.tells_told:
		var t: Array = TELLS[st.tells[st.tells_told]]
		st.tells_told += 1
		st.clip("on a pole" if on_pole else "on the radio",str(t[0]),str(t[3 if on_pole else 2]))
		return ("A notice on a pole, from somebody official. %s" % t[3]) if on_pole else str(t[2])
	if on_pole: return ""
	if st.tells_told == 2 and d >= 7:
		st.tells_told = 3
		var words := "A caller swears by his own rule. %s He's certain, he says. He sounds certain." % {"breath":"It's the breathing, he says, quick and shallow.","arm":"It's the ones who hold an arm.","light":"It's the ones who won't look at you.","sway":"It's the ones who can't stand still."}[st.false_tell]
		st.clip("on the radio","A caller's rule",words)
		return words
	if st.tells_told == 3 and d >= 13:
		st.tells_told = 4
		var words := "June, about that caller's rule. People are cold and tired and scared, she says. It doesn't mean a thing. Forget it."
		st.clip("on the radio","Forget the caller",words)
		return words
	return ""

# Up to the shore he is alive as far as anybody knows; after that his own
# story takes over (story.gd BEATS).
static func open_road(st) -> bool: return st.step >= 1 and st.step <= 4

# After a drive, when nothing else has happened. Returns the line for the stop.
static func on_drive(st) -> String:
	var s = st.s
	var h = st.h
	if h.day >= 4 and st.tells_told < 2: return tell(st,true)
	if not open_road(st) or h.day < st.next_sign: return ""
	if h.day < st.next_sign+2 and not s.roll(60): return ""
	st.next_sign = h.day+h.rng.randi_range(2,3)
	st.signs_seen += 1
	# Every third one is a person's own words.
	if st.signs_seen % 3 == 2:
		for i in LETTERS.size():
			if i in st.letters_used: continue
			st.letters_used.append(i)
			var l: Array = LETTERS[i]
			st.letter = [str(l[1]),str(l[2])]
			st.clip("a letter","From "+str(l[2]) if str(l[2]).length() < 16 else "Two hands",str(l[1]))
			s.change_mood(3)
			return "%s: a letter." % l[0]
	var fits := []
	for i in TRACES.size():
		if not i in st.traces_used and (TRACES[i][0] == "" or TRACES[i][0] == s.place.kind): fits.append(i)
	if fits.is_empty(): return ""
	# The ones that belong to this kind of place come first.
	var own := fits.filter(func(i): return TRACES[i][0] != "")
	if not own.is_empty(): fits = own
	var pick: int = fits[h.rng.randi() % fits.size()]
	st.traces_used.append(pick)
	st.trace(str(TRACES[pick][1]))
	s.change_mood(2)
	return str(TRACES[pick][1])

# A line of news you haven't heard, or "".
static func radio(st) -> String:
	var known := tell(st)
	if known != "": return known
	var fits := []
	for i in NEWS.size():
		if not i in st.news_used and st.h.day >= int(NEWS[i][0]) and st.h.day <= int(NEWS[i][1]): fits.append(i)
	if fits.is_empty(): return ""
	var pick: int = fits[st.h.rng.randi() % fits.size()]
	st.news_used.append(pick)
	st.clip("on the radio",str(NEWS[pick][2]),str(NEWS[pick][3]))
	return str(NEWS[pick][3])

# What the phone still gets before it dies: [who, messages, battery, clock].
const PHONE := {
	2:["Emergency alert",[["sys","EMERGENCY ALERT"],["alert","Stay indoors. Lock your doors. Do not travel. This message will repeat."]],31,"07:02"],
	3:["Cal",[["sys","Sent yesterday"],["cal","Past Bemidji. Roads are bad. I leave a C where I turn."],["cal","Don't stop for the ones who wave."]],14,"08:15"],
	4:["Cal",[["sys","Sent last night"],["cal","Whitefish. Don't forget. If this thing dies, look for the C."]],3,"07:48"],
}
