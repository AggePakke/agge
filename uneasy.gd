extends Node
# v74 (Agge 2026-12-21): small things that are wrong. None of them hurts you
# directly; each one goes through the director, so they keep their pauses
# and never come on a schedule.
#
#   dog_stare    In the camper towards evening, the dog goes still and stares
#                at the curtain. It is likelier when something hostile is
#                coming tonight: a player who notices learns to prepare.
#   tree_figure  Out of the rear window at camp, by day: someone between the
#                trees, far back up the track. Look away and look again: gone.
#   footprints   After a quiet night, a second set of prints goes all the way
#                round the camper (outdoor_stop.show_traces, "circle").
#   radio_voice  Between two stations, a voice that isn't a broadcast.

var h
var clock := 0.0
var next_at := 50.0
var staring := false
var figure: Node3D

func setup(host) -> void:
	h = host
	host.add_child(self)

static func wanted(host) -> bool:
	if OS.get_environment("STILL_HERE_UNEASY") == "1": return true
	return host.get_tree().current_scene == host

var checked := false
var enabled := true

func _process(delta: float) -> void:
	if not checked:
		checked = true
		enabled = wanted(h)
	if not enabled or h.survival == null or h.company == null: return
	if not h.company.calm() or staring: return
	clock += delta
	if clock < next_at: return
	clock = 0.0
	next_at = randf_range(40.0,90.0)
	try_dog_stare()

# ---------- the dog ----------
func try_dog_stare(force := false) -> bool:
	if not h.has_dog or h.v4.dog == null or not h.v4.dog.visible: return false
	if h.survival.dog_hurt > 0: return false
	# Towards evening only: the last part of daylight, or after dark.
	if not force and h.energy > 1 and not h.night: return false
	var coming: bool = str(h.survival.tonight) in h.survival.HOSTILE_EVENTS
	var chance := 0.5 if coming else 0.14
	if not force and not h.director.ok("dog_stare",chance): return false
	if force: h.director.note("dog_stare")
	dog_stare()
	return true

func dog_stare() -> void:
	staring = true
	var dog: Node3D = h.v4.dog
	var sp: Sprite3D = dog.get_child(0) as Sprite3D
	var was_flip := sp.flip_h if sp != null else false
	# Head towards the bench curtain, ears up: the sprite turns and lifts.
	if sp != null: sp.flip_h = not was_flip
	var t := dog.create_tween()
	t.tween_property(dog,"scale",Vector3(0.96,1.07,1.0),0.4).set_trans(Tween.TRANS_SINE)
	if h.sound != null: h.sound.play_fx("growl",-22.0,0.8)
	h.message.text = "The dog has gone very still. It's staring at the curtain behind the bench."
	await h.get_tree().create_timer(randf_range(7.0,10.0)).timeout
	if is_instance_valid(dog):
		var back := dog.create_tween()
		back.tween_property(dog,"scale",Vector3.ONE,0.5)
		if sp != null: sp.flip_h = was_flip
	staring = false

# ---------- the figure up the track ----------
func on_rear_open() -> void:
	var hw = h.v4.highway
	if h.night or hw == null or not hw.showing_camp or h.outdoor == null or h.outdoor.root == null: return
	if not h.director.ok("tree_figure",0.3): return
	show_figure()

func show_figure() -> void:
	var c = h.outdoor
	var pose: Transform3D = c.parking_pose()
	var side := -1.0 if randf() < 0.5 else 1.0
	var at: Vector3 = pose * Vector3(side*6.5,0,-27.0) - c.ORIGIN
	at.y = 0.0
	# v87: one of the dead, standing quite still between the trunks.
	var undead = preload("res://undead.gd")
	if undead.available():
		if figure != null and is_instance_valid(figure): figure.queue_free()
		figure = undead.make(h.rng,0.9).root
		c.root.add_child(figure)
		figure.unlit(Color(0.22,0.23,0.26))
		figure.position = at
		var back: Vector3 = pose.origin - c.ORIGIN - at
		figure.rotation.y = atan2(-back.x,-back.z)
		for m in figure.find_children("*","MeshInstance3D",true,false): m.layers = 8
		h.v4.highway.rear_view.render_target_update_mode = SubViewport.UPDATE_ONCE
		return
	var tex: Texture2D = h.stage.load_picture(["passenger_older_man","passenger_beanie","zombie_camp_hunched"][randi()%3])
	if tex == null: return
	if figure == null or not is_instance_valid(figure):
		figure = c.hp.sprite_at(tex,at,1.8,c.root)
	else:
		figure.texture = tex
		figure.pixel_size = 1.8/tex.get_height()
		figure.position = at + Vector3(0,0.9,0)
	figure.modulate = Color(0.22,0.23,0.26)
	figure.layers = 8
	figure.visible = true
	var hw = h.v4.highway
	hw.rear_view.render_target_update_mode = SubViewport.UPDATE_ONCE

func on_rear_close() -> void:
	if figure == null or not is_instance_valid(figure) or not figure.visible: return
	figure.visible = false
	var hw = h.v4.highway
	if hw != null: hw.rear_view.render_target_update_mode = SubViewport.UPDATE_ONCE

# ---------- the radio ----------
const VOICES := [
	"Between two stations, a man's voice, very close to the microphone: \"...is that your lamp? I can see a lamp...\" Then nothing.",
	"Under the hiss, someone is reading names. Slowly. You turn it off before they get to the end of the list.",
	"A woman, calm: \"Don't open for the one who knocks twice.\" The same sentence again. And again. It's a loop.",
	"Breathing. Only breathing, on a frequency that should be empty, and it stops when you lean closer.",
	"A child counting down from twenty. At seven the station is just static, as if it had never been there.",
]

func radio_line() -> String:
	if not h.director.ok("radio_voice",0.3): return ""
	var used: Array = h.survival.voices_heard
	var pool := []
	for i in VOICES.size():
		if not i in used: pool.append(i)
	if pool.is_empty(): return ""
	var i: int = pool[randi() % pool.size()]
	used.append(i)
	h.survival.change_mood(-2)
	if h.sound != null: h.sound.play_fx("hiss",-16.0,0.7)
	return "Radio: " + VOICES[i]
