extends Node
# Still Here v0.90: lying awake.
#
# On some quiet nights something wakes you and nothing is written anywhere.
# There is a sound, from somewhere. You can look (the curtain, the peephole,
# the back window), shut your eyes and only listen, strike a match, or lie
# still. What is out there was decided before the first sound, and the sound
# has nothing to do with it: the same steps can be a fox, nobody at all,
# somebody far off between the trees, something that waits until you have
# stopped looking, or, now and then, something right there.
#
# haunt.gd uses the same night for its longer stories.

const LOOKS := ["Peephole","Door","Rear window","Curtain"]
# Out of ten: how often each answer is the true one.
const ANSWERS := {"nothing":3,"harmless":2,"far":2,"later":2,"now":1}
# What you hear first, and where you would look for it.
const LEADS := {"walk":"curtain","handle":"lens","glass":"rear","roof":"curtain","call":"lens","breath":"curtain","hush":"rear","lock":"lens","back":"rear"}

# Where a shadow stands on the curtain: between the cat and the water jug.
const STAND := 0.55

var h
var rng := RandomNumberGenerator.new()
var active := false
var shut := false          # your eyes
var asleep := false        # you have given up on it: ears only, until it is over
var view := ""             # "", "lens", "rear", "curtain"
var match_left := 0.0
var looks := {}            # place -> how many times tonight
var shut_for := 0.0
var struck := 0
var knocked := 0           # how many times you have knocked back
var turning := false
var last_lead := ""
var forced := {}           # review and test menu: {"lead":..,"answer":..}
var told := {}             # what the last night was made of, for the tests
var on_look := Callable()  # func(place)
var on_match := Callable()
var on_knock := Callable()
var on_open := Callable()
var curtain_spot: Area3D
var flame: OmniLight3D
var tip: Label
var tip_layer: CanvasLayer
var tips_seen := false
var standing: Array = []   # figures that are only there while you look

func setup(host) -> void:
	h = host
	rng.randomize()
	h.add_child(self)
	curtain_spot = h.hotspot("Curtain",Vector3(-1.88,1.62,-0.55),Vector3(0.12,0.72,3.6))
	curtain_spot.visible = false
	flame = OmniLight3D.new()
	flame.light_color = Color("ffab5c")
	flame.omni_range = 3.4
	flame.light_energy = 0.0
	flame.light_specular = 0.0
	flame.shadow_enabled = true
	h.world.add_child(flame)
	tip_layer = CanvasLayer.new()
	tip_layer.layer = 6
	add_child(tip_layer)
	tip = Label.new()
	tip.add_theme_font_override("font",h.ui.font)
	tip.add_theme_font_size_override("font_size",18)
	tip.add_theme_color_override("font_color",Color("6f6a60"))
	tip.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	tip.offset_top = -60
	tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tip.hide()
	tip_layer.add_child(tip)

func gentle() -> bool:
	return h.pause_menu != null and h.pause_menu.gentle

# ---------- the night itself ----------

# script: a coroutine that plays the sounds. The night lasts as long as it does.
func run(script: Callable) -> void:
	h.nightfx.release()
	active = true
	shut = false
	asleep = false
	view = ""
	looks = {}
	shut_for = 0.0
	struck = 0
	knocked = 0
	extra = []
	match_left = 0.0
	curtain_spot.visible = true
	h.message.text = ""
	buttons()
	await script.call()
	await finish()

func finish() -> void:
	if view != "": step_back()
	tip.hide()
	h.clear_choices()
	curtain_spot.visible = false
	match_left = 0.0
	if h.nightfx.black.color.a < 0.9: await h.odd.eyes(true,1.3)
	flame.light_energy = 0.0
	leave()
	drop_figures()
	h.set_rear_curtains(false)
	h.sound.home(1.0)
	h.sound.shut = 0.0
	h.sound.awake = false
	active = false
	shut = false
	asleep = false
	on_look = Callable()
	on_match = Callable()
	on_knock = Callable()
	on_open = Callable()
	extra = []
	await wait(0.6)
	h.survival.continue_night()
	# The seat takes over from here; the lids open on it.
	var t: Tween = h.create_tween()
	t.tween_property(h.nightfx.black,"color:a",0.0,0.5)

