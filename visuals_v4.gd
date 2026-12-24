extends RefCounted

var h
var visitor: Node3D
var dog: Node3D
var cat: Node3D
var road_root: Node3D
var moving: Array[Node3D] = []
var steering_angle:=0.
var charm_angle:=0.
var charm_rate:=0.
var driving := false
var highway := preload("res://north_drive.gd").new()
var drive_clock := 0.0
var fade: ColorRect
var sleep_caption: Label
var visitor_gesture: Tween
var car_materials := {}
const PEEPHOLE_SHADER := """shader_type canvas_item;
// Wide door-viewer: a horizontal oval fisheye that fills the screen,
// monochrome teal like a cheap night camera, soft black falloff.
uniform sampler2D screen_texture : hint_screen_texture, filter_linear;
uniform float night = 0.0;
uniform float rain = 0.0;   // v75: the same weather as every other window
uniform float fog = 0.0;
const float ASPECT = 1.7777778;
float hash(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
void fragment() {
	vec2 pix = (floor(SCREEN_UV * vec2(640.0, 360.0)) + 0.5) / vec2(640.0, 360.0);
	vec2 d = (pix - vec2(0.5)) * vec2(ASPECT, 1.0);
	// v0.93: a small round hole in a door, not a window. A little off true.
	vec2 e = d / vec2(0.50, 0.455);
	float n = length(e);
	// Barrel: the middle bulges towards you, the rim is squeezed.
	vec2 sd = d * (0.58 + 0.30 * n * n);
	vec2 uv = vec2(0.5) + sd / vec2(ASPECT, 1.0);
	float ca = 0.004 * n * n;
	vec3 c;
	c.r = texture(screen_texture, uv + (uv - 0.5) * ca).r;
	c.g = texture(screen_texture, uv).g;
	c.b = texture(screen_texture, uv - (uv - 0.5) * ca).b;
	float l = dot(c, vec3(0.30, 0.59, 0.11));
	// Day: washed, cold and slightly green. Night: bright teal night camera.
	vec3 day = mix(c, vec3(l) * vec3(0.80, 1.00, 0.93), 0.75) * 0.95;
	vec3 nite = vec3(0.16, 0.95, 0.78) * pow(l * 1.9, 0.85);
	vec3 col = mix(day, nite, night);
	col = (col - 0.5) * 1.12 + 0.5;
	// Soft, wide black falloff instead of a hard ring.
	float v = 1.0 - smoothstep(0.66, 1.0, n + 0.035 * sin(atan(d.y, d.x) * 3.0 + 1.0));
	col *= v * v;
	// The brass inside of the tube catches a little of the light.
	float tube = smoothstep(0.93, 1.0, n) * (1.0 - smoothstep(1.0, 1.13, n));
	col += tube * vec3(0.10, 0.085, 0.055) * (0.6 - d.y) * (1.0 - night * 0.7);
	// Dust and a hair on the glass.
	float dust = step(0.985, hash(floor(pix * vec2(160.0, 90.0)))) * v;
	col = mix(col, col * 0.72, dust);
	// v75: rain through the viewer: a darker, greyer world and thin streaks.
	if (rain > 0.0) {
		col = mix(col, vec3(dot(col, vec3(0.33))) * 0.78, rain * 0.45);
		vec2 rp = pix * vec2(640.0, 360.0);
		float lane = floor((rp.x + rp.y * 0.18) / 2.0);
		float sp = hash(vec2(lane, 3.0));
		float y = fract(rp.y / 360.0 * 1.3 + TIME * (1.6 + sp) + sp * 9.0);
		float on = step(1.0 - 0.07 * rain, hash(vec2(lane, floor(y * 9.0) + floor(TIME * 2.0))));
		col += on * step(fract(y * 9.0), 0.55) * 0.18 * rain * v;
	}
	if (fog > 0.0) col = mix(col, vec3(0.74, 0.80, 0.78) * v, fog * 0.42);
	col *= 0.93 + 0.07 * sin(pix.y * 360.0 * 3.14159);
	col += (hash(pix * 640.0 + floor(TIME * 12.0)) - 0.5) * 0.06 * v;
	COLOR = vec4(max(col, 0.0), 1.0);
}
"""

func setup(host) -> void:
	h = host
	for pair in [["skin","bd9879"],["hair","493d32"],["jacket","4b606a"],["pants","424946"],["dogfur","b18d5b"],["dogdark","715739"],["catfur","505957"],["furwhite","d5cbb4"],["road","4e595a"],["grass","68765c"],["leaves","3f5d4c"],["leaves_light","60765b"],["bark","655642"],["glassblue","abc3c4"]]:
		if h.materials.has(pair[0]): continue
		var m = h.painted(Color(pair[1]),pair[0].hash())
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		h.materials[pair[0]] = m
	build_fade()
	# A slightly wider lens opening, with no solid curtain window above it.
	# Door peephole: wide-angle fisheye glass set in the dark door, with a metal
	# collar, edge blur, colour fringing, dust and a soft glass reflection.
	var vignette = Shader.new()
	vignette.code = PEEPHOLE_SHADER
	var lens_material = ShaderMaterial.new()
	lens_material.shader = vignette
	h.detail_overlay.material = lens_material
	h.env.environment.background_color = Color("9daeb0")
	# Cutout figures keep faces and animal silhouettes legible at a distance.

func ellipsoid(parent: Node3D, at: Vector3, scale_value: Vector3, material: String) -> MeshInstance3D:
	var node = MeshInstance3D.new()
	var mesh = SphereMesh.new()
	mesh.radial_segments = 8
	mesh.rings = 4
	node.mesh = faceted(mesh)
	node.position = at
	node.scale = scale_value
	node.material_override = h.materials[material]
	parent.add_child(node)
	return node

