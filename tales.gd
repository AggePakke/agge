extends RefCounted
# Still Here v0.97: four stories that come at night, a little at a time.
#
# They run beside the one that counts (haunt.gd) and use the same waking night
# (vigil.gd). Three nights each. A run gets them in its own order and seldom
# more than two or three of them.
#
#   t_cal     somebody outside says what Cal said, in the same words
#   t_earl    the man from two spots down at the lake has put his chair out
#   t_glass   there is one more of you in the reflection
#   t_phone   the phone that died on day five rings
#
# What they have in common, only ever shown: the worst of it comes after
# something you did yourself. Answering, opening, looking once more and lying
# let it in (heat). Leaving it alone, or being decent to it, sends it away.

const IDS := ["t_cal","t_earl","t_glass","t_phone"]
const FIRST := 7
# Things only a mirror or a camera sees are on this layer; your eyes aren't.
const UNSEEN := 1 << 12

var h
var rng := RandomNumberGenerator.new()
var order: Array = []      # what is left of this run's stories, first one next
var stage := 0
var heat := 0
var due := -1
var last_night := -9       # the last night that belonged to a story of any kind
var done := {}             # id -> "good" or "bad"
var sent := []             # the names you turned away
var smashed := false       # you threw the phone out
var morning_lines := []
var forced := ""           # tests: "t_cal:2:bad"
var people: Array = []
var panes: Array = []
var told := ""             # what the last one was, for the tests

func setup(host) -> void:
	h = host
	rng.randomize()
	reset()

func reset() -> void:
	order = IDS.duplicate()
	for i in range(order.size()-1,0,-1):
		var j := rng.randi_range(0,i)
		var a = order[i]
		order[i] = order[j]
		order[j] = a
	stage = 0
	heat = 0
	due = rng.randi_range(FIRST,FIRST+3)
	last_night = -9
	done = {}
	sent = []
	smashed = false
	morning_lines = []

const KEYS := ["order","stage","heat","due","last_night","done","sent","smashed","morning_lines"]
func save_data() -> Dictionary:
	var d := {}
	for k in KEYS: d[k] = get(k)
	return d

func load_data(d: Dictionary) -> void:
	for k in KEYS:
		if d.has(k): set(k,d[k])

func possible(id: String) -> bool:
	match id:
		"t_earl": return h.survival.story.neighbour != ""
		"t_phone": return h.day > 6 and not smashed
	return true

func tonight(event: String) -> String:
	if forced != "": return forced.split(":")[0]
	if h.survival.no_cues and not h.haunt.sim: return ""
	if order.is_empty() or h.day < due or h.day-last_night < 2 or event in h.haunt.KEEPS: return ""
	if not (event in h.survival.CALM_EVENTS or h.day >= due+2): return ""
	if not possible(order[0]):
		# Not this one, not now. If it has begun it is over.
		if stage > 0 or order.size() == 1: finish("good")
		else: order.append(order.pop_front())
		return ""
	return order[0]

# Nothing else keeps you awake the night before or after one of these.
func resting() -> bool:
	return h.day-last_night < 2

func play(id: String) -> void:
	var at := stage
	if forced != "":
		var bits := forced.split(":")
		at = int(bits[1])
		heat = 3 if bits.size() > 2 and bits[2] == "bad" else 0
		stage = at
		if order.is_empty() or order[0] != id:
			order.erase(id)
			order.push_front(id)
		forced = ""
	last_night = h.day
	told = "%s:%d" % [id,at]
	if h.survival.no_cues:
		heat += [-1,0,0,1,2][rng.randi()%5]
		after(id,at)
		h.survival.continue_night()
		return
	var v = h.vigil
	v.told = {"lead":told,"answer":"thread"}
	var night: Callable = {"t_cal":[cal_far,cal_door,cal_in],"t_earl":[earl_far,earl_near,earl_door],
		"t_glass":[glass_one,glass_two,glass_bench],"t_phone":[phone_one,phone_two,phone_last]}[id][at]
	await v.run(func():
		await night.call(v)
		h.message.text = ""
		h.nightfall.hold = false
		clear()
		after(id,at))

func after(id: String, at: int) -> void:
	heat = maxi(0,heat)
	if order.is_empty() or order[0] != id: return
	if at >= 2:
		var how := "good" if heat < 2 else "bad"
		settle(id,how)
		finish(how)
		return
	stage = at+1
	due = h.day+rng.randi_range(2,4)

func finish(how: String) -> void:
	if order.is_empty(): return
	done[order.pop_front()] = how
	stage = 0
	heat = 0
	# A good while before the next one. You will be waiting for it anyway.
	due = h.day+rng.randi_range(4,7)

