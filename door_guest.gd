extends Node
# Still Here v89: whoever stands on the other side of the door, alive. They
# breathe, look over their shoulder, look into the lens, look away when it
# suits them. Somebody who hides something keeps looking at where it is.
const Live := preload("res://live.gd")
const Person := preload("res://person.gd")
# The picture is drawn at half the screen's size, like the rest of the game.
const BOX := Rect2(-365,-260,560,620)
const NATURAL := 0.82        # the models are built for a camper a fifth too large
const AWAY := 1.30

var h
var live: SubViewport
var who: Node3D
var guest: Dictionary = {}
var next := 1.0
var mode := ""
var clock := 0.0
var rng := RandomNumberGenerator.new()
var leaned := false

func setup(host) -> void:
	h = host
	rng.randomize()
	h.add_child(self)

func clear() -> void:
	mode = ""
	who = null
	guest = {}
	if live != null and is_instance_valid(live): live.queue_free()
	live = null

func picture() -> TextureRect:
	return h.peephole_picture.get_node("Visitor")

# Puts this visitor in front of the lens, or says no when there is no model.
func arrive(v: Dictionary) -> bool:
	clear()
	who = Person.from(v,NATURAL)
	if who == null: return false
	guest = v
	mode = "guest"
	leaned = false
	live = Live.new()
	h.add_child(live)
	live.stage(who,Vector2i(280,310))
	live.night(h.night)
	# The lens stays where it is: a tall one looms, a short one looks up.
	var top: float = who.eye().y+0.13
	live.lens(1.42+(top-1.72)*0.6,AWAY,52.0)
	var rect := picture()
	rect.offset_left = BOX.position.x
	rect.offset_right = BOX.end.x
	rect.offset_top = BOX.position.y
	rect.offset_bottom = BOX.end.y
	rect.texture = live.get_texture()
	rect.modulate = Color.WHITE
	# They were looking at something else when you put your eye to the hole.
	who.rotation_degrees.y = rng.randf_range(-16,16)
	who.watch(aside(),0.01)
	next = rng.randf_range(0.5,1.1)
	# v0.96: what there is to notice, from the first look (people.gd SIGNS).
	if shows("breath"): who.player.speed_scale = 2.7
	if shows("arm"): who.pose = "hold"
	return true

func shows(what: String) -> bool:
	return what in guest.get("signs",[])

func aside() -> Vector3:
	return Vector3((1.0 if rng.randf() < 0.5 else -1.0)*rng.randf_range(1.6,3.0),rng.randf_range(1.1,1.7),1.0)

func lens_at() -> Vector3:
	return live.cam.position+Vector3(0,0.03,0)

# Out at the edge of the lens, half behind the frame. It has seen the door.
func edge() -> bool:
	clear()
	if not preload("res://undead.gd").available(): return false
	mode = "edge"
	live = Live.new()
	h.add_child(live)
	who = preload("res://undead.gd").make(rng,0.88).root
	who.rotation_degrees.y = 180.0+rng.randf_range(50,80)
	live.stage(who,Vector2i(70,110))
	live.night(h.night)
	live.lens(1.0,3.6,33.0)
	var rect := picture()
	rect.offset_left = 235
	rect.offset_right = 340
	rect.offset_top = -100
	rect.offset_bottom = 65
	rect.texture = live.get_texture()
	rect.modulate = Color(0.62,0.68,0.8) if h.night else Color(0.85,0.87,0.9)
	next = rng.randf_range(2.6,4.5)
	return true

# v0.90: somebody (or something) out there who does nothing at all.
func distant(one: Node3D, away: float) -> void:
	clear()
	if one == null: return
	mode = "still"
	live = Live.new()
	h.add_child(live)
	who = one
	live.stage(who,Vector2i(140,170))
	live.night(true)
	live.env.ambient_light_energy = 0.34
	live.key.light_energy = 0.22
	live.lens(1.35,away,46.0,2.0)
	if who.has_method("watch") and who.has_method("reach_forward"): who.watch(lens_at(),0.01)
	var rect := picture()
	rect.offset_left = -190
	rect.offset_right = 230
	rect.offset_top = -250
	rect.offset_bottom = 260
	rect.texture = live.get_texture()
	rect.modulate = Color(0.55,0.62,0.75)

