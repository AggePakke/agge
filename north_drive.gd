extends RefCounted

# A separate 3D world rendered at windshield resolution, frozen between drives.
var view: SubViewport
var cam: Camera3D
var asphalt: ShaderMaterial
var grove := preload("res://grove.gd").new()
var distant: Sprite3D
var panel: MeshInstance3D
var handover:=ShaderMaterial.new()
var handover_start:=-1.
var duration: float
var steer:=0.
var kinds:=["woods","woods","woods"]
var slot:=0
const LENGTH:=156.0
var bends:=Vector3(8.5,-10.0,5.6)
var season:=-1
var shapes:=Vector3(.32,-.65,.87)
var surfaces:=Vector3(2,0,1)
var initialized:=false

const PAVEMENT = """shader_type spatial;
render_mode unshaded, cull_disabled;
uniform bool snow;
uniform int bridge_slot = -1;
uniform float travel;
uniform float cam_h;
uniform vec3 shapes;
uniform vec3 bends;
uniform vec3 routes;
uniform vec3 tint = vec3(1.0);
float curve(float s,float a,float shape){
	float t=clamp((s-32.)/92.,0.,1.);
	float b=sin(t*3.14159265);
	return a*b*b*(1.-abs(shape)*.65+shape*1.52*cos(t*3.14159265));
}
// v73: rolling hills, flat where a turn-in is (must match hill() in GDScript).
float hill(float along){
	float local=mod(along,156.);
	float near_stop=min(local,156.-local);
	float span=int(floor(along/156.))==bridge_slot?smoothstep(14.,34.,abs(local-96.)):1.;
	float a=6.2831853*along/468.;
	return (1.7*sin(a*3.+.7)+.8*sin(a*7.+2.1))*smoothstep(28.,62.,near_stop)*span;
}
float grain(vec2 p){
	vec3 a=fract(vec3(p.xyx)*.1031);
	a+=dot(a,a.yzx+33.33);
	return fract((a.x+a.y)*a.z);
}
void vertex(){
	float depth=(1.-UV.y)*229.-64.;
	float at=mod(depth+travel,468.);
	VERTEX.y+=hill(at)-cam_h;
	if(int(floor(at/156.))==bridge_slot){
		float drop=(1.-smoothstep(12.,14.,abs(mod(at,156.)-96.)))*smoothstep(3.9,5.2,abs(UV.x*100.-50.));
		VERTEX.y-=drop*.72;
	}
}
void fragment(){
	float depth=(1.-UV.y)*229.-64.;
	float along=mod(depth+travel,468.);
	int idx=int(floor(along/156.));
	float local=mod(along,156.);
	float near_stop=local>78.?local-156.:local;
	float wx=UV.x*100.-50.;
	float offset=wx-curve(local,bends[idx],shapes[idx]);
	vec2 p=vec2(offset,along);
	float g=grain(floor(p*vec2(8.,6.)));
	float n=grain(floor(p*vec2(2.,1.)));
	float m=grain(floor(p*vec2(.35,.12)));
	float x=abs(offset);
	float edge=x+g*.12+n*.08;
	float style=routes[idx];
	float dirt=smoothstep(30.,48.,abs(near_stop))*(style<.5?1.:(style<1.5?.52:0.));
	// Grass: patchy greens with dry straw, darker in the ditch.
	vec3 grass=mix(vec3(.22,.29,.14),vec3(.31,.36,.17),n);
	grass=mix(grass,vec3(.42,.39,.22),step(.72,m)*.7);
	grass=mix(grass,vec3(.17,.23,.12),step(m,.18)*.6);
	vec3 earth=snow?vec3(.64,.71,.75):grass;
	float ditch=smoothstep(.0,.5,x-3.9)*(1.-smoothstep(.0,.6,x-5.0));
	earth*=1.-ditch*.32;
	vec3 gravel=snow?vec3(.56,.62,.65):mix(vec3(.37,.35,.30),vec3(.46,.43,.37),g);
	vec3 road=snow?vec3(.47,.53,.56):mix(vec3(.29,.29,.30),vec3(.37,.31,.23),dirt);
	road*=.9+n*.14;
	// Patches and cracks.
	if(!snow && m>.86 && x<2.6) road*=.82;
	float rut=abs(abs(x-1.6)-.74);
	if(rut<.22+.12*g) road*=snow?.70:.92;
	float width=3.76-dirt*.85;
	if(edge>width) road=gravel;
	if(edge>width+.62) road=earth;
	// White edge lines and a broken yellow centre line.
	float paint=(1.-dirt)*(snow?.35:1.);
	if(abs(x-3.45)<.07 && g>.18 && paint>.2) road=mix(road,vec3(.80,.80,.74),paint);
	if(x<.075 && mod(p.y,9.)<3.2 && g>(snow?.7:.1)+dirt) road=mix(road,vec3(.80,.64,.30),paint);
	// The deck and water share the same rolling coordinates as the rails.
	if (idx==bridge_slot && local>=83. && local<=109.) {
		float plank=floor(along*3.);
		float board=grain(vec2(plank,0.));
		float seam=step(.93,fract(along*3.));
		vec3 timber=mix(vec3(.30,.24,.18),vec3(.48,.41,.31),board);
		timber*=.92+grain(vec2(floor(offset*2.),plank))*.14-seam*.36;
		if (x<4.2) {
			road=snow?mix(timber,vec3(.68,.72,.74),rut<.35?.34:.86):timber;
			if(abs(x-3.66)<.11)road*=.48;
		} else {
			float wave=grain(floor(vec2(wx*.8,along*5.)));
			road=mix(vec3(.16,.225,.245),vec3(.35,.43,.45),wave);
			if(snow)road=mix(road,vec3(.63,.69,.72),.76);
		}
	}
	// Dappled bands stay fixed to the world rather than the camera.
	float canopy=sin(along*.48+offset*.64)+.55*sin(along*.97-offset*.36)+.24*n;
	float shade=smoothstep(.28,1.3,canopy);
	road*=1.-shade*(.065+.09*smoothstep(1.,6.,x));
	road*=.86+g*.16;
	ALBEDO=mix(road*tint,vec3(.34,.38,.39)*tint,smoothstep(30.,110.,abs(depth))*.8);
}
"""

func build(h):
	view=SubViewport.new()
	view.size=Vector2i(480,158)
	view.own_world_3d=true
	view.render_target_update_mode=SubViewport.UPDATE_DISABLED
	h.add_child(view)
	cam=Camera3D.new()
	cam.fov=27.8
	cam.position=Vector3(1.15,1.88,0)
	cam.rotation_degrees.x=-3
	cam.far=210
	view.add_child(cam)
	var floor_mesh=MeshInstance3D.new()
	var plane=PlaneMesh.new()
	plane.size=Vector2(100,229)
	plane.subdivide_depth=229
	plane.subdivide_width=49
	floor_mesh.mesh=plane
	floor_mesh.position.z=-50.5
	var shader=Shader.new()
	shader.code=PAVEMENT
	asphalt=ShaderMaterial.new()
	asphalt.shader=shader
	floor_mesh.material_override=asphalt
	view.add_child(floor_mesh)
	distant=Sprite3D.new()
	var sky=Environment.new()
	sky.background_mode=Environment.BG_COLOR
	sky.background_color=Color("87979e")
	sky.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	sky.ambient_light_color=Color("d4dce4")
	sky.ambient_light_energy=.82
	cam.environment=sky
	var sun=DirectionalLight3D.new()
	sun.rotation_degrees=Vector3(-42,-33,0)
	sun.light_energy=.78
	view.add_child(sun)
	distant.texture=preload("res://backdrops.gd").make("mountains",5)
	distant.pixel_size=.38
	distant.position=Vector3(1.1,11,-112)
	distant.transparent=true
	distant.texture_filter=BaseMaterial3D.TEXTURE_FILTER_NEAREST
	view.add_child(distant)
	populate(h)
	build_props(h)
	build_window(h)

