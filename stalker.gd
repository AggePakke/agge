extends RefCounted
# Still Here v0.95 (Agge): how one of the dead thinks inside a house. The same
# head for the opening night and for every house on the way.
#
#   doze         stands and sways, or sits against a wall. Sees badly, hears a little.
#   listen       something made a sound: the head turns towards it.
#   investigate  walks to where the sound came from.
#   chase        has seen you and follows the sight of you.
#   search       goes to where it last saw you and looks around there, also in
#                the places people hide.
#   wary         lost you. Stays in the area, and is more awake than before.
#
# It never knows where you are, only what it saw and heard. Before it sees you
# there is always a sign: `notice` has to fill up, and on the way there the
# head turns and you hear it breathe in.

const SPEED := {"doze":0.0,"listen":0.0,"investigate":0.95,"chase":1.62,"search":0.85,"wary":0.6}
const AWAKE := {"doze":0.45,"listen":0.8,"investigate":1.15,"chase":2.0,"search":1.3,"wary":1.25}
const HALF_VIEW := 62.0
const SIGN := 0.28         # notice at which it gives itself away
const GRAB := 0.70

var c                      # the house
var node: Node3D
var order := 0             # which one of them it is
var state := "doze"
var notice := 0.0
var signed := false
var sees := false
var unseen := 9.0          # seconds since it last saw you
var known := Vector2.ZERO  # the last place it saw or heard you
var path: Array = []
var repath := 0.0
var wait := 0.0            # stands still, looking around
var stops := 0             # places left to look in
var target := Vector2.ZERO
var hide = null            # the hiding place it is on its way to
var knows_hide = null      # it saw you go in there
var look := 0.0
var reach := 0.0
var lunge := 0.0
var recover := 0.0
var clock := 0.0           # time in this state
var banging := 0.0
var door = null
var stuck := 0.0
var was := Vector2.ZERO
var speed := 0.0           # how fast it really moved, for the legs
var pace := 1.0            # nobody walks quite alike
var turned_to := Vector2.ZERO
var snaps := 0             # how often it had to be put back on the grid
var next_sound := 3.0
var seated := false        # on the floor, back to the wall
var rising := 0.0          # getting up: it can do nothing else
var fresh := false         # only just began to hunt

func setup(house, body: Node3D, number: int, mood := "doze") -> void:
	c = house
	node = body
	order = number
	state = mood
	pace = c.rng.randf_range(0.93,1.07)
	was = at()
	known = at()
	next_sound = c.rng.randf_range(2.0,6.0)

func at() -> Vector2: return Vector2(node.position.x,node.position.z)
func front() -> Vector2: return Vector2(-sin(node.rotation.y),-cos(node.rotation.y))

func go(to: String) -> void:
	if state == to: return
	state = to
	clock = 0.0
	repath = 0.0
	path = []
	wait = 0.0
	hide = null
	door = null

# ---------------------------------------------------------------- senses

# Nothing in the way, and inside what the eyes cover.
func can_see(me: Vector2) -> bool:
	if c.hidden_in != null: return false
	var gap := at().distance_to(me)
	if gap > view_length(me): return false
	if gap > 1.0:
		var turn := absf(rad_to_deg(front().rotated(-deg_to_rad(look)).angle_to(me-at())))
		if turn > HALF_VIEW: return false
	return c.clear_sight(node.position+Vector3(0,0.8 if seated else 1.5,0),c.body.position+Vector3(0,c.eye_now-0.25,0))

func view_length(me: Vector2) -> float:
	if seated: return lerpf(2.6,5.5,c.light_at(me))
	return lerpf(4.2,9.5,c.light_at(me))*(1.0 if state != "doze" else 0.8)

# Something was heard at p. Walls and shut doors swallow part of it.
func hear(p: Vector2, radius: float) -> void:
	if radius <= 0.0: return
	var gap := at().distance_to(p)
	if not c.clear_line(at(),p): radius *= 0.72
	if gap > radius: return
	var loud := 1.0-gap/radius
	if state == "chase" and unseen < 1.0: return
	var guess := p+Vector2.from_angle(c.rng.randf()*TAU)*gap*0.14
	match state:
		"doze":
			turned_to = guess
			if loud > 0.5: start_looking(guess)
			else: go("listen")
		"listen":
			turned_to = guess
			if clock > 0.7: start_looking(guess)
		_:
			if state == "search" and loud < 0.15: return
			start_looking(guess)

func start_looking(p: Vector2) -> void:
	known = p
	if state == "chase": unseen = maxf(unseen,1.0)
	else:
		go("investigate")
		c.voice(self,"wake")
	repath = 0.0

