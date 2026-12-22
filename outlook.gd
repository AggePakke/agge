extends RefCounted
# Still Here v0.93: every stop looks like itself. The camp world gets two
# things per stop, both picked from the run and the stop number, so the
# windshield, the door, the peephole and the rear window always agree:
# - far: something on the horizon (a farm, a church, a lookout tower, a
#   stopped train, and very rarely a city).
# - behind: what you drove past just before you stopped. You see it from the
#   rear window.
# Nothing here can be clicked, and nothing comes back two stops in a row.
const FAR := ["none","farm","pylons","tower","none","steeple","smoke","train","water","none"]
const BEHIND := ["none","car","gate","shelter","sign","luggage","posts","trailer"]
const PLACES := {
	"lake":["LAKE ROAD","SAND BAY","LAKE 2 MI","BOAT RAMP"],
	"house":["HALVORSEN","OLD MILL RD","R. NELSON","CO RD 8"],
	"woods":["TIMBER RD","CAMP 4","SPUR 71","NO WINTER USE"],
	"mountains":["RIDGE RD","LOOKOUT","CREEK TRAIL","STONE PASS"],
	"roadside":["OLD 71","REST AREA","NO SERVICES","OLD RIVER RD"],
	"campground":["PINE CAMP","CAMPING 1 MI","SITES 1-24","CAMP LOOP"]}

var c
var root: Node3D
var far := {}
var behind := {}
var plates: Array[StandardMaterial3D] = []
var board: Label3D
var far_now := "none"
var behind_now := "none"

func build(camp) -> void:
	c = camp
	root = Node3D.new()
	root.name = "Outlook"
	c.root.add_child(root)
	build_behind()
	board = Label3D.new()
	board.font = load("res://fonts/PixelifySans.ttf")
	board.font_size = 40
	board.outline_size = 0
	board.pixel_size = 0.0062
	board.modulate = Color("d4c7a2")
	board.double_sided = false
	board.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST

# The same stop always gives the same answer. A shuffled round of all of them,
# then a new round, so nothing repeats until the others have had their turn.
static func pick(list: Array, stop: int, salt: int, offset: int) -> String:
	var lap := int(floor(float(stop)/list.size()))
	var r := RandomNumberGenerator.new()
	r.seed = salt*97+lap*1013+offset
	var order := list.duplicate()
	for i in range(order.size()-1,0,-1):
		var j := r.randi_range(0,i)
		var keep = order[i]
		order[i] = order[j]
		order[j] = keep
	return order[posmod(stop,list.size())]

static func far_for(stop: int, salt: int, day: int) -> String:
	# A city is the rarest thing on the horizon.
	if day >= 6 and posmod(hash([salt,stop,"city"]),100) < 4: return "city"
	return pick(FAR,stop,salt,3)

func show(kind: String, stop: int) -> void:
	if root == null: return
	var salt := 0
	var day := 1
	if c.h != null and c.h.survival != null:
		salt = int(c.h.survival.run_salt)
		day = int(c.h.day)
	far_now = far_for(stop,salt,day)
	behind_now = pick(BEHIND,stop,salt,11)
	if stop <= 0: behind_now = "none"
	if far_now != "none" and not far.has(far_now): hang(far_now)
	for k in far: far[k].visible = k == far_now
	if far.has(far_now):
		# Left or right of the middle, over the lowest part of the trees.
		var side := 1.0 if posmod(hash([salt,stop]),2) == 0 else -1.0
		settle(far[far_now],kind,side)
	for k in behind: behind[k].visible = k == behind_now
	if board.get_parent() == null and c.approach != null and c.approach.trail_sign != null:
		c.approach.trail_sign.add_child(board)
		c.hp.bx(Vector3(0,2.37,0.12),Vector3(1.86,0.36,0.1),c.hp.flat("465747"),c.approach.trail_sign)
		board.position = Vector3(0,2.37,0.18)
	var names: Array = PLACES.get(kind,PLACES.woods)
	board.text = names[posmod(salt+stop*3,names.size())]

