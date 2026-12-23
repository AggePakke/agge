extends RefCounted
# Still Here v52: the horde. Some mornings you look out of the rear window and
# there it is, at the end of the road. Every night you stay, it comes closer;
# every drive puts road between you. Drive often enough and it loses you, but
# you don't have to drive every day.
#
# dist: 4 = a smudge at the end of the road, 1 = right behind the camper,
# 0 = it's here tonight (the "They came" night). 6+ = it has lost you.

var s
var h
var active := false
var dist := 4
var cooldown := 0
var rate := 10          # per-run: how eager the dead are to follow
var seen_today := false
var figures: Array = []

func setup(survival) -> void:
	s = survival
	h = survival.h
	rate = h.rng.randi_range(6,14)
	cooldown = h.rng.randi_range(4,9)

# Morning, from survival.overnight().
func morning(lines: Array) -> void:
	seen_today = false
	if not active:
		cooldown -= 1
		if cooldown <= 0 and h.day >= 5 and s.roll(rate + s.danger_tier()*3):
			active = true
			dist = 4
			lines.append(pick(START))
		return
	# v61 (Agge): a gentle push, not a chase. A night closer, some nights.
	# Staying two or three nights at a good place is safe; a week is not.
	# v69 (C): late in the run there are more of them, and they keep up better.
	var pace := 0.42 + clampf(float(h.day - 24)*0.008,0.0,0.16)
	# v69 (Agge's idea 15): in fog they lose the scent for a day.
	if s.seasons.weather == "fog": pace *= 0.5
	# v74: deep snow slows them too, but it slows the camper as well (dayjobs.drive_cost).
	if s.seasons.winter: pace *= 0.75
	if h.rng.randf() < pace: dist -= 1
	dist = maxi(dist,0)
	if dist <= 3: lines.append(pick(NEAR[dist]))

# v57: the same news, told different ways, so it doesn't become wallpaper.
const START := ["Something is wrong at the end of the road behind you. Look out of the rear window.",
	"The birds went quiet behind you at dawn. Look out of the rear window.",
	"Something dark is moving on the road behind you. Look out of the rear window.",
	"A smell on the wind from behind, sweet and wrong. Look out of the rear window."]
const NEAR := {
	3:["The shapes on the road behind you are closer than yesterday.","The dead on the road behind you are close now.","The dark spot on the road behind you is a crowd of the dead."],
	2:["You can see them clearly from the rear window now. They're coming.","From the rear window you can see clothes, colors. They were people.","They don't hurry. They don't stop either."],
	1:["They're right behind the camper. If you stay another night, they'll be here.","You can hear them from inside now, a low sound like a crowd far away.","Close enough to smell. Another night here and they'll be on you."],
	0:["They're at the camper. Hands on the walls. Drive, now.","The camper rocks. Hands, everywhere. Drive.","Fingers at the rear window. Drive, now."]}

func pick(a: Array) -> String:
	return a[h.rng.randi() % a.size()]

# After every drive, from goals.on_drive().
func on_drive() -> void:
	if not active: return
	# v75: turning back at a road block gains you nothing on them.
	if s.went_back_day == h.day: return
	dist += 2
	if dist >= 6:
		active = false
		cooldown = h.rng.randi_range(6,14)
		s.jobs.pending_note = pick(["The road behind you is empty. You've lost them, for now.","Nothing in the mirror for miles. For now.","You watch the rear window a long time. Nothing. You lost them."])

# From pick_tonight: the horde reaches you.
func arrives_tonight() -> bool:
	return active and dist <= 0

# After "They came": they mill around, still close.
func after_attack() -> void:
	dist = 2

func hint() -> String:
	if not active: return ""
	return ["They're here.","Right behind the camper.","Close now.","On the road behind you.","Far behind, at the end of the road."][clampi(dist,0,4)]

# ---------- seen from the rear window ----------

# count, height, feet y, spread (in front of the rear-view plate)
const LOOK := {4:[16,0.13,1.84,0.35],3:[11,0.3,1.68,0.7],2:[8,0.62,1.42,1.1],1:[6,1.05,1.02,1.7]}

