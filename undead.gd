extends Node3D
# Still Here v87: the dead as full 3D figures (models/undead, built from the
# sheets Agge sent 2026-12-22, asset_pipeline/proposals/v87_undead). Fourteen
# people, one skeleton: Idle, Walk, Chase, Reach, Bang, Press, Attack, Fall.
# v0.95 (Agge): hands with real fingers, and what they do when nobody is there:
# Doze, Sit, Rise, Listen, Scratch and Slap.
# This node faces -Z with its feet at y 0, like the old block zombie did.
const KINDS := ["undertaker","parka","scrubs","tourist","student","attendant","fisherman","office","bluetop",
	"plaid","oldtimer","nightgown","varsity","roadcrew"]
# The figures are built for the camper, which is a fifth larger than life.
# Houses and camps are life size.
const LIFE := 0.88
const STRIDE := 1.35      # metres one round of Walk covers in the camper's scale

# Everyone takes a turn before anybody comes back.
static var bag: Array = []

var kind := ""
var player: AnimationPlayer
var bones: Skeleton3D
var head_bone := -1
var clip := ""
var busy := 0.0           # a hit or a lunge plays out before anything else
var down := false
var parts: Dictionary     # stand-ins for the joints the old code still turns
var look := 0.0           # degrees the head is turned towards something
var pane := false          # right up against glass or wood: Slap instead of Bang, or the fists go through
var lift := false          # sitting, and something made it raise its head
var lifted := 0.0
var twitch := 0.0
var next_twitch := 2.0
var mood := ""            # what it does when it stands still: Doze, Sit, Listen, Scratch, Sniff
# v0.97: not everybody walks alike. [clip, metres a round, seconds a round]
const GAITS := {"Walk":[1.35,1.96],"Lurch":[1.18,1.58],"Limp":[1.12,1.75]}
var gait := "Walk"
var low := false           # on its belly. It never gets up again
var wood := false          # a door, not a pane: it pulls as well as it hits
var trip := 12.0           # metres to the next stumble
signal stumbled

static func available() -> bool:
	return ResourceLoader.exists("res://models/undead/%s.glb" % KINDS[0])

static func pick(rng: RandomNumberGenerator) -> String:
	if bag.is_empty():
		bag = KINDS.duplicate()
		for i in range(bag.size()-1,0,-1):
			var j := rng.randi_range(0,i)
			var t = bag[i]; bag[i] = bag[j]; bag[j] = t
	return bag.pop_back()

# The same dictionary zombie_model.gd returns, with "body" added.
static func make(rng: RandomNumberGenerator, size := 1.0, who := "") -> Dictionary:
	var z = load("res://undead.gd").new()
	z.setup(who if who != "" else pick(rng),size)
	z.next_twitch = rng.randf_range(1.0,5.0)
	return z.parts

func setup(who: String, size: float) -> void:
	kind = who
	scale = Vector3.ONE*size
	var figure: Node3D = (load("res://models/undead/%s.glb" % who) as PackedScene).instantiate()
	figure.rotation_degrees.y = 180.0
	add_child(figure)
	player = figure.find_children("*","AnimationPlayer",true,false)[0]
	bones = figure.find_children("*","Skeleton3D",true,false)[0]
	head_bone = bones.find_bone("head")
	for m in figure.find_children("*","MeshInstance3D",true,false): pixel_look(m)
	parts = {"root":self,"body":self}
	for key in ["hips","torso","head","jaw","arm_l","arm_r","fore_l","fore_r","leg_l","leg_r","shin_l","shin_r"]:
		var n := Node3D.new()
		add_child(n)
		parts[key] = n
	process_priority = 100
	gait = ["Walk","Lurch","Limp"][KINDS.find(who) % 3]
	trip = randf_range(5.0,22.0)
	play("Idle",0.0)
	player.seek(randf()*player.current_animation_length,true)

func pixel_look(m: MeshInstance3D) -> void:
	# Arms and falls reach far outside the resting shape.
	m.extra_cull_margin = 2.0
	for i in m.mesh.get_surface_count():
		var from = m.mesh.surface_get_material(i)
		if not from is BaseMaterial3D: continue
		var c: BaseMaterial3D = from.duplicate()
		c.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		c.roughness = 1.0
		c.metallic_specular = 0.1
		m.set_surface_override_material(i,c)

# Out in the dark they are dim shapes until something lights them.
func shade(tone: Color) -> void:
	for m in find_children("*","MeshInstance3D",true,false):
		for i in m.get_surface_override_material_count():
			var c = m.get_surface_override_material(i)
			if c is BaseMaterial3D: c.albedo_color = tone

# Flat, like the painted figures it stands next to: the texture is its own light.
func unlit(tone: Color) -> void:
	for m in find_children("*","MeshInstance3D",true,false):
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for i in m.get_surface_override_material_count():
			var c = m.get_surface_override_material(i)
			if not c is BaseMaterial3D: continue
			c.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			c.albedo_color = tone

func play(name_: String, blend := 0.25, speed := 1.0) -> void:
	player.speed_scale = 1.0
	if clip == name_ and player.is_playing():
		player.speed_scale = speed
		return
	clip = name_
	var full := name_ if player.has_animation(name_) else name_+"-loop"
	player.get_animation(full).loop_mode = Animation.LOOP_NONE if name_ in ["Attack","Fall","Rise","Stumble"] else Animation.LOOP_LINEAR
	player.play(full,blend)
	player.speed_scale = speed