func faceted(source: PrimitiveMesh) -> ArrayMesh:
	var data = source.get_mesh_arrays()
	var vertices = data[Mesh.ARRAY_VERTEX]
	var indices = data[Mesh.ARRAY_INDEX]
	var uvs = data[Mesh.ARRAY_TEX_UV]
	var surface = SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(0,indices.size(),3):
		var a = vertices[indices[i]]
		var b = vertices[indices[i+1]]
		var c = vertices[indices[i+2]]
		var normal = (b-a).cross(c-a).normalized()
		if normal.dot(a+b+c)<0: normal = -normal
		for j in 3:
			var idx = indices[i+j]
			surface.set_normal(normal)
			surface.set_uv(uvs[idx])
			surface.add_vertex(vertices[idx])
	return surface.commit()

func painted_head(parent: Node3D, base: float) -> void:
	# Original pixel-painted portrait on the front of a genuinely volumetric head.
	var image = Image.create(64,80,false,Image.FORMAT_RGBA8)
	var random = RandomNumberGenerator.new()
	random.seed = 558
	for y in 80:
		for x in 64:
			var shade = random.randi_range(-1,1)*0.024
			var color = Color("c09a77")
			if x>43: color = Color("9c745a")
			if x<12: color = Color("ae8666")
			image.set_pixel(x,y,Color(color.r+shade,color.g+shade,color.b+shade,1))
	image.fill_rect(Rect2i(0,0,64,15),Color("40392f"))
	image.fill_rect(Rect2i(0,12,10,26),Color("40392f"))
	image.fill_rect(Rect2i(52,12,12,21),Color("40392f"))
	image.fill_rect(Rect2i(9,8,11,13),Color("40392f"))
	image.fill_rect(Rect2i(26,12,13,9),Color("40392f"))
	for x in [15,39]:
		image.fill_rect(Rect2i(x,31,12,3),Color("554332"))
		image.fill_rect(Rect2i(x,38,12,4),Color("ddd2ae"))
		image.fill_rect(Rect2i(x+5,37,3,6),Color("30372f"))
		image.fill_rect(Rect2i(x,44,12,2),Color("a37b5f"))
	image.fill_rect(Rect2i(31,40,3,15),Color("9d7457"))
	image.fill_rect(Rect2i(28,54,10,2),Color("8a644c"))
	image.fill_rect(Rect2i(23,64,20,2),Color("6c5141"))
	image.fill_rect(Rect2i(27,67,13,2),Color("a47860"))
	for y in range(59,79,3):
		for x in range(12,54,4):
			if random.randf()<0.45: image.set_pixel(x,y,Color("92735a"))
	for x in range(5,57,9): image.fill_rect(Rect2i(x,4,5,2),Color("655242"))
	var face_material = StandardMaterial3D.new()
	face_material.albedo_texture = ImageTexture.create_from_image(image)
	face_material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	face_material.roughness = 1.0
	var edge = [Vector2(-0.09,-0.22),Vector2(0.09,-0.22),Vector2(0.155,-0.10),Vector2(0.16,0.14),Vector2(0.10,0.22),Vector2(-0.10,0.22),Vector2(-0.16,0.13),Vector2(-0.155,-0.10)]
	var front = SurfaceTool.new()
	front.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in edge.size():
		for p in [Vector2.ZERO,edge[(i+1)%edge.size()],edge[i]]:
			front.set_normal(Vector3.FORWARD*-1)
			front.set_uv(Vector2(p.x/0.34+0.5,0.5-p.y/0.44))
			front.add_vertex(Vector3(p.x,0.97+base+p.y,0.173))
	var front_node = MeshInstance3D.new()
	front_node.mesh = front.commit()
	face_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	front_node.material_override = face_material
	parent.add_child(front_node)
	var sides = SurfaceTool.new()
	sides.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in edge.size():
		var p = edge[i]
		var q = edge[(i+1)%edge.size()]
		var a = Vector3(p.x,0.97+base+p.y,0.17)
		var b = Vector3(q.x,0.97+base+q.y,0.17)
		var c = Vector3(p.x*0.9,0.97+base+p.y,-0.12)
		var d = Vector3(q.x*0.9,0.97+base+q.y,-0.12)
		for vertex in [a,b,c,b,d,c]:
			sides.set_uv(Vector2(vertex.x*3,vertex.y*3))
			sides.add_vertex(vertex)
	sides.generate_normals()
	var side_node = MeshInstance3D.new()
	side_node.mesh = sides.commit()
	side_node.material_override = h.materials.skin
	parent.add_child(side_node)
	ellipsoid(parent,Vector3(0,1.14+base,-0.04),Vector3(0.32,0.13,0.26),"hair")

func link(parent: Node3D, a: Vector3, b: Vector3, radius: float, material: String) -> MeshInstance3D:
	var node = h.cylinder((a+b)*0.5,radius,a.distance_to(b),material,parent)
	var direction = (b-a).normalized()
	node.quaternion = Quaternion(Vector3.UP,direction)
	return node

func cutout(parent: Node3D, at: Vector3, svg: String, pixel_size: float, lift: float) -> Sprite3D:
	var image := Image.new()
	image.load_svg_from_string(svg, 3.0)
	var sprite := Sprite3D.new()
	sprite.texture = ImageTexture.create_from_image(image)
	sprite.pixel_size = pixel_size
	sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
	sprite.shaded = false
	sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sprite.position = at + Vector3(0,lift,0)
	parent.add_child(sprite)
	return sprite

func human(parent: Node3D, at: Vector3, seated: bool) -> Node3D:
	var root := Node3D.new()
	root.position = at
	parent.add_child(root)
	cutout(root,Vector3.ZERO,h.person_svg(),0.0028,0.66 if seated else 0.88)
	return root

