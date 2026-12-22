extends RefCounted
# Still Here v0.90: things that come back.
#
# A haunting is one story told over many nights, a little at a time. Nobody
# explains it. This one counts. The first night it knocks once. A few nights
# later it knocks once for everybody aboard. Then it knocks once too many.
#
# The rules, which are only ever shown:
#   what knocks wants to be answered and wants to be seen. Knocking back,
#   opening and looking for it bring it closer; shutting your eyes, lying
#   still and washing off its marks send it away.
#   heat = how close you have let it come. It decides the last night.

const FIRST := 3                      # earliest day of the first knock
const GAP := [[2,3],[2,3],[2,4],[2,3]] # days between the nights
const TITLES := ["count0","count1","count2","count3","count4"]

# Nights that belong to somebody else: rain and visitors, passengers, people
# you know, and everything that already is a chapter in a longer story.
const KEEPS := ["regn","betro","banken","radiostemme","forvandling","skaenderi","gale","m_horde","m_woman2","m_stag2","m_stag3","m_freeze",
	"r_door","r_final","p_mother","p_hoard","p_fever","p_arc","p_own","l_ice","l_herd","l_drift","f_farm","f_barrel"]

var h
var rng := RandomNumberGenerator.new()
var stage := 0             # which night comes next; 5 = over
var due := -1              # not before this day
var heat := 0
var marks := 0             # lines on the door
var inside := false        # the lines are on the inside now
var washed := 0
var morning_line := ""
var echo_day := -1         # a warm evening later, when it ended well
var ended := ""            # "good" or "bad"
var forced_stage := -1
var sim := false           # headless runs that want the story too
var figure: Dictionary = {}
var here_now := false      # it is in the camper with you
var shocked := false
# The face in the match light has been and gone.
var seen := false
var dog_wrong := -1        # the day the dog growls at nothing
var dog_silent := false    # once a run the dog misses a real one
var quads: Array = []

func setup(host) -> void:
	h = host
	rng.randomize()
	reset()

func reset() -> void:
	stage = 0
	due = rng.randi_range(FIRST,FIRST+3)
	heat = 0
	marks = 0
	inside = false
	washed = 0
	morning_line = ""
	echo_day = -1
	ended = ""
	here_now = false
	dog_wrong = rng.randi_range(4,14)
	dog_silent = false
	show_marks()

const KEYS := ["stage","due","heat","marks","inside","washed","echo_day","ended","dog_wrong","dog_silent"]
func save_data() -> Dictionary:
	var d := {}
	for k in KEYS: d[k] = get(k)
	return d

func load_data(d: Dictionary) -> void:
	for k in KEYS:
		if d.has(k): set(k,d[k])
	show_marks()

# Everybody it counts, and where they are.
func aboard() -> Array:
	var out := [["you",Vector3.ZERO]]
	var s = h.survival
	if not s.passenger.is_empty() and not s.away(): out.append(["passenger",Vector3(-1.2,1.2,-1.6)])
	if h.has_dog: out.append(["dog",Vector3(0.22,0.35,-2.1)])
	if h.has_cat: out.append(["cat",Vector3(-1.65,1.55,1.1)])
	return out

# Which story owns this night, or "" for none. Only quiet nights are taken.
func tonight(event: String) -> String:
	if forced_stage >= 0: return "t_count"
	if h.survival.no_cues and not sim: return ""
	if stage > 4 or h.day < due: return ""
	if event in KEEPS: return ""
	if event in h.survival.CALM_EVENTS or h.day >= due+1: return "t_count"
	return ""

func play() -> void:
	var at := forced_stage if forced_stage >= 0 else stage
	forced_stage = -1
	stage = at
	shocked = false
	seen = false
	var v = h.vigil
	if h.survival.no_cues:
		heat += [-1,0,0,1,2][rng.randi()%5]
		after(at)
		h.survival.continue_night()
		return
	v.told = {"lead":TITLES[at],"answer":"thread"}
	var night: Callable = [first,all_of_us,by_the_curtain,one_too_many,the_last][at]
	await v.run(func():
		await night.call(v)
		if v.shut_for > 6.0: heat -= 1
		heat = maxi(0,heat+v.knocked*2)
		after(at))

func raps(n: int, where, db: float, gap := 0.95, counting := false, pitch := 1.0) -> void:
	var v = h.vigil
	for i in n:
		h.sound.put("rap",where,db,pitch)
		if counting and h.has_dog:
			# One ear, one knock.
			h.pets.notice(h.pets.PLACES["door" if where is String and where == "door" else "curtain"],0)
		await v.beat(gap)

func note(lines: Array) -> void:
	h.survival.night_notes.append(lines[rng.randi()%lines.size()])

