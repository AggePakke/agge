extends RefCounted
# v71 (Agge 2026-12-18): the stop must be where you turned in. The camp world
# now has the road you came along, behind the camper, and the dirt track you
# took from it to the parking spot. The last seconds of every drive happen in
# this world (north_drive.approach), the rear window looks back up the track to
# the road, and the peephole looks out of the door at the same clearing.
#
# Layout, in camp-local metres (the camp root sits at ORIGIN):
#   the highway runs along x at z = ROAD_Z, you arrive driving towards -x in
#   the right lane, slow down and turn left (+z) onto the track, which ends at
#   the parking pose with the door facing the fire.
const ROAD_Z := -24.0
const LANE := 1.15
const ROAD_W := 7.4
const START_X := 92.0  # v73: a longer run-up, so you see the turn-in coming
const TURN_X := 7.0

var c
var root: Node3D
var points: Array[Vector3] = []   # camper positions along the approach (local)
var heads: Array[Vector3] = []    # headings along the approach
var lengths: Array[float] = []
var total := 0.0
var road_mats: Array = []

func build(camp) -> void:
	c = camp
	root = Node3D.new()
	root.name = "Approach"
	c.root.add_child(root)
	var pose: Transform3D = c.parking_pose()
	var end: Vector3 = pose.origin - c.ORIGIN
	end.y = 0.0
	var f: Vector3 = pose.basis.z
	f.y = 0.0
	f = f.normalized()
	# The path: straight in the lane, then a cubic curve onto the track.
	var a := Vector3(START_X,0,ROAD_Z-LANE)
	var p0 := Vector3(TURN_X,0,ROAD_Z-LANE)
	var p1 := p0 + Vector3(-5.0,0,0)
	var p2 := end - f*12.0
	var p3 := end
	var steps := 24
	for i in steps:
		points.append(a.lerp(p0,float(i)/steps))
	for i in 41:
		var t := float(i)/40.0
		var u := 1.0-t
		points.append(p0*u*u*u + p1*3.0*u*u*t + p2*3.0*u*t*t + p3*t*t*t)
	lengths.append(0.0)
	for i in range(1,points.size()):
		total += points[i].distance_to(points[i-1])
		lengths.append(total)
	for i in points.size():
		var nxt: Vector3 = points[mini(i+1,points.size()-1)]
		var prv: Vector3 = points[maxi(i-1,0)]
		heads.append((nxt-prv).normalized())
	heads[heads.size()-1] = f
	plan_exit()
	dress(p0,p3)
	cal_board()

# v0.98: on a drive the road itself is north_drive's, all the way from one camp
# to the next. This camp's own strip of it steps aside, and so does everything
# further along the road than the drive leaves it room for.
const ROOM := 54.0
var mine: Array = []
var beyond: Array = []
var beyond_of := -1
var plates: Array = []

func on_road(on: bool) -> void:
	for m in mine: m.visible = not on
	var count: int = c.root.get_child_count()
	if beyond_of != count:
		beyond_of = count
		beyond.clear()
		plates.clear()
		var from: Vector3 = c.root.global_position
		for g in c.root.find_children("*","GeometryInstance3D",true,false):
			if g in mine: continue
			if g is MeshInstance3D and g.material_override is StandardMaterial3D and g.material_override in c.ridges:
				plates.append(g)
				continue
			var p: Vector3 = g.global_position-from
			var tall: float = g.get_aabb().size.x
			if absf(p.x-TURN_X) > ROOM and tall < 60.0 and p.z < 40.0: beyond.append(g)
	for g in beyond+plates:
		if not is_instance_valid(g): continue
		if on:
			if not g.has_meta("stood"): g.set_meta("stood",g.visible)
			g.visible = false
		elif g.has_meta("stood"):
			g.visible = g.get_meta("stood")
			g.remove_meta("stood")