# What it leaves in the morning.
func settle(id: String, how: String) -> void:
	var s = h.survival
	match id+how:
		"t_calgood":
			morning_lines.append("Two footprints outside the door, heels against the step. Somebody stood there all night with their back to us.")
			s.change_mood(3)
		"t_calbad":
			morning_lines.append("The door is wide open. There's mud on the floor as far as my seat."+toll())
			s.change_mood(-7)
		"t_earlgood":
			h.tape += 1
			s.give("food",1)
			morning_lines.append("On the step: a roll of tape and a tin, side by side. Four dents in the grass where the chair stood.")
			s.change_mood(6)
		"t_earlbad":
			morning_lines.append("The folding chair is on the shoulder, facing the way we came. "+("All the tape is gone." if h.tape > 0 else "I didn't put it there."))
			h.tape = 0
			s.change_mood(-6)
		"t_glassgood":
			morning_lines.append("I counted in the window before it got light. The number was right.")
			s.change_mood(3)
		"t_glassbad":
			morning_lines.append("Somebody has slept in my blanket. It's warm, and I've been up for an hour.")
			s.change_mood(-7)
		"t_phonegood":
			morning_lines.append("Nothing from the trees all morning. I listened for it." if smashed else "The phone is glass again. I held the button for a minute to be sure.")
			s.change_mood(3)
		"t_phonebad":
			morning_lines.append("The phone was lying on my chest when I woke. Face up."+toll())
			s.change_mood(-7)

func toll() -> String:
	var s = h.survival
	if h.food > 1:
		h.food -= 1
		return " There is a tin missing."
	if h.batteries > 0:
		h.batteries -= 1
		return " A battery is missing."
	return ""

func morning(lines: Array) -> void:
	for l in morning_lines:
		lines.append(l)
		h.survival.morning_notes.append(l)
	morning_lines = []

func note(lines: Array) -> void:
	h.survival.night_notes.append(lines[rng.randi()%lines.size()])

# ---------- small tools ----------

# Said out there, or in here. The words stand on the strip as long as it takes.
func say(v, words: String, seconds := 0.0, id := "henning", from := "door", pitch := 1.0) -> void:
	h.message.text = "\"%s\"" % words
	if h.voices != null:
		h.voices.speak(id,words,"calm",from)
		h.voices.mouth.pitch_scale *= pitch
	await v.beat(seconds if seconds > 0.0 else 1.8+words.length()*0.05)
	h.message.text = ""
	await v.beat(0.4)

func person(key: String, size := 1.0) -> Node3D:
	return preload("res://person.gd").make(key,size)

# Somebody in the camper. unseen: only in the glass, or in the picture.
func place(who: Node3D, at: Vector3, yaw: float, unseen := false) -> Node3D:
	if who == null: return null
	h.world.add_child(who)
	who.position = at
	who.rotation_degrees.y = yaw
	people.append(who)
	if unseen:
		h.camera.cull_mask &= ~UNSEEN
		for m in who.find_children("*","VisualInstance3D",true,false):
			m.layers = UNSEEN
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return who

func clear() -> void:
	for p in people+panes:
		if is_instance_valid(p): p.queue_free()
	people.clear()
	panes.clear()

# How much there is to see by, for a night that needs a little.
func dim(rear: float, front: float, around: float) -> void:
	h.nightfall.hold = true
	h.odd.light(rear,front,around)

# Whose face it wears: somebody you know, else somebody you sent away.
func borrowed() -> String:
	if h.survival.cast.visible(): return h.survival.cast.shown
	for one in h.survival.ROSTER:
		if one.name in sent and h.survival.cast.has_figure(one): return h.survival.cast.FIGURES[str(one.id)]
	return ["older_man","nurse","thin_man","trucker"][h.day%4]

func eye() -> Vector3:
	return h.camera.global_position

# Straight in your face, out of the dark. Only ever after something you did.
func upon(v, key: String) -> void:
	h.clear_choices()
	heat += 1
	if v.gentle():
		h.sound.put("breath",eye()+Vector3(0.3,0.0,-0.2),-2.0,0.75,"Close")
		await v.wait(2.0)
		return
	var who := person(key)
	if who == null: return
	v.turning = true
	h.camera.rotation_degrees = Vector3.ZERO
	place(who,Vector3(0,-40,0),0.0)
	await h.get_tree().process_frame
	await h.get_tree().process_frame
	who.position += eye()+Vector3(0.03,0.0,-0.52)-who.eye()
	who.watch(eye(),0.01,0.28)
	# Somebody you know, and no blood in the face. The light comes from under it.
	who.shade(Color(0.50,0.58,0.62))
	h.nightfall.hold = false
	v.flame.global_position = eye()+Vector3(0.20,-0.46,-0.12)
	v.match_left = 1.3
	h.scares().hit(1.15,"breath")
	await v.wait(1.0)
	v.match_left = 0.02
	if is_instance_valid(who): who.queue_free()
	people.erase(who)
	v.turning = false
	h.survival.change_mood(-5)
	h.survival.bad_night = true
	await v.wait(1.4)
	if v.active: v.buttons()

# ---------- Cal ----------

const CAL := ["It's me.","Don't call back, the lines are going.","I'll wait for you there.","Bring the dog. Bring-"]