func plant(h,key:String,x:float,z:float,height:float,parent=null):
	var s=Sprite3D.new()
	s.texture=h.stage.load_picture(key)
	s.pixel_size=height/s.texture.get_height()
	s.position=Vector3(x,height*.5,-z)
	s.texture_filter=BaseMaterial3D.TEXTURE_FILTER_NEAREST
	s.alpha_cut=SpriteBase3D.ALPHA_CUT_DISCARD
	s.double_sided=true
	s.shaded=false
	s.set_meta("road_z",z)
	s.set_meta("stand",.88+.12*absf(sin(z*13.47)) if height>2. else 1.)
	s.flip_h=x<0 and int(z*10)%3==0
	s.set_meta("base_y",s.position.y)
	if parent==null:
		s.set_meta("offset_x",x)
		s.position.x+=curve(z)
	var container=parent if parent else view
	container.add_child(s)
	grove.register(s,key)

# v71: the road is lived in: poles, reflector posts, cars left on the
# shoulder, and now and then someone walking where no one should be.
var props:Array=[]
var cars:Array=[]
var barriers:Array=[]
var crossing:int=-1
var rails:Array=[]
var walkers:Array=[]

func prop_at(n:Node3D,x:float,z:float,yaw:=0.0)->Node3D:
	n.set_meta("road_z",z)
	n.set_meta("base_y",n.position.y)
	n.set_meta("offset_x",x)
	n.set_meta("yaw",yaw)
	view.add_child(n)
	props.append(n)
	return n

func cube(parent:Node3D,at:Vector3,size:Vector3,color:String)->MeshInstance3D:
	var m:=MeshInstance3D.new()
	var b:=BoxMesh.new()
	b.size=size
	m.mesh=b
	var mat:=StandardMaterial3D.new()
	mat.albedo_color=Color(color)
	mat.roughness=.9
	m.material_override=mat
	m.position=at
	parent.add_child(m)
	return m

# Cross sections give the sill, shoulder and hood separate planes.
func coachwork(c:Node3D,paint:String,glass:String,wagon:bool):
	var panels:=SurfaceTool.new()
	panels.begin(Mesh.PRIMITIVE_TRIANGLES)
	var base:=Color(paint)
	var rows:Array=[]
	for spec in [[-2.10,.79,.70],[-1.88,.875,.77],[-1.14,.875,.835],[1.17,.875,.84],[1.93,.86,.81],[2.10,.80,.76]]:
		var z:float=spec[0]
		var w:float=spec[1]
		var y:float=spec[2]
		rows.append([Vector3(-w+.07,.29,z),Vector3(-w,.46,z),Vector3(-w,y-.075,z),Vector3(-w+.115,y,z),Vector3(w-.115,y,z),Vector3(w,y-.075,z),Vector3(w,.46,z),Vector3(w-.07,.29,z)])
	for i in rows.size()-1:
		for j in 8:
			var k:=(j+1)%8
			var tone:=base.darkened([.45,.12,0.,.04,0.,.12,.45,.6][j])
			quad(panels,rows[i][j],rows[i][k],rows[i+1][k],rows[i+1][j],tone)
	for row in [rows.front(),rows.back()]:
		for i in 3: quad(panels,row[i],row[i+1],row[6-i],row[7-i],base.darkened(.16))
	var end:=1.68 if wagon else .69
	var back:=1.86 if wagon else 1.16
	for s in [-1.,1.]:
		var a:=Vector3(s*.81,.80,-1.34)
		var b:=Vector3(s*.695,1.31,-.74)
		var d:=Vector3(s*.81,.8,back)
		var e:=Vector3(s*.695,1.31,end)
		quad(panels,a,b,e,d,Color(glass))
		for pair in [[a,b],[d,e],[Vector3(s*.81,.8,.046),Vector3(s*.695,1.31,.046)]]:
			var off:=Vector3(s*.007,0,0)
			var dx:=Vector3(0,0,.068)
			quad(panels,pair[0]+off,pair[1]+off,pair[1]+off+dx,pair[0]+off+dx,base)
		cube(c,Vector3(s*.87,.56,0),Vector3(.022,.044,3.8),"312f29")
		cube(c,Vector3(s*.88,.72,-.12),Vector3(.035,.044,.19),"aaa28a")
		cube(c,Vector3(s*.91,.89,-.91),Vector3(.21,.105,.112),"3e3a32")
		if wagon: cube(c,Vector3(s*.57,1.395,.47),Vector3(.048,.075,2.28),"3b3932")
	for pair in [[-1.34,-.74],[back,end]]:
		quad(panels,Vector3(-.81,.80,pair[0]),Vector3(.81,.8,pair[0]),Vector3(.695,1.31,pair[1]),Vector3(-.695,1.31,pair[1]),Color(glass).lightened(.05))
	cube(c,Vector3(0,1.325,(end-.74)*.5),Vector3(1.43,.066,end+.83),paint)
	panels.generate_normals()
	var shell:=MeshInstance3D.new()
	shell.mesh=panels.commit()
	var mat:=StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo=true
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	mat.roughness=.91
	shell.material_override=mat
	c.add_child(shell)

func quad(st:SurfaceTool,a:Vector3,b:Vector3,c:Vector3,d:Vector3,tone:Color):
	st.set_color(tone)
	for p in [a,b,c,a,c,d]: st.add_vertex(p)

func car(paint:String,burnt:bool)->Node3D:
	# v75: a sedan with a sloped windscreen and rear glass, pillars, round
	# wheels and rust, so a wreck up close reads as a car and not as boxes.
	var c:=Node3D.new()
	var body:=paint if not burnt else "312a24"
	var glass:="324044" if not burnt else "1e1b19"
	coachwork(c,body,glass,cars.size()%2==0)
	for side in [-1,1]:
		cube(c,Vector3(0,.36,side*2.12),Vector3(1.79,.138,.13),"44453e")
		for x in [-.63,.63]:
			var color:="39271e" if burnt else ("87382a" if side==1 else "bbb391")
			cube(c,Vector3(x,.66,side*2.11),Vector3(.37,.15,.046),color)
		for axle in [-1.34,1.34]:
			var wheel:=MeshInstance3D.new()
			var tire:=CylinderMesh.new()
			tire.top_radius=.33
			tire.bottom_radius=.33
			tire.height=.23
			tire.radial_segments=10
			wheel.mesh=tire
			var rubber:=StandardMaterial3D.new()
			rubber.albedo_color=Color("222222")
			wheel.material_override=rubber
			wheel.rotation.z=PI*.5
			wheel.position=Vector3(side*.82,.33,axle)
			c.add_child(wheel)
			cube(c,Vector3(side*.94,.33,axle),Vector3(.018,.235,.235),"5c584c")
	cube(c,Vector3(0,.565,2.117),Vector3(.38,.132,.032),"918a72" if not burnt else "393531")
	cube(c,Vector3(0,.577,-2.117),Vector3(.75,.225,.032),"242625")
	if not burnt and cars.size()%2==1:
		var hinge:=Node3D.new()
		hinge.position=Vector3(-.875,.72,-.92)
		hinge.rotation.y=-.83
		c.add_child(hinge)
		cube(hinge,Vector3(0,-.08,.46),Vector3(.07,.46,.91),paint)
		cube(hinge,Vector3(0,.34,.46),Vector3(.032,.395,.87),glass)
		cube(hinge,Vector3(0,.55,.46),Vector3(.055,.04,.94),paint)
		cube(hinge,Vector3(0,.34,.91),Vector3(.055,.45,.04),paint)
	return c

# A half-collapsed work barrier left on the shoulder. Never blocks a lane.
func warning_board()->Node3D:
	var root:=Node3D.new()
	for side in [-1.,1.]:
		cube(root,Vector3(side*.58,.43,0),Vector3(.076,.86,.09),"67513d")
		cube(root,Vector3(side*.58,.045,0),Vector3(.11,.09,.75),"574132")
	cube(root,Vector3(0,.70,0),Vector3(1.65,.27,.11),"c2b597")
	for i in 5:
		var stripe:=cube(root,Vector3(-.64+.32*i,.70,.061),Vector3(.145,.26,.014),"92432d")
		stripe.rotation.z=-.42
	return root

