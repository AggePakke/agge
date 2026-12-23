extends RefCounted
# Still Here v0.99: real furniture. The models come from
# asset_pipeline/proposals/v99_furniture (kit.py, build_furniture.py, paint.py)
# and carry only names for their materials; the paint is put on here, so the
# same sofa can stand in ten houses in ten colours. Shade in the corners is in
# the vertex colours. Fronts face +z and everything stands on y = 0.

const DIR := "res://models/furniture/"
# name: picture, colour, how many times it repeats on a metre
const PAINT := {
	"wood":["wood","ffffff",1.4],"trim":["trim","ffffff",1.4],"pine":["pine","ffffff",1.4],"bark":["bark","ffffff",1.0],"rings":["rings","ffffff",1.0],
	"cloth":["cloth","76876f",2.2],"cloth2":["knit","a4604a",2.6],"sheet":["sheet","ffffff",1.0],"ticking":["ticking","ffffff",2.0],"quilt":["quilt","ffffff",0.9],
	"rug":["rug","a8655a",1.0],"towel":["knit","b8674f",3.0],"curtain":["cloth","8fa3a8",1.6],"burlap":["burlap","ffffff",2.4],
	"canvas":["canvas","6f8892",1.0],"canvas2":["canvas","b9743f",1.0],"rope":["burlap","d8c8a0",4.0],
	"paint":["paint","ffffff",1.0],"enamel":["enamel","ffffff",1.0],"counter":["counter","ffffff",1.6],
	"metal":["metal","ffffff",1.2],"chrome":["metal","dfe6e8",0.8],"brass":["metal","c79a4c",1.6],"copper":["metal","c0764c",1.4],"coil":["metal","6d6461",2.0],"vice":["metal","5d7a86",1.4],
	"black":["black","ffffff",1.4],"rubber":["rubber","ffffff",1.6],"leather":["leather","ffffff",1.8],
	"card":["card","ffffff",1.2],"tape":["paint","c8a468",1.0],"paper":["paper","ffffff",3.0],"straw":["straw","ffffff",2.0],
	"stone":["stone","ffffff",0.9],"moss":["moss","ffffff",1.4],"ash":["ash","ffffff",1.2],"char":["black","6a5f58",1.4],
	"red":["paint","a83c30",1.0],"blue":["paint","41698a",1.0],"green":["paint","57743f",1.0],"drum":["metal","547f9c",1.0],
	"glaze":["enamel","7f9a94",1.4],"grime":["rust","ffffff",2.0],
	"coat1":["cloth","4d5f73",2.6],"coat2":["cloth","8a7446",2.6],"coat3":["cloth","5a3a35",2.6],
	"rag":["knit","8a4438",3.0],"rag2":["knit","b59c6a",3.0],"rag3":["knit","4c5d5e",3.0],
	"book0":["leather","e06a54",1.6],"book1":["leather","8ab8e0",1.6],"book2":["leather","b4c878",1.6],"book3":["leather","ffd890",1.6],"book4":["leather","b080a0",1.6],
	"coach":["coach","ffffff",0.7],"band":["paint","4a6f8c",1.0],"stripe":["paint","b04a38",1.0],"wine":["cloth","b0302a",2.4],"canvas3":["canvas","8f8a66",1.0],
	"under":["black","8a857c",1.0],"solar":["black","5a6f96",2.0],"plate":["paint","e8d79a",1.0],"tail":["paint","c03426",1.0],"amber":["paint","e08a38",1.0],"cream":["enamel","efe2c0",1.0],
	"siding":["siding","ffffff",0.9],"boards":["boards","ffffff",0.9],"shingle":["shingle","ffffff",0.9],"brick":["brick","ffffff",1.0],"concrete":["stone","b8b4aa",0.6],"clay":["enamel","a5603f",1.4],
	"shut":["paint","4d5f57",1.0],"doorpaint":["paint","6d4a35",1.0],"trimpaint":["paint","4a3226",1.0],"deck":["wood","b9a48e",1.4],"bingreen":["paint","4c6a50",1.0],
	"pumpgreen":["metal","5f8a6c",1.2],"bag":["black","5c6468",1.2],
	"jam0":["enamel","7a2f28",1.0],"jam1":["enamel","6f7f4a",1.0],"jam2":["enamel","b5803a",1.0],
}
static var made := {}

static func material(name: String, colour := "") -> StandardMaterial3D:
	var key := name+colour
	if made.has(key): return made[key]
	var m := StandardMaterial3D.new()
	m.roughness = 0.92
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	m.vertex_color_use_as_albedo = true
	match name:
		"screen":
			m.albedo_color = Color("27332f")
			m.roughness = 0.18
			m.metallic_specular = 0.7
		"mirror":
			m.albedo_color = Color("8fa3a6")
			m.roughness = 0.12
			m.metallic = 0.35
		"pane":
			m.albedo_color = Color("1d2730")
			m.roughness = 0.12
			m.metallic_specular = 0.8
		"lamp":
			m.albedo_color = Color("f4ecd0")
			m.roughness = 0.3
		"glowlamp","inwood","inred":
			# Lamplight inside: it does not wait for the sun.
			m.albedo_color = Color({"glowlamp":"ffdc9a","inwood":"8a5428","inred":"8c2a20"}[name])
			if name == "inwood": m.albedo_texture = load(DIR+"tex/wood.png")
			m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		"shade":
			m.albedo_color = Color("d9c08c")
			m.emission_enabled = true
			m.emission = Color("6a4a20")
			m.cull_mode = BaseMaterial3D.CULL_DISABLED
		_:
			var p: Array = PAINT.get(name,["paint","ff00ff",1.0])
			m.albedo_texture = load(DIR+"tex/%s.png" % p[0])
			m.albedo_color = Color(colour if colour != "" else str(p[1]))
			m.uv1_scale = Vector3.ONE*float(p[2])
			if name in ["enamel","counter","glaze"]: m.roughness = 0.4
			if name in ["chrome","brass","copper"]:
				m.roughness = 0.35
				m.metallic_specular = 0.8
	made[key] = m
	return m

static func picture(which: int) -> StandardMaterial3D:
	var key := "picture%d" % which
	if made.has(key): return made[key]
	var m := StandardMaterial3D.new()
	m.albedo_texture = load(DIR+"tex/pic%d.png" % (which%6))
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	m.roughness = 0.6
	made[key] = m
	return m

# colours: {"cloth":"5d6f62", ...} for this house only.
static func make(name: String, colours := {}) -> Node3D:
	var scene: PackedScene = load(DIR+name+".glb")
	var node: Node3D = scene.instantiate()
	for one in node.find_children("*","MeshInstance3D",true,false):
		var mi: MeshInstance3D = one
		for i in mi.mesh.get_surface_count():
			var what: String = mi.mesh.surface_get_material(i).resource_name if mi.mesh.surface_get_material(i) != null else ""
			mi.set_surface_override_material(i,material(what,str(colours.get(what,""))))
	return node

static func put(parent: Node3D, name: String, at: Vector3, yaw := 0.0, colours := {}, size := Vector3.ONE) -> Node3D:
	var node := make(name,colours)
	node.set_meta("piece",name)
	node.position = at
	node.rotation_degrees.y = yaw
	node.scale = size
	parent.add_child(node)
	return node