func cal_far(v) -> void:
	var called := [false]
	await v.beat(rng.randf_range(4.0,7.0))
	h.sound.home(0.4)
	await say(v,CAL[0],0.0,"cal","woods",0.95)
	h.pets.notice(h.pets.PLACES["door"],0)
	v.offer([["Call back to him",func():
		called[0] = true
		v.offer([])]])
	await v.beat(4.0)
	await say(v,CAL[1],0.0,"cal","woods",0.95)
	await v.until(func(): return called[0] or v.asleep,9.0)
	if called[0]:
		heat += 1
		h.sound.home(0.0)
		await v.beat(4.5)
		# Far off, and then not.
		h.sound.pulse = 0.7
		await say(v,CAL[3],0.0,"cal","door",0.95)
		await v.beat(4.0)
		note(["Cal was out there last night. I called to him. He answered from right outside the door."])
	else:
		await say(v,CAL[2],0.0,"cal","woods",0.95)
		await v.beat(4.0)
		note(["I heard Cal in the night, off in the trees. He said what he said on the phone. The same words, with the same pauses."])

func cal_door(v) -> void:
	var did := [""]
	v.on_open = func(): did[0] = "open"
	v.on_knock = func(): did[0] = "ask"
	v.on_look = func(where: String):
		# The voice goes on. There's nobody it belongs to.
		if where == "lens" and did[0] == "":
			await v.wait(2.0)
			if v.view == "lens": await say(v,CAL[2],0.0,"cal","door",0.95)
	await v.beat(rng.randf_range(4.0,6.0))
	h.sound.walk("front","door",5,0.75,-10.0)
	await v.beat(4.4)
	h.sound.put("rap","door",-5.0)
	await v.beat(1.4)
	await say(v,CAL[0],0.0,"cal","door",0.95)
	v.offer([["Ask it something only Cal knows",func(): did[0] = "ask"],["Open the door",func(): did[0] = "open"]])
	await v.until(func(): return did[0] != "" or v.asleep or v.shut_for > 8.0,24.0)
	v.offer([])
	await v.until(func(): return v.view == "",20.0)
	match did[0]:
		"ask":
			h.sound.home(0.0)
			await v.beat(5.0)
			await say(v,"Something only Cal knows.",0.0,"cal","door",1.0)
			await v.beat(2.5)
			h.sound.walk("door","woods_right",7,0.8,-10.0)
			await v.beat(5.0)
			note(["I asked it what we called the boat. It asked me what we called the boat. In my voice."])
		"open": await opened(v)
		_:
			await say(v,CAL[2],0.0,"cal","door",0.9)
			await v.beat(3.0)
			h.sound.walk("door","woods_right",7,0.8,-11.0)
			await v.beat(5.0)
			note(["It stood at the door and said it was him. I lay with my hand over the dog's nose until it left." if h.has_dog else "It stood at the door and said it was him. I didn't answer."])

# You wanted it to be him.
func opened(v) -> void:
	heat += 1
	v.turning = true
	h.clear_choices()
	h.pov.look(Vector3(1.9,1.35,1.15),1.0,52.0)
	await v.wait(1.0)
	h.sound.put("lock",Vector3(1.9,1.1,1.1),-4.0)
	await v.wait(0.7)
	h.sound.put("door",Vector3(1.9,1.2,1.1),-4.0,0.9)
	h.sound.home(0.0)
	await v.wait(2.6)
	h.message.text = "Nobody. Grass, and the cold coming in over the floor."
	await v.wait(3.2)
	h.message.text = ""
	h.sound.put("door",Vector3(1.9,1.2,1.1),-6.0,0.95)
	h.sound.put("lock",Vector3(1.9,1.1,1.1),-6.0)
	h.pov.look(Vector3(0.1,1.6,-4.0),1.1,58.0)
	await v.wait(3.4)
	h.sound.put("creak",Vector3(0.3,0.1,4.2),-7.0,0.75)
	await v.wait(2.2)
	h.message.text = "\"%s\"" % CAL[3]
	h.voices.speak("cal",CAL[3],"calm","")
	h.sound.pulse = 1.0
	await v.wait(2.6)
	h.message.text = ""
	v.turning = false
	await upon(v,borrowed())
	note(["I opened. There was nobody there. Then he said it again, from inside."])

func cal_in(v) -> void:
	await v.beat(rng.randf_range(4.0,7.0))
	if heat < 2:
		# It has run out of things he said.
		await say(v,CAL[0],0.0,"cal","door",0.9)
		await v.beat(3.0)
		await say(v,CAL[0],2.6,"cal","door",0.78)
		await v.beat(3.5)
		await say(v,"It's.",2.6,"cal","woods",0.66)
		await v.beat(6.0)
		note(["It only has the one message, and it's wearing out."])
		return
	h.sound.put("handle","door",-6.0,0.85)
	await v.beat(2.4)
	if sent.is_empty(): await say(v,"You came alone. I said bring the dog." if not h.has_dog else "You brought the dog. Good.",0.0,"cal","door",0.95)
	else: await say(v,"%s is out here with me. You remember %s." % [sent[-1],sent[-1]],0.0,"cal","door",0.95)
	await v.beat(3.0)
	h.sound.silence(14.0)
	h.sound.home(0.0)
	h.pets.home_now()
	await v.beat(5.0)
	var looked := [false]
	v.offer([["Turn around",func(): looked[0] = true]])
	h.sound.put("creak",Vector3(0.5,0.2,4.0),-6.0,0.75)
	await v.beat(2.0)
	# From the seat behind yours.
	h.message.text = "\"%s\"" % CAL[0]
	h.voices.speak("cal",CAL[0],"calm","")
	h.sound.pulse = 1.0
	await v.until(func(): return looked[0] or v.asleep or v.shut_for > 5.0,14.0)
	h.message.text = ""
	v.offer([])
	if looked[0]: await upon(v,borrowed())
	h.sound.put("door",Vector3(1.9,1.2,1.1),-7.0,0.85)
	h.sound.home(1.0)
	await v.beat(4.0)
	note(["He was in the front seat. I heard the springs when he sat down."])