func build_actors() -> void:
	h.companion = human(h.world,Vector3(-1.14,0.65,-1.48),true)
	dog = Node3D.new()
	dog.position = Vector3(0.45,0.16,-2.5)
	h.world.add_child(dog)
	var dog_svg := '<svg xmlns="http://www.w3.org/2000/svg" width="256" height="160" viewBox="0 0 256 160"><path d="M33 95Q25 72 43 57L63 50Q79 28 113 31L151 38Q172 41 184 61L210 67Q232 75 235 96L218 107 190 104 178 140 162 140 159 103 91 103 82 140 65 140 65 104 48 110Z" fill="#b88652" stroke="#493c33" stroke-width="9" stroke-linejoin="round"/><path d="M44 60Q23 43 31 25Q54 31 67 52M177 52Q190 25 207 30L202 70" fill="#8b603d" stroke="#493c33" stroke-width="8" stroke-linejoin="round"/><path d="M205 73Q221 70 232 84L224 96 205 94Z" fill="#e2d2b2"/><circle cx="196" cy="69" r="5" fill="#252b2a"/><path d="M33 76Q10 63 13 45" fill="none" stroke="#493c33" stroke-width="10" stroke-linecap="round"/><path d="M91 48Q121 63 161 51" fill="none" stroke="#d7b781" stroke-width="7" opacity=".8"/></svg>'
	cutout(dog,Vector3.ZERO,dog_svg,0.0032,0.28)
	cat = Node3D.new()
	cat.position = Vector3(-1.6,0.96,1.3)
	h.world.add_child(cat)
	var cat_svg := '<svg xmlns="http://www.w3.org/2000/svg" width="192" height="144" viewBox="0 0 192 144"><path d="M27 92Q31 67 56 65L70 43 86 57Q102 51 119 61L139 43 150 69Q166 81 163 103L150 113 55 113Z" fill="#66716d" stroke="#303936" stroke-width="8" stroke-linejoin="round"/><path d="M31 85Q16 65 10 76Q15 99 39 100" fill="none" stroke="#303936" stroke-width="9" stroke-linecap="round"/><path d="M73 80L88 82M115 82L130 80" stroke="#e9d99d" stroke-width="6" stroke-linecap="round"/><path d="M97 86L103 92 97 96" fill="#c78278"/><path d="M51 111L48 132M70 111L68 132M136 111L138 132M154 108L157 132" stroke="#303936" stroke-width="8" stroke-linecap="round"/><path d="M68 95L21 89M68 101L19 105M127 96L174 90M127 102L176 107" stroke="#e2ddd0" stroke-width="3"/></svg>'
	cutout(cat,Vector3.ZERO,cat_svg,0.0031,0.25)

func build_rear_storage() -> void:
	# Preserve the central uncovered rear window and its line of sight.
	for y in [1.32,1.78,2.25]:
		for side in [-1,1]:
			var x = side*1.12
			h.box(Vector3(x,y,-3.95),Vector3(0.98,0.07,0.42),"wood")
			h.box(Vector3(x,y+0.055,-3.70),Vector3(0.98,0.09,0.025),"trim")
	for side in [-1,1]:
		for x in [side*0.68,side*1.58]: h.box(Vector3(x,1.8,-4.02),Vector3(0.045,1.1,0.34),"wood")
	for i in 3:
		var x = -1.42+i*0.28
		h.cylinder(Vector3(x,1.47,-3.88),0.13,0.28,"metal")
		h.cylinder(Vector3(x,1.47,-3.88),0.132,0.17,"red")
	for x in [0.82,1.28]: h.box(Vector3(x,1.49,-3.86),Vector3(0.34,0.30,0.27),"green")
	h.box(Vector3(-1.1,1.95,-3.86),Vector3(0.66,0.31,0.27),"cream")
	h.box(Vector3(1.1,1.96,-3.86),Vector3(0.65,0.33,0.27),"red")
	h.box(Vector3(1.1,1.96,-3.70),Vector3(0.08,0.23,0.01),"cream")
	h.box(Vector3(1.1,1.96,-3.69),Vector3(0.28,0.08,0.01),"cream")
	for side in [-1,1]: h.hotspot("Rear supply shelves",Vector3(side*1.12,1.8,-3.72),Vector3(0.98,1.1,0.38))

func tree(parent: Node3D, at: Vector3, size_value: float) -> void:
	var trunk = h.cylinder(at+Vector3(0,size_value*0.45,0),0.12*size_value,size_value*1.1,"bark",parent)
	for offset in [Vector3(0,1.6,0),Vector3(-0.4,1.35,0.1),Vector3(0.4,1.4,-0.2)]:
		ellipsoid(parent,at+offset*size_value,Vector3(1.3,1.5,1.25)*size_value,"leaves" if offset.x<0.1 else "leaves_light")

func build_outside() -> void:
	road_root = Node3D.new()
	h.world.add_child(road_root)
	# A designed 2D landscape replaces the distant collection of tiny 3D props.
	var landscape: Sprite3D = h.sprite(h.driving_landscape(),Vector3(0,1.0,22),0.03)
	landscape.name = "IllustratedRoadBackdrop"
	landscape.shaded = false
	landscape.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
	landscape.billboard = BaseMaterial3D.BILLBOARD_ENABLED