func wait(seconds: float) -> void:
	await h.get_tree().create_timer(seconds,false).timeout

# A pause in the night. Falling asleep makes them shorter, never gone.
func beat(seconds: float) -> void:
	var left := seconds
	while left > 0.0:
		await h.get_tree().process_frame
		if h.pause_menu != null and h.pause_menu.is_open: continue
		left -= h.get_process_delta_time()*(1.8 if asleep else 1.0)

# Waits until something is true, but never longer than this.
func until(test: Callable, longest: float) -> bool:
	var left := longest
	while left > 0.0:
		if test.call(): return true
		await h.get_tree().process_frame
		if h.pause_menu != null and h.pause_menu.is_open: continue
		left -= h.get_process_delta_time()*(1.8 if asleep else 1.0)
	return test.call()

func _process(delta: float) -> void:
	if not active: return
	if shut or asleep: shut_for += delta
	h.sound.shut = move_toward(h.sound.shut,1.0 if shut or asleep else 0.0,delta*1.4)
	if match_left > 0.0:
		match_left -= delta
		var k := clampf(match_left/0.7,0.0,1.0)*clampf((4.4-match_left)/0.25,0.0,1.0)
		flame.light_energy = k*1.5*(0.88+0.12*sin(h.ticks*23.0)+0.06*sin(h.ticks*41.0))
		if match_left <= 0.0:
			flame.light_energy = 0.0
			buttons()

# ---------- what you can do ----------

func buttons() -> void:
	h.clear_choices()
	if not active or asleep or shut: return
	if view != "":
		h.button("Step back [Esc]",step_back,h.choices)
		return
	h.button("Shut your eyes [Space]",shut_eyes,h.choices)
	if h.survival.matches > 0 and match_left <= 0.0: h.button("Strike a match [M]",strike,h.choices)
	for one in extra: h.button(str(one[0]),one[1],h.choices)
	h.button("Go back to sleep",give_up,h.choices)
	for b in h.choices.get_children(): b.focus_mode = Control.FOCUS_NONE

# What this night in particular lets you do: [[words, func], ..]. [] takes it away.
var extra: Array = []
func offer(ways: Array) -> void:
	extra = ways
	if active and not turning: buttons()

func usable(area: Node) -> bool:
	return active and view == "" and not shut and not asleep and not turning and str(area.get_meta("label","")) in LOOKS

func click(label: String) -> void:
	if not active or shut or asleep or view != "" or turning: return
	match label:
		"Peephole": look("lens")
		"Rear window": look("rear")
		"Curtain": look("curtain")
		"Door":
			h.clear_choices()
			h.button("Look through the peephole",func(): look("lens"),h.choices)
			h.button("Knock back",knock_back,h.choices)
			if on_open.is_valid(): h.button("Open the door",open_up,h.choices)
			h.button("Leave it",buttons,h.choices)

# true when the night has used the key or click itself.
func input(event: InputEvent) -> bool:
	if not active: return false
	var press: bool = event.is_pressed() and not event.is_echo()
	if shut and press and (event is InputEventKey or event is InputEventMouseButton):
		if event is InputEventKey and event.keycode == KEY_ESCAPE: return false
		open_eyes()
		return true
	if event is InputEventMouseButton and press and event.button_index == MOUSE_BUTTON_RIGHT:
		if view != "": step_back()
		return true
	if not event is InputEventKey or not press: return false
	match event.keycode:
		KEY_ESCAPE:
			if view == "": return false
			step_back()
			return true
		KEY_SPACE: shut_eyes()
		KEY_M: strike()
		KEY_3: click("Peephole")
		KEY_7: click("Rear window")
		KEY_LEFT,KEY_RIGHT,KEY_A,KEY_D: return false
	return true

