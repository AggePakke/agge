extends RefCounted
# v75 (Agge 2026-12-21): a figure that comes back. Not a pursuer (the horde
# does the pushing): a man walking north on his own, the same way you are,
# slower. You pass him on the road. Later you find where he slept. One
# morning he knocks, and tells you the truth about what's behind you. Late in
# the run there is only his pack by the road. What you did each time decides
# what comes next, and nothing says so.
#
# Each run he is one face from the roster (who then never comes to the door
# as a visitor), so a player who has met that person before knows the face.

var s
var h

func setup(survival) -> void:
	s = survival
	h = survival.h

func reset() -> void:
	s.walker_idx = -1
	s.walker_step = 0
	s.walker_day = -10
	s.walker_kind = false
	s.walker_named = false

func person() -> Dictionary:
	if s.walker_idx < 0 or s.walker_idx >= s.ROSTER.size(): return {}
	return s.ROSTER[s.walker_idx]

# The road calls him "he" until you ask his name.
const NOT_HIM := ["asha","casey","mira","inger","tove","kenzie","crystal","pearl","raven","joyce","winnie","marina"]

func choose() -> void:
	if s.walker_idx >= 0: return
	var pool := []
	for i in s.ROSTER.size():
		if s.roster_ok(i) and not s.ROSTER[i].id in NOT_HIM: pool.append(i)
	if pool.is_empty(): return
	s.walker_idx = pool[h.rng.randi() % pool.size()]

func who() -> String:
	return str(person().get("name","him")) if s.walker_named else "the man from the road"

func forced() -> bool:
	return OS.get_environment("STILL_HERE_WALKER") == "1"

# On the road, after a drive. Steps 0, 3 and 4.
func road() -> bool:
	if s.walker_idx < 0: return false
	var since: int = h.day - int(s.walker_day)
	match int(s.walker_step):
		0:
			if not forced() and (h.day < 4 or not s.roll(35)): return false
			walking()
			return true
		3:
			if not forced() and (h.day < 20 or since < 4 or not s.roll(40)): return false
			pack()
			return true
		4:
			if not forced() and (since < 3 or not s.roll(45)): return false
			alive()
			return true
	return false

func walking() -> void:
	var p := person()
	s.result_title = ""
	s.show_card("Someone walking","You've barely pulled in when a man comes by on foot with a pack, going north, the same way you are. He doesn't put out a thumb.")
	# v0.99: himself, walking, and in front of the trees. The painted one stood
	# at a random spot at the edge of the woods, and often you never saw him.
	if not s.road_person(p,6.0,true): s.road_sight(str(p.sprite),1.8,10.0)
	look(Vector3(0.1,1.5,5.4),44.0)
	s.add_choice({"label":"Let him walk","win":func():
		step(1)
		return "He lifts one hand, without looking up, and goes on."})
	s.add_choice({"label":"Go out and hand him a bottle","cost":{"bottle":1},"win":func():
		s.walker_kind = true
		step(1)
		return "He drinks half, caps it and nods. \"Keep going. I'll see you up there.\""})

# The morning after a drive: he slept near you, and went on before light.
func morning(lines: Array) -> void:
	if s.walker_step != 1 or h.day - int(s.walker_day) < 2: return
	if not forced() and not s.roll(45): return
	lines.append("Someone slept across the clearing last night. Cold ashes, and one set of prints going north.")
	# v76: and you can see it. A ring of stones with grey ash in it across the
	# clearing, and a line of boot prints that goes past it and on north.
	s.trace = {"day":h.day,"kind":"feet","walker":true}
	if h.get("outdoor") != null and h.outdoor.built:
		h.outdoor.show_traces()
		var like: Array = h.outdoor.root.find_children("*","GeometryInstance3D",true,false)
		if h.outdoor.trace_root != null and like.size() > 0:
			for g in h.outdoor.trace_root.find_children("*","GeometryInstance3D",true,false): g.layers = like[0].layers
	var hw = h.v4.highway if h.get("v4") != null else null
	if hw != null and hw.showing_camp: hw.window.set_deferred("render_target_update_mode",SubViewport.UPDATE_ONCE)
	h.get_tree().create_timer(1.2).timeout.connect(look.bind(Vector3(0.3,1.0,5.4),40.0))
	if s.walker_kind: lines.append("By your back wheel, a tin of beans with the label torn off. Food +%d." % s.give("food",1))
	step(2)