# ---------- the man from two spots down ----------

# A man in a folding chair, or only the chair.
class Chair extends Node3D:
	var who: Node3D
	var rest := Node3D.new()
	func build(someone: Node3D) -> void:
		add_child(rest)
		var frame := StandardMaterial3D.new()
		frame.albedo_color = Color("7d8488")
		var cloth := StandardMaterial3D.new()
		cloth.albedo_color = Color("3f5a48")
		for one in [[Vector3(0,0.42,0.02),Vector3(0.52,0.03,0.46),0,cloth],[Vector3(0,0.72,-0.24),Vector3(0.52,0.46,0.03),-12,cloth],
			[Vector3(-0.26,0.21,0.0),Vector3(0.025,0.46,0.025),28,frame],[Vector3(0.26,0.21,0.0),Vector3(0.025,0.46,0.025),28,frame],
			[Vector3(-0.26,0.21,0.0),Vector3(0.025,0.46,0.025),-28,frame],[Vector3(0.26,0.21,0.0),Vector3(0.025,0.46,0.025),-28,frame],
			[Vector3(-0.28,0.62,0.0),Vector3(0.04,0.03,0.44),0,frame],[Vector3(0.28,0.62,0.0),Vector3(0.04,0.03,0.44),0,frame]]:
			var m := MeshInstance3D.new()
			var b := BoxMesh.new()
			b.size = one[1]
			m.mesh = b
			m.material_override = one[3]
			m.position = one[0]
			m.rotation_degrees.x = one[2]
			rest.add_child(m)
		# A camping lantern in the grass beside it.
		var lamp := MeshInstance3D.new()
		var tin := BoxMesh.new()
		tin.size = Vector3(0.11,0.20,0.11)
		lamp.mesh = tin
		var glow := StandardMaterial3D.new()
		glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		glow.albedo_color = Color("ffe2a4")
		lamp.material_override = glow
		lamp.position = Vector3(0.62,0.10,0.25)
		add_child(lamp)
		var light := OmniLight3D.new()
		light.light_color = Color("ffc27a")
		light.light_energy = 2.6
		light.omni_range = 2.6
		light.position = Vector3(0.62,0.42,0.55)
		add_child(light)
		who = someone
		if who != null:
			add_child(who)
			who.play("Sit",0.0)
			# The chair goes where he sits.
			who.player.advance(0.0)
			var hip: Vector3 = who.bones.get_bone_global_pose(who.bones.find_bone("pelvis" if who.bones.find_bone("pelvis") >= 0 else "hips")).origin*who.scale.y
			rest.position = Vector3(0,maxf(0.0,hip.y-0.56),hip.z)

const EARL := "older_man"
func chair(taken: bool) -> Node3D:
	var c := Chair.new()
	c.build(person(EARL,0.9) if taken else null)
	c.rotation_degrees.y = 24
	return c

func earl_far(v) -> void:
	v.on_look = func(where: String):
		if where != "lens": return
		var c := chair(true)
		h.guest.distant(c,8.2 if int(v.looks[where]) == 1 else 6.4)
		await v.wait(3.4)
		# Good evening, neighbor.
		if v.view == "lens" and is_instance_valid(c):
			c.who.watch(Vector3(0,1.4,8.0),0.8)
			await v.wait(1.6)
			if v.view == "lens" and is_instance_valid(c): c.who.play("Wave",0.4)
	await v.beat(rng.randf_range(4.0,7.0))
	h.sound.put("drag","woods_right",-8.0,1.2)
	await v.beat(2.4)
	h.sound.put("creak","woods_right",-10.0,1.2)
	h.pets.notice(h.pets.PLACES["door"],0)
	await v.until(func(): return v.looks.has("lens") or v.asleep,18.0)
	await v.until(func(): return v.view == "",40.0)
	await v.beat(5.0)
	note(["Somebody has put a folding chair out between the trees. He sat in it, facing us. He waved." if v.looks.has("lens") else "Out there somebody unfolded a chair and sat down. I know that sound from the campsite."])

