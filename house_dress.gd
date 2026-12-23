extends RefCounted
# Still Here v0.95 (Agge): what makes a room somebody's room. For the houses on
# the way every room gets the things it is used for, its own wallpaper, and one
# of six stories about the people who lived there. For your own house: the
# photos, the notes on the fridge, and everything Cal left behind.
#
# Everything stands in the corners. The middle third of each wall belongs to
# doors and windows.

const RW := 4.2
const STORIES := ["packed","boarded","family","sick","squat","hunter"]
const PAPERS := [["b8ad90","b1a688","9d8f70"],["7f907a","788a73","a9a888"],["d2c497","cbbd90","b39468"],["a7908a","a08983","c7b39f"],
	["8c9fb0","8598a9","b9c2c4"],["b59a78","ad9271","d3bd94"],["a3a98a","9ba182","c9c7a2"],["b48a7c","ab8275","d2b09c"]]

# New colours on the walls and new cloth, so no two houses look alike.
static func colours(hp) -> void:
	var tex = hp.tex
	var bag := PAPERS.duplicate()
	for i in range(bag.size()-1,0,-1):
		var j: int = hp.rng.randi_range(0,i)
		var t = bag[i]; bag[i] = bag[j]; bag[j] = t
	var k := 0
	for room in ["hall","living","kitchen","bed"]:
		hp.mats[room] = hp.m(tex.wallpaper(bag[k][0],bag[k][1],bag[k][2]),3.0)
		k += 1
	hp.mats.sofa = hp.m(tex.weave(["5d6f62","6a5a48","7a4a3a","56607a","7c7350"][hp.rng.randi()%5]),3.0)
	hp.mats.armchair = hp.m(tex.weave(["8c4a35","5a6a4e","86704a","4e5f74"][hp.rng.randi()%4]),3.0)
	hp.mats.duvet = hp.m(tex.tiles(["4f6a86","7d4f4a","5b7258","8a7a52"][hp.rng.randi()%4],["58748f","875853","647c61","94845b"][hp.rng.randi()%4],"6b6a62"),2.0)
	hp.mats.towel = hp.m(tex.weave(["b85b4b","c79a4a","6f8c7c","8f9fb0"][hp.rng.randi()%4]),4.0)

static func words(hp, text: String, at: Vector3, yaw: float, size: float, colour: String, tilt := 0.0) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font = hp.font
	l.font_size = 40
	l.pixel_size = size
	l.modulate = Color(colour)
	l.outline_size = 0
	l.shaded = true
	l.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	hp.root.add_child(l)
	l.position = at
	l.rotation_degrees = Vector3(0,yaw,tilt)
	return l

static func chair(hp, at: Vector3, yaw: float) -> void:
	var c := Node3D.new()
	c.position = at
	c.rotation_degrees.y = yaw
	hp.root.add_child(c)
	hp.bx(Vector3(0,0.44,0),Vector3(0.4,0.04,0.4),hp.mats.wood,c)
	hp.bx(Vector3(0,0.72,-0.18),Vector3(0.4,0.52,0.04),hp.mats.wood,c)
	for p in [Vector2(-0.17,-0.17),Vector2(0.17,-0.17),Vector2(-0.17,0.17),Vector2(0.17,0.17)]:
		hp.bx(Vector3(p.x,0.22,p.y),Vector3(0.04,0.44,0.04),hp.mats.wood,c)

# A paper on a wall, with a line of somebody's writing.
static func note(hp, text: String, at: Vector3, yaw: float, tilt := 3.0) -> void:
	var turn := Basis(Vector3.UP,deg_to_rad(yaw))
	var sheet: MeshInstance3D = hp.bx(at,Vector3(0.34,0.26,0.006),hp.flat("d9d2bd"))
	sheet.rotation_degrees = Vector3(0,yaw,tilt)
	words(hp,text,at+turn*Vector3(0,0,0.006),yaw,0.00082,"2b2620",tilt)

static func lamp_glow(hp, at: Vector3, colour: String, energy: float, reach: float) -> void:
	var l := OmniLight3D.new()
	l.light_color = Color(colour)
	l.light_energy = energy
	l.omni_range = reach
	l.position = at
	hp.root.add_child(l)

# ---------------------------------------------------------------- a room on the way

