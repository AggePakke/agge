extends RefCounted
# Still Here v0.99: the safe things. By now you know that the night bites, so
# the night is where you're ready. These four come out of what you do every
# single day without a thought: waking, the door, the fridge, turning round.
# Each comes once in a run at most, never in the first days, and never close to
# another fright (director.gd, "ambush").
#
#   dawn    you open your eyes, and it's leaning on the windshield, asleep
#   door    you open the door, and it was standing there
#   fridge  you shut the fridge, and the one you let in is behind it
#   turn    you turn round, and there they are

const SAYS := {
	"casey":"\"Don't slam it,\" says Casey. \"She's sleeping.\"",
	"dewey":"\"Yo,\" says Dewey. \"You were gone for, like, a while.\" You weren't.",
	"lenny":"\"Eleven minutes,\" says Lenny. \"You faced that way for eleven minutes.\"",
	"billy":"\"HI, FRIEND,\" says Billy.",
	"mortimer":"\"Just like that,\" says Mortimer. \"Don't move. Lovely.\"",
	"crystal":"\"You breathe through your mouth, sweetie,\" says Crystal. \"I've been listening.\"",
	"pearl":"\"Eat up, dear,\" says Nana Pearl. \"Nana's watching.\"",
	"brock":"\"Boo,\" says Brock. He doesn't smile.",
	"hank":"\"Didn't hear me,\" says Hank. \"No. They never do.\"",
	"raven":"\"I wasn't looking at you,\" says Raven. She's looking just past your ear.",
	"tiny":"\"You got a minute?\" says Tiny.",
	"joyce":"\"Your pupils are fine,\" says Joyce. She writes it down.",
	"winnie":"\"There you are, duckling,\" says Winnie. The mouth doesn't move.",
	"smiley":"\"Found you,\" says Smiley.",
	"marina":"\"You were humming,\" says Marina. \"I know that one.\" You weren't humming.",
	"vince":"\"THERE'S that face!\" says Vince. \"Buddy!\"",
}

var h
var force := ""     # review scripts
var placed := false

func setup(host) -> void:
	h = host

func due(way: String, chance: float) -> bool:
	if force != "": return force == way
	var s = h.survival
	if s == null or s.no_cues or h.before() or h.intro_active or h.event_active or s.game_over or h.health < 25: return false
	if h.pov == null or h.pov.playing or not h.pov.enabled_scenes(): return false
	if h.director.fresh("safe",[way]).is_empty(): return false
	if not h.director.ok("ambush",chance): return false
	h.director.use("safe",way)
	return true

func wait(seconds: float) -> void:
	await h.get_tree().create_timer(seconds).timeout

# ---------- the door ----------

# True when stepping out turned into something else.
func at_door() -> bool:
	if h.animation_busy or not due("door",0.10): return false
	door()
	return true

func door() -> void:
	h.clear_choices()
	h.message.text = ""
	await h.scares().door_lunge()
	var dmg: int = h.rng.randi_range(3,7)
	h.health = maxi(1,h.health-dmg)
	h.survival.change_mood(-4)
	h.update_status()
	h.message.text = "It had been standing there with its face against the door. All morning, maybe. You lean on the handle until the steps go away."

# ---------- waking ----------

func dawn_due() -> bool: return due("dawn",0.09)