func earl_near(v) -> void:
	var did := [""]
	v.on_look = func(where: String):
		if where == "lens": h.guest.distant(chair(false),3.6)
	await v.beat(rng.randf_range(4.0,6.0))
	h.sound.walk("woods_right","door",6,0.85,-11.0)
	await v.beat(5.6)
	h.sound.put("rap","door",-6.0)
	await v.beat(1.4)
	await say(v,"Morning, neighbor. Sorry to bother you in the rain.")
	# It is the middle of the night, and it hasn't rained.
	await v.beat(3.0)
	await say(v,"You wouldn't have a bit of tape?")
	var ways := [["Say you don't have any",func(): did[0] = "lied"],["Don't answer",func(): did[0] = "quiet"]]
	if h.tape > 0: ways.push_front(["Leave a roll on the step",func(): did[0] = "gave"])
	v.offer(ways)
	await v.until(func(): return did[0] != "" or v.asleep,26.0)
	v.offer([])
	await v.until(func(): return v.view == "",20.0)
	match did[0]:
		"gave":
			h.tape -= 1
			heat -= 1
			h.sound.put("door",Vector3(1.9,1.2,1.1),-9.0,1.0)
			await v.beat(3.0)
			await say(v,"That's kind. I don't forget a thing like that.")
			note(["It hadn't rained. I put a roll of tape on the step all the same. When I looked there was only the chair."])
		"lied":
			heat += 2 if h.tape > 0 else 1
			await v.beat(4.0)
			await say(v,"No? Well. I thought I saw a roll on the shelf there.")
			h.sound.pulse = 0.7
			note(["I said I had no tape. He told me which shelf."] if h.tape > 0 else ["I said I had no tape. It was true. He didn't sound sure."])
		_:
			await v.beat(5.0)
			await say(v,"You drive safe.",0.0,"henning","door",0.9)
			note(["He asks for tape as if it were still that morning. I lay still."])
	await v.beat(3.0)
	h.sound.put("creak","door",-12.0,1.2)
	await v.beat(3.0)

func earl_door(v) -> void:
	if h.survival.story.neighbour == "lied": heat += 1
	await v.beat(rng.randf_range(4.0,6.0))
	h.sound.put("drag","door",-6.0,1.2)
	await v.beat(1.8)
	h.sound.put("creak","door",-5.0,1.1)
	if heat < 2:
		v.on_look = func(where: String):
			# He sits with his back to you. He's looking the other way.
			if where == "lens":
				var c := chair(true)
				c.rotation_degrees.y = 200
				h.guest.distant(c,2.6)
		await v.beat(4.0)
		await say(v,"You sleep. I'm up anyway.")
		await v.beat(6.0)
		h.sound.put("groan","woods",-6.0)
		await v.beat(4.0)
		h.sound.put("creak","door",-6.0,1.1)
		h.sound.walk("door","woods",6,0.6,-9.0)
		await v.beat(4.6)
		h.sound.put("thump","woods",-3.0,0.8)
		await v.beat(5.0)
		h.sound.walk("woods","door",7,0.8,-11.0)
		await v.beat(6.0)
		h.sound.put("creak","door",-6.0,1.1)
		await v.beat(3.0)
		note(["He put his chair against our door and sat in it all night. Something came. He got up, and then nothing came."])
		return
	await v.beat(3.0)
	await say(v,"My eyes aren't what they were.")
	h.sound.silence(12.0)
	h.sound.home(0.0)
	await v.beat(4.5)
	# On the shelf. Your shelf.
	h.sound.put("scrape",Vector3(1.6,1.5,0.2),-9.0,1.5,"Close")
	await v.beat(1.8)
	h.sound.put("tick",Vector3(1.2,0.1,0.2),-4.0,0.8,"Close")
	for i in 5:
		h.sound.put("tick",Vector3(1.0-i*0.2,0.05,0.2+i*0.35),-6.0-i,0.9+i*0.05,"Close")
		await v.beat(0.34)
	await v.beat(1.4)
	h.sound.put("creak",Vector3(0.3,0.3,-1.2),-5.0,1.1,"Close")
	# He has brought the chair in.
	var c := chair(true)
	place(c,Vector3(0.18,0,-1.35),0.0)
	c.who.watch(eye(),0.01)
	var saw := [false]
	v.on_match = func():
		if saw[0]: return
		saw[0] = true
		await v.wait(1.3)
		h.message.text = "\"There it is.\""
		h.voices.speak("henning","There it is.","calm","bench")
		h.sound.pulse = 1.0
		await v.wait(1.7)
		h.message.text = ""
	dim(0.10,0.0,0.0)
	await v.until(func(): return saw[0] or v.shut_for > 6.0 or v.asleep,15.0)
	if saw[0]: await v.until(func(): return v.match_left <= 0.0,5.0)
	clear()
	h.nightfall.hold = false
	await v.beat(1.5)
	h.sound.put("door",Vector3(1.9,1.2,1.1),-8.0,0.9)
	h.sound.home(1.0)
	await v.beat(4.0)
	note(["I lit a match. He was sitting in the aisle in his folding chair with my tape in his lap."] if saw[0] else ["He came in and got the tape himself. I heard the chair creak when he sat down."])

# ---------- one more in the glass ----------