func build_props(h):
	for side in [-1,1]:
		for i in 13:
			var segment:=Node3D.new()
			cube(segment,Vector3(0,.14,0),Vector3(.32,.28,2.025),"514235")
			cube(segment,Vector3(0,.93,0),Vector3(.175,.15,2.03),"87694a")
			cube(segment,Vector3(0,.59,0),Vector3(.115,.12,2.03),"604a37")
			cube(segment,Vector3(0,.56,.94),Vector3(.19,1.12,.19),"4d4036")
			if i in [0,4,8,12]:
				cube(segment,Vector3(0,.93,1.041),Vector3(.145,.145,.02),"cf9c4b")
			if i==12: cube(segment,Vector3(0,.56,-.94),Vector3(.19,1.12,.19),"4d4036")
			segment.hide()
			view.add_child(segment)
			rails.append(segment)
	var rng:=RandomNumberGenerator.new()
	rng.seed=4471
	var z:=8.0
	while z<468.0:
		var pole:=Node3D.new()
		cube(pole,Vector3(0,4.0,0),Vector3(.26,8.0,.26),"4a3a2c")
		cube(pole,Vector3(0,7.4,0),Vector3(2.2,.16,.16),"4a3a2c")
		for x in [-.9,.9]: cube(pole,Vector3(x,7.55,0),Vector3(.1,.16,.1),"9aa7a0")
		prop_at(pole,-5.9,z)
		z+=31.0+rng.randf_range(-2,2)
	z=4.0
	while z<468.0:
		for side in [-1,1]:
			var post:=Node3D.new()
			cube(post,Vector3(0,.55,0),Vector3(.1,1.1,.1),"d8d6cc")
			cube(post,Vector3(0,1.0,.06),Vector3(.1,.14,.02),"c2702a" if side<0 else "d8d6cc")
			prop_at(post,side*4.6,z+rng.randf_range(-1,1))
		z+=24.0
	for i in 6:
		var burnt:=i%3==2
		var paint:String=["5f6f7c","7c3b32","8a8468","3f4f44","6d6a64","4a4f63"][i]
		var c:=car(paint,burnt)
		var side:=1 if i%2==0 else -1
		prop_at(c,side*rng.randf_range(5.6,6.6),40.0+i*72.0+rng.randf_range(0,20),deg_to_rad(rng.randf_range(-25,25)+(180 if rng.randf()<.3 else 0)))
		cars.append(c)
	# v89: animals along the road. They have heard you long before you see them.
	for i in 6:
		var kind:String=["crow","moose","fox","crow","fox","crow"][i]
		var one:Node3D=preload("res://creatures.gd").make(kind,1.0 if kind=="moose" else 1.2)
		if one==null: break
		var ground:=Node3D.new()
		ground.add_child(one)
		var side:=1 if rng.randf()<.5 else -1
		prop_at(ground,rng.randf_range(-1.4,2.6) if kind=="crow" else side*rng.randf_range(5.2,6.8),62.0+i*76.0+rng.randf_range(0,14))
		one.shade(Color(.75,.78,.8),true)
		one.play({"crow":"Peck","moose":"Eat","fox":"Idle"}[kind],0.0)
		one.rotation.y=rng.randf()*TAU
		one.set_meta("kind",kind)
		one.set_meta("side",side)
		roamers.append(ground)
	for i in 3:
		var board:=warning_board()
		prop_at(board,4.65,78.+156.*i,-.41)
		barriers.append(board)
		# v87: they walk along the verge as figures.
		var undead=preload("res://undead.gd")
		if undead.available():
			var side:=1 if i%2==0 else -1
			var w:Node3D=undead.make(rng,.86).root
			var ground:=Node3D.new()
			ground.add_child(w)
			prop_at(ground,side*rng.randf_range(4.2,5.2),100.0+i*150.0)
			w.unlit(Color(.75,.78,.8))
			w.play(w.gait,0.0,.7)
			walkers.append(ground)
			continue

func populate(h):
	var rng=RandomNumberGenerator.new()
	rng.seed=710
	for side in [-1,1]:
		for i in 156:
			var z:float=1+i*3.0+rng.randf_range(-.45,.45)
			var seg:=int(z/156.)
			var local:=fposmod(z+78,156)-78
			if side>0 and absf(local)<12 and seg==1: continue
			var pool:Array=[["forest_tree_spruce_dense","forest_tree_pine_bent","forest_tree_spruce_tall"],["forest_tree_birch_cluster","forest_tree_alder_autumn","forest_tree_spruce_tall"],["forest_tree_dead_snag","forest_tree_pine_bent","forest_tree_spruce_dense"]][seg]
			var key:String=pool[rng.randi_range(0,2)]
			if seg!=1 or side<0 or absf(local)<45:
				plant(h,key,side*rng.randf_range(6.6,10.8),z,rng.randf_range(7,13))
			if i%2==0: plant(h,"forest_tree_spruce_dense",side*rng.randf_range(13,20),z+1,rng.randf_range(10,17))
			# v73: young spruce right at the ditch, so the forest crowds the road.
			if i%3==1 and absf(local)>30: plant(h,"forest_tree_spruce_dense",side*rng.randf_range(5.9,6.6),z+1.4,rng.randf_range(3.2,5.5))
			plant(h,"forest_boulder_large" if seg==2 and i%3==0 else ("gray_rock" if i%5==1 else "dry_grass"),side*rng.randf_range(4.5,5.4),z+.6,1.35 if seg==2 and i%3==0 else rng.randf_range(.27,.72))
	# Small uneven clumps give near-field parallax. Separate random stream.
	var brush:=RandomNumberGenerator.new()
	brush.seed=9971
	for i in 64:
		var z:=brush.randf_range(1.,464.)
		var side:=1. if i%2 else -1.
		if side>0 and absf(fposmod(z+78.,156.)-78.)<23.: continue
		var keys:=["forest_fern_low","dry_grass","forest_grass_tall","forest_rocks_round","forest_deadfall_branches"]
		for j in 3:
			plant(h,keys[(i+j*j)%keys.size()],side*brush.randf_range(5.1,6.35),z+float(j)*.68,brush.randf_range(.27,.72))
func park(h,kind:String):
	if not view: build(h)
	if not initialized:
		initialized=true
		for i in 3: vary(i,int(h.survival.run_salt)*17+i*391+h.stop_number*7121)
	var level:=preload("res://frost.gd").phase(h)
	if level!=season:
		season=level
		asphalt.set_shader_parameter("snow",level>=3)
		h.stage.frost.trees(grove,level)
		for s in grove.sprites:
			s.modulate=Color("abb9bf") if level>=3 else Color("b4ad99")
	panel=h.stage.windshield_landscape
	kinds[slot]=kind
	snapshot=""
	if h.is_node_ready(): refresh(h)
	if not h.v4.driving:
		position_road(0)
		freeze_after_draw()

func start(h,seconds:float,opening:=false):
	if not view: park(h,h.survival.place.kind)
	duration=seconds
	next_stop=h.stop_number if opening else h.stop_number+1
	var s=h.survival
	var target:String=s.place.kind
	if not opening:
		target=s.next_kind
		if target=="": target=h.outdoor.force_kind if h.outdoor.force_kind!="" else s.place.roll_kind(1)
	var ahead:=(slot+1)%3
	kinds[ahead]=target
	crossing=slot if target=="lake" and posmod(int(s.run_salt)+next_stop,3)!=1 else -1
	asphalt.set_shader_parameter("bridge_slot",crossing)
	# Vary the road beyond the arrival while it is still outside the visible range.
	vary(slot,int(s.run_salt)*19+h.stop_number*541+target.hash())
	vary(ahead,int(s.run_salt)*17+h.stop_number*7121+ahead*391+target.hash())
	# Keep the distant end straight to meet the approach.
	if crossing==slot:
		bends[slot]=0.
		shapes[slot]=0.
		surfaces[slot]=2.
		for tree in grove.sprites:
			if tree.get_parent()==view and int(float(tree.get_meta("road_z"))/LENGTH)==slot:
				tree.position.x=tree.get_meta("offset_x")
	bends[ahead]=0.
	shapes[ahead]=0.
	for plant_sprite in grove.sprites:
		if plant_sprite.get_parent()!=view: continue
		var z:float=plant_sprite.get_meta("road_z")
		if int(z/LENGTH)==ahead: plant_sprite.position.x=plant_sprite.get_meta("offset_x")
	view.render_target_update_mode=SubViewport.UPDATE_DISABLED
	# Cars come and go; most drives meet no one on foot, some do.
	var rv:=RandomNumberGenerator.new()
	rv.seed=int(s.run_salt)*31+h.stop_number*977
	for c in cars: c.set_meta("on",rv.randf()<.55)
	for b in barriers: b.set_meta("on",rv.randf()<.38)
	reserve_shoulders()
	var walk_odds:=.1 if h.day<3 else .3
	for w in walkers: w.set_meta("on",rv.randf()<walk_odds and not occupied(w.get_meta("road_z"),w.get_meta("offset_x"),.55))
	weather(s)
	depart_u=0.0
	if not opening and showing_camp and h.outdoor.approach!=null and duration>DEPART+APPROACH+4.0:
		depart_u=DEPART/duration
	departing=false
	turned_out=false
	approaching=false
	ahead_plate(target,next_stop)
	tick(0)

