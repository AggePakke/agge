extends RefCounted

# Cosmetic state belongs to the scene, never the save or survival RNG.
var step := -1
var rear: Sprite3D
var side: Sprite3D
var outside_flakes: Array[CPUParticles3D] = []
var clouds: Array[CPUParticles3D] = []
var caps: Array[ShaderMaterial] = []
var tracks: MeshInstance3D
var rear_tracks: MeshInstance3D
var routes := {}
var surfaces := {}
var last_air := ""

static func phase(h) -> int:
	var s = h.survival.seasons
	var age: int = h.day-s.winter_day
	if s.winter: return 4 if age>=2 else 3
	return 2 if age>=-3 else (1 if age>=-7 else 0)

func update(h):
	if h.intro_active or h.survival==null or h.survival.seasons==null: return
	var now := phase(h)
	var s = h.survival.seasons
	if now!=step:
		if step>=0: routes.clear()
		step = now
		var deep := step>=3
		var back: Texture2D = h.stage.load_picture("frost_bagudsigt" if deep else "bagudsigt")
		rear.texture = back
		side.texture = h.stage.load_picture("frost_forrude" if deep else "forrude")
		if h.has_meta("cab_side"): h.get_meta("cab_side").texture = side.texture
		h.peephole_picture.get_node("Background").texture = h.stage.load_picture("frost_kighul" if deep else "kighul")
		for panel in h.stage.exterior_panels:
			if panel!=h.stage.windshield_landscape: panel.material_override.albedo_texture = back
		if h.survival.place!=null: h.survival.place.set_windshield(h.v4.driving)
		trees(h.stage.grove,step)
		if step>=3 and rear_tracks==null:
			cloud(h.world,Vector3(0,2.7,5.51),Vector3(2.4,0.28,0.09),95,0.014)
			cloud(h.world,Vector3(0,2.9,-5.3),Vector3(1.7,0.28,0.5),105,0.018)
			cloud(h.world,Vector3(5.8,3.8,1.4),Vector3(2.6,0.6,3),170,0.019)
			rear_tracks = trail(h.world,true)
		last_air = ""
	if step<3:
		if clouds.is_empty() or last_air=="off": return
		last_air="off"
		if rear_tracks: rear_tracks.hide()
		if tracks: tracks.hide()
		for p in clouds:
			p.hide()
			p.emitting = false
		return
	var camp: bool = h.outdoor.active
	var key := str([camp,h.day,s.weather,h.night,h.energy,h.detail_mode,h.event_active])
	if key==last_air: return
	last_air = key
	var storm: bool = s.weather=="storm"
	var density := 1.0 if storm else (0.54 if step==3 or s.weather=="wind" else (0.22 if s.weather=="fog" else 0.0))
	for i in clouds.size():
		var p := clouds[i]
		var show: bool = (p in outside_flakes)==camp and density>0
		p.visible = show
		p.emitting = show
		if show:
			var count := maxi(1,roundi(p.get_meta("total")*density))
			if p.amount!=count: p.amount=count
			p.emitting = true
			p.direction = Vector3(1.7 if storm else (0.68 if s.weather=="wind" else 0.15),-1,0)
			p.gravity.x = 1.15 if storm else 0.03
			p.mesh.material.albedo_color = Color("72869e") if h.night else (Color("a7b3bd") if h.energy<=1 else Color("c2d0db"))
	var odd: bool = step==4 and posmod(hash([h.day,h.stop_number,int(h.survival.run_salt),721]),13)==0
	rear_tracks.visible = odd and h.detail_mode=="rear" and not camp and not h.event_active
	if tracks: tracks.visible = odd and camp and h.outdoor.kind=="woods" and not h.event_active and h.survival.trace.get("day",-1)!=h.day

func cloud(parent: Node3D,at: Vector3,extent: Vector3,count:int,width:float):
	var p := CPUParticles3D.new()
	p.amount = count
	p.set_meta("total",count)
	p.lifetime = 4.5
	p.preprocess = 4.5
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = extent
	p.spread = 12.0
	p.gravity = Vector3(0,-0.24,0)
	p.initial_velocity_min = 0.75
	p.initial_velocity_max = 1.3
	p.scale_amount_min = 0.58
	var q := QuadMesh.new()
	q.size = Vector2(width,width)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	q.material = m
	p.mesh = q
	p.position = at
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(p)
	clouds.append(p)
	if parent.name=="Camp": outside_flakes.append(p)
	p.emitting=false
	p.hide()
	last_air = ""