func shut_eyes() -> void:
	if shut or asleep or turning or view != "": return
	shut = true
	h.clear_choices()
	h.odd.eyes(true,0.22)
	if not tips_seen:
		tips_seen = true
		tip.text = "Any key opens them again."
		tip.show()

func open_eyes() -> void:
	if not shut: return
	shut = false
	tip.hide()
	# v0.97: shutting your eyes works. Until the time it doesn't.
	if view == "" and extra.is_empty() and shut_for > 5.0 and h.survival.current_event == "t_vigil" and h.director.habit("shut"): there_now()
	h.odd.eyes(false,0.30)
	buttons()

# You turn over and pull the blanket up. From here on you only hear it.
func there_now() -> void:
	var who := person_for()
	if who == null: return
	h.world.add_child(who)
	who.position = Vector3(0.10,0.0,-1.9)
	who.watch(h.camera.global_position,0.01,0.16)
	standing.append(who)
	h.nightfall.hold = true
	h.odd.light(1.1,0.25,0.02)
	h.sound.silence(4.0)
	await wait(1.5)
	await h.odd.eyes(true,0.08)
	if is_instance_valid(who): who.queue_free()
	h.nightfall.hold = false
	h.sound.put("creak",Vector3(0.2,0.1,-0.4),-6.0,0.75)
	h.survival.night_notes.append("I kept my eyes shut until it was over, like I always do. When I opened them it was standing there. It had waited.")
	await wait(0.5)
	if active and not shut and not asleep: await h.odd.eyes(false,0.25)

func give_up() -> void:
	if asleep or shut: return
	if view != "": step_back()
	asleep = true
	h.clear_choices()
	h.odd.eyes(true,1.6)

func strike() -> void:
	if shut or asleep or view != "" or match_left > 0.0 or h.survival.matches <= 0: return
	h.survival.matches -= 1
	struck += 1
	h.sound.put("strike",h.camera.global_position+Vector3(0.22,-0.25,-0.35),-2.0)
	flame.global_position = h.camera.global_position+Vector3(0.20,-0.22,-0.55)
	match_left = 4.4
	buttons()
	if on_match.is_valid(): on_match.call()
	elif h.survival.current_event == "t_vigil" and h.director.habit("match"):
		# Somebody blows it out.
		await wait(1.1)
		h.sound.put("breath",h.camera.global_position+Vector3(0.28,-0.05,-0.25),0.0,1.15,"Close")
		match_left = minf(match_left,0.02)
		h.sound.pulse = 0.9
		h.survival.night_notes.append("I lit a match and somebody blew it out.")

func knock_back() -> void:
	knocked += 1
	h.sound.put("rap",Vector3(1.55,1.25,1.1),-3.0,1.05,"Master")
	h.clear_choices()
	buttons()
	if on_knock.is_valid(): on_knock.call()

func open_up() -> void:
	h.clear_choices()
	buttons()
	if on_open.is_valid(): on_open.call()

func look(place: String) -> void:
	if view != "" or turning or shut or asleep: return
	if match_left > 0.0: match_left = 0.01
	view = place
	if place == "lens": h.nightfall.covered = 0.0
	looks[place] = int(looks.get(place,0))+1
	h.guest.clear()
	match place:
		"lens":
			h.guest.picture().texture = null
			h.show_lens()
		"rear":
			h.enter_detail("rear",Vector3(0,1.94,-3.67),Vector3(-1,0,0))
			h.camera.fov = 49
			h.set_rear_curtains(true)
		"curtain":
			h.look_view("curtain",Vector3(0.45,1.70,0.72),Vector3(-1.9,1.74,0.52),50)
			h.nightfx.moonlit(60.0)
	h.message.text = ""
	h.sound.put("creak",Vector3(0.1,0.3,1.8),-22.0,1.1)
	buttons()
	if on_look.is_valid(): on_look.call(place)

