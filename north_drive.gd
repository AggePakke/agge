extends RefCounted

# A separate 3D world rendered at windshield resolution, frozen between drives.
var view: SubViewport
var cam: Camera3D
var asphalt: ShaderMaterial
var grove := preload("res://grove.gd").new()
var distant: Sprite3D
var panel: MeshInstance3D
var duration: float
var kinds:=["woods","woods","woods"]
var slot:=0
const LENGTH:=156.0
var bends:=Vector3(8.5,-10.0,5.6)
var season:=-1
var shapes:=Vector3(.32,-.65,.87)
var surfaces:=Vector3(2,0,1)
var initialized:=false

const PAVEMENT = """shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;
uniform bool snow;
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
	float a=6.2831853*along/468.;
	return (1.7*sin(a*3.+.7)+.8*sin(a*7.+2.1))*smoothstep(28.,62.,near_stop);
}
float grain(vec2 p){
	vec3 a=fract(vec3(p.xyx)*.1031);
	a+=dot(a,a.yzx+33.33);
	return fract((a.x+a.y)*a.z);
}
void vertex(){
	float depth=(1.-UV.y)*165.;
	VERTEX.y+=hill(mod(depth+travel,468.))-cam_h;
}
void fragment(){
	float depth=(1.-UV.y)*165.;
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
	float width=3.15-dirt*.55;
	if(edge>width) road=gravel;
	if(edge>width+.62) road=earth;
	// White edge lines and a broken yellow centre line.
	float paint=(1.-dirt)*(snow?.35:1.);
	if(abs(x-2.88)<.07 && g>.18 && paint>.2) road=mix(road,vec3(.80,.80,.74),paint);
	if(x<.075 && mod(p.y,9.)<3.2 && g>(snow?.7:.1)+dirt) road=mix(road,vec3(.80,.64,.30),paint);
	float bay=length(vec2((wx-8.)/8.2,(near_stop-2.)/23.));
	if(wx>3.1 && bay<.99+.045*n){
		road=snow?vec3(.57,.64,.68):mix(vec3(.38,.33,.25),earth,smoothstep(7.,10.,near_stop));
		float turn=1.1+6.6*(1.-smoothstep(1.,23.,abs(near_stop)));
		if(abs(abs(wx-turn)-.74)<.24+g*.12)road*=snow?.79:.86;
	}
	road*=.86+g*.16;
	ALBEDO=mix(road*tint,vec3(.34,.38,.39)*tint,smoothstep(30.,110.,depth)*.8);
}
"""

func build(h):
	view=SubViewport.new()
	view.size=Vector2i(480,158)
	view.own_world_3d=true
	view.render_target_update_mode=SubViewport.UPDATE_DISABLED
	h.add_child(view)
	cam=Camera3D.new()
	cam.fov=30
	cam.position=Vector3(1.1,1.83,0)
	cam.rotation_degrees.x=-3
	cam.far=210
	view.add_child(cam)
	var floor_mesh=MeshInstance3D.new()
	var plane=PlaneMesh.new()
	plane.size=Vector2(100,165)
	plane.subdivide_depth=165
	plane.subdivide_width=8
	floor_mesh.mesh=plane
	floor_mesh.position.z=-82.5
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
	s.shaded=false
	s.set_meta("road_z",z)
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