func build_visitor_stage() -> void:
	for child in h.peephole_scene.get_children():
		h.peephole_scene.remove_child(child)
		child.queue_free()
	h.box(Vector3(0,-0.06,-3),Vector3(20,0.1,20),"grass",h.peephole_scene)
	h.box(Vector3(0,0,-2),Vector3(1.8,0.03,12),"floor",h.peephole_scene)
	var clearing := '<svg xmlns="http://www.w3.org/2000/svg" width="960" height="400" viewBox="0 0 960 400"><defs><linearGradient id="sky" x2="0" y2="1"><stop stop-color="#b9c9c4"/><stop offset="1" stop-color="#e0d9bd"/></linearGradient><linearGradient id="ground" x2="0" y2="1"><stop stop-color="#7e8d69"/><stop offset="1" stop-color="#455542"/></linearGradient></defs><rect width="960" height="400" fill="url(#sky)"/><path d="M0 180Q120 129 245 176T485 161 715 174 960 145V260H0Z" fill="#8b9b86"/><path d="M0 226Q160 195 300 220T575 206 790 223 960 190V400H0Z" fill="url(#ground)"/><path d="M0 205L178 191 331 213 480 224 629 210 789 187 960 202" fill="none" stroke="#d5c9a8" stroke-width="3" opacity=".55"/><path d="M406 400Q438 291 461 232L492 229Q530 300 572 400Z" fill="#887b61"/><path d="M451 400Q463 301 475 238M540 400Q514 305 491 238" fill="none" stroke="#b6a887" stroke-width="3" opacity=".65"/><g fill="#526852"><path d="M0 253V95L53 42 100 101 130 72 176 153 197 253Z"/><path d="M785 252V125L828 53 882 112 917 73 960 127V253Z"/><path d="M183 227V129L218 91 251 139 279 105 316 184 329 231Z"/><path d="M645 233V133L678 89 718 140 753 108 783 190V235Z"/></g><g stroke="#655640" stroke-width="11"><path d="M50 93V260M126 111V245M835 95V252M911 110V244M226 130V230M696 133V230"/></g><g fill="#394d3e" opacity=".9"><circle cx="48" cy="79" r="58"/><circle cx="118" cy="99" r="48"/><circle cx="835" cy="80" r="59"/><circle cx="914" cy="95" r="55"/><circle cx="223" cy="125" r="42"/><circle cx="693" cy="122" r="48"/></g><path d="M0 350Q170 326 297 354T580 344 960 328V400H0Z" fill="#3e5140" opacity=".4"/><g fill="#d9d2b9" opacity=".65"><circle cx="160" cy="302" r="2"/><circle cx="279" cy="331" r="2"/><circle cx="745" cy="307" r="2"/><circle cx="844" cy="351" r="2"/></g></svg>'
	var background := cutout(h.peephole_scene,Vector3(0,1.9,-8),clearing,0.026,0)
	background.name = "PaintedForestClearing"
	visitor = human(h.peephole_scene,Vector3(0,0.1,0.60),false)
	# Standing model's feet are on the ground, face approximately at eye height.
	visitor.scale = Vector3(1.0,1.0,1.0)
	var fill = OmniLight3D.new()
	fill.position = Vector3(0,2.0,1.8)
	fill.light_energy = 1.1
	fill.omni_range = 5
	fill.light_color = Color("b8c5a5")
	h.peephole_scene.add_child(fill)

func build_fade() -> void:
	fade = ColorRect.new()
	fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fade.color = Color(0.015,0.02,0.025,0)
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(fade)
	sleep_caption = Label.new()
	sleep_caption.text = ""
	sleep_caption.position = Vector2(510,330)
	sleep_caption.add_theme_font_size_override("font_size",34)
	fade.add_child(sleep_caption)

func visitor_reply(which: int) -> void:
	if which == 0: h.stage.show_visitor_dialogue("Mira","I came from the rest stop. I'm looking for somewhere to wait until it's light.")
	else: h.stage.show_visitor_dialogue("Mira","No. These scratches are from the fence. You don't have to open the door.")

func animate(delta: float) -> void:
	if driving:
		# v75: slow to a stop in front of a road block, and wait there.
		if block_kind != "":
			if holding: delta = 0.0
			elif drive_clock > BLOCK_AT - 1.5:
				# v76: you see it late. Hard on the brakes, the head goes forward.
				if not braked:
					braked = true
					brake_hard()
				delta *= clampf((BLOCK_AT - drive_clock)/1.5,0.05,1.0)
		drive_clock += delta
		highway.tick(drive_clock)
		if holding: return
		var strength:=highway.speed_at(drive_clock)
		steering_angle=lerpf(steering_angle,highway.steer,1.-exp(-delta*7.))
		if h.has_meta("trail_wheel"):
			h.get_meta("trail_wheel").basis=Basis(Vector3.RIGHT,deg_to_rad(63))*Basis(Vector3.UP,-steering_angle)
			h.get_meta("speed_pointer").rotation.z=1.38-(strength*.8+highway.revs(drive_clock)*.2)*2.35
		if h.has_meta("trail_pendant"):
			var step:=minf(.045,delta)
			charm_rate+=step*(3.8*steering_angle+sin(drive_clock*6.2)*.49*strength-30.*charm_angle-3.1*charm_rate)
			charm_angle=clampf(charm_angle+step*charm_rate,-.17,.17)
			h.get_meta("trail_pendant").rotation.z=charm_angle
		h.camera.position.y = 1.72+(sin(drive_clock*7.0)*.006+sin(drive_clock*12.7)*.003)*strength+highway.suspension(drive_clock)
		h.camera.rotation_degrees.z = sin(drive_clock*1.8)*0.35*strength
		ride(delta,strength)

# v0.93: the weight of the thing. The nose goes down when you brake and up
# when you pull away, the body leans out of a bend, a hole in the road comes
# up through the seat and everything on the shelves answers.
var pitch := 0.0
var pitch_rate := 0.0
var lean := 0.0
var holes: Array = []
var gear_was := 0

func ride_start() -> void:
	pitch = 0.0
	pitch_rate = 0.0
	lean = 0.0
	gear_was = 0
	holes = highway.bumps()

func ride(delta: float, speed: float) -> void:
	var step := minf(delta,0.05)
	var pull: float = (speed-highway.speed_at(maxf(0.0,drive_clock-0.1)))*10.0
	if highway.depart_u > 0.0 and drive_clock < highway.BACK: pull = -pull
	var gear := 0 if speed < 0.24 else (1 if speed < 0.62 else 2)
	if gear > gear_was and pull > 0.0:
		pitch_rate -= 7.0       # the clutch: a nod
		if h.sound != null: h.sound.play_fx("handle",-24.0,0.7)
	gear_was = gear
	if not holes.is_empty() and drive_clock >= float(holes[0][0]):
		var hard: float = holes.pop_front()[1]
		pitch_rate += 11.0*hard
		charm_rate += 1.6*hard
		if h.sound != null:
			h.sound.play_fx("thump",-19.0+5.0*hard,0.75)
			h.sound.play_fx("creak",-25.0+4.0*hard,1.3)
		if h.get("anims") != null: h.anims.rattle(0.012*hard)
	pitch_rate += (pull*260.0-70.0*pitch-7.5*pitch_rate)*step
	pitch = clampf(pitch+pitch_rate*step,-4.0,3.0)
	lean = lerpf(lean,-steering_angle*2.6*clampf(speed*1.6,0.0,1.0),1.0-exp(-step*3.5))
	if not braked: h.camera.rotation_degrees.x = -2.0+pitch
	h.camera.rotation_degrees.z += lean