func step_back() -> void:
	if view == "" or turning: return
	var was := view
	view = ""
	if h.detail_mode != "": h.close_detail(was == "lens")
	if was == "curtain" and waiting == null: h.nightfx.moonlit(1.9)
	drop_figures()
	h.guest.clear()
	h.guest.picture().texture = null
	h.message.text = ""
	buttons()

func drop_figures() -> void:
	for f in standing:
		if is_instance_valid(f): f.queue_free()
	standing.clear()

# ---------- what there is to see ----------

# Somebody a long way off. They don't come nearer. They don't do anything.
# Look twice, and they may have. Same spot between the trees, same pose, nearer.
func far_off(place: String, nearer := false) -> void:
	match place:
		"lens": h.guest.distant(person_for(),4.8 if nearer else 9.5)
		"rear":
			var who := person_for()
			if who == null: return
			h.world.add_child(who)
			who.unlit(Color(0.055,0.07,0.095))
			who.scale = Vector3.ONE*(0.21 if nearer else 0.125)
			# Small and close to the glass, not large and far: the painted trees
			# are only a hand's breadth behind it.
			who.position = Vector3(rng.randf_range(-0.25,0.25),1.66 if nearer else 1.72,-5.05)
			standing.append(who)
		"curtain": standing.append(h.nightfx.stand_shadow("someone",rng.randf_range(0.25,0.85),1.72 if nearer else 1.40,0.62 if nearer else 0.45))

func person_for() -> Node3D:
	var known := ["older_man","trucker","hunter","thin_man","nurse"]
	# The same one all night.
	if out_there == "": out_there = known[rng.randi()%known.size()]
	return preload("res://person.gd").make(out_there,0.84)

var out_there := ""

# Right outside. It has been there all the time.
func close_by(place: String) -> void:
	match place:
		"lens": h.guest.distant(person_for(),2.3)
		"rear": h.nightfx.window_man()
		"curtain": standing.append(h.nightfx.stand_shadow("someone",STAND,1.86,0.86))

func animal(place: String) -> void:
	match place:
		"lens": h.guest.distant(preload("res://creatures.gd").make("fox"),4.6)
		"rear":
			h.nightfx.eyes(Color("e8e070"),1.0)
			h.sound.put("branch","rear",-14.0,1.2)
		"curtain":
			h.nightfx.shadows_pass(1,["fox","moose"][rng.randi()%2],[0.70,1.75][rng.randi()%2],1.2)
			h.sound.put("branch","curtain",-14.0,1.3)

# There it is.
func now(place: String) -> void:
	if gentle():
		close_by(place)
		return
	turning = true
	h.clear_choices()
	match place:
		"lens": await h.jump_peephole()
		"rear": await h.scares().rear()
		"curtain":
			var s: Node3D = waiting
			waiting = null
			# Still fading in when you turned your head: be there when you arrive.
			if coming != null and coming.is_valid(): coming.kill()
			if s != null and is_instance_valid(s): s.modulate.a = 0.72
			if s == null or not is_instance_valid(s): s = h.nightfx.stand_shadow("dead",STAND,1.90,0.0)
			standing.append(s)
			await wait(rng.randf_range(1.0,3.6))
			if view == "curtain" and is_instance_valid(s):
				# It was only standing there. Then it is the whole curtain.
				s.modulate.a = 0.94
				s.create_tween().tween_property(s,"scale",Vector3.ONE*1.55,0.07)
				s.create_tween().tween_property(s,"position:y",s.position.y-0.16,0.07)
				h.scares().hit(1.1,"wall","curtain")
				h.anims.rattle(0.04)
				await wait(0.55)
				if is_instance_valid(s): s.modulate.a = 0.0
	turning = false
	if view != "": buttons()