# Standing, walking or reaching, from how it moves. speed is metres a second.
func drive(delta: float, speed: float, reach := 0.0, turn := 0.0) -> void:
	look = turn
	if down: return
	if busy > 0.0:
		busy -= delta
		return
	if low:
		# One round of the arms hauls it about 0.62 m.
		if speed > 0.02 or clip != "Crawl": play("Crawl",0.3,clampf(speed/(0.62*scale.y)*1.79,0.0,2.4))
		else: player.speed_scale = 0.16
		return
	if speed > 0.02:
		var pace := speed/(STRIDE*scale.y)
		trip -= speed*delta
		if trip <= 0.0:
			trip = randf_range(9.0,26.0)
			if reach < 0.45:
				clip = ""
				play("Stumble",0.15)
				busy = 1.25
				stumbled.emit()
				return
		if reach > 0.45: play("Chase",0.25,clampf(pace*1.25,0.5,2.2))
		else: play(gait,0.3,clampf(speed/(GAITS[gait][0]*scale.y)*GAITS[gait][1],0.4,2.2))
	elif reach > 0.45: play("Reach",0.3)
	else: play(mood if mood != "" else "Idle",0.3 if mood == "Listen" else 0.6)

# Up from the floor. Says how long that takes.
func rise() -> float:
	clip = ""
	play("Rise",0.2,1.15)
	busy = player.get_animation("Rise").length/1.15
	return busy

func lunge() -> void:
	if low: return
	if down or clip == "Attack" and busy > 0.0: return
	clip = ""
	play("Attack",0.08,1.35)
	busy = 0.7

# A fist lands on the pane or the door this very moment.
func bang() -> void:
	if down or low: return
	if wood and randf() < 0.45:
		# The handle, with everything it weighs.
		play("Pull",0.12)
		player.seek(9.0/24.0,true)
		return
	if pane:
		play("Slap",0.05)
		player.seek((4.0 if randf() < 0.5 else 11.0)/24.0,true)
		return
	play("Bang",0.05)
	player.seek((7.0 if randf() < 0.5 else 17.0)/24.0,true)

# Hands flat on the glass, held there.
func press() -> void:
	play("Press",0.0)

func stagger() -> void:
	if down or low: return
	clip = ""
	play("Fall",0.05,1.3)
	busy = 0.22

func fall() -> void:
	if down: return
	down = true
	if low:
		player.speed_scale = 0.0
		return
	clip = ""
	play("Fall",0.05,1.2)

# Back on its feet; says how long that takes.
func get_up() -> float:
	if not down: return 0.0
	down = false
	clip = ""
	if low:
		play("Crawl",0.2)
		return 0.8
	player.speed_scale = 1.0
	player.play("Fall",0.0,-1.1,true)
	busy = player.get_animation("Fall").length/1.1
	return busy

func eye() -> Vector3:
	# v89: along the head's own up, so it still fits when the head is cocked.
	var turned := bones.get_bone_global_pose(head_bone).basis.orthonormalized()*bones.get_bone_global_rest(head_bone).basis.orthonormalized().inverse()
	return bones.global_transform*bones.get_bone_global_pose(head_bone).origin + (bones.global_basis.orthonormalized()*turned*Vector3.UP)*0.09*global_basis.y.length()

# The way the face points.
func facing() -> Vector3:
	var turned := bones.get_bone_global_pose(head_bone).basis.orthonormalized()*bones.get_bone_global_rest(head_bone).basis.orthonormalized().inverse()
	return (bones.global_basis.orthonormalized()*turned*Vector3.BACK).normalized()

# How far head and hands reach in front of the feet with the hands on a pane.
func press_reach() -> float:
	pane = true
	press()
	var far := 0.0
	var least := 0.0
	# v89: over the whole clip, or the hands go through the glass on the beat.
	for k in 6:
		player.advance(0.0 if k == 0 else player.current_animation_length/6.0)
		for i in bones.get_bone_count():
			var z: float = bones.get_bone_global_pose(i).origin.z
			far = maxf(far,z)
			if i == head_bone: least = maxf(least,z+0.17)
	player.seek(0.0,true)
	far = maxf(far+0.035,least)     # v0.95: the last joint of a finger is that long
	return far*scale.z

func _process(delta: float) -> void:
	next_twitch -= delta
	if next_twitch <= 0.0:
		next_twitch = randf_range(2.5,7.0)
		twitch = 1.0 if randf() < 0.5 else -1.0
	twitch = move_toward(twitch,0.0,delta*5.0)
	if down or head_bone < 0 or not player.is_playing(): return
	var roll: float = deg_to_rad(twitch*16.0)+parts.head.rotation.z
	var turn := deg_to_rad(clampf(look,-55.0,55.0))
	lifted = move_toward(lifted,1.0 if lift else 0.0,delta*2.6)
	if absf(roll)+absf(turn)+lifted < 0.002: return
	var above := bones.get_bone_global_pose(bones.get_bone_parent(head_bone)).basis.orthonormalized()
	var add := Basis(Vector3.UP,turn)*Basis(Vector3.RIGHT,deg_to_rad(-44.0)*lifted)*Basis(Vector3.BACK,roll)
	var now := bones.get_bone_pose_rotation(head_bone)
	bones.set_bone_pose_rotation(head_bone,((above.inverse()*add*above).get_rotation_quaternion()*now).normalized())