func in_channel(z:float)->bool:
	return crossing>=0 and absf(z-crossing*LENGTH-96.)<15.8

func reserve_shoulders():
	for obj in cars+barriers:
		if in_channel(obj.get_meta("road_z")): obj.set_meta("on",false)
	# Suppress stems and shoulder posts in the footprint of a vehicle.
	for obj in props:
		if obj in cars or obj in walkers or obj in barriers: continue
		obj.set_meta("on",not occupied(obj.get_meta("road_z"),obj.get_meta("offset_x"),.14))
	for spr in grove.sprites:
		if spr.get_parent()==view:
			var z:float=spr.get_meta("road_z")
			spr.set_meta("reserved",in_channel(z) or occupied(z,spr.position.x-curve(z),.45))

func occupied(z:float,x:float,pad:float)->bool:
	for item in cars+barriers:
		if not item.get_meta("on",false): continue
		var along:=absf(wrapf(z-float(item.get_meta("road_z")),-234.,234.))
		var across:=absf(x-float(item.get_meta("offset_x")))
		if along<pad+(2.6 if item in cars else .93) and across<pad+(2.1 if item in cars else 1.): return true
	return false

func vary(ahead:int,seed_value:int):
	var rng:=RandomNumberGenerator.new()
	rng.seed=seed_value
	bends[ahead]=rng.randf_range(6.5,10.8)*(-1 if rng.randi()%2==0 else 1)
	shapes[ahead]=rng.randf_range(-1.,1.)
	surfaces[ahead]=fposmod(surfaces[(ahead+2)%3]+rng.randi_range(1,2),3)
	var gap:=rng.randf_range(51,105)
	var clearing_side:=1 if rng.randi()%2 else -1
	for spr in grove.sprites:
		if spr.get_parent()!=view: continue
		var z:float=spr.get_meta("road_z")
		if int(z/LENGTH)!=ahead: continue
		var x:float=spr.get_meta("offset_x")
		var open:=signf(x)==clearing_side and absf(fposmod(z,LENGTH)-gap)<17.
		var shift:=rng.randf_range(0,3.8) if absf(x)>6 else rng.randf_range(0,.65)
		if open and absf(x)>6: shift+=9
		if absf(x)>6:
			# Thin the near row in short runs. Keep the distant treeline.
			var group:=sin(z*.127+ahead*2.7+signf(x)*1.6)
			shift+=smoothstep(.25,.97,group)*5.5
		spr.position.x=x+signf(x)*shift+curve(z)

# v73: must match hill() in the PAVEMENT shader.
func hill(along:float)->float:
	along=fposmod(along,468.)
	var local:=fposmod(along,156.)
	var near:=minf(local,156.-local)
	var span:=smoothstep(14.,34.,absf(local-96.)) if int(along/156.)==crossing else 1.
	var a:=TAU*along/468.
	return (1.7*sin(a*3.+.7)+.8*sin(a*7.+2.1))*smoothstep(28.,62.,near)*span

func curve(z:float)->float:
	var t:=clampf((fposmod(z,LENGTH)-32.)/92.,0,1)
	var i:=int(fposmod(z,468.)/LENGTH)
	return bends[i]*pow(sin(t*PI),2)*(1.-absf(shapes[i])*.65+shapes[i]*1.52*cos(t*PI))

func position_road(d:float):
	var travel:=slot*LENGTH+d
	travelled=travel
	cam.position.x=curve(travel)+1.15
	var steering:=atan((curve(travel+3)-curve(travel-3))/6.)
	cam.rotation.y=-steering+turn_yaw
	cam.position.x+=turn_shift
	steer=clampf((curve(travel+5.)-2.*curve(travel)+curve(travel-5.))*.65,-.56,.56)
	# v73: over the crest and down: the world moves, the camera pitches.
	var ch:=hill(travel)
	var slope:=(hill(travel+5.)-hill(travel-5.))/10.
	cam.rotation.x=deg_to_rad(-2.28)+atan(slope)*.8
	# v74: a soft tire: the camper leans and pulls, and you feel every seam.
	var soft:bool=host!=null and host.survival!=null and host.survival.jobs.tyre>=60
	cam.rotation.z=(deg_to_rad(.7)+sin(travel*1.7)*deg_to_rad(.35)) if soft else 0.
	if soft: cam.position.x+=.18
	if rolling and rolling.render_target_update_mode==SubViewport.UPDATE_ALWAYS:
		var axes:=cam.basis*Basis(Vector3.UP,PI)
		var pose:=Transform3D(axes,cam.position-axes*Vector3(.1,1.72,2.72))
		mirror_eye.transform=Transform3D(cam.basis*Basis(Vector3.UP,PI)*Basis(Vector3.RIGHT,-.085),cam.position+cam.basis.z*5.)
		project_pane(rolling_eye,pose,host.get_meta("cab_side"),Vector2(1.5,1.75),.18)
	asphalt.set_shader_parameter("cam_h",ch)
	asphalt.set_shader_parameter("bends",bends)
	asphalt.set_shader_parameter("routes",surfaces)
	asphalt.set_shader_parameter("shapes",shapes)
	asphalt.set_shader_parameter("travel",travel)
	for i in rails.size():
		var rail:Node3D=rails[i]
		rail.visible=crossing>=0
		if crossing<0: continue
		var z:=crossing*LENGTH+84.+2.*(i%13)
		var dy:=hill(z+1.)-hill(z-1.)
		rail.position=Vector3(-3.92 if i<13 else 3.92,(hill(z+1.)+hill(z-1.))*.5-ch,travel-z)
		rail.rotation.x=atan(dy*.5)
		rail.scale.z=sqrt(1.+dy*dy*.25)
	for s in grove.sprites:
		if s.get_parent()==view:
			s.position.z=-fposmod(float(s.get_meta("road_z"))-travel+64,468)+64
			s.position.y=float(s.get_meta("base_y",0.0))+hill(travel-s.position.z)-ch
			s.visible=s.position.z > -108 and s.position.z < 60 and not s.get_meta("reserved",false)
			if s.visible:
				var falloff:=smoothstep(14.,96.,absf(s.position.z))
				var stand:float=s.get_meta("stand",1.)
				s.modulate=roadside_tint*Color(stand,stand,stand).lerp(Color(.72,.82,.92),falloff*.79)
				s.transparency=smoothstep(92.,107.,-s.position.z) if s.position.z<0 else smoothstep(44.,59.,s.position.z)
	for n in props:
		var rz:float=n.get_meta("road_z")
		n.position.z=-fposmod(rz-travel+64,468)+64
		n.position.x=float(n.get_meta("offset_x"))+curve(rz)
		n.position.y=float(n.get_meta("base_y",0.0))+hill(travel-n.position.z)-ch
		n.rotation.y=-atan((curve(rz+3)-curve(rz-3))/6.)+float(n.get_meta("yaw",0.0))
		n.visible=n.position.z > -150 and n.get_meta("on",true) and not in_channel(rz)
		if n.visible and n in roamers: roam(n)
		elif n in roamers: n.get_child(0).position=Vector3.ZERO
		if n.visible and n in walkers:
			var t:=Time.get_ticks_msec()*.001+rz
			if n.get_child(0).has_method("unlit"):
				# It hears the engine: turned towards the road, a step at a time.
				var from:float=signf(float(n.get_meta("offset_x")))
				n.get_child(0).rotation.y=lerpf(from*1.2,from*2.4,smoothstep(-40.0,-4.0,n.position.z))
				n.position.x-=from*.9*smoothstep(-60.0,-3.0,n.position.z)
				continue
			var figure:Sprite3D=n.get_child(0)
			figure.position.x=.055*sin(t*1.35)
			figure.position.y=.9+.011*absf(sin(t*1.35))
			figure.flip_h=n.position.x<cam.position.x