# Its feet stand in the near treeline of the painted backdrop.
static func settle(q: MeshInstance3D, kind: String, side: float) -> void:
	var tall: float = (q.mesh as QuadMesh).size.y
	q.position = Vector3(side*{"lake":19.0,"house":39.0,"mountains":16.0,"woods":6.0}.get(kind,16.0),tall*0.5+{"lake":4.9,"house":4.7,"mountains":5.0,"woods":7.5}.get(kind,5.0),72.0)
	if kind == "mountains": q.position.x = 3.0 if side > 0.0 else -31.0

func light(tint: Color, foggy: bool) -> void:
	for m in plates: m.albedo_color = Color(tint.r,tint.g,tint.b,0.25 if foggy else 1.0)

# ---------- the horizon ----------

func hang(name: String) -> void:
	var plate := paint(name)
	var q := MeshInstance3D.new()
	var mesh := QuadMesh.new()
	mesh.size = Vector2(plate.get_width(),plate.get_height())*0.17
	q.mesh = mesh
	var m := StandardMaterial3D.new()
	m.albedo_texture = plate
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	m.disable_fog = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	plates.append(m)
	q.material_override = m
	q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	q.position = Vector3(0,mesh.size.y*0.5+2.1,72.0)
	q.rotation_degrees.y = 180
	q.layers = 1
	root.add_child(q)
	far[name] = q

