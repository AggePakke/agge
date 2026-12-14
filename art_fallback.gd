extends RefCounted
# Still Here v51: simple stand-in pictures for art that hasn't been drawn yet
# (see the sprite list for Codex). As soon as a file with the same name lands
# in art/, the real picture is used instead.

static var cache := {}

static func make(name_value: String) -> Texture2D:
	if cache.has(name_value): return cache[name_value]
	var img: Image = null
	match name_value:
		"water_bottle_empty": img = bottle(false)
		"water_bottle_full": img = bottle(true)
	if img == null: return null
	var t := ImageTexture.create_from_image(img)
	cache[name_value] = t
	return t

# A dented 1 L plastic bottle, 20 x 55 px, drawn pixel by pixel.
static func bottle(full: bool) -> Image:
	var w := 20
	var hh := 55
	var img := Image.create(w,hh,false,Image.FORMAT_RGBA8)
	var plastic := Color(0.78,0.84,0.86,0.55)
	var edge := Color(0.55,0.62,0.66,0.9)
	var water := Color(0.52,0.66,0.72,0.85)
	var cap := Color("3d5a7a")
	var label := Color("a8442e")
	for y in hh:
		var half := 9.0
		if y < 5: half = 3.0
		elif y < 14: half = 3.0 + (y-5)*0.66
		for x in w:
			var dx := absf(x+0.5-w*0.5)
			if dx > half: continue
			var c := plastic
			if y < 5: c = cap
			elif full and y > 13: c = water
			if y >= 24 and y <= 33: c = label if x > 4 else label.darkened(0.3)
			if dx > half-1.0: c = edge
			if x == 7 and y > 15 and y < 50: c = c.lightened(0.35)
			if y == 40 and x > 9: c = c.darkened(0.25)
			img.set_pixel(x,y,c)
	return img