func watch(delta: float) -> void:
	var me: Vector2 = c.me()
	sees = can_see(me)
	if sees:
		var gap := at().distance_to(me)
		var gain := lerpf(2.1,0.5,clampf(gap/view_length(me),0.0,1.0))*float(AWAKE[state])*float(c.showing())
		# Never from nothing to seen without the sign in between.
		gain = clampf(gain,0.15,1.5)
		if gap < 1.1: gain = 3.0
		notice = minf(1.0,notice+gain*delta)
	else: notice = maxf(0.0,notice-0.4*delta)
	if notice > SIGN and not signed:
		signed = true
		turned_to = me
		c.sign_of(self)
	if notice < 0.08: signed = false
	if state == "chase":
		if sees:
			known = me
			unseen = 0.0
		else:
			unseen += delta
			# For a moment it still knows which way you went.
			if unseen < 0.5 and c.hidden_in == null: known = me
	elif notice >= 1.0:
		known = me
		unseen = 0.0
		go("chase")
		fresh = true
		c.found(self)

# ---------------------------------------------------------------- the way there

func find_way(to: Vector2, hunting: bool) -> void:
	c.doors.prepare(hunting)
	# Two of them never take the same way if there is another one.
	var others: Array = c.taken_ways(self) if hunting else []
	for id in others:
		if not c.grid.is_point_solid(id): c.grid.set_point_weight_scale(id,4.0)
	var from: Vector2i = c.free_cell(at())
	var goal: Vector2i = c.free_cell(to)
	path = []
	for id in c.grid.get_id_path(from,goal,true): path.append(c.cell_pos(id))
	for id in others: c.grid.set_point_weight_scale(id,1.0)
	c.doors.prepare(false)
	# Not back to the middle of the square it already stands in.
	if path.size() > 1: path.pop_front()

func arrived(p: Vector2, near := 0.45) -> bool:
	return at().distance_to(p) < near or (path.is_empty() and repath > 0.0)

func pick_search_spot() -> void:
	hide = null
	stops -= 1
	# The places people hide. It has to be near where it lost you.
	if knows_hide != null: hide = knows_hide
	else:
		for spot in c.hideouts:
			if spot.front.distance_to(known) < 3.6 and not spot in searched and c.rng.randf() < 0.45:
				hide = spot
				break
	if hide != null:
		searched.append(hide)
		target = hide.front
	else: target = c.random_spot_near(known,3.4)
	repath = 0.0
var searched: Array = []

# ---------------------------------------------------------------- every frame

func update(delta: float) -> void:
	clock += delta
	watch(delta)
	var me: Vector2 = c.me()
	var gap := at().distance_to(me)
	var goal := at()
	var fast: float = SPEED[state]*pace
	repath -= delta
	match state:
		"listen":
			if clock > 3.2: go("doze" if notice < 0.1 else "wary")
		"investigate":
			goal = known
			if arrived(known,0.55) and clock > 0.3: begin_search()
		"chase":
			goal = known
			if unseen > 0.9 and (arrived(known,0.5) or unseen > 9.0): begin_search()
		"search":
			if wait > 0.0:
				wait -= delta
				fast = 0.0
				if wait <= 0.0:
					if hide != null and c.hidden_in == hide and (knows_hide == hide or c.rng.randf() < 0.22):
						c.dragged_out(self)
						return
					knows_hide = null
					if stops <= 0:
						known = at()
						go("wary")
					else: pick_search_spot()
			else:
				goal = target
				if arrived(target,0.4) and clock > 0.2: 
					wait = c.rng.randf_range(1.1,2.0) if hide == null else 2.2
					if hide != null and not hide.low: c.scratches(self)
		"wary":
			if wait > 0.0:
				wait -= delta
				fast = 0.0
				if wait <= 0.0:
					target = c.random_spot_near(known,4.5)
					repath = 0.0
			else:
				if clock < 0.1: target = c.random_spot_near(known,4.5)
				goal = target
				if arrived(target,0.4) and clock > 0.2: wait = c.rng.randf_range(1.4,3.4)
	# First it has to get up.
	if seated and state != "doze" and state != "listen":
		seated = false
		rising = c.gets_up(self)
	if rising > 0.0:
		rising -= delta
		clock = 0.0
		turn(delta,me,0.0)
		was = at()
		speed = 0.0
		return
	# It lunges, and then has to catch itself: your moment to get away.
	if lunge > 0.0:
		lunge -= delta
		fast = 3.3
		if lunge <= 0.0: recover = 0.95
	elif recover > 0.0:
		recover -= delta
		fast *= 0.12
	elif state == "chase" and sees and gap < 1.75 and gap > 0.75 and c.clear_line(at(),me):
		lunge = 0.4
		c.voice(self,"lunge")
	if fast > 0.0 and state in SPEED and not state in ["doze","listen"]: walk(goal,fast,me,gap,delta)
	else: door = null
	turn(delta,me,fast)
	var gone := at().distance_to(was)
	speed = lerpf(speed,gone/maxf(delta,0.001),minf(1.0,delta*9.0))
	was = at()
	reach = move_toward(reach,1.0 if state == "chase" and sees and gap < 2.4 else 0.0,delta*2.8)
	next_sound -= delta
	if next_sound <= 0.0:
		c.voice(self,state)
		next_sound = c.rng.randf_range(2.2,4.5) if state == "chase" else c.rng.randf_range(4.5,9.0)
	if c.hidden_in == null and gap < GRAB and state == "chase" and recover <= 0.0 and c.clear_line(at(),me): c.caught(self)