# Flat silhouettes in two or three tones, already hazed by the distance.
static func paint(name: String) -> ImageTexture:
	var img := Image.create(256,96,false,Image.FORMAT_RGBA8)
	img.fill(Color(0,0,0,0))
	var dark := Color("333f45")
	var mid := Color("43515a")
	var pale := Color("66747d")
	var r := RandomNumberGenerator.new()
	r.seed = name.hash()
	match name:
		"farm":
			box(img,96,62,44,34,mid)
			for y in 14: box(img,94+y,61-y,48-y*2,1,dark)       # barn roof
			box(img,112,76,12,20,dark)
			box(img,148,36,13,60,pale)                             # silo
			box(img,150,32,9,4,mid)
			box(img,151,36,2,60,mid)
			box(img,60,74,22,22,mid)
			for y in 8: box(img,58+y,73-y,26-y*2,1,dark)
			box(img,185,40,2,56,dark)                              # windmill
			for a in 8:
				var d := Vector2.from_angle(a*TAU/8.0+0.2)
				line(img,Vector2(186,40),Vector2(186,40)+d*9.0,dark)
			for i in 9: box(img,196+i*6,88,1,8,mid)
			box(img,194,90,56,1,mid)
		"pylons":
			for i in 3:
				var x := 40+i*84
				var top := 14+i*3
				line(img,Vector2(x,top),Vector2(x-9,96),mid)
				line(img,Vector2(x,top),Vector2(x+9,96),mid)
				for k in 5:
					var y := top+14+k*14
					var w := (y-top)*0.11
					line(img,Vector2(x-w,y),Vector2(x+w+1.5,y+13),pale)
					line(img,Vector2(x+w,y),Vector2(x-w-1.5,y+13),pale)
				for y in [top+8,top+18]: box(img,x-14,y,29,1,mid)
				if i < 2:
					for s in [-13,13]:
						var last := Vector2(x+s,top+9)
						for k in range(1,13):
							var t := k/12.0
							var at := Vector2(x+s+84*t,top+9+3*t+15.0*4.0*t*(1.0-t)*0.35)
							line(img,last,at,pale)
							last = at
		"tower":
			for s in [-1,1]:
				line(img,Vector2(128+s*6,34),Vector2(128+s*13,96),dark)
			for k in 4:
				line(img,Vector2(121-k*1.6,40+k*14),Vector2(136+k*1.6,53+k*14),mid)
				line(img,Vector2(135+k*1.6,40+k*14),Vector2(120-k*1.6,53+k*14),mid)
			box(img,117,20,23,14,mid)
			box(img,119,23,19,6,pale)
			for y in 6: box(img,115+y*2,19-y,27-y*4,1,dark)
			box(img,114,34,29,1,dark)
		"steeple":
			box(img,112,66,34,30,pale)
			for y in 11: box(img,110+y,65-y,38-y*2,1,mid)
			box(img,146,46,13,50,pale)
			for y in 22: box(img,146+int(y*0.3),45-y,maxi(1,13-int(y*0.6)),1,mid)
			box(img,152,16,1,8,dark)
			box(img,150,18,5,1,dark)
			box(img,151,54,3,6,dark)
			for i in 6:
				var x := 30+i*13+(90 if i > 3 else 0)
				var w := r.randi_range(9,14)
				box(img,x,84,w,12,mid)
				for y in 5: box(img,x-1+y,83-y,w+2-y*2,1,dark)
		"smoke":
			var x := 128.0
			var w := 2.0
			for y in range(95,4,-1):
				x += sin(y*0.13)*0.35+0.22
				w += 0.13
				for px in range(int(x-w),int(x+w)):
					var edge := 1.0-absf(px-x)/w
					var a := clampf(edge*1.6,0,1)*(0.25+0.55*y/96.0)
					a = floorf(a*4.0)/4.0
					if r.randf() < 0.92: img.set_pixel(clampi(px,0,255),y,Color(0.27,0.29,0.32,a))
		"train":
			for i in 7:
				var x := 12+i*33
				var tone: Color = [mid,Color("7b6a66"),mid,pale,Color("66757a"),Color("7b6a66"),mid][i]
				if i == 3: box(img,x,71,30,4,tone)
				else: box(img,x,61,30,14,tone)
				if i in [1,5]: box(img,x+11,63,8,12,tone.darkened(0.3))
				for wx in [x+3,x+8,x+20,x+25]: box(img,wx,75,3,3,dark)
			box(img,0,78,256,9,dark)
		"water":
			for y in range(68,90):
				for px in range(20,236):
					if y-68 < absf(sin(px*0.03))*2.0: continue
					var glint := r.randf() < 0.06
					img.set_pixel(px,y,Color("c3ced2") if glint else Color("93a3ab") if (y+px/9)%4 else Color("a5b3b9"))
			for i in 26: box(img,24+i*8+r.randi_range(-2,2),66-r.randi_range(0,2),7,3,mid)
		"city":
			# Dead: no light in any window, one tower burnt out, smoke over it.
			var x := 6
			while x < 246:
				var middle := 1.0-absf(x-128.0)/128.0
				var tall := int(18+r.randf_range(8,34)*middle+middle*26.0)
				var w := r.randi_range(6,14)
				var tone := Color("5c6a74").lerp(Color("7d8b95"),r.randf_range(0.0,0.9))
				box(img,x,96-tall,w,tall,tone)
				if r.randf() < 0.3: box(img,x+w/2,96-tall-5,1,5,tone)
				for wy in range(96-tall+3,94,4):
					for wx in range(x+2,x+w-1,3):
						if r.randf() < 0.55: img.set_pixel(wx,wy,tone.darkened(0.13))
				if tall > 52 and r.randf() < 0.5:
					for k in 5: box(img,x+r.randi_range(0,w-2),96-tall+k,2,r.randi_range(1,5),Color(0,0,0,0))
				x += w+r.randi_range(0,3)
			for i in 260:
				var t := r.randf()
				var px := int(150+t*70+r.randf_range(-5,5)*(1.0+t*3.0))
				var y := int(44-t*34+r.randf_range(-3,3)*(1.0+t*2.0))
				if px < 255 and y > 0: img.set_pixel(px,y,Color(0.32,0.34,0.38,0.5))
	fringe(img,r)
	return ImageTexture.create_from_image(img)