# The strip you see from the rear window is made like the road you came along:
# 0 dirt, 1 worn, 2 good asphalt.
var tar: StandardMaterial3D
var earth: Texture2D
var paint: Array[StandardMaterial3D] = []
func surface(kind: float) -> void:
	if tar == null: return
	if not tar.has_meta("tar"): tar.set_meta("tar",tar.albedo_texture)
	if earth == null: earth = ImageTexture.create_from_image(dirt_image(Color(0.37,0.31,0.23)))
	tar.albedo_texture = earth if kind < 0.5 else tar.get_meta("tar")
	for m in paint: m.albedo_color.a = 0.0 if kind < 0.5 else (0.45 if kind < 1.5 else 1.0)

# What stands on the horizon behind the clearing. It isn't seen from the road.
func horizon(on: bool) -> void:
	for g in plates:
		if is_instance_valid(g) and g.has_meta("stood"): g.visible = on and g.get_meta("stood")

# Camper transform (global) at fraction s of the approach.
func at(s: float) -> Transform3D:
	var d := clampf(s,0.0,1.0)*total
	var i := 1
	while i < lengths.size()-1 and lengths[i] < d: i += 1
	var k := 0.0
	var seg: float = lengths[i]-lengths[i-1]
	if seg > 0.0: k = (d-lengths[i-1])/seg
	var pos: Vector3 = points[i-1].lerp(points[i],k)
	var f: Vector3 = heads[i-1].lerp(heads[i],k).normalized()
	var up := Vector3.UP
	var basis := Basis(up.cross(f),up,f)
	return Transform3D(basis,c.ORIGIN+pos+Vector3(0,c.STEP_HEIGHT,0))

# v0.93: the way out again. You back off the parking spot (still at()), and
# then you roll forward down the last of the track and out into your lane.
var out_points: Array[Vector3] = []
var out_lengths: Array[float] = []
const OUT_STEPS := 40

func plan_exit() -> void:
	# From the middle of the track, nose towards the road.
	var from: Vector3 = points[52]
	var away: Vector3 = -heads[52]
	var lane := Vector3(TURN_X-21.0,0,ROAD_Z-LANE)
	var p1 := from+away*7.0
	var p2 := lane+Vector3(9.0,0,0)
	for i in OUT_STEPS+1:
		var t := float(i)/OUT_STEPS
		var u := 1.0-t
		out_points.append(from*u*u*u+p1*3.0*u*u*t+p2*3.0*u*t*t+lane*t*t*t)
	out_points.append(lane+Vector3(-30.0,0,0))
	out_lengths.append(0.0)
	for i in range(1,out_points.size()): out_lengths.append(out_lengths[i-1]+out_points[i].distance_to(out_points[i-1]))

# Camper transform (global) d metres down the way out.
func leaving(d: float) -> Transform3D:
	var i := 1
	while i < out_lengths.size()-1 and out_lengths[i] < d: i += 1
	var k := (d-out_lengths[i-1])/maxf(0.001,out_lengths[i]-out_lengths[i-1])
	var pos: Vector3 = out_points[i-1].lerp(out_points[i],k)
	var before: Vector3 = (out_points[i]-out_points[i-1]).normalized()
	var after: Vector3 = (out_points[mini(i+1,out_points.size()-1)]-out_points[i]).normalized() if i < out_points.size()-1 else before
	var f: Vector3 = before.lerp(after,clampf(k,0,1)*0.5).normalized()
	return Transform3D(Basis(Vector3.UP.cross(f),Vector3.UP,f),c.ORIGIN+pos+Vector3(0,c.STEP_HEIGHT,0))

func near_track(p: Vector3, margin: float) -> bool:
	for q in out_points:
		if Vector2(p.x-q.x,p.z-q.z).length() < margin*0.8: return true
	for q in points:
		if Vector2(p.x-q.x,p.z-q.z).length() < margin: return true
	return false

func flat_box(at: Vector3, size: Vector3, m: Material, yaw := 0.0) -> MeshInstance3D:
	var b: MeshInstance3D = c.hp.bx(at,size,m,root)
	b.rotation.y = yaw
	b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return b

