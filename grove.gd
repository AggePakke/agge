extends RefCounted

# Painted sprites already carry highlights. Use a single sky exposure,
# independent of the bearing of a billboard relative to the sun.
var sprites: Array[Sprite3D] = []
var depths: Array[float] = []
var bases: Array[Color] = []
var reeds: Array[Sprite3D] = []
var birds: Array[Sprite3D] = []
var reflection: ShaderMaterial
var clock := 0.0
var wind := 1.0
var fly := true

func register(s: Sprite3D, key: String, tint := Color.WHITE) -> void:
	s.shaded = false
	sprites.append(s)
	if not key.begins_with("wildlife") and key!="scenery_branch_pile":
		s.set_meta("plant",key)
		s.set_meta("leaf",s.texture)
	depths.append(smoothstep(8.,39.,Vector2(s.position.x,s.position.z).length()))
	var strength := 1.0
	if "birch" in key or "dead_snag" in key: strength = 0.70
	elif "tree_" in key or "spruce" in key: strength = 0.89
	elif "rock" in key or "boulder" in key: strength = 0.91
	elif "wildlife" in key: strength = 1.08
	bases.append(tint * Color(strength,strength,strength))
	if "reeds" in key or "cattails" in key or "grass_tall" in key:
		# Small lateral drift. Fixed-Y billboards face the camper.
		reeds.append(s)
		s.set_meta("base_x",s.position.x)

static func palette(daylight: float, dawn: bool, weather: String, winter: bool, night: bool) -> Color:
	if night: return Color("53637b")
	var tint := Color("778597") if dawn else Color("7d798a")
	tint = tint.lerp(Color("ced8c6"),clampf(daylight,0.0,1.0))
	if winter: tint *= Color("e2ebfb")
	if weather in ["fog","drizzle"]: tint *= Color("d9e3ed")
	if weather == "storm": tint *= Color("aeb8c6")
	return Color(maxf(tint.r,0.39),maxf(tint.g,0.43),maxf(tint.b,0.49))

func expose(daylight: float, dawn: bool, weather: String, winter: bool, night: bool) -> void:
	var sky := palette(daylight,dawn,weather,winter,night)
	var horizon:=Color("778a9a").lerp(Color("bac9cd"),daylight)
	if night: horizon=Color("485b73")
	for i in sprites.size():
		var remote := depths[i]
		var col := bases[i]*sky
		# Low sun stays on the terrain, not on camera-facing needles.
		var haze:=horizon
		var shade:=1.0
		if sprites[i].texture.get_height()*sprites[i].pixel_size>3.:
			shade=.88+.09*absf(sin(sprites[i].position.z*5.31))
		sprites[i].modulate = (col*Color(shade,shade,shade)).lerp(haze,remote*(.44 if weather=="fog" else .28))
	wind = 2.1 if weather == "storm" else (1.45 if weather in ["drizzle","wind"] else 0.8)
	fly = not night and weather == "clear" and not winter
	if reflection:
		reflection.set_shader_parameter("strength",0.0 if winter else (.08 if weather=="fog" else .36))
		reflection.set_shader_parameter("tone",Vector3(sky.r,sky.g,sky.b))

# Project the same skyline down onto the lake. Discrete ripple rows
# break up the reflected treeline. Keep the near fishing area clear.
func lake(parent: Node3D, plate: Texture2D, water_y: float) -> void:
	var surface := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(158,72)
	surface.mesh = plane
	surface.position = Vector3(0,water_y+0.006,54)
	surface.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	reflection = ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode unshaded, depth_draw_never, fog_disabled;
uniform sampler2D hills : source_color, filter_nearest, repeat_disable;
uniform vec3 tone;
uniform float strength;
varying vec3 world;
void vertex() { world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec3 v = world - CAMERA_POSITION_WORLD;
	float row = floor(720.0 * -v.y / max(0.1,v.z));
	float ripple = sin(row*2.7 + TIME*1.6) + sin(row*5.13 - TIME*0.9);
	float k = (95.0 - CAMERA_POSITION_WORLD.z) / max(v.z,0.1);
	float height = (k-1.0)*-v.y;
	vec2 at = vec2(0.5-(world.x - NODE_POSITION_WORLD.x + (k-1.0)*v.x)/255.36 + ripple*0.004,
		0.932 - height/39.9 + ripple*0.019);
	vec4 tree = texture(hills,at);
	ALBEDO = tree.rgb*tone;
	ALPHA = strength*tree.a*smoothstep(19.0,53.0,world.z)*(0.76+0.16*ripple);
}
"""
	reflection.shader = sh
	reflection.set_shader_parameter("hills",plate)
	surface.material_override = reflection
	parent.add_child(surface)

func flock(parent: Node3D) -> void:
	var sheet := Image.create(44,7,false,Image.FORMAT_RGBA8)
	sheet.fill(Color.TRANSPARENT)
	for frame in 4:
		for x in 11:
			var d := absi(x-5)
			var y := 3+roundi([0.0,-0.65,-0.18,0.48][frame]*d)
			if d == 0: y = 4
			sheet.set_pixel(frame*11+x,y,Color("222830"))
			if d < 3: sheet.set_pixel(frame*11+x,y+1,Color("222830"))
	var texture := ImageTexture.create_from_image(sheet)
	for i in 5:
		var s := Sprite3D.new()
		s.texture = texture
		s.hframes = 4
		s.pixel_size = 0.092 - i*0.006
		s.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
		s.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		s.rotation.y = PI
		s.visible = false
		parent.add_child(s)
		birds.append(s)

func tick(delta: float, kind: String) -> void:
	clock = fmod(clock+delta,62.0)
	var gust := wind*(0.6+0.35*sin(clock*1.7))
	for s in reeds:
		if not s.is_visible_in_tree(): continue
		var sway := sin(clock*2.2+float(s.get_meta("base_x"))*.43+s.position.z*.31)*gust
		s.rotation.z = sway*.035
		s.position.x = float(s.get_meta("base_x")) - sin(s.rotation.z)*s.pixel_size*s.texture.get_height()*.5
	for i in birds.size():
		var s := birds[i]
		s.visible = fly and kind in ["mountains","lake"] and clock < 15.0
		if not s.visible: continue
		var side := 1.0 if i%2 else -1.0
		s.position = Vector3(9-clock*5.8+i*1.42,14.4+side*i*0.51+sin(clock*1.4+i)*0.22,57+i*0.45)
		s.frame = int(clock*6.5+i*1.7)%4 if fmod(clock+i*0.7,4.0)<2.1 else 0
