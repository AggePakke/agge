extends Node
# Still Here v89: the dog and the cat as living figures (creatures.gd). They
# rest, look around and listen, and they react to what is heard and what
# happens: a knock sends the dog to the door, thunder flattens the cat, food
# gets eaten, a new face gets looked at for a long time. Nothing here changes
# a rule; it shows what the dog and the cat already know.
const Creature := preload("res://creatures.gd")
# Built like the rest of the camper, a fifth larger than life.
const SIZE := 1.2
const DOG_HOME := Vector3(0.22,0.034,-2.10)
const DOG_YAW := 62.0
const CAT_HOME := Vector3(-1.655,1.402,1.10)
const CAT_YAW := 74.0
# The way to the door, clear of table, counter and bucket.
const AT_DOOR: Array[Vector3] = [Vector3(0.22,0.012,-0.70),Vector3(0.52,0.012,0.72)]
const PLACES := {"door":Vector3(1.9,1.25,1.1),"rear":Vector3(0.0,1.85,-4.5),"curtain":Vector3(-1.95,1.45,-0.6),
	"roof":Vector3(0.1,2.7,-0.6),"floor":Vector3(0.2,0.0,-1.0),"front":Vector3(0.0,1.8,5.4)}
# What a sound means to an animal: where it looks and how bad it is.
# 0 lifts the head, 1 gets up, 2 guards, 3 is frightened.
const HEARD := {"knock":["door",2],"rattle":["door",2],"glass":["rear",2],"scrape":["curtain",2],"steps":["curtain",1],
	"breath":["curtain",2],"howl":["rear",1],"branch":["rear",0],"owl":["rear",0],"loose_door":["door",0],
	"engine":["curtain",1],"car_far":["curtain",0],"whistle":["curtain",1],"squeak":["floor",1],
	"thump":["floor",1],"thunder":["roof",3],"shot":["rear",3],"slam":["rear",3],"sting":["rear",3],"shriek":["rear",3]}

var h
var dog: Node3D            # the figures; h.v4.dog and h.v4.cat are their holders
var cat: Node3D
var clock := 0.0
var rng := RandomNumberGenerator.new()
# Per animal: how upset, for how long, and what it looks at.
var state := {}
var route: Array = []      # where the dog still has to walk
var dog_yaw := DOG_YAW
var want_yaw := DOG_YAW
var guarding := false

func setup(host) -> void:
	h = host
	rng.randomize()
	h.add_child(self)
	dog = put(h.v4.dog,"dog",DOG_HOME,DOG_YAW)
	cat = put(h.v4.cat,"cat",CAT_HOME,CAT_YAW)
	for who in ["dog","cat"]: state[who] = {"level":-1,"left":0.0,"next":rng.randf_range(2.0,6.0),"glance":0.0}
	if dog != null:
		dog.play("Lie",0.0)
	if cat != null:
		cat.play("Lie",0.0)

func put(holder: Node3D, kind: String, at: Vector3, yaw: float) -> Node3D:
	if holder == null or not Creature.available(kind): return null
	var figure: Node3D = Creature.make(kind,SIZE)
	holder.position = at
	for child in holder.get_children():
		if child is Sprite3D:
			holder.remove_child(child)
			child.queue_free()
	holder.add_child(figure)
	holder.move_child(figure,0)
	figure.rotation_degrees.y = yaw
	return figure

func here(who: String) -> bool:
	var figure: Node3D = dog if who == "dog" else cat
	return figure != null and figure.is_visible_in_tree()

func you() -> Vector3:
	return h.camera.global_position

# ---------- what they notice ----------

func heard(kind: String, volume := 0.0) -> void:
	if not HEARD.has(kind) or volume < -26.0 or h.intro_active: return
	var what: Array = HEARD[kind]
	notice(PLACES[what[0]],int(what[1]),what[0])

func notice(at: Vector3, level: int, place := "") -> void:
	for who in state:
		if not here(who): continue
		var s: Dictionary = state[who]
		if level < s.level: continue
		var figure: Node3D = dog if who == "dog" else cat
		s.level = level
		s.left = [2.6,4.5,8.0,5.5][level]+rng.randf_range(0.0,1.5)
		if who == "dog" and h.survival.dog_hurt > 0: s.level = 0
		# A beat of reaction time, or they move like machines.
		var wait := rng.randf_range(0.05,0.25) if level == 3 else rng.randf_range(0.12,0.5)
		get_tree().create_timer(wait).timeout.connect(func(): react(who,figure,at,int(s.level),place))