func trail(parent: Node3D,behind: bool) -> MeshInstance3D:
	var im := Image.create(64,256,false,Image.FORMAT_RGBA8)
	for i in 12:
		var y := 10+i*21
		var x := 30+roundi(7*sin(i*0.43))+(-5 if i%2 else 5)
		var w := 3+i/4 if behind else 4
		for row in w*3:
			if row==w: continue
			var edge := int(row==0 or row==w*3-1)
			im.fill_rect(Rect2i(x+edge,y+row,w-edge,1),Color("273343ac") if row>0 else Color("97adb999"))
	var q := MeshInstance3D.new()
	var surf := QuadMesh.new()
	surf.size = Vector2(0.86,0.58) if behind else Vector2(1.9,8.7)
	q.mesh = surf
	var m := StandardMaterial3D.new()
	m.albedo_texture = ImageTexture.create_from_image(im)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	q.material_override = m
	q.rotation.x = 0 if behind else -PI/2
	q.position = Vector3(0.2,1.60,-6.17) if behind else Vector3(1.15,0.032,5.3)
	q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(q)
	q.hide()
	return q

func trees(g,level:int):
	for spr in g.sprites:
		if not spr.has_meta("leaf") or spr.get_meta("leaf")==null: continue
		var base: Texture2D = spr.get_meta("leaf")
		var k: String = spr.get_meta("plant")
		var tree := "tree" in k or "spruce" in k
		var grass := "grass" in k or "fern" in k or "flower" in k
		if level==0 or (level<3 and tree and not ("birch" in k or "alder" in k)):
			spr.texture = base
			continue
		var id := str([base.get_instance_id(),level])
		if not routes.has(id):
			var im := base.get_image()
			if im.is_compressed(): im.decompress()
			im.convert(Image.FORMAT_RGBA8)
			var w := im.get_width()
			var height := im.get_height()
			var pixels := im.get_data()
			var depth := maxi(1,height/33) if tree else maxi(1,height/10)
			var birch := "birch" in k or "alder" in k
			for x in w:
				var exposed := 50
				var cap := 0
				for y in height:
					var j := (y*w+x)*4
					if pixels[j+3]<115:
						exposed+=1
						continue
					var red := int(pixels[j])
					var green := int(pixels[j+1])
					var blue := int(pixels[j+2])
					var n := ((x/3*167+y/4*83) ^ (x*7+y*13))%97
					if (birch or grass) and green>blue+6:
						if birch and level>=2 and green>=red and n<78:
							pixels[j+3]=0
							exposed+=1
							continue
						pixels[j]=mini(245,int(green*1.12))
						pixels[j+1]=int(green*0.81)
					if tree and level>=3 and green>55 and green>=red-4 and y>4 and green>int(pixels[j-w*4*4+1])+14 and n< (33 if level==3 else 62):
						cap=2+n%maxi(1,depth/2)
					if exposed>1:
						cap = 0
						if level>=3 and n<(68 if level==3 else 93): cap = 2+n%depth
					exposed=0
					if cap>0 and (not tree or green+5>=red):
						var light := mini(205,113+green/2+int(48.0*cap/depth)+n%16)
						pixels[j]=light-15
						pixels[j+1]=light-5
						pixels[j+2]=light+6
						cap-=1
					elif level>=3 and grass and y<height*(0.28 if level==3 else 0.50): pixels[j+3]=0
			im.set_data(w,height,false,Image.FORMAT_RGBA8,pixels)
			routes[id]=ImageTexture.create_from_image(im)
		spr.texture=routes[id]

