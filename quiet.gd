extends RefCounted
# v75 (Agge 2026-12-21): a quiet day or two in a run. Sun, nothing on the
# road, one small good thing. It mixes up the rhythm and lets the player
# lower their guard. The night after is often quiet too, but not always.
# Nothing says so.

var s
var h

const MOMENTS := ["sun","berries","dog","passenger","wash","deer"]

func setup(survival) -> void:
	s = survival
	h = survival.h

func today() -> bool:
	return s.quiet_day == h.day

# v76: on a quiet day the sun comes in. Warm shafts through the windshield
# and the side window, a bright patch on the floor, dust turning in it.
var sun_node: Node3D
func sunlight(on: bool) -> void:
	if sun_node != null and is_instance_valid(sun_node): sun_node.queue_free()
	sun_node = null
	if not on or h.get("world") == null: return
	sun_node = Node3D.new()
	sun_node.name = "QuietSun"
	h.world.add_child(sun_node)
	var grad := Gradient.new()
	grad.set_color(0,Color(1,1,1,0))
	grad.set_color(1,Color(1,1,1,0))
	grad.add_point(0.25,Color(1,1,1,1))
	grad.add_point(0.8,Color(1,1,1,0.6))
	var gt := GradientTexture2D.new()
	gt.gradient = grad
	gt.fill_from = Vector2(0.5,0)
	gt.fill_to = Vector2(0.5,1)
	var warm := Color(1.0,0.82,0.55) if not s.seasons.winter else Color(1.0,0.93,0.82)
	for i in 4:
		var q := MeshInstance3D.new()
		var qm := QuadMesh.new()
		qm.size = Vector2(0.42 + 0.12*(i % 2),2.9)
		q.mesh = qm
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.no_depth_test = false
		m.albedo_texture = gt
		m.albedo_color = Color(warm.r,warm.g,warm.b,0.10)
		m.disable_receive_shadows = true
		q.material_override = m
		q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		# From the top of the windshield, down and back onto the floor.
		q.position = Vector3(-0.9 + i*0.55,1.05,2.1 - (i % 2)*0.15)
		q.rotation_degrees = Vector3(-52,0,0)
		sun_node.add_child(q)
	var patch := MeshInstance3D.new()
	var pm := QuadMesh.new()
	pm.size = Vector2(2.2,1.1)
	patch.mesh = pm
	var pmat := StandardMaterial3D.new()
	pmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	pmat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	var rg := GradientTexture2D.new()
	var g2 := Gradient.new()
	g2.set_color(0,Color(1,1,1,1))
	g2.set_color(1,Color(1,1,1,0))
	rg.gradient = g2
	rg.fill = GradientTexture2D.FILL_RADIAL
	rg.fill_from = Vector2(0.5,0.5)
	rg.fill_to = Vector2(1.0,0.5)
	pmat.albedo_texture = rg
	pmat.albedo_color = Color(warm.r,warm.g,warm.b,0.16)
	patch.material_override = pmat
	patch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	patch.position = Vector3(0.0,0.02,0.75)
	patch.rotation_degrees = Vector3(-90,0,0)
	sun_node.add_child(patch)
	var dust := CPUParticles3D.new()
	dust.amount = 60
	dust.lifetime = 7.0
	dust.preprocess = 7.0
	dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	dust.emission_box_extents = Vector3(1.2,0.7,0.6)
	dust.position = Vector3(0,1.1,1.6)
	dust.direction = Vector3(0,1,0)
	dust.spread = 180.0
	dust.gravity = Vector3(0,-0.004,0)
	dust.initial_velocity_min = 0.005
	dust.initial_velocity_max = 0.03
	var dm := QuadMesh.new()
	dm.size = Vector2(0.012,0.012)
	var dmat := StandardMaterial3D.new()
	dmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dmat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	dmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	dmat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	dmat.albedo_color = Color(1.0,0.9,0.7,0.55)
	dm.material = dmat
	dust.mesh = dm
	sun_node.add_child(dust)

