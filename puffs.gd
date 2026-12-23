extends RefCounted

# Small pixel pictures for smoke, steam and fire, so nothing in the air is a bare square.

static var made := {}

static func picture(kind: String) -> Texture2D:
	if made.has(kind): return made[kind]
	var tall := 16 if kind == "tongue" else 12
	var img := Image.create(12,tall,false,Image.FORMAT_RGBA8)
	for y in tall:
		for x in 12:
			var a := 0.0
			if kind == "tongue":
				# Round at the foot, drawn out to a crooked tip.
				var up := 1.0-float(y)/(tall-1)
				var half := 5.2*sin(PI*pow(1.0-up,0.62)*0.88)
				var middle := 5.5+sin(up*4.0)*1.3
				a = 1.0 if absf(x-middle) < half else 0.0
			else:
				a = floorf(clampf(1.0-Vector2(x-5.5+sin(y),y-5.5).length()/5.7,0.0,1.0)*5.0)/5.0
			img.set_pixel(x,y,Color(1,1,1,a))
	made[kind] = ImageTexture.create_from_image(img)
	return made[kind]

static func dress(m: StandardMaterial3D, kind: String) -> void:
	m.albedo_texture = picture(kind)
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.vertex_color_use_as_albedo = true
	# Keeps each puff's own size, which the plain billboard throws away.
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.billboard_keep_scale = true

# Lets the last of it fade. Stopping the source alone leaves pale squares standing.
static func thin_out(p: CPUParticles3D, over := 0.7) -> void:
	if not is_instance_valid(p) or p.is_queued_for_deletion(): return
	var t := p.create_tween()
	t.tween_property((p.mesh as QuadMesh).material,"albedo_color:a",0.0,over)
	t.tween_callback(p.queue_free)
