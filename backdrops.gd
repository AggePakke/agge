extends RefCounted
# Still Here v67 (Agge: "the mountains in the background aren't good enough").
# Distant scenery as pixel-art plates, painted in code from layered ridges:
# far peaks with snow and lit/shaded faces, a hazier middle range, and a
# forested foothill line of little spruce tops. Each layer fades toward the
# fog colour, so depth reads without any 3D geometry. Same seed, same plate.

const W := 1280
const H := 200

static func make(kind: String, seed_value: int) -> ImageTexture:
	var img := Image.create(W,H,false,Image.FORMAT_RGBA8)
	img.fill(Color(0,0,0,0))
	var fog := Color("8a979b")
	match kind:
		"mountains":
			peaks(img,seed_value,0.02,0.55,Color("6f7f8f"),Color("dfe6ea"),fog,0.62,0.16)
			peaks(img,seed_value+7,0.36,0.28,Color("55646e"),Color("c9d3d8"),fog,0.40,0.08)
			forest_line(img,seed_value+13,0.66,0.08,Color("33433c"),fog,0.25)
			forest_line(img,seed_value+21,0.78,0.06,Color("26332d"),fog,0.0)
		"lake":
			peaks(img,seed_value,0.30,0.30,Color("7a8894"),Color("d4dce0"),fog,0.70,0.10)
			forest_line(img,seed_value+3,0.58,0.12,Color("3d4c46"),fog,0.35)
			forest_line(img,seed_value+9,0.72,0.08,Color("2b3832"),fog,0.10)
		"house":
			hills(img,seed_value,0.42,0.14,Color("74807a"),fog,0.6)
			forest_line(img,seed_value+5,0.60,0.10,Color("3e4b43"),fog,0.35)
			forest_line(img,seed_value+11,0.76,0.06,Color("2c3830"),fog,0.05)
		"roadside":
			peaks(img,seed_value,0.34,0.24,Color("7d8a92"),Color("ccd4d8"),fog,0.75,0.06)
			hills(img,seed_value+2,0.50,0.12,Color("66746c"),fog,0.55)
			forest_line(img,seed_value+7,0.70,0.09,Color("33413a"),fog,0.18)
		_:
			forest_line(img,seed_value,0.30,0.16,Color("51605c"),fog,0.55)
			forest_line(img,seed_value+4,0.48,0.14,Color("3c4a44"),fog,0.35)
			forest_line(img,seed_value+8,0.66,0.12,Color("2b3731"),fog,0.12)
	return ImageTexture.create_from_image(img)

# 4x4 ordered dither: two tones mix in a fixed pattern, like hand pixel art.
const BAYER := [0,8,2,10,12,4,14,6,3,11,1,9,15,7,13,5]
static func dither(a: Color, b: Color, t: float, x: int, y: int) -> Color:
	# Banded, not noisy: three flat steps read as pixel art at any distance.
	var step := floorf(clampf(t,0,1)*3.0)/3.0
	return a.lerp(b,step)

static func noise(seed_value: int, freq: float, ridged: bool) -> FastNoiseLite:
	var n := FastNoiseLite.new()
	n.seed = seed_value
	n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n.frequency = freq
	n.fractal_octaves = 3 if ridged else 4
	n.fractal_type = FastNoiseLite.FRACTAL_RIDGED if ridged else FastNoiseLite.FRACTAL_FBM
	return n

