extends RefCounted
# Still Here v0.95 (Agge): the doors inside a house. You can pull one shut
# behind you: it stops them seeing you, and it stops them, for a while. One
# that is after you beats on the leaf until the lock gives.
#
# A door turns on its hinge between two places. The grid the dead find their
# way on knows both: a shut door is a wall to one that only wanders, and
# something to break for one that hunts.

const HITS := 6            # blows before it gives
const REACH := 1.75        # metres from which you can move it

var c                      # the house (house_phase or raid_house)
var all: Array = []

func setup(house) -> void:
	c = house
	all.clear()

# hinge: the foot of the hinge side. along: from the hinge to the lock when it
# is shut. into: the way the leaf points when it stands open.
func add(hinge: Vector3, along: Vector3, into: Vector3, width: float, open: bool, mat: Material = null) -> Dictionary:
	var pivot := Node3D.new()
	c.root.add_child(pivot)
	pivot.position = hinge
	var skin: Material = mat if mat != null else c.mats.door
	var tall: float = c.DOOR_H-0.05
	c.bx(Vector3(width*0.5,tall*0.5+0.01,0),Vector3(width-0.03,tall,0.04),skin,pivot)
	for y in [0.58,1.58]: c.bx(Vector3(width*0.5,y,0),Vector3(width-0.32,0.66,0.055),skin,pivot)
	c.bx(Vector3(width-0.1,1.02,0),Vector3(0.12,0.03,0.15),c.mats.metal,pivot)
	var still := StaticBody3D.new()
	still.collision_layer = 2
	still.collision_mask = 0
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(width-0.03,tall,0.07)
	shape.shape = box
	still.position = Vector3(width*0.5,tall*0.5,0)
	still.add_child(shape)
	pivot.add_child(still)
	var voice := AudioStreamPlayer3D.new()
	voice.unit_size = 4.0
	voice.max_distance = 24.0
	voice.position = Vector3(width*0.5,1.1,0)
	pivot.add_child(voice)
	var d := {"pivot":pivot,"body":still,"voice":voice,"hinge":hinge,"along":along,"into":into,"width":width,
		"open":open,"broken":false,"hits":HITS,"mid":hinge+along*width*0.5,"shut_cells":[],"open_cells":[],"moving":false,
		"shut_at":atan2(-along.z,along.x),"open_at":atan2(-into.z,into.x)}
	pivot.rotation.y = d.open_at if open else d.shut_at
	all.append(d)
	return d

# Which squares of the floor the leaf takes, shut and open. Called once the
# grid of walls and furniture is there.
func learn_cells() -> void:
	for d in all:
		d.shut_cells = cells_along(d.hinge,d.along,d.width)
		d.open_cells = cells_along(d.hinge+d.into*0.12,d.into,d.width-0.12)
	for d in all: lay(d,false)

func cells_along(from: Vector3, way: Vector3, length: float) -> Array:
	var out := []
	var side := Vector3(-way.z,0,way.x)
	var lo := from-side*0.21
	for x in range(0,int(ceil(length/0.08))+1):
		for y in range(0,7):
			var p := lo+way*minf(x*0.08,length)+side*y*0.07
			var id: Vector2i = c.cell_of(p)
			if not id in out and not c.grid.is_point_solid(id): out.append(id)
	return out

# Puts the leaf on the grid as it stands now. For one that hunts a shut door
# is a slow way through, not a wall.
func lay(d: Dictionary, hunting: bool) -> void:
	for id in d.shut_cells+d.open_cells:
		c.grid.set_point_solid(id,false)
		c.grid.set_point_weight_scale(id,1.0)
	if d.broken: return
	if d.open:
		for id in d.open_cells: c.grid.set_point_solid(id,true)
	else:
		for id in d.shut_cells:
			if hunting: c.grid.set_point_weight_scale(id,9.0)
			else: c.grid.set_point_solid(id,true)

func prepare(hunting: bool) -> void:
	for d in all: lay(d,hunting)

# The shut door that stands in the way from here to there, if any.
func between(from: Vector2, to: Vector2):
	for d in all:
		if d.broken or d.open: continue
		var a := Vector2(d.hinge.x,d.hinge.z)
		var b := a+Vector2(d.along.x,d.along.z)*float(d.width)
		if Geometry2D.segment_intersects_segment(from,to,a,b) != null: return d
	return null

