extends Node
# Still Here v0.97 (Agge: E9): the moments when nothing is wrong. Something hot
# while it rains, a station that still plays one song, the cat in the window,
# and the place on the bench where somebody used to sit. Horror only works when
# there is something to lose. They cost no daylight, they aren't announced, and
# the night after one is a night like any other.
#
# At most one every third day, never the same one twice in a row, a little
# oftener the morning after a night that got under the skin.
const KEYS := ["last_day","last","missing","missing_day","count","sat"]
const RADIO := Vector3(1.42,1.20,0.08)
const SILL := Vector3(0.16,1.625,-4.33)

var h
var last_day := -9
var last := ""
var count := 0
var sat := 0              # how many you sat through
var missing := ""         # who sat on the bench until not long ago
var missing_day := -9
var kit: Node3D
var forced := ""          # review scripts and the test menu

func setup(host) -> void:
	h = host
	h.add_child(self)

func reset() -> void:
	last_day = -9
	last = ""
	count = 0
	sat = 0
	missing = ""
	missing_day = -9

func save_data() -> Dictionary:
	var d := {}
	for k in KEYS: d[k] = get(k)
	return d

func load_data(d: Dictionary) -> void:
	for k in KEYS:
		if d.has(k): set(k,d[k])

func gone(who: Dictionary) -> void:
	if who.is_empty(): return
	missing = str(who.get("name",""))
	missing_day = h.day

func rain() -> bool:
	return h.survival.seasons.weather in ["drizzle","storm"]

func possible() -> Array:
	var s = h.survival
	var out := []
	if rain() and h.owns("Enamel mug") and h.water >= 2 and s.gear.can_light(): out += ["coffee","coffee","coffee"]
	if h.owns("Radio") and s.radio_day != h.day: out.append("song")
	if h.has_cat: out.append("cat")
	if missing != "" and s.passenger.is_empty() and h.day-missing_day >= 2 and h.day-missing_day <= 6: out += ["seat","seat","seat"]
	return out.filter(func(k): return k != last)

# The morning card, or false when it's just a morning.
func card() -> bool:
	var s = h.survival
	var what := forced
	forced = ""
	if what == "":
		if h.day < 3 or h.day-last_day < 3: return false
		if s.horde.active and s.horde.dist <= 1: return false
		var pct := 24
		if h.tales.last_night == h.day-1: pct += 14
		if missing != "" and h.day-missing_day == 3: pct += 25
		if h.rng.randi_range(1,100) > pct: return false
		var pool := possible()
		if pool.is_empty(): return false
		what = pool[h.rng.randi()%pool.size()]
	last = what
	last_day = h.day
	count += 1
	var other: String = str(s.passenger.get("name","")) if not s.passenger.is_empty() and not s.away() else ""
	match what:
		"coffee":
			s.result_title = "Rain"
			s.show_card("Rain","It has rained since before you woke. There's nowhere to be. At the bottom of the tin there's coffee for one more pot.")
			s.add_choice({"label":"Put the water on","win":func():
				if not s.gear.light_fire(): return "The flame won't take. You drink it cold, and it's still coffee."
				s.give("water",-1)
				s.change_mood(8)
				if other != "": s.trust_change(4)
				await play("coffee")
				return "You drink it slowly and watch the rain." if other == "" else "You split it with %s. Neither of you says anything until it's gone." % other})
			s.add_choice({"label":"Save it","win":func(): return "Another day, then."})
		"song":
			s.result_title = "The radio"
			s.show_card("The radio","Between two stretches of nothing there is a waltz. Somebody, somewhere, still has a record player and power to run it.")
			s.add_choice({"label":"Leave it on","win":func():
				s.music_day = h.day
				s.change_mood(7)
				if other != "": s.trust_change(4)
				await play("song")
				return "You don't know the song. By the end of it you do."})
			s.add_choice({"label":"Save the batteries","win":func(): return "You turn it off in the middle of a note."})
		"cat":
			s.result_title = "The cat"
			s.show_card("The cat","The cat has found out that the rear window has birds in it.")
			s.add_choice({"label":"Watch with it","win":func():
				s.change_mood(7)
				await play("cat")
				return "Its jaw trembles at every bird. It never once looks at you."})
			s.add_choice({"label":"Get on with the day","win":func(): return "It's still sitting there at noon."})
		_:
			s.result_title = "The bench"
			s.show_card("The bench","There's a dent in the cushion where %s sat. You have been walking round it for days." % missing)
			s.add_choice({"label":"Sit there for a while","win":func():
				s.change_mood(4)
				missing = ""
				await play("seat")
				return "It's a good place. You can see the whole camper from it."})
			s.add_choice({"label":"Turn the cushion over","win":func():
				s.change_mood(-2)
				missing = ""
				return "The other side is the same colour it was when it was new."})
	return true