# A shared top coat projected in world coordinates, so the adjacent ground tiles meet.
const SNOW := """
shader_type spatial;
render_mode depth_draw_opaque;
uniform float cover;
uniform float kind;
uniform vec3 origin;
varying vec3 pos;
varying float up;
void vertex(){
	pos = (MODEL_MATRIX*vec4(VERTEX,1.0)).xyz-origin;
	up = normalize(MODEL_NORMAL_MATRIX*NORMAL).y;
}
float hash(vec2 p){return fract(sin(dot(p,vec2(12.9898,78.233)))*43758.5453);}
float land(vec2 p){
	vec2 i=floor(p),f=fract(p);
	f=f*f*(3.0-2.0*f);
	return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+1.0),f.x),f.y);
}
void fragment(){
	vec2 p=floor(pos.xz*20.0)/20.0;
	float n=land(p*0.78)*0.46+land(p*3.2)*0.31+land(p*10.0)*0.14+hash(p)*0.09;
	float d=length(p-vec2(0,4.4));
	float path=(1.0-smoothstep(0.1,0.65,abs(p.x+sin(p.y*2.0)*0.1)))*step(p.y,4.3);
	float mask=cover+n-0.92;
	if(kind==0.0){mask-=0.34*path+0.59*(1.0-smoothstep(0.27,1.40,d+(n-0.5)*1.4));}
	if(kind==1.0){mask+=0.12;}
	if(kind==2.0){mask-=max(0.0,p.y-11.0)*0.28+0.15;}
	if(kind==3.0){mask-=0.65-abs(p.y-10.2)*0.71;}
	if(cover<0.0 || up<0.44 || mask<0.0){discard;}
	float s=floor(n*7.0)/7.0;
	vec3 snow=mix(vec3(0.37,0.46,0.54),vec3(0.88,0.91,0.93),s);
	if(kind>=2.0){snow=mix(vec3(0.16,0.25,0.31),snow,step(0.31,mask)*0.47+0.22);}
	ALBEDO=snow;
	ROUGHNESS=0.93;
}
"""
func coat(c):
	var shader := Shader.new()
	shader.code = SNOW
	for i in 4:
		var mat := ShaderMaterial.new()
		mat.shader = shader
		mat.set_shader_parameter("origin",c.ORIGIN)
		mat.set_shader_parameter("kind",float(i))
		caps.append(mat)
	# v0.94: the snow lies on the ground itself.
	c.terrain.ground_material().next_pass = caps[0]
	# v71: the ground on the road side too, but not the road itself.
	if c.approach != null:
		for spec in [[Vector2(220,10.0),Vector3(0,0.008,-15.0)],[Vector2(220,52.0),Vector3(0,0.008,-54.0)],
				[Vector2(65,20.36),Vector3(-77.5,0.008,0.2)],[Vector2(65,20.36),Vector3(77.5,0.008,0.2)]]:
			var more := MeshInstance3D.new()
			more.name = "SnowSurface"
			var pm := PlaneMesh.new()
			pm.size = spec[0]
			more.mesh = pm
			more.material_override = caps[0]
			more.position = spec[1]
			more.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			c.root.add_child(more)
	c.grass_mat.next_pass = caps[0]
	for m in c.bank_materials: m.next_pass = caps[0]
	for obj in c.root.find_children("*","MeshInstance3D",true,false):
		var m = obj.material_override
		if m==null: continue
		if m==c.water_mat or m==c.creek_mat:
			var ice: Material = caps[3 if obj.position.z<11 else 2]
			# Keep the original material for moving water.
			var sheet := MeshInstance3D.new()
			sheet.name = "ShoreIce"
			sheet.mesh = obj.mesh
			sheet.position = obj.position+Vector3.UP*0.012
			sheet.material_override = ice
			sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			obj.get_parent().add_child(sheet)
		elif m==c.hp.mats.roof or m in c.snow_tops:
			m.next_pass = caps[1]
	# v0.99: snow settles on the modelled things too. Their paint is shared
	# with the houses, so the ones out here get their own copy.
	var outside := {}
	for n in c.root.find_children("*","Node3D",true,false):
		if not n.has_meta("piece"): continue
		for mi in n.find_children("*","MeshInstance3D",true,false):
			for i in mi.mesh.get_surface_count():
				var m = mi.get_surface_override_material(i)
				if not m is StandardMaterial3D or m.shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED: continue
				if not outside.has(m):
					outside[m] = m.duplicate()
					outside[m].next_pass = caps[1]
				mi.set_surface_override_material(i,outside[m])
	for m in c.cover_materials: surfaces[m]=m.albedo_color
	cloud(c.root,Vector3(0,4.6,7),Vector3(11,0.9,9),1800,0.027)
	cloud(c.root,Vector3(0,5.3,21),Vector3(19,1,7),1750,0.046)
	tracks=trail(c.root,false)

var last_ground := -1
func camp_light(c,e,sky,sun):
	var level := phase(c.h)
	if caps.is_empty(): coat(c)
	if level!=last_ground: routes.clear()
	if level!=last_ground or c.grove.sprites.size()!=c.get_meta("tree_count",0):
		trees(c.grove,level)
		c.set_meta("tree_count",c.grove.sprites.size())
		last_ground = level
		for mat in caps: mat.set_shader_parameter("cover",[-1.0,-1.0,-1.0,0.53,0.75][level])   # v0.99: no white flakes on the ground before the winter is here
		for m in surfaces:
			m.albedo_color = surfaces[m] if level==0 else surfaces[m]*Color("e9b888" if level==1 else "cfb59e")
		for m in c.ridges:
			if not m.has_meta("ridge"): m.set_meta("ridge",m.albedo_texture)
			var original: Texture2D = m.get_meta("ridge")
			m.albedo_texture = hills(original,level)
		if c.grove.reflection: c.grove.reflection.set_shader_parameter("hills",c.ridges[0].albedo_texture)
	c.terrain.season(level,c.light_weather in ["drizzle","storm"])
	c.lapping.volume_db = -25.0 if level>=3 else -14.0
	if level>=3:
		if c.light_weather=="storm": e.fog_density = 0.024
		sun.light_color = sun.light_color.lerp(Color("b2c4d6"),0.45)
		sky.sky_top_color = sky.sky_top_color.lerp(Color("91aabb"),0.12 if c.h.night else 0.42)

func hills(original: Texture2D,level:int)->Texture2D:
	if level<2: return original
	var im := original.get_image()
	for x in im.get_width():
		var top := -1
		for y in im.get_height():
			var col := im.get_pixel(x,y)
			if col.a<0.5: continue
			if top<0: top=y
			var edge := y-top<2+int(4*sin(x*0.054)+3)
			var amount := 0.0
			if col.v>0.38 and edge: amount=0.36 if level==2 else 0.68
			elif level>2: amount=0.17 if col.v<0.33 else 0.33
			im.set_pixel(x,y,col.lerp(Color(0.67,0.75,0.80,col.a),amount))
	return ImageTexture.create_from_image(im)