func asphalt_image() -> Image:
	var img := Image.create(32,32,false,Image.FORMAT_RGB8)
	var r := RandomNumberGenerator.new()
	r.seed = 2471
	for y in 32:
		for x in 32:
			var v := 0.17 + r.randf_range(-0.03,0.03)
			if r.randf() < 0.05: v += 0.07
			img.set_pixel(x,y,Color(v,v*1.01,v*1.04))
	return img

func dirt_image(base: Color) -> Image:
	var img := Image.create(32,32,false,Image.FORMAT_RGB8)
	var r := RandomNumberGenerator.new()
	r.seed = 5303
	for y in 32:
		for x in 32:
			var k := r.randf_range(-0.05,0.05)
			if r.randf() < 0.06: k -= 0.08
			if r.randf() < 0.03: k += 0.09
			img.set_pixel(x,y,Color(base.r+k,base.g+k*0.9,base.b+k*0.8))
	return img

func dress(turn: Vector3, end: Vector3) -> void:
	var fwd: Vector3 = heads[heads.size()-1]
	var tex = c.tex
	# Ground on the road side of the clearing, out to the far trees.
	var grass: StandardMaterial3D = c.mat(tex.grass(),0.55)
	grass.albedo_color = Color(0.72,0.77,0.68)
	c.cover_materials.append(grass)
	mine.append(flat_box(Vector3(0,-0.065,-45.0),Vector3(220,0.1,70.4),grass))
	for side in [-1,1]:
		mine.append(flat_box(Vector3(side*77.5,-0.066,0.2),Vector3(65,0.1,20.4),grass))
	# The highway: asphalt, gravel shoulders, a broken yellow centre line and
	# white edge lines, like the road on the drive.
	var asphalt: StandardMaterial3D = c.mat(asphalt_image(),0.25)
	road_mats.append(asphalt)
	mine.append(flat_box(Vector3(0,-0.004,ROAD_Z),Vector3(220,0.02,ROAD_W),asphalt))
	var gravel: StandardMaterial3D = c.mat(tex.grass(),0.4)
	gravel.albedo_color = Color(0.62,0.58,0.5)
	c.cover_materials.append(gravel)
	for side in [-1,1]:
		mine.append(flat_box(Vector3(0,-0.008,ROAD_Z+side*(ROAD_W*0.5+0.7)),Vector3(220,0.02,1.4),gravel))
	var yellow: StandardMaterial3D = c.hp.flat("c9a640")
	var white: StandardMaterial3D = c.hp.flat("b8b8ae")
	road_mats.append_array([yellow,white])
	tar = asphalt
	for m in [yellow,white]:
		m = m as StandardMaterial3D
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_HASH
		paint.append(m)
	var x := -110.0
	while x < 110.0:
		mine.append(flat_box(Vector3(x,0.008,ROAD_Z),Vector3(3.0,0.012,0.14),yellow))
		x += 9.0
	for side in [-1,1]:
		mine.append(flat_box(Vector3(0,0.007,ROAD_Z+side*(ROAD_W*0.5-0.25)),Vector3(220,0.012,0.12),white))
	# The dirt track from the road to the parking spot: packed earth, two
	# darker ruts, grass down the middle.
	var dirt: StandardMaterial3D = c.mat(dirt_image(Color(0.47,0.40,0.30)),0.45)
	var rut: StandardMaterial3D = c.mat(dirt_image(Color(0.33,0.27,0.2)),0.45)
	c.cover_materials.append_array([dirt,rut])
	# Continuous ribbons share their edge vertices around the bend.
	ribbon(dirt,0.,1.78,.018)
	for lane in [-.84,.84]:
		ribbon(rut,lane,.23,.023)
	ribbon(grass,0.,.29,.025)
	# Trees: a band between the road and the clearing (but not on the track),
	# and the forest on the far side of the road.
	var r := RandomNumberGenerator.new()
	r.seed = 7121
	var types: Array = c.TREE_TYPES
	for i in 210:
		var p := Vector3(r.randf_range(-70,108),0,r.randf_range(-62,-30))
		var height:=r.randf_range(8,14)
		if p.x>14. and p.x<41. and p.z> -34.: p.z-=6.
		c.plant(types[i % types.size()],p,height)
	for i in 150:
		var p := Vector3(r.randf_range(-60,104),0,r.randf_range(-19.0,-10.5))
		if near_track(p,5.4): continue
		# Keep the clearing open behind the camper and the door side free.
		if Vector2(p.x-end.x,p.z-end.z).length() < 7.5: continue
		# Keep a view from the rear window back up the track to the road.
		var back: Vector3 = p - (end - fwd*4.7)
		var along: float = -back.dot(fwd)
		var side: float = absf(back.dot(Vector3(fwd.z,0,-fwd.x)))
		# v0.93: a narrow gap. The forest stands close behind you.
		if along > 0.0 and side < along*0.10+3.1: continue
		c.plant(types[(i+3) % types.size()],p,r.randf_range(7,12))
	# v0.93: young spruce along the track, so the rear window looks into woods
	# and not across a lawn.
	for i in 90:
		var k := 24+r.randi_range(0,points.size()-25)
		var f: Vector3 = heads[k]
		var side := 1.0 if i%2 else -1.0
		var p: Vector3 = points[k]+Vector3(f.z,0,-f.x)*side*r.randf_range(4.6,9.5)
		if p.z < ROAD_Z+6.6 or near_track(p,4.2): continue
		if Vector2(p.x-end.x,p.z-end.z).length() < 6.4: continue
		# The door side of the camper is the camp.
		if (p-end).dot(Vector3(fwd.z,0,-fwd.x)) > -2.0 and (p-end).dot(fwd) > -4.5: continue
		if i%3 == 0: c.plant(types[i % types.size()],p,r.randf_range(6,10))
		else: c.plant("forest_tree_spruce_dense" if i%3 == 1 else "forest_fern_low",p,r.randf_range(2.2,4.4) if i%3 == 1 else r.randf_range(0.5,0.9))
	# A few things at the roadside: a mile marker and a bent reflector post.
	var post: StandardMaterial3D = c.hp.flat("d8d4c4")
	flat_box(Vector3(turn.x+1.1,0.55,ROAD_Z+ROAD_W*0.5+1.1),Vector3(0.08,1.1,0.08),post)
	flat_box(Vector3(turn.x+1.1,0.95,ROAD_Z+ROAD_W*0.5+1.06),Vector3(0.1,0.16,0.02),c.hp.flat("b0502e"))
	flat_box(Vector3(turn.x+16.0,0.5,ROAD_Z-ROAD_W*0.5-1.1),Vector3(0.08,1.0,0.08),post)
	landmarks(turn,post)
	preload("res://verge.gd").shoulders(c,self)