# 0: once, so faint that you could have dreamt it.
func first(v) -> void:
	await v.beat(rng.randf_range(5.0,8.0))
	h.sound.put("rap","door",-13.0,0.95)
	h.pets.notice(h.pets.PLACES["door"],0)
	await v.until(func(): return v.knocked > 0 or v.asleep,rng.randf_range(12.0,17.0))
	if v.knocked > 0:
		await v.beat(rng.randf_range(4.0,6.0))
		h.sound.put("rap","door",-5.0,0.95)
		h.sound.pulse = 0.6
		await v.beat(5.0)
		note(["One knock in the night. I knocked back. So did it."])
	else:
		await v.until(func(): return v.view == "",20.0)
		await v.beat(3.0)
		note(["One knock in the night. Just the one.","I think somebody knocked last night. Once."])

# 1: one for each of you. It takes its time.
func all_of_us(v) -> void:
	var n := aboard().size()
	v.on_look = func(place: String):
		# Nobody at the door. It has gone round to the side you turned your back to.
		if place != "lens": return
		heat += 1
		await v.wait(3.0)
		if v.view == "lens": h.sound.walk("door","curtain",6,0.8,-8.0)
	await v.beat(rng.randf_range(4.0,7.0))
	await raps(n,"door",-5.0,1.05,true)
	await v.until(func(): return v.knocked > 0 or v.asleep or v.looks.has("lens"),14.0)
	if v.knocked > 0:
		h.sound.home(0.0)
		await v.beat(4.0)
		await raps(n,"curtain",-1.0,0.42)
		h.sound.pulse = 0.8
		h.sound.home(1.0)
	elif not v.looks.has("lens"):
		h.sound.walk("door","woods_right",7,0.75,-12.0)
	await v.beat(7.0)
	await v.until(func(): return v.view == "",20.0)
	note(["It knocked %s times. There are %s of us." % [word(n),word(n)] if n > 1 else "One knock again. There's only me in here."])

# 2: it has worked out where you lie.
func by_the_curtain(v) -> void:
	var n := aboard().size()
	var head := Vector3(-2.0,1.72,1.7)
	var shown := [false]
	var come := [false]
	v.on_look = func(place: String):
		if place != "curtain": return
		heat += 1
		# You can be there before it is. Then you see it arrive.
		await v.until(func(): return come[0] or v.view != "curtain",20.0)
		if v.view != "curtain": return
		shown[0] = true
		# It doesn't mind being looked at.
		await v.wait(rng.randf_range(3.0,5.0))
		if v.view == "curtain" and v.waiting != null:
			h.sound.put("rap",Vector3(-2.0,1.6,0.6),1.0)
			h.sound.pulse = 0.7
			h.pov.shake(0.25,0.03)
	await v.beat(rng.randf_range(4.0,6.0))
	h.sound.walk("front",head,6,0.8,-8.0)
	await v.beat(5.2)
	come[0] = true
	# There on the cloth, from your bed, for as long as it stays.
	v.stand_there("someone",1.82,0.84)
	await v.beat(1.2)
	await raps(n,head,-1.0,1.0,true)
	await v.until(func(): return v.knocked > 0 or v.asleep or v.shut_for > 6.0 or shown[0],16.0)
	await v.until(func(): return v.view == "",30.0)
	if v.knocked > 0:
		await v.beat(2.0)
		await raps(1,Vector3(-1.9,1.72,2.5),4.0)
		h.sound.pulse = 1.0
	await v.beat(3.0)
	v.leave()
	h.sound.walk(head,"woods",7,0.75,-11.0)
	await v.beat(5.0)
	note(["It came round to my side. It knocked by my head.","It knows which side I sleep on."])

