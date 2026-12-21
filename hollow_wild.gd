extends RefCounted

var adapt := 1.0
var time := 0.0
var made := false
var haze: Array[MeshInstance3D] = []
var specks: Array[MeshInstance3D] = []
var leaves: Array[MeshInstance3D] = []
var roots: Array[MeshInstance3D] = []
var stems: Array[Sprite3D] = []
var tracks: MeshInstance3D
var windows: OmniLight3D
var shimmer: Array[MeshInstance3D] = []
var tree_bases: Array[Vector3] = []
var water: Array[MeshInstance3D] = []
var seed_local := RandomNumberGenerator.new()

func arrive(h) -> void:
	adapt = 0.0
	var c = h.outdoor
	if not made:
		made = true
		seed_local.seed = 318
		build(h,c)
	tracks.visible = h.day>=4 and posmod(h.day+2*h.stop_number,7)==0
	if c.kind=="woods" and c.dusk_woods.watcher:
		var w: Sprite3D = c.dusk_woods.watcher
		w.position.z = 12.0-minf(h.hollow.history.watch*1.35,5.5)
		w.position.y = 0.925 + (0.008 if c.light_winter else -0.01)

func build(h,c,e=null,sky=null,sun=null) -> void:
	var r := seed_local
	var ink = h.dusk
	var shadow_img := Image.create(48,24,false,Image.FORMAT_RGBA8)
	shadow_img.fill(Color.TRANSPARENT)
	for y in 24:
		for x in 48:
			var dist := Vector2((x-24)/24.0,(y-12)/12.0).length()
			shadow_img.set_pixel(x,y,Color(0.035,0.043,0.04,clampf(floorf((1-dist)*6)/9.0,0,0.6)))
	var soft := ImageTexture.create_from_image(shadow_img)
	var dark: Material = ink.ink(soft,Color(1,1,1,0.68))
	for s in c.grove.sprites:
		var foot: Vector3 = s.position-Vector3.UP*s.texture.get_height()*s.pixel_size*0.5
		if foot.z<1 or foot.z>28 or not s.visible: continue
		var height: float = s.texture.get_height()*s.pixel_size
		if height>3.0:
			stems.append(s)
			tree_bases.append(s.position)
		if height<0.24 or foot.z>14 or absf(foot.x)>13: continue
		var size := clampf(height*0.46,0.24,2.4)
		var patch: MeshInstance3D = ink.plane(s.get_parent(),Vector2(size,size*0.67),Vector3(foot.x,0.014,foot.z),true)
		patch.material_override = dark
		roots.append(patch)
	for k in c.kind_roots:
		var parent: Node3D = c.kind_roots[k]
		var edge := 8.2 if k=="lake" else 10.0
		for side in [-1,1]:
			for j in 5:
				var pos := Vector3(side*(4.1+j*1.11+r.randf_range(-0.4,0.4)),0,edge+r.randf_range(-1.3,1.3))
				if k=="mountains": pos.z -= 2.45
				if k=="house" and side==-1: pos.z -= 1.7
				var key: String = ["forest_fern_low","forest_grass_tall","forest_bush_blueberry","forest_balsam","forest_tree_pine_bent"][j]
				if j==3: key="forest_tree_balsam_sapling"
				var s: Sprite3D = c.hp.sprite_at(c.art(key),pos,float([0.38,0.59,0.76,1.65,4.65][j]),parent)
				c.grove.register(s,key)
				s.flip_h = side>0
				var hill := MeshInstance3D.new()
				var mesh := SphereMesh.new()
				mesh.radial_segments = 8
				mesh.rings = 4
				hill.mesh = mesh
				hill.scale = Vector3(2.5,0.42+j*0.08,1.8)
				hill.position = pos+Vector3(0,-hill.scale.y*0.36,0.6)
				hill.material_override = c.grass_mat
				parent.add_child(hill)
				c.mounds.append(hill)
		if k=="woods":
			for i in 12:
				var path: MeshInstance3D = ink.plane(parent,Vector2(1.7,2.0),Vector3(0.55+sin(i*0.49)*0.81,0.016,6.6+i*0.85),true)
				path.material_override = ink.ink(soft,Color(0.8,0.71,0.54,0.55))
		if k in ["lake","mountains"]:
			for i in 15:
				var stripe: MeshInstance3D = ink.plane(parent,Vector2(0.12+r.randf()*0.43,0.044),Vector3(r.randf_range(-10,10),0.028 if k=="mountains" else -0.095,10.15+r.randf_range(-0.7,0.7) if k=="mountains" else 11.6+r.randf()*3.2),true)
				stripe.material_override = ink.ink(null,Color(0.62,0.72,0.72,0.15))
				water.append(stripe)
	var cloud := Image.create(128,28,false,Image.FORMAT_RGBA8)
	var noise := FastNoiseLite.new()
	noise.seed = 27
	noise.frequency = 0.067
	for y in 28:
		for x in 128:
			var a := clampf(1-Vector2((x-64)/64.0,(y-14)/14.0).length(),0,1)
			cloud.set_pixel(x,y,Color(0.66,0.73,0.76,floorf(a*(0.66+noise.get_noise_2d(x,y)*0.6)*9.0)/9.0))
	var tex := ImageTexture.create_from_image(cloud)
	for i in 5:
		var mist: MeshInstance3D = ink.plane(c.root,Vector2(18+i*2.5,2.5+i*0.3),Vector3(0,1.05+i*0.19,13.4+i*4.25))
		mist.rotation.y = PI
		mist.material_override = ink.ink(tex,Color.WHITE)
		haze.append(mist)
	for i in 19:
		var moth: MeshInstance3D = ink.plane(c.root,Vector2(0.014,0.012),Vector3.ZERO)
		moth.rotation.y = PI
		moth.material_override = ink.ink(null,Color("d4b674"))
		specks.append(moth)
	for i in 11:
		var leaf: MeshInstance3D = ink.plane(c.root,Vector2(0.07,0.034),Vector3.ZERO)
		leaf.rotation.y = PI
		leaf.material_override = ink.ink(null,Color("736138"))
		leaves.append(leaf)
	tracks = ink.plane(c.root,Vector2(0.78,1.8),Vector3(-1.19,0.019,2.65),true)
	tracks.material_override = ink.ink(c.art("ground_muddy_footprints"),Color(0.34,0.32,0.28,0.76))
	windows = OmniLight3D.new()
	windows.position = Vector3(0.9,1.58,-0.75)
	windows.light_color = Color("eab371")
	windows.omni_range = 5.2
	windows.light_specular = 0.0
	c.root.add_child(windows)
	c.light_camp(e,sky,sun)