# At night the back window shows the camper instead of the woods. The real
# camper, from where the glass stands: only the ones on UNSEEN are extra.
func mirror() -> SubViewport:
	var eye_cam := SubViewport.new()
	eye_cam.size = Vector2i(236,124)
	eye_cam.msaa_3d = Viewport.MSAA_DISABLED
	eye_cam.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	eye_cam.world_3d = h.world.get_world_3d()
	h.add_child(eye_cam)
	var c := Camera3D.new()
	eye_cam.add_child(c)
	c.position = Vector3(0,1.95,-5.33)
	c.rotation_degrees.y = 180
	c.near = 0.86
	c.fov = 41.0
	var pane := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(1.18,0.62)
	pane.mesh = quad
	var m := StandardMaterial3D.new()
	m.albedo_texture = eye_cam.get_texture()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_color = Color(1.5,1.6,1.75,0.86)
	pane.material_override = m
	pane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pane.position = Vector3(0,1.93,-4.488)
	pane.scale.x = -1.0
	# The glass itself isn't in its own picture.
	pane.layers = 1 << 13
	c.cull_mask &= ~(1 << 13)
	h.world.add_child(pane)
	panes.append(pane)
	panes.append(eye_cam)
	return eye_cam

const SEEN_LIGHT := [0.35,1.5,0.10]
func in_glass(v, at: Vector3, yaw: float, clip: String) -> Node3D:
	clear()
	mirror()
	dim(SEEN_LIGHT[0],SEEN_LIGHT[1],SEEN_LIGHT[2])
	var who := place(person(borrowed()),at,yaw,true)
	if who != null:
		who.play(clip,0.0)
		# Dark glass eats most of it.
		who.shade(Color(2.3,2.3,2.5))
	return who

func glass_one(v) -> void:
	v.on_look = func(where: String):
		if where != "rear": return
		if int(v.looks[where]) == 1:
			# Up at the front, in the seat you just got out of.
			in_glass(v,Vector3(0.45,0.25,2.3),180.0,"Sit")
			await v.until(func(): return v.view != "rear",60.0)
		clear()
		h.nightfall.hold = false
	await v.beat(rng.randf_range(4.0,7.0))
	h.sound.home(0.0)
	await v.beat(3.0)
	h.sound.put("creak",Vector3(0.3,0.2,3.4),-10.0,0.85)
	h.pets.notice(h.pets.PLACES["rear"],0)
	await v.beat(2.0)
	h.sound.home(1.0)
	await v.until(func(): return v.looks.has("rear") or v.asleep,18.0)
	await v.until(func(): return v.view == "",40.0)
	await v.beat(5.0)
	note(["At night the back window only shows us. I counted. There was somebody in my seat, and I was standing at the window." if v.looks.has("rear") else "A seat creaked up front. All of us were back here."])

func glass_two(v) -> void:
	var covered := [false]
	var steps := [Vector3(0.10,0,1.9),Vector3(0.05,0,-0.6),Vector3(0.0,0,-2.75)]
	v.on_look = func(where: String):
		if where != "rear": return
		var n := int(v.looks[where])
		if covered[0]: return
		if n > 1: heat += 1
		if n > 3: return
		var who := in_glass(v,steps[n-1],180.0,"Idle")
		if who != null: who.watch(Vector3(0,1.95,-5.3),0.01)
		await v.wait(2.8)
		if v.view != "rear": return
		if n < 3:
			h.sound.put("creak",Vector3(0,0.1,steps[n-1].z),-8.0,0.8)
			return
		h.sound.put("breath",eye()+Vector3(0.1,0.05,0.35),-1.0,0.8,"Close")
		await v.wait(1.6)
		clear()
		h.scares().punch(0.6)
		h.sound.sting(-6.0)
		h.survival.change_mood(-4)
	await v.beat(rng.randf_range(4.0,6.0))
	h.sound.put("rap","rear",-10.0,1.3)
	await v.beat(2.0)
	v.offer([["Pull the curtain over the glass",func():
		covered[0] = true
		heat -= 1
		h.sound.put("tear","rear",-16.0,1.4)
		v.offer([])]])
	await v.until(func(): return covered[0] or v.asleep or int(v.looks.get("rear",0)) >= 3,34.0)
	await v.until(func(): return v.view == "",30.0)
	v.offer([])
	await v.beat(5.0)
	note(["I pinned the curtain shut. What's in the glass can stay in the glass."] if covered[0] else (["Every time I looked it stood closer to me. In the window, only in the window."] if v.looks.has("rear") else ["Something tapped on the back window. From this side."]))