# Stopped: the camper rocks back once, the hand brake, the engine off.
func ride_end() -> void:
	if h.sound != null:
		h.sound.play_fx("handle",-15.0,0.8)
		h.get_tree().create_timer(1.1).timeout.connect(func(): h.sound.play_fx("tick",-24.0,0.8))
	var t: Tween = h.create_tween().set_trans(Tween.TRANS_SINE)
	t.tween_property(h.camera,"rotation_degrees",Vector3(-0.9,180,0),0.22).set_ease(Tween.EASE_OUT)
	t.tween_property(h.camera,"rotation_degrees",Vector3(-2,180,0),0.4).set_ease(Tween.EASE_IN_OUT)
	await t.finished

func engine_sound() -> void:
	var bytes = PackedByteArray()
	var rate = 22050
	var samples:=int(rate*highway.duration)
	bytes.resize(samples*2)
	var phase:=0.0
	var gravel:=RandomNumberGenerator.new()
	gravel.seed=514
	# v89: the motor itself is a recording now (soundscape.motor, which follows
	# the speed); only the gravel under the wheels is made here.
	var tone := 0.0 if h.sound != null and h.sound.recorded("motor") != null else 1.0
	var rumble:=0.
	for i in samples:
		var t = float(i)/rate
		var amplitude = minf(t*2.0,1.0)*minf((highway.duration-t)*2,1.0)
		var speed:float=highway.speed_at(t)
		phase+=TAU*(43+33*speed+1.6*sin(t*4))/rate
		var value = (sin(phase)+0.4*sin(phase*2.02)+0.15*sin(phase*4.5))*(740+360*speed)*amplitude*tone
		rumble=lerpf(rumble,gravel.randf_range(-1.,1.),.09)
		var track:=smoothstep(highway.duration-4.1,highway.duration-3.6,t)
		value+=(rumble*(300.+track*1250.)*speed+sin(phase*.5)*180.*tone)*amplitude
		bytes.encode_s16(i*2,int(value))
	var wav = AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.data = bytes
	h.audio.stream = wav
	h.audio.play()

func drive() -> void:
	if h.animation_busy or h.turning or h.event_active: return
	if not h.survival.jobs.can_drive(): return
	if h.energy <= 0 and not h.survival.talents.free_drive:
		h.spend_energy()
		return
	# v69 (C): every drive starts at a fork. You see what lies down each
	# road and choose; the place you arrive at is the one you picked.
	if h.survival.place != null and h.survival.place.forks_enabled:
		h.survival.place.fork_card(func(): drive_now())
		return
	drive_now()

func drive_now() -> void:
	# v0.96: with Dale at the wheel the leg is on him.
	if not h.survival.talents.free_drive and not h.spend_energy(): return
	if h.detail_mode != "": h.close_detail()
	if not h.looking_forward:
		h.turn_seat()
		await h.get_tree().create_timer(0.75).timeout
	h.animation_busy = true
	driving = true
	drive_clock = 0.0
	h.message.text = ["The engine starts. You drive on north, after Cal.","The engine coughs, then it catches. You turn out on the road and head north.","You take one last look at this place. Then you drive on.","The engine starts. You keep both hands on the wheel and your eyes on the trees."][h.stop_number%4]
	if h.survival.talents.free_drive: h.message.text = "\"Eyes shut,\" says Dale. You sit up front anyway. For once you don't have to watch the road ..."
	# It has been said. The rest of the way belongs to the road.
	var said: String = h.message.text
	h.get_tree().create_timer(4.5).timeout.connect(func(): if h.message.text == said: h.message.text = "")
	highway.start(h,28.0)
	ride_start()
	engine_sound()
	# v75: now and then the road is blocked.
	block_kind = h.survival.block.roll() if h.survival.block != null else ""
	if block_kind != "": highway.place_block(h,block_kind,BLOCK_AT)
	braked = false
	while drive_clock<highway.duration:
		if block_kind != "" and drive_clock >= BLOCK_AT - 0.03:
			if not await at_block(): return
		await h.get_tree().process_frame
	h.audio.stop()
	driving = false
	highway.stop()
	highway.clear_block()
	rest_cab()
	h.camera.position = Vector3(0.1,1.72,2.72)
	await ride_end()
	h.camera.rotation_degrees = Vector3(-2,180,0)
	h.animation_busy = false
	h.stop_number += 1
	h.searched_stop = false
	h.survival.place.arrive()
	h.survival.block.after_arrive()
	h.survival.jobs.after_drive()
	if h.survival.goals.on_drive(): return
	if not h.survival.road_event(): h.open_stop()

# v69 (B): after the voicemail you really drive away from the house: the
# same road animation as any drive, free, and you pull in at the first place.
func opening_drive() -> void:
	if not h.looking_forward:
		h.turn_seat()
		await h.get_tree().create_timer(0.75).timeout
	h.animation_busy = true
	driving = true
	drive_clock = 0.0
	h.message.text = "You drive north on Highway 71, towards Cal. The house disappears in the mirror."
	highway.start(h,20.0,true)
	braked = false
	ride_start()
	engine_sound()
	while drive_clock<highway.duration: await h.get_tree().process_frame
	h.audio.stop()
	driving = false
	highway.stop()
	rest_cab()
	h.camera.position = Vector3(0.1,1.72,2.72)
	await ride_end()
	h.camera.rotation_degrees = Vector3(-2,180,0)
	h.animation_busy = false
	h.survival.place.set_windshield()
	if h.first != null: await h.first.page()
	h.open_stop()