func _process(delta: float) -> void:
	if mode == "" : return
	if h.detail_mode != "peephole" or not is_instance_valid(who):
		clear()
		return
	if mode == "still": return
	if mode == "off":
		clock += delta
		if clock < 0.0: return
		who.rotation_degrees.y = move_toward(who.rotation_degrees.y,off_yaw,delta*220.0)
		if clock < 0.45: return
		who.drive(1.5 if who.mad else 0.85)
		who.position += who.global_basis.orthonormalized().z*delta*(1.5 if who.mad else 0.85)*0.8
		return
	clock += delta
	if mode == "guest":
		if shows("sway") and not leaned:
			who.rotation_degrees.z = 3.6*sin(clock*1.05)+1.2*sin(clock*2.3)
			who.position.x = -0.05*sin(clock*1.05)
		# Shoulders that work for every breath.
		if shows("breath"): who.position.y = 0.012*sin(clock*7.4)
	next -= delta
	if mode == "edge":
		if who.clip == "Idle": who.play("Sniff",0.5)
		if next < 1.6 and next > 0.0: who.look = move_toward(who.look,-55.0,delta*50.0)
		if next <= 0.0:
			# Out of the lens, one step at a time, still looking.
			who.play(who.gait,0.4,0.8)
			who.position.x += delta*0.42
			if who.position.x > 1.4:
				picture().texture = null
				clear()
		return
	if next > 0.0: return
	next = rng.randf_range(2.4,5.5)
	var calm: bool = guest.get("pose","stand") != "sad"
	var roll := rng.randf()
	if shows("arm") and roll < 0.30:
		# Down at the arm, quickly, and up again.
		who.watch(who.position+Vector3(0.22,0.95,0.40),0.35)
		next = rng.randf_range(0.7,1.2)
	elif shows("light") and roll < 0.85:
		# Anywhere but the lens and what little light there is.
		who.watch(who.position+Vector3((1.0 if rng.randf() < 0.5 else -1.0)*rng.randf_range(0.7,1.5),rng.randf_range(0.5,0.9),0.7),rng.randf_range(0.2,0.5))
		next = rng.randf_range(1.2,2.6)
	elif not calm and roll < 0.5:
		who.watch(who.position+Vector3(rng.randf_range(-0.2,0.2),0.35,0.9),0.9)
	elif roll < 0.72: who.watch(lens_at(),rng.randf_range(0.25,0.7),rng.randf_range(-0.10,0.10))
	elif roll < 0.88: who.watch(aside(),0.45)
	elif h.night and not leaned and h.odd.STANDS.has(str(guest.get("id",""))): lean_in()
	else: who.watch(lens_at(),0.4)

# v0.97: you said no. They answer that with their whole body, and go.
var off_yaw := 100.0
func walk_off() -> float:
	if mode != "guest" or not is_instance_valid(who) or DisplayServer.get_name() == "headless": return 0.0
	var temper: bool = str(guest.get("weak","")) in ["temper","impatient","loud"]
	var how := "Point" if temper else ("Cry" if str(guest.get("pose","")) == "sad" else "Shrug")
	who.watch(lens_at(),0.2)
	who.player.speed_scale = 1.0
	who.pose = "stand"
	var long: float = who.act(how) if how != "Cry" else 1.6
	if how == "Cry": who.act("Cry",9.0)
	long = minf(long,1.8)
	who.mad = temper
	off_yaw = (1.0 if rng.randf() < 0.5 else -1.0)*rng.randf_range(132,158)
	clock = -long
	mode = "off"
	var t := who.create_tween()
	t.tween_interval(long-0.2)
	t.tween_callback(func():
		who.watch(Vector3.INF,0.3)
		if h.sound != null: h.sound.walk("door","woods_right",6,0.36 if temper else 0.6,-9.0))
	return long+2.5

# At night some of them put their own eye to the hole.
func lean_in() -> void:
	leaned = true
	next = 7.0
	who.watch(lens_at(),0.8)
	var t := who.create_tween()
	t.tween_property(who,"position:z",AWAY-0.62,2.6).set_trans(Tween.TRANS_SINE)
	t.tween_interval(1.6)
	t.tween_property(who,"position:z",0.0,1.7).set_trans(Tween.TRANS_SINE)
	if h.sound != null: h.sound.play_fx("breath",-16.0,1.1)