func car(paint:String,burnt:bool)->Node3D:
	# v75: a sedan with a sloped windscreen and rear glass, pillars, round
	# wheels and rust, so a wreck up close reads as a car and not as boxes.
	var c:=Node3D.new()
	var body:=paint if not burnt else "2f2925"
	var glass:="46555c" if not burnt else "100e0c"
	var trim:="3a3a38" if not burnt else "1a1714"
	cube(c,Vector3(0,.58,0),Vector3(1.76,.5,4.3),body)
	cube(c,Vector3(0,.86,-1.75),Vector3(1.7,.08,.8),body)
	cube(c,Vector3(0,.86,1.75),Vector3(1.7,.08,.7),body)
	cube(c,Vector3(0,1.34,-.2),Vector3(1.44,.07,1.45),body if not burnt else "3a2e26")
	var front:=cube(c,Vector3(0,1.09,-1.2),Vector3(1.4,.05,.72),glass)
	front.rotation_degrees.x=-44
	var back:=cube(c,Vector3(0,1.09,.78),Vector3(1.4,.05,.66),glass)
	back.rotation_degrees.x=48
	for x in [-.73,.73]:
		cube(c,Vector3(x,1.1,-.2),Vector3(.03,.42,1.45),glass)
		for z in [-.92,-.2,.5]: cube(c,Vector3(x*1.01,1.1,z),Vector3(.04,.46,.09),body)
	for zz in [-2.17,2.17]: cube(c,Vector3(0,.42,zz),Vector3(1.8,.16,.08),trim)
	cube(c,Vector3(0,.66,-2.16),Vector3(1.1,.18,.03),"2a2a28")
	if not burnt:
		for x in [-.62,.62]:
			cube(c,Vector3(x,.68,-2.17),Vector3(.32,.13,.04),"d8d2b0")
			cube(c,Vector3(x,.7,2.17),Vector3(.32,.12,.04),"8b2a22")
		cube(c,Vector3(0,.37,0),Vector3(1.78,.07,3.9),"5a3a22")
		cube(c,Vector3(.89,.62,1.2),Vector3(.02,.3,.8),"6a4428")
		# One door hangs open.
		var door:=cube(c,Vector3(-1.22,.8,.3),Vector3(.06,.62,1.0),paint)
		door.rotation_degrees.y=-38
	else:
		for at in [Vector3(.5,.88,-1.6),Vector3(-.4,.6,1.1),Vector3(.2,1.38,-.1)]:
			cube(c,at,Vector3(.6,.04,.5),"5e3520")
	for x in [-.8,.8]:
		for z in [-1.38,1.38]:
			var w:=MeshInstance3D.new()
			var cy:=CylinderMesh.new()
			cy.top_radius=.34; cy.bottom_radius=.34; cy.height=.24; cy.radial_segments=10
			w.mesh=cy
			var m:=StandardMaterial3D.new()
			m.albedo_color=Color("151515"); m.roughness=1
			w.material_override=m
			w.rotation_degrees.z=90
			w.position=Vector3(x,.34 if not burnt else .26,z)
			c.add_child(w)
			if not burnt: cube(c,Vector3(x*1.08,.34,z),Vector3(.03,.16,.16),"6b6b66")
	return c

func build_props(h):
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
	var tex:Texture2D=h.stage.load_picture("zombie_camp_hunched")
	for i in 3:
		if tex==null: break
		var s:=Sprite3D.new()
		s.texture=tex
		s.pixel_size=1.8/tex.get_height()
		s.position.y=.9
		s.billboard=BaseMaterial3D.BILLBOARD_FIXED_Y
		s.texture_filter=BaseMaterial3D.TEXTURE_FILTER_NEAREST
		s.alpha_cut=SpriteBase3D.ALPHA_CUT_DISCARD
		s.modulate=Color(.75,.78,.8)
		var holder:=Node3D.new()
		holder.add_child(s)
		prop_at(holder,(1 if i%2==0 else -1)*rng.randf_range(4.2,5.2),100.0+i*150.0)
		walkers.append(holder)

