extends RefCounted

var h
var current: Node3D
var contours := {}
var outline_material: ShaderMaterial
var highlighted_sprite: Sprite3D
var original_tint := Color.WHITE
var halo_strength := 0.7   # v74: quieter by default; "Clear highlight" raises it

func setup(host) -> void:
	h = host
	var shader = Shader.new()
	shader.code = '''shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled, blend_add;
uniform vec4 glow_color : source_color = vec4(0.68, 0.88, 0.61, 0.115);
void vertex() { VERTEX += NORMAL * 0.007; }
void fragment() { ALBEDO = glow_color.rgb * glow_color.a; }
'''
	outline_material = ShaderMaterial.new()
	outline_material.shader = shader

func root_for(area: Node3D) -> Node3D:
	if area.has_meta("outline_root"): return area.get_meta("outline_root")
	match str(area.get_meta("label","")):
		"Passenger": return h.companion
		"Dog": return h.v4.dog
		"Cat": return h.v4.cat
		"Peephole":
			for other in h.interactables:
				if other.get_meta("label","") == "Door": return other
	return area

func make_contours(node: Node3D, result: Array) -> void:
	for child in node.get_children():
		if not child is Node3D: continue
		if not child.visible: continue
		if child.name == "HoverContour" or child.name == "ContactShadow": continue
		make_contours(child,result)
	if node is MeshInstance3D and node.mesh != null:
		var shell = MeshInstance3D.new()
		shell.name = "HoverContour"
		shell.mesh = node.mesh
		shell.material_override = outline_material
		shell.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		shell.visible = false
		if node.skin != null:
			# A figure with bones: the outline follows the same skeleton.
			shell.skin = node.skin
			shell.skeleton = NodePath("../"+str(node.skeleton))
		node.add_child(shell)
		result.append(shell)

func refresh_hover() -> void:
	if not is_instance_valid(highlighted_sprite) or not is_instance_valid(current): return
	var sprite := highlighted_sprite
	if sprite.texture == null: return
	var base: Color = sprite.get_meta("dusk_base",original_tint)
	var ready := usable(current)
	sprite.modulate = base * (Color(1.025,1.055,1.02) if ready else Color(1.035,1.035,1.035))
	var g := halo(sprite)
	g.visible = ready
	if ready: g.modulate = Color(0.65,0.87,0.56,minf(1.0,(0.075 if h.night else 0.14)*halo_strength))

func hover(area) -> void:
	var target = root_for(area) if area != null else null
	if target == current:
		if target != null: refresh_hover()
		return
	if current != null and contours.has(current):
		for mesh in contours[current]: mesh.visible = false
	if is_instance_valid(highlighted_sprite):
		highlighted_sprite.modulate = highlighted_sprite.get_meta("dusk_base",original_tint)
		var old_halo = highlighted_sprite.get_node_or_null("HoverHalo")
		if old_halo != null: old_halo.visible = false
		highlighted_sprite = null
	current = target
	if current == null: return
	for node in current.get_children():
		if node is Sprite3D and node.visible and node.texture != null:
			highlighted_sprite = node
			original_tint = node.get_meta("dusk_base",node.modulate)
			refresh_hover()
			return
	if not contours.has(current):
		var meshes: Array = []
		make_contours(current,meshes)
		if area.has_meta("outline_extra"):
			for extra in area.get_meta("outline_extra"): make_contours(extra,meshes)
		# Empty interaction zones such as the windscreen use their exact surface
		# outline, rather than silently having no visual feedback.
		if meshes.is_empty() and current is Area3D and not current.get_meta("camp",false):
			for child in current.get_children():
				if child is CollisionShape3D and child.shape is BoxShape3D:
					var half = child.shape.size * 0.5
					var points: Array[Vector3] = []
					for x in [-1,1]:
						for y in [-1,1]:
							for z in [-1,1]: points.append(Vector3(x*half.x,y*half.y,z*half.z))
					for i in points.size():
						for j in range(i+1,points.size()):
							var delta = points[j]-points[i]
							var axes = int(absf(delta.x)>0.001)+int(absf(delta.y)>0.001)+int(absf(delta.z)>0.001)
							if axes != 1: continue
							var line = MeshInstance3D.new()
							line.name = "HoverContour"
							var tube = CylinderMesh.new()
							tube.top_radius = 0.004
							tube.bottom_radius = 0.004
							tube.height = delta.length()
							tube.radial_segments = 6
							line.mesh = tube
							line.position = (points[i]+points[j])*0.5
							line.quaternion = Quaternion(Vector3.UP,delta.normalized())
							var material = StandardMaterial3D.new()
							material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
							material.albedo_color = Color("7fbf78")
							material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
							material.albedo_color.a = 0.20
							line.material_override = material
							current.add_child(line)
							meshes.append(line)
		contours[current] = meshes
	for mesh in contours[current]: mesh.visible = true

# v35: a soft green glow around a hovered sprite (DSWTF-style): the sprite's
# silhouette grown by two texels, drawn just behind it in translucent green.
var outline_cache := {}