static func room(hp, cell: Vector2i, kind: String) -> void:
	var o: Vector3 = hp.cell_origin(cell)
	var mt: Dictionary = hp.mats
	var rng: RandomNumberGenerator = hp.rng
	match kind:
		"kitchen":
			# Cupboards over the worktop, a tap, a stove with a hood, a set table.
			hp.solid(o+Vector3(0.75,2.02,RW-0.24),Vector3(1.4,0.66,0.34),mt.white)
			for i in 3:
				hp.bx(o+Vector3(0.29+i*0.46,2.02,RW-0.42),Vector3(0.42,0.6,0.02),mt.enamel).rotation_degrees.y = -38.0 if rng.randf() < 0.25 else 0.0
				hp.bx(o+Vector3(0.29+i*0.46,0.44,RW-0.69),Vector3(0.42,0.7,0.02),mt.enamel)
				hp.bx(o+Vector3(0.29+i*0.46,0.72,RW-0.71),Vector3(0.12,0.02,0.02),mt.metal)
			hp.bx(o+Vector3(1.1,0.945,RW-0.38),Vector3(0.44,0.01,0.40),mt.metal)
			hp.cyl(o+Vector3(1.1,1.06,RW-0.14),0.018,0.24,mt.metal)
			hp.bx(o+Vector3(1.1,1.17,RW-0.22),Vector3(0.03,0.03,0.18),mt.metal)
			hp.solid(o+Vector3(RW-0.38,0.45,0.78),Vector3(0.6,0.9,0.62),mt.enamel)
			hp.bx(o+Vector3(RW-0.38,0.905,0.78),Vector3(0.56,0.01,0.58),mt.black)
			for s in [-0.14,0.14]:
				for t in [-0.14,0.14]: hp.cyl(o+Vector3(RW-0.38+s,0.915,0.78+t),0.075,0.01,mt.metal)
			hp.bx(o+Vector3(RW-0.69,0.42,0.78),Vector3(0.02,0.44,0.5),mt.glass)
			hp.bx(o+Vector3(RW-0.3,1.95,0.78),Vector3(0.44,0.16,0.62),mt.metal)
			hp.cyl(o+Vector3(RW-0.42,0.99,0.92),0.11,0.14,mt.metal)
			hp.bx(o+Vector3(RW-0.42,1.02,1.1),Vector3(0.03,0.02,0.22),mt.black)
			chair(hp,o+Vector3(1.06,0,0.75),-90.0+rng.randf_range(-25,25))
			for p in [Vector2(0.3,0.55),Vector2(0.62,0.98)]:
				hp.cyl(o+Vector3(p.x,0.768,p.y),0.10,0.012,mt.white)
				hp.cyl(o+Vector3(p.x+0.02,0.782,p.y),0.045,0.02,hp.flat("4c4a34"))
			# A calendar nobody has turned since.
			hp.bx(o+Vector3(0.09,1.5,1.05),Vector3(0.012,0.42,0.3),mt.white)
			hp.bx(o+Vector3(0.10,1.62,1.05),Vector3(0.012,0.18,0.28),mt.green)
			words(hp,"AUG",o+Vector3(0.112,1.47,1.05),90,0.0016,"3a302a")
			for i in 12: hp.bx(o+Vector3(0.099,1.40-0.035*(i/4),1.14-0.06*(i%4)),Vector3(0.008,0.02,0.035),mt.red if i < 9 else mt.trim)
		"living":
			var up: bool = not hp.has_way(cell,Vector2i(0,1))
			var az: float = 0.55 if up else RW-0.55
			hp.solid(o+Vector3(0.52,0.24,az),Vector3(0.78,0.36,0.78),mt.armchair)
			hp.bx(o+Vector3(0.24,0.62,az),Vector3(0.18,0.74,0.78),mt.armchair)
			for s in [-0.34,0.34]: hp.bx(o+Vector3(0.54,0.48,az+s),Vector3(0.72,0.26,0.13),mt.armchair)
			hp.cyl(o+Vector3(1.12,0.72,0.22 if up else RW-0.22),0.018,1.44,mt.metal)
			hp.cyl(o+Vector3(1.12,1.52,0.22 if up else RW-0.22),0.2,0.24,mt.cream,Vector3.ZERO,0.12)
			# The television, dead.
			hp.solid(o+Vector3(RW-0.4,0.24,RW-0.36),Vector3(0.7,0.48,0.46),mt.wood)
			hp.solid(o+Vector3(RW-0.4,0.70,RW-0.34),Vector3(0.58,0.44,0.42),mt.black)
			hp.bx(o+Vector3(RW-0.45,0.71,RW-0.56),Vector3(0.40,0.33,0.02),mt.glass)
			hp.cyl(o+Vector3(RW-0.3,1.1,RW-0.34),0.006,0.4,mt.metal,Vector3(0,0,22))
			hp.cyl(o+Vector3(RW-0.5,1.1,RW-0.34),0.006,0.4,mt.metal,Vector3(0,0,-22))
			# Books, most of them.
			for y in [0.48,1.08]:
				var z := 0.24
				while z < 1.44:
					var w := rng.randf_range(0.03,0.06)
					var tall := rng.randf_range(0.22,0.34)
					if rng.randf() < 0.72: hp.bx(o+Vector3(RW-0.40,y+tall*0.5,z),Vector3(0.2,tall,w),mt.book[rng.randi()%mt.book.size()])
					else: z += 0.12
					z += w+0.006
		"bedroom":
			# A wardrobe you fit into.
			hp.solid(o+Vector3(RW-0.36,1.05,RW-0.72),Vector3(0.58,2.1,1.2),mt.wood)
			hp.bx(o+Vector3(RW-0.66,1.05,RW-0.72),Vector3(0.02,1.96,0.02),mt.trim)
			for y in 9: hp.bx(o+Vector3(RW-0.66,0.45+y*0.18,RW-0.72),Vector3(0.015,0.025,1.02),mt.trim)
			for s in [-0.08,0.08]: hp.bx(o+Vector3(RW-0.68,1.05,RW-0.72+s),Vector3(0.03,0.14,0.03),mt.metal)
			hp.hiding_place(o+Vector3(RW-1.1,0,RW-0.72),o+Vector3(RW-0.52,1.42,RW-0.72),90.0,"the wardrobe")
			# Clothes that didn't make it into the bag.
			for i in rng.randi_range(2,4):
				var cloth: MeshInstance3D = hp.bx(o+Vector3(rng.randf_range(1.5,3.0),0.012+i*0.002,rng.randf_range(1.7,2.5)),Vector3(rng.randf_range(0.3,0.5),0.016,rng.randf_range(0.22,0.4)),[mt.towel,mt.armchair,mt.blue,mt.cream][rng.randi()%4])
				cloth.rotation.y = rng.randf()*TAU
			# A mirror over the dresser, cracked across.
			hp.bx(o+Vector3(RW-0.10,1.5,0.75),Vector3(0.03,0.8,0.62),mt.wood)
			hp.bx(o+Vector3(RW-0.12,1.5,0.75),Vector3(0.01,0.7,0.52),hp.flat("56656c"))
			if rng.randf() < 0.5:
				hp.bx(o+Vector3(RW-0.128,1.55,0.75),Vector3(0.004,0.6,0.008),mt.white).rotation_degrees.x = 34
				hp.bx(o+Vector3(RW-0.128,1.45,0.82),Vector3(0.004,0.4,0.006),mt.white).rotation_degrees.x = -28
		"bath":
			var far: bool = not hp.has_way(cell,Vector2i(0,1))
			var tz: float = RW-0.46 if far else 0.46
			var inward := -1.0 if far else 1.0
			hp.bx(o+Vector3(0.96,2.0,tz+0.40*inward),Vector3(1.75,0.03,0.03),mt.metal)
			for i in 9: hp.bx(o+Vector3(0.16+i*0.07,1.32,tz+0.40*inward+(0.018 if i%2 == 0 else -0.018)),Vector3(0.075,1.32,0.02),mt.duvet)
			hp.cyl(o+Vector3(1.7,0.72,tz),0.025,0.2,mt.metal)
			# Toilet, basin, mirror, towels.
			hp.cyl(o+Vector3(RW-0.52,0.2,0.72),0.16,0.4,mt.enamel,Vector3.ZERO,0.2)
			hp.bx(o+Vector3(RW-0.54,0.42,0.72),Vector3(0.44,0.03,0.36),mt.white)
			hp.solid(o+Vector3(RW-0.22,0.62,0.72),Vector3(0.2,0.5,0.44),mt.enamel)
			hp.blocker(o+Vector3(RW-0.5,0.2,0.72),Vector3(0.42,0.4,0.36))
			hp.bx(o+Vector3(RW-0.10,1.52,RW-0.6),Vector3(0.03,0.7,0.6),hp.flat("5d6d72"))
			hp.cyl(o+Vector3(RW-0.2,0.94,RW-0.6),0.014,0.18,mt.metal)
			hp.bx(o+Vector3(RW-1.0,1.1,RW-0.10),Vector3(0.6,0.03,0.05),mt.metal)
			hp.bx(o+Vector3(RW-1.0,0.86,RW-0.13),Vector3(0.42,0.46,0.03),mt.towel)
			hp.bx(o+Vector3(1.0,0.012,tz+0.85*inward),Vector3(0.8,0.02,0.45),mt.towel)
		"pantry":
			# Sacks, crates, brooms, and a shelf of jars nobody labelled.
			for i in 3:
				var sack: MeshInstance3D = hp.cyl(o+Vector3(0.42+i*0.36,0.21+(0.0 if i < 2 else 0.0),RW-0.36),0.19,0.42,hp.flat(["a08a62","94805a","ab9670"][i]),Vector3.ZERO,0.13)
				sack.rotation_degrees.z = rng.randf_range(-6,6)
			hp.blocker(o+Vector3(0.78,0.2,RW-0.36),Vector3(1.1,0.4,0.4))
			for i in 2: hp.bx(o+Vector3(1.40,0.7,RW-0.12-i*0.02),Vector3(0.03,1.4,0.03),mt.wood).rotation_degrees.z = 4+i*5
			hp.bx(o+Vector3(0.72,1.62,RW-0.2),Vector3(1.1,0.03,0.24),mt.wood)
			for i in 7:
				var jar := hp.flat(["6f7f4a","8a5a34","a08a4a","7a3f34","5c6a5a","94805a","6a4a5a"][i]) as Material
				hp.cyl(o+Vector3(0.27+i*0.15,1.71,RW-0.2),0.05,0.14,jar)
				hp.cyl(o+Vector3(0.27+i*0.15,1.79,RW-0.2),0.048,0.02,mt.metal)
		"hall":
			# Coats, shoes, an umbrella.
			for i in 3: hp.bx(o+Vector3(RW-0.18,1.22,RW-0.32-i*0.26),Vector3(0.14,0.72,0.2),[mt.armchair,mt.blue,mt.trim][i])
			for i in 3:
				for d in [-0.055,0.055]: hp.bx(o+Vector3(0.28,0.04,0.45+i*0.3+d),Vector3(0.26,0.08,0.09),[mt.black,mt.wood,mt.red][i]).rotation_degrees.y = rng.randf_range(-14,14)
			hp.bx(o+Vector3(0.10,1.5,0.72),Vector3(0.03,0.8,0.5),mt.wood)
			hp.bx(o+Vector3(0.12,1.5,0.72),Vector3(0.01,0.7,0.42),hp.flat("5b686c"))