func react(who: String, figure: Node3D, at: Vector3, level: int, place: String) -> void:
	if not is_instance_valid(figure) or not here(who): return
	figure.watch(at)
	if level <= 0: return
	if who == "cat":
		match level:
			1: figure.settle("Sit")
			2: crouch(figure)
			3:
				# Straight up, twice its size, and then as flat as it goes.
				figure.play("Arch",0.08)
				if h.sound != null and h.has_cat: h.sound.yours("hiss",-20.0,1.6)
				await get_tree().create_timer(rng.randf_range(1.1,1.8)).timeout
				if is_instance_valid(figure) and figure.clip == "Arch": figure.play("Cower",0.18)
		return
	figure.bristle = 1.0 if level >= 2 else 0.0
	match level:
		1:
			# Ears first, one paw off the floor.
			if rng.randf() < 0.6: figure.perform("Listen")
			else: figure.rise("Idle")
		2:
			guarding = true
			if place == "door" and way_clear(): go(AT_DOOR,90.0)
			else: face(at)
			# Some of them bark. Some of them only let you know.
			figure.rise("Growl" if rng.randf() < 0.5 or h.night else "Alert")
			if figure.queued == "Growl" or figure.clip == "Growl":
				if h.sound != null and h.survival.dog_hurt == 0 and rng.randf() < 0.6: h.sound.yours("growl",-17.0,1.25)
		3:
			face(at)
			figure.rise("Alert")
			if h.sound != null and h.survival.dog_hurt == 0: h.sound.yours("bark",-9.0)

# Low on the ledge with everything still but the eyes.
func crouch(figure: Node3D) -> void:
	figure.play("Cower",0.22)

func way_clear() -> bool:
	# Someone standing in the aisle at night has it to themselves.
	if h.animation_busy or h.stage.cinematic: return false
	if h.get("odd") != null and h.odd.standing: return false
	return true

func face(at: Vector3) -> void:
	if dog == null or not route.is_empty(): return
	var to: Vector3 = at-dog.global_position
	want_yaw = rad_to_deg(atan2(to.x,to.z))

func go(points: Array, then_yaw: float) -> void:
	if dog == null: return
	if dog.performing(): dog.play("Idle",0.2)
	var from: Vector3 = h.v4.dog.position
	route = []
	for p in points:
		if from.z < p.z-0.05 or points.size() == 1 or p == points.back(): route.append(p)
	want_yaw = then_yaw

func go_home() -> void:
	guarding = false
	if dog == null or h.v4.dog.position.distance_to(DOG_HOME) < 0.06: 
		want_yaw = DOG_YAW
		return
	route = [Vector3(0.22,0.012,-0.70),DOG_HOME] if h.v4.dog.position.z > -0.6 else [DOG_HOME]
	want_yaw = DOG_YAW

# Everything back at once: a new day, a loaded game, a scene that needs the aisle.
func home_now() -> void:
	route.clear()
	guarding = false
	if dog == null: return
	h.v4.dog.position = DOG_HOME
	dog_yaw = DOG_YAW
	want_yaw = DOG_YAW
	dog.rotation_degrees.y = DOG_YAW

# ---------- what is done to them ----------

var meal := 0.0      # turning to the bowl first; then it eats
func feed(who: String) -> void:
	if not here(who): return
	var figure: Node3D = dog if who == "dog" else cat
	state[who].level = 1
	state[who].left = 5.5
	# It comes back to its bowl first.
	if who == "dog": home_now()
	figure.look_away()
	figure.rise("Eat")
	if who == "dog":
		want_yaw = 25.0
		meal = 5.0

func pet_cat() -> void:
	if not here("cat"): return
	state.cat.level = 1
	state.cat.left = 6.0
	cat.watch(you())
	cat.settle("Sit")
	if h.sound != null: h.sound.yours("meow",-14.0)

func greet(at: Vector3) -> void:
	for who in state:
		if not here(who): continue
		state[who].level = 1
		state[who].left = 7.0
		if who == "dog":
			# Somebody it knows, coming in at the door.
			dog.watch(at)
			dog.rise("Wag")
		else: react(who,cat,at,1,"")
	face(at)

# Both heads turn to the same empty spot, and stay there.
func stare(at: Vector3, seconds: float) -> void:
	for who in state:
		if not here(who): continue
		var figure: Node3D = dog if who == "dog" else cat
		state[who].level = 2
		state[who].left = seconds
		figure.watch(at)
		if who == "dog":
			if h.survival.dog_hurt == 0: figure.rise("Idle")
			figure.bristle = 0.6
			face(at)
		else: figure.settle("Sit")

func calm() -> void:
	for who in state:
		state[who].left = minf(state[who].left,0.8)

# ---------- every frame ----------

func _process(delta: float) -> void:
	if dog == null and cat == null: return
	clock += delta
	for who in state:
		if not here(who): continue
		var figure: Node3D = dog if who == "dog" else cat
		var s: Dictionary = state[who]
		if s.level >= 0:
			s.left -= delta
			# Whatever is out there tonight, the dog doesn't stand down before it's decided.
			if who == "dog" and guarding and h.night and h.event_active and s.left < 0.5: s.left = 0.5
			if s.left <= 0.0:
				s.level = -1
				figure.bristle = 0.0
				figure.look_away()
				if who == "dog": go_home()
				else: figure.play("Idle",0.4)
				if who == "dog" and route.is_empty() and rng.randf() < 0.35: figure.perform("Shake")
				s.next = rng.randf_range(1.5,3.5)
			continue
		idle(who,figure,s,delta)
	if here("dog"): walk(delta)