func populate(h):
	var rng=RandomNumberGenerator.new()
	rng.seed=710
	for side in [-1,1]:
		for i in 156:
			var z:float=1+i*3.0+rng.randf_range(-.45,.45)
			var seg:=int(z/156.)
			var local:=fposmod(z+78,156)-78
			if side>0 and absf(local)<21: continue
			var pool:Array=[["forest_tree_spruce_dense","forest_tree_pine_bent","forest_tree_spruce_tall"],["forest_tree_birch_cluster","forest_tree_alder_autumn","forest_tree_spruce_tall"],["forest_tree_dead_snag","forest_tree_pine_bent","forest_tree_spruce_dense"]][seg]
			var key:String=pool[rng.randi_range(0,2)]
			if seg!=1 or side<0 or absf(local)<45:
				plant(h,key,side*rng.randf_range(6.6,10.8),z,rng.randf_range(7,13))
			if i%2==0: plant(h,"forest_tree_spruce_dense",side*rng.randf_range(13,20),z+1,rng.randf_range(10,17))
			# v73: young spruce right at the ditch, so the forest crowds the road.
			if i%3==1 and absf(local)>30: plant(h,"forest_tree_spruce_dense",side*rng.randf_range(5.9,6.6),z+1.4,rng.randf_range(3.2,5.5))
			plant(h,"forest_boulder_large" if seg==2 and i%3==0 else ("gray_rock" if i%5==1 else "dry_grass"),side*rng.randf_range(4.5,5.4),z+.6,1.35 if seg==2 and i%3==0 else rng.randf_range(.27,.72))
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
	# Vary the road beyond the arrival while it is still outside the visible range.
	vary(ahead,int(s.run_salt)*17+h.stop_number*7121+ahead*391+target.hash())
	view.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	# Cars come and go; most drives meet no one on foot, some do.
	var rv:=RandomNumberGenerator.new()
	rv.seed=int(s.run_salt)*31+h.stop_number*977
	for c in cars: c.set_meta("on",rv.randf()<.55)
	var walk_odds:=.1 if h.day<3 else .3
	for w in walkers: w.set_meta("on",rv.randf()<walk_odds)
	weather(s)
	# v71: leaving a camp you first back out along the track you came in on.
	depart_u=0.0
	if not opening and showing_camp and h.outdoor.approach!=null and duration>DEPART+APPROACH+4.0:
		depart_u=DEPART/duration
	departing=false
	tick(0)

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
		spr.position.x=x+signf(x)*shift+curve(z)

# v73: must match hill() in the PAVEMENT shader.
func hill(along:float)->float:
	along=fposmod(along,468.)
	var local:=fposmod(along,156.)
	var near:=minf(local,156.-local)
	var a:=TAU*along/468.
	return (1.7*sin(a*3.+.7)+.8*sin(a*7.+2.1))*smoothstep(28.,62.,near)

func curve(z:float)->float:
	var t:=clampf((fposmod(z,LENGTH)-32.)/92.,0,1)
	var i:=int(fposmod(z,468.)/LENGTH)
	return bends[i]*pow(sin(t*PI),2)*(1.-absf(shapes[i])*.65+shapes[i]*1.52*cos(t*PI))

func position_road(d:float):
	var travel:=slot*LENGTH+d
	var near_stop:=minf(d,LENGTH-d)
	var pull:=1.-smoothstep(1.,23.,near_stop)
	cam.position.x=curve(travel)+1.1+6.6*pull
	var steering:=atan((curve(travel+3)-curve(travel-3))/6.)
	steering+=.21*pull+(.26 if d>LENGTH*.5 else -.26)*sin(PI*pull)
	cam.rotation.y=-steering+turn_yaw
	cam.position.x+=turn_shift
	# v73: over the crest and down: the world moves, the camera pitches.
	var ch:=hill(travel)
	var slope:=(hill(travel+5.)-hill(travel-5.))/10.
	cam.rotation.x=deg_to_rad(-3)+atan(slope)*.8
	# v74: a soft tire: the camper leans and pulls, and you feel every seam.
	var soft:bool=host!=null and host.survival!=null and host.survival.jobs.tyre>=60
	cam.rotation.z=(deg_to_rad(.7)+sin(travel*1.7)*deg_to_rad(.35)) if soft else 0.
	if soft: cam.position.x+=.18
	asphalt.set_shader_parameter("cam_h",ch)
	asphalt.set_shader_parameter("bends",bends)
	asphalt.set_shader_parameter("routes",surfaces)
	asphalt.set_shader_parameter("shapes",shapes)
	asphalt.set_shader_parameter("travel",travel)
	for s in grove.sprites:
		if s.get_parent()==view:
			s.position.z=-fposmod(float(s.get_meta("road_z"))-travel+2,468)+2
			s.position.y=float(s.get_meta("base_y",0.0))+hill(travel-s.position.z)-ch
			s.visible=s.position.z > -108
	for n in props:
		var rz:float=n.get_meta("road_z")
		n.position.z=-fposmod(rz-travel+2,468)+2
		n.position.x=float(n.get_meta("offset_x"))+curve(rz)
		n.position.y=float(n.get_meta("base_y",0.0))+hill(travel-n.position.z)-ch
		n.rotation.y=-atan((curve(rz+3)-curve(rz-3))/6.)+float(n.get_meta("yaw",0.0))
		n.visible=n.position.z > -150 and n.get_meta("on",true)