# ---------------------------------------------------------------- who lived here

static func story(hp, which: String) -> void:
	var mt: Dictionary = hp.mats
	var rng: RandomNumberGenerator = hp.rng
	var hall: Vector3 = hp.cell_origin(hp.entry)
	var first := func(kinds: Array):
		for k in kinds:
			for cell in hp.rooms:
				if hp.rooms[cell] == k: return hp.cell_origin(cell)
		return hall
	var bed: Vector3 = first.call(["bedroom"])
	var kitchen: Vector3 = first.call(["kitchen"])
	var sit: Vector3 = first.call(["living","kitchen"])
	match which:
		"packed":
			# They were on their way out, and left without the bags.
			for i in 3:
				var bag: MeshInstance3D = hp.bx(hall+Vector3(0.95+0.42*(i%2),0.21+0.3*(i/2),0.42),Vector3(0.36,0.42,0.18),[mt.armchair,mt.trim,mt.blue][i])
				bag.rotation_degrees = Vector3(0,rng.randf_range(-12,12),0 if i < 2 else 90)
				hp.bx(hall+Vector3(0.95+0.42*(i%2),0.44,0.42),Vector3(0.14,0.03,0.04),mt.black)
			hp.blocker(hall+Vector3(1.1,0.25,0.42),Vector3(0.8,0.5,0.3))
			note(hp,"Waited till noon.\nTook the truck.\nCome north. Love, M.",hall+Vector3(RW-1.0,1.45,RW-0.09),180.0)
		"boarded":
			# Planks over the windows, and it did not help.
			for w in hp.panes:
				var side: Vector3 = Vector3(1,0,0) if absf(w[1].z) > 0.5 else Vector3(0,0,1)
				for i in 3:
					var plank: MeshInstance3D = hp.bx(w[0]+w[1]*0.17+Vector3(0,0.34-i*0.33,0),side*1.6+Vector3(0,0.17,0)+w[1].abs()*0.03,mt.wood)
					if side.x > 0.5: plank.rotation_degrees.z = rng.randf_range(-7,7)
					else: plank.rotation_degrees.x = rng.randf_range(-7,7)
			hp.bx(sit+Vector3(2.1,0.09,3.0),Vector3(0.9,0.16,1.7),mt.white)
			hp.bx(sit+Vector3(2.1,0.19,2.8),Vector3(0.94,0.05,1.2),mt.duvet)
			words(hp,"THEY COME\nFROM INSIDE",hall+Vector3(3.3,1.85,RW-0.085),180.0,0.0042,"5a1c16",2.0)
		"family":
			for i in 4:
				var art: MeshInstance3D = hp.bx(kitchen+Vector3(RW-0.86+(0.0),0.95+0.24*(i%3),RW-0.62+0.2*(i%2)),Vector3(0.008,0.2,0.16),mt.white)
				art.rotation_degrees.x = rng.randf_range(-9,9)
				hp.bx(art.position+Vector3(-0.006,0.01,0),Vector3(0.004,0.09,0.08),[mt.red,mt.blue,mt.green,hp.flat("d8b13a")][i]).rotation_degrees.x = rng.randf_range(-40,40)
			for i in 9:
				var brick: MeshInstance3D = hp.bx(sit+Vector3(rng.randf_range(1.6,2.7),0.03,rng.randf_range(1.6,2.6)),Vector3.ONE*0.06,[mt.red,mt.blue,mt.green,hp.flat("d8b13a")][i%4])
				brick.rotation.y = rng.randf()*TAU
			# How tall they got.
			for i in 5: hp.bx(hall+Vector3(1.50,0.82+i*0.13,RW-0.085),Vector3(0.14,0.008,0.004),mt.black)
			words(hp,"Joey 9\n\nJoey 8\n\nJoey 7",hall+Vector3(1.27,1.18,RW-0.085),180.0,0.0011,"3a302a")
		"sick":
			hp.cyl(bed+Vector3(2.35,0.14,1.55),0.15,0.28,mt.blue,Vector3.ZERO,0.18)
			for i in 6: hp.cyl(bed+Vector3(RW-0.42+0.05*(i%3),0.955,0.4+0.09*i),0.022,0.08,hp.flat("b8763a"))
			for i in 4: hp.bx(bed+Vector3(rng.randf_range(1.6,2.9),0.01,rng.randf_range(1.7,2.5)),Vector3(0.24,0.012,0.2),mt.white).rotation.y = rng.randf()*TAU
			hp.bx(bed+Vector3(1.4,0.664,3.42 if not hp.has_way(Vector2i(int(bed.x/RW),int(bed.z/RW)),Vector2i(0,1)) else 0.78),Vector3(0.5,0.008,0.4),hp.flat("5e2a22"))
			note(hp,"Temp 40.1 at two.\nHe knew my name.\nTemp 38 at six.\nHe did not.",bed+Vector3(3.0,1.5,RW-0.09),180.0,-3.0)
		"squat":
			# Somebody else slept here after them.
			for i in 2:
				var roll: MeshInstance3D = hp.bx(sit+Vector3(1.9+i*0.75,0.05,2.45),Vector3(0.62,0.09,1.5),[mt.green,mt.armchair][i])
				roll.rotation_degrees.y = rng.randf_range(-9,9)
			hp.cyl(sit+Vector3(2.3,0.06,1.5),0.1,0.1,mt.metal)
			for i in 6: hp.cyl(sit+Vector3(2.7+0.12*(i%3),0.055,1.35+0.13*(i/3)),0.04,0.11,mt.metal,Vector3(0 if i%2 else 90,i*40,0))
			words(hp,"GONE NORTH\nDON'T FOLLOW",sit+Vector3(3.1,1.95,RW-0.085),180.0,0.0040,"b4552a",-3.0)
		"hunter":
			var head := Node3D.new()
			head.position = sit+Vector3(3.05,1.95,RW-0.12)
			head.rotation_degrees.y = 180.0
			hp.root.add_child(head)
			hp.bx(Vector3(0,0,0),Vector3(0.36,0.46,0.04),mt.wood,head)
			hp.bx(Vector3(0,0.02,0.14),Vector3(0.15,0.17,0.24),hp.flat("6d5136"),head)
			hp.bx(Vector3(0,-0.03,0.30),Vector3(0.10,0.10,0.16),hp.flat("7c6146"),head)
			for s in [-1,1]:
				hp.bx(Vector3(s*0.07,0.02,0.24),Vector3(0.02,0.025,0.02),mt.black,head)
				hp.bx(Vector3(s*0.13,0.08,0.10),Vector3(0.12,0.05,0.03),hp.flat("6d5136"),head)
				for t in [[0.10,0.20,0.26,28.0],[0.19,0.30,0.18,-6.0],[0.21,0.22,0.16,62.0]]:
					hp.bx(Vector3(s*t[0],t[1],0.08),Vector3(0.022,t[2],0.022),hp.flat("c9b890"),head).rotation_degrees.z = -s*t[3]
			# The gun cabinet stands open, and empty.
			hp.solid(hall+Vector3(1.05,0.85,RW-0.22),Vector3(0.62,1.7,0.3),mt.wood)
			hp.bx(hall+Vector3(1.05,0.9,RW-0.375),Vector3(0.5,1.46,0.01),mt.black)
			for i in 3: hp.bx(hall+Vector3(0.9+i*0.15,0.5,RW-0.385),Vector3(0.05,0.03,0.02),mt.trim)
			note(hp,"Buck, 8 pt.\nRidge road, Oct 14.\nCal shot it. I cried.",sit+Vector3(3.05,1.48,RW-0.09),180.0,2.0)