# Two of them. The wrong one has forgotten that people breathe.
func glass_bench(v) -> void:
	await v.beat(rng.randf_range(4.0,6.0))
	if heat < 2 or not h.survival.cast.visible():
		h.sound.home(0.0)
		if heat >= 2:
			h.sound.put("creak","bench",-6.0,0.8)
			await v.beat(3.0)
			var here := place(person(borrowed()),h.survival.cast.SOFA_EDGE,90.0)
			here.play("Sit",0.0,0.0)
			here.watch(eye(),6.0)
			dim(0.5,0.35,0.02)
			var turned := [false]
			v.on_match = func(): turned[0] = true
			await v.until(func(): return turned[0] or v.shut_for > 6.0 or v.asleep,22.0)
			if turned[0]:
				await v.wait(1.1)
				await upon(v,here.key if is_instance_valid(here) else borrowed())
			clear()
			h.nightfall.hold = false
			note(["There was somebody on the bench. I have had nobody on that bench for days."])
		else:
			await v.beat(5.0)
			h.sound.put("creak",Vector3(0.3,0.2,3.4),-14.0,0.85)
			await v.beat(4.0)
			note(["A creak from the front seat, like somebody getting up. Then the camper weighed a little less."])
		h.sound.home(1.0)
		await v.beat(4.0)
		return
	var cast = h.survival.cast
	var bench_is_wrong := rng.randf() < 0.5
	var aisle := Vector3(0.34,0,-2.55)
	var wrong := person(cast.shown)
	if bench_is_wrong:
		# The real one has got up in their sleep.
		cast.stand(eye(),aisle)
		place(wrong,cast.SOFA_EDGE,90.0)
	else: place(wrong,aisle,0.0)
	wrong.play("Sit" if bench_is_wrong else "Idle",0.0,0.0)
	dim(0.9,0.75,0.05)
	h.sound.put("creak","bench",-7.0,0.85)
	h.pets.home_now()
	h.message.text = "There are two of them. The same coat, the same hands."
	await v.beat(4.5)
	h.message.text = ""
	if h.has_dog and rng.randf() < 0.75: h.pets.stare(wrong.position+Vector3(0,1.1,0),14.0)
	var picked := [""]
	v.offer([["Wake the one on the bench",func(): picked[0] = "bench"],["Wake the one in the aisle",func(): picked[0] = "aisle"]])
	await v.until(func(): return picked[0] != "" or v.asleep or v.shut_for > 7.0,30.0)
	v.offer([])
	if picked[0] == "":
		await v.beat(3.0)
		clear()
		h.nightfall.hold = false
		note(["Two of them, one on the bench and one in the aisle. I shut my eyes. In the morning there was one, and I don't know which."])
	elif (picked[0] == "bench") == bench_is_wrong:
		wrong.watch(eye(),0.25,0.2)
		h.sound.put("creak","bench",-3.0,0.7)
		await v.wait(1.1)
		clear()
		await upon(v,cast.shown)
		h.nightfall.hold = false
		note(["I woke the wrong one."])
	else:
		heat = 0
		cast.face_you(eye(),1.4)
		h.voices.speak(str(h.survival.passenger.id),"What? What is it?","scared","bench")
		h.message.text = "%s looks at you. Then at the place where the other one was." % h.survival.passenger.name
		clear()
		h.sound.put("creak",Vector3(0.9,0.1,0.7),-8.0,0.8)
		await v.beat(4.0)
		cast.face_away()
		h.nightfall.hold = false
		h.survival.trust_change(4)
		note(["Two of them. One wasn't breathing. I woke the other one."])
	h.survival.set_seat()
	cast.sit_down()
	h.sound.home(1.0)
	await v.beat(4.0)

# ---------- the phone ----------

const GLOVEBOX := Vector3(0.7,1.0,4.6)
func ring(v, times: int) -> void:
	for i in times:
		h.sound.put("buzz",GLOVEBOX,-3.0,0.96)
		await v.beat(1.5)

# Returns true if you fetched it.
func fetch(v, times := 6) -> bool:
	var got := [false]
	v.offer([["Get the phone",func(): got[0] = true]])
	for i in times:
		if got[0] or v.asleep: break
		if not v.shut: await ring(v,1)
		else: await v.beat(1.5)
		await v.beat(1.1)
	await v.until(func(): return got[0] or v.asleep,5.0)
	v.offer([])
	if not got[0]: return false
	if v.view != "": v.step_back()
	h.sound.yours("creak",-12.0,0.9)
	await v.wait(1.0)
	return true

func screen(clock: String):
	var p = h.phone_up()
	p.charge = 0
	p.signal_bars = 0
	p.clock_text = clock
	v_hold(true)
	return p

# While the phone is up the night's own buttons are out of the way.
func v_hold(on: bool) -> void:
	h.vigil.turning = on
	h.clear_choices()
	if not on and h.vigil.active: h.vigil.buttons()

func phone_one(v) -> void:
	await v.beat(rng.randf_range(5.0,8.0))
	if not await fetch(v):
		note(["The phone rang in the glovebox. It has been dead for days. I let it ring."])
		await v.beat(4.0)
		return
	heat += 1
	var p = screen("03:12")
	p.name_label.text = "You"
	await p.rise()
	await v.wait(1.0)
	# These are on your own side of the screen.
	await p.bubble("me","are you awake")
	await p.wait_click(5.0)
	await p.bubble("me","i can see the light from here")
	h.sound.pulse = 0.6
	await p.wait_click(5.0)
	await p.bubble("sys","Sent 03:12")
	await p.wait_click(4.0)
	await p.sink()
	v_hold(false)
	await v.beat(6.0)
	note(["No battery, no signal. Two messages, sent tonight. From me."])