# v0.92: two police cars go past on the way home, lights on, towards the town.
var travelled:=0.0
var police:=[]
var police_at:=-1.0
func patrol(when:float):
	police_at=when
	if not police.is_empty(): return
	for i in 2:
		var c:=car("d8dcdc",false)
		cube(c,Vector3(0,.80,0),Vector3(1.86,.16,2.6),"23385e")
		for side in [-1,1]:
			var lens:=cube(c,Vector3(side*.32,1.55,0),Vector3(.5,.14,.24),"3050ff" if side<0 else "ff3020")
			var glow:=StandardMaterial3D.new()
			glow.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
			lens.material_override=glow
			var l:=OmniLight3D.new()
			l.light_color=Color("4066ff") if side<0 else Color("ff4030")
			l.omni_range=9.0
			l.position=Vector3(side*.5,1.9,0)
			c.add_child(l)
			c.set_meta("lens_l" if side<0 else "lens_r",glow)
			c.set_meta("lamp_l" if side<0 else "lamp_r",l)
		view.add_child(c)
		police.append(c)

func run_patrol(time:float):
	for i in police.size():
		var c:Node3D=police[i]
		var t:=time-police_at-i*.9
		c.visible=police_at>=0.0 and t>0.0 and t<6.0
		if not c.visible: continue
		var gap:=-9.0+9.0*t+3.2*t*t
		var z:=travelled+gap
		c.position=Vector3(curve(z)-1.75+1.9*smoothstep(2.2,4.0,t),hill(z)-hill(travelled),-gap)
		c.rotation.y=-atan((curve(z+3)-curve(z-3))/6.)
		var beat:=int(time*7.0+i)%2==0
		for side in [-1,1]:
			var on:bool=beat==(side<0)
			var tone:=Color("5c7dff") if side<0 else Color("ff5a44")
			(c.get_meta("lens_l" if side<0 else "lens_r") as StandardMaterial3D).albedo_color=tone if on else tone.darkened(.75)
			(c.get_meta("lamp_l" if side<0 else "lamp_r") as OmniLight3D).light_energy=3.2 if on else 0.0

# The crows lift off the asphalt, the fox runs for the trees, the moose only looks.
var roamers:=[]
func roam(n:Node3D):
	var one:Node3D=n.get_child(0)
	var gap:float=-n.position.z
	var side:float=one.get_meta("side")
	match str(one.get_meta("kind")):
		"moose":
			if gap<48.0:
				one.play("Idle",.4)
				one.watch(cam.global_position)
			else: one.play("Eat",0.0)
		"fox":
			var u:=clampf((34.0-gap)/26.0,0,1)
			one.position=Vector3(side*7.0*u,0,-2.0*u)
			if u>0.0:
				one.rotation.y=lerp_angle(one.rotation.y,side*1.3,.2)
				one.play("Run",.15)
			else:
				one.play("Idle",.2)
				if gap<60.0: one.watch(cam.global_position)
		_:
			var u:=clampf((30.0-gap)/24.0,0,1)
			one.position=Vector3(side*8.0*u*u,6.5*u,-7.0*u)
			if u>0.0:
				one.rotation.y=lerp_angle(one.rotation.y,atan2(side*1.0,-1.0),.25)
				one.play("Fly",.08,1.2)
			else: one.play("Peck",0.0)

# v71 (Agge): the last seconds of a drive happen in the camp's own world: you
# see the road, slow down, turn onto the track and stop where you then stand.
const APPROACH:=9.0
const DEPART:=6.4
const BACK:=2.0   # v0.93: of those, this long backing off the parking spot
var approaching:=false
var departing:=false
var depart_u:=0.0

# Cubic Hermite. Match cruise speed on entry and arrive at rest.
func arrival(p:float)->float:
	return p*(1.55+p*(-.1-.45*p))

# v0.93: metres down the road at x (0..1) of the open road. Leaves at the
# speed you pulled out with and reaches the speed the turn-in begins with.
func along(x:float)->float:
	return 22.+134.*x*(.72+.28*x)

func switch_u()->float:
	return 1.0-APPROACH/duration if duration>APPROACH*1.5 else .91

# Keep the last rendered frame alive until the new viewport has drawn.
func bridge(previous:SubViewport,time:float):
	handover.set_shader_parameter("previous",previous.get_texture())
	handover.set_shader_parameter("progress",0.)
	handover_start=time
	panel.material_overlay=handover

# The last frame of a view, kept while the same view shows something else.
var turned_out:=false
func hold_picture(time:float):
	if DisplayServer.get_name()=="headless": return
	var img:Image=window.get_texture().get_image()
	if img==null or img.is_empty(): return
	handover.set_shader_parameter("previous",ImageTexture.create_from_image(img))
	handover.set_shader_parameter("progress",0.)
	handover_start=time
	panel.material_overlay=handover

# v0.93: the thing on the horizon where you are going shows over the trees
# before you get there.
var ahead_far:Sprite3D
func ahead_plate(kind:String,stop:int):
	var s=host.survival
	var name:String=preload("res://outlook.gd").far_for(stop,int(s.run_salt),int(host.day))
	if ahead_far==null:
		ahead_far=Sprite3D.new()
		ahead_far.pixel_size=.2
		ahead_far.texture_filter=BaseMaterial3D.TEXTURE_FILTER_NEAREST
		view.add_child(ahead_far)
	ahead_far.texture=null if name=="none" else preload("res://outlook.gd").paint(name)
	ahead_far.set_meta("side",(-1. if posmod(hash([int(s.run_salt),stop]),2)==0 else 1.)*2.6)

func place_ahead(x:float):
	if ahead_far==null or ahead_far.texture==null: return
	# It stands still while the road bends, and grows a little.
	ahead_far.position=Vector3(cam.position.x+float(ahead_far.get_meta("side"))+cam.rotation.y*-60.,lerpf(10.5,14.5,x),-104)
	ahead_far.transparency=1.-smoothstep(.3,.7,x)
	ahead_far.modulate=distant.modulate*Color(.82,.85,.9)

func tick(time:float):
	if handover_start>=0.:
		var blend:=smoothstep(.035,.31,time-handover_start)
		handover.set_shader_parameter("progress",blend)
		if blend>=1.:
			panel.material_overlay=null
			handover_start=-1.
	var u:=clampf(time/duration,0,1)
	var sw:=switch_u()
	if u<depart_u:
		if not departing:
			departing=true
			window.render_target_update_mode=SubViewport.UPDATE_ALWAYS
			side_view.render_target_update_mode=SubViewport.UPDATE_ALWAYS
			# v74 (weak PCs): the road isn't on the glass yet while you pull out.
			view.render_target_update_mode=SubViewport.UPDATE_DISABLED
		var c0=host.outdoor
		if time<BACK:
			# Back off the spot, wheel over.
			var q:=smoothstep(0.,1.,time/BACK)
			eye.near=lerpf(3.,.3,smoothstep(0,.2,q))
			place_eye(c0.approach.at(1.0-5.2*q/c0.approach.total))
			steer=-.5*sin(q*PI)
			return
		if not turned_out:
			# The turn itself is a blink: the old picture dissolves into the new.
			turned_out=true
			hold_picture(time)
		var t:=time-BACK
		var span:=DEPART-BACK
		# From standing still to nine metres a second.
		var d:=.5*(9.4/span)*t*t
		eye.near=.3
		place_eye(c0.approach.leaving(d))
		var a:Vector3=c0.approach.leaving(d+2.).basis.z
		var b:Vector3=c0.approach.leaving(maxf(0.,d-2.)).basis.z
		steer=clampf(b.signed_angle_to(a,Vector3.UP)*1.4,-1.,1.)
		return
	if u<sw:
		approaching=false
		if departing and showing_camp: bridge(window,time)
		show_road()
		var x:=(u-depart_u)/(sw-depart_u)
		# v73: you are already in the lane when the road comes into view, not
		# parked on the grass in a lay-by.
		position_road(along(x))
		place_ahead(x)
		if not police.is_empty(): run_patrol(time)
		return
	if not approaching:
		approaching=true
		bridge(view,time)
		view.render_target_update_mode=SubViewport.UPDATE_DISABLED
		begin_approach()
	var p:=clampf((u-sw)/(1.0-sw),0,1)
	var s:=arrival(p)
	blink(p<.8 and fmod(time,.7)<.35)
	var c=host.outdoor
	if c.approach!=null:
		eye.near=lerpf(.3,3.,smoothstep(.82,1.0,p))
		place_eye(c.approach.at(s))
		var ahead:Vector3=c.approach.at(s+.024).basis.z
		var behind:Vector3=c.approach.at(s-.024).basis.z
		steer=clampf(behind.signed_angle_to(ahead,Vector3.UP)*1.5,-1.05,1.05)*(1.-smoothstep(.91,1.,p))