# v0.90, from the test: the attentive can see it from bed. Whoever stands right
# at the door shuts out the light in the peephole; whoever stands at the wall
# is a shadow on the cloth that wasn't there before. Nothing points it out.
var waiting: Node3D
var coming: Tween
func be_there(place: String, answer: String) -> void:
	if answer == "now" and place == "lens": h.nightfall.covered = 60.0
	if answer == "now" and place == "curtain":
		stand_there("dead",1.90,0.72)
	# And sometimes the thing that is wrong is in here, whatever is out there.
	if rng.randf() > 0.4: return
	match ["head","cat","shade"][rng.randi()%3]:
		"head": if h.survival.cast.visible(): h.survival.cast.face_you(h.camera.global_position,9.0)
		"cat": if h.has_cat: h.pets.stare(h.camera.global_position+Vector3(0.6,0.2,1.2),12.0)
		"shade": h.nightfall.passes(h,0.5,6.0)

func stand_there(who: String, height: float, dark: float) -> void:
	h.nightfx.moonlit(45.0)
	waiting = h.nightfx.stand_shadow(who,STAND,height,0.0)
	coming = waiting.create_tween()
	coming.tween_property(waiting,"modulate:a",dark,2.5)

func leave() -> void:
	h.nightfall.covered = minf(h.nightfall.covered,0.0)
	if waiting == null or not is_instance_valid(waiting): return
	if coming != null and coming.is_valid(): coming.kill()
	var t := waiting.create_tween()
	t.tween_property(waiting,"position:z",-2.6,4.2)
	t.parallel().tween_property(waiting,"modulate:a",0.0,3.6)
	h.nightfx.moonlit(4.0)
	t.tween_callback(waiting.queue_free)
	waiting = null

# ---------- a night on its own ----------

func draw_answer() -> String:
	var r := rng.randi_range(1,10)
	for a in ANSWERS:
		r -= int(ANSWERS[a])
		if r <= 0: return a
	return "nothing"

func play_lead(lead: String) -> void:
	var s = h.sound
	match lead:
		"walk":
			s.walk("curtain_back","curtain",7,0.72,-9.0)
			await beat(5.6)
		"handle":
			s.walk("front","door",4,0.7,-13.0)
			await beat(4.4)
			handle()
		"glass":
			s.put("rap","rear",-9.0,1.25)
			await beat(1.1)
			s.put("rap","rear",-11.0,1.25)
		"roof":
			s.put("drag","roof_back",-8.0,0.7)
			await beat(2.8)
			s.put("thump","roof",-8.0,0.8)
			h.nightfx.dust(Vector3(0.1,2.75,0.4))
			await beat(2.6)
			s.put("scrape","curtain",-9.0,0.7)
		"call":
			s.put("m_cry","woods_right",-8.0,0.9)
			await beat(6.0)
			s.put("m_cry","door",-15.0,0.86)
		"breath":
			for i in 3:
				s.put("breath","curtain",-3.0,0.72)
				await beat(2.5)
		"hush":
			s.home(0.0)
			await beat(4.5)
			s.put("creak","bench",-10.0,0.8)
			await beat(2.0)
			s.home(1.0)
		"lock":
			s.put("lock","door",-5.0,0.85)
		"back":
			s.walk("rear","curtain_back",3,1.1,-10.0,0.85)
			await beat(3.6)
			s.put("scrape","rear",-13.0,1.3)

# The handle goes down by itself, slowly, and comes up again.
func handle() -> void:
	h.sound.put("handle","door",-3.0,0.9)
	if not h.has_meta("door_handle"): return
	var bar: Node3D = h.get_meta("door_handle")
	var t: Tween = h.create_tween().set_trans(Tween.TRANS_SINE)
	t.tween_property(bar,"rotation_degrees:x",24.0,1.1)
	t.tween_interval(1.4)
	t.tween_property(bar,"rotation_degrees:x",0.0,0.5)