# 3: one too many.
func one_too_many(v) -> void:
	var all := aboard()
	var n := all.size()
	v.on_match = func():
		if here_now: face(v)
	await v.beat(rng.randf_range(4.0,6.0))
	await raps(n,"door",-4.0,1.05,true)
	await v.beat(2.4)
	h.sound.put("rap","door",-2.0,0.94)
	# Then the camper stops: the fridge, the breathing on the bench, the crickets.
	h.sound.silence(24.0)
	h.sound.home(0.0)
	h.sound.awake = true
	await v.beat(rng.randf_range(6.0,8.5))
	if v.view != "": v.step_back()
	# It isn't outside any more.
	here_now = true
	h.pets.home_now()
	h.set_rear_curtains(true)
	h.sound.put("creak",Vector3(0.1,0.1,-3.1),-6.0,0.72)
	rise()
	await v.beat(4.6)
	h.nightfall.cloud(h,func():
		if not shocked: gone(),1.4)
	await v.beat(2.6)
	for one in all.slice(1):
		if shocked: break
		h.sound.put("rap",one[1],-9.0,1.35,"Close")
		await v.beat(1.7)
	await v.beat(1.4)
	if not shocked:
		h.sound.put("rap",h.camera.global_position+Vector3(0.34,-0.06,0.05),-6.0,1.35,"Close")
		h.sound.pulse = 1.0
		await v.beat(1.6)
		h.sound.put("breath",h.camera.global_position+Vector3(0.30,0.05,-0.05),-3.0,0.7,"Close")
		# A match is still a possibility. That is the worst part.
		await v.until(func(): return shocked or v.shut_for > 5.0,6.5)
	here_now = false
	# face() puts its own figure away. Taking it here took it before anybody saw it.
	if shocked: await v.until(func(): return seen,4.0)
	gone()
	await v.beat(1.5)
	h.sound.put("creak",Vector3(0.9,0.1,0.7),-11.0,0.8)
	await v.beat(1.3)
	v.handle()
	await v.beat(1.8)
	h.sound.put("door","door",-10.0,0.85)
	h.sound.home(1.0)
	h.sound.awake = false
	h.set_rear_curtains(false)
	await v.beat(4.0)
	if shocked:
		heat += 2
		h.survival.change_mood(-6)
		h.survival.bad_night = true
		note(["I lit a match to see. I saw."])
	else:
		h.survival.change_mood(-3)
		note(["One knock too many. Then it was in here. It touched each of us, one at a time.","%s knocks. There are %s of us. It was counting whoever was inside." % [word(n+1).capitalize(),word(n)]])

# A shape gets up off the floor at the far end, against the back window.
func rise() -> void:
	gone()
	figure = h.scares().figure(h.world)
	var root: Node3D = figure.holder
	if not figure.has("body"): return
	root.rotation_degrees.y = 180
	figure.body.unlit(Color(0.012,0.016,0.026))
	figure.body.play("Idle",0.0)
	root.position = Vector3(0.06,-1.25,-3.35)
	var t: Tween = root.create_tween()
	t.tween_property(root,"position:y",0.0,3.4).set_trans(Tween.TRANS_SINE)

func gone() -> void:
	if figure.has("holder") and is_instance_valid(figure.holder): figure.holder.queue_free()
	figure = {}

# You wanted light.
func face(v) -> void:
	if shocked: return
	shocked = true
	gone()
	h.clear_choices()
	seen = v.gentle()
	if seen: return
	figure = h.scares().figure(h.world)
	if not figure.has("body"): return
	var root: Node3D = figure.holder
	var eye: Vector3 = h.camera.global_position
	root.rotation_degrees.y = 180
	root.position.y = -40.0
	figure.body.play("Idle",0.0)
	await h.get_tree().process_frame
	if not figure.has("body"): return
	root.position += eye+Vector3(0.04,0.02,-0.66)-figure.body.eye()
	figure.head.rotation_degrees.z = 22
	h.camera.rotation_degrees = Vector3(0,0,0)
	h.scares().hit(1.2,"breath")
	await v.wait(1.0)
	seen = true
	v.match_left = minf(v.match_left,0.05)
	gone()
	h.sound.put("creak",h.camera.global_position+Vector3(-0.8,-0.8,-0.6),-6.0,0.8)
	await v.wait(1.2)
	if v.active: v.buttons()

# 4: how it goes depends on what you gave it.
func the_last(v) -> void:
	var n := aboard().size()
	await v.beat(rng.randf_range(5.0,8.0))
	if heat < 2:
		# It has the number. It goes on to the next door.
		await raps(n,"door",-9.0,1.05,true)
		await v.beat(3.0)
		h.sound.walk("door","woods_right",9,0.7,-11.0)
		await v.beat(11.0)
		await raps(rng.randi_range(2,5),"woods_right",-2.0,0.9)
		await v.beat(5.0)
		note(["It knocked on somebody else's door last night. Far off. I counted along."])
	else:
		h.sound.home(0.0)
		await raps(maxi(1,n-1),"door",-2.0,1.25,true)
		await v.beat(6.0)
		h.sound.put("tear","door",-6.0,0.7)
		await v.beat(4.0)
		# The one it left out of the count. From in here.
		h.sound.silence(9.0)
		await v.beat(rng.randf_range(4.5,7.0))
		if n > 1:
			h.sound.put("rap",aboard()[-1][1],-7.0,1.35,"Close")
			h.sound.pulse = 0.8
		await v.beat(5.0)
		h.sound.home(1.0)
		note(["%s knocks. There are %s of us. The last one came later, from in here." % [word(maxi(1,n-1)).capitalize(),word(n)] if n > 1 else "It knocked once, and then it scratched something out."])

func word(n: int) -> String:
	return ["no","one","two","three","four","five","six"][clampi(n,0,6)]