func idle(who: String, figure: Node3D, s: Dictionary, delta: float) -> void:
	s.next -= delta
	s.glance -= delta
	if s.glance <= 0.0 and figure.looking: figure.look_away()
	if s.next > 0.0 or not route.is_empty(): return
	s.next = rng.randf_range(7.0,17.0)
	if act(who,figure): return
	var hurt: bool = who == "dog" and h.survival.dog_hurt > 0
	var rest := "Lie"
	if not hurt:
		var roll := rng.randf()
		if h.night: rest = "Lie" if roll < 0.8 else "Sit"
		elif who == "dog": rest = "Lie" if roll < 0.4 else ("Sit" if roll < 0.8 else "Idle")
		else: rest = "Lie" if roll < 0.55 else ("Sit" if roll < 0.92 else "Idle")
	figure.settle(rest)
	if rng.randf() < (0.35 if h.night else 0.7):
		figure.watch(point_of_interest(who))
		s.glance = rng.randf_range(2.0,5.0)

# v0.97: the small things an animal does when nothing is going on.
var woke := {}             # the day each of them last stretched
func act(who: String, figure: Node3D) -> bool:
	if who == "dog" and h.survival.dog_hurt > 0: return false
	if h.night: return false
	if woke.get(who,-1) != h.day and figure.clip == "Lie":
		# The first time it gets up in a day.
		woke[who] = h.day
		figure.perform("Stretch","Idle")
		return true
	var roll := rng.randf()
	if who == "cat":
		if roll < 0.30: figure.perform("Wash")
		elif roll < 0.36: figure.perform("Stretch","Sit")
		elif roll < 0.42 and not figure.clip in ["Lie","Sit"]: figure.perform("LookBack")
		else: return false
		return true
	if roll < 0.10: figure.perform("Listen")
	elif roll < 0.16: figure.perform("LookBack")
	elif roll < 0.20: figure.perform("Shake")
	elif roll < 0.25 and h.survival.mood >= 55: 
		figure.watch(you())
		figure.rise("Wag")
	else: return false
	return true

# Mostly you, sometimes the door. Someone who hides a bite gets looked at a
# good deal more than anybody else.
func point_of_interest(who: String) -> Vector3:
	var guest: Dictionary = h.survival.passenger
	var seated: bool = not guest.is_empty() and h.companion.visible
	var roll := rng.randf()
	if seated:
		var share := 0.75 if guest.get("bitten",false) and who == "dog" else 0.3
		if roll < share: return h.survival.cast.face_now() if h.survival.cast.visible() else h.companion.global_position+Vector3(0,0.7,0)
	if roll < 0.75: return you()
	return PLACES.door if who == "dog" else PLACES.curtain

func walk(delta: float) -> void:
	var holder: Node3D = h.v4.dog
	var heading := want_yaw
	var speed := 0.0
	if not route.is_empty():
		var to: Vector3 = route[0]-holder.position
		to.y = 0.0
		if to.length() < 0.05: route.pop_front()
		else:
			heading = rad_to_deg(atan2(to.x,to.z))
			var off := absf(angle_difference(deg_to_rad(dog_yaw),deg_to_rad(heading)))
			var pace := (1.9 if guarding else 0.72)*clampf(1.2-off,0.0,1.0)
			speed = minf(pace,to.length()/maxf(delta,0.001))
			holder.position += to.normalized()*speed*delta
			holder.position.y = lerpf(DOG_HOME.y,0.012,smoothstep(-1.2,-0.7,holder.position.z))
	var left := rad_to_deg(angle_difference(deg_to_rad(dog_yaw),deg_to_rad(heading)))
	var turning := absf(left) > 4.0
	if turning:
		# Lying dogs don't spin: it stands up first.
		if dog.clip in ["Lie","Sit"]:
			dog.rise("Idle")
			return
		if dog.queued != "": return
		dog_yaw += signf(left)*minf(absf(left),(230.0 if guarding else 110.0)*delta)
		dog.rotation_degrees.y = dog_yaw
	if speed > 0.03 or turning: dog.drive(maxf(speed,0.45 if turning else 0.0))
	elif meal > 0.0 and dog.clip in ["Walk","Run","Idle"]: dog.play("Eat",0.25)
	elif dog.clip in ["Walk","Run"]: dog.play(("Growl" if h.night else "Alert") if guarding else "Idle",0.25)
	meal = maxf(0.0,meal-delta)
	var area = h.survival.gear.area_for("Dog")
	if area != null: area.position = holder.position+Vector3(0,0.42,0)