# ---------------------------------------------------------------- the scenes

func play(what: String) -> void:
	if h.survival.no_cues or DisplayServer.get_name() == "headless" or h.get("pov") == null: return
	if not h.pov.begin(): return
	# The card steps aside; the result brings it back.
	h.survival.card.hide()
	kit = Node3D.new()
	h.world.add_child(kit)
	match what:
		"coffee": await coffee()
		"song": await song()
		"cat": await birds()
		"seat": await bench()
	sat += 1
	if sat >= 3: h.survival.ach("third_cup")
	await h.pov.end()
	if is_instance_valid(kit): kit.queue_free()
	kit = null

func wait(t: float) -> void:
	await h.get_tree().create_timer(t,false).timeout

func steam(at: Vector3, seconds: float) -> void:
	var p := CPUParticles3D.new()
	p.amount = 14
	p.lifetime = 2.2
	p.preprocess = 1.0
	p.direction = Vector3(0.1,1,0)
	p.spread = 12.0
	p.gravity = Vector3.ZERO
	p.initial_velocity_min = 0.05
	p.initial_velocity_max = 0.10
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.5
	var fade := Gradient.new()
	fade.set_color(0,Color(1,1,1,0.0))
	fade.add_point(0.25,Color(1,1,1,0.20))
	fade.set_color(fade.get_point_count()-1,Color(1,1,1,0.0))
	p.color_ramp = fade
	var m := QuadMesh.new()
	m.size = Vector2(0.05,0.05)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.vertex_color_use_as_albedo = true
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.albedo_color = Color("dfe6e6")
	m.material = mat
	p.mesh = m
	kit.add_child(p)
	p.position = at
	h.get_tree().create_timer(seconds,false).timeout.connect(func(): if is_instance_valid(p): p.emitting = false)

# The mug on the dashboard, and the windshield running with rain behind it.
func coffee() -> void:
	var mug: Node3D = preload("res://weapon_models.gd").model_for("Enamel mug")
	if mug != null:
		kit.add_child(mug)
		mug.scale = Vector3.ONE*1.25
		mug.position = Vector3(0.80,1.247,4.40)
		mug.rotation_degrees.y = 215
		h.sound.yours("pour",-12.0)
	var glow := OmniLight3D.new()
	glow.light_color = Color("ffcf94")
	glow.omni_range = 1.5
	glow.light_energy = 0.5
	glow.position = Vector3(0.45,1.75,4.1)
	kit.add_child(glow)
	h.survival.cast.act("SitDrink",0.0,"Enamel mug")
	steam(Vector3(0.80,1.38,4.40),12.0)
	await h.pov.look(Vector3(0.66,1.40,4.6),1.7,44.0,Vector3(0.12,1.70,3.35))
	await wait(1.6)
	await h.pov.look(Vector3(0.62,1.72,6.0),3.2,40.0,Vector3(0.12,1.70,3.35))
	await wait(3.6)
	await h.pov.look(Vector3(0.68,1.38,4.6),2.0,42.0,Vector3(0.12,1.70,3.35))
	await wait(1.0)