# A morning knock. He doesn't want in. He tells you where they are.
func door() -> bool:
	if s.walker_step != 2 or h.day - int(s.walker_day) < 3: return false
	if not forced() and not s.roll(40): return false
	var p := person()
	s.show_card("A knock, early","It's him. The man from the road, with the same pack. \"I'm not stopping. I just wanted to tell you.\" " + horde_truth())
	s.card_person(p)
	s.add_choice({"label":"Ask him in","win":func():
		s.change_mood(2)
		step(3)
		return "He shakes his head. \"I walk alone. It's how I'm still here.\""})
	s.add_choice({"label":"Give him something to eat","cost":{"food":1},"win":func():
		s.walker_kind = true
		s.walker_named = true
		step(3)
		return "\"%s,\" he says, when you ask. He presses something into your hand. Batteries +%d." % [str(p.name),s.give("batteries",2)]})
	s.add_choice({"label":"Let him go","win":func():
		step(3)
		return "He goes. You watch him until the trees close."})
	return true

func horde_truth() -> String:
	if not s.horde.active: return "\"Nothing behind you. Not yet. Don't let that make you slow.\""
	match int(s.horde.dist):
		0, 1: return "\"They're right behind you. A day. Less. I came through them last night.\""
		2: return "\"Two days behind you. Maybe less.\""
		3: return "\"Three days back, I'd say. Moving all night.\""
	return "\"They're a long way back. Use it.\""

func pack() -> void:
	s.result_title = ""
	s.show_card("By the road","A pack where the track turns in, hung by one strap on a marker post, the way you'd leave it if you were coming back for it. Nobody in sight. It's his.")
	s.road_sight("gear_sleeping_bag_rolled",0.62,5.6,1.3)
	look(Vector3(0.1,1.4,5.4),40.0)
	s.add_choice({"label":"Take what's in it","win":func():
		var food: int = s.give("food",2)
		var water: int = s.give("water",2)
		s.walker_step = 5
		s.note_turn(h.day,"you took %s's pack" % who())
		return "Food +%d, water +%d. And a note on the inside of the flap, in pencil: KEEP GOING NORTH." % [food,water]})
	s.add_choice({"label":"Leave it for him","win":func():
		s.change_mood(2)
		step(4)
		return "You leave it hanging, and turn the open side in, out of the rain."})

func alive() -> void:
	var p := person()
	s.result_title = ""
	s.show_card("Someone walking","A man with a pack stands where the track turns in. He lifts his hand when he knows the camper. It's %s. He made it this far." % who())
	if not s.road_person(p,5.6,false): s.road_sight(str(p.sprite),1.8,10.0)
	look(Vector3(0.1,1.5,5.4),44.0)
	s.add_choice({"label":"Lift a hand back","win":func():
		s.change_mood(10)
		s.walker_step = 5
		if s.walker_kind:
			s.stop_bonus = maxi(s.stop_bonus,1)
			return "He points up the road, then makes a roof with his hands. Something good, up the road."
		return "He nods, shifts the pack, and goes on north."})

func step(n: int) -> void:
	s.walker_step = n
	s.walker_day = h.day

# v76: you look at him (or at where he was), a short locked look through the
# windshield, so he is seen and not only read about.
func look(at := Vector3(0.5,1.55,5.4), fov := 36.0) -> void:
	if s.no_cues or h.get("pov") == null: return
	h.pov.peer(at,fov,2.0)