# ---------------------------------------------------------------- your own house

static func home(hp) -> void:
	var mt: Dictionary = hp.mats
	# The wall of photos in the hall. Two boys, then one.
	var spots := [Vector2(1.72,0.92),Vector2(1.36,0.86),Vector2(1.60,0.46),Vector2(1.94,0.52)]
	for i in 4:
		var p := Vector3(4.555,spots[i].x,spots[i].y)
		hp.bx(p,Vector3(0.02,0.27,0.33),mt.wood)
		hp.bx(p+Vector3(0.012,0,0),Vector3(0.006,0.21,0.27),hp.flat(["8fa3a0","a39a80","7f8f78","9a8f86"][i]))
		hp.bx(p+Vector3(0.016,-0.07,0),Vector3(0.004,0.07,0.27),hp.flat(["5c6b48","7a6a48","4c5a42","5a5048"][i]))
		for k in (2 if i < 3 else 1):
			var z := (k*2-1)*0.055 if i < 3 else 0.0
			hp.bx(p+Vector3(0.018,-0.045+0.012*k,z),Vector3(0.004,0.09,0.055),[mt.blue,mt.red][(k+i)%2])
			hp.bx(p+Vector3(0.019,0.022+0.012*k,z),Vector3(0.004,0.045,0.04),hp.flat("c49a78"))
			hp.bx(p+Vector3(0.020,0.043+0.012*k,z),Vector3(0.004,0.018,0.046),hp.flat("4a3020"))
	# How tall you two were, on the kitchen door frame.
	for one in [["Cal 12",1.52],["me 12",1.47],["Cal 10",1.36],["me 9",1.22],["Cal 7",1.10]]:
		hp.bx(Vector3(7.426,one[1],1.44),Vector3(0.004,0.007,0.12),mt.black)
		words(hp,one[0],Vector3(7.424,one[1]+0.022,1.42),-90.0,0.0010,"3a302a")
	# The fridge door: a drawing, a list, a postcard.
	hp.bx(Vector3(11.25,1.52,4.62),Vector3(0.006,0.24,0.19),mt.white)
	hp.bx(Vector3(11.246,1.54,4.62),Vector3(0.004,0.08,0.10),mt.red)
	hp.bx(Vector3(11.246,1.49,4.60),Vector3(0.004,0.03,0.14),mt.green)
	hp.bx(Vector3(11.25,1.18,4.66),Vector3(0.006,0.22,0.17),hp.flat("e2d489"))
	words(hp,"milk\nbatteries\ncall Cal",Vector3(11.244,1.18,4.66),-90.0,0.0009,"3a302a",-2.0)
	hp.bx(Vector3(11.25,0.92,4.58),Vector3(0.006,0.12,0.18),hp.flat("6f94a6"))
	hp.bx(Vector3(11.246,0.90,4.58),Vector3(0.004,0.05,0.18),hp.flat("4a6a4c"))
	# Dinner for one: a plate, a glass, the lamp over the table.
	hp.cyl(Vector3(9.05,0.795,2.6),0.11,0.012,mt.white)
	hp.cyl(Vector3(9.05,0.806,2.6),0.06,0.012,hp.flat("8a5a34"))
	hp.cyl(Vector3(9.12,0.84,2.86),0.03,0.1,mt.glass)
	hp.bx(Vector3(9.05,0.795,2.42),Vector3(0.16,0.008,0.02),mt.metal)
	hp.cyl(Vector3(9.3,2.5,2.6),0.008,0.7,mt.black)
	hp.cyl(Vector3(9.3,2.12,2.6),0.2,0.16,mt.red,Vector3.ZERO,0.07)
	# The bedside lamp is on, and a book lies face down.
	lamp_glow(hp,Vector3(2.48,0.95,8.5),"ffc98a",0.55,3.0)
	var warm := StandardMaterial3D.new()
	warm.albedo_color = Color("ffd9a0")
	warm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	hp.cyl(Vector3(2.48,0.86,8.65),0.131,0.161,warm,Vector3.ZERO,0.081)
	hp.bx(Vector3(1.75,0.605,7.35),Vector3(0.2,0.025,0.15),mt.red).rotation_degrees = Vector3(0,24,0)
	# The bathroom: the little lamp over the mirror is always on.
	lamp_glow(hp,Vector3(6.7,1.95,6.7),"f2e2b8",0.75,3.6)
	hp.bx(Vector3(7.36,2.02,6.6),Vector3(0.06,0.07,0.42),warm)
	# Cal's things: the pennant, the cap on the bookshelf, the guitar he never fetched.
	for i in 6: hp.bx(Vector3(2.9+i*0.09,1.98,4.945),Vector3(0.09,0.26-i*0.042,0.012),mt.blue)
	words(hp,"CAL",Vector3(3.02,1.98,4.935),180.0,0.0022,"e6dcc0")
	var guitar := Node3D.new()
	guitar.position = Vector3(1.35,0,4.72)
	guitar.rotation_degrees = Vector3(12,0,-5)
	hp.root.add_child(guitar)
	for part in [[Vector3(0,0.24,0),0.19,mt.wood],[Vector3(0,0.50,0),0.145,mt.wood]]:
		var bodypart: MeshInstance3D = hp.cyl(Vector3.ZERO,part[1],0.09,part[2],Vector3(90,0,0))
		bodypart.reparent(guitar,false)
		bodypart.position = part[0]
		bodypart.rotation_degrees = Vector3(90,0,0)
	hp.bx(Vector3(0,0.36,-0.048),Vector3(0.11,0.11,0.004),mt.black,guitar)
	hp.bx(Vector3(0,0.86,-0.02),Vector3(0.05,0.62,0.03),mt.trim,guitar)
	hp.bx(Vector3(0,1.21,-0.02),Vector3(0.08,0.14,0.03),mt.black,guitar)
	hp.blocker(Vector3(1.35,0.4,4.72),Vector3(0.36,0.8,0.3))
	# A cup and yesterday's paper by the sofa.
	hp.cyl(Vector3(1.86,0.51,2.86),0.035,0.08,mt.cream)
	hp.bx(Vector3(2.14,0.472,2.72),Vector3(0.26,0.012,0.2),hp.flat("c9c3b2")).rotation_degrees.y = 14
	words(hp,"STAY HOME",Vector3(2.14,0.481,2.72),14.0,0.0009,"2b2620").rotation_degrees = Vector3(-90,104,0)
