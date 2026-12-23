extends RefCounted
# Still Here v0.94: the ground in the camps. One height function per kind of
# place says how the land lies. The mesh you see, the feet of every plant, the
# prints, the animals and your own eyes all ask that same function, so nothing
# floats and nothing sinks. Worn paths, mud, leaves and needles are painted by
# the shader from what each vertex knows.
#
# Camp-local metres. You come out of the camper near (0,0), the fire is at
# (0,4.4), and the place itself lies ahead, along +z.
const Z0 := -10.0
const CREEK_Z := 10.2
const CREEK_Y := -0.27
const ROAD_Z := 15.2      # roadside: the old road on its bank
const ROAD_TOP := 0.46

var c
var noise := FastNoiseLite.new()
var track: Array[Vector2] = []
var meshes := {}
var tufts := {}
var mats := {}
var level := -1

# Where people have walked before you, per place: lines of points, width.
const PATHS := {
	"lake":[[[0,3],[-0.9,6.5],[-1.6,10.6]],[[0.4,5],[2.4,7.6],[3.15,10.6]]],
	"mountains":[[[0,3],[0.6,6.5],[1.2,9.2]],[[0,5],[-2.6,7],[-5.0,8.6]]],
	"house":[[[0,3],[-1.6,7.5],[-3.4,11.5],[-4.0,13.4]],[[-2.6,10.2],[-1.0,12.3]],[[0.5,5],[4,10],[6.6,17]]],
	"woods":[[[0,3],[0.8,7],[1.1,10],[1.6,14],[0.4,19],[2.0,26]]],
	"roadside":[[[0,3],[-1.6,6.6],[-3.4,8.8]],[[0,5],[2.4,8.2]]],
	"campground":[[[0,3],[-2.6,7],[-5.4,9.2]],[[0,5],[2.6,8],[4.4,10.2]],[[-5.4,9.2],[-1,11],[4.4,10.2],[9,12.5]],[[-1,11],[-0.6,18],[3,26]]],
}
const LITTER := {"lake":0.18,"mountains":0.16,"house":0.14,"woods":0.72,"roadside":0.2,"campground":0.5}
const ROLL := {"lake":0.16,"mountains":0.20,"house":0.10,"woods":0.30,"roadside":0.12,"campground":0.12}
# Soft rises and hollows: x, z, radius, metres.
const LUMPS := {
	"lake":[[-9.5,5.5,3.6,0.65],[9.5,6.2,3.4,0.5],[5.6,3.4,2.0,-0.12]],
	"mountains":[[-8.8,5.0,3.4,0.75],[8.6,5.6,3.4,0.6],[-3.4,16.5,4.5,0.7],[7,17,5,0.9]],
	"house":[[-10.5,5.0,3.4,0.4],[10,5.5,3.6,0.45]],
	"woods":[[-7.8,7.6,3.3,0.95],[7.4,8.4,3.1,0.8],[-3.6,12.6,2.6,0.55],[5.0,14.0,3.0,0.7],[3.6,1.6,2.0,-0.14],[-4.2,3.4,1.8,-0.12]],
	"roadside":[[-9.5,4.6,3.2,0.35],[9.6,5.0,3.2,0.45]],
	"campground":[[-10.5,6.0,3.2,0.5],[10.5,6.2,3.2,0.45],[1.5,15.5,3.0,0.3]],
}
# Floors for the things that are built: x, z, half width, half depth.
const PADS := {
	"house":[[-4.5,16.4,4.2,4.4],[7.5,20,2.4,2.4],[-0.6,13.2,0.7,0.7]],
	"campground":[[-5.6,10.6,1.7,1.5],[5.0,11.4,1.8,1.4]],
}

func setup(camp) -> void:
	c = camp
	noise.seed = 9401
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.frequency = 0.17
	noise.fractal_octaves = 3

func ready() -> bool:
	return c != null

func take_track() -> void:
	if not track.is_empty() or c.approach == null or c.approach.points.is_empty(): return
	for i in range(28,c.approach.points.size(),3):
		var p: Vector3 = c.approach.points[i]
		track.append(Vector2(p.x,p.z))
	var end: Vector3 = c.approach.points[c.approach.points.size()-1]
	var f: Vector3 = c.approach.heads[c.approach.heads.size()-1]
	for d in [-3.0,1.5,3.5]: track.append(Vector2(end.x+f.x*d,end.z+f.z*d))