# How fast the camper is going at time t (0..1), for the engine and the sway.
func speed_at(time:float)->float:
	if duration<=0: return 0.0
	var u:=clampf(time/duration,0,1)
	var sw:=switch_u()
	if u<depart_u:
		if time<BACK: return .2*sin(PI*time/BACK)
		return .58*(time-BACK)/(DEPART-BACK)
	if u<sw: return .58+.42*clampf((u-depart_u)/(sw-depart_u),0,1)
	var p:=clampf((u-sw)/(1.0-sw),0,1)
	return (1.55-.2*p-1.35*p*p)/1.55

func blink(on:bool):
	if host==null or not host.has_meta("blinker"): return
	var m:StandardMaterial3D=host.get_meta("blinker")
	m.albedo_color=Color("62e070") if on else Color("1f3a22")

func begin_approach():
	mirror_view.render_target_update_mode=SubViewport.UPDATE_DISABLED
	rolling.render_target_update_mode=SubViewport.UPDATE_DISABLED
	snapshot=""
	draw_camp(host,kinds[(slot+1)%3],next_stop)
	window.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	side_view.render_target_update_mode=SubViewport.UPDATE_ALWAYS

func place_eye(pose:Transform3D):
	place_back(pose)
	rear_view.render_target_update_mode=SubViewport.UPDATE_ONCE
	project_pane(eye,pose,panel,panel.mesh.size,eye.near)
	project_pane(side_eye,pose,host.get_meta("cab_side"),Vector2(1.5,1.75),.18)

# Off-axis projection keeps the horizon continuous around the A-pillar.
func project_pane(camera:Camera3D,pose:Transform3D,glass:Node3D,span:Vector2,clip:float):
	var seat:=Vector3(.1,1.72,2.72)
	var axes:=glass.basis.orthonormalized()
	var delta:=axes.inverse()*(glass.position-seat)
	camera.global_transform=pose*Transform3D(axes,seat)
	var factor:=clip/-delta.z
	camera.set_frustum(span.y*factor,Vector2(delta.x,delta.y)*factor,clip,340.)

func stop():
	panel.material_overlay=null
	handover_start=-1.
	mirror_view.render_target_update_mode=SubViewport.UPDATE_DISABLED
	rear_view.render_target_update_mode=SubViewport.UPDATE_ONCE
	window.render_target_update_mode=SubViewport.UPDATE_ONCE
	side_view.render_target_update_mode=SubViewport.UPDATE_ONCE
	rolling.render_target_update_mode=SubViewport.UPDATE_DISABLED
	blink(false)
	slot=(slot+1)%3
	position_road(0)
	freeze_after_draw()

func freeze_after_draw():
	view.render_target_update_mode=SubViewport.UPDATE_ONCE
	await RenderingServer.frame_post_draw
	if is_instance_valid(view) and view.render_target_update_mode==SubViewport.UPDATE_ONCE:
		view.render_target_update_mode=SubViewport.UPDATE_DISABLED

var rear_view:SubViewport
var rear_eye:Camera3D
var door_view:SubViewport
var door_eye:Camera3D
var plate_region:=Rect2()
var mirror_view:SubViewport
var mirror_eye:Camera3D
var rolling:SubViewport
var rolling_eye:Camera3D
var roadside_tint:=Color.WHITE
var side_view:SubViewport
var side_eye:Camera3D
var window:SubViewport
var eye:Camera3D
var sunlight:DirectionalLight3D
var sky:ProceduralSkyMaterial
var snapshot:=""
var host
var next_stop:=0
var showing_camp:=false
const PREVIEW_LAYER:=8

func build_window(h):
	var dissolve:=Shader.new()
	dissolve.code="""
shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, depth_draw_never;
uniform sampler2D previous:source_color,filter_nearest,repeat_disable;
uniform float progress;
void fragment(){
	vec2 p=floor(UV*vec2(480.,158.));
	float d=fract(52.982*fract(dot(p,vec2(.06711,.005837))));
	if(d<progress)discard;
	ALBEDO=texture(previous,UV).rgb;
}
"""
	handover.shader=dissolve
	host=h
	window=SubViewport.new()
	window.size=Vector2i(720,237)
	window.world_3d=h.viewport.find_world_3d()
	window.render_target_update_mode=SubViewport.UPDATE_DISABLED
	h.add_child(window)
	eye=Camera3D.new()
	eye.cull_mask=PREVIEW_LAYER
	eye.far=340
	eye.environment=h.env.environment.duplicate()
	eye.environment.fog_enabled=true
	eye.environment.fog_sky_affect=0.
	eye.environment.sky=Sky.new()
	sky=ProceduralSkyMaterial.new()
	sky.sun_angle_max=0
	eye.environment.sky.sky_material=sky
	window.add_child(eye)
	side_view=SubViewport.new()
	side_view.size=Vector2i(168,196)
	side_view.world_3d=window.world_3d
	side_view.render_target_update_mode=SubViewport.UPDATE_DISABLED
	h.add_child(side_view)
	side_eye=Camera3D.new()
	side_eye.cull_mask=PREVIEW_LAYER
	side_eye.environment=eye.environment
	side_eye.far=340
	side_eye.fov=30
	side_view.add_child(side_eye)
	rolling=SubViewport.new()
	rolling.size=side_view.size
	rolling.world_3d=view.find_world_3d()
	rolling.render_target_update_mode=SubViewport.UPDATE_DISABLED
	h.add_child(rolling)
	rolling_eye=Camera3D.new()
	rolling_eye.environment=cam.environment
	rolling.add_child(rolling_eye)
	mirror_view=SubViewport.new()
	mirror_view.size=Vector2i(192,64)
	mirror_view.world_3d=view.find_world_3d()
	mirror_view.render_target_update_mode=SubViewport.UPDATE_DISABLED
	h.add_child(mirror_view)
	mirror_eye=Camera3D.new()
	mirror_eye.fov=23
	mirror_eye.far=57
	mirror_eye.environment=cam.environment
	mirror_view.add_child(mirror_eye)
	# v71: the rear window and the peephole look at the same camp from the
	# camper's real place and direction.
	rear_view=SubViewport.new()
	rear_view.size=Vector2i(480,300)
	rear_view.world_3d=window.world_3d
	rear_view.render_target_update_mode=SubViewport.UPDATE_DISABLED
	h.add_child(rear_view)
	rear_eye=Camera3D.new()
	rear_eye.cull_mask=PREVIEW_LAYER
	rear_eye.environment=eye.environment
	rear_eye.far=340
	rear_eye.fov=44
	rear_eye.near=1.0
	rear_view.add_child(rear_eye)
	door_view=SubViewport.new()
	door_view.size=Vector2i(640,360)
	door_view.world_3d=window.world_3d
	door_view.render_target_update_mode=SubViewport.UPDATE_DISABLED
	h.add_child(door_view)
	door_eye=Camera3D.new()
	door_eye.cull_mask=PREVIEW_LAYER
	door_eye.environment=eye.environment
	door_eye.far=340
	door_eye.fov=78
	door_eye.near=0.3
	door_view.add_child(door_eye)
	sunlight=DirectionalLight3D.new()
	sunlight.layers=PREVIEW_LAYER
	sunlight.light_cull_mask=PREVIEW_LAYER
	sunlight.shadow_enabled=true
	# v75 (audit): a pale diagonal band crossed the rear window and the door
	# view: the seam between two shadow splits. One orthogonal split, close.
	sunlight.directional_shadow_mode=DirectionalLight3D.SHADOW_ORTHOGONAL
	sunlight.directional_shadow_max_distance=70.0
	sunlight.sky_mode=DirectionalLight3D.SKY_MODE_LIGHT_ONLY
	sunlight.visible=false
	window.add_child(sunlight)