func tick(h,dt: float) -> void:
	var c = h.outdoor
	time += dt
	adapt = move_toward(adapt,1.0,dt*0.65)
	var fog: bool = c.light_weather=="fog"
	var late: bool = h.night or h.energy<=1
	windows.light_energy = (0.32 if h.stage.lantern_light.visible else 0.12) if late else 0.0
	for i in haze.size():
		var m := haze[i]
		m.position.x = sin(time*0.056+i*2.5)*9
		m.material_override.albedo_color.a = (0.36 if fog else 0.12 if late else 0.055)*(0.55 if h.night else 1.0)
	for i in stems.size():
		var s := stems[i]
		if not s.is_visible_in_tree(): continue
		var angle := sin(time*0.94+i*4.77)*0.004
		s.position.x = tree_bases[i].x+angle*s.position.y
		s.scale.x = 1.0+angle
	for i in water.size():
		water[i].material_override.albedo_color.a = (0.085 if late else 0.23)*maxf(0,sin(time*1.7+i*2.1))
	for i in specks.size():
		var m := specks[i]
		m.visible = c.fire_lit and not c.light_winter and not fog
		if m.visible: m.position = Vector3(sin(i+time*2.15)*0.77,1.0+sin(i*4.7+time*2.74)*0.45,4.4+sin(i*2.1+time)*0.59)
	for i in leaves.size():
		var l := leaves[i]
		var fall := fmod(time*0.62+i*6.37,16.0)
		l.visible = not c.light_winter and c.kind!="lake" and fall<4.2
		if l.visible:
			l.position = Vector3(5.2*cos(i*4.6)+sin(time+i)*0.58,4.28-fall,6.4+i*0.6)
			l.rotation.z = time*2.4+i
	if c.dusk_woods.watcher.visible and not c.dusk_woods.watcher.has_meta("counted"):
		h.hollow.history.watch += 1
		c.dusk_woods.watcher.set_meta("counted",true)
	elif not c.dusk_woods.watcher.visible and c.dusk_woods.watcher.has_meta("counted"):
		c.dusk_woods.watcher.remove_meta("counted")