func sleep_in_seat() -> void:
	if h.detail_mode != "": h.close_detail()
	if not h.looking_forward:
		h.turn_seat()
		await h.get_tree().create_timer(0.75).timeout
	h.animation_busy = true
	h.flashlight.hide()
	h.clear_choices()
	h.message.text = ["You lie down and close your eyes ...","You listen to the dark until you fall asleep ...","You pull the blanket up and close your eyes ..."][h.day%3]
	h.stage.cinematic = true
	var tween = h.create_tween()
	tween.tween_property(h.camera,"position",Vector3(0.1,1.47,2.84),0.8)
	tween.parallel().tween_property(h.camera,"rotation_degrees",Vector3(-20,180,-7),0.8)
	await tween.finished
	# v43: rarely, as your eyes close, something is at the windshield.
	if h.night and h.sound.scare_ready(0.14): await windshield_face()
	var close_eyes: Tween = h.create_tween()
	close_eyes.tween_property(fade,"color:a",1.0,0.7)
	await close_eyes.finished
	sleep_caption.text = "THE NIGHT PASSES"
	await h.get_tree().create_timer(0.7).timeout
	h.day += 1
	h.anims.clear_door_tape()
	if h.jumps != null: h.jumps.clear_marks()
	h.stage.set_lantern(false)
	var morning: String = h.survival.overnight()
	if h.night: h.toggle_night()
	h.update_status()
	sleep_caption.text = "DAY %d" % h.day
	h.camera.position = Vector3(0.1,1.72,2.72)
	h.camera.rotation_degrees = Vector3(-6,180,0)
	var first_frost: bool = h.survival.seasons.first_snow_pending and h.day==h.survival.seasons.winter_day and h.health>0
	h.looking_forward = first_frost
	h.camera.rotation_degrees = Vector3(-2,180,0) if first_frost else Vector3(-6,0,0)
	h.camera.fov = 55 if first_frost else 68
	await h.get_tree().create_timer(0.5).timeout
	if not first_frost and h.health > 0 and h.ambush.dawn_due(): await h.ambush.dawn(fade,sleep_caption)
	var wake = h.create_tween()
	wake.tween_property(fade,"color:a",0.0,1.0)
	await wake.finished
	sleep_caption.text = ""
	if first_frost:
		h.message.text = ""
		await h.get_tree().create_timer(2.4).timeout
	h.animation_busy = false
	h.stage.cinematic = false
	if h.health <= 0:
		h.survival.end_run("The night took the last of your strength. " + morning)
	else:
		h.message.text = morning
		h.ui.morning_chips()
		h.survival.morning_event()

func windshield_face() -> void:
	await h.get_tree().create_timer(0.9).timeout
	# v50: a real 3D figure at the glass instead of a flat picture.
	await h.scares().windshield()
	h.survival.change_mood(-5)

func capture() -> void:
	await h.get_tree().create_timer(2).timeout
	h.get_viewport().get_texture().get_image().save_png("res://camper_v4_inside.png")
	h.turn_seat()
	await h.get_tree().create_timer(0.9).timeout
	h.get_viewport().get_texture().get_image().save_png("res://camper_v4_driver.png")
	h.turn_seat()
	await h.get_tree().create_timer(0.9).timeout
	h.open_peephole()
	await h.get_tree().create_timer(0.5).timeout
	h.get_viewport().get_texture().get_image().save_png("res://camper_v4_visitor.png")
	h.close_detail()

func verify() -> void:
	assert(h.companion is Node3D and not h.companion is Sprite3D)
	assert(h.companion.get_child(0) is Sprite3D)
	h.open_fridge()
	assert(h.detail_mode == "fridge")
	h.close_detail()
	h.open_peephole()
	assert(h.peephole_picture.visible and h.detail_overlay.visible)
	visitor_reply(0)
	h.close_detail()
	await drive()
	assert(not driving and not h.animation_busy and h.looking_forward)
	var before = h.day
	await sleep_in_seat()
	assert(h.day == before+1 and not h.animation_busy and fade.color.a == 0)
	assert(h.camera.position == Vector3(0.1,1.72,2.72))
	print("V4_VERIFIED: 3D actors, separate fridge and visitor scenes, conversation, timed drive and sleep/wake sequences, same driver seat restoration.")
	h.get_tree().quit()

# ---------- v75: a road block ----------
const BLOCK_AT := 12.8
var block_kind := ""
var holding := false
var braked := false

func brake_hard() -> void:
	if h.sound != null:
		h.sound.play_fx("skid",-5.0)
		h.sound.play_fx("thump",-14.0,0.7)
	var t: Tween = h.create_tween().set_trans(Tween.TRANS_SINE)
	t.tween_property(h.camera,"rotation_degrees:x",-10.0,0.32).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(h.camera,"position:z",2.86,0.32).set_ease(Tween.EASE_OUT)
	t.tween_property(h.camera,"rotation_degrees:x",0.5,0.45).set_ease(Tween.EASE_IN_OUT)
	t.parallel().tween_property(h.camera,"position:z",2.68,0.45)
	t.tween_property(h.camera,"rotation_degrees:x",-2.0,0.5).set_ease(Tween.EASE_IN_OUT)
	t.parallel().tween_property(h.camera,"position:z",2.72,0.5)
	if h.get("anims") != null: h.anims.rattle(0.03)

# Stopped in front of it. Returns false if the run ended here.
func at_block() -> bool:
	holding = true
	drive_clock = BLOCK_AT
	if h.audio != null: h.audio.stream_paused = true
	var s = h.survival
	h.animation_busy = false
	h.stage.cinematic = false
	# The head comes forward to look at it.
	var look: Tween = h.create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	look.tween_property(h.camera,"position",Vector3(0.1,1.66,3.2),0.9)
	await look.finished
	s.block.show(block_kind)
	await s.block.done
	h.animation_busy = true
	var what: String = s.block.decided
	if h.audio != null: h.audio.stream_paused = false
	if what == "back":
		s.went_back_day = h.day
		s.jobs.fuel = maxi(0,s.jobs.fuel - 10)
		s.note_turn(h.day,"you turned back at a road block")
		await u_turn()
		if s.roll(s.block.catch_pct()):
			await caught()
			return false
	elif what == "detour":
		if s.block.failed: await clear_scene(false)
		await side_track()
	else:
		await clear_scene(true)
		highway.clear_block()
	block_kind = ""
	holding = false
	var back: Tween = h.create_tween()
	back.tween_property(h.camera,"position",Vector3(0.1,1.72,2.72),0.6)
	return true

