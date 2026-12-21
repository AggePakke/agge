extends RefCounted

var blades:Array[Node3D]=[]
var wipe_angle:=0.
var wipe_front:=.73
var wipe_clearing:=0.
var cloths: Array[MeshInstance3D] = []
var panes: Array[MeshInstance3D] = []
var pickups: Array[Sprite3D] = []
var actors: Array[Sprite3D] = []
var scuffs: Array[MeshInstance3D] = []
var thaw_marks: MeshInstance3D
var shadow: MeshInstance3D
var face: Sprite3D
var time := 0.0
var cat_rest:Texture2D
var cat_flick:Texture2D
var listening:Texture2D
var dog_open: Texture2D
var dog_closed: Texture2D

func plane(parent: Node3D, size: Vector2, at: Vector3, floor_plane := false) -> MeshInstance3D:
	var mesh := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = size
	mesh.mesh = quad
	mesh.position = at
	if floor_plane: mesh.rotation.x = -PI/2
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mesh)
	return mesh

func ink(tex: Texture2D, color: Color) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = tex
	mat.albedo_color = color
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	return mat

func setup(h) -> void:
	for area in h.interactables:
		if area.get_meta("view","") == "fridge" or area.get_meta("label","") in ["Lantern","Visitor","Dog","Cat","Passenger"]: continue
		for child in area.get_children():
			if child is Sprite3D and child.texture and child.shaded and not child.region_enabled and child.pixel_size*child.texture.get_height()<0.75:
				child.shaded = false
				pickups.append(child)
	for key in ["WiperLeft","WiperRight"]:
		var pivot:Node3D=h.world.get_node_or_null(key)
		if pivot: blades.append(pivot)
	var rain := Shader.new()
	rain.code = """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled;
uniform vec2 grid;
uniform float angle=-1.;
uniform float clearing=0.;
uniform float gain = 0.68;
float hash(vec2 p) { return fract(sin(dot(p,vec2(23.7,63.4)))*3284.21); }
void fragment(){
	vec2 p=floor(UV*grid);
	float lane=floor(p.x/15.0);
	float rate=hash(vec2(lane,3.0));
	float t=TIME*(3.0+rate*16.0)+rate*144.0;
	vec2 cell=vec2(lane,floor((p.y-t)/43.0));
	float r=hash(cell);
	float x=mod(p.x,15.0)-floor(2.0+10.0*r);
	float y=mod(p.y-floor(t),43.0)-25.0;
	float edge = smoothstep(0.31,0.51,max(abs(UV.x-0.5),abs(UV.y-0.5)));
	float tail=step(abs(x),0.1)*step(-14.0*r,y)*step(y,-1.0)*0.15;
	float body=step(abs(x),1.0)*step(abs(y),1.0)*0.38;
	float rim=step(abs(x+1.0)+abs(y),0.1);
	ALBEDO=mix(vec3(0.10,0.16,0.20),vec3(0.75,0.85,0.89),max(rim,step(y,-1.0)));
	vec2 arm=vec2(1.59-abs(UV.x-.5)*3.68,(1.-UV.y)*1.04+.024);
	float swept=step(.16,length(arm))*step(length(arm),1.405)*step(atan(arm.y,arm.x),angle+.085);
	ALPHA=(edge*0.085+gain*max(tail,body+rim*0.42)*step(0.17,r))*(1.-swept*clearing);
}
"""
	for rear in [true,false]:
		var pane := plane(h.world,Vector2(1.17,0.61) if rear else Vector2(3.68,1.04),Vector3(0,1.93,-4.493) if rear else Vector3(0,1.85,5.43))
		var mat := ShaderMaterial.new()
		mat.shader = rain
		mat.set_shader_parameter("grid",Vector2(235,122) if rear else Vector2(480,136))
		mat.render_priority = 2
		pane.material_override = mat
		pane.visible = false
		panes.append(pane)
	var picture: Texture2D = h.stage.load_picture("scare_face_glass")
	if picture:
		face = Sprite3D.new()
		face.texture = picture
		face.pixel_size = 0.77/picture.get_height()
		face.position = Vector3(0,1.87,-4.535)
		face.shaded = false
		face.modulate = Color("c2d0db")
		face.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		face.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		face.visible = false
		h.world.add_child(face)
	for holder in [h.companion,h.v4.dog,h.v4.cat]:
		var actor: Sprite3D = holder.get_child(0)
		actor.shaded = false
		actors.append(actor)
	cat_rest=actors[2].texture
	if cat_rest and cat_rest.get_size()==Vector2(334,176):
		var base:=cat_rest.get_image()
		if base.is_compressed(): base.decompress()
		var flick:=base.duplicate()
		for y in range(0,68):
			for x in range(65,148):
				var weight:float=1.-smoothstep(15.,65.,y)
				flick.set_pixel(x,y,base.get_pixel(x+roundi(13.*weight),maxi(0,y-roundi(5.*weight))))
		cat_flick=ImageTexture.create_from_image(flick)
	dog_open = actors[1].texture
	if dog_open and dog_open.get_size() == Vector2(176,84):
		var img := dog_open.get_image()
		if img.is_compressed(): img.decompress()
		# Fold only the far ear forward, leaving the skull and contact points fixed.
		var perk:Image=img.duplicate()
		for y in range(0,23):
			for x in range(53,76):
				var u:=smoothstep(53.,68.,x)*(1.-smoothstep(12.,23.,y))
				perk.set_pixel(x,y,img.get_pixel(x+roundi(2.*u),y+roundi(6.*u)))
		listening=ImageTexture.create_from_image(perk)
		for eye in [Vector2i(39,15),Vector2i(52,17)]:
			img.fill_rect(Rect2i(eye-Vector2i(2,1),Vector2i(5,2)),Color("795237"))
			img.fill_rect(Rect2i(eye+Vector2i(-2,1),Vector2i(5,1)),Color("342720"))
		dog_closed = ImageTexture.create_from_image(img)
	thaw_marks = plane(h.world,Vector2(0.62,1.32),Vector3(0.94,0.028,0.78),true)
	thaw_marks.rotation.y = -0.75
	thaw_marks.material_override = ink(h.stage.load_picture("ground_muddy_footprints"),Color(0.29,0.24,0.21,0.53))
	thaw_marks.hide()
	shadow = plane(h.world,Vector2(2.2,3.65),Vector3(0,0.019,1.5),true)
	shadow.material_override = ink(h.stage.load_picture("forest_tree_spruce_dense"),Color(0.04,0.07,0.09,0.14))
	var r := RandomNumberGenerator.new()
	r.seed = 896
	for i in 5:
		var img := Image.create(64,68,false,Image.FORMAT_RGBA8)
		img.fill(Color.TRANSPARENT)
		for j in 35:
			var x := r.randi_range(5,55)
			var y := r.randi_range(4,58)
			img.fill_rect(Rect2i(x,y,r.randi_range(1,3),r.randi_range(1,7)),Color("503829") if j%4 else Color("c99764"))
		var mark := plane(h.world,Vector2(0.58,0.73),Vector3(0.75-i*0.19,0.021,1.03-i*0.68),true)
		mark.material_override = ink(ImageTexture.create_from_image(img),Color(1,1,1,0.44))
		mark.visible = false
		scuffs.append(mark)

