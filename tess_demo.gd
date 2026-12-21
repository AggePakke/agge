extends Node3D
# Tess, an articulated seated cut of the mechanic. Forward is local Z.
var head:=Node3D.new()
var plait:=Node3D.new()
var eyes:=Node3D.new()
var torso:=Node3D.new()
var clock:=0.
var mats:Dictionary={}
var grain:Texture2D
func weave():
	var img:=Image.create(32,32,false,Image.FORMAT_RGB8)
	var rng:=RandomNumberGenerator.new()
	rng.seed=417
	for y in 32:
		for x in 32:
			var v:float=[.79,.81,.85,.89,.92][rng.randi()%5]
			img.set_pixel(x,y,Color(v,v,v))
	grain=ImageTexture.create_from_image(img)
# Worn buffalo check and alternating ribs on the wool underlayer.
func cloth(rib:bool):
	var im:=grain.get_image()
	for y in 32:
		for x in 32:
			var col:=im.get_pixel(x,y)
			var thread:=1.0 if (x+y)%3 else .89
			if rib:
				col*=Color(.64,.65,.76) if y%8<3 else Color(1.33,1.22,1.01)
			else:
				if x%16<7: col*=Color(.67,.74,.84)
				if y%16<7: col*=Color(.6,.68,.78)
				if x%16==11 or y%16==11: col*=Color(1.22,1.38,1.29)
			im.set_pixel(x,y,col*thread)
	return ImageTexture.create_from_image(im)
const JACKET="994c37"
const HIDE="482b25"
const HAIR="382622"
const SKIN="bf8461"
const KNIT="696249"
const BRASS="a57b43"
const INK="291f20"
func finish(p:Node3D,m:Mesh,c:String,at:Vector3)->MeshInstance3D:
	var n:=MeshInstance3D.new()
	if not mats.has(c):
		var mat:=StandardMaterial3D.new()
		mat.albedo_color=Color(c)
		mat.roughness=.97
		mat.metallic_specular=.04
		if not grain: weave()
		if c in [SKIN,"bb7853","a36850","da936e","dbbc93"]:
			mat.albedo_color=Color(c).darkened(.18)
		elif c in [JACKET,KNIT,"824737"]: mat.albedo_texture=cloth(c==KNIT)
		else: mat.albedo_texture=grain
		mat.uv1_triplanar=true
		mat.uv1_scale=Vector3.ONE*3.1
		if c in [JACKET,KNIT,"824737"]: mat.uv1_scale=Vector3.ONE*(1.55 if c!=KNIT else 3.)
		mat.texture_filter=BaseMaterial3D.TEXTURE_FILTER_NEAREST
		mat.cull_mode=BaseMaterial3D.CULL_DISABLED
		mats[c]=mat
	n.mesh=m
	n.material_override=mats[c]
	n.position=at
	n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.add_child(n)
	return n
func box(p,x,y,z,w,h,d,c,roll:=0.):
	var m:=BoxMesh.new()
	m.size=Vector3(w,h,d)
	var n:=finish(p,m,c,Vector3(x,y,z))
	n.rotation.z=roll
	return n
func hull(p:Node3D,c:String,rings:Array,sides:=8):
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	var prev:=[]
	for r in rings:
		var row:=[]
		for j in sides:
			var a:float=TAU*(j+.5)/sides
			row.append(Vector3(r[3]+sin(a)*r[1],r[0],r[4]+cos(a)*r[2]))
		if prev.size():
			for j in sides:
				var k:=(j+1)%sides
				for v in [prev[j],row[j],row[k],prev[j],row[k],prev[k]]: st.add_vertex(v)
		else:
			for j in range(1,sides-1):
				for v in [row[0],row[j],row[j+1]]: st.add_vertex(v)
		prev=row
	for j in range(1,sides-1):
		for v in [prev[0],prev[j+1],prev[j]]: st.add_vertex(v)
	st.generate_normals()
	finish(p,st.commit(),c,Vector3.ZERO)
func link(p,a:Vector3,b:Vector3,r:float,end:float,c:String):
	var m:=CylinderMesh.new()
	m.radial_segments=7
	m.top_radius=end
	m.bottom_radius=r
	m.height=a.distance_to(b)
	var n:=finish(p,m,c,(a+b)*.5)
	n.quaternion=Quaternion(Vector3.UP,(b-a).normalized())