# Called while the screen is still black.
func dawn(fade: ColorRect, caption: Label) -> void:
	var cam: Camera3D = h.camera
	var home := cam.transform
	var fov := cam.fov
	cam.position = Vector3(0.1,1.62,2.72)
	cam.rotation_degrees = Vector3(-1,180,4)
	cam.fov = 55
	var sc = h.scares()
	var p: Dictionary = sc.figure(h.world)
	var root: Node3D = p.holder
	if p.has("body"): p.body.shade(Color(0.72,0.74,0.76))
	root.scale = Vector3(1.35,1.35,0.62)
	sc.pose_at_glass(p,70)
	var at: Vector3 = sc.at_pane(p,Vector3(0.12,0.0,5.5),2.04,5.38,-1.0)
	root.position = at
	var roll := deg_to_rad(20)
	if p.has("body"):
		p.body.player.pause()
	root.rotation.z = roll*0.35
	var light: OmniLight3D = sc.flash(h.world,Vector3(0.3,2.1,4.7),Color("c7d3d6"))
	light.light_energy = 0.5
	var t: Tween = h.create_tween()
	t.tween_property(fade,"color:a",0.0,1.4)
	await t.finished
	caption.text = ""
	h.sound.put("breath","front",-12.0,0.62)
	# You lean forward before you've thought about it.
	t = h.create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t.tween_property(cam,"position",Vector3(0.08,1.80,3.75),3.6)
	t.tween_property(cam,"rotation_degrees",Vector3(4,180,0),3.6)
	t.tween_property(cam,"fov",44.0,3.6)
	await wait(2.1)
	h.sound.put("squeak","front",-10.0,0.7)
	# Its cheek slides a little way down the glass.
	t = h.create_tween()
	t.tween_property(root,"position:y",at.y-0.05,1.0).set_trans(Tween.TRANS_SINE)
	await t.finished
	await wait(0.9)
	if p.has("body"): p.body.player.play()
	root.rotation.z = 0.0
	root.position = at
	sc.hit(1.1,"glass","front")
	light.light_energy = 1.3
	sc.mark(Vector3(-0.34,1.72,5.36),180,false)
	sc.mark(Vector3(0.52,1.66,5.36),180,true)
	for i in 5:
		p.head.rotation_degrees.z = h.rng.randf_range(-20,20)
		if i == 2: sc.hit(0.7,"glass","front")
		await wait(0.13)
	# You turn the key. That's all it takes.
	h.sound.play_fx("motor",-4.0,1.0)
	h.anims.rattle(0.05)
	t = h.create_tween()
	t.tween_property(root,"position",at+Vector3(0.5,-1.5,0.05),0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.parallel().tween_property(light,"light_energy",0.0,0.5)
	await t.finished
	h.sound.play_fx("thump",-6.0,0.7)
	root.queue_free()
	light.queue_free()
	await wait(1.0)
	t = h.create_tween()
	t.tween_property(fade,"color:a",1.0,0.35)
	await t.finished
	cam.transform = home
	cam.fov = fov
	h.survival.change_mood(-4)
	h.survival.morning_notes.append("I woke up, and it was asleep against the windshield. We looked at each other. The marks are still there.")

# ---------- the one you let in ----------

func company() -> bool:
	return SAYS.has(h.odd.id_of()) and h.survival.cast.visible() and int(h.odd.here().get("aboard",0)) >= 2 and not h.survival.away()

# Turning round: they have to be there before you see it.
func before_turn() -> void:
	if not company() or not due("turn",0.12): return
	placed = true
	stand(Vector3(0.0,1.72,2.72))

func after_turn() -> void:
	if not placed: return
	placed = false
	await behind()

func after_fridge() -> void:
	if not company() or not due("fridge",0.14): return
	stand(h.camera.global_position)
	await behind()

func stand(from: Vector3) -> void:
	var cast = h.survival.cast
	var id: String = h.odd.id_of()
	var gap := 1.45 if id == "billy" else 1.15 if id in ["tiny","brock","winnie","smiley"] else 0.98
	cast.stand(from,Vector3(from.x+0.03,0.0,from.z-gap),false,0.0)
	cast.face_you(from,0.0,0.12)

func behind() -> void:
	var cast = h.survival.cast
	if not h.pov.begin():
		cast.sit_down()
		cast.face_away()
		return
	h.clear_choices()
	h.message.text = ""
	h.sound.pulse = 1.0
	h.sound.sting(-7.0)
	h.pov.flinch()
	# You give a start, and then you look up.
	await h.get_tree().process_frame
	await h.get_tree().process_frame
	await h.pov.look(cast.face_middle(),0.22,50.0)
	h.sound.put("breath",h.camera.global_position+Vector3(0.2,0,-0.3),-4.0,0.8,"Close")
	await wait(1.5)
	h.message.text = SAYS[h.odd.id_of()]
	if h.get("voices") != null: h.voices.narrated(h.odd.id_of(),h.message.text)
	await wait(3.0)
	await h.odd.eyes(true,0.12)
	cast.sit_down()
	cast.face_you(h.camera.global_position)
	await h.pov.end(true)
	await h.odd.eyes(false,0.25)
	h.survival.change_mood(-2)

# ---------- caught ----------

# v0.99: the day had a dozen ways to be grabbed by the dead, and all of them
# were one line on a piece of paper. Now it happens to you before you read it.
const CAUGHT := "(?i)still in it\\. it lunges|it sits up|belted in|grabs your (ankle|wrist)|teeth on your sleeve|still strapped in, and still|isn't dead enough|isn't as dead|in the grass around it|full of the dead|come out of the ferns, three of them\\. you (run|swing)|pulling at the straps|so do the drivers|hand closes on your wrist|carrying the lamp"
var caught_rx: RegEx
const ALONE := 1 << 19   # a layer nothing else is on

func catches(text: String) -> bool:
	if h.survival.no_cues and force != "grab": return false
	if caught_rx == null:
		caught_rx = RegEx.new()
		caught_rx.compile(CAUGHT)
	return caught_rx.search(text) != null

func grab(text: String) -> void:
	if not catches(text) or (h.pause_menu != null and h.pause_menu.fright == 0): return
	var cam: Camera3D = h.camera
	var was_busy: bool = h.animation_busy
	h.animation_busy = true
	var card_was: bool = h.survival.card.visible
	h.survival.card.hide()
	h.message.text = ""
	var cine: bool = h.stage.cinematic
	h.stage.cinematic = true
	h.choices.hide()
	var basis := cam.global_transform.basis.orthonormalized()
	var ahead := -basis.z
	# Nothing behind it: you don't see where you are any more, only this.
	var wall := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(9,6)
	wall.mesh = quad
	var dark := StandardMaterial3D.new()
	dark.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dark.albedo_color = Color("07090a")
	dark.disable_fog = true
	wall.material_override = dark
	h.world.add_child(wall)
	wall.global_transform = Transform3D(basis,cam.global_position+ahead*2.3)
	var sc = h.scares()
	var p: Dictionary = sc.figure(h.world)
	var who: Node3D = p.holder
	var flat_yaw := atan2(-ahead.x,-ahead.z)
	who.rotation.y = flat_yaw+PI
	if p.has("body"):
		p.body.shade(Color(0.80,0.80,0.82))
		p.body.play("Reach",0.0,1.6)
	for m in who.find_children("*","VisualInstance3D",true,false): m.layers = ALONE
	wall.layers = ALONE
	var lamp: OmniLight3D = sc.flash(h.world,Vector3.ZERO,Color("b9c6cf"))
	lamp.global_position = cam.global_position+ahead*0.25+Vector3(0.35,0.35,0)
	lamp.light_energy = 2.6
	lamp.light_cull_mask = 0xFFFFFFFF
	var sees: int = cam.cull_mask
	cam.cull_mask = ALONE
	await h.get_tree().process_frame
	var eye: Vector3 = p.body.eye() if p.has("body") else who.global_position+Vector3(0,1.6,0)
	var off := who.global_position-eye
	var low := ahead*1.5-basis.y*0.55
	who.global_position = cam.global_position+low+off
	sc.hit(1.1,"scream")
	var home := cam.fov
	var t: Tween = h.create_tween()
	t.tween_property(who,"global_position",cam.global_position+ahead*0.60+basis.y*0.13+off,0.13).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	for i in 6:
		t.tween_property(who,"global_position",cam.global_position+ahead*h.rng.randf_range(0.54,0.68)+basis.x*h.rng.randf_range(-0.06,0.06)+basis.y*h.rng.randf_range(0.09,0.17)+off,0.08)
		t.parallel().tween_property(lamp,"light_energy",h.rng.randf_range(1.4,3.0),0.06)
	t.tween_property(who,"global_position",cam.global_position+ahead*1.6-basis.y*1.2+off,0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.parallel().tween_property(lamp,"light_energy",0.0,0.16)
	await t.finished
	h.sound.play_fx("thump",-3.0,0.8)
	await wait(0.35)
	who.queue_free()
	lamp.queue_free()
	wall.queue_free()
	cam.fov = home
	cam.cull_mask = sees
	h.stage.cinematic = cine
	h.choices.show()
	h.survival.card.visible = card_was
	h.animation_busy = was_busy and h.animation_busy