# What it leaves behind, and when it comes again.
func after(at: int) -> void:
	var n := aboard().size()
	heat = maxi(0,heat)
	match at:
		0: morning_line = ""
		1: morning_line = ""
		2:
			marks = n
			inside = false
			morning_line = "Somebody has drawn %s on the outside of the door. Finger-wide, in something black." % lines_word(n)
		3:
			marks = n+1
			inside = true
			morning_line = "There %s on the door. On the inside." % ("is "+lines_word(marks) if marks == 1 else "are "+lines_word(marks))
		4:
			ended = "good" if heat < 2 else "bad"
			if ended == "good":
				marks = 0
				morning_line = "The door is clean. You didn't clean it."
				echo_day = h.day+1
			else:
				marks = n
				inside = true
				morning_line = "One of the lines on the door has been crossed out." + take()
	stage = at+1
	if at < 4: due = h.day+rng.randi_range(GAP[at][0],GAP[at][1])
	show_marks()

func lines_word(n: int) -> String:
	return "%s line%s" % [word(n),"" if n == 1 else "s"]

# It takes its fee. Never anybody; the next best thing.
func take() -> String:
	var s = h.survival
	s.change_mood(-8)
	if h.food > 1:
		h.food -= 1
		return " There is a tin missing. The door was locked."
	if h.batteries > 0:
		h.batteries -= 1
		return " A battery is missing. The door was locked."
	if s.matches > 0:
		s.matches -= 1
		return " A match is missing from the box. The door was locked."
	return " The door was locked."

func morning(lines: Array) -> void:
	if morning_line != "":
		lines.append(morning_line)
		h.survival.morning_notes.append(morning_line.replace("You didn't","I didn't"))
	morning_line = ""

func can_wash() -> bool:
	return marks > 0

func wash() -> void:
	if marks <= 0: return
	if h.water < 1:
		h.message.text = "It would take water. You don't have any."
		return
	h.water -= 1
	marks = 0
	washed += 1
	heat = maxi(0,heat-2)
	if h.sound != null: h.sound.play_fx("splash",-14.0,1.2)
	h.clear_choices()
	h.update_status()
	h.message.text = "It comes off, slowly. It gets under your nails and stays there."
	show_marks()

# The evening after: somebody has noticed too, and has decided to be brave.
func evening_echo() -> String:
	if echo_day < 0 or h.day < echo_day: return ""
	echo_day = -1
	var p: Dictionary = h.survival.passenger
	if p.is_empty() or h.survival.away(): return ""
	h.sound.put("rap",Vector3(-0.9,0.8,-1.2),-9.0,1.2)
	h.survival.change_mood(4)
	h.survival.trust_change(2)
	return "%s knocks on the table, once for each of you, and looks at the door. Nothing answers. \"See?\"" % p.name

# ---------- the lines on the inside of the door ----------

func show_marks() -> void:
	for q in quads:
		if is_instance_valid(q): q.queue_free()
	quads.clear()
	if marks <= 0 or not inside or not h.has_meta("side_door"): return
	var door: Node3D = h.get_meta("side_door")
	var m := StandardMaterial3D.new()
	m.albedo_texture = smear()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	m.albedo_color = Color(0.05,0.04,0.035,0.92)
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	var total := marks
	for i in total+(1 if ended == "bad" else 0):
		var q := MeshInstance3D.new()
		var mesh := QuadMesh.new()
		mesh.size = Vector2(0.045,0.26)
		q.mesh = mesh
		q.material_override = m
		q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		door.add_child(q)
		q.rotation_degrees = Vector3(0,-90,[3,-4,2,-2,5,-3][i%6])
		q.position = Vector3(-0.156,1.40+0.012*[0,1,-1,2,-2,0][i%6],0.54+(i-(total-1)*0.5)*0.085)
		if i == total:
			q.rotation_degrees.z = 62
			q.position = Vector3(-0.159,1.40,0.54+((total-1)*0.5)*0.085)
		quads.append(q)

static var smear_tex: Texture2D
static func smear() -> Texture2D:
	if smear_tex != null: return smear_tex
	var img := Image.create(5,26,false,Image.FORMAT_RGBA8)
	var r := RandomNumberGenerator.new()
	r.seed = 90
	for y in 26:
		var wide := 2.3-1.3*float(y)/26.0
		for x in 5:
			var d := absf(x-2.0+0.6*sin(y*0.4))
			var a := 1.0 if d < wide*0.6 else (0.6 if d < wide and r.randf() < 0.7 else 0.0)
			if y > 19 and r.randf() < 0.45: a *= 0.3
			img.set_pixel(x,y,Color(1,1,1,a))
	smear_tex = ImageTexture.create_from_image(img)
	return smear_tex