func _ready():
	add_child(torso)
	torso.add_child(head)
	head.add_child(eyes)
	head.position=Vector3(.028,.905,.105)
	hull(torso,JACKET,[[.025,.265,.204,0,0],[.22,.257,.185,0,.01],[.46,.29,.198,.01,.03],[.61,.337,.17,.02,.02],[.699,.183,.143,.03,.044]])
	hull(torso,KNIT,[[.05,.118,.075,0,.138],[.47,.115,.074,0,.16],[.73,.133,.122,.025,.089]])
	link(torso,Vector3(.025,.66,.08),Vector3(.026,.87,.105),.131,.105,KNIT)
	for s in [-1,1]:
		var shoulder:=Vector3(.02+s*.263,.56,.035)
		var elbow:=Vector3(s*.337,.208,.184)
		var wrist:=Vector3(s*.057,.21+s*.062,.363)
		link(torso,shoulder,elbow,.127,.087,JACKET)
		link(torso,elbow-Vector3(0,0,.041),wrist,.102,.069,"824737")
		link(torso,wrist.lerp(elbow,.31),wrist,.078,.072,HIDE)
		link(torso,wrist,wrist+Vector3(-s*.099,-.022,.052),.061,.049,"463a31")
		link(torso,Vector3(.023+s*.185,.658,.102),Vector3(s*.08,.519,.231),.073,.04,"b9986b")
		box(torso,s*.097,.369,.202,.021,.325,.03,HIDE,-s*.081)
		box(torso,s*.192,.455,.185,.126,.041,.03,"8c533d",-s*.06)
		box(torso,s*.194,.452,.204,.017,.017,.008,BRASS)
		var knee:=Vector3(s*.132,.099,.60).rotated(Vector3.UP,1.24)
		link(self,Vector3(s*.122,.098,.005).rotated(Vector3.UP,1.24),knee,.132,.107,"363637")
		var boot:=Vector3(s*.143,-.656,.642).rotated(Vector3.UP,1.24)
		link(self,knee,boot,.114,.084,"403e39")
		box(self,boot.x+.044,-.706,boot.z,.287,.159,.178,"423027")
		box(self,boot.x+.044,-.789,boot.z,.298,.04,.183,"251f1c")
	# Narrow chin, off-centre nose, swept fringe, one high eyebrow.
	hull(head,SKIN,[[-.178,.047,.055,-.018,.085],[-.154,.078,.084,-.014,.055],[-.102,.109,.118,-.008,.026],[-.026,.165,.154,0,.002],[.117,.151,.152,0,0],[.167,.087,.088,0,0]])
	hull(head,"bb7853",[[-.081,.024,.021,-.015,.168],[-.056,.04,.044,-.011,.166],[.031,.017,.02,0,.134]],5)
	box(head,-.013,-.106,.138,.059,.008,.009,"542d28",-.045)
	box(head,.024,-.101,.136,.023,.008,.009,"542d28",.43)
	box(head,-.01,-.116,.138,.042,.006,.007,"da936e")
	hull(head,HAIR,[[.026,.167,.162,0,-.013],[.122,.185,.179,-.017,-.015],[.192,.134,.137,-.036,-.02],[.218,.066,.081,-.027,-.03]])
	link(head,Vector3(-.052,.065,-.076),Vector3(-.112,-.174,-.11),.126,.076,HAIR)
	for s in [-1,1]:
		box(head,s*.149,-.028,.002,.041,.079,.047,"a36850")
		link(head,Vector3(s*.139,.111,.055),Vector3(s*.146,-.075,.07),.047,.015,HAIR)
		box(eyes,s*.061,.001+s*.002,.145,.071,.032,.008,"dbbc93",s*.047)
		box(eyes,s*.061-.009,.003,.151,.026,.032,.007,"33251e")
		box(eyes,s*.061-.01,.009,.156,.006,.006,.003,"edcfab")
		box(head,s*.061,.018+s*.002,.15,.077,.009,.011,INK,s*.07)
		box(head,s*.063,.038+s*.008,.151,.083,.016,.009,HAIR,s*.093-.13)
		box(head,s*.064,-.021,.147,.05,.006,.005,"925337",s*.15)
		for j in 3: box(head,s*(.064+j*.011),-.044+(j%2)*.011,.146,.008,.008,.006,"925337")
		var cx:float=s*.083-.012
		box(head,cx,.131,.142,.156,.106,.066,HIDE,-.105)
		box(head,cx,.133,.177,.142,.094,.017,BRASS,-.105)
		box(head,cx,.134,.189,.115,.07,.013,"293b3c",-.105)
		box(head,cx-.024,.143,.198,.014,.049,.004,"66817b",-.55)
		box(head,cx+.008,.138,.198,.006,.054,.004,"4c6660",-.55)
	for j in 3:
		link(head,Vector3(-.12+j*.026,.105,.122),Vector3(-.135+j*.016,.024+j*.016,.105),.032,.009,HAIR)
	for j in 4:
		var root:=Vector3(.026+j*.019,.114,.122)
		link(head,root,Vector3(.115+j*.011,.029-j*.016,.132-j*.009),.033,.007,"523125" if j%2 else HAIR)
	link(head,Vector3(-.108,.158,-.07),Vector3(-.174,.221,-.135),.091,.066,HAIR)
	box(torso,.18,.397,.199,.096,.043,.009,"b39870",.08)
	for j in 4:
		box(torso,.15+j*.017,.397,.205,.009,.019,.004,HIDE,.08)
	for j in 5:
		box(torso,.105,.25+j*.046,.221,.015,.018,.01,BRASS)
	box(head,-.01,.13,.179,.039,.034,.025,"534133")
	link(head,Vector3(.164,-.04,.036),Vector3(.204,.134,-.027),.009,.009,"d69a39")
	link(head,Vector3(.204,.134,-.027),Vector3(.207,.151,-.032),.009,.002,"ddc492")
	head.add_child(plait)
	plait.position=Vector3(-.129,-.092,-.003)
	for j in 8:
		var a:=Vector3(-.129+.013*(j%2),-.092-j*.049,-.003+minf(.262,j*.047))
		link(plait,a-plait.position,a-plait.position+Vector3(.012*(-1 if j%2 else 1),-.074,.034),.051-j*.003,.041-j*.003,"503125" if j%2 else HAIR)
	box(plait,.009,-.398,.292,.054,.028,.055,"984032")
func _process(dt):
	if not is_visible_in_tree(): return
	clock+=dt
	var beat:=fmod(clock,10.)
	var glance:=smoothstep(3.,3.45,beat)*(1.-smoothstep(5.2,5.86,beat))
	torso.rotation.y=.46
	torso.rotation.z=-.068
	torso.rotation.x=.066+.011*sin(clock*1.83)
	head.rotation=Vector3(.012+.123*glance,-.61-.44*glance,.168-.065*glance)
	plait.rotation.y=.27+.42*glance+.018*sin(clock*1.83)
	eyes.visible=fmod(clock,4.7)>.125 and absf(beat-3.15)>.061
