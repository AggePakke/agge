extends RefCounted
# Small costume plates on the native pixel grid, before wounds are painted.
var cache:Dictionary={}
var lids:Dictionary={}
var im:Image
const EYES={"asha":[43,19,-3],"bent":[46,21,3],"sofie":[44,16,-4],"karsten":[49,16,2],"jun":[46,18,4],"mira":[42,19,-2],"henning":[55,16,3],"inger":[44,18,-3]}
func bar(x:int,y:int,w:int,h:int,c:String):
	im.fill_rect(Rect2i(x,y,w,h),Color(c))
func line(x:int,y:int,u:int,v:int,c:String,w:=1):
	var n:=maxi(1,maxi(abs(x-u),abs(y-v)))
	for i in n+1:
		var t:=float(i)/n
		bar(roundi(lerpf(x,u,t)),roundi(lerpf(y,v,t)),w,w,c)
func glasses(x:int,y:int,rim:String):
	for a in [x-10,x+1]:
		bar(a,y-2,9,1,rim)
		bar(a,y-1,1,4,rim)
		bar(a+8,y-1,1,4,rim)
		bar(a+1,y+3,7,1,rim)
		bar(a+1,y-1,2,1,"cabd92")
		bar(a+2,y,1,1,"927d5e")
	bar(x-1,y,2,1,rim)
func dress(tex:Texture2D,id:String)->Texture2D:
	if not EYES.has(id) or tex==null: return tex
	if cache.has(id): return cache[id]
	im=tex.get_image().duplicate()
	if im.is_compressed(): im.decompress()
	im.convert(Image.FORMAT_RGBA8)
	var f:Array=EYES[id]
	var x:int=f[0]
	var y:int=f[1]
	if im.get_width()!=x*2 and im.get_width()!=x*2+1: return tex
	match id:
		"asha":
			glasses(x,y,"34221f")
			line(24,46,27,64,"302923",2)
			bar(21,62,12,15,"352c23")
			bar(22,63,10,12,"b6ac8b")
			bar(23,64,8,3,"4a6665")
			bar(25,61,4,3,"857866")
			bar(24,69,4,5,"615647")
			bar(29,70,2,1,"736550")
			bar(29,72,2,1,"736550")
			for a in [57,60]: line(a,9,a+3,6,"bb9952")
		"bent":
			# Fisherman's fly buried in the old ribbed hat.
			line(35,12,29,3,"55412a",2)
			line(35,12,25,8,"b4884c",2)
			line(33,10,28,4,"bea276")
			bar(34,11,3,3,"332d22")
			bar(35,12,2,1,"ce9252")
			for i in 12:
				line(36+i,27,34+i,32-i/4,"3a291e")
				line(46+i,27,47+i,29+i/4,"433024")
			line(38,28,44,27,"896a47")
			line(48,27,54,29,"906d48")
			line(47,32,63,34,"a08056")
			bar(61,32,5,4,"382821")
		"sofie":
			# Flipped-up mechanic goggles and a pencil behind the ear.
			for a in [30,44]:
				bar(a,4,14,9,"362821")
				bar(a+1,4,12,8,"947950")
				bar(a+2,5,10,6,"263538")
				line(a+3,8,a+6,5,"72847a",2)
				bar(a+4,6,2,1,"c1bba2")
			line(54,22,57,9,"b5853a",2)
			line(57,10,58,7,"e3b674")
			for i in 7:
				bar(27-i%2,38+i*4,7,3,"342319")
				bar(27+i%2,38+i*4,3,1,"805638")
			bar(27,65,6,2,"a44834")
		"karsten":
			line(39,12,47,15,"301f17",2)
			line(51,15,58,11,"362119",2)
			line(54,10,57,18,"b78062")
			bar(35,17,5,9,"312622")
			bar(35,18,2,5,"756958")
			line(37,25,45,31,"251f1e")
			bar(44,30,5,2,"292221")
			bar(62,52,10,15,"221f1b")
			bar(63,53,8,4,"656752")
			line(69,53,71,40,"322d28",2)
			for i in 3: bar(63,59+2*i,7,1,"574d41")
		"jun":
			line(27,40,47,74,"58412a",3)
			line(65,40,48,74,"58412a",3)
			bar(42,72,12,11,"382a1e")
			bar(43,73,10,9,"9d7e46")
			bar(44,74,8,7,"384848")
			line(46,79,49,75,"d3c7a6")
			line(38,23,42,23,"875840")
			line(50,22,55,22,"895a41")
		"mira":
			line(32,34,27,58,"57462a",2)
			line(52,35,56,52,"594326",2)
			for a in [26,55]:bar(a,57 if a==26 else 52,4,5,"524333")
			bar(57,61,11,10,"654625")
			bar(58,62,9,8,"a94f34")
			bar(60,64,1,2,"392721")
			bar(65,64,1,2,"392721")
			bar(61,68,4,1,"ddbe80")
			bar(60,67,1,1,"ddbe80")
			bar(65,67,1,1,"ddbe80")
		"henning":
			for a in [34,73]:
				line(a,46,a-6,92,"392d24",7)
				line(a+1,46,a-5,92,"795233",5)
				bar(a-3,66,9,7,"ad8c52")
				bar(a-2,67,7,5,"503725")
				bar(a-2,69,6,1,"927342")
				for j in 6:bar(a-1-j/3,75+j*3,2,1,"453529")
			line(53,8,48,15,"b69376",2)
			bar(53,36,5,6,"8c7458")
			bar(54,37,3,1,"c5ae85")
		"inger":
			glasses(x,y+2,"5c382c")
			for s in [-1,1]:
				for i in 13: bar(x+10*s+roundi(sin(i*.23)*s*4),22+i*2,1,2,"ad8c56")
			bar(38,39,10,7,"422e27")
			bar(39,40,8,5,"b3975c")
			bar(41,40,4,5,"425955")
			bar(41,41,2,1,"aeccad")
	# Translate rows from the hip, keeping the boots anchored.
	var copy:=im.duplicate()
	im.fill(Color.TRANSPARENT)
	for row in im.get_height():
		var dx:=roundi(f[2]*(1.-smoothstep(15.,111.,row)))
		im.blit_rect(copy,Rect2i(0,row,im.get_width(),1),Vector2i(dx,row))
	cache[id]=ImageTexture.create_from_image(im)
	# Only close the eyes on a seated, uninjured guest.
	var dx:int=roundi(f[2]*(1.-smoothstep(15.,111.,y)))
	for off in [-5,5]:
		var cx:int=x+off+dx
		var shade:=im.get_pixel(cx,y+2)
		im.fill_rect(Rect2i(cx-2,y-1,5,2),shade.darkened(.13))
		im.fill_rect(Rect2i(cx-2,y,5,1),shade.darkened(.55))
	lids[id]=ImageTexture.create_from_image(im.get_region(Rect2i(0,0,im.get_width(),int(im.get_height()*.56))))
	im=null
	return cache[id]