# The near treeline runs in front of its feet, in the colour the painted
# backdrops use, thinning out to both sides.
static func fringe(img: Image, r: RandomNumberGenerator) -> void:
	var w := img.get_width()
	var h := img.get_height()
	var tips := PackedFloat32Array()
	tips.resize(w)
	tips.fill(h)
	var x := 0
	while x < w:
		var taper := clampf(minf(x,w-x)/46.0,0.0,1.0)
		var tall := (6.0+r.randf_range(4.0,12.0))*taper
		var half := maxf(2.0,tall*0.3)
		for dx in range(-int(half),int(half)+1):
			var px := x+dx
			if px >= 0 and px < w: tips[px] = minf(tips[px],h-tall*(1.0-0.75*absf(dx)/(half+0.5)))
		x += r.randi_range(2,4)
	for px in w:
		for y in range(int(tips[px]),h):
			var edge := y-int(tips[px]) < 2
			img.set_pixel(px,y,Color("35443d") if edge else Color("2b3832"))

static func box(img: Image, x: float, y: float, w: float, h: float, col: Color) -> void:
	img.fill_rect(Rect2i(int(x),int(y),maxi(1,int(w)),maxi(1,int(h))).intersection(Rect2i(0,0,img.get_width(),img.get_height())),col)

static func line(img: Image, a: Vector2, b: Vector2, col: Color) -> void:
	var n := int(maxf(absf(a.x-b.x),absf(a.y-b.y)))+1
	for i in n+1:
		var p := a.lerp(b,float(i)/n)
		if p.x >= 0 and p.y >= 0 and p.x < img.get_width() and p.y < img.get_height(): img.set_pixelv(Vector2i(p),col)

# ---------- behind the camper ----------

# A point on the track behind the parked camper: back metres back, side metres
# to the right as you see it from the rear window.
func spot(back: float, side: float) -> Vector3:
	var a = c.approach
	var i: int = a.points.size()-1
	var gone := 0.0
	while i > 1 and gone < back:
		gone += a.points[i].distance_to(a.points[i-1])
		i -= 1
	var f: Vector3 = a.heads[i]
	return a.points[i]+Vector3(f.z,0,-f.x)*side

func heading(back: float) -> float:
	var a = c.approach
	var i: int = a.points.size()-1
	var gone := 0.0
	while i > 1 and gone < back:
		gone += a.points[i].distance_to(a.points[i-1])
		i -= 1
	return atan2(a.heads[i].x,a.heads[i].z)

func group(name: String, back: float, side: float, turn := 0.0) -> Node3D:
	var n := Node3D.new()
	n.position = spot(back,side)
	n.rotation.y = heading(back)+deg_to_rad(turn)
	root.add_child(n)
	behind[name] = n
	n.hide()
	return n

