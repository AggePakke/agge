extends RefCounted
# Still Here v57: the camper remembers too. Bad nights leave marks that stay
# for the rest of the run: blood dried into the floor by the seat, claw
# gouges on the inside of the door, a crack in the rear window, mud tracked
# in. A glance around the cabin tells you how the run has gone.

var s
var h
var marks := {}          # kind -> count (saved)
var nodes: Array = []

const KINDS := ["blood","claws","crack","mud"]

func setup(survival) -> void:
	s = survival
	h = survival.h

func add(kind: String) -> void:
	marks[kind] = mini(3,int(marks.get(kind,0)) + 1)
	sync()

# After each night: decide what it left behind.
func after_night(event: String, lost_hp: int) -> void:
	if lost_hp >= 10: add("blood")
	if event in ["ulv","m_wolf","m_bear","vildsvin","dyr","m_horde"] and s.roll(60): add("claws")
	if event in ["vindue","m_woman","m_woman2","tyv","m_horde"] and s.roll(45): add("crack")
	if event in ["regn","storm","laek","hagl"] and s.roll(40): add("mud")

func sync() -> void:
	for n in nodes:
		if is_instance_valid(n): n.queue_free()
	nodes.clear()
	if h.world == null: return
	var b: int = int(marks.get("blood",0))
	for i in b:
		decal(blood_tex(i),Vector3(0.5-0.2*i,0.03,0.4-0.7*i),Vector3(-90,0,30*i),0.007,h.world)
	var c: int = int(marks.get("claws",0))
	if c > 0 and h.has_meta("side_door"):
		var hinge: Node3D = h.get_meta("side_door")
		for i in c:
			decal(claw_tex(i),Vector3(-0.16,0.9+0.35*i,0.45+0.2*i),Vector3(0,-90,8*i),0.005,hinge)
	var k: int = int(marks.get("crack",0))
	var glass: Texture2D = null
	if ResourceLoader.exists("res://art/glass_crack.png"): glass = load("res://art/glass_crack.png")
	for i in k:
		if glass != null:
			decal(glass,Vector3(-0.38+0.4*i,2.0-0.1*i,-4.49),Vector3(0,0,25*i),0.42/glass.get_width(),h.world)
		else:
			decal(crack_tex(i),Vector3(-0.38+0.4*i,2.0-0.1*i,-4.49),Vector3(0,0,25*i),0.0035,h.world)
	var m: int = int(marks.get("mud",0))
	for i in m:
		decal(mud_tex(i),Vector3(0.85-0.25*i,0.03,0.9-0.5*i),Vector3(-90,0,75+15*i),0.007,h.world)

func decal(tex: Texture2D, at: Vector3, rot: Vector3, px: float, parent: Node3D) -> void:
	var sp := Sprite3D.new()
	sp.texture = tex
	sp.pixel_size = px
	sp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	sp.position = at
	sp.rotation_degrees = rot
	sp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISABLED
	sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(sp)
	nodes.append(sp)

func img(w: int, hgt: int) -> Image:
	var i := Image.create(w,hgt,false,Image.FORMAT_RGBA8)
	i.fill(Color(0,0,0,0))
	return i

func blood_tex(seed_v: int) -> ImageTexture:
	var r := RandomNumberGenerator.new()
	r.seed = 11 + seed_v
	var i := img(48,48)
	for k in 7:
		var cx := r.randf_range(14,34)
		var cy := r.randf_range(14,34)
		var rad := r.randf_range(4,11)
		for y in 48:
			for x in 48:
				if Vector2(x-cx,y-cy).length() < rad + r.randf_range(-1.5,1.5):
					i.set_pixel(x,y,Color(0.26,0.05,0.04,0.85))
	return ImageTexture.create_from_image(i)

func claw_tex(seed_v: int) -> ImageTexture:
	var r := RandomNumberGenerator.new()
	r.seed = 21 + seed_v
	var i := img(40,48)
	for k in 4:
		var x0 := 8 + k*7 + r.randi_range(-1,1)
		for y in range(4,44):
			var x := x0 + int((y-4)*0.18)
			if r.randf() < 0.9:
				i.set_pixel(x,y,Color(0.12,0.08,0.05,0.9))
				i.set_pixel(x+1,y,Color(0.75,0.62,0.45,0.7))
	return ImageTexture.create_from_image(i)

func crack_tex(seed_v: int) -> ImageTexture:
	var r := RandomNumberGenerator.new()
	r.seed = 31 + seed_v
	var i := img(64,48)
	var c := Color(0.85,0.9,0.95,0.55)
	for k in 9:
		var p := Vector2(32,24)
		var dir := Vector2.RIGHT.rotated(TAU*k/9.0 + r.randf_range(-0.3,0.3))
		for step in r.randi_range(10,24):
			dir = dir.rotated(r.randf_range(-0.4,0.4))
			p += dir
			if p.x < 0 or p.y < 0 or p.x >= 64 or p.y >= 48: break
			i.set_pixel(int(p.x),int(p.y),c)
	return ImageTexture.create_from_image(i)

func mud_tex(seed_v: int) -> ImageTexture:
	var r := RandomNumberGenerator.new()
	r.seed = 41 + seed_v
	var i := img(40,56)
	for k in 3:
		var cy := 8 + k*18
		var cx := 14 + (k%2)*12
		for y in range(cy-6,cy+7):
			for x in range(cx-4,cx+5):
				if Vector2((x-cx)/4.0,(y-cy)/6.5).length() < 1.0 and r.randf() < 0.8:
					i.set_pixel(x,y,Color(0.22,0.16,0.1,0.75))
	return ImageTexture.create_from_image(i)
