extends RefCounted
# Small pixel textures generated in code for cabin surfaces (v21).

static func _c(hex: String) -> Color:
	return Color(hex)

static func _noise(x: int, y: int, seed_value: int) -> float:
	var n := int(x*374761393 + y*668265263 + seed_value*1442695041)
	n = (n ^ (n >> 13)) * 1274126177
	return float((n ^ (n >> 16)) & 1023) / 1023.0

# Runner rug: dark border, muted field, cream lozenges, fringe at both ends.
static func rug(w: int = 28, hgt: int = 120) -> Image:
	var img := Image.create(w,hgt,false,Image.FORMAT_RGBA8)
	var border := _c("6e2f27")
	var border2 := _c("a3563a")
	var field := _c("3f5a5c")
	var field2 := _c("4c6b69")
	var motif := _c("d8c59a")
	var motif2 := _c("b9864f")
	for y in hgt:
		for x in w:
			var col := field if ((x+y)/2)%2 == 0 else field2
			var fx := x - w/2
			var fy := (y - 6) % 22 - 11
			var d := absi(fx) + absi(fy)
			if d == 7 or d == 6: col = motif
			elif d <= 2: col = motif2
			elif d == 4: col = field.darkened(0.25)
			if x < 3 or x >= w-3 or y < 6 or y >= hgt-6: col = border
			if x == 1 or x == w-2: col = border2
			if (y == 3 or y == hgt-4) and x > 1 and x < w-2: col = border2
			if y < 2 or y >= hgt-2:
				col = motif if x%2 == 0 else Color(0,0,0,0)
			var n := _noise(x,y,3)*0.08-0.04
			if col.a > 0: col = Color(clampf(col.r+n,0,1),clampf(col.g+n,0,1),clampf(col.b+n,0,1))
			img.set_pixel(x,y,col)
	return img

# Worktop laminate: sage green with darker and lighter speckles.
static func counter(size: int = 32) -> Image:
	var img := Image.create(size,size,false,Image.FORMAT_RGB8)
	var base := _c("587266")
	for y in size:
		for x in size:
			var n := _noise(x,y,7)
			var col := base.lightened(0.04) if (x/4+y/4)%2 == 0 else base
			if n > 0.975: col = base.lightened(0.22)
			elif n < 0.05: col = base.darkened(0.25)
			elif n < 0.14: col = base.darkened(0.10)
			img.set_pixel(x,y,col)
	return img

# Ceiling: pale tongue-and-groove planks with seams and a few knots.
static func ceiling(size: int = 64) -> Image:
	var img := Image.create(size,size,false,Image.FORMAT_RGB8)
	var base := _c("9d8c6f")
	for y in size:
		for x in size:
			var plank := x / 8
			var col := base.darkened(0.03*float(plank%3))
			var grain := _noise(plank,y/3,11)*0.06
			col = col.darkened(grain)
			if x % 8 == 0: col = _c("6f6250")
			elif x % 8 == 1: col = base.lightened(0.05)
			var knot := _noise(plank,y/9,5)
			if knot > 0.96 and x%8 > 3 and x%8 < 7: col = _c("8a7656")
			img.set_pixel(x,y,col)
	return img

# Soft round glow for the lamp.
static func glow(size: int = 32) -> Image:
	var img := Image.create(size,size,false,Image.FORMAT_RGBA8)
	var c := Vector2(size,size)*0.5-Vector2(0.5,0.5)
	for y in size:
		for x in size:
			var d := Vector2(x,y).distance_to(c)/(size*0.5)
			var a := clampf(1.0-d,0,1)
			a = floorf(a*a*5.0)/5.0
			img.set_pixel(x,y,Color(1.0,0.82,0.55,a*0.55))
	return img

# Glass with a light streak and dust, mostly transparent.
static func glass(w: int = 48, hgt: int = 24) -> Image:
	# v38: drawn at the same texel size as the rest of the cabin (about 6 mm),
	# so the glints are fine diagonal lines, not big blocks.
	var img := Image.create(w,hgt,false,Image.FORMAT_RGBA8)
	var k := float(w)/48.0
	for y in hgt:
		for x in w:
			var a := 0.08
			var col := Color(0.78,0.86,0.88)
			var d := (float(x) - float(y)*2.0)/k
			if absf(d - 10.0) < 1.0: a = 0.24
			elif absf(d - 16.0) < 0.5: a = 0.16
			if y >= hgt - int(2*k): a += 0.08
			if _noise(x,y,9) > 0.985: a += 0.12
			img.set_pixel(x,y,Color(col.r,col.g,col.b,a))
	return img

