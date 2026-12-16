extends Node3D
# Still Here v69 (Agge 2026-12-16): the title scene. Dusk, seen from above:
# the house you're about to leave, Dad's camper on the gravel outside, a lit
# window, the pines close around. The menu sits on the left. Built from plain
# boxes and cones far from the cabin; the main camera visits and comes back.

var h
var saved_xform: Transform3D
var saved_fov := 68.0
var hud_was := true
var cam_t := 0.0
# v69 (Agge): the real house and the real camper from the opening, not a
# stand-in. The house is built by house_phase (display only: no zombie, no
# items, no player) at its own origin.
const AT := Vector3(300,0,0)
var CAM_FROM := Vector3(20.0,13.0,-27.0)
var LOOK := Vector3(12.5,0.5,-3.0)
var house: Node = null

func setup(host) -> void:
	h = host
	h.world.add_child(self)
	build()
	saved_xform = h.camera.global_transform
	saved_fov = h.camera.fov
	if h.ui != null and h.ui.hud != null:
		hud_was = h.ui.hud.visible
		h.ui.hud.visible = false
	for n in [h.message, h.ui.sign if h.ui != null else null]:
		if n != null: n.visible = false
	h.sun.visible = false
	place_camera(0.0)

func place_camera(sway: float) -> void:
	h.camera.fov = 38.0
	h.camera.global_position = AT + CAM_FROM + Vector3(sway,0,0)
	h.camera.look_at(AT + LOOK)

func _process(delta: float) -> void:
	# A very slow drift, like someone watching from the trees.
	cam_t += delta
	place_camera(sin(cam_t*0.08)*0.6)

func leave() -> void:
	h.camera.global_transform = saved_xform
	h.camera.fov = saved_fov
	if h.ui != null and h.ui.hud != null: h.ui.hud.visible = hud_was
	for n in [h.message, h.ui.sign if h.ui != null else null]:
		if n != null: n.visible = true
	h.sun.visible = true
	if house != null and is_instance_valid(house):
		if house.root != null: house.root.queue_free()
		house.queue_free()
	queue_free()

func build() -> void:
	var hp = preload("res://house_phase.gd").new()
	house = hp
	h.add_child(hp)
	hp.h = h
	hp.rng.seed = 7731
	hp.font = load("res://fonts/PixelifySans.ttf")
	hp.tex = load("res://textures.gd")
	hp.view_tex = load("res://art/forrude.png") as Texture2D
	hp.root = Node3D.new()
	hp.root.name = "TitleHouse"
	hp.root.position = AT
	h.world.add_child(hp.root)
	hp.build_materials()
	hp.scare = preload("res://house_scare.gd").new()
	hp.scare.setup(hp)
	hp.build_house()
	hp.build_garage()
	hp.build_exterior()
	hp.build_surroundings()
	hp.build_yard_props()
	# The loading square is for the opening, not the title.
	for c in hp.root.get_children():
		if c is MeshInstance3D and c.material_override == hp.zone_material: c.visible = false
	# Dusk: one lit window, the camper's lamp through the open door.
	var moon := DirectionalLight3D.new()
	moon.rotation_degrees = Vector3(-38,150,0)
	moon.light_color = Color("8fa3c8")
	moon.light_energy = 0.5
	moon.shadow_enabled = true
	add_child(moon)