func show_road():
	if not showing_camp and rolling.render_target_update_mode==SubViewport.UPDATE_ALWAYS: return
	showing_camp=false
	view.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	window.render_target_update_mode=SubViewport.UPDATE_DISABLED
	side_view.render_target_update_mode=SubViewport.UPDATE_DISABLED
	var pane:Sprite3D=host.get_meta("cab_side")
	pane.texture=rolling.get_texture()
	pane.region_enabled=false
	pane.pixel_size=1.5/rolling.size.x
	rolling.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	mirror_view.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	sunlight.visible=false
	restore_plates(host)
	var mirror:Sprite3D=host.stage.frost.rear
	mirror.texture=mirror_view.get_texture()
	mirror.region_rect=Rect2(0,0,192,64)
	mirror.pixel_size=.45/192.
	var c=host.outdoor
	if not c.active: c.root.hide()
	var mat:StandardMaterial3D=panel.material_override
	mat.uv1_scale=Vector3.ONE
	mat.uv1_offset=Vector3.ZERO
	mat.albedo_texture=view.get_texture()
	snapshot=""
	# v74 (weak PCs): on the open road nobody looks at the camp views; stop
	# drawing them until the turn-in brings them back (begin_approach).
	window.render_target_update_mode=SubViewport.UPDATE_DISABLED
	side_view.render_target_update_mode=SubViewport.UPDATE_DISABLED

func refresh(h):
	if not panel or not h.is_node_ready() or h.outdoor.active or h.intro_active or h.survival==null: return
	if h.v4.driving:
		if duration<=0 or h.v4.drive_clock/duration<switch_u(): return
		draw_camp(h,kinds[(slot+1)%3],next_stop)
	else:
		draw_camp(h,kinds[slot],h.stop_number)

func draw_camp(h,k:String,stop_number:int):
	var c=h.outdoor
	var s=h.survival
	var key:=str([k,stop_number,h.energy,h.night,h.day,s.seasons.weather,s.seasons.winter,s.place.left("wood"),s.place.left("forage"),c.fire_lit,h.v4.driving])
	if snapshot==key and showing_camp:
		apply_views(h)
		return
	if not c.built: c.build()
	snapshot=key
	c.prepare_preview(k,stop_number,eye.environment,sky,sunlight)
	var pose:Transform3D=c.parking_pose()
	eye.near=3.0
	place_eye(pose)
	var pane:Sprite3D=h.get_meta("cab_side")
	pane.region_enabled=false
	pane.texture=side_view.get_texture()
	pane.pixel_size=1.5/side_view.size.x
	side_view.render_target_update_mode=SubViewport.UPDATE_ONCE
	sunlight.light_cull_mask=PREVIEW_LAYER
	sunlight.visible=true
	c.root.show()
	showing_camp=true
	var mat:StandardMaterial3D=panel.material_override
	mat.albedo_texture=window.get_texture()
	mat.uv1_scale=Vector3.ONE
	mat.uv1_offset=Vector3.ZERO
	window.render_target_update_mode=SubViewport.UPDATE_ONCE
	door_view.render_target_update_mode=SubViewport.UPDATE_ONCE
	apply_views(h)

func place_back(pose:Transform3D):
	# Rear window: from the back of the camper, looking back up the track.
	rear_eye.global_position=pose*Vector3(0,1.94,-4.7)
	rear_eye.global_basis=pose.basis*Basis.from_euler(Vector3(deg_to_rad(-11),0,0))
	# Peephole: from the door, at eye height, looking straight out.
	var hinge:Node3D=host.get_meta("side_door")
	var at:Vector3=hinge.position+hinge.get_child(0).position
	var out:Vector3=pose.basis.x.normalized()
	door_eye.global_position=pose*Vector3(at.x,1.62,at.z)+out*0.15
	door_eye.look_at(door_eye.global_position+out*10.0+Vector3(0,-1.2,0),Vector3.UP)

func apply_views(h):
	var panel:MeshInstance3D=h.stage.rear_panel
	if panel!=null:
		var q:Vector2=(panel.mesh as QuadMesh).size
		var want:=Vector2i(480,int(480.0*q.y/q.x))
		if rear_view.size!=want:
			rear_view.size=want
			rear_view.render_target_update_mode=SubViewport.UPDATE_ONCE
		panel.material_override.albedo_texture=rear_view.get_texture()
		if h.stage.rear_dirt!=null:
			var used:=1.-clampf(float(h.energy)/maxf(1.,float(h.survival.day_len)),0.,1.)
			h.stage.rear_dirt.set_shader_parameter("dusk",.72 if h.night else smoothstep(.45,1.,used)*.8)
			h.stage.rear_dirt.set_shader_parameter("rain",1. if h.survival.seasons.weather=="storm" else (.6 if h.survival.seasons.weather=="drizzle" else 0.))
	var mirror:Sprite3D=h.stage.frost.rear
	if mirror!=null:
		if plate_region==Rect2(): plate_region=mirror.region_rect
		mirror.texture=rear_view.get_texture()
		mirror.region_rect=Rect2(48,60,384,128)
		mirror.pixel_size=.45/384.
	h.peephole_picture.get_node("Background").texture=door_view.get_texture()

func restore_plates(h):
	var deep:bool=season>=3
	var back:Texture2D=h.stage.load_picture("frost_bagudsigt" if deep else "bagudsigt")
	var panel:MeshInstance3D=h.stage.rear_panel
	if panel!=null: panel.material_override.albedo_texture=back
	var mirror:Sprite3D=h.stage.frost.rear
	if mirror!=null and plate_region!=Rect2():
		mirror.texture=back
		mirror.region_rect=plate_region
	h.peephole_picture.get_node("Background").texture=h.stage.load_picture("frost_kighul" if deep else "kighul")

func tint(daylight:Color):
	# Exposure is already applied in both worlds. Never darken a pane twice.
	return Color.WHITE if showing_camp or host.v4.driving else daylight



# v72: the road has the day's weather too. Fog closes the road in, a storm
# darkens it and drives rain at the glass, drizzle hangs a grey veil.
var rain_fx:CPUParticles3D
var base_bg:=Color("87979e")
func weather(s)->void:
	if cam==null or cam.environment==null: return
	var e:Environment=cam.environment
	var w:String=str(s.seasons.weather)
	e.fog_enabled=true
	e.fog_sky_affect=0.
	e.fog_light_color=Color("89989d") if w=="fog" else Color("778895")
	e.fog_density={"fog":.024,"storm":.019,"drizzle":.012}.get(w,.004)
	e.background_color=base_bg.darkened(.15) if w=="storm" else (base_bg.lerp(Color("a9b3b6"),.5) if w=="fog" else base_bg)
	e.ambient_light_energy=.55 if w=="storm" else .82
	# v73: the time of day colours the road: cool at dawn, gold in the evening,
	# dim and red at dusk. Grey weather mutes it.
	var part:int=s.daylight_index(maxi(1,int(s.h.energy))) if s.h!=null else 2
	var tints:=[Color(.80,.80,.90),Color(.96,.97,.98),Color(1,1,1),Color(1,.96,.88),Color(1,.82,.62),Color(.66,.52,.50)]
	var t:Color=tints[clampi(part,0,5)]
	if w in ["fog","storm","drizzle"]: t=t.lerp(Color(.9,.92,.94),.6)
	e.background_color*=t
	# v0.93: the same sky over the road as over the camp.
	if eye!=null and eye.environment!=null and eye.environment.sky!=null:
		e.sky=eye.environment.sky
		e.background_mode=Environment.BG_SKY
		e.background_energy_multiplier=.92
	asphalt.set_shader_parameter("tint",Vector3(t.r,t.g,t.b))
	var base:=Color("abb9bf") if season>=3 else Color("b4b8a7")
	for spr in grove.sprites:
		if spr.get_parent()==view: spr.modulate=base*t
	roadside_tint=base*t
	for walker in walkers:
		if walker.get_child(0).has_method("unlit"): walker.get_child(0).unlit(t*Color("a7aaaa"))
		else: walker.get_child(0).modulate=t*Color("a7aaaa")
	if distant!=null: distant.modulate=t.lerp(Color.WHITE,.3)
	if rain_fx==null:
		rain_fx=CPUParticles3D.new()
		var q:=QuadMesh.new()
		q.size=Vector2(.018,.55)
		var m:=StandardMaterial3D.new()
		m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
		m.albedo_color=Color(.8,.86,.9,.22)
		m.billboard_mode=BaseMaterial3D.BILLBOARD_FIXED_Y
		q.material=m
		rain_fx.mesh=q
		rain_fx.amount=700
		rain_fx.lifetime=.7
		rain_fx.emission_shape=CPUParticles3D.EMISSION_SHAPE_BOX
		rain_fx.emission_box_extents=Vector3(9,4,9)
		rain_fx.position=Vector3(0,3,-9)
		rain_fx.direction=Vector3(0,-1,.5)
		rain_fx.spread=4
		rain_fx.gravity=Vector3(0,-9,0)
		rain_fx.initial_velocity_min=9
		rain_fx.initial_velocity_max=12
		rain_fx.local_coords=true
		cam.add_child(rain_fx)
	rain_fx.emitting=w in ["storm","drizzle"] and not s.seasons.winter
	rain_fx.visible=rain_fx.emitting
	rain_fx.amount=480 if w=="storm" else 200