# The dial, and then round the camper while it plays. It goes on for a while
# after you have gone back to what you were doing.
func song() -> void:
	var radio := AudioStreamPlayer3D.new()
	radio.stream = h.sound.get_sound("waltz")
	radio.unit_size = 2.6
	radio.volume_db = 0.0
	radio.position = RADIO
	h.world.add_child(radio)
	radio.play()
	radio.finished.connect(radio.queue_free)
	var dial := OmniLight3D.new()
	dial.light_color = Color("ffb45a")
	dial.omni_range = 0.7
	dial.light_energy = 0.9
	dial.position = RADIO+Vector3(-0.22,0.06,0.05)
	kit.add_child(dial)
	await h.pov.look(RADIO,1.6,30.0)
	await wait(3.2)
	if h.has_dog and h.survival.dog_hurt == 0 and h.pets.here("dog"):
		h.pets.dog.watch(RADIO)
		h.pets.dog.rise("Wag")
	if h.survival.cast.visible():
		await h.pov.look(h.survival.cast.face_now(),2.4,34.0)
		h.survival.cast.act("SitLaugh")
		await wait(3.6)
	if h.has_cat and h.pets.here("cat"):
		h.pets.cat.perform("Wash")
		await h.pov.look(h.v4.cat.global_position+Vector3(0,0.2,0),2.2,32.0)
		await wait(3.2)
	await h.pov.look(Vector3(0.0,1.3,-3.0),2.6,52.0)
	await wait(2.4)
	if h.has_dog and h.pets.here("dog"): h.pets.calm()

# Up from the sideboard to the sill, and then only the tail moves.
func birds() -> void:
	var cat: Node3D = preload("res://creatures.gd").make("cat",1.12)
	if cat == null: return
	h.set_rear_curtains(true)
	h.v4.cat.visible = false
	kit.add_child(cat)
	var from := Vector3(-0.42,1.172,-4.13)
	cat.position = from
	cat.rotation_degrees.y = rad_to_deg(atan2(SILL.x-from.x,SILL.z-from.z))
	var seat := Vector3(0.10,1.86,-2.75)
	await h.pov.look(from+Vector3(0.25,0.28,0),1.5,46.0,seat)
	cat.watch(SILL+Vector3(0,0.3,-0.4))
	await wait(0.7)
	cat.look_away()
	cat.perform("Jump")
	await wait(0.34)
	var up: Tween = h.create_tween()
	up.tween_method(func(k: float):
		if is_instance_valid(cat): cat.position = from.lerp(SILL,k)+Vector3.UP*0.16*sin(k*PI),0.0,1.0,0.42)
	h.pov.look(SILL+Vector3(0,0.24,0),0.9,38.0,seat)
	await up.finished
	h.sound.yours("pat",-15.0,0.8)
	await wait(0.35)
	cat.settle("Sit")
	var turn: Tween = h.create_tween()
	turn.tween_property(cat,"rotation_degrees:y",168.0,0.7).set_trans(Tween.TRANS_SINE)
	h.sound.yours("birds",-12.0)
	h.sound.yours("purr",-13.0)
	await wait(1.6)
	for k in 3:
		cat.watch(Vector3([-1.6,1.5,0.4][k],[2.6,2.2,2.9][k],-9.0))
		await wait([1.7,1.3,2.0][k])
	await h.pov.look(SILL+Vector3(0,0.26,-0.2),2.6,27.0,seat)
	await wait(1.8)
	h.v4.cat.visible = h.has_cat
	h.set_rear_curtains(false)

# From where they sat.
func bench() -> void:
	var from := Vector3(-0.95,1.62,-1.62)
	await h.pov.look(h.survival.cast.SOFA_EDGE+Vector3(-0.35,0.80,0),2.2,40.0)
	await wait(2.2)
	await h.pov.look(Vector3(1.4,1.2,-0.4),2.0,60.0,from)
	h.sound.yours("creak",-15.0,0.8)
	await wait(1.6)
	await h.pov.look(Vector3(0.1,1.5,2.7),2.8,56.0,from)
	await wait(2.6)