# A picture, taken now, by whoever stands there.
func snap(at: Vector3, target: Vector3, fov := 58.0) -> Texture2D:
	var vp := SubViewport.new()
	vp.size = Vector2i(216,150)
	vp.msaa_3d = Viewport.MSAA_DISABLED
	vp.world_3d = h.world.get_world_3d()
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	h.add_child(vp)
	var c := Camera3D.new()
	vp.add_child(c)
	c.look_at_from_position(at,target,Vector3.UP)
	c.fov = fov
	var flash := OmniLight3D.new()
	flash.light_color = Color("e6eeff")
	flash.light_energy = 3.2
	flash.omni_range = 7.0
	h.world.add_child(flash)
	flash.global_position = at+Vector3(0.05,0.1,0)
	h.sound.put("tick",at,-2.0,1.4)
	await h.get_tree().process_frame
	await h.get_tree().process_frame
	var tex: Texture2D = null
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		tex = ImageTexture.create_from_image(vp.get_texture().get_image())
	flash.queue_free()
	vp.queue_free()
	return tex

func phone_two(v) -> void:
	await v.beat(rng.randf_range(5.0,7.0))
	# A white blink from the back window, and then it rings.
	h.set_rear_curtains(true)
	await v.beat(1.0)
	h.sound.put("creak","rear",-10.0,1.1)
	var tex = await snap(Vector3(0.18,1.88,-4.36),Vector3(0.0,1.35,1.2),66.0)
	h.set_rear_curtains(false)
	await v.beat(3.0)
	if not await fetch(v,5):
		note(["A flash in the back window. Then the phone rang. I didn't get up for either of them."])
		await v.beat(4.0)
		return
	heat += 1
	var p = screen("03:12")
	p.name_label.text = "You"
	await p.rise()
	await v.wait(0.8)
	await p.photo("me",tex)
	await p.wait_click(9.0)
	await p.bubble("me","nice place")
	await p.wait_click(5.0)
	await p.sink()
	v_hold(false)
	var out := [false]
	v.on_look = func(where: String):
		if where != "rear" or out[0]: return
		out[0] = true
		h.scares().mark(Vector3(0.20,1.90,-4.482),0.0,false)
		h.sound.put("pat","rear",-6.0,0.9)
	await v.until(func(): return out[0] or v.asleep,14.0)
	await v.until(func(): return v.view == "",30.0)
	await v.beat(4.0)
	note(["It had a picture on it. Us, tonight, from the back window."])

func phone_last(v) -> void:
	await v.beat(rng.randf_range(4.0,6.0))
	var key := borrowed()
	var who := place(person(key),Vector3(0.62,0,3.35),180.0,true)
	if who != null: who.watch(eye(),0.01)
	var tex = await snap(Vector3(0.55,1.75,-2.9),Vector3(0.25,1.45,3.0),50.0)
	clear()
	h.sound.pulse = 0.6
	await v.beat(2.5)
	# This time it's lying next to you.
	var did := [""]
	h.sound.put("buzz",eye()+Vector3(0.35,-0.7,-0.3),0.0,0.96,"Close")
	v.offer([["Pick it up",func(): did[0] = "up"],["Throw it out the door",func(): did[0] = "out"]])
	for i in 7:
		if did[0] != "" or v.asleep: break
		await v.beat(2.4)
		h.sound.put("buzz",eye()+Vector3(0.35,-0.7,-0.3),-2.0,0.96,"Close")
	await v.until(func(): return did[0] != "" or v.asleep,6.0)
	v.offer([])
	if v.view != "": v.step_back()
	if did[0] == "out":
		heat = 0
		smashed = true
		h.sound.put("door",Vector3(1.9,1.2,1.1),-6.0,1.0)
		await v.wait(1.4)
		h.sound.put("glass","woods_right",-6.0,1.2)
		await v.wait(1.2)
		h.sound.put("door",Vector3(1.9,1.2,1.1),-6.0,0.95)
		h.survival.change_mood(-4)
		await v.beat(4.0)
		h.sound.put("buzz","woods_right",-14.0,0.96)
		await v.beat(4.0)
		note(["I threw the phone into the trees, with Cal's voice on it. It rang once more out there."])
		return
	if did[0] == "":
		await v.beat(4.0)
		note(["It rang beside my head until it got light. I never touched it."])
		return
	heat += 1
	var p = screen("03:12")
	p.name_label.text = "You"
	await p.rise()
	await v.wait(0.8)
	await p.photo("me",tex)
	await p.wait_click(9.0)
	await p.bubble("me","turn around")
	h.sound.home(0.0)
	h.sound.put("creak",Vector3(0.6,0.1,3.3),-6.0,0.8,"Close")
	var pick: int = await p.choose(["Turn around","Put it face down"])
	await p.sink()
	v_hold(false)
	if pick == 0:
		await v.wait(1.2)
		heat += 1
		await upon(v,key)
		note(["It told me to turn around. I turned around."])
	else:
		heat -= 1
		await v.beat(3.0)
		h.sound.put("breath",Vector3(0.6,1.6,3.2),-3.0,0.8,"Close")
		h.sound.pulse = 1.0
		await v.beat(4.0)
		h.sound.put("creak",Vector3(1.0,0.1,1.6),-9.0,0.8)
		await v.beat(3.0)
		note(["A picture from in here, of my seat, with somebody standing behind it. I didn't turn around."])
	h.sound.home(1.0)
	await v.beat(4.0)