# How it stands when it stands: the name of a clip in undead.gd.
func mood() -> String:
	if seated: return "Sit"
	if state == "listen" or signed and state in ["doze","wary"]: return "Listen"
	if state == "doze": return "Doze"
	if state == "search" and wait > 0.0:
		# At a cupboard it feels along the door. Under a bed it only listens.
		if hide != null and hide.low == false: return "Scratch"
		return "Listen" if hide != null else "Sniff"
	# v0.97: stopped on its way about, it tries the air.
	if state == "wary" and wait > 0.0: return "Sniff"
	return ""

func begin_search() -> void:
	go("search")
	stops = c.rng.randi_range(3,4)
	searched = []
	wait = 0.9
	target = at()

func walk(goal: Vector2, fast: float, me: Vector2, gap: float, delta: float) -> void:
	if repath <= 0.0:
		repath = 0.4 if state == "chase" else 1.0
		find_way(goal,state == "chase")
	var next := goal
	var straight: bool = state == "chase" and sees and gap < 2.6 and c.clear_line(at(),me)
	if straight:
		# Close to a wall or a table it keeps to the path.
		var ahead := at()+(me-at()).normalized()*0.08
		for side in [Vector2(0.1,0),Vector2(-0.1,0),Vector2(0,0.1),Vector2(0,-0.1)]:
			if not c.free_at(ahead+side): straight = false
	if straight: next = me
	else:
		while not path.is_empty() and at().distance_to(path[0]) < 0.10: path.pop_front()
		if path.is_empty(): return
		next = path[0]
	# A shut door between here and there: only one that hunts gets through it.
	door = null
	if state == "chase":
		var from := at()
		for i in mini(3,path.size()):
			if door == null: door = c.doors.between(from,path[i])
			from = path[i]
		if straight: door = c.doors.between(at(),me)
	if door != null:
		banging -= delta
		if banging <= 0.0:
			banging = c.rng.randf_range(0.62,0.95)
			c.bangs(self)
			c.doors.hit(door,node.position)
			if door.broken: repath = 0.0
		return
	# Someone is already in the way.
	for other in c.stalkers():
		if other != self and other.order < order and other.at().distance_to(at()) < 0.6 and front().dot(other.at()-at()) > 0.0: fast *= 0.3
	var way := next-at()
	var step := way.normalized()*minf(fast*delta,way.length())
	if not straight or c.free_at(at()+step):
		node.position.x += step.x
		node.position.z += step.y
	turned_to = next
	# Going nowhere? Then find another way, and at last step back on the grid.
	if step.length() < 0.0001 or at().distance_to(was) < fast*delta*0.2: stuck += delta
	else: stuck = 0.0
	if stuck > 0.8:
		repath = 0.0
		if stuck > 1.6:
			var free: Vector2 = c.cell_pos(c.free_cell(at()))
			node.position.x = free.x
			node.position.z = free.y
			snaps += 1
			stuck = 0.0

func turn(delta: float, me: Vector2, fast: float) -> void:
	var to := turned_to
	if state == "chase" and sees or lunge > 0.0: to = me
	elif door != null: to = Vector2(door.mid.x,door.mid.z)
	elif state == "search" and wait > 0.0 and hide != null: to = hide.at
	var way := to-at()
	# The body follows the feet; the head goes first.
	var off := 0.0
	if way.length() > 0.05: off = rad_to_deg(front().angle_to(way))
	var body_turns: bool = not seated and state != "doze" and (fast > 0.0 or state in ["listen","chase"] or hide != null)
	if body_turns and way.length() > 0.05:
		node.rotation.y = lerp_angle(node.rotation.y,atan2(-way.x,-way.y),minf(1.0,delta*(5.5 if state == "chase" else 3.0 if fast > 0.0 else 1.1)))
	var head := 0.0
	if signed or sees: head = -rad_to_deg(front().angle_to(me-at()))
	elif state == "listen": head = -off
	elif state in ["search","wary"] and wait > 0.0: head = 46.0*sin(clock*1.9)
	elif state == "investigate": head = 16.0*sin(clock*1.4)
	look = move_toward(look,clampf(head,-60.0,60.0),delta*(150.0 if signed else 80.0))