# v73: the turn-in reads from a distance: a gravel mouth off the shoulder,
# an old mailbox on a post and a pair of orange reflector posts.
func landmarks(turn: Vector3, post: StandardMaterial3D) -> void:
	var gravel: StandardMaterial3D = c.mat(dirt_image(Color(0.5,0.47,0.4)),0.4)
	c.cover_materials.append(gravel)
	var edge := ROAD_Z+ROAD_W*0.5
	flat_box(Vector3(turn.x-4.3,0.003,edge+1.0),Vector3(8.7,0.02,2.2),gravel)
	var orange: StandardMaterial3D = c.hp.flat("c2702a")
	for x in [turn.x+3.2,turn.x-9.6]:
		var at := Vector3(x,0,edge+1.5)
		if near_track(at,1.6): continue
		flat_box(at+Vector3(0,0.55,0),Vector3(0.09,1.1,0.09),post)
		flat_box(at+Vector3(0,0.98,-0.05),Vector3(0.1,0.16,0.02),orange)
	var box_at := Vector3(turn.x+5.0,0,edge+1.3)
	if not near_track(box_at,1.8):
		var wood: StandardMaterial3D = c.hp.flat("5a4632")
		flat_box(box_at+Vector3(0,0.55,0),Vector3(0.1,1.1,0.1),wood)
		flat_box(box_at+Vector3(0,1.17,0),Vector3(0.48,0.24,0.24),c.hp.flat("3f5a48"))
		flat_box(box_at+Vector3(0,1.30,0),Vector3(0.48,0.04,0.2),c.hp.flat("35493c"))
		flat_box(box_at+Vector3(0.18,1.38,0.13),Vector3(0.03,0.2,0.02),c.hp.flat("a83a2a"))