# The waterline of the lake bends, but not where you fill water or fish.
static func shoreline(x: float) -> float:
	var open := smoothstep(3.0,6.5,absf(x-0.8))
	return 11.0+(sin(x*0.45)*0.75+sin(x*1.13+1.0)*0.28)*open

static func creek_mid(x: float) -> float:
	return CREEK_Z+sin(x*0.38)*0.28*smoothstep(2.5,6.0,absf(x-1.2))

func calm(x: float, z: float) -> float:
	var k := smoothstep(-9.6,-6.5,z)
	k *= smoothstep(2.3,4.6,Vector2(x,z-4.4).length())
	k *= smoothstep(1.0,2.6,Geometry2D.get_closest_point_to_segment(Vector2(x,z),Vector2(2.6,-1.4),Vector2(0,4.4)).distance_to(Vector2(x,z)))
	if z < 6.0:
		var near := 99.0
		for t in track: near = minf(near,Vector2(x-t.x,z-t.y).length())
		k *= smoothstep(2.2,4.6,near)
	return k

func height(k: String, x: float, z: float) -> float:
	var still := calm(x,z)
	var y := -0.01
	if still > 0.0:
		y += (noise.get_noise_2d(x,z)*0.75+noise.get_noise_2d(x*3.1+40.0,z*3.1)*0.22)*float(ROLL.get(k,0.15))*1.6*still
		for lump in LUMPS.get(k,[]):
			var d := Vector2(x-lump[0],z-lump[1]).length()/float(lump[2])
			if d < 1.0: y += float(lump[3])*pow(1.0-d*d,2.0)*still
	match k:
		"lake":
			var d := z-shoreline(x)
			if d > -3.0:
				# Down over a low edge to the beach, and on under the water.
				var beach := lerpf(y,-0.03,smoothstep(-3.0,-1.0,d))
				y = beach-0.09*smoothstep(-0.9,0.0,d)-0.85*smoothstep(0.0,4.0,d)
		"mountains":
			var d := z-creek_mid(x)
			if d > -2.7 and d < 2.9:
				var cut: float = -0.62*(1.0-smoothstep(0.75,2.3 if d < 0.0 else 1.7,absf(d)))
				y = lerpf(y,0.0,smoothstep(2.9,1.4,absf(d)))+cut
			y += smoothstep(12.0,30.0,z)*2.1+0.30*smoothstep(11.4,13.0,z)
		"woods":
			var trail := absf(x-1.0-sin(z*0.35)*0.5)
			if z > 6.5: y -= 0.16*(1.0-smoothstep(0.4,1.6,trail))
			y += smoothstep(12.0,34.0,z)*2.6*smoothstep(0.5,5.0,trail)
		"house":
			y += smoothstep(24.0,60.0,z)*1.4
		"roadside":
			# A ditch, then the bank the old road runs on.
			y -= 0.66*smoothstep(7.9,9.2,z)*(1.0-smoothstep(9.9,11.0,z))
			y = lerpf(y,ROAD_TOP,smoothstep(10.4,12.2,z)*(1.0-smoothstep(18.8,21.5,z)))
			y += smoothstep(22.0,50.0,z)*1.8
		"campground":
			y += smoothstep(17.0,40.0,z)*1.6
	for pad in PADS.get(k,[]):
		var out := maxf(absf(x-pad[0])-float(pad[2]),absf(z-pad[1])-float(pad[3]))
		if out < 1.6: y = lerpf(-0.01,y,smoothstep(0.0,1.6,out))
	return y

# Where a foot or a root ends up: the ground, or the top of the water.
func stand(k: String, x: float, z: float) -> float:
	var y := height(k,x,z)
	if k == "lake" and z > 10.0: return maxf(y,c.WATER_Y-0.02)
	if k == "mountains" and absf(z-CREEK_Z) < 2.0: return maxf(y,CREEK_Y-0.07)
	return y

func wet(k: String, x: float, z: float) -> bool:
	if k == "lake": return z > shoreline(x)-0.15
	if k == "mountains": return absf(z-creek_mid(x)) < 1.35
	return false

static func to_line(p: Vector2, line: Array) -> float:
	var best := 99.0
	for i in line.size()-1:
		var q := Geometry2D.get_closest_point_to_segment(p,Vector2(line[i][0],line[i][1]),Vector2(line[i+1][0],line[i+1][1]))
		best = minf(best,q.distance_to(p))
	return best