func outline_texture(t: Texture2D, pad: int) -> Texture2D:
	var key := "%d_%d" % [t.get_rid().get_id(),pad]
	if outline_cache.has(key): return outline_cache[key]
	var img := t.get_image()
	if img == null: return null
	if img.is_compressed(): img.decompress()
	var w := img.get_width()+pad*2
	var hh := img.get_height()+pad*2
	var a := PackedByteArray()
	a.resize(w*hh)
	for y in img.get_height():
		for x in img.get_width():
			if img.get_pixel(x,y).a > 0.46: a[(y+pad)*w+x+pad] = 1
	# Separable dilation: grow along rows, then along columns.
	var b := PackedByteArray()
	b.resize(w*hh)
	for y in hh:
		var row := y*w
		var last := -100000
		for x in w:
			if a[row+x] == 1: last = x
			if x-last <= pad: b[row+x] = 1
		last = 100000
		for x in range(w-1,-1,-1):
			if a[row+x] == 1: last = x
			if last-x <= pad: b[row+x] = 1
	var out := Image.create(w,hh,false,Image.FORMAT_RGBA8)
	for x in w:
		var last := -100000
		var hits := PackedByteArray()
		hits.resize(hh)
		for y in hh:
			if b[y*w+x] == 1: last = y
			if y-last <= pad: hits[y] = 1
		last = 100000
		for y in range(hh-1,-1,-1):
			if b[y*w+x] == 1: last = y
			if last-y <= pad or hits[y] == 1: out.set_pixel(x,y,Color.WHITE)
	var tex := ImageTexture.create_from_image(out)
	outline_cache[key] = tex
	return tex

func usable(area) -> bool:
	if h.survival == null: return true
	if h.event_active: return h.survival.prepared.has(area)
	return true

# v64 (Agge): a small shine that runs over the things you can use.
var glint_tex: ImageTexture
func glint(sprite: Sprite3D) -> Sprite3D:
	var existing = sprite.get_node_or_null("Glint")
	if existing != null: return existing
	if glint_tex == null:
		var img := Image.create(7,7,false,Image.FORMAT_RGBA8)
		img.fill(Color(0,0,0,0))
		for i in 7:
			var a := 1.0 - absf(i-3)/3.5
			img.set_pixel(i,3,Color(1,1,0.92,a))
			img.set_pixel(3,i,Color(1,1,0.92,a))
		img.set_pixel(3,3,Color(1,1,1,1))
		glint_tex = ImageTexture.create_from_image(img)
	var s := Sprite3D.new()
	s.name = "Glint"
	s.texture = glint_tex
	s.pixel_size = 0.006
	s.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	s.shaded = false
	s.transparent = true
	s.alpha_cut = SpriteBase3D.ALPHA_CUT_DISABLED
	s.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	s.no_depth_test = false
	s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var w := sprite.pixel_size*sprite.texture.get_width()
	var hh := sprite.pixel_size*sprite.texture.get_height()
	s.position = Vector3(w*0.28,hh*0.3,0.01)
	s.modulate = Color(1,1,1,0)
	sprite.add_child(s)
	return s

func halo(sprite: Sprite3D) -> Sprite3D:
	var existing = sprite.get_node_or_null("HoverHalo")
	if existing != null: return existing
	var g := Sprite3D.new()
	g.name = "HoverHalo"
	# About 1.5 cm of glow in the world, whatever the texture's resolution.
	var pad := clampi(ceili(0.013/maxf(sprite.pixel_size,0.0001)),1,9)
	var outline := outline_texture(sprite.texture,pad) if not sprite.region_enabled and sprite.hframes == 1 else null
	if outline != null:
		g.texture = outline
		g.pixel_size = sprite.pixel_size
	else:
		g.texture = sprite.texture
		g.pixel_size = sprite.pixel_size*1.065
	g.offset = sprite.offset
	g.billboard = sprite.billboard
	g.position = Vector3(0,0,-0.006)
	g.shaded = false
	g.alpha_cut = SpriteBase3D.ALPHA_CUT_DISABLED
	g.transparent = true
	g.modulate = Color(0.55,1.0,0.5,0.55)
	g.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sprite.add_child(g)
	return g

# Usable things glint now and then so the eye finds them.
var tick_count := 0
func shimmer() -> void:
	tick_count += 1
	if tick_count % 3 != 0: return
	var t := Time.get_ticks_msec()*0.001
	for i in h.interactables.size():
		var area = h.interactables[i]
		if not is_instance_valid(area) or not area.visible: continue
		var sprite: Sprite3D = null
		for c in area.get_children():
			if c is Sprite3D:
				sprite = c
				break
		if area.get_meta("camp",false) or sprite == null or sprite == highlighted_sprite or sprite.texture == null: continue
		if str(area.get_meta("label","")) in ["Passenger","Dog","Cat","Visitor"]: continue
		if sprite.pixel_size*sprite.texture.get_height() > 0.8 or sprite.region_enabled: continue
		var p := maxf(0.0,sin(t*0.9+i*2.39))
		p = pow(p,12.0)
		# In an event, the things you could use glint more often.
		var use_now: bool = h.survival != null and h.survival.prepared.has(area)
		if use_now: p = pow(0.5+0.5*sin(t*3.0+i),3.0)*0.5
		var base: Color = sprite.get_meta("dusk_base",Color.WHITE)
		sprite.modulate = base * Color.WHITE.lerp(Color(1.10,1.09,1.05),p)
		# The little shine: a star that flares and fades on usable things.
		var gl := glint(sprite)
		var q := pow(maxf(0.0,sin(t*(1.6 if use_now else 0.7)+i*2.39)),24.0 if use_now else 40.0)
		if h.event_active and not use_now: q = 0.0
		gl.modulate = Color(1,1,1,q*0.52)
		gl.scale = Vector3.ONE*(0.6+0.6*q)

# The thing at this spot has been swapped (another passenger sat down).
func forget(target: Node3D) -> void:
	if current == target: hover(null)
	contours.erase(target)