func build_behind() -> void:
	if c.approach == null: return
	var hp = c.hp
	var wood: Material = hp.flat("57493a")
	var grey: Material = hp.flat("70766f")
	var rust: Material = hp.flat("6d4632")
	# A car with its nose in the ditch and one door open.
	var n := group("car",12.5,3.7,24)
	var road = c.h.v4.highway
	var car: Node3D = road.car("6b5a48",false)
	car.rotation_degrees = Vector3(5,0,7)
	n.add_child(car)
	# A farm gate somebody left open.
	n = group("gate",9.5,-2.9,0)
	for y in [0.35,0.62,0.9,1.16]: hp.bx(Vector3(-1.5,y,0.9),Vector3(3.0,0.06,0.05),grey,n).rotation_degrees.y = 34
	for x in [-2.7,-1.5,-0.35]: hp.bx(Vector3(x,0.75,0.9+(x+1.5)*-0.67),Vector3(0.07,0.95,0.07),grey,n)
	hp.bx(Vector3(0.1,0.75,0),Vector3(0.18,1.5,0.18),wood,n)
	hp.bx(Vector3(5.6,0.75,0),Vector3(0.18,1.5,0.18),wood,n)
	# A bus shelter with nobody in it.
	n = group("shelter",16.5,-4.6,70)
	hp.bx(Vector3(0,1.15,-0.7),Vector3(2.6,2.3,0.08),wood,n)
	for x in [-1.3,1.3]: hp.bx(Vector3(x,1.15,0),Vector3(0.08,2.3,1.4),wood,n)
	hp.bx(Vector3(0,2.36,0.1),Vector3(3.0,0.12,1.9),grey,n)
	hp.bx(Vector3(0,0.45,-0.4),Vector3(2.2,0.08,0.4),rust,n)
	hp.bx(Vector3(0.6,0.62,-0.4),Vector3(0.34,0.26,0.22),hp.flat("7a3f3a"),n)
	# The back of a road sign, bent.
	n = group("sign",10.5,3.1,8)
	hp.bx(Vector3(0,1.0,0),Vector3(0.09,2.0,0.09),grey,n).rotation_degrees.z = 9
	hp.bx(Vector3(-0.3,1.9,0.06),Vector3(1.15,0.8,0.04),hp.flat("8a908c"),n).rotation_degrees.z = 9
	hp.bx(Vector3(-0.3,1.9,0.09),Vector3(1.15,0.06,0.03),grey,n).rotation_degrees.z = 9
	# Somebody packed, and then walked on without it.
	n = group("luggage",6.8,2.0,15)
	hp.bx(Vector3(0,0.24,0),Vector3(0.7,0.46,0.24),hp.flat("6c3a31"),n)
	hp.bx(Vector3(0,0.5,0),Vector3(0.2,0.05,0.05),hp.flat("2d2925"),n)
	hp.bx(Vector3(0.75,0.09,0.35),Vector3(0.74,0.16,0.5),hp.flat("435a63"),n).rotation_degrees.y = 28
	hp.bx(Vector3(0.6,0.02,-0.5),Vector3(0.5,0.03,0.36),hp.flat("a39a83"),n).rotation_degrees.y = -20
	hp.bx(Vector3(1.4,0.02,-0.15),Vector3(0.34,0.03,0.42),hp.flat("8c5a55"),n).rotation_degrees.y = 40
	# Fence posts with the wire gone.
	n = group("posts",8.0,3.4,0)
	for i in 6:
		var p: MeshInstance3D = hp.bx(Vector3(0.12*sin(i*2.0),0.52,-i*2.4+2.0),Vector3(0.13,1.04,0.13),wood,n)
		p.rotation_degrees = Vector3(sin(i*3.1)*7,0,cos(i*1.7)*8)
	# A camping trailer that never got further than this.
	n = group("trailer",15.0,4.7,-38)
	hp.bx(Vector3(0,1.25,0),Vector3(2.0,1.7,3.6),hp.flat("9b9684"),n)
	hp.bx(Vector3(0,1.0,0),Vector3(2.03,0.22,3.63),hp.flat("5b7277"),n)
	hp.bx(Vector3(0,1.62,1.81),Vector3(1.3,0.5,0.03),hp.flat("23292b"),n)
	hp.bx(Vector3(1.01,1.55,0.7),Vector3(0.03,0.5,0.9),hp.flat("23292b"),n)
	hp.bx(Vector3(1.01,1.1,-0.8),Vector3(0.04,1.4,0.66),hp.flat("3a3630"),n)
	hp.bx(Vector3(0,0.27,0),Vector3(1.8,0.34,3.3),hp.flat("2a2a27"),n)
	for x in [-1.0,1.0]: hp.bx(Vector3(x,0.32,0.2),Vector3(0.2,0.66,0.66),hp.flat("191919"),n)
	hp.bx(Vector3(0,0.4,2.3),Vector3(0.1,0.08,1.2),grey,n)