func show_figures() -> void:
	clear_figures()
	if not active or dist <= 0: return
	var look: Array = LOOK[clampi(dist,1,4)]
	# v87: once you can tell them apart they are figures, each one moving.
	if dist <= 2 and preload("res://undead.gd").available():
		horde_close()
		return
	if horde_sprite(): return
	var kit = h.scares()
	for i in int(look[0]):
		var p: Dictionary = kit.figure(h.world)
		var root: Node3D = p.holder
		kit.darken(root,0.45 if dist <= 2 else 0.25)
		var tall: float = look[1]*h.rng.randf_range(0.85,1.1)
		root.scale = Vector3.ONE*tall/1.85
		var spread: float = look[3]
		root.position = Vector3(h.rng.randf_range(-spread,spread)*0.75,float(look[2])+h.rng.randf_range(-0.04,0.04)*tall,-6.12+h.rng.randf()*0.05)
		root.rotation_degrees.y = 180 + h.rng.randf_range(-25,25)
		p.arm_l.rotation_degrees.x = h.rng.randf_range(-10,70)
		p.arm_r.rotation_degrees.x = h.rng.randf_range(-10,70)
		p.head.rotation_degrees.z = h.rng.randf_range(-20,20)
		figures.append(root)
	if not seen_today:
		seen_today = true
		s.change_mood(-3)
		if h.sound != null: h.sound.sting()

# v62: Codex' painted horde in the rear window (far, mid, near). One static
# sprite per distance; the 3D figures stay as the fallback.
const ART := {4:["horde_far",0.15,1.8],3:["horde_far",0.26,1.72],2:["horde_mid",0.42,1.56],1:["horde_near",0.72,1.35]}
func horde_sprite() -> bool:
	var a: Array = ART[clampi(dist,1,4)]
	var path := "res://art/%s.png" % a[0]
	if not ResourceLoader.exists(path): return false
	var tex: Texture2D = load(path)
	var sp := Sprite3D.new()
	sp.texture = tex
	sp.pixel_size = float(a[1])/tex.get_height()
	sp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	sp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	sp.shaded = false
	sp.modulate = Color(0.68,0.68,0.72) if dist >= 3 else Color(0.82,0.82,0.85)
	if h.night: sp.modulate *= Color("93a8c0")
	sp.position = Vector3(h.rng.randf_range(-0.1,0.1),float(a[2]),-6.1)
	sp.flip_h = h.rng.randf() < 0.5
	h.world.add_child(sp)
	figures.append(sp)
	if not seen_today:
		seen_today = true
		s.change_mood(-3)
		if h.sound != null: h.sound.sting()
	return true

# Rows of them behind the painted road's end, the nearest row lowest.
func horde_close() -> void:
	var undead = preload("res://undead.gd")
	var near := dist == 1
	var count := 11 if near else 12
	for i in count:
		var row := i % 3
		var tall: float = (0.86 if near else 0.36)*(1.0-0.16*row)*h.rng.randf_range(0.94,1.06)
		var z = undead.make(h.rng,tall/2.05).root
		h.world.add_child(z)
		var wide := 1.0 if near else 0.5
		z.position = Vector3(-wide+2.0*wide*(float(i)+0.5)/count+h.rng.randf_range(-0.04,0.04),
			(0.86 if near else 1.38)+(0.07 if near else 0.045)*row,-6.1-0.06*row)
		z.rotation_degrees.y = 180.0+h.rng.randf_range(-22,22)
		var tone := (Color(0.8,0.8,0.84) if near else Color(0.68,0.68,0.73)).darkened(0.12*row)
		z.unlit(tone*Color("93a8c0") if h.night else tone)
		z.play(z.gait if row > 0 or i % 2 == 0 else "Reach",0.0,h.rng.randf_range(0.6,1.0))
		z.player.seek(h.rng.randf()*2.0,true)
		figures.append(z)
	if not seen_today:
		seen_today = true
		s.change_mood(-3)
		if h.sound != null: h.sound.sting()

func clear_figures() -> void:
	for f in figures:
		if is_instance_valid(f): f.queue_free()
	figures.clear()