func random_night() -> void:
	var pool: Array = LEADS.keys().filter(func(l): return l != last_lead)
	var lead: String = forced.get("lead",pool[rng.randi()%pool.size()])
	var answer: String = forced.get("answer",draw_answer())
	if answer == "now" and not forced.has("answer") and not h.director.allowed("jump"): answer = "far"
	last_lead = lead
	var place: String = LEADS[lead]
	var seen := [false]
	var again: bool = rng.randf() < 0.6
	out_there = ""
	told = {"lead":lead,"answer":answer,"seen":false}
	on_look = func(where: String):
		# Anywhere else there is only the night.
		if where != place: return
		if seen[0]:
			if answer == "far" and int(looks[place]) == 2 and again: far_off(where,true)
			return
		seen[0] = true
		told.seen = true
		match answer:
			"harmless": animal(where)
			"far": far_off(where)
			"now":
				h.director.note("jump")
				now(where)
	await beat(rng.randf_range(3.0,8.0))
	# The dog hears it, or it doesn't. It isn't always right.
	if rng.randf() < 0.6: h.pets.notice(h.pets.PLACES[{"lens":"door","rear":"rear","curtain":"curtain"}[place]],rng.randi_range(0,1))
	await play_lead(lead)
	if not seen[0]: be_there(place,answer)
	await until(func(): return seen[0] or asleep,rng.randf_range(13.0,20.0))
	if seen[0]:
		await until(func(): return view == "" and not turning,40.0)
		await beat(rng.randf_range(4.0,8.0))
		if view != "":
			await until(func(): return view == "" and not turning,30.0)
			await beat(rng.randf_range(3.0,5.0))
	elif answer == "now":
		# It was there. You never looked, and it knows that.
		leave()
		await beat(2.0)
		if shut or asleep: h.sound.put("breath",h.camera.global_position+Vector3(-0.5,0.1,-0.2),-1.0,0.7,"Close")
		else: h.sound.walk({"lens":"door"}.get(place,place),"woods_right" if place == "lens" else "woods",6,0.7,-10.0)
		await beat(5.0)
	if answer == "later":
		# Only once you have stopped listening for it.
		if view != "": step_back()
		if not asleep:
			if shut: open_eyes()
			give_up()
		await wait(rng.randf_range(4.5,8.0))
		h.sound.put(["breath","creak","rap"][rng.randi()%3],h.camera.global_position+Vector3(0.45,0.0,-0.25),-3.0,0.8,"Close")
		h.sound.pulse = 0.9
		await wait(2.6)
	outcome(answer,seen[0])

const NOTES := {
	"nothing":["Something woke me. I looked. There was nothing there, and that was worse.","I lay awake over nothing."],
	"harmless":["An animal. Only an animal. My heart didn't believe it.","It was only an animal, this time."],
	"far":["Somebody stood out there between the trees. Not coming. Not going.","I saw someone, a long way off, facing the camper. They didn't move the whole time I looked."],
	"later":["I gave up and lay down. Then it was right beside me.","There was nothing there while I was looking."],
	"now":["It was right there. I had my face against it.","I shouldn't have looked."],
	"unseen":["Something moved around out there. I didn't get up. I'll never know.","I kept my eyes shut until it was over."],
}
func outcome(answer: String, seen: bool) -> void:
	var s = h.survival
	var key := answer if seen or answer == "later" else "unseen"
	s.night_notes.append(NOTES[key][rng.randi()%2 if key != "unseen" else (1 if shut_for > 3.0 else 0)])
	var cost: int = {"nothing":-1,"harmless":1,"far":-2,"later":-3,"now":-4,"unseen":-1}[key]
	s.change_mood(cost)
	# Prints in the morning, sometimes, whatever you thought you knew.
	if answer in ["far","later","now"] and rng.randf() < 0.6: s.trace = {"day":h.day+1,"kind":"feet","circle":true}

# Tests and the simulator: the same draw, without the night.
func skip() -> void:
	var answer: String = forced.get("answer",draw_answer())
	var seen := rng.randf() < 0.5
	told = {"lead":LEADS.keys()[rng.randi()%LEADS.size()],"answer":answer,"seen":seen}
	outcome(answer,seen)
	h.survival.continue_night()