# The door you are looking at.
func looked_at(eye: Vector3, way: Vector3):
	var best = null
	var close := 99.0
	for d in all:
		if d.broken or d.moving: continue
		var leaf: Vector3 = d.hinge+(d.into if d.open else d.along)*float(d.width)*0.55+Vector3(0,1.05,0)
		var gap: Vector3 = d.mid+Vector3(0,1.05,0)
		for at in [leaf,gap]:
			var to: Vector3 = at-eye
			var flat := Vector2(to.x,to.z).length()
			if flat > REACH: continue
			var angle := rad_to_deg(Vector2(way.x,way.z).angle_to(Vector2(to.x,to.z)))
			if absf(angle) > 34.0: continue
			if at == gap and d.open and flat < 0.75: continue
			if flat < close:
				close = flat
				best = d
	return best

func in_the_gap(d: Dictionary, p: Vector3) -> bool:
	var rel: Vector3 = p-d.hinge
	var k := rel.dot(d.along)
	var side: float = absf(rel.dot(d.into))
	return k > -0.25 and k < float(d.width)+0.25 and side < 0.42

# Says whether it moved.
func toggle(d: Dictionary, quiet := false) -> bool:
	if d.broken or d.moving: return false
	if d.open:
		# Not while somebody stands in it.
		if in_the_gap(d,c.body.position): return false
		for p in c.crowd():
			if in_the_gap(d,p): return false
	swing(d,not d.open,0.5 if quiet else 0.24)
	say(d,"creak" if quiet else "door",-14.0 if quiet else -6.0,1.0)
	return true

func swing(d: Dictionary, open: bool, time: float) -> void:
	d.open = open
	d.moving = true
	lay(d,false)
	var to: float = d.open_at if open else d.shut_at
	var from: float = d.pivot.rotation.y
	var t: Tween = d.pivot.create_tween()
	t.tween_property(d.pivot,"rotation:y",from+wrapf(to-from,-PI,PI),time).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	t.tween_callback(func(): d.moving = false)

# A fist on the other side.
func hit(d: Dictionary, from: Vector3) -> void:
	if d.broken or d.open: return
	d.hits -= 1
	say(d,"thump",-2.0,c.rng.randf_range(0.8,1.05))
	var away: float = signf((d.mid-from).dot(d.into))
	var t: Tween = d.pivot.create_tween()
	# Every blow shows: the leaf jumps, splits, and at the end the lock gives a gap.
	split(d,HITS-d.hits)
	var gap: float = {2:0.03,1:0.075}.get(d.hits,0.0)*away
	t.tween_property(d.pivot,"rotation:y",d.shut_at+gap+0.06*away,0.04)
	t.tween_property(d.pivot,"rotation:y",d.shut_at+gap,0.16).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	if d.hits <= 0: burst(d)

# A crack from where the hands land, raw wood along its edge.
func split(d: Dictionary, number: int) -> void:
	var at := Vector2(d.width*(0.30+0.13*(number%4)),1.52-0.17*(number%3)+0.05*number)
	var lean: float = [18.0,-31.0,9.0,-14.0,37.0,-5.0][number%6]
	for k in 3:
		var tall := 0.17+0.03*number-0.03*k
		var wide := 0.012+0.002*number
		for skin in [[wide*2.4,0.0585,"b08a5c"],[wide,0.0595,"120c09"]]:
			var bit: MeshInstance3D = c.bx(Vector3(at.x,at.y-tall*0.5,0),Vector3(skin[0],tall,skin[1]),c.flat(skin[2]),d.pivot)
			bit.rotation_degrees.z = lean
		at += Vector2(sin(deg_to_rad(lean)),-cos(deg_to_rad(lean)))*tall*0.95
		lean = -lean*0.7+6.0*k

# The lock gives and the leaf hangs from its lower hinge.
func burst(d: Dictionary) -> void:
	d.broken = true
	d.open = true
	lay(d,false)
	say(d,"slam",0.0,0.85)
	if is_instance_valid(d.body): d.body.queue_free()
	var from: float = d.pivot.rotation.y
	var t: Tween = d.pivot.create_tween()
	t.tween_property(d.pivot,"rotation:y",from+wrapf(d.open_at-from,-PI,PI),0.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.parallel().tween_property(d.pivot,"rotation_degrees:x",4.0,0.5).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)

func say(d: Dictionary, kind: String, volume: float, pitch: float) -> void:
	var stream = c.recorded_or(kind,null)
	if stream == null: return
	d.voice.stream = stream
	d.voice.volume_db = volume
	d.voice.pitch_scale = pitch
	d.voice.play()