# Each morning, after the weather. Decides and paints the day.
func morning(lines: Array) -> void:
	var forced: bool = OS.get_environment("STILL_HERE_QUIET") == "1"
	if not forced:
		if s.quiet_count >= 2 or h.day < 6 or h.day - s.quiet_day < 10: return
		if s.horde.active and s.horde.dist <= 1: return
		if s.gale != null and s.gale.coming(): return
		# Rare, and the first one comes by day eighteen or so if none has.
		var pct := 9 if s.quiet_count > 0 or h.day < 16 else 30
		if h.rng.randi_range(1,100) > pct: return
	s.quiet_day = h.day
	s.quiet_count += 1
	s.seasons.weather = "clear"
	s.quiet_moment = pick_moment()
	sunlight(true)
	if s.seasons.winter: lines.append("Blue sky, and the snow too bright to look at. No wind. Nothing on the road at all.")
	else: lines.append("Sun on the hood by seven, and birdsong. Nothing on the road at all.")

func pick_moment() -> String:
	var pool := ["sun","deer"]
	if not s.seasons.winter: pool.append("berries")
	if h.has_dog and s.dog_hurt == 0: pool.append("dog")
	if not s.passenger.is_empty() and not s.away(): pool.append("passenger")
	if s.place != null and s.place.has_water() and not s.seasons.winter: pool.append("wash")
	return pool[h.rng.randi() % pool.size()]

# The morning card, instead of a morning event.
func card() -> bool:
	if not today() or s.quiet_moment == "": return false
	var m: String = s.quiet_moment
	s.quiet_moment = ""
	if sun_node == null or not is_instance_valid(sun_node): sunlight(true)
	var pname: String = str(s.passenger.get("name","")) if not s.passenger.is_empty() else ""
	match m:
		"sun":
			s.show_card("A quiet morning","The sun is on the camper early. Warm, the first warm morning in a long time. Birds in the birches, and no other sound.")
			s.add_choice({"label":"Sit in the open door","win":func():
				moment(h.pov.DOOR if h.get("pov") != null else Vector3.ZERO,52.0,2.0,true)
				s.change_mood(8)
				h.health = mini(100,h.health+3)
				return "You sit with your eyes closed and your face in the sun until it moves off you."})
		"berries":
			s.show_card("A quiet morning","Blueberries. A whole slope of them behind the camper, and nobody has been here.")
			s.add_choice({"label":"Pick until your fingers are blue","win":func():
				s.change_mood(4)
				return "Your fingers are blue for hours. Food +%d." % s.give("food",2)})
		"dog":
			s.show_card("A quiet morning","The dog finds a stick and drops it at your feet. Then looks at you. Then at the stick.")
			s.add_choice({"label":"Throw it","win":func():
				s.change_mood(8)
				return "You throw the stick until your arm hurts, and the dog brings it back every time."})
		"passenger":
			s.show_card("A quiet morning","%s laughs at something on the radio. A real laugh, out loud. Then looks embarrassed, then laughs again." % pname)
			s.add_choice({"label":"Laugh with them","win":func():
				moment(Vector3(-1.2,1.15,-1.72),50.0,1.8)
				s.change_mood(6)
				s.trust_change(5)
				return "You both laugh until you can't remember what was funny."})
		"wash":
			s.show_card("A quiet morning","The water here is clear and very cold, and the sun is out.")
			s.add_choice({"label":"Wash, properly","win":func():
				s.change_mood(10)
				return "You wash your hair for the first time in a week, and you feel human again."})
		_:
			s.show_card("A quiet morning","A moose comes out of the trees and crosses the clearing. It doesn't hurry. Half way it stops and looks at the camper, and you hold your breath.")
			s.road_animal("moose",13.0)
			s.add_choice({"label":"Watch it go","win":func():
				moment(Vector3(0.6,1.5,5.4),38.0,2.6)
				s.change_mood(6)
				return "You watch the moose until it disappears between the trees."})
	return true

# The night after: usually stars and nothing. Not always.
func night(tonight: String) -> String:
	sunlight(false)
	if not today(): return tonight
	if h.rng.randi_range(1,100) <= 65: return "stjerner"
	return tonight

func moment(target: Vector3, fov: float, hold_s: float, warm := false) -> void:
	if h.get("pov") == null or s.no_cues: return
	h.pov.peer(target,fov,hold_s,warm)
