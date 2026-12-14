extends RefCounted
# Still Here v33: the house zombie, rebuilt with more anatomy and detail while
# staying angular (sharp boxes, pixel textures, no smooth shapes). The joint
# layout is the same as before so house_phase.animate_zombie still drives it:
# hips (0.92) > torso (+0.12) > head (+0.64) > jaw, arms at (+-0.25, 0.52),
# legs at (+-0.1, 0) with thigh 0.44 and shin 0.42.
# Three variants: 0 farm worker in a plaid flannel shirt and jeans,
# 1 hospital patient in a gown, 2 hiker in a shell jacket with a pack.

var hp  # house_phase
var rng: RandomNumberGenerator

func _init(house) -> void:
	hp = house
	rng = RandomNumberGenerator.new()

func bx(at: Vector3, size: Vector3, mat: Material, parent: Node3D, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var b: MeshInstance3D = hp.bx(at,size,mat,parent)
	b.rotation_degrees = rot
	return b

# v54 (Agge): less boxy. Limbs are low-poly capsules, the skull, chest, jaw
# and palms are faceted blobs. Still few segments, so it keeps the pixel look.
func limb(at: Vector3, radius: float, length: float, mat: Material, parent: Node3D, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var mesh := CapsuleMesh.new()
	mesh.radius = radius
	mesh.height = maxf(length,radius*2.0+0.001)
	mesh.radial_segments = 7
	mesh.rings = 1
	node.mesh = mesh
	node.material_override = mat
	node.position = at
	node.rotation_degrees = rot
	parent.add_child(node)
	return node

func blob(at: Vector3, size: Vector3, mat: Material, parent: Node3D, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = 0.5
	mesh.height = 1.0
	mesh.radial_segments = 9
	mesh.rings = 5
	node.mesh = mesh
	node.material_override = mat
	node.position = at
	node.scale = size
	node.rotation_degrees = rot
	parent.add_child(node)
	return node

# Ragged cloth edge: uneven strips hanging below a hem, front and back.
# The edge sits at y (in the parent's space); strips are 1.5-2.5 cm wide.
func tatters(parent: Node3D, y: float, width: float, depth: float, mat: Material, seed_value: int, longest: float = 0.07) -> void:
	rng.seed = seed_value
	for face in [-1.0,1.0]:
		var x := -width*0.5+0.012
		while x < width*0.5-0.01:
			var w := rng.randf_range(0.015,0.032)
			var hgt := rng.randf_range(0.006,longest) if rng.randf() < 0.7 else 0.0
			if hgt > 0.0:
				bx(Vector3(x+w*0.5,y-hgt*0.5,face*(depth*0.5-0.004)),Vector3(w,hgt,0.012),mat,parent,Vector3(face*rng.randf_range(-8,8),0,rng.randf_range(-6,6)))
			x += w
	for side in [-1.0,1.0]:
		var hgt2 := rng.randf_range(0.01,longest*0.8)
		bx(Vector3(side*(width*0.5-0.004),y-hgt2*0.5,0),Vector3(0.012,hgt2,depth*0.7),mat,parent)

# Ring of uneven strips around a sleeve or trouser end (a square tube).
func frayed_cuff(parent: Node3D, at: Vector3, size: float, mat: Material, seed_value: int) -> void:
	rng.seed = seed_value
	for i in 8:
		var hgt := rng.randf_range(0.008,0.05)
		var a := i*PI*0.25
		var off := Vector3(cos(a),0,sin(a))*size*0.5
		bx(at+off+Vector3(0,-hgt*0.5,0),Vector3(0.02,hgt,0.02),mat,parent,Vector3(0,rad_to_deg(a),rng.randf_range(-10,10)))

func flat(hex: String) -> StandardMaterial3D:
	return hp.flat(hex)

func seg(parent: Node3D, pivot: Vector3) -> Node3D:
	var j := Node3D.new()
	j.position = pivot
	parent.add_child(j)
	return j

# ---------- Pixel textures (32x32, nearest filtering) ----------

func material_from(img: Image, scale: float) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = ImageTexture.create_from_image(img)
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	mat.uv1_triplanar = true
	mat.uv1_scale = Vector3.ONE*scale
	mat.roughness = 1.0
	return mat

func noise(x: int, y: int, s: int) -> float:
	return float((x*73856093 ^ y*19349663 ^ s*83492791) & 1023)/1023.0

# Dead skin: grey-green, mottled, with dark veins and purple bruising.
func skin_tex(base: String, seed_value: int) -> StandardMaterial3D:
	rng.seed = seed_value
	var img := Image.create(32,32,false,Image.FORMAT_RGB8)
	var b := Color(base)
	for y in 32:
		for x in 32:
			var n := noise(x/2,y/2,seed_value)*0.6 + noise(x,y,seed_value+1)*0.4
			img.set_pixel(x,y,b.darkened(n*0.16).lerp(Color("8c8a6c"),0.08 if n > 0.8 else 0.0))
	# Bruises.
	for i in 3:
		var cx := rng.randi_range(0,31)
		var cy := rng.randi_range(0,31)
		for dy in range(-3,4):
			for dx in range(-3,4):
				if dx*dx+dy*dy <= 9 and rng.randf() < 0.7:
					var px := (cx+dx+32)%32
					var py := (cy+dy+32)%32
					img.set_pixel(px,py,img.get_pixel(px,py).lerp(Color("4a3a48"),0.45))
	# Veins: short random walks.
	for i in 5:
		var x := rng.randi_range(0,31)
		var y := rng.randi_range(0,31)
		for k in 10:
			img.set_pixel(x,y,img.get_pixel(x,y).lerp(Color("2e3a36"),0.55))
			x = (x + rng.randi_range(-1,1) + 32)%32
			y = (y + 1)%32
	return material_from(img,5.0)

# Woven cloth: alternating threads, darker seams, stains.
func cloth_tex(base: String, seed_value: int, stain: String = "3a2a20") -> StandardMaterial3D:
	rng.seed = seed_value
	var img := Image.create(32,32,false,Image.FORMAT_RGB8)
	var b := Color(base)
	for y in 32:
		for x in 32:
			var weave := 0.05 if (x+y)%2 == 0 else -0.03
			var n := noise(x,y,seed_value)*0.1
			img.set_pixel(x,y,b.lightened(maxf(weave,0.0)).darkened(maxf(-weave,0.0)+n))
	for i in 4:
		var cx := rng.randi_range(0,31)
		var cy := rng.randi_range(0,31)
		var r := rng.randi_range(2,4)
		for dy in range(-r,r+1):
			for dx in range(-r,r+1):
				if dx*dx+dy*dy <= r*r and rng.randf() < 0.75:
					var px := (cx+dx+32)%32
					var py := (cy+dy+32)%32
					img.set_pixel(px,py,img.get_pixel(px,py).lerp(Color(stain),0.5))
	return material_from(img,4.0)

# Buffalo-check flannel: the plaid of every farm jacket from here to Manitoba.
func plaid_tex(a: String, b: String, seed_value: int) -> StandardMaterial3D:
	var img := Image.create(32,32,false,Image.FORMAT_RGB8)
	var ca := Color(a)
	var cb := Color(b)
	for y in 32:
		for x in 32:
			var bx_ := (x/8)%2
			var by_ := (y/8)%2
			var c := ca if bx_+by_ == 0 else (cb if bx_+by_ == 2 else ca.lerp(cb,0.55))
			if x%8 == 3 or y%8 == 3: c = c.darkened(0.12)
			c = c.darkened(noise(x,y,seed_value)*0.14)
			img.set_pixel(x,y,c)
	return material_from(img,3.0)

# Denim: diagonal twill and worn, lighter knees.
func denim_tex(base: String, seed_value: int) -> StandardMaterial3D:
	var img := Image.create(32,32,false,Image.FORMAT_RGB8)
	var b := Color(base)
	for y in 32:
		for x in 32:
			var c := b.lightened(0.07) if (x+y*2)%4 == 0 else b
			c = c.darkened(noise(x,y,seed_value)*0.12)
			if noise(x/3,y/3,seed_value+5) > 0.9: c = c.lightened(0.15)
			img.set_pixel(x,y,c)
	return material_from(img,4.0)

# Hospital gown: pale blue with a small repeating print.
func gown_tex() -> StandardMaterial3D:
	var img := Image.create(32,32,false,Image.FORMAT_RGB8)
	for y in 32:
		for x in 32:
			var c := Color("a8bcc4").darkened(noise(x,y,77)*0.1)
			if x%6 == 2 and y%6 == 2: c = Color("6f8a99")
			if x%6 == 5 and y%6 == 5: c = Color("6f8a99")
			img.set_pixel(x,y,c)
	for i in 30:
		var x := 6 + i/3
		var y := 10 + (i*7)%12
		img.set_pixel(x%32,y%32,Color("6a3a2c"))
	return material_from(img,3.5)

# ---------- The model ----------

func build(variant: int) -> Dictionary:
	var seed_base := 31 + variant*101
	var skin := skin_tex(["6e7a5c","7d8474","68735e"][variant],seed_base)
	var skin_dark := flat(["4f5a40","5a6152","4b5641"][variant])
	var sock := flat("2a1814")
	var blood := flat("4a1210")
	var blood_fresh := flat("6a1612")
	var flesh := flat("7a3a30")
	var bone := flat("cfc6a8")
	var teeth := flat("b8ae86")
	var hair := flat(["2b2520","8a8478","3a2a20"][variant])
	var eye := StandardMaterial3D.new()
	# v39: milky eyes that catch the light a little in the dark.
	eye.albedo_color = Color("d2cca0")
	eye.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var shirt: Material
	var sleeve: Material
	var pants: Material
	var jacket: Material = null
	match variant:
		0:
			shirt = plaid_tex("8a2a22","241a18",seed_base)
			sleeve = shirt
			pants = denim_tex("3a4a66",seed_base)
			jacket = cloth_tex("6a5a3a",seed_base+3)
		1:
			shirt = gown_tex()
			sleeve = shirt
			pants = skin
		_:
			shirt = cloth_tex("3a5a5a",seed_base,"20302c")
			sleeve = cloth_tex("c25a1e",seed_base+1,"5a2a14")
			pants = cloth_tex("4a4a40",seed_base+2,"2a2a22")
			jacket = sleeve

	var zombie := Node3D.new()
	var hips := seg(zombie,Vector3(0,0.92,0))
	# ----- Pelvis and belt -----
	bx(Vector3(0,0.03,0),Vector3(0.34,0.17,0.21),pants,hips)
	if variant != 1:
		bx(Vector3(0,0.12,0),Vector3(0.355,0.045,0.225),flat("2a2018"),hips)
		bx(Vector3(0,0.12,-0.114),Vector3(0.06,0.04,0.008),flat("8a7a50"),hips)
		# Back pockets and a front fly seam.
		for side in [-1.0,1.0]: bx(Vector3(side*0.09,0.03,0.107),Vector3(0.09,0.09,0.008),pants,hips,Vector3(0,0,side*4))
		bx(Vector3(0.02,0.0,-0.106),Vector3(0.012,0.12,0.006),flat("2a3448") if variant == 0 else skin_dark,hips)
	var torso := seg(hips,Vector3(0,0.12,0))
	# ----- Abdomen, ribcage, chest: tapers out to the shoulders -----
	bx(Vector3(0,0.12,0),Vector3(0.3,0.2,0.19),shirt,torso)
	blob(Vector3(0,0.13,0),Vector3(0.32,0.24,0.2),shirt,torso)
	bx(Vector3(0,0.32,0.005),Vector3(0.35,0.2,0.2),shirt,torso)
	blob(Vector3(0,0.33,0.005),Vector3(0.37,0.24,0.215),shirt,torso)
	bx(Vector3(0,0.49,0.01),Vector3(0.42,0.15,0.22),shirt,torso)
	# Cloth folds where the shirt bunches at the waist.
	for k in 3: bx(Vector3(-0.1+k*0.1,0.05+0.02*(k%2),-0.104),Vector3(0.05,0.008,0.006),flat("1a1410"),torso,Vector3(0,0,-14+k*14))
	# Sloped trapezius, collarbone line and neck with tendons.
	for side in [-1.0,1.0]:
		bx(Vector3(side*0.12,0.585,0.015),Vector3(0.17,0.06,0.19),shirt,torso,Vector3(0,0,-side*24))
		bx(Vector3(side*0.03,0.65,-0.02),Vector3(0.025,0.1,0.03),skin_dark,torso,Vector3(8,0,side*10))
	limb(Vector3(0,0.65,0.0),0.048,0.13,skin,torso)
	bx(Vector3(0,0.63,-0.052),Vector3(0.025,0.03,0.015),skin,torso)
	if variant == 0:
		# Flannel: collar points, button placket, chest pockets, a torn hole showing ribs.
		for side in [-1.0,1.0]:
			bx(Vector3(side*0.06,0.57,-0.112),Vector3(0.07,0.06,0.012),shirt,torso,Vector3(0,0,side*28))
			bx(Vector3(side*0.1,0.45,-0.121),Vector3(0.09,0.08,0.008),shirt,torso)
			bx(Vector3(side*0.1,0.487,-0.126),Vector3(0.09,0.012,0.006),flat("241a18"),torso)
		for y in [0.18,0.28,0.38,0.5]: bx(Vector3(0,y,-0.112 if y < 0.42 else -0.124),Vector3(0.016,0.016,0.006),flat("d8cfb8"),torso)
		bx(Vector3(-0.08,0.27,-0.111),Vector3(0.11,0.12,0.004),flesh,torso)
		for y in [0.235,0.265,0.295]: bx(Vector3(-0.08,y,-0.115),Vector3(0.09,0.012,0.008),bone,torso)
	elif variant == 1:
		# Gown: neckline, ties at the back, ECG pads, a drip-line bruise.
		bx(Vector3(0,0.585,-0.1),Vector3(0.14,0.03,0.02),skin,torso)
		for y in [0.2,0.36,0.52]: bx(Vector3(0,y,0.115),Vector3(0.06,0.012,0.012),flat("dde6ea"),torso)
		for p in [Vector2(-0.1,0.44),Vector2(0.11,0.42),Vector2(-0.06,0.24)]:
			bx(Vector3(p.x,p.y,-0.121),Vector3(0.035,0.035,0.006),flat("e8e8e0"),torso)
			bx(Vector3(p.x,p.y,-0.125),Vector3(0.01,0.01,0.004),flat("8a8a80"),torso)
	else:
		# Shell jacket: zip, chest strap and shoulder straps of the pack.
		bx(Vector3(0,0.32,-0.112),Vector3(0.012,0.5,0.006),flat("1a1a1a"),torso)
		bx(Vector3(0,0.42,-0.124),Vector3(0.3,0.025,0.01),flat("1e1e1c"),torso)
		for side in [-1.0,1.0]:
			bx(Vector3(side*0.11,0.38,-0.12),Vector3(0.045,0.4,0.012),flat("2a2a26"),torso)
		var pack := seg(torso,Vector3(0,0.36,0.2))
		bx(Vector3(0,0,0),Vector3(0.34,0.44,0.16),flat("3e4a2c"),pack)
		bx(Vector3(0,0.05,0.085),Vector3(0.26,0.2,0.03),flat("33402a"),pack)
		bx(Vector3(0,-0.18,0.085),Vector3(0.22,0.06,0.03),flat("2a3422"),pack)
		bx(Vector3(0,0.24,0.0),Vector3(0.36,0.04,0.17),flat("2a3422"),pack)
		var roll: MeshInstance3D = hp.cyl(Vector3(0,0.27,0.02),0.07,0.4,flat("6b5a3a"),Vector3(0,0,90))
		roll.reparent(pack,false)
		roll.position = Vector3(0,0.28,0.02)
	# Blood: from the mouth down the chest, and a dark patch at the side.
	bx(Vector3(0.03,0.52,-0.126),Vector3(0.07,0.1,0.006),blood,torso)
	bx(Vector3(0.05,0.42,-0.121),Vector3(0.04,0.1,0.006),blood,torso)
	bx(Vector3(0.16,0.2,-0.07),Vector3(0.006,0.12,0.1),blood,torso)
	# v39: the shirt hangs untucked and torn; a strip of it has come loose.
	tatters(torso,0.02,0.32,0.2,shirt,seed_base+40,0.09 if variant == 1 else 0.07)
	var flap := seg(torso,Vector3(-0.1,0.06,-0.104))
	flap.rotation_degrees = Vector3(-14,0,-9)
	bx(Vector3(0,-0.08,0),Vector3(0.05,0.16,0.01),shirt,flap)
	# A ragged hole in the back with dried blood around it.
	bx(Vector3(0.07,0.3,0.112),Vector3(0.1,0.09,0.006),blood,torso)
	bx(Vector3(0.07,0.3,0.116),Vector3(0.06,0.05,0.006),flesh,torso)
	# An open jacket over the shirt (worker): lapels and hanging fronts.
	if jacket != null and variant == 0:
		for side in [-1.0,1.0]:
			var panel := seg(torso,Vector3(side*0.15,0.58,-0.12))
			panel.rotation_degrees = Vector3(-6,side*-10,side*4)
			bx(Vector3(0,-0.25,0),Vector3(0.14,0.52,0.024),jacket,panel)
			bx(Vector3(side*0.025,-0.04,-0.006),Vector3(0.07,0.12,0.02),jacket,panel,Vector3(0,0,side*-18))
			bx(Vector3(0,-0.38,-0.014),Vector3(0.1,0.09,0.008),jacket,panel)
			bx(Vector3(side*0.02,-0.54,0.004),Vector3(0.05,0.07,0.02),jacket,panel)
			tatters(panel,-0.51,0.14,0.024,jacket,seed_base+50+int(side),0.05)
		bx(Vector3(0,0.36,0.125),Vector3(0.45,0.5,0.03),jacket,torso)
		bx(Vector3(0,0.62,0.05),Vector3(0.28,0.07,0.18),jacket,torso)
	# ----- Head -----
	var head := seg(torso,Vector3(0,0.66,-0.02))
	# Real heads are narrower than boxes want to be.
	head.scale = Vector3(0.85,0.96,0.92)
	# Skull: taller than wide, narrower lower face, sunken cheeks.
	blob(Vector3(0,0.155,0.012),Vector3(0.21,0.24,0.23),skin,head)
	blob(Vector3(0,0.065,-0.01),Vector3(0.165,0.11,0.19),skin,head)
	# Brow ridge, dark sockets, the eyes deep in them.
	blob(Vector3(0,0.15,-0.094),Vector3(0.18,0.026,0.024),skin_dark,head)
	for side in [-1.0,1.0]:
		blob(Vector3(side*0.046,0.124,-0.093),Vector3(0.05,0.034,0.014),sock,head)
		blob(Vector3(side*0.046,0.123,-0.101),Vector3(0.016,0.01,0.006),eye,head)
		blob(Vector3(side*0.046+side*0.002,0.12,-0.1035),Vector3(0.006,0.005,0.002),flat("8a7a50"),head)
		# Cheekbones over hollow cheeks.
		blob(Vector3(side*0.072,0.096,-0.092),Vector3(0.045,0.026,0.034),skin,head)
		bx(Vector3(side*0.07,0.062,-0.096),Vector3(0.025,0.03,0.012),skin_dark,head)
		# Ears.
		blob(Vector3(side*0.104,0.12,0.012),Vector3(0.02,0.058,0.04),skin,head)
	# Nose: a bridge, and only a dark cavity where the tip was.
	blob(Vector3(0,0.1,-0.11),Vector3(0.026,0.055,0.026),skin,head)
	bx(Vector3(0,0.075,-0.112),Vector3(0.03,0.014,0.01),sock,head)
	# Upper lip pulled back from the teeth.
	bx(Vector3(0,0.048,-0.103),Vector3(0.1,0.012,0.012),flat("4a2a26"),head)
	for x in [-0.036,-0.012,0.012,0.036]: bx(Vector3(x,0.034,-0.104),Vector3(0.014,0.018,0.006),teeth,head)
	# Torn cheek on the left: muscle, then teeth through it.
	bx(Vector3(0.078,0.055,-0.092),Vector3(0.045,0.05,0.012),flesh,head)
	bx(Vector3(0.08,0.045,-0.099),Vector3(0.02,0.018,0.006),teeth,head)
	bx(Vector3(-0.1,0.08,-0.04),Vector3(0.006,0.05,0.06),blood,head)
	# The jaw hangs from its own pivot.
	var jaw := seg(head,Vector3(0,0.035,0.03))
	blob(Vector3(0,-0.022,-0.055),Vector3(0.15,0.06,0.14),skin,jaw)
	blob(Vector3(0,-0.035,-0.108),Vector3(0.075,0.05,0.04),skin,jaw)
	# A tongue, dark and swollen, and strings of saliva when it opens.
	blob(Vector3(0,-0.006,-0.08),Vector3(0.06,0.018,0.06),flat("5a2a2a"),jaw)
	for x in [-0.025,0.028]: bx(Vector3(x,0.02,-0.112),Vector3(0.003,0.04,0.003),flat("c8c0a8"),jaw)
	bx(Vector3(0,-0.002,-0.118),Vector3(0.1,0.012,0.012),flat("1a0e0c"),jaw)
	for x in [-0.03,0.0,0.03]: bx(Vector3(x,0.006,-0.116),Vector3(0.012,0.014,0.006),teeth,jaw)
	bx(Vector3(0.02,-0.05,-0.124),Vector3(0.05,0.05,0.008),blood_fresh,jaw)
	# Hair by variant.
	match variant:
		0:
			# Thinning, receding: a band at the back and sides, bald patches on top.
			bx(Vector3(0,0.2,0.1),Vector3(0.21,0.1,0.04),hair,head)
			for side in [-1.0,1.0]: bx(Vector3(side*0.1,0.18,0.04),Vector3(0.015,0.07,0.1),hair,head)
			for t in [[-0.06,0.262,0.03],[0.04,0.264,-0.03],[0.07,0.26,0.06],[-0.02,0.263,0.07]]:
				bx(Vector3(t[0],t[1],t[2]),Vector3(0.03,0.012,0.03),hair,head)
			# A week of grey stubble on the jaw.
			bx(Vector3(0,-0.02,-0.06),Vector3(0.155,0.03,0.12),flat("4e5442"),jaw)
		1:
			# Long, thin grey strands hanging forward.
			for i in 9:
				var x := -0.09 + i*0.0225
				var hgt := 0.1 + 0.06*float(i%3)
				bx(Vector3(x,0.24-hgt*0.5,0.03 if absf(x) < 0.07 else -0.02),Vector3(0.012,hgt,0.12 if absf(x) < 0.07 else 0.035),hair,head)
			blob(Vector3(0,0.24,0.02),Vector3(0.21,0.07,0.22),hair,head)
			# The hospital wristband goes on the forearm below.
		_:
			# Beanie with a folded brim and a dark ponytail under it.
			blob(Vector3(0,0.245,0.015),Vector3(0.225,0.11,0.235),flat("8a2a22"),head)
			blob(Vector3(0,0.2,0.015),Vector3(0.235,0.045,0.245),flat("6a1e18"),head)
			blob(Vector3(0.02,0.3,0.03),Vector3(0.06,0.03,0.05),flat("7a241e"),head)
			bx(Vector3(0,0.12,0.13),Vector3(0.05,0.12,0.04),hair,head,Vector3(-12,0,0))
	# ----- Arms: deltoid, sleeve, elbow, forearm, wrist, clawed hand -----
	var arms := []
	var forearms := []
	for side in [-1.0,1.0]:
		var upper := seg(torso,Vector3(side*0.25,0.53,0))
		blob(Vector3(0,-0.03,0),Vector3(0.14,0.13,0.135),sleeve,upper)
		limb(Vector3(0,-0.16,0),0.054,0.28,sleeve,upper)
		# Creases in the sleeve at the elbow.
		for k in 2: bx(Vector3(0,-0.24+k*0.03,-0.054),Vector3(0.06,0.006,0.006),flat("1a1410"),upper,Vector3(0,0,10-20*k))
		var cuff_h := 0.05
		if variant == 1:
			# Gown sleeves are short: bare skin from mid upper arm.
			limb(Vector3(0,-0.25,0),0.042,0.15,skin,upper)
			cuff_h = 0.0
		if cuff_h > 0.0: bx(Vector3(0,-0.29,0),Vector3(0.115,cuff_h,0.115),sleeve,upper)
		if variant == 0 and side > 0: frayed_cuff(upper,Vector3(0,-0.315,0),0.11,sleeve,seed_base+60)
		if variant == 1: frayed_cuff(upper,Vector3(0,-0.18,0),0.1,shirt,seed_base+61)
		blob(Vector3(0,-0.31,0.02),Vector3(0.075,0.06,0.07),skin,upper)
		var fore := seg(upper,Vector3(0,-0.32,0))
		limb(Vector3(0,-0.075,0),0.042,0.16,sleeve if variant == 2 else skin,fore)
		limb(Vector3(0,-0.2,0),0.034,0.15,skin,fore)
		# Tendons standing out on the back of the wrist.
		for k in 3: bx(Vector3(-0.015+k*0.015,-0.25,-0.03),Vector3(0.004,0.05,0.004),flat("4a5244"),fore)
		bx(Vector3(side*0.036,-0.26,0),Vector3(0.012,0.02,0.02),bone,fore)
		# Hand: palm, thumb, and four fingers bent into claws.
		blob(Vector3(0,-0.31,-0.008),Vector3(0.088,0.09,0.038),skin,fore)
		limb(Vector3(-side*0.05,-0.3,-0.025),0.009,0.055,skin,fore,Vector3(-20,0,side*28))
		# Long fingers: three joints each, bent into hooks, broken nails.
		for i in 4:
			var f := -0.03 + i*0.02
			var flen := 0.045 + (0.012 if i in [1,2] else 0.0) - (0.008 if i == 3 else 0.0)
			var spread := (i-1.5)*4.0
			limb(Vector3(f,-0.355-flen*0.5,-0.012),0.0075,flen+0.012,skin,fore,Vector3(-18,0,spread))
			limb(Vector3(f+spread*0.0006,-0.37-flen,-0.035),0.0068,0.036,skin_dark,fore,Vector3(-55,0,spread))
			limb(Vector3(f+spread*0.0009,-0.378-flen,-0.058),0.006,0.022,skin_dark,fore,Vector3(-95,0,spread))
			bx(Vector3(f+spread*0.001,-0.382-flen,-0.07),Vector3(0.01,0.006,0.008),flat("2a2218"),fore)
		arms.append(upper)
		forearms.append(fore)
	# A bite on the right forearm: the one that started it.
	bx(Vector3(0,-0.15,-0.036),Vector3(0.05,0.05,0.006),flesh,forearms[1])
	bx(Vector3(0,-0.15,-0.04),Vector3(0.03,0.03,0.004),blood,forearms[1])
	if variant == 1:
		bx(Vector3(0,-0.24,0),Vector3(0.076,0.02,0.076),flat("e8e8e0"),forearms[0])
		bx(Vector3(0,-0.12,-0.036),Vector3(0.03,0.012,0.006),flat("d8d0c0"),forearms[0])
	# ----- Legs: thigh, knee, shin, boot (or bare foot) -----
	var legs := []
	var shins := []
	for side in [-1.0,1.0]:
		var thigh := seg(hips,Vector3(side*0.1,0,0))
		var leg_mat: Material = pants
		if variant == 1: leg_mat = skin
		limb(Vector3(0,-0.2,0),0.075,0.44,leg_mat,thigh)
		blob(Vector3(0,-0.41,-0.01),Vector3(0.13,0.09,0.14),leg_mat,thigh)
		if variant == 0 and side > 0:
			# Torn at the knee.
			bx(Vector3(0,-0.4,-0.078),Vector3(0.07,0.05,0.006),skin,thigh)
			bx(Vector3(0,-0.4,-0.082),Vector3(0.04,0.03,0.004),blood,thigh)
		var shin := seg(thigh,Vector3(0,-0.44,0))
		limb(Vector3(0,-0.18,0),0.062,0.4,leg_mat,shin)
		if variant != 1:
			for sx in [-0.04,0.0,0.045]: bx(Vector3(sx,-0.37,-0.064),Vector3(0.03,0.05,0.012),leg_mat,shin)
			# Dried mud splashed up the trouser legs.
			for k in 4:
				bx(Vector3(rng.randf_range(-0.05,0.05),-0.3+rng.randf_range(-0.04,0.06),-0.066),Vector3(0.03,0.025,0.004),flat("3a2e20"),shin)
			if side > 0: frayed_cuff(shin,Vector3(0,-0.34,0),0.125,leg_mat,seed_base+70)
		legs.append(thigh)
		shins.append(shin)
	# Left: a worn boot with a sole, laces and a toe cap. Right: bare.
	var boot := flat(["3a2a1c","2a2a2a","4a3a26"][variant])
	if variant == 1:
		boot = flat("b8b0a0")  # a hospital sock
	bx(Vector3(0,-0.4,-0.02),Vector3(0.13,0.08,0.16),boot,shins[0])
	bx(Vector3(0,-0.42,-0.1),Vector3(0.125,0.06,0.12),boot,shins[0])
	bx(Vector3(0,-0.455,-0.05),Vector3(0.14,0.02,0.27),flat("181410"),shins[0])
	if variant != 1:
		for y in [-0.37,-0.39,-0.41]: bx(Vector3(0,y,-0.1),Vector3(0.06,0.008,0.006),flat("8a7a5a"),shins[0])
	bx(Vector3(0,-0.4,-0.03),Vector3(0.1,0.07,0.12),skin,shins[1])
	bx(Vector3(0,-0.44,-0.07),Vector3(0.11,0.04,0.2),skin,shins[1])
	for toe in [-0.04,-0.015,0.01,0.035]: bx(Vector3(toe,-0.445,-0.175),Vector3(0.018,0.025,0.02),flat("3a3a2c"),shins[1])
	bx(Vector3(0.03,-0.44,-0.04),Vector3(0.04,0.02,0.06),blood,shins[1])
	# ----- v40: small things that read up close -----
	# Neck bite: torn muscle and a dark crust running into the collar.
	bx(Vector3(-0.045,0.655,-0.035),Vector3(0.035,0.05,0.04),flesh,torso)
	bx(Vector3(-0.05,0.63,-0.045),Vector3(0.025,0.06,0.03),blood,torso)
	bx(Vector3(-0.055,0.6,-0.11),Vector3(0.03,0.04,0.006),blood,torso)
	# Bloodshot corners and one eye gone milkier than the other.
	for side in [-1.0,1.0]:
		bx(Vector3(side*0.062,0.122,-0.105),Vector3(0.008,0.008,0.004),flat("7a2a22"),head)
	var milky := StandardMaterial3D.new()
	milky.albedo_color = Color("e6e4d4")
	milky.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bx(Vector3(-0.048,0.122,-0.1075),Vector3(0.008,0.008,0.003),milky,head)
	# The right ear is torn: a notch and a dark edge.
	bx(Vector3(0.111,0.14,0.0),Vector3(0.012,0.02,0.02),blood,head)
	# Gums above the teeth, a missing tooth, a split lip.
	bx(Vector3(0,0.042,-0.1045),Vector3(0.09,0.006,0.006),flat("6a3a34"),head)
	bx(Vector3(-0.012,0.034,-0.106),Vector3(0.012,0.016,0.004),flat("1a0e0c"),head)
	bx(Vector3(0.03,0.05,-0.11),Vector3(0.012,0.012,0.006),blood_fresh,head)
	# Scratches across the forehead and a scalp wound.
	for i in 3:
		bx(Vector3(-0.04+i*0.025,0.2-i*0.008,-0.111),Vector3(0.006,0.03,0.004),flat("4a2a26"),head,Vector3(0,0,25))
	bx(Vector3(0.05,0.255,-0.04),Vector3(0.04,0.008,0.03),blood,head)
	# Dirty, bloody fingertips and a torn fingernail on each hand.
	for fa in forearms:
		bx(Vector3(0,-0.335,-0.03),Vector3(0.08,0.02,0.01),blood,fa)
		bx(Vector3(0.01,-0.3,-0.028),Vector3(0.03,0.025,0.004),flat("3a2e20"),fa)
	# Veins standing out on the forearms.
	for fa in forearms:
		for k in 2:
			bx(Vector3(-0.02+k*0.03,-0.17,-0.0365),Vector3(0.006,0.09,0.004),flat("38443c"),fa,Vector3(0,0,8-16*k))
	match variant:
		0:
			# Wedding ring, a pen in the shirt pocket, a missing button, an untied lace.
			bx(Vector3(-0.01,-0.36,-0.022),Vector3(0.018,0.006,0.02),flat("c8a040"),forearms[0])
			bx(Vector3(-0.12,0.49,-0.128),Vector3(0.008,0.05,0.008),flat("2a4a8a"),torso)
			bx(Vector3(-0.12,0.515,-0.13),Vector3(0.01,0.008,0.01),flat("c8c0a8"),torso)
			bx(Vector3(0,0.38,-0.113),Vector3(0.006,0.03,0.004),flat("d8cfb8"),torso)
			bx(Vector3(0.04,-0.43,-0.12),Vector3(0.008,0.05,0.008),flat("8a7a5a"),shins[0],Vector3(20,0,30))
		1:
			# Taped IV cannula on the back of the hand, a torn ID wristband.
			bx(Vector3(0,-0.29,-0.03),Vector3(0.03,0.02,0.006),flat("e0dcd0"),forearms[1])
			bx(Vector3(0,-0.29,-0.034),Vector3(0.008,0.006,0.008),flat("4a8ac0"),forearms[1])
			bx(Vector3(0.02,-0.25,-0.036),Vector3(0.04,0.006,0.004),flat("c0c8d0"),forearms[0])
			# A dangling strip of gown at the back.
			bx(Vector3(0.05,-0.02,0.11),Vector3(0.03,0.14,0.006),shirt,torso,Vector3(0,0,8))
		_:
			# Cracked watch, a carabiner on the strap, a bottle in the side pocket.
			bx(Vector3(0,-0.25,0),Vector3(0.078,0.025,0.078),flat("1a1a1a"),forearms[0])
			bx(Vector3(0,-0.25,-0.041),Vector3(0.03,0.025,0.004),flat("7a8a88"),forearms[0])
			bx(Vector3(0.005,-0.25,-0.044),Vector3(0.025,0.003,0.002),flat("e0e8e8"),forearms[0],Vector3(0,0,35))
			bx(Vector3(0.11,0.26,-0.13),Vector3(0.012,0.04,0.008),flat("b0b0a8"),torso)
	return {"root":zombie,"hips":hips,"torso":torso,"head":head,"jaw":jaw,"arm_l":arms[0],"arm_r":arms[1],
		"fore_l":forearms[0],"fore_r":forearms[1],"leg_l":legs[0],"leg_r":legs[1],"shin_l":shins[0],"shin_r":shins[1]}