# v71 (Agge): the last seconds of a drive happen in the camp's own world: you
# see the road, slow down, turn onto the track and stop where you then stand.
const APPROACH:=8.0
const DEPART:=3.5
var approaching:=false
var departing:=false
var depart_u:=0.0

func switch_u()->float:
	return 1.0-APPROACH/duration if duration>APPROACH*1.5 else .91

func tick(time:float):
	var u:=clampf(time/duration,0,1)
	var sw:=switch_u()
	if u<depart_u:
		if not departing:
			departing=true
			window.render_target_update_mode=SubViewport.UPDATE_ALWAYS
			side_view.render_target_update_mode=SubViewport.UPDATE_ALWAYS
			# v74 (weak PCs): the road isn't on the glass yet while you pull out.
			view.render_target_update_mode=SubViewport.UPDATE_DISABLED
		var q:=u/depart_u
		var c0=host.outdoor
		place_eye(c0.approach.at(1.0-.4*q*q))
		eye.near=lerpf(9.0,.3,smoothstep(0,.2,q))
		position_road(0)
		return
	if u<sw:
		approaching=false
		if u>=maxf(depart_u,.09) or depart_u>0: show_road()
		var x:=(u-depart_u)/(sw-depart_u)
		# v73: you are already in the lane when the road comes into view, not
		# parked on the grass in a lay-by.
		position_road(22.+98.*x*(.35+.65*x))
		return
	if not approaching:
		approaching=true
		begin_approach()
	var p:=clampf((u-sw)/(1.0-sw),0,1)
	var s:=1.0-(1.0-p)*(1.0-p)
	blink(p<.8 and fmod(time,.7)<.35)
	var c=host.outdoor
	if c.approach!=null:
		place_eye(c.approach.at(s))
		eye.near=lerpf(.3,9.0,smoothstep(.82,1.0,p))

# How fast the camper is going at time t (0..1), for the engine and the sway.
func speed_at(time:float)->float:
	if duration<=0: return 0.0
	var u:=clampf(time/duration,0,1)
	var sw:=switch_u()
	if u<depart_u: return .22*sin(PI*u/depart_u)
	if u<sw: return .25+.75*clampf((u-depart_u)/(sw-depart_u),0,1)
	return 1.0-clampf((u-sw)/(1.0-sw),0,1)

func blink(on:bool):
	if host==null or not host.has_meta("blinker"): return
	var m:StandardMaterial3D=host.get_meta("blinker")
	m.albedo_color=Color("62e070") if on else Color("1f3a22")

func begin_approach():
	snapshot=""
	draw_camp(host,kinds[(slot+1)%3],next_stop)
	window.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	side_view.render_target_update_mode=SubViewport.UPDATE_ALWAYS

func place_eye(pose:Transform3D):
	var seat:=Vector3(.1,1.72,2.72)
	eye.global_position=pose*seat
	eye.global_basis=pose.basis*Basis.from_euler(Vector3(deg_to_rad(-3),PI,0))
	var pane:Sprite3D=host.get_meta("cab_side")
	side_eye.global_position=eye.global_position
	side_eye.look_at(pose*pane.position,Vector3.UP)