# v72: Cal's mark. Once the story has shown his first mark, some later
# turn-ins have one too: an orange C and an arrow on a board by the road,
# pointing up the track you are about to take. You see it as you turn in.
var cal_sign: Node3D
var cal_noted := {}

func cal_board() -> void:
	cal_sign = Node3D.new()
	root.add_child(cal_sign)
	# Beside the track, on the driver's side, where the camper is already slow.
	# On the gravel at the far edge of the road, right where you turn in.
	cal_sign.position = Vector3(TURN_X-10.9,0,ROAD_Z+ROAD_W*0.5+0.9)
	cal_sign.rotation.y = deg_to_rad(110)
	var wood: StandardMaterial3D = c.hp.flat("5a4632")
	c.hp.bx(Vector3(0,0.6,0),Vector3(0.1,1.2,0.1),wood,cal_sign)
	var img := Image.create(24,16,false,Image.FORMAT_RGBA8)
	var r := RandomNumberGenerator.new()
	r.seed = 77
	for y in 16:
		for x in 24:
			var v := r.randf_range(-0.04,0.04)
			img.set_pixel(x,y,Color(0.55+v,0.47+v,0.36+v) if y%5 != 0 else Color(0.42,0.35,0.26))
	var paint := Color(0.92,0.45,0.12)
	# The C.
	for y in range(4,12):
		img.set_pixel(4,y,paint); img.set_pixel(5,y,paint)
	for x in range(5,10):
		img.set_pixel(x,3,paint); img.set_pixel(x,12,paint)
	img.set_pixel(10,4,paint); img.set_pixel(10,11,paint)
	# The arrow, pointing up the track.
	for x in range(14,22): img.set_pixel(x,8,paint); img.set_pixel(x,7,paint)
	for d in 4:
		img.set_pixel(14+d,7-d,paint); img.set_pixel(14+d,8+d,paint)
	# A drip where the paint ran.
	for y in range(13,16): img.set_pixel(8,y,Color(paint,0.8))
	var board := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.9,0.6)
	board.mesh = q
	var m := StandardMaterial3D.new()
	m.albedo_texture = ImageTexture.create_from_image(img)
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.roughness = 1.0
	board.material_override = m
	board.position = Vector3(0,1.05,0.06)
	board.rotation.z = deg_to_rad(-4)
	cal_sign.add_child(board)
	cal_sign.visible = false

func mark(stop: int, arrived: bool) -> void:
	if cal_sign == null: cal_board()
	waymark(c.kind)
	var s = c.h.survival if c.h != null else null
	var on := false
	if s != null and s.story != null and int(s.story.step) >= 1:
		on = posmod(int(s.run_salt)*31 + stop*17, 100) < 35
	cal_sign.visible = on
	if on and arrived and not cal_noted.has(stop):
		cal_noted[stop] = true
		s.story.add_page("Another mark","An orange C on a board where I turned in. He stopped here too. Same road. I'm not that far behind.")
		s.change_mood(2)

