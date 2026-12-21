extends RefCounted
# Still Here v69 (Agge): what you carry into a house is a real 3D object in
# front of the camera: a crowbar, a hatchet, a pocketknife, a folding saw, a
# flashlight. No hands or arms (the player's body is never shown); the tool
# is held low at the edge of the view and swings when you strike.
# Real sizes, few faces, flat pixel-style colours so it matches the cabin.

static func flat(hex: String, rough := 0.8, metal := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(hex)
	m.roughness = rough
	m.metallic = metal
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m

# Agge 2026-12-17 (v70b): small pixel textures so the tools read as wood,
# worn steel, chipped paint, rubber, paper and cloth instead of flat colour.
static var _tex := {}
static func pix(kind: String, hex: String) -> ImageTexture:
	var key := kind + hex
	if _tex.has(key): return _tex[key]
	var base := Color(hex)
	var n := 32
	var img := Image.create(n,n,false,Image.FORMAT_RGBA8)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(key)
	for y in n:
		for x in n:
			var c := base
			var r := rng.randf()
			match kind:
				"wood":
					var grain := sin(x*0.6 + sin(y*0.15)*1.6)
					c = base.darkened(0.12) if grain > 0.75 else (base.lightened(0.05) if grain < -0.8 else base)
					if r < 0.01: c = base.darkened(0.25)
				"steel":
					c = base.lightened(0.05*sin(y*1.7+r*0.5))
					if r < 0.015: c = base.lightened(0.18)
					elif r > 0.99: c = base.darkened(0.25)
				"paint":
					c = base
					if r < 0.018: c = base.darkened(0.45)
					elif r < 0.05: c = base.darkened(0.15)
				"rubber":
					c = base.darkened(0.25) if (x+y)%4 == 0 or (x-y)%4 == 0 else base
				"paper":
					c = base
					if y%6 == 0 and x > 3 and x < 28: c = base.darkened(0.25)
					if r < 0.02: c = base.darkened(0.12)
				"cloth":
					c = base.darkened(0.12) if (x%2) != (y%2) else base
					if r < 0.04: c = base.darkened(0.25)
				"label":
					c = base
					if y > 9 and y < 22:
						c = Color("efe8d6")
						if y == 12 and x > 5 and x < 24: c = Color("8a2a22")
						elif (y == 15 or y == 18) and x > 5 and x < 20 + (y%3) and r > 0.15: c = Color("6a665e")
				"map":
					c = base
					if absi(x - int(10+y*0.4)) < 1: c = Color("b03a2a")
					if absi(y - int(20-x*0.3)) < 1: c = Color("3a5a8a")
					if (x+y*3)%17 == 0: c = Color("6a8a4a")
			img.set_pixel(x,y,c)
	var tex := ImageTexture.create_from_image(img)
	_tex[key] = tex
	return tex

static func texd(hex: String, kind: String, rough := 0.8, metal := 0.0, uv := Vector3.ONE) -> StandardMaterial3D:
	var m := flat("ffffff",rough,metal)
	m.albedo_texture = pix(kind,hex)
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	m.uv1_scale = uv
	return m

# A flat shape cut out of a board: poly is (forward, up) with forward = -Z,
# thickness along X. This gives tools a real silhouette (a bearded axe head,
# a bent bar, a pointed blade, saw teeth) instead of stacked boxes.
static func extrude(parent: Node3D, poly: PackedVector2Array, depth: float, mat: Material, at := Vector3.ZERO, rot := Vector3.ZERO, bevel := -1.0) -> MeshInstance3D:
	# v70c: chamfered edges. The faces are inset a little and joined to the
	# full outline by a slanted band, so edges catch the light like a real,
	# worn tool instead of a cut-out card.
	if bevel < 0.0: bevel = minf(depth*0.3,0.0035)
	var inner := poly
	if bevel > 0.0:
		var shrunk := Geometry2D.offset_polygon(poly,-bevel,Geometry2D.JOIN_ROUND)
		if shrunk.size() == 1 and shrunk[0].size() >= 3: inner = shrunk[0]
		else: bevel = 0.0
	var hx := depth*0.5
	var p3 := func(v: Vector2, x: float) -> Vector3: return Vector3(x,v.y,-v.x)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var idx := Geometry2D.triangulate_polygon(inner)
	for side in [1.0,-1.0]:
		for k in range(0,idx.size(),3):
			var tri := [idx[k],idx[k+1],idx[k+2]] if side > 0 else [idx[k],idx[k+2],idx[k+1]]
			for i in tri:
				st.set_uv(inner[i]*8.0)
				st.add_vertex(p3.call(inner[i],hx*side))
	var band := func(a0: Vector3, b0: Vector3, a1: Vector3, b1: Vector3) -> void:
		var quad := [a0,b0,b1,a0,b1,a1]
		var uvs := [Vector2(0,0),Vector2(1,0),Vector2(1,1),Vector2(0,0),Vector2(1,1),Vector2(0,1)]
		for j in 6:
			st.set_uv(uvs[j])
			st.add_vertex(quad[j])
	var outer_hx := hx - bevel
	for i in poly.size():
		var a: Vector2 = poly[i]
		var b: Vector2 = poly[(i+1)%poly.size()]
		band.call(p3.call(a,outer_hx),p3.call(b,outer_hx),p3.call(a,-outer_hx),p3.call(b,-outer_hx))
	if bevel > 0.0:
		# Slanted bands from each face's inset outline to the full outline.
		for i in inner.size():
			var ia: Vector2 = inner[i]
			var ib: Vector2 = inner[(i+1)%inner.size()]
			var oa: Vector2 = poly[_nearest(poly,ia)]
			var ob: Vector2 = poly[_nearest(poly,ib)]
			for side in [1.0,-1.0]:
				band.call(p3.call(ia,hx*side),p3.call(ib,hx*side),p3.call(oa,outer_hx*side),p3.call(ob,outer_hx*side))
	st.generate_normals()
	var n := MeshInstance3D.new()
	n.mesh = st.commit()
	n.material_override = mat
	n.position = at
	n.rotation_degrees = rot
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(n)
	return n

static func _nearest(poly: PackedVector2Array, p: Vector2) -> int:
	var best := 0
	var bd := INF
	for i in poly.size():
		var d := poly[i].distance_squared_to(p)
		if d < bd:
			bd = d
			best = i
	return best

# v70d: a turned shape. profile is (radius, height) from bottom to top; it is
# spun around Y. Bottles, torches, lanterns and flares get real shoulders,
# necks, rims and bulges instead of plain cylinders.
static func lathe(parent: Node3D, profile: Array, mat: Material, at := Vector3.ZERO, segments := 16, squash := 1.0, jitter := 0.035) -> MeshInstance3D:
	# Fewer, uneven facets: a hand-made low-poly shape, not a smooth tube.
	segments = mini(segments,10)
	var wob := []
	for s in segments+1: wob.append(1.0 + jitter*sin(float(s)*2.399 + profile.size()*1.7 + float(at.y)*91.0))
	wob[segments] = wob[0]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in profile.size()-1:
		var a: Vector2 = profile[i]
		var b: Vector2 = profile[i+1]
		for s in segments:
			var t0 := TAU*s/segments
			var t1 := TAU*(s+1)/segments
			var w0: float = wob[s]
			var w1: float = wob[s+1]
			var p := [Vector3(cos(t0)*a.x*w0,a.y,sin(t0)*a.x*squash*w0),Vector3(cos(t1)*a.x*w1,a.y,sin(t1)*a.x*squash*w1),
				Vector3(cos(t1)*b.x*w1,b.y,sin(t1)*b.x*squash*w1),Vector3(cos(t0)*b.x*w0,b.y,sin(t0)*b.x*squash*w0)]
			var u0 := float(s)/segments
			var u1 := float(s+1)/segments
			var v0 := float(i)/(profile.size()-1)
			var v1 := float(i+1)/(profile.size()-1)
			var uv := [Vector2(u0,v0),Vector2(u1,v0),Vector2(u1,v1),Vector2(u0,v1)]
			for j in [0,1,2,0,2,3]:
				st.set_uv(uv[j])
				st.add_vertex(p[j])
	st.generate_normals()
	var n := MeshInstance3D.new()
	n.mesh = st.commit()
	n.material_override = mat
	n.position = at
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(n)
	return n

# A bar bent along a path (forward, up), as a thick line.
static func bar(parent: Node3D, path: PackedVector2Array, thick: float, depth: float, mat: Material) -> MeshInstance3D:
	var polys := Geometry2D.offset_polyline(path,thick*0.5,Geometry2D.JOIN_ROUND,Geometry2D.END_ROUND)
	if polys.is_empty(): return null
	return extrude(parent,polys[0],depth,mat)

# v70f (Agge: fewer plain primitives). A box is a block with chamfered
# edges and a slightly uneven outline, like something cut and worn by hand.
static func box(parent: Node3D, at: Vector3, size: Vector3, mat: Material, rot := Vector3.ZERO) -> MeshInstance3D:
	var hz := size.z*0.5
	var hy := size.y*0.5
	var c := minf(size.y,size.z)*0.18
	var j := func(v: float, k: int) -> float: return v*(1.0+0.04*sin(k*12.9898+size.x*311.0+size.y*77.0))
	var poly := PackedVector2Array([
		Vector2(j.call(-hz+c,1),-hy),Vector2(j.call(hz-c,2),-hy),Vector2(hz,j.call(-hy+c,3)),Vector2(hz,j.call(hy-c,4)),
		Vector2(j.call(hz-c,5),hy),Vector2(j.call(-hz+c,6),hy),Vector2(-hz,j.call(hy-c,7)),Vector2(-hz,j.call(-hy+c,8))])
	# extrude takes (forward, up) with forward = -Z; flip so +Z stays +Z.
	for i in poly.size(): poly[i] = Vector2(-poly[i].x,poly[i].y)
	return extrude(parent,poly,size.x,mat,at,rot,minf(size.x*0.25,0.004))

# A rod is a faceted, slightly tapered and uneven post with bevelled ends,
# not a perfect tube.
static func rod(parent: Node3D, at: Vector3, radius: float, length: float, mat: Material, rot := Vector3.ZERO, sides := 6) -> MeshInstance3D:
	var h := length*0.5
	var c := minf(radius*0.5,length*0.2)
	var n := lathe(parent,[Vector2(0.0,-h),Vector2(radius*0.8,-h),Vector2(radius,-h+c),Vector2(radius*0.97,0.0),Vector2(radius*0.92,h-c),Vector2(radius*0.75,h),Vector2(0.0,h)],mat,at,maxi(5,mini(sides,9)),1.0,0.06)
	n.rotation_degrees = rot
	return n

# Which items are held like a weapon, and how hard they hit.
# knock: seconds a struck zombie stays down/back. wear: chance a hit wears it.
const WEAPONS := {
	"Crowbar":{"knock":3.6,"reach":1.9,"down":true},
	"Hatchet":{"knock":3.2,"reach":1.7,"down":true},
	"Hand saw":{"knock":1.6,"reach":1.6,"down":false},
	"Pocketknife":{"knock":1.2,"reach":1.3,"down":false},
}

# Builds the model with its grip at the origin, pointing up (+Y) and the
# striking edge facing -Z (away from you).
static func build(label: String) -> Node3D:
	var root := Node3D.new()
	root.name = label.replace(" ","_")
	match label:
		"Crowbar":
			var red := texd("8e2a22","paint",0.55,0.2)
			var steel := texd("4a4c50","steel",0.4,0.6)
			# One bent hex-ish bar: a long shaft, a gooseneck, a split claw; a flat chisel below.
			bar(root,PackedVector2Array([Vector2(0,-0.01),Vector2(0,0.58),Vector2(0.012,0.65),Vector2(0.045,0.705),Vector2(0.09,0.725),Vector2(0.135,0.71)]),0.024,0.02,red)
			extrude(root,PackedVector2Array([Vector2(0.12,0.715),Vector2(0.165,0.69),Vector2(0.17,0.70),Vector2(0.13,0.73)]),0.022,steel)
			box(root,Vector3(0,0.72,-0.15),Vector3(0.024,0.012,0.006),flat("1a1a1a"))
			extrude(root,PackedVector2Array([Vector2(-0.011,0.02),Vector2(0.011,0.02),Vector2(0.016,-0.05),Vector2(0.006,-0.06),Vector2(-0.008,-0.05)]),0.018,steel)
			box(root,Vector3(0,0.1,0),Vector3(0.026,0.12,0.026),texd("3a1c14","rubber",0.9))
		"Hatchet":
			var wood := texd("74502e","wood",0.85,0.0,Vector3(1,3,1))
			var head := texd("44474c","steel",0.4,0.7)
			var edge := texd("c4c8cc","steel",0.25,0.85)
			# A slightly curved haft with a flared knob.
			extrude(root,PackedVector2Array([Vector2(-0.016,-0.03),Vector2(0.02,-0.03),Vector2(0.016,0.0),Vector2(0.012,0.12),Vector2(0.016,0.26),Vector2(0.014,0.40),Vector2(-0.014,0.40),Vector2(-0.012,0.26),Vector2(-0.014,0.12),Vector2(-0.016,0.0)]),0.026,wood)
			# Bearded head: poll behind, the bit sweeping down in front.
			extrude(root,PackedVector2Array([Vector2(-0.04,0.34),Vector2(0.02,0.345),Vector2(0.06,0.32),Vector2(0.088,0.285),Vector2(0.1,0.29),Vector2(0.1,0.42),Vector2(0.075,0.405),Vector2(0.02,0.395),Vector2(-0.04,0.40)]),0.03,head)
			extrude(root,PackedVector2Array([Vector2(0.098,0.288),Vector2(0.116,0.30),Vector2(0.12,0.36),Vector2(0.114,0.42),Vector2(0.098,0.42)]),0.014,edge)
			box(root,Vector3(0,0.37,0.0),Vector3(0.032,0.02,0.012),flat("2a1a10"))
		"Pocketknife":
			var grip := texd("7a2a22","paint",0.55)
			var blade := texd("c4c8cc","steel",0.22,0.85)
			var bolster := flat("9ea2a6",0.3,0.8)
			extrude(root,PackedVector2Array([Vector2(-0.008,0.0),Vector2(0.008,0.0),Vector2(0.011,0.02),Vector2(0.011,0.085),Vector2(0.007,0.1),Vector2(-0.008,0.1),Vector2(-0.011,0.085),Vector2(-0.011,0.015)]),0.016,grip)
			box(root,Vector3(0,0.096,0),Vector3(0.018,0.012,0.022),bolster)
			box(root,Vector3(0,0.004,0),Vector3(0.018,0.01,0.018),bolster)
			box(root,Vector3(0,0.06,0),Vector3(0.0175,0.012,0.008),flat("e8e0c0",0.4,0.5))
			# Clip-point blade with a ground edge.
			extrude(root,PackedVector2Array([Vector2(-0.008,0.1),Vector2(0.009,0.1),Vector2(0.011,0.15),Vector2(0.006,0.185),Vector2(0.0,0.2),Vector2(-0.004,0.18),Vector2(-0.008,0.16)]),0.004,blade)
			extrude(root,PackedVector2Array([Vector2(0.006,0.1),Vector2(0.01,0.1),Vector2(0.012,0.15),Vector2(0.007,0.185),Vector2(0.004,0.18),Vector2(0.008,0.15)]),0.0015,flat("eef0f2",0.15,0.9))
		"Hand saw":
			var grip := texd("e0a020","rubber",0.6)
			var blade := texd("9a9ea2","steel",0.3,0.75)
			extrude(root,PackedVector2Array([Vector2(-0.016,-0.01),Vector2(0.018,-0.01),Vector2(0.02,0.02),Vector2(0.015,0.12),Vector2(-0.015,0.13),Vector2(-0.02,0.05)]),0.03,grip)
			box(root,Vector3(0,0.125,0),Vector3(0.012,0.012,0.012),flat("3a3a3a",0.4,0.6))
			# Tapered blade, teeth all along the front.
			var pts := PackedVector2Array([Vector2(-0.012,0.12),Vector2(-0.008,0.46),Vector2(0.006,0.465)])
			var y := 0.45
			var out := true
			while y > 0.125:
				pts.append(Vector2(0.03 if out else 0.022, y))
				y -= 0.009
				out = not out
			pts.append(Vector2(0.02,0.12))
			extrude(root,pts,0.003,blade)
		"Fishing rod":
			var cork := texd("b08a5a","cloth",0.9)
			var blank := texd("2e3a2c","paint",0.4,0.2)
			rod(root,Vector3(0,0.09,0),0.014,0.18,cork,Vector3.ZERO,10)
			rod(root,Vector3(0,-0.01,0),0.016,0.02,flat("3a3a3a",0.5,0.4),Vector3.ZERO,10)
			rod(root,Vector3(0,0.6,0),0.006,0.84,blank,Vector3.ZERO,6)
			rod(root,Vector3(0,0.97,0),0.0035,0.1,blank,Vector3.ZERO,6)
			# Spinning reel under the rod: foot, body, spool, crank.
			box(root,Vector3(0,0.2,0.012),Vector3(0.008,0.04,0.02),flat("5a5e62",0.4,0.6))
			rod(root,Vector3(0,0.2,0.04),0.022,0.03,flat("2a2c2e",0.4,0.5),Vector3(90,0,0),12)
			rod(root,Vector3(0,0.2,0.01),0.018,0.014,flat("b0b4b8",0.3,0.8),Vector3(90,0,0),12)
			box(root,Vector3(0.024,0.2,0.04),Vector3(0.03,0.006,0.006),flat("2a2c2e",0.4,0.5))
			rod(root,Vector3(0.04,0.2,0.048),0.005,0.014,flat("d8c8a0",0.7),Vector3(90,0,0),6)
			var guide := flat("c8ccd0",0.3,0.8)
			for gy in [0.38,0.58,0.78,0.95]:
				var ring := MeshInstance3D.new()
				var tor := TorusMesh.new()
				tor.inner_radius = 0.004
				tor.outer_radius = 0.007
				tor.rings = 8
				tor.ring_segments = 4
				ring.mesh = tor
				ring.material_override = guide
				ring.position = Vector3(0,gy,0.012)
				root.add_child(ring)
			# The line hanging from the tip with a red and white float.
			var line := flat("e8e8e0",0.5)
			line.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			var hang := Node3D.new()
			hang.name = "line"
			hang.position = Vector3(0,1.02,0)
			root.add_child(hang)
			rod(hang,Vector3(0,-0.08,0),0.0012,0.16,line)
			var bob := MeshInstance3D.new()
			var sm := SphereMesh.new()
			sm.radius = 0.012
			sm.height = 0.024
			bob.mesh = sm
			bob.material_override = flat("c42a1e",0.5)
			bob.position = Vector3(0,-0.165,0)
			hang.add_child(bob)
			rod(hang,Vector3(0,-0.155,0),0.0122,0.006,flat("f4f4f0"),Vector3.ZERO,10)
		"Flashlight":
			var body := texd("2a2c2e","rubber",0.5,0.3)
			# Tail cap, knurled grip, a flared head, the lens and the reflector.
			lathe(root,[Vector2(0.0,0.0),Vector2(0.014,0.0),Vector2(0.016,0.006),Vector2(0.016,0.13),Vector2(0.018,0.14),Vector2(0.025,0.17),Vector2(0.026,0.2),Vector2(0.024,0.205),Vector2(0.0,0.205)],body,Vector3.ZERO,16)
			lathe(root,[Vector2(0.0,0.03),Vector2(0.0165,0.03),Vector2(0.0165,0.1),Vector2(0.0,0.1)],texd("3a3c3e","rubber",0.8,0.2),Vector3.ZERO,16)
			var lens := flat("fff2c0")
			lens.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			lathe(root,[Vector2(0.0,0.203),Vector2(0.021,0.203),Vector2(0.0,0.2035)],lens,Vector3(0,0.001,0),16)
			box(root,Vector3(0,0.115,-0.017),Vector3(0.009,0.016,0.006),flat("7a1a14"))
		"Flare":
			var tube := texd("c4281c","paint",0.6)
			lathe(root,[Vector2(0.0,0.0),Vector2(0.016,0.0),Vector2(0.018,0.008),Vector2(0.017,0.012),Vector2(0.017,0.222),Vector2(0.0,0.222)],tube,Vector3.ZERO,14)
			lathe(root,[Vector2(0.0,0.08),Vector2(0.0175,0.08),Vector2(0.0175,0.15),Vector2(0.0,0.15)],texd("c4281c","label",0.8),Vector3.ZERO,14)
			lathe(root,[Vector2(0.0,-0.004),Vector2(0.018,-0.004),Vector2(0.019,0.006),Vector2(0.0,0.006)],flat("2a2a2a",0.7),Vector3.ZERO,14)
			var cap := Node3D.new()
			cap.name = "cap"
			cap.position = Vector3(0,0.235,0)
			root.add_child(cap)
			lathe(cap,[Vector2(0.0,-0.018),Vector2(0.0195,-0.018),Vector2(0.0205,-0.012),Vector2(0.02,0.014),Vector2(0.016,0.019),Vector2(0.0,0.02)],flat("1e1e1e",0.8),Vector3.ZERO,14)
			lathe(cap,[Vector2(0.0,0.018),Vector2(0.014,0.018),Vector2(0.014,0.021),Vector2(0.0,0.021)],texd("6a4a3a","rubber",0.95),Vector3.ZERO,12)
		"Matches":
			var box_mat := texd("c9a24a","label",0.9)
			box(root,Vector3(0,0.03,0),Vector3(0.05,0.07,0.016),box_mat)
			box(root,Vector3(0,0.03,-0.0085),Vector3(0.04,0.05,0.001),flat("8a2a1c",0.9))
			box(root,Vector3(0.026,0.03,0),Vector3(0.002,0.06,0.012),flat("5a3a2a",1.0))
			var stick := Node3D.new()
			stick.name = "stick"
			stick.position = Vector3(0,0.09,0)
			root.add_child(stick)
			box(stick,Vector3(0,0.02,0),Vector3(0.004,0.05,0.004),flat("e8d6a8",0.9))
			box(stick,Vector3(0,0.048,0),Vector3(0.007,0.01,0.007),flat("9a1e14",0.8))
		"Storm lighter":
			var brass := texd("9c7a3c","steel",0.3,0.75)
			box(root,Vector3(0,0.03,0),Vector3(0.038,0.06,0.014),brass)
			var lid := Node3D.new()
			lid.name = "lid"
			lid.position = Vector3(0.019,0.06,0)
			root.add_child(lid)
			box(lid,Vector3(-0.019,0.012,0),Vector3(0.038,0.024,0.014),brass)
			box(root,Vector3(0,0.068,0),Vector3(0.012,0.016,0.008),flat("4a4a4a",0.5,0.6))
		"Binoculars":
			var shell := texd("2c3328","rubber",0.8)
			for x in [-0.034,0.034]:
				rod(root,Vector3(x,0,0),0.024,0.11,shell,Vector3(90,0,0),10)
				rod(root,Vector3(x,0,0.058),0.018,0.012,flat("101214",0.4,0.4),Vector3(90,0,0),10)
				var glass := flat("6aa0b0",0.1,0.3)
				rod(root,Vector3(x,0,-0.056),0.02,0.004,glass,Vector3(90,0,0),10)
			box(root,Vector3(0,0.0,0),Vector3(0.04,0.018,0.05),shell)
		"Canteen":
			# A flat, round army canteen in a wool cover, a screw cap on a chain.
			var tin := texd("5a6a4a","cloth",0.9,0.0,Vector3(5,3,1))
			lathe(root,[Vector2(0.0,0.0),Vector2(0.045,0.003),Vector2(0.066,0.03),Vector2(0.072,0.09),Vector2(0.064,0.15),Vector2(0.04,0.172),Vector2(0.0,0.175)],tin,Vector3.ZERO,18,0.55)
			lathe(root,[Vector2(0.0,0.168),Vector2(0.018,0.168),Vector2(0.018,0.182),Vector2(0.02,0.184),Vector2(0.02,0.198),Vector2(0.0,0.198)],flat("8a8e90",0.35,0.7),Vector3.ZERO,14)
			box(root,Vector3(0,0.15,0.04),Vector3(0.05,0.008,0.004),flat("3a3228",0.9))
			box(root,Vector3(0,0.09,0.041),Vector3(0.008,0.06,0.003),flat("8a8e90",0.35,0.7))
		"Water filter":
			var blue := texd("3a6a9a","rubber",0.5)
			rod(root,Vector3(0,0.08,0),0.022,0.16,blue,Vector3.ZERO,10)
			rod(root,Vector3(0,0.17,0),0.01,0.03,flat("e0e0e0",0.6),Vector3.ZERO,8)
			rod(root,Vector3(0,-0.005,0),0.016,0.012,flat("e0e0e0",0.6),Vector3.ZERO,8)
		"Water tablets":
			# A foil blister card: bubbles on the front, one tablet ready to push out.
			var foil := texd("c8ccd0","steel",0.25,0.8)
			box(root,Vector3(0,0.045,0),Vector3(0.07,0.09,0.004),foil)
			var bubble := flat("e8eef0",0.2,0.1)
			for i in 4:
				var bl := lathe(root,[Vector2(0.0,0.0),Vector2(0.012,0.0),Vector2(0.011,0.004),Vector2(0.006,0.007),Vector2(0.0,0.0075)],bubble,Vector3(-0.017+0.034*(i%2),0.025+0.04*(i/2),-0.002),8)
				bl.rotation_degrees = Vector3(-90,0,0)
			var pill := Node3D.new()
			pill.name = "pill"
			pill.position = Vector3(-0.017,0.065,-0.004)
			root.add_child(pill)
			var pl := lathe(pill,[Vector2(0.0,0.0),Vector2(0.009,0.0),Vector2(0.01,0.002),Vector2(0.009,0.004),Vector2(0.0,0.004)],flat("f4f4ee",0.7),Vector3.ZERO,8)
			pl.rotation_degrees = Vector3(-90,0,0)
		"Medicine":
			var amber := flat("8a4a16",0.12,0.1)
			amber.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			amber.albedo_color.a = 0.82
			lathe(root,[Vector2(0.0,0.0),Vector2(0.022,0.0),Vector2(0.025,0.004),Vector2(0.025,0.07),Vector2(0.021,0.08),Vector2(0.014,0.086),Vector2(0.014,0.094),Vector2(0.0,0.094)],amber)
			lathe(root,[Vector2(0.0,0.015),Vector2(0.0255,0.015),Vector2(0.0255,0.062),Vector2(0.0,0.062)],texd("f4f0e4","label",0.9),Vector3.ZERO,16)
			# A child-proof cap with ridges.
			lathe(root,[Vector2(0.0,0.09),Vector2(0.018,0.09),Vector2(0.019,0.094),Vector2(0.019,0.112),Vector2(0.016,0.116),Vector2(0.0,0.116)],texd("f0f0ec","rubber",0.7),Vector3.ZERO,20)
			for k in 3:
				var pill := MeshInstance3D.new()
				var cm := CapsuleMesh.new()
				cm.radius = 0.005
				cm.height = 0.016
				pill.mesh = cm
				pill.material_override = flat("f4f0e8",0.6)
				pill.position = Vector3(-0.008+k*0.008,0.008+k*0.004,0.004*(k-1))
				pill.rotation_degrees = Vector3(0,0,80+k*20)
				root.add_child(pill)
		"Bandages":
			var gauze := texd("efece2","cloth",0.95)
			rod(root,Vector3(0,0.04,0),0.035,0.07,gauze,Vector3.ZERO,12)
			var tail := box(root,Vector3(0.0,-0.02,-0.04),Vector3(0.06,0.003,0.09),gauze,Vector3(-20,0,0))
			tail.name = "tail"
		"First aid":
			var red := texd("b0281e","paint",0.6)
			box(root,Vector3(0,0.06,0),Vector3(0.18,0.12,0.07),red)
			for cx in [-0.086,0.086]: rod(root,Vector3(cx,0.06,0),0.008,0.12,red,Vector3.ZERO,6)
			box(root,Vector3(0,0.06,-0.039),Vector3(0.05,0.016,0.004),flat("f4f0e8"))
			box(root,Vector3(0,0.06,-0.039),Vector3(0.016,0.05,0.004),flat("f4f0e8"))
			var lid := Node3D.new()
			lid.name = "lid"
			lid.position = Vector3(0,0.12,0.035)
			root.add_child(lid)
			box(lid,Vector3(0,0.006,-0.035),Vector3(0.182,0.012,0.072),red)
			box(root,Vector3(0,0.135,0.0),Vector3(0.06,0.012,0.012),flat("2a2a2a",0.6))
		"Tape":
			var grey := texd("8a8e90","cloth",0.6,0.2)
			rod(root,Vector3(0,0,0),0.05,0.045,grey,Vector3(90,0,0),14)
			rod(root,Vector3(0,0,0),0.03,0.047,flat("a88a5a",0.9),Vector3(90,0,0),12)
			box(root,Vector3(0,-0.06,0),Vector3(0.045,0.04,0.001),grey,Vector3(0,0,0))
		"Rope":
			# A hank of yellow rope: chunky coils and a loose end with a frayed tip.
			var yellow := texd("d4aa2a","cloth",0.95,0.0,Vector3(6,2,1))
			for i in 4:
				var ring := MeshInstance3D.new()
				var tor := TorusMesh.new()
				tor.inner_radius = 0.052+0.003*i
				tor.outer_radius = 0.07+0.003*i
				tor.rings = 9
				tor.ring_segments = 5
				ring.mesh = tor
				ring.material_override = yellow
				ring.position = Vector3(0.002*i,0.06+0.006*i,0)
				ring.rotation_degrees = Vector3(90,0,i*31.0)
				root.add_child(ring)
			var tie := box(root,Vector3(0,0.06,-0.072),Vector3(0.03,0.035,0.012),yellow)
			tie.rotation_degrees = Vector3(0,0,12)
			var end := Node3D.new()
			end.name = "end"
			end.position = Vector3(0.05,0.02,0)
			root.add_child(end)
			bar(end,PackedVector2Array([Vector2(0.0,0.0),Vector2(0.02,-0.03),Vector2(0.0,-0.07),Vector2(0.02,-0.1)]),0.013,0.013,yellow)
		"Snare":
			# A wire noose on a whittled stake.
			var wire := flat("9a9ea2",0.35,0.75)
			var loop := Node3D.new()
			loop.name = "loop"
			loop.position = Vector3(0,0.17,0)
			root.add_child(loop)
			var ring := PackedVector2Array()
			for k in 11: ring.append(Vector2(sin(k*TAU/10.0)*0.065,cos(k*TAU/10.0)*0.065+0.065*0.0))
			bar(loop,ring,0.005,0.005,wire)
			bar(root,PackedVector2Array([Vector2(0.0,0.105),Vector2(0.004,0.07),Vector2(-0.003,0.03),Vector2(0.0,0.0)]),0.005,0.005,wire)
			extrude(root,PackedVector2Array([Vector2(-0.01,0.02),Vector2(0.012,0.022),Vector2(0.008,-0.06),Vector2(0.0,-0.09),Vector2(-0.008,-0.06)]),0.016,texd("8a6a46","wood",0.9))
		"Road map":
			var paper := texd("d8cfae","map",0.95)
			for i in 3:
				box(root,Vector3(-0.08+i*0.08,0.08,0),Vector3(0.08,0.16,0.002),paper,Vector3(0,(i-1)*14.0,0))
			box(root,Vector3(0,0.1,-0.003),Vector3(0.14,0.004,0.001),flat("b03a2a"))
			box(root,Vector3(0.02,0.06,-0.003),Vector3(0.004,0.08,0.001),flat("3a5a8a"))
		"Batteries":
			for x in [-0.017,0.017]:
				var b := Node3D.new()
				b.name = "b0" if x < 0 else "b1"
				b.position = Vector3(x,0,0)
				root.add_child(b)
				lathe(b,[Vector2(0.0,0.0),Vector2(0.013,0.0),Vector2(0.0145,0.002),Vector2(0.0145,0.048),Vector2(0.013,0.05),Vector2(0.0,0.05)],texd("2a2a2a","label",0.5,0.3),Vector3.ZERO,14)
				lathe(b,[Vector2(0.0,0.036),Vector2(0.0147,0.036),Vector2(0.0147,0.049),Vector2(0.0,0.049)],flat("c07a20",0.35,0.6),Vector3.ZERO,14)
				lathe(b,[Vector2(0.0,0.05),Vector2(0.005,0.05),Vector2(0.005,0.054),Vector2(0.0,0.055)],flat("c8ccd0",0.25,0.85),Vector3.ZERO,10)
		"Patch kit":
			# A dented tin: lid on a hinge, a rubber patch and a squeezed tube of glue inside.
			var tin := texd("3a4a6a","paint",0.5,0.4)
			box(root,Vector3(0,0.02,0),Vector3(0.1,0.04,0.065),tin)
			box(root,Vector3(0,0.042,0),Vector3(0.094,0.004,0.06),flat("1e2228",0.8))
			var lid := Node3D.new()
			lid.name = "lid"
			lid.position = Vector3(0,0.042,0.033)
			root.add_child(lid)
			box(lid,Vector3(0,0.006,-0.033),Vector3(0.102,0.012,0.067),tin)
			box(lid,Vector3(0,0.0125,-0.033),Vector3(0.06,0.002,0.03),texd("c8a040","label",0.8))
			var patch := Node3D.new()
			patch.name = "patch"
			patch.position = Vector3(-0.02,0.046,0)
			root.add_child(patch)
			lathe(patch,[Vector2(0.0,0.0),Vector2(0.018,0.0),Vector2(0.02,0.002),Vector2(0.016,0.004),Vector2(0.0,0.004)],flat("2a2a2a",0.95),Vector3.ZERO,8)
			var tube := lathe(root,[Vector2(0.0,0.0),Vector2(0.007,0.004),Vector2(0.009,0.03),Vector2(0.003,0.042),Vector2(0.0,0.05)],flat("c4c8cc",0.3,0.7),Vector3(0.026,0.046,0),8,0.5)
			tube.rotation_degrees = Vector3(0,0,-88)
		"Jumper cables":
			# Two spring clamps with copper jaws and fat cables curling away.
			for k in 2:
				var x := -0.035 if k == 0 else 0.035
				var col := texd("b02a1e" if k == 0 else "202020","rubber",0.6)
				var clamp := Node3D.new()
				clamp.name = "c%d" % k
				clamp.position = Vector3(x,0,0)
				root.add_child(clamp)
				extrude(clamp,PackedVector2Array([Vector2(-0.012,0.0),Vector2(0.01,0.0),Vector2(0.014,0.05),Vector2(0.006,0.1),Vector2(-0.006,0.1),Vector2(-0.014,0.05)]),0.02,col)
				var jaw := Node3D.new()
				jaw.name = "jaw"
				jaw.position = Vector3(0,0.1,0)
				clamp.add_child(jaw)
				var copper := flat("b87a40",0.35,0.7)
				extrude(jaw,PackedVector2Array([Vector2(-0.006,0.0),Vector2(0.006,0.0),Vector2(0.004,0.035),Vector2(0.0,0.045),Vector2(-0.006,0.03)]),0.018,copper)
				for tth in 3: box(jaw,Vector3(0,0.012+tth*0.009,0.006),Vector3(0.016,0.003,0.004),flat("8a5a30",0.4,0.6))
				bar(clamp,PackedVector2Array([Vector2(0.0,0.0),Vector2(0.01,-0.04),Vector2(0.04,-0.07),Vector2(0.03,-0.12),Vector2(-0.01,-0.15)]),0.014,0.014,col)
		"Lantern":
			var green := texd("3a5a3a","paint",0.5,0.3)
			lathe(root,[Vector2(0.0,0.0),Vector2(0.05,0.0),Vector2(0.056,0.012),Vector2(0.052,0.03),Vector2(0.036,0.036),Vector2(0.0,0.036)],green,Vector3.ZERO,18)
			var glass := flat("ffd98a",0.1)
			glass.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			glass.albedo_color.a = 0.85
			lathe(root,[Vector2(0.0,0.036),Vector2(0.03,0.036),Vector2(0.042,0.07),Vector2(0.043,0.1),Vector2(0.034,0.14),Vector2(0.026,0.15),Vector2(0.0,0.15)],glass,Vector3.ZERO,18)
			var flame := flat("ff9a2a")
			flame.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			lathe(root,[Vector2(0.0,0.06),Vector2(0.006,0.07),Vector2(0.004,0.09),Vector2(0.0,0.1)],flame,Vector3.ZERO,8)
			for k in 4: box(root,Vector3(cos(k*TAU/4+0.4)*0.046,0.095,sin(k*TAU/4+0.4)*0.046),Vector3(0.004,0.11,0.004),green)
			lathe(root,[Vector2(0.0,0.15),Vector2(0.04,0.15),Vector2(0.046,0.158),Vector2(0.03,0.178),Vector2(0.012,0.186),Vector2(0.0,0.186)],green,Vector3.ZERO,18)
			var handle := MeshInstance3D.new()
			var tor3 := TorusMesh.new()
			tor3.inner_radius = 0.04
			tor3.outer_radius = 0.046
			handle.mesh = tor3
			handle.material_override = flat("2a2c2a",0.4,0.6)
			handle.position = Vector3(0,0.19,0)
			handle.rotation_degrees = Vector3(90,0,0)
			handle.scale = Vector3(1,1,0.7)
			root.add_child(handle)
		_:
			return null
	for m in root.find_children("*","MeshInstance3D",true,false):
		(m as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return root


# v70e (Agge: like DSWTF): swap every material of a held model for the
# console-era shader. Colour, texture, metal and glow carry over.
const PS1 := preload("res://held_ps1.gdshader")
static func ps1(root: Node3D) -> void:
	for n in root.find_children("*","MeshInstance3D",true,false):
		var mi := n as MeshInstance3D
		var src = mi.material_override
		if src == null and mi.mesh != null: src = mi.mesh.surface_get_material(0)
		if not src is StandardMaterial3D: continue
		var s: StandardMaterial3D = src
		if s.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED: continue
		var m := ShaderMaterial.new()
		m.shader = PS1
		m.set_shader_parameter("albedo",Color(s.albedo_color.r,s.albedo_color.g,s.albedo_color.b,1.0))
		if s.albedo_texture != null:
			m.set_shader_parameter("tex",s.albedo_texture)
			m.set_shader_parameter("use_tex",true)
			m.set_shader_parameter("uv_scale",s.uv1_scale)
		m.set_shader_parameter("metal",s.metallic)
		m.set_shader_parameter("glow",1.0 if s.shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED else 0.0)
		mi.material_override = m

# Which labels have a model (the camper sometimes uses a near name).
const ALIASES := {"Lighter":"Storm lighter","Duct tape":"Tape","Headlamp":"Flashlight","Medkit":"First aid"}
static func model_for(label: String) -> Node3D:
	var m := build(ALIASES.get(label,label))
	if m != null: ps1(m)
	return m