# The camper swings across the road and back the way it came. The windshield
# turns with it; the cab leans into the turn.
func u_turn() -> void:
	# v76: a three-point turn on a narrow road. Full lock forward to the
	# shoulder, back up looking over your shoulder, then round and away.
	var cam: Camera3D = h.camera
	if h.sound != null: h.sound.play_fx("motor",-8.0,0.8)
	var t: Tween = h.create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t.tween_property(highway,"turn_yaw",deg_to_rad(62.0),2.0)
	t.parallel().tween_property(highway,"turn_shift",1.8,2.0)
	t.parallel().tween_property(cam,"rotation_degrees:z",-3.5,1.0)
	t.tween_property(cam,"rotation_degrees:z",0.0,0.6)
	await t.finished
	if h.sound != null: h.sound.play_fx("skid",-14.0,1.3)
	await bump(-4.0)
	# Reverse: the head turns to look back through the camper.
	var r: Tween = h.create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	r.tween_property(cam,"rotation_degrees:y",38.0,0.9)
	r.parallel().tween_property(cam,"rotation_degrees:x",-4.0,0.9)
	r.tween_interval(0.2)
	if h.sound != null: r.tween_callback(func(): h.sound.play_fx("motor",-10.0,0.62))
	r.tween_property(highway,"turn_yaw",deg_to_rad(118.0),2.0)
	r.parallel().tween_property(highway,"turn_shift",0.4,2.0)
	r.tween_property(cam,"rotation_degrees:y",180.0,0.7)
	r.parallel().tween_property(cam,"rotation_degrees:x",-2.0,0.7)
	await r.finished
	await bump(3.0)
	# Forward again: the block slides out of the glass, the road back opens.
	highway.clear_block()
	highway.turn_yaw = deg_to_rad(-62.0)
	highway.turn_shift = -1.6
	if h.sound != null: h.sound.play_fx("motor",-8.0,0.9)
	var f: Tween = h.create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	f.tween_property(highway,"turn_yaw",0.0,1.8)
	f.parallel().tween_property(highway,"turn_shift",0.0,1.8)
	f.parallel().tween_property(cam,"rotation_degrees:z",3.0,0.9)
	f.tween_property(cam,"rotation_degrees:z",0.0,0.9)
	await f.finished

# A short pitch when the camper stops or changes direction.
func bump(deg: float) -> void:
	var cam: Camera3D = h.camera
	var b: Tween = h.create_tween().set_trans(Tween.TRANS_SINE)
	b.tween_property(cam,"rotation_degrees:x",-2.0+deg,0.18).set_ease(Tween.EASE_OUT)
	b.tween_property(cam,"rotation_degrees:x",-2.0,0.4).set_ease(Tween.EASE_IN_OUT)
	b.tween_interval(0.25)
	await b.finished

# v76: clearing the road as a scene. The saw or the hatchet, a jump in time,
# then the tree dragged into the ditch on a rope, or the wrecks rolled and
# pushed off. When it fails you see it fail.
func clear_scene(ok: bool) -> void:
	var s = h.survival
	var cam: Camera3D = h.camera
	var parts: Array = highway.block.get_children() if highway.block != null else []
	var tree := block_kind == "tree"
	var tool := "saw" if s.gear.has("Hand saw") else ("chop" if s.gear.has("Hatchet") else "scrape")
	h.message.text = ""
	if tree:
		for i in 3:
			if h.sound != null: h.sound.play_fx(tool,-7.0)
			if h.get("anims") != null: h.anims.rattle(0.012)
			await h.get_tree().create_timer(0.75 if tool == "saw" else 0.6).timeout
	else:
		if h.sound != null: h.sound.play_fx("glass",-12.0)
		await h.get_tree().create_timer(0.5).timeout
		if h.sound != null: h.sound.play_fx("loose_door",-9.0)
		await h.get_tree().create_timer(0.9).timeout
	if not ok:
		# It doesn't give. A crack, the ankle or the back, the view drops.
		if h.sound != null:
			h.sound.play_fx("branch",-4.0)
			h.sound.play_fx("thump",-3.0,0.8)
		var f: Tween = h.create_tween().set_trans(Tween.TRANS_SINE)
		f.tween_property(cam,"position:y",1.28,0.28).set_ease(Tween.EASE_IN)
		f.parallel().tween_property(cam,"rotation_degrees:z",11.0,0.28)
		f.parallel().tween_property(cam,"rotation_degrees:x",-14.0,0.28)
		f.tween_interval(0.9)
		if h.sound != null: f.tween_callback(func(): h.sound.breathe())
		f.tween_property(cam,"position:y",1.66,1.6).set_ease(Tween.EASE_IN_OUT)
		f.parallel().tween_property(cam,"rotation_degrees:z",0.0,1.6)
		f.parallel().tween_property(cam,"rotation_degrees:x",-2.0,1.6)
		await f.finished
		return
	# Most of the afternoon goes.
	var dark: Tween = h.create_tween()
	dark.tween_property(fade,"color:a",1.0,0.6)
	dark.tween_interval(0.7)
	dark.tween_property(fade,"color:a",0.0,0.6)
	await dark.finished
	if tree and parts.size() > 0:
		# A rope to the bumper: the camper backs and the top swings off the road.
		var t: Node3D = parts[0]
		if h.sound != null:
			h.sound.play_fx("motor",-9.0,0.7)
			h.sound.play_fx("scrape",-8.0,0.6)
		var dr: Tween = h.create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		dr.tween_property(t,"rotation_degrees:y",t.rotation_degrees.y+58.0,2.8)
		dr.parallel().tween_property(t,"position",t.position+Vector3(4.2,-.35,-2.0),2.8)
		dr.parallel().tween_property(cam,"position:z",2.6,1.4)
		dr.tween_property(cam,"position:z",2.72,0.8)
		await dr.finished
	elif parts.size() > 1:
		var a: Node3D = parts[0]
		var b: Node3D = parts[1]
		# The first one rolls, out of gear, and tips into the ditch.
		if h.sound != null: h.sound.play_fx("scrape",-10.0,0.5)
		var r: Tween = h.create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		r.tween_property(a,"position",a.position+Vector3(-4.6,-.5,.4),2.2)
		r.parallel().tween_property(a,"rotation_degrees:z",-22.0,2.2)
		await r.finished
		if h.sound != null: h.sound.play_fx("slam",-6.0,0.7)
		if h.get("anims") != null: h.anims.rattle(0.02)
		await h.get_tree().create_timer(0.4).timeout
		# The second you push with the camper's bumper.
		if h.sound != null: h.sound.play_fx("motor",-7.0,0.75)
		var p: Tween = h.create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		p.tween_property(cam,"position:z",2.98,1.0)
		p.tween_callback(func():
			if h.sound != null: h.sound.play_fx("thump",-4.0,0.6))
		p.tween_property(b,"position",b.position+Vector3(4.4,-.45,-1.0),2.0)
		p.parallel().tween_property(b,"rotation_degrees:z",18.0,2.0)
		p.parallel().tween_property(cam,"position:z",3.1,2.0)
		p.tween_property(cam,"position:z",2.72,0.8)
		await p.finished
	await h.get_tree().create_timer(0.5).timeout