# What the ground is made of: r worn earth, g leaves and needles, b mud or
# gravel, a how green it is.
func paint(k: String, x: float, z: float, y: float) -> Color:
	var p := Vector2(x,z)
	var rough := noise.get_noise_2d(x*2.6+90.0,z*2.6)*0.45
	var worn := 1.0-smoothstep(1.15,2.3,p.distance_to(Vector2(0,4.4))+rough)
	worn = maxf(worn,1.0-smoothstep(0.35,1.0,to_line(p,[[-1.2,-0.9],[1.4,0.4],[0.4,3.0]])+rough))
	worn = maxf(worn,0.8*(1.0-smoothstep(0.35,1.0,to_line(p,[[2.6,-1.6],[0.8,2.8]])+rough)))
	for line in PATHS.get(k,[]):
		worn = maxf(worn,0.9*(1.0-smoothstep(0.22,0.78,to_line(p,line)+rough*0.8)))
	var litter: float = LITTER.get(k,0.2)*(0.55+0.9*clampf(noise.get_noise_2d(x*0.9+7.0,z*0.9)+0.4,0.0,1.0))
	var mud := 0.0
	var green := clampf(0.62+noise.get_noise_2d(x*0.6-30.0,z*0.6)*0.9,0.0,1.0)
	match k:
		"lake":
			var d := z-shoreline(x)
			mud = smoothstep(-1.5,-0.5,d+rough)
		"mountains":
			var d := absf(z-creek_mid(x))
			mud = 1.0-smoothstep(1.3,2.2,d+rough)
		"house":
			for side in [-0.5,0.5]:
				mud = maxf(mud,0.62*(1.0-smoothstep(0.10,0.34,absf(to_line(p,[[4.4,3.0],[5.6,9.0],[6.8,17.0]])-0.6)+rough*0.3)))
		"roadside":
			mud = smoothstep(8.6,9.2,z)*(1.0-smoothstep(9.9,10.6,z))
			worn = maxf(worn,0.75*(1.0-smoothstep(5.0,7.6,p.distance_to(Vector2(0.5,1.5))+rough*2.0)))
			worn = maxf(worn,smoothstep(11.2,12.0,z+rough)*(1.0-smoothstep(18.6,19.6,z+rough)))
		"campground":
			worn = maxf(worn,0.7*(1.0-smoothstep(1.4,2.6,p.distance_to(Vector2(-5.6,10.6))+rough)))
			worn = maxf(worn,0.7*(1.0-smoothstep(1.4,2.6,p.distance_to(Vector2(5.0,11.4))+rough)))
	return Color(clampf(worn,0,1),clampf(litter,0,1),clampf(mud,0,1),green)

const GROUND := """
shader_type spatial;
render_mode specular_schlick_ggx;
uniform sampler2D grass : source_color, filter_nearest, repeat_enable;
uniform vec4 tint : source_color = vec4(1.0);
uniform float moist = 0.0;
varying vec3 pos;
varying vec4 kind;
varying float slope;
float hash(vec2 p){ return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453); }
float land(vec2 p){
	vec2 i=floor(p), f=fract(p);
	f=f*f*(3.0-2.0*f);
	return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1,1)),f.x),f.y);
}
void vertex(){
	pos=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
	kind=COLOR;
	slope=NORMAL.y;
}
void fragment(){
	// Everything is decided per small square, so the edges are pixels.
	vec2 p=floor(pos.xz*18.0)/18.0;
	float speck=hash(p);
	float n=land(p*1.7)*0.55+land(p*5.3)*0.45;
	vec3 col=texture(grass,pos.xz*0.55).rgb*vec3(0.80,0.84,0.76);
	// Dry and damp stretches in the grass.
	float dry=land(p*0.55+7.0);
	col=mix(col,col*vec3(1.22,1.10,0.78),smoothstep(0.52,0.78,dry));
	col*=mix(0.76,1.10,kind.a)*mix(0.90,1.06,step(0.5,land(p*2.4)));
	vec3 earth=mix(vec3(0.205,0.165,0.115),vec3(0.315,0.260,0.185),step(0.46,n));
	earth=mix(earth,vec3(0.355,0.300,0.222),step(0.955,speck));
	earth=mix(earth,vec3(0.13,0.105,0.078),step(speck,0.07));
	vec3 mud=mix(vec3(0.115,0.098,0.074),vec3(0.185,0.155,0.112),step(0.5,n));
	mud=mix(mud,vec3(0.225,0.205,0.170),step(0.93,speck)*step(0.45,land(p*3.1)));
	float edge=(n-0.5)*0.75+(speck-0.5)*0.34;
	float bare=step(0.5,max(kind.r,smoothstep(0.90,0.72,slope))+edge);
	float soft=step(0.5,kind.b+edge);
	col=mix(col,earth,bare);
	col=mix(col,mud,soft);
	// Leaves and needles: fewer where people walk, none in the mud.
	vec2 q=floor(pos.xz*vec2(15.0,21.0));
	float leaf=hash(q+3.0);
	float many=kind.g*(1.0-0.86*bare)*(1.0-soft);
	if(leaf<many*0.30){
		float t=hash(q+11.0);
		vec3 dead=t<0.42?vec3(0.235,0.155,0.085):(t<0.70?vec3(0.330,0.215,0.100):(t<0.90?vec3(0.155,0.130,0.080):vec3(0.445,0.300,0.120)));
		col=mix(col,dead,0.74);
	}
	ALBEDO=col*tint.rgb*(1.0-0.22*moist*(1.0-0.4*bare));
	ROUGHNESS=mix(0.96,mix(0.58,0.34,moist),soft);
	SPECULAR=0.25*soft;
}
"""