func tick(h,delta: float) -> void:
	time += delta
	h.stage.frost.update(h)
	if face and h.detail_mode != "rear": face.visible = false
	if h.outdoor.active: return
	var wet: bool = h.survival.seasons.weather in ["drizzle","storm"] or h.survival.current_event == "regn" or h.stage.rain_mesh.emitting
	for pane in panes: pane.visible = wet and not h.survival.seasons.winter
	# Both arms pivot at the lower seal. Water returns after the return stroke.
	if blades.size()==2:
		var running:bool=wet and not h.survival.seasons.winter and h.v4.driving
		var cycle:=1.52 if h.survival.seasons.weather=="storm" else 3.8
		var clock:=fmod(h.v4.drive_clock,cycle) if running else 0.
		var a:=.365*(1.-cos(TAU*minf(clock/1.26,1.)))
		blades[0].rotation.z=-a
		blades[1].rotation.z=a
		var rain:ShaderMaterial=panes[1].material_override
		wipe_angle=a
		wipe_front=a if clock<.63 else .73
		wipe_clearing=.88*(1.-smoothstep(.68,cycle,clock)) if running else 0.
		rain.set_shader_parameter("angle",wipe_front)
		rain.set_shader_parameter("clearing",wipe_clearing)
	var phase := clampf(1.0-float(h.energy-1)/maxi(1,h.survival.day_len-1),0,1)
	var daylight := sin(phase*PI)
	var sky := Color("bdc4d2") if phase<0.5 else Color("c7aea6")
	sky = sky.lerp(Color("f4f3e7"),daylight)
	if wet: sky *= Color("cad7e4")
	if h.survival.seasons.weather=="fog": sky = sky.lerp(Color("c2d0d5"),0.35)
	if h.survival.seasons.winter: sky *= Color("e4efff")
	elif h.stage.frost.step==2: sky *= Color("c5d3df")
	elif h.stage.frost.step==1: sky *= Color("ffe6cb")
	if h.night: sky = Color("697e98") if not wet else Color("5e758c")
	if h.has_meta("cab_side"): h.get_meta("cab_side").modulate=h.v4.highway.tint(sky)
	h.stage.frost.rear.modulate=(Color.WHITE if h.v4.driving or h.v4.highway.showing_camp else sky)*Color("b4c8c2")
	h.v4.highway.refresh(h)
	for panel in h.stage.exterior_panels:
		panel.material_override.albedo_color = h.v4.highway.tint(sky) if panel==h.stage.windshield_landscape else (Color.WHITE if h.v4.highway.showing_camp else sky)
	if not h.night and not h.event_active and not h.animation_busy:
		var env: Environment = h.env.environment
		env.ambient_light_color = Color("b3bac6").lerp(Color("d6c7ad"),daylight)
		env.ambient_light_energy = (0.50+0.18*daylight)*(0.94 if wet else 1.0)
	var gust := sin(time*1.41)*0.6+sin(time*2.7)*0.22+sin(time*0.55)*0.22
	for i in cloths.size():
		var roll := (gust+0.28*sin(time*1.9+i))* (0.014 if wet or h.detail_mode=="hatch" else 0.005)
		cloths[i].rotation.z = roll
		cloths[i].position.x = 2.54*sin(roll)
		cloths[i].position.y = 1.95*sin(roll)
	shadow.visible = not h.night and not wet and h.survival.seasons.weather != "fog"
	shadow.position.x = -0.65+phase*1.24+gust*0.06
	shadow.rotation.y = -0.65+phase*1.35+gust*0.03
	thaw_marks.visible = h.survival.seasons.winter and h.survival.jobs.forest_day==h.day and not h.animation_busy
	for i in scuffs.size(): scuffs[i].visible = h.day >= 4+i*8
	var light := Color("d3c4b8").lerp(Color("f0e2ce"),daylight)
	if h.night: light = Color("919ea7") if not h.stage.lantern_light.visible else Color("c9a285")
	if wet and not h.night: light *= Color("e2e8ef")
	var power := clampf((h.lamp.light_energy+h.stage.cap_lamp.light_energy)/0.42,0.0,1.0)
	light = Color("343d50").lerp(light,power)
	for sprite in pickups:
		if not is_instance_valid(sprite) or not sprite.is_visible_in_tree(): continue
		var warmth := clampf(1.0-absf(sprite.global_position.z+2.35)/3.0,0.0,1.0)
		var base := light.lerp(Color("f1c48d"),warmth*0.12*power)
		if h.nightfall.active: base = h.nightfall.subject(h,sprite.global_position)
		sprite.set_meta("dusk_base",base)
		if h.interaction_visuals.highlighted_sprite!=sprite: sprite.modulate = base
	for i in actors.size():
		var a := actors[i]
		if not a.is_visible_in_tree() or not a.texture: continue
		if h.nightfall.active: light = h.nightfall.subject(h,a.global_position)
		a.set_meta("dusk_base",light)
		if h.interaction_visuals.highlighted_sprite != a: a.modulate = light
		var breath := sin(time*[1.47,2.38,2.91][i]+i*2.6)
		var dy: float = breath*[0.004,0.006,0.009][i]
		a.scale.y = 1.0+dy
		a.offset.y = a.texture.get_height()*0.5*dy/(1.0+dy)
		if i==0 and a.has_meta("blink"):
			var blink:Array=a.get_meta("blink")
			if a.texture==blink[0] or a.texture==blink[1]:
				a.texture=blink[1] if fmod(time,blink[2])<.136 else blink[0]
		if i==2 and cat_flick and a.texture in [cat_rest,cat_flick]:
			var beat:=fmod(time,17.41)
			a.texture=cat_flick if beat<.14 or (beat>.24 and beat<.35) else cat_rest
		if i == 1 and dog_closed and a.texture in [dog_open,dog_closed,listening]:
			var twitch:=fmod(time,13.71)
			var listen:bool=(h.night and h.event_active) or twitch<.19 or (twitch>.36 and twitch<.63)
			a.texture = listening if listen else (dog_closed if fmod(time,5.73)<.135 else dog_open)
