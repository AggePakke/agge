extends RefCounted

var visitor: Sprite3D
var window_time := -1.0
var window_stop := -1

# Fixed in the opening, between the pane and the center mullion.
func window(c,porch:Node3D):
	visitor=Sprite3D.new()
	visitor.texture=c.art("monster_pale_woman")
	visitor.region_enabled=true
	visitor.region_rect=Rect2(0,0,290,336)
	visitor.pixel_size=.0031
	visitor.position=Vector3(2.28,1.50,-3.036)
	visitor.rotation.y=PI
	visitor.texture_filter=BaseMaterial3D.TEXTURE_FILTER_NEAREST
	visitor.alpha_cut=SpriteBase3D.ALPHA_CUT_DISCARD
	visitor.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visitor.modulate=Color("a4ada8")
	visitor.visible=false
	porch.add_child(visitor)

func window_tick(c,delta:float):
	if c.h.hollow.current!="" or c.kind!="house" or c.zstate!="hidden" or c.station!="camp" or c.h.event_active or (c.walking and visitor.visible):
		hide_watcher()
		return
	if c.walking: return
	window_time-=delta
	if window_time<=0 or absf(c.look_yaw)>19:
		hide_watcher()
	elif window_time<2.6:
		if not visitor.visible and not c.h.survival.no_cues:
			c.h.hollow.play(c.h,"creak",Vector3(-2,0,4),-16,.86)
		visitor.visible=true
		var retreat:=smoothstep(1.82,2.6,window_time)+1.-smoothstep(.0,.56,window_time)
		visitor.position.x=2.47+.12*retreat
		visitor.position.y=1.48-.08*retreat
		visitor.modulate=Color("aeb6ae").lerp(Color("50595b"),retreat)

var watcher: Sprite3D
var seen := -1
var timer := -1.0
var variants := {}
var last_stop := -1
var picked := {}

func dress(c,k: String,parent: Node3D) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 192+k.hash()
	# The camp's gameplay random stream is never used for scenery.
	var moss := Image.create(128,128,false,Image.FORMAT_RGBA8)
	moss.fill(Color.TRANSPARENT)
	for i in 145:
		var p := Vector2i(r.randi_range(10,116),r.randi_range(10,116))
		if p.distance_to(Vector2i(64,64))>51: continue
		var shade := Color(["43331f","52412c","656332","3e5024","303b1d"][i%5])
		for j in 6:
			moss.fill_rect(Rect2i(p.x+r.randi_range(-6,6),p.y+r.randi_range(-5,5),r.randi_range(1,4),r.randi_range(1,3)),shade)
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = ImageTexture.create_from_image(moss)
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	mat.roughness = 1.0
	for i in 16:
		var patch := MeshInstance3D.new()
		var plane := PlaneMesh.new()
		plane.size = Vector2(2.6,2.1)
		patch.mesh = plane
		patch.material_override = mat
		patch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		patch.position = Vector3(r.randf_range(-6.5,6.5),0.002+i*0.00015,r.randf_range(1.6,8.1))
		if absf(patch.position.x)<1.9: patch.position.x += 2.8*signf(patch.position.x)
		patch.rotation.y = r.randf_range(0,TAU)
		parent.add_child(patch)
		c.summer_cover.append(patch)
	# A second staggered tree line, lower saplings and roots in front.
	if k != "lake":
		for i in 17:
			var x := -23+i*2.83+r.randf_range(-1.1,1.1)
			var z := r.randf_range(32,44)
			if k == "mountains": z -= 4
			var key: String = ["forest_tree_spruce_tall","forest_tree_pine_bent","forest_tree_spruce_dense"][i%3]
			var s: Sprite3D = c.plant(key,Vector3(x,-0.09,z),r.randf_range(4.0,7.8),Color("98a5ad"))
			if s: s.flip_h = (i%2==0)
	var sets: Array = []
	for v in 3:
		var group: Array = []
		for side in [-1,1]:
			var x: float = side*r.randf_range(4.6,7.1)
			var z := r.randf_range(6.6,8.9)
			var names := ["forest_log_fallen","forest_boulder_large","forest_stump_rooted"]
			for j in 5:
				var key: String = names[(v+int(side+1))%3] if j==0 else "forest_fern_low"
				if j==4: key = "forest_tree_balsam_sapling" if k!="lake" else "forest_grass_tall"
				var at := Vector3(x+r.randf_range(-0.88,0.88),0,z+r.randf_range(-0.5,0.5))
				var height := [0.59,0.24,0.34,0.26,1.85 if k!="lake" else 0.6][j] as float
				var prop: Sprite3D = c.plant(key,at,height)
				if prop:
					prop.flip_h = side>0
					prop.visible = false
					group.append(prop)
		sets.append(group)
	variants[k] = sets
	if k=="woods":
		watcher = c.hp.sprite_at(c.art("monster_pale_woman"),Vector3(1.2,-0.01,11.1),1.85,parent)
		watcher.shaded = false
		watcher.modulate = Color("586270")
		watcher.visible = false
		watcher.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func arrive(c) -> void:
	hide_watcher()
	select_variant(c,c.h.stop_number)
	if c.kind=="house" and c.h.day>=3 and window_stop!=c.h.stop_number and c.h.energy<=3:
		window_stop=c.h.stop_number
		if posmod(hash([window_stop,c.h.day,314]),3)==0: window_time=4.2
	if c.kind!="woods" or c.h.day<3 or seen==c.h.day or last_stop==c.h.stop_number: return
	if c.h.energy>2 and c.h.survival.seasons.weather!="fog": return
	watcher.modulate=Color("657079") if c.h.survival.seasons.weather=="fog" else Color("505e70")
	last_stop = c.h.stop_number
	if posmod(hash([c.h.day,last_stop,719]),4)==0: timer = 3.6

func hide_watcher() -> void:
	window_time=-1.0
	if visitor: visitor.hide()
	timer = -1.0
	if watcher: watcher.visible = false

func tick(c,delta: float) -> void:
	if window_time>=0: window_tick(c,delta)
	if timer<0: return
	# Wait out the step down. Station changes and threats still cancel the sighting.
	if c.walking and c.station=="camp" and not watcher.visible and not c.h.event_active and c.zstate=="hidden": return
	if c.h.hollow.current!="" or c.walking or c.zstate!="hidden" or c.station!="camp" or c.kind!="woods" or c.h.event_active:
		hide_watcher()
		return
	timer -= delta
	if timer<=0 or (watcher.visible and absf(c.look_yaw)>9):
		hide_watcher()
	elif timer<1.6:
		var foot:=preload("res://footing.gd").surface(c,"woods",watcher.position.x,watcher.position.z)
		watcher.position.y=foot+watcher.pixel_size*watcher.texture.get_height()*.5
		if not watcher.visible and not c.h.survival.no_cues:
			c.h.hollow.play(c.h,"steps",Vector3(1,0,5),-15,.91)
		watcher.visible = true
		seen = c.h.day

func select_variant(c,stop_number:int):
	var sets: Array = variants[c.kind]
	var choice := posmod(int(stop_number)+int(c.h.day/5),sets.size())
	if picked.get("stop",-1)==stop_number: choice = picked.choice
	else: picked = {"stop":stop_number,"choice":choice}
	for i in sets.size():
		for sprite in sets[i]: sprite.visible = i==choice