static func saturate(img: Image, amount: float, light: float) -> Image:
	for y in img.get_height():
		for x in img.get_width():
			var c := img.get_pixel(x,y)
			var l := c.get_luminance()
			var r := clampf((l + (c.r-l)*amount)*light,0,1)
			var g := clampf((l + (c.g-l)*amount)*light,0,1)
			var b := clampf((l + (c.b-l)*amount)*light,0,1)
			img.set_pixel(x,y,Color(r,g,b,c.a))
	return img

static func material(img: Image, triplanar: bool, scale: float = 1.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = ImageTexture.create_from_image(img)
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	m.roughness = 0.95
	if triplanar:
		m.uv1_triplanar = true
		m.uv1_world_triplanar = true
		m.uv1_scale = Vector3.ONE*scale
	return m

# Dashboard vinyl: near-black brown with a fine grain.
static func vinyl(size: int = 32, hex: String = "2f2723") -> Image:
	var img := Image.create(size,size,false,Image.FORMAT_RGB8)
	var base := _c(hex)
	for y in size:
		for x in size:
			var n := _noise(x,y,21)
			var col := base
			if n > 0.92: col = base.lightened(0.04)
			elif n < 0.08: col = base.darkened(0.07)
			img.set_pixel(x,y,col)
	return img

# Upholstery: calm mustard wool, only a faint weave.
static func upholstery(size: int = 32, hex: String = "a37a34") -> Image:
	var img := Image.create(size,size,false,Image.FORMAT_RGB8)
	var base := _c(hex)
	for y in size:
		for x in size:
			var col := base.darkened(_noise(x,y,13)*0.05)
			if (x+y) % 2 == 0: col = col.lightened(0.015)
			img.set_pixel(x,y,col)
	return img

# ---- House textures (v25) ----

# Wallpaper: two-tone stripes with a small repeating motif.
static func wallpaper(a: String, b: String, motif: String, size: int = 32) -> Image:
	var img := Image.create(size,size,false,Image.FORMAT_RGB8)
	for y in size:
		for x in size:
			var col := _c(a) if (x/4)%2 == 0 else _c(b)
			var mx := x % 16 - 8
			var my := y % 16 - 8
			if (x/16 + y/16) % 2 == 0 and absi(mx)+absi(my) <= 2: col = _c(motif)
			col = col.darkened(_noise(x,y,31)*0.05)
			img.set_pixel(x,y,col)
	return img

# Vertical boards with dark seams, for outside walls and panelling.
static func boards(hex: String, size: int = 32) -> Image:
	var img := Image.create(size,size,false,Image.FORMAT_RGB8)
	var base := _c(hex)
	for y in size:
		for x in size:
			var col := base.darkened(_noise(x/8,y/6,7)*0.10)
			if x % 8 == 0: col = base.darkened(0.42)
			elif x % 8 == 1: col = base.lightened(0.05)
			col = col.darkened(_noise(x,y,9)*0.05)
			img.set_pixel(x,y,col)
	return img

# Square floor or wall tiles with grout.
static func tiles(a: String, b: String, grout: String, size: int = 32) -> Image:
	var img := Image.create(size,size,false,Image.FORMAT_RGB8)
	for y in size:
		for x in size:
			var col := _c(a) if ((x/8)+(y/8))%2 == 0 else _c(b)
			if x % 8 == 0 or y % 8 == 0: col = _c(grout)
			col = col.darkened(_noise(x,y,17)*0.05)
			img.set_pixel(x,y,col)
	return img

# Wet gravel for the driveway.
static func gravel(size: int = 32) -> Image:
	var img := Image.create(size,size,false,Image.FORMAT_RGB8)
	var base := _c("5f5a52")
	for y in size:
		for x in size:
			var n := _noise(x,y,23)
			var col := base
			if n > 0.8: col = _c("8a8273")
			elif n > 0.6: col = _c("6f685d")
			elif n < 0.12: col = _c("3b3833")
			img.set_pixel(x,y,col)
	return img

# Rough meadow grass.
static func grass(size: int = 32) -> Image:
	var img := Image.create(size,size,false,Image.FORMAT_RGB8)
	var base := _c("4b5a36")
	for y in size:
		for x in size:
			var n := _noise(x,y,41)
			var col := base
			if n > 0.78: col = _c("6b7a45")
			elif n > 0.55: col = _c("56653c")
			elif n < 0.1: col = _c("7d7346")
			img.set_pixel(x,y,col)
	return img

# Upholstery weave in any colour: fine diagonal twill.
static func weave(hex: String, size: int = 32) -> Image:
	var img := Image.create(size,size,false,Image.FORMAT_RGB8)
	var base := _c(hex)
	for y in size:
		for x in size:
			var col := base
			if (x+y) % 4 == 0: col = base.darkened(0.12)
			elif (x+y) % 4 == 2: col = base.lightened(0.05)
			col = col.darkened(_noise(x,y,51)*0.06)
			img.set_pixel(x,y,col)
	return img

# Poured concrete with stains.
static func concrete(size: int = 32) -> Image:
	var img := Image.create(size,size,false,Image.FORMAT_RGB8)
	var base := _c("8a877f")
	for y in size:
		for x in size:
			var col := base.darkened(_noise(x/4,y/4,61)*0.10+_noise(x,y,62)*0.06)
			if _noise(x/6,y/6,63) > 0.9: col = col.darkened(0.12)
			img.set_pixel(x,y,col)
	return img

# Roof: overlapping rows of dark tiles.
static func roof(size: int = 32) -> Image:
	var img := Image.create(size,size,false,Image.FORMAT_RGB8)
	var base := _c("3b3532")
	for y in size:
		for x in size:
			var col := base.darkened(_noise((x+(y/8)*4)/8,y/8,71)*0.18)
			if y % 8 == 7: col = _c("1f1c1b")
			elif y % 8 == 0: col = col.lightened(0.08)
			if (x+(y/8)*4) % 8 == 0: col = col.darkened(0.25)
			img.set_pixel(x,y,col)
	return img

# Pegboard: brown board with a grid of holes.
static func pegboard(size: int = 32) -> Image:
	var img := Image.create(size,size,false,Image.FORMAT_RGB8)
	var base := _c("9b7a55")
	for y in size:
		for x in size:
			var col := base.darkened(_noise(x,y,81)*0.05)
			if x % 4 == 2 and y % 4 == 2: col = _c("2a221b")
			img.set_pixel(x,y,col)
	return img

# Picket fence strip with see-through gaps (use alpha scissor).
static func pickets(hex: String = "d9d2bf", w: int = 32, hgt: int = 32) -> Image:
	var img := Image.create(w,hgt,false,Image.FORMAT_RGBA8)
	var base := _c(hex)
	for y in hgt:
		for x in w:
			var col := Color(0,0,0,0)
			var px := x % 8
			if px >= 1 and px <= 5:
				var top := 3 if px == 3 else (2 if px == 2 or px == 4 else 4)
				if y >= top: col = base.darkened(_noise(x,y,91)*0.10 + (0.12 if px == 5 else 0.0))
			if y >= 10 and y <= 12: col = base.darkened(0.18)
			if y >= 24 and y <= 26: col = base.darkened(0.18)
			img.set_pixel(x,y,col)
	return img

# Clipped hedge.
static func hedge(size: int = 32) -> Image:
	var img := Image.create(size,size,false,Image.FORMAT_RGB8)
	for y in size:
		for x in size:
			var n := _noise(x,y,101)
			var col := _c("344526")
			if n > 0.75: col = _c("4f6436")
			elif n > 0.5: col = _c("3e522c")
			elif n < 0.12: col = _c("1f2b17")
			img.set_pixel(x,y,col)
	return img

# Old asphalt.
static func asphalt(size: int = 32) -> Image:
	var img := Image.create(size,size,false,Image.FORMAT_RGB8)
	var base := _c("3d3d3b")
	for y in size:
		for x in size:
			var n := _noise(x,y,111)
			var col := base
			if n > 0.85: col = _c("55544f")
			elif n < 0.1: col = _c("2b2b2a")
			img.set_pixel(x,y,col)
	return img

# Floor planks: long boards with staggered ends, grain and a few knots.
static func planks(hex: String, size: int = 64) -> Image:
	var img := Image.create(size,size,false,Image.FORMAT_RGB8)
	var base := _c(hex)
	var rows := 8
	var bh := size/rows
	for y in size:
		var row := y/bh
		var offset := int(_noise(row,3,121)*size)
		var tone := (_noise(row,7,122)-0.5)*0.16
		for x in size:
			var xx := (x+offset) % size
			var col := base.lightened(tone) if tone > 0 else base.darkened(-tone)
			col = col.darkened(_noise(xx/3,y,123)*0.07)
			if (y+xx/9) % 5 == 0: col = col.darkened(0.05)
			if y % bh == 0: col = base.darkened(0.42)
			elif xx == 0 or xx == size/2: col = base.darkened(0.35)
			if _noise(xx/2,y/2,124) > 0.985: col = base.darkened(0.3)
			img.set_pixel(x,y,col)
	return img

# Painted wood or metal: a flat colour with faint brush streaks and wear.
static func paint(hex: String, size: int = 32) -> Image:
	var img := Image.create(size,size,false,Image.FORMAT_RGB8)
	var base := _c(hex)
	for y in size:
		for x in size:
			var col := base.darkened(_noise(x,y/6,131)*0.05+_noise(x/5,y/5,132)*0.04)
			if _noise(x,y,133) > 0.97: col = base.lightened(0.06)
			img.set_pixel(x,y,col)
	return img