# ---------- v75: a road block ----------
# Two wrecks wedged across the lanes, or a spruce down over the road. The drive
# slows and stops in front of it (visuals_v4.drive_now); what happens next is
# the player's choice (survival.roadblock).
var turn_yaw:=0.0
var turn_shift:=0.0
var block:Node3D

func road_d(time:float)->float:
	var u:=clampf(time/duration,0,1)
	var sw:=switch_u()
	var x:=clampf((u-depart_u)/(sw-depart_u),0,1)
	return along(x)

func place_block(h,kind:String,time:float):
	clear_block()
	block=Node3D.new()
	# v76: real low-poly models (asset_pipeline/proposals/v76/build_roadblock.py),
	# textures painted at 32-128 px and drawn with nearest filtering.
	if kind=="tree":
		var t:=block_model("spruce_down",Vector3(.2,0,0),-4.0)
		block.add_child(t)
	else:
		block.add_child(block_model("wreck_open",Vector3(-1.4,0,.2),156.0))
		block.add_child(block_model("wreck_burnt" if randf() < 0.6 else "wreck_rust",Vector3(2.4,0,1.6),31.0))
		block.add_child(block_model("warning_triangle",Vector3(-.6,0,6.0),4.0))
	var rz:=slot*LENGTH+road_d(time)+13.0
	prop_at(block,1.1,rz)
	return block

func block_model(name:String,at:Vector3,yaw:float)->Node3D:
	var scene:PackedScene=load("res://models/roadblock/%s.glb"%name)
	var n:Node3D=scene.instantiate()
	n.position=at
	n.rotation_degrees.y=yaw
	pixel_materials(n)
	return n

func pixel_materials(n:Node):
	if n is MeshInstance3D:
		var mi:MeshInstance3D=n
		for i in mi.mesh.get_surface_count():
			var m=mi.mesh.surface_get_material(i)
			if m is BaseMaterial3D:
				var c:BaseMaterial3D=m.duplicate()
				c.texture_filter=BaseMaterial3D.TEXTURE_FILTER_NEAREST
				c.roughness=1.0
				c.metallic_specular=0.1
				mi.set_surface_override_material(i,c)
	for c in n.get_children():
		pixel_materials(c)

# v76: the logging track: young spruce close on both sides, so the camper
# squeezes between them for a while.
var track:Array=[]
func track_trees(h,time:float):
	var tex:Texture2D=h.stage.load_picture("forest_tree_spruce_tall")
	if tex==null: return
	var rz0:=slot*LENGTH+road_d(time)
	for i in 22:
		for side in [-1,1]:
			var sp:=Sprite3D.new()
			sp.texture=tex
			sp.pixel_size=randf_range(4.5,7.0)/tex.get_height()
			sp.texture_filter=BaseMaterial3D.TEXTURE_FILTER_NEAREST
			sp.alpha_cut=SpriteBase3D.ALPHA_CUT_DISCARD
			sp.billboard=BaseMaterial3D.BILLBOARD_FIXED_Y
			sp.shaded=false
			sp.modulate=Color(.62,.68,.62)
			sp.position.y=tex.get_height()*sp.pixel_size*.5-.2
			var n:=Node3D.new()
			n.add_child(sp)
			prop_at(n,1.1+side*randf_range(2.4,3.2),rz0+6.0+i*2.6+randf_range(-.6,.6))
			track.append(n)

func clear_track():
	for n in track:
		if is_instance_valid(n):
			props.erase(n)
			n.queue_free()
	track.clear()

# v76: what turned back meets: figures standing on the road, more behind them.
func horde_ahead(h,time:float)->Array:
	var out:=[]
	var rz0:=slot*LENGTH+road_d(time)
	# v87: the near ones are figures coming at you.
	var undead=preload("res://undead.gd")
	if undead.available():
		var rng:=RandomNumberGenerator.new()
		rng.randomize()
		for i in 12:
			var z:Node3D=undead.make(rng,rng.randf_range(.82,.92)).root
			var far:=9.0+i*1.9+rng.randf_range(0,1.2)
			var n:=Node3D.new()
			n.add_child(z)
			prop_at(n,1.1+rng.randf_range(-3.8,3.8),rz0+far)
			z.rotation.y=PI+rng.randf_range(-.25,.25)
			z.unlit(Color(.7,.72,.74).darkened(clampf((far-9.0)/70.0,0,.6)))
			z.play(z.gait if i%3 else "Chase",0.0,rng.randf_range(.7,1.1))
			out.append(n)
			track.append(n)
	# v89: the far ones are pictures of three living figures, walking.
	for k in 3:
		var live=preload("res://live.gd").new()
		h.add_child(live)
		var one:Node3D=undead.make(h.rng,.88).root
		one.play(one.gait,0.0,.75+.15*k)
		live.stage(one,Vector2i(96,120))
		live.profile(180.0,2.0)
		var tex:Texture2D=live.get_texture()
		for i in 14:
			var sp:=Sprite3D.new()
			sp.texture=tex
			sp.pixel_size=randf_range(1.6,1.95)/tex.get_height()
			sp.position.y=tex.get_height()*sp.pixel_size*.5
			sp.billboard=BaseMaterial3D.BILLBOARD_FIXED_Y
			sp.texture_filter=BaseMaterial3D.TEXTURE_FILTER_NEAREST
			sp.alpha_cut=SpriteBase3D.ALPHA_CUT_DISCARD
			sp.flip_h=randf()<.5
			var far:=randf_range(32.0 if out.size()>=12 else 9.0,60.0)
			sp.modulate=Color(.7,.72,.74).darkened(clampf((far-9.0)/70.0,0,.6))
			var n:=Node3D.new()
			n.add_child(sp)
			prop_at(n,1.1+randf_range(-4.2,4.2),rz0+far)
			out.append(n)
			track.append(n)
			if i==0: n.tree_exiting.connect(live.queue_free)
	return out

func clear_block():
	clear_track()
	if block!=null and is_instance_valid(block):
		props.erase(block)
		block.queue_free()
	block=null
	turn_yaw=0.0
	turn_shift=0.0

# v0.93: the engine works through three gears. How hard it is turning, for the
# sound and the needle.
func revs(time:float)->float:
	var s:=speed_at(time)
	var backing:=depart_u>0. and time<BACK
	if backing: return .35+s*2.2
	for gear in [[.0,.24],[.24,.62],[.62,1.2]]:
		if s<gear[1]: return lerpf(.42,1.,(s-gear[0])/(gear[1]-gear[0]))*(.8 if gear[0]<.1 else 1.)
	return 1.

# A hole in the road now and then: always at the same place in a drive.
func bumps()->Array:
	var r:=RandomNumberGenerator.new()
	r.seed=int(host.survival.run_salt)*7+next_stop*131
	var out:Array=[]
	var t:=DEPART+1.2
	while t<duration-APPROACH+3.:
		t+=r.randf_range(2.4,5.2)
		out.append([t,r.randf_range(.5,1.)])
	return out

func suspension(time:float)->float:
	var left:=duration-time
	var rut:=smoothstep(0.,.9,left)*(1.-smoothstep(3.4,4.2,left))
	return rut*(.013*sin(left*10.)+.007*sin(left*15.3))-.017*exp(-pow((left-3.7)*7.,2))