func stop():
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
	host=h
	window=SubViewport.new()
	window.size=Vector2i(640,360)
	window.world_3d=h.viewport.find_world_3d()
	window.render_target_update_mode=SubViewport.UPDATE_DISABLED
	h.add_child(window)
	eye=Camera3D.new()
	eye.cull_mask=PREVIEW_LAYER
	eye.far=340
	eye.environment=h.env.environment.duplicate()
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
	view.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	if not showing_camp: return
	showing_camp=false
	var pane:Sprite3D=host.get_meta("cab_side")
	pane.texture=host.stage.load_picture("frost_forrude" if season>=3 else "forrude")
	pane.region_enabled=true
	pane.pixel_size=1.5/pane.region_rect.size.x
	sunlight.visible=false
	restore_plates(host)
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
	place_eye(pose)
	eye.fov=47
	# v69: the camper never parks nose-first into a tree; whatever stands right
	# in front of the glass is not drawn.
	eye.near=9.0
	side_eye.near=3.0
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
	mat.uv1_scale=Vector3(1,.585,1)
	mat.uv1_offset=Vector3(0,.208,0)
	window.render_target_update_mode=SubViewport.UPDATE_ONCE
	place_back(pose)
	rear_view.render_target_update_mode=SubViewport.UPDATE_ONCE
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
	var mirror:Sprite3D=h.stage.frost.rear
	if mirror!=null:
		if plate_region==Rect2(): plate_region=mirror.region_rect
		mirror.texture=rear_view.get_texture()
		mirror.region_rect=Rect2(48,60,384,128)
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
	var shade:=1.0
	if host.v4.driving and duration>0:
		var u:float=host.v4.drive_clock/duration
		var first_cut:=depart_u if depart_u>0 else .09
		var distance_to_cut:=minf(absf(u-first_cut),absf(u-switch_u()))
		shade=smoothstep(.006,.032,distance_to_cut)
	return (Color.WHITE if showing_camp else daylight)*Color(shade,shade,shade)



# v72: the road has the day's weather too. Fog closes the road in, a storm
# darkens it and drives rain at the glass, drizzle hangs a grey veil.
var rain_fx:CPUParticles3D
var base_bg:=Color("87979e")
func weather(s)->void:
	if cam==null or cam.environment==null: return
	var e:Environment=cam.environment
	var w:String=str(s.seasons.weather)
	e.fog_enabled=w in ["fog","storm","drizzle"]
	e.fog_light_color=Color("8e9a9f") if w!="storm" else Color("4e575c")
	e.fog_density={"fog":.045,"storm":.022,"drizzle":.012}.get(w,0.0)
	e.background_color=base_bg.darkened(.45) if w=="storm" else (base_bg.lerp(Color("a9b3b6"),.5) if w=="fog" else base_bg)
	e.ambient_light_energy=.55 if w=="storm" else .82
	# v73: the time of day colours the road: cool at dawn, gold in the evening,
	# dim and red at dusk. Grey weather mutes it.
	var part:int=s.daylight_index(maxi(1,int(s.h.energy))) if s.h!=null else 2
	var tints:=[Color(.80,.80,.90),Color(.96,.97,.98),Color(1,1,1),Color(1,.96,.88),Color(1,.82,.62),Color(.66,.52,.50)]
	var t:Color=tints[clampi(part,0,5)]
	if w in ["fog","storm","drizzle"]: t=t.lerp(Color(.9,.92,.94),.6)
	e.background_color*=t
	asphalt.set_shader_parameter("tint",Vector3(t.r,t.g,t.b))
	var base:=Color("abb9bf") if season>=3 else Color("b4ad99")
	for spr in grove.sprites:
		if spr.get_parent()==view: spr.modulate=base*t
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
	return 22.+98.*x*(.35+.65*x)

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
	for pic in ["zombie_camp_hunched","zombie_camp","zombie_camp_alt"]:
		var tex:Texture2D=h.stage.load_picture(pic)
		if tex==null: continue
		for i in 14:
			var sp:=Sprite3D.new()
			sp.texture=tex
			sp.pixel_size=randf_range(1.6,1.95)/tex.get_height()
			sp.position.y=tex.get_height()*sp.pixel_size*.5
			sp.billboard=BaseMaterial3D.BILLBOARD_FIXED_Y
			sp.texture_filter=BaseMaterial3D.TEXTURE_FILTER_NEAREST
			sp.alpha_cut=SpriteBase3D.ALPHA_CUT_DISCARD
			sp.flip_h=randf()<.5
			var far:=randf_range(9.0,60.0)
			sp.modulate=Color(.7,.72,.74).darkened(clampf((far-9.0)/70.0,0,.6))
			var n:=Node3D.new()
			n.add_child(sp)
			prop_at(n,1.1+randf_range(-4.2,4.2),rz0+far)
			out.append(n)
			track.append(n)
	return out

func clear_block():
	clear_track()
	if block!=null and is_instance_valid(block):
		props.erase(block)
		block.queue_free()
	block=null
	turn_yaw=0.0
	turn_shift=0.0
