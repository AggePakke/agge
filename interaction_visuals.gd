extends RefCounted

var h
var current: Node3D
var contours := {}
var outline_material: ShaderMaterial
var highlighted_sprite: Sprite3D

func setup(host) -> void:
	h = host
	var shader = Shader.new()
	shader.code = '''shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled;
uniform vec4 glow_color : source_color = vec4(1.0, 0.88, 0.53, 1.0);
void vertex() { VERTEX += NORMAL * 0.013; }
void fragment() { ALBEDO = glow_color.rgb; }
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
		node.add_child(shell)
		result.append(shell)

func hover(area) -> void:
	var target = root_for(area) if area != null else null
	if target == current: return
	if current != null and contours.has(current):
		for mesh in contours[current]: mesh.visible = false
	if is_instance_valid(highlighted_sprite):
		highlighted_sprite.modulate = Color.WHITE
		highlighted_sprite = null
	current = target
	if current == null: return
	for node in current.get_children():
		if node is Sprite3D and node.visible:
			highlighted_sprite = node
			highlighted_sprite.modulate = Color(1.34,1.18,0.89)
			return
	if not contours.has(current):
		var meshes: Array = []
		make_contours(current,meshes)
		if area.has_meta("outline_extra"):
			for extra in area.get_meta("outline_extra"): make_contours(extra,meshes)
		# Empty interaction zones such as the windscreen use their exact surface
		# outline, rather than silently having no visual feedback.
		if meshes.is_empty() and current is Area3D:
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
							tube.top_radius = 0.006
							tube.bottom_radius = 0.006
							tube.height = delta.length()
							tube.radial_segments = 6
							line.mesh = tube
							line.position = (points[i]+points[j])*0.5
							line.quaternion = Quaternion(Vector3.UP,delta.normalized())
							var material = StandardMaterial3D.new()
							material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
							material.albedo_color = Color("ffe49c")
							line.material_override = material
							current.add_child(line)
							meshes.append(line)
		contours[current] = meshes
	for mesh in contours[current]: mesh.visible = true