func ground_material() -> ShaderMaterial:
	if mats.has("ground"): return mats.ground
	var sh := Shader.new()
	sh.code = GROUND
	var m := ShaderMaterial.new()
	m.shader = sh
	m.set_shader_parameter("grass",ImageTexture.create_from_image(c.tex.grass()))
	mats.ground = m
	return m

static func lines(from: float, fine_from: float, fine_to: float, to: float, fine: float, coarse: float) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	var v := from
	while v < fine_from-0.01:
		out.append(v)
		v = minf(v+coarse,fine_from)
	while v < fine_to-0.01:
		out.append(v)
		v = minf(v+fine,fine_to)
	while v < to-0.01:
		out.append(v)
		v = minf(v+coarse,to)
	out.append(to)
	return out

# Built the first time you see that kind of place.
func ensure(k: String) -> void:
	if meshes.has(k): return
	take_track()
	var xs := lines(-46.0,-13.0,13.0,46.0,0.5,3.0)
	var far := 17.0 if k == "lake" else 84.0
	var zs := lines(Z0,-1.0,19.0 if k != "lake" else 14.0,far,0.45,3.0 if k != "lake" else 1.5)
	if k != "lake":
		# Wide wings only where the far trees stand.
		xs = lines(-120.0,-13.0,13.0,120.0,0.5,3.6)
	var w := xs.size()
	var d := zs.size()
	var ys := PackedFloat32Array()
	ys.resize(w*d)
	for j in d:
		for i in w: ys[j*w+i] = height(k,xs[i],zs[j]) if zs[j] > Z0+0.01 else -0.012
	var st_v := PackedVector3Array()
	var st_n := PackedVector3Array()
	var st_c := PackedColorArray()
	st_v.resize(w*d); st_n.resize(w*d); st_c.resize(w*d)
	for j in d:
		for i in w:
			var at := j*w+i
			var l := maxi(i-1,0)
			var r := mini(i+1,w-1)
			var u := maxi(j-1,0)
			var b := mini(j+1,d-1)
			st_v[at] = Vector3(xs[i],ys[at],zs[j])
			st_n[at] = Vector3(-(ys[j*w+r]-ys[j*w+l])/(xs[r]-xs[l]),1.0,-(ys[b*w+i]-ys[u*w+i])/(zs[b]-zs[u])).normalized()
			st_c[at] = paint(k,xs[i],zs[j],ys[at])
	var idx := PackedInt32Array()
	for j in d-1:
		for i in w-1:
			# The clearing's sides have their own ground further out.
			if absf(xs[i]+xs[i+1])*0.5 > 45.0 and zs[j] < 10.4: continue
			var a := j*w+i
			idx.append_array([a,a+1,a+w,a+1,a+w+1,a+w])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = st_v
	arrays[Mesh.ARRAY_NORMAL] = st_n
	arrays[Mesh.ARRAY_COLOR] = st_c
	arrays[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	var node := MeshInstance3D.new()
	node.name = "Ground"
	node.mesh = mesh
	node.material_override = ground_material()
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	c.kind_roots[k].add_child(node)
	meshes[k] = node
	grow(k)

# ---------- grass you can see the blades of ----------

const BLADES := """
shader_type spatial;
render_mode cull_disabled, depth_draw_opaque;
uniform sampler2D blades : source_color, filter_nearest, repeat_disable;
uniform vec4 tint : source_color = vec4(1.0);
uniform float wind = 1.0;
varying vec4 tone;
void vertex(){
	vec3 foot=(MODEL_MATRIX*vec4(0.0,0.0,0.0,1.0)).xyz;
	float up=1.0-UV.y;
	VERTEX.x+=sin(TIME*1.9+foot.x*0.8+foot.z*0.5)*0.035*up*wind;
	NORMAL=vec3(0.0,1.0,0.0);
	tone=INSTANCE_CUSTOM;
}
void fragment(){
	vec4 t=texture(blades,vec2((UV.x+floor(tone.a*3.99))*0.25,UV.y));
	if(t.a<0.5){ discard; }
	ALBEDO=t.rgb*tone.rgb*tint.rgb;
	ROUGHNESS=1.0;
	SPECULAR=0.0;
	NORMAL=normalize((VIEW_MATRIX*vec4(0.0,1.0,0.0,0.0)).xyz);
}
"""

static func blade_sheet() -> ImageTexture:
	var img := Image.create(64,12,false,Image.FORMAT_RGBA8)
	img.fill(Color(0.3,0.36,0.2,0))
	var r := RandomNumberGenerator.new()
	r.seed = 512
	for frame in 4:
		for i in 9+frame:
			var x := r.randf_range(2,13)
			var lean := (x-7.5)*0.07+r.randf_range(-0.12,0.12)
			var tall := r.randi_range(4,11)
			var col: Color = [Color("5b6b3a"),Color("4a5a31"),Color("6e7a45"),Color("7f7a4a")][r.randi() % 4]
			for y in tall:
				var px := int(roundf(x+lean*y))
				if px < 0 or px > 15: continue
				img.set_pixel(frame*16+px,11-y,col.darkened(0.30*(1.0-float(y)/tall)))
	return ImageTexture.create_from_image(img)

func blade_material() -> ShaderMaterial:
	if mats.has("blades"): return mats.blades
	var sh := Shader.new()
	sh.code = BLADES
	var m := ShaderMaterial.new()
	m.shader = sh
	m.set_shader_parameter("blades",blade_sheet())
	mats.blades = m
	return m

func grow(k: String) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 4417+k.hash()
	var spots := []
	var want: int = {"woods":520,"house":1000,"lake":820,"mountains":820,"roadside":620,"campground":520}.get(k,700)
	for i in want*3:
		if spots.size() >= want: break
		var x := r.randf_range(-12,12)
		var z := r.randf_range(-3.0,17.0)
		var y := height(k,x,z)
		var g := paint(k,x,z,y)
		if g.r > 0.38 or g.b > 0.42 or wet(k,x,z) or r.randf() > 0.35+g.a*0.75: continue
		if k == "roadside" and z > 11.6 and z < 19.0: continue
		var near := 99.0
		for t in track: near = minf(near,Vector2(x-t.x,z-t.y).length())
		if near < 1.5: continue
		var blocked := false
		for pad in PADS.get(k,[]):
			if absf(x-pad[0]) < pad[2] and absf(z-pad[1]) < pad[3]: blocked = true
		if not blocked: spots.append([Vector3(x,y-0.015,z),g.a])
	var quad := QuadMesh.new()
	quad.size = Vector2(0.34,0.24)
	quad.center_offset = Vector3(0,0.12,0)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = quad
	mm.instance_count = spots.size()
	for i in spots.size():
		var size := r.randf_range(0.7,1.5)
		mm.set_instance_transform(i,Transform3D(Basis(Vector3.UP,r.randf_range(-0.7,0.7)+PI).scaled(Vector3(size,size*r.randf_range(0.7,1.25),size)),spots[i][0]))
		var v := r.randf_range(0.72,1.08)
		var gold := r.randf_range(0.0,0.25)
		mm.set_instance_custom_data(i,Color(v+gold*0.6,v+gold*0.25,v-gold*0.2,r.randf()))
	var node := MultiMeshInstance3D.new()
	node.name = "Grass"
	node.multimesh = mm
	node.material_override = blade_material()
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	c.kind_roots[k].add_child(node)
	tufts[k] = node

# Autumn browns it, snow covers it (frost.gd owns the snow itself).
func season(phase: int, rainy: bool) -> void:
	var tint: Color = [Color.WHITE,Color("f0d2a8"),Color("dcc6ac"),Color("cfb59e"),Color("cfb59e")][clampi(phase,0,4)]
	ground_material().set_shader_parameter("tint",tint)
	ground_material().set_shader_parameter("moist",1.0 if rainy else 0.0)
	blade_material().set_shader_parameter("tint",tint if phase < 3 else Color("e4dccb"))
	blade_material().set_shader_parameter("wind",1.0 if not rainy else 1.8)
	for k in tufts: tufts[k].visible = phase < 4