# Off the asphalt onto the logging track: a sharp turn and a rough ride.
func side_track() -> void:
	var cam: Camera3D = h.camera
	var t: Tween = h.create_tween().set_trans(Tween.TRANS_SINE)
	t.tween_property(highway,"turn_yaw",deg_to_rad(-38.0),1.4)
	t.parallel().tween_property(highway,"turn_shift",-3.0,1.4)
	await t.finished
	highway.clear_block()
	if h.get("anims") != null: h.anims.rattle(0.05)
	# v76: a narrow track between young spruce. The camper rocks in the ruts
	# and branches drag along both sides.
	highway.track_trees(h,drive_clock)
	var t2: Tween = h.create_tween().set_trans(Tween.TRANS_SINE)
	t2.tween_property(highway,"turn_yaw",0.0,1.6)
	t2.parallel().tween_property(highway,"turn_shift",0.0,1.6)
	await t2.finished
	var ride: Tween = h.create_tween()
	ride.tween_property(self,"drive_clock",drive_clock+1.3,6.0)
	var rock: Tween = h.create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	for i in 8:
		var side := 1.0 if i % 2 == 0 else -1.0
		rock.tween_property(cam,"rotation_degrees:z",side*randf_range(2.5,4.5),0.7)
		rock.parallel().tween_property(cam,"rotation_degrees:x",-2.0-randf_range(0.0,2.5),0.7)
		if i in [1,4,6]:
			rock.tween_callback(func():
				if h.sound != null: h.sound.play_fx("scrape",-11.0,randf_range(0.8,1.1)))
		if i in [2,5]:
			rock.tween_callback(func():
				if h.sound != null: h.sound.play_fx("thump",-10.0,0.7)
				if h.get("anims") != null: h.anims.rattle(0.03))
	rock.tween_property(cam,"rotation_degrees:z",0.0,0.5)
	rock.parallel().tween_property(cam,"rotation_degrees:x",-2.0,0.5)
	await rock.finished
	if ride.is_running(): await ride.finished
	# And out on the road again further on.
	var out: Tween = h.create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	out.tween_property(highway,"turn_yaw",deg_to_rad(48.0),1.3)
	out.tween_callback(highway.clear_track)
	out.tween_callback(func(): highway.turn_yaw = deg_to_rad(48.0))
	out.tween_property(highway,"turn_yaw",0.0,1.5)
	await out.finished

# They were closer than you thought.
func caught() -> void:
	var s = h.survival
	# v76: you see them first. Figures on the road, a few, then all of it.
	var cam: Camera3D = h.camera
	var figs: Array = highway.horde_ahead(h,drive_clock)
	var brake: Tween = h.create_tween()
	brake.tween_property(self,"drive_clock",drive_clock+0.5,1.4).set_ease(Tween.EASE_OUT)
	await h.get_tree().create_timer(0.6).timeout
	if h.sound != null:
		h.sound.play_fx("skid",-6.0,0.9)
		h.sound.play_fx("heart",-10.0)
	await bump(-6.0)
	h.message.text = "Shapes on the road ahead. Dozens. Then hundreds."
	# They come. The head goes back into the seat.
	var come: Tween = h.create_tween().set_trans(Tween.TRANS_SINE)
	for n in figs:
		var z0: float = n.get_meta("road_z")
		come.parallel().tween_method(func(v: float): n.set_meta("road_z",v),z0,z0-randf_range(5.0,9.0),2.4)
	come.parallel().tween_property(cam,"position:z",2.55,2.4)
	come.parallel().tween_property(cam,"fov",cam.fov-8.0,2.4)
	if h.sound != null: come.parallel().tween_callback(func(): h.sound.play_fx("growl",-8.0,0.8))
	await come.finished
	for i in 4:
		if h.sound != null: h.sound.play_fx("thump" if i % 2 == 0 else "slam",-2.0)
		h.anims.rattle(0.08)
		await h.get_tree().create_timer(0.45).timeout
	cam.fov += 8.0
	cam.position.z = 2.72
	h.audio.stop()
	driving = false
	highway.stop()
	highway.clear_block()
	holding = false
	block_kind = ""
	h.animation_busy = false
	s.note_turn(h.day,"the road behind was full of them")
	s.end_run("You turned back, and they were already on the road. The camper stopped in the middle of them.")

func rest_cab():
	steering_angle=0.
	charm_angle=0.
	charm_rate=0.
	if h.has_meta("trail_wheel"):
		h.get_meta("trail_wheel").basis=Basis(Vector3.RIGHT,deg_to_rad(63))
		h.get_meta("speed_pointer").rotation.z=1.38
	if h.has_meta("trail_pendant"): h.get_meta("trail_pendant").rotation.z=0.
