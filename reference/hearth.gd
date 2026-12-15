extends RefCounted
# Small pixel textures are shared by all fires in one scene.
const SIZE := Vector2i(32,24)
const COLORS := ["71271d","bd4022","ec7029","ffac43","ffe18a"]
static var frames: Array[Texture2D] = []
static var camp_sheet: Texture2D

static func build() -> void:
	if not frames.is_empty(): return
	var sheet := Image.create(32*12,32,false,Image.FORMAT_RGBA8)
	sheet.fill(Color.TRANSPARENT)
	for frame in 12:
		var picture := Image.create(SIZE.x,SIZE.y,false,Image.FORMAT_RGBA8)
		picture.fill(Color("28191a"))
		var phase := frame * TAU / 12.0
		for i in 5:
			var base := 5 + i*5
			var height := roundi(9 + 3*sin(phase*2+i*1.7) + 6*sin(i*PI/4) + 2*cos(phase+i))
			for y in range(height):
				var t := float(y)/height
				var mid := base + roundi(t*(2.5*sin(phase+i+t*4) + 1.5*cos(phase*2+t*8)))
				var radius := 1 + floori(3.0*(1.0-t))
				for x in range(maxi(0,mid-radius),mini(SIZE.x,mid+radius+1)):
					var heat := 4.7 - 2.9*t - 1.7*absf(x-mid)/radius
					var color := Color(COLORS[clampi(int(heat),0,4)])
					var row := 20-y
					if color.g > picture.get_pixel(x,row).g:
						picture.set_pixel(x,row,color)
						sheet.set_pixel(frame*32+x,row+9,color)
		for y in range(19,24):
			for x in 32:
				var heat := sin(x*1.75+phase) + sin(y*1.3+x*0.44-phase)
				var coal := Color("371b18") if heat < 0.1 else Color("97321e")
				if heat > 1.35: coal = Color("ef7d2f")
				picture.set_pixel(x,y,coal)
		for x in [3,12,24]:
			var ember := Vector2i(x,2 + (x+12-frame)%12)
			picture.set_pixelv(ember,Color("ffb64a"))
		frames.append(ImageTexture.create_from_image(picture))
	camp_sheet = ImageTexture.create_from_image(sheet)