func ribbon(mat:Material,offset:float,half:float,y:float):
	var strip:=SurfaceTool.new()
	strip.begin(Mesh.PRIMITIVE_TRIANGLES)
	var last:Array[Vector3]=[]
	for i in range(24,points.size()):
		if points[i].z<ROAD_Z+ROAD_W*.5: continue
		var forward:=heads[i]
		var side:=Vector3(forward.z,0,-forward.x)
		var width:=half*(.93+.09*sin(i*1.65+offset))
		if offset==0. and half<.4:
			width*=smoothstep(ROAD_Z+6.,ROAD_Z+11.,points[i].z)
		var center:=points[i]+Vector3.UP*y+side*(offset+.044*sin(i*.5))
		var row:Array[Vector3]=[center-side*width,center+side*width]
		if not last.is_empty():
			for v in [last[0],last[1],row[0],row[0],last[1],row[1]]:
				strip.set_uv(Vector2(v.x,v.z)*.55)
				strip.set_normal(Vector3.UP)
				strip.add_vertex(v)
		last=row
	var mesh:=MeshInstance3D.new()
	mesh.mesh=strip.commit()
	mesh.material_override=mat
	mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mesh)

var trail_sign:Node3D
var trail_faces:Dictionary={}

func waymark(kind:String):
	if not trail_sign:
		trail_sign=Node3D.new()
		root.add_child(trail_sign)
		trail_sign.position=Vector3(19.,0.,ROAD_Z-ROAD_W*.5-1.6)
		trail_sign.rotation.y=1.38
		var wood=c.hp.flat("544737")
		for x in [-.53,.53]:
			c.hp.bx(Vector3(x,.79,0),Vector3(.115,1.58,.115),wood,trail_sign)
		c.hp.bx(Vector3(0,1.57,.12),Vector3(1.86,1.14,.14),wood,trail_sign)
	# Faded forestry boards. One forward-facing quad, cached by destination.
	if not trail_faces.has(kind):
		var symbols={
			"woods":["   #     ","  ###  # "," ##### # ","  ### ###"," ##### # ","####### #","   #   # "],
			"house":["      ## ","    # ## ","   ##### ","  ###### "," ########","  ##  ## ","  ##  ## "],
			"mountains":["   #     ","  ###    "," ## ## # "," ## #####","##   ## #","##  ##  #","#  ##   #"],
			"lake":["   #     ","  ###    "," #####   ","   #     "," ##  ##  ","#  ##  ##"," ##  ##  "],
			"roadside":["  ## ##  ","  ## ##  "," ### ### "," ##   ## "," ## # ## ","##  #  ##","##  #  ##"],
			"campground":["    #    ","   ###   ","   ###   ","  ## ##  "," ##   ## "," ##   ## ","##     ##"]}
		var pixels:Array=symbols.get(kind,symbols.woods)
		var img:=Image.create(36,22,false,Image.FORMAT_RGB8)
		var ink:=Color("d4c7a2")
		img.fill(Color("465747"))
		for y in 22:
			for x in 36:
				if x in [1,34] or y in [1,20]: img.set_pixel(x,y,ink)
				elif (x*39+y*97+x*y)%17<2: img.set_pixel(x,y,Color("3d4d40"))
		for y in 7:
			for x in 9:
				if pixels[y][x]=="#": img.fill_rect(Rect2i(14+x*2,4+y*2,2,2),ink)
		img.fill_rect(Rect2i(5,10,8,2),ink)
		for i in 5:
			img.fill_rect(Rect2i(4+i,10-i,2,2),ink)
			img.fill_rect(Rect2i(4+i,10+i,2,2),ink)
		for x in [7,28]:
			for y in [3,18]: img.set_pixel(x,y,Color("574636"))
		var m:=StandardMaterial3D.new()
		m.albedo_texture=ImageTexture.create_from_image(img)
		m.texture_filter=BaseMaterial3D.TEXTURE_FILTER_NEAREST
		m.roughness=1.
		var face:=MeshInstance3D.new()
		var q:=QuadMesh.new()
		q.size=Vector2(1.8,1.1)
		face.mesh=q
		face.material_override=m
		face.position=Vector3(0,1.57,.198)
		trail_sign.add_child(face)
		trail_faces[kind]=face
	for key in trail_faces: trail_faces[key].visible=key==kind
