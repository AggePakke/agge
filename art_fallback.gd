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
		"boat_outboard_motor", "boat_propeller", "boat_fuel_line", "boat_spark_plugs", "logbook_page", "hatchet", "crowbar": img = from_rows(SHAPES[name_value])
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

# v58: stand-ins for the boat parts and logbook pages on the rear shelf,
# until Codex' drawings are copied in. One letter per pixel.
const COLORS := {"o":Color("1b1410"),"r":Color("a8433a"),"R":Color("6b2824"),"s":Color("8f8a7e"),"S":Color("cfc8b6"),
	"k":Color("2a2622"),"y":Color("d8a93f"),"p":Color("e8dcc0"),"P":Color("b8a888"),"l":Color("6b5a44")}
const SHAPES := {
	"hatchet":[
		"..ooooo...",".osssSSo..",".osssSSSo.",".ossoSSSo.","..oolooSo.","...olo.oo.","...olo....","...olo....",
		"...olo....","...olo....","...olo....","...olo....","...okko...","....oo....",],
	"crowbar":[
		"....oo","...oro","..oro.","..oro.","..oro.","..oro.","..oro.","..oro.","..oro.","..oro.","..oro.","..oro.",
		"..oro.",".orro.","orRo..","oo....",],
	"boat_outboard_motor":[
		"..oooooo..",".orrrrrRo.",".orrrrrRo.",".orrSrrRo.",".oRRRRRRo.","..okkkko..","...okko...","...okko...",
		"...okko...","...okko...","...okko...","..okkkko..",".ossssSo..","..oooo....",],
	"boat_propeller":[
		"..oo......",".oSSo.....",".oSSSo..oo","..oSSSooSo","...oskksSo","...oskksSo","..oSSooSSo",".oSSo..oo.",".oSo......","..o.......",],
	"boat_fuel_line":[
		"...oooo.....","..okkkko....",".okko.okko..",".oko...oko..",".oko...okoo.",".okko.okkrro","..okkkkkoRro","...oooo..oo.",],
	"boat_spark_plugs":[
		"oooooooooo","oyyyyyyyyo","oySySySyyo","oyoyoyoyyo","oyyyyyyyyo","oyyPPPPyyo","oyyyyyyyyo","oooooooooo",],
	"logbook_page":[
		"oooooooo","oppppppo","opllllpo","oppppppo","oplllPpo","oppppppo","opllllpo","oppppppo","oplllppo","oppppPPo","oooooooo",],
}

static func from_rows(rows: Array) -> Image:
	var w: int = str(rows[0]).length()
	var img := Image.create(w,rows.size(),false,Image.FORMAT_RGBA8)
	for y in rows.size():
		var row := str(rows[y])
		for x in mini(w,row.length()):
			var c := row[x]
			if COLORS.has(c): img.set_pixel(x,y,COLORS[c])
	return img