# A mountain range. top = highest peak (fraction of H), amp = how tall the
# range is. Light comes from the left: faces that climb to the right are lit.
static func peaks(img: Image, seed_value: int, top: float, amp: float, rock: Color, snow: Color, fog: Color, haze: float, snow_depth: float) -> void:
	var n := noise(seed_value,0.0028,true)
	var detail := noise(seed_value+99,0.03,false)
	var env_n := noise(seed_value+51,0.0012,false)
	var line := PackedFloat32Array()
	line.resize(W+1)
	for x in W+1:
		var r := (n.get_noise_1d(x) + 1.0)*0.5           # ridged: sharp crests
		# A slow envelope: a few great peaks, lower saddles between them.
		var env := 0.5 + 0.5*(env_n.get_noise_1d(x) + 1.0)*0.5
		line[x] = H*(top + amp*(1.0 - r*env)) + detail.get_noise_1d(x*1.0)*3.0
	var lit := rock.lerp(Color("aab4bc"),0.35)
	var dark := rock.darkened(0.25)
	var snow_dark := snow.darkened(0.22).lerp(Color("8fa0b4"),0.3)
	var snow_line := H*(top + amp*snow_depth*2.2)
	for x in W:
		var y0 := int(line[x])
		var slope := line[mini(x+3,W)] - line[maxi(x-3,0)]
		for y in range(maxi(y0,0),H):
			var depth := (y - line[x])/(H*amp + 1.0)
			# Broad faces: compare the ridge a little way to each side, wider
			# the further down the slope, so light falls in planes, not stripes.
			var d := 4 + int(depth*45.0)
			var ridge := clampi(x + int(depth*22.0 + detail.get_noise_2d(x,y)*depth*24.0),0,W)
			var face := line[mini(ridge+d,W)] - line[maxi(ridge-d,0)]
			var c := rock
			if face < -2.0: c = lit
			elif face > 2.0: c = dark
			# Rock bands and patches, low contrast.
			var g := detail.get_noise_2d(x*0.8 + y*0.6,y*1.4)
			if g > 0.3: c = c.darkened(0.1)
			# Snow on the upper slopes, breaking into patches lower down.
			var soft_line := snow_line + 10.0 + detail.get_noise_1d(x*1.0)*18.0 - g*12.0
			if y < soft_line and (depth < snow_depth or g > 0.15 and depth < snow_depth*1.8):
				c = snow if face <= 1.0 else snow_dark
			# Haze toward the foot of the range.
			var hz := clampf(depth*1.6,0,1)*haze
			img.set_pixel(x,y,dither(c,c.lerp(fog,0.45),hz,x,y) if hz > 0.05 else c)

# Low rolling hills (farmland).
static func hills(img: Image, seed_value: int, top: float, amp: float, col: Color, fog: Color, haze: float) -> void:
	var n := noise(seed_value,0.004,false)
	for x in W:
		var y0 := int(H*(top + amp*(0.5 + n.get_noise_1d(x)*0.9)))
		for y in range(maxi(y0,0),H):
			var t := clampf((y - y0)/(H*0.25),0,1)*haze
			var c := col.lerp(fog,0.2)
			if y - y0 < 2: c = col.lightened(0.1)
			img.set_pixel(x,y,dither(c,c.lerp(fog,0.5),t,x,y))

# A wooded ridge whose top edge is a row of spruce tips.
static func forest_line(img: Image, seed_value: int, top: float, amp: float, col: Color, fog: Color, haze: float) -> void:
	var n := noise(seed_value,0.008,false)
	var r := RandomNumberGenerator.new()
	r.seed = seed_value
	var grain := noise(seed_value + 73,0.055,false)
	var ground := PackedFloat32Array()
	ground.resize(W)
	for x in W: ground[x] = H*(top + amp*(0.5 + n.get_noise_1d(x)*0.8))
	var tips := PackedFloat32Array()
	tips.resize(W)
	for x in W: tips[x] = ground[x]
	var x := 0
	while x < W:
		var tree_h := r.randf_range(5.0,13.0)*(0.6 + (1.0-top))
		var half := maxf(2.0,tree_h*0.32)
		var cx := x
		for dx in range(-int(half),int(half)+1):
			var px := cx + dx
			if px < 0 or px >= W: continue
			var y := ground[cx] - tree_h*(1.0 - absf(dx)/(half+0.5))
			tips[px] = minf(tips[px],y)
		x += r.randi_range(2,5)
	var lit := col.lightened(0.12)
	for px in W:
		var y0 := int(tips[px])
		var edge_lit := px > 0 and tips[px-1] > tips[px] + 0.6
		for y in range(maxi(y0,0),H):
			var t := clampf((y - ground[px])/(H*0.22),0,1)*0.5 + haze*0.5
			var c := lit if edge_lit and y - y0 < 3 else col
			if y - y0 > 3:
				var patch := grain.get_noise_2d(px*1.8,y*0.68)
				if patch > 0.22: c = col.lightened(0.045)
				elif patch < -0.22: c = col.darkened(0.15)
			img.set_pixel(px,y,dither(c,c.lerp(fog,0.5),t,px,y) if t > 0.05 else c)
