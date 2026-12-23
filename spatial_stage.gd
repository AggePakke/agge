extends RefCounted

const PROP_KEYS := ["Passenger","Dog","Cat","Visitor sprite","Water jug","Canned food","Radio","Bucket"]
const TOOL_KEYS := ["Flashlight","Tape","Pot","First aid"]
const GEAR := ["Tape","First aid","Flashlight","Batteries","Emergency blanket","Medicine","Bandages"]
const CABIN_PROPS := {
	"Enamel mug":"emaljekrus","Cutting board":"skaerebraet",
	"Tool roll":"vaerktoejsrulle","Rescue badge":"redningsmaerke","Lantern":"campinglanterne"
}
const NEW_PROPS := {
	"Batteries":"batteries","Dog food":"dog food","Emergency blanket":"noedtaeppe",
	"Field ration":"feltration","Jam":"syltetoej","Sardines":"sardiner",
	"Medicine":"medicine_bottle","Matches":"matches","Bandages":"bandage_roll"
}
const GEAR_SIZE := {"Tape":0.14,"First aid":0.2,"Flashlight":0.16,"Batteries":0.16,"Emergency blanket":0.2,"Medicine":0.17,"Bandages":0.13,"Dog food":0.40}
const PASSENGERS := [
	"passenger_mira","passenger_older_man","passenger_asha","passenger_burgundy",
	"passenger_jun","passenger_beanie","passenger_older_woman"
]
# v19: every loose sprite gets a natural home at real-world scale.
# The cabin is built ~1.3x real size, so heights here are real cm x 1.3.
# [label, file, foot position, height, view, alternate view]
const DECOR := [
	# Kitchen display shelves (open): small groups pushed toward the back, not lined up on the edge.
	["Matches","matches",Vector3(1.84,2.1725,-3.02),0.16,"cabin","kitchen"],
	["Enamel bowl","enamel_bowl",Vector3(1.74,2.1725,-2.62),0.16,"cabin","kitchen"],
	["Canteen","canteen",Vector3(1.86,2.1725,-2.06),0.26,"cabin","kitchen"],
	["Water tablets","purification_tablets",Vector3(1.70,2.1725,-1.78),0.17,"cabin","kitchen"],
	["Water filter","squeeze_water_filter",Vector3(1.86,2.1725,-1.20),0.22,"cabin","kitchen"],
	["Storm lighter","storm_lighter",Vector3(1.72,2.1725,-0.90),0.16,"cabin","kitchen"],
	# Worktop: soap tucked against the tiles beside the sink.
	["Soap","soap",Vector3(1.88,1.145,-2.25),0.07,"cabin","kitchen"],
	# Top board of the rear shelves: radio gear and light, against the back.
	["Walkie-talkie","walkie_talkie",Vector3(-1.70,2.2625,-4.05),0.26,"storage","cabin"],
	["Headlamp","elastic_headlamp",Vector3(-1.38,2.2625,-3.95),0.12,"storage","cabin"],
	["Antiseptic","antiseptic_bottle",Vector3(-0.86,2.2625,-4.02),0.17,"storage","cabin"],
	# Left wall shelves by the cat: personal things against the wall, in loose groups.
	["Notebook","field_notebook",Vector3(-1.80,1.395,1.70),0.22,"shelf_left",""],
	["Pocket watch","pocket_watch",Vector3(-1.58,1.395,1.90),0.08,"shelf_left",""],
	["Cassette player","cassette_recorder",Vector3(-1.78,1.395,2.38),0.15,"shelf_left",""],
	["Wool socks","wool_socks",Vector3(-1.80,0.895,1.70),0.18,"shelf_left",""],
	["Binoculars","binoculars",Vector3(-1.78,0.895,2.00),0.15,"shelf_left",""],
	["Road map","folded_map",Vector3(-1.60,0.895,2.10),0.11,"shelf_left",""],
	# Open shelves under the rear window.
	["Rope","yellow_rope",Vector3(-0.33,0.06,-4.18),0.13,"storage","cabin"],
	["Snare","snare_trap",Vector3(0.02,0.06,-4.25),0.17,"storage","cabin"],
	["Water bladder","collapsible_water_bladder",Vector3(0.48,0.06,-4.22),0.3,"storage","cabin"],
	["Gravity filter","gravity_water_filter",Vector3(0.80,0.06,-4.15),0.32,"storage","cabin"],
	["Hand saw","folding_hand_saw",Vector3(-0.30,0.60,-4.22),0.1,"storage","cabin"],
	["Fire steel","ferro_rod",Vector3(0.02,0.60,-4.16),0.12,"storage","cabin"],
	["First aid pouch","first_aid_pouch",Vector3(0.46,0.60,-4.20),0.18,"storage","cabin"],
	["Map case","waterproof_map_case",Vector3(0.80,0.60,-4.24),0.22,"storage","cabin"],
	# Bottom board of the rear shelves.
	["Paracord","paracord_coil",Vector3(-1.55,0.1325,-4.02),0.1,"storage","cabin"],
	["Lightsticks","chemical_lightsticks",Vector3(-1.18,0.1325,-4.08),0.2,"storage","cabin"],
	["Flare","emergency_flare",Vector3(-0.88,0.1325,-3.98),0.22,"storage","cabin"],
	# v31: small survival tools that can be brought from the house.
	["Pocketknife","pocketknife",Vector3(-1.21,1.2125,-4.02),0.2,"storage","cabin"],
	["Sewing kit","sewing_kit",Vector3(-0.66,1.2125,-4.0),0.2,"storage","cabin"],
	["Rehydration salts","rehydration_salts",Vector3(1.88,1.02,2.62),0.17,"shelf_right",""],
	["Compass","compass",Vector3(-1.74,1.395,2.16),0.07,"shelf_left",""],
	["Whistle","rescue_whistle",Vector3(-1.62,0.895,2.36),0.07,"shelf_left",""],
	["Bird charm","wooden_bird_charm",Vector3(-1.62,1.395,2.56),0.08,"shelf_left",""],
	# v32: free spots on the middle boards of the rear shelves, between the stock.
	["Solar charger","solar_charger",Vector3(1.86,1.82,2.44),0.17,"shelf_right",""],
	["Disposable camera","disposable_camera",Vector3(-0.68,1.7125,-4.02),0.2,"storage","cabin"],
	["Splint","folded_splint",Vector3(1.86,1.02,2.10),0.24,"shelf_right",""],
	["Tourniquet","tourniquet_kit",Vector3(1.86,1.02,2.38),0.17,"shelf_right",""],
	["Water test strips","water_test_strips",Vector3(-1.29,0.7625,-4.0),0.22,"storage","cabin"],
	["Tinder","waterproof_tinder",Vector3(-0.70,0.7625,-4.02),0.22,"storage","cabin"],
	["Inhaler","inhaler",Vector3(1.84,1.02,2.82),0.14,"shelf_right",""],
	# v35: the fishing rod leans between the open shelves and the stove.
	["Fishing rod","fishing_rod",Vector3(1.0,0.0,-3.85),1.5,"storage","cabin"],
	# Keys on a hook on the left wall by the cab.
	["Keys","keyring",Vector3(-1.95,1.55,2.80),0.13,"cabin",""],
	["Fuse box","fuse_box",Vector3(1.88,1.42,2.08),0.14,"shelf_right",""],
	["Patch kit","tire_patch_kit",Vector3(1.86,1.42,2.45),0.13,"shelf_right",""],
	["Pressure gauge","tire_pressure_gauge",Vector3(1.88,1.42,2.75),0.14,"shelf_right",""],
	["Jumper cables","jumper_cables",Vector3(1.88,1.82,2.14),0.2,"shelf_right",""],
	["Headlight bulb","headlight_bulb",Vector3(1.86,1.82,2.74),0.14,"shelf_right",""],
	["Camera","disposable_camera",Vector3(-1.80,0.895,2.35),0.1,"shelf_left",""],
	# v60: the hatchet on the bottom board, the crowbar beside the camera.
	["Closure strips","wound_closure_strips",Vector3(-1.0,0.7625,-4.02),0.1,"storage","cabin"],
	["Compression bandage","compression_bandage",Vector3(-1.62,1.2125,-4.0),0.12,"storage","cabin"],
	["Hatchet","hatchet",Vector3(-0.45,0.1325,-4.0),0.22,"storage","cabin"],
	# v71: too long to stand on any board; it lies on top of the shelf unit.
	["Crowbar","crowbar",Vector3(-1.22,2.2625,-3.98),0.3,"storage","cabin"],
]
const LIE := {"Crowbar":90.0}
const MIN_DECOR_SIZE := {"storage":0.2,"kitchen":0.14,"cabin":0.13,"shelf_left":0.14,"shelf_right":0.14}

# v38: every item has its real largest dimension (meters). The cabin is ~1.3x
# real size, so it is scaled by CABIN_SCALE. Small things are lifted towards a
# readable size for their view, but softly (55-100 % of the minimum), so the
# order always holds: a key stays smaller than a compass, a compass smaller
# than a flashlight, and nothing small ever matches the water jug.
const CABIN_SCALE := 1.3
const REAL_SIZE := {
	"Matches":0.06,"Enamel bowl":0.16,"Canteen":0.22,"Water tablets":0.08,"Water filter":0.2,"Storm lighter":0.07,
	"Soap":0.09,"Walkie-talkie":0.2,"Headlamp":0.12,"Antiseptic":0.15,"Notebook":0.15,"Pocket watch":0.07,
	"Cassette player":0.2,"Wool socks":0.2,"Binoculars":0.15,"Road map":0.17,"Rope":0.28,"Snare":0.25,
	"Water bladder":0.35,"Gravity filter":0.45,"Hand saw":0.2,"Fire steel":0.12,"First aid pouch":0.2,
	"Map case":0.3,"Paracord":0.15,"Lightsticks":0.16,"Flare":0.25,"Pocketknife":0.1,"Sewing kit":0.12,
	"Rehydration salts":0.12,"Compass":0.06,"Whistle":0.06,"Bird charm":0.07,"Solar charger":0.2,
	"Disposable camera":0.12,"Splint":0.25,"Tourniquet":0.2,"Water test strips":0.1,"Tinder":0.1,
	"Inhaler":0.1,"Keys":0.08,"Fuse box":0.12,"Patch kit":0.12,"Pressure gauge":0.13,
	"Jumper cables":0.24,"Headlight bulb":0.08,"Camera":0.12,"Hatchet":0.35,"Crowbar":0.6,"Closure strips":0.1,"Compression bandage":0.12,
	"Tape":0.1,"First aid":0.25,"Flashlight":0.22,"Batteries":0.08,"Emergency blanket":0.15,"Medicine":0.1,"Bandages":0.1,"Dog food":0.42,
}
const MIN_SHOWN := {"storage":0.19,"kitchen":0.14,"cabin":0.13,"shelf_left":0.15,"shelf_right":0.15}

func shown_size(label: String, view: String, fallback: float) -> float:
	var real: float = REAL_SIZE.get(label,fallback)*CABIN_SCALE
	var m: float = MIN_SHOWN.get(view,0.12)
	if real >= m: return real
	return m*(0.55 + 0.45*real/m)

# Height and width for make_pickup so the largest side of the picture is `size`.
func fit(label: String, size: float) -> Vector2:
	var t: Texture2D = art.get(label)
	if t == null: return Vector2(size,size)
	var w := float(t.get_width())
	var hh := float(t.get_height())
	if w >= hh: return Vector2(size*hh/w,size)
	return Vector2(size,size*w/hh)
const DECOR_TEXT := {
	"Fishing rod":"An old fibreglass rod with a reel. Take it down to the dock when you stop by a lake.",
	"Enamel bowl":"A chipped enamel bowl. Soup tastes better from it.",
	"Water tablets":"Purification tablets. Rainwater from the bucket is safer with these.",
	"Water filter":"A squeeze filter for stream water. Kept with the kitchen things.",
	"Storm lighter":"A windproof lighter. The matches are for the stove; this is for emergencies.",
	"Soap":"A bar of soap by the sink. Small comforts matter.",
	"Walkie-talkie":"A walkie-talkie. Only static on every channel.",
	"Headlamp":"An elastic headlamp. The strap is worn thin.",
	"Antiseptic":"Antiseptic for cleaning wounds before a bandage.",
	"Notebook":"Your field notebook. You write down each day you're still here.",
	"Pocket watch":"A pocket watch that still ticks. It belonged to someone else.",
	"Bird charm":"A carved wooden bird. Someone made this by hand.",
	"Cassette player":"A cassette player with one tape. You know every song by now.",
	"Wool socks":"Thick wool socks. Dry feet keep you going.",
	"Binoculars":"Binoculars. Useful for checking the road before you stop.",
	"Road map":"A folded road map with routes crossed out in pencil.",
	"Camera":"A disposable camera with four pictures left.",
	"Pocketknife":"A pocketknife.",
	"Sewing kit":"A sewing kit.",
	"Rehydration salts":"Rehydration salts.",
	"Compass":"A compass.",
	"Whistle":"A rescue whistle.",
	"Rope":"Yellow rope. For tying down, climbing, or tying a door shut.",
	"Snare":"A wire snare. Walt knows how to set these.",
	"Water bladder":"A folding water bladder for carrying water back from a stop.",
	"Gravity filter":"A gravity water filter. Hang it up and let it drip.",
	"Hand saw":"A folding hand saw for firewood and branches.",
	"Hatchet":"A short hatchet. Splits firewood fast.",
	"Closure strips":"Wound closure strips.",
	"Compression bandage":"A compression bandage.",
	"Crowbar":"A heavy crowbar. Opens one stubborn lock, or keeps something away from you.",
	"Fire steel":"A fire steel. Sparks even when the matches are wet.",
	"First aid pouch":"A spare first aid pouch, mostly empty.",
	"Map case":"A waterproof map case with the area around the lake.",
	"Paracord":"A coil of paracord.",
	"Lightsticks":"Chemical lightsticks. Silent light for bad nights.",
	"Flare":"An emergency flare. Bright, loud and a last resort.",
	"Keys":"The camper keys and two keys you don't recognize.",
	"Fuse box":"Spare fuses for the camper. Electrics fail at the worst time.",
	"Patch kit":"A tire patch kit. One flat tire out here could end the trip.",
	"Pressure gauge":"A tire pressure gauge. The front left is always low.",
	"Jumper cables":"Jumper cables, for the day the battery dies.",
	"Headlight bulb":"A spare headlight bulb, still in its paper.",
}

var h
var art := {}
var stock: Array[Node3D] = []
var fridge_stock: Array[Node3D] = []
var toolkit: Node3D
var lantern: Node3D
var lantern_light: OmniLight3D
var lantern_sprite: Sprite3D
var stock_body: Node3D
var road: Node3D
var road_details: Array[Node3D] = []
var road_markers: Array[Node3D] = []
var rain_mesh: GPUParticles3D
var door: Node3D
var dialogue: PanelContainer
var dialogue_text: Label
var dialogue_tail: Polygon2D
var cap_lamp: OmniLight3D
var stop_targets: Array[Node3D] = []
var cinematic := false
var sky: ProceduralSkyMaterial
var exterior_panels: Array[MeshInstance3D] = []
var windshield_landscape: MeshInstance3D
var rear_panel: MeshInstance3D   # v71: shows the camp behind the camper when parked
var hatch: Node3D
var leak_drops: GPUParticles3D
var matches_pickup: Node3D

func setup(host) -> void:
	h = host
	load_props("sprites",Vector2i(4,2),PROP_KEYS)
	load_props("props",Vector2i(2,2),TOOL_KEYS)
	for label in CABIN_PROPS:
		art[label] = load_picture(CABIN_PROPS[label])
	for label in NEW_PROPS:
		art[label] = load_picture(NEW_PROPS[label])
	var available_passengers: Array[Texture2D] = []
	for name in PASSENGERS:
		var portrait := load_picture(name)
		if portrait != null: available_passengers.append(portrait)
	if not available_passengers.is_empty():
		art["Visitor sprite"] = available_passengers[h.rng.randi_range(0,available_passengers.size()-1)]
	build_landscape()
	build_exterior_panels()
	build_stock()
	build_pickups()
	build_lantern()
	build_decor()
	build_actors()
	build_visitor_dialogue()
	build_door_scenery()
	build_rain()
	build_hatch()
	door = h.get_meta("side_door")
	var weather: Environment = h.env.environment
	weather.background_color = Color("73878d")
	weather.fog_enabled = true
	weather.fog_light_color = Color("73878d")
	weather.fog_density = 0.008
	weather.fog_sky_affect = 0.0
	var sky_resource := Sky.new()
	sky = ProceduralSkyMaterial.new()
	sky.sun_angle_max = 0.0
	sky_resource.sky_material = sky
	weather.sky = sky_resource
	weather.background_mode = Environment.BG_SKY
	set_sky(false)
	h.sun.light_color = Color("bccbd2")
	h.sun.light_energy = 0.85
	h.sun.shadow_enabled = true
	h.lamp.light_color = Color("ffd099")
	h.lamp.omni_range = 6.5
	h.lamp.light_energy = 0.85
	h.lamp.shadow_enabled = true
	cap_lamp = OmniLight3D.new()
	cap_lamp.position = Vector3(0,2.48,-2.35)
	cap_lamp.light_color = Color("ffbf79")
	cap_lamp.light_energy = 0.66
	cap_lamp.omni_range = 4.65
	h.world.add_child(cap_lamp)

var frost := preload("res://frost.gd").new()
var room := preload("res://room_light.gd").new()   # v0.97
var grove := preload("res://grove.gd").new()

func sync_grove(night: bool) -> void:
	if h.survival == null or h.survival.seasons == null:
		grove.expose(0.65,true,"clear",false,night)
		return
	var phase := clampf(1.0-float(h.energy-1)/maxi(1,h.survival.day_len-1),0,1)
	grove.expose(sin(phase*PI),phase<0.5,h.survival.seasons.weather,h.survival.seasons.winter,night)

func set_sky(night: bool) -> void:
	sync_grove(night)
	sky.sky_top_color = Color("101a2d") if night else Color("50636e")
	sky.sky_horizon_color = Color("293642") if night else Color("a6b0a9")
	sky.ground_horizon_color = sky.sky_horizon_color
	sky.ground_bottom_color = Color("28302e")
	sky.sky_curve = 0.31
	for panel in exterior_panels:
		var c: Color = Color(0.35,0.43,0.55) if night else Color.WHITE
		panel.material_override.albedo_color = c
	h.peephole_picture.modulate = Color(0.72,0.80,0.91) if night else Color.WHITE

# v47 (Agge): long tools lie flat on the shelf instead of standing on a
# corner. Degrees, counter-clockwise as you look at the picture.
const ROLL := {"emergency_flare":-52.0,"tire_pressure_gauge":-45.0}
static var rolled := {}

func load_picture(name_value: String) -> Texture2D:
	var path := "res://art/%s.png" % name_value
	var tex: Texture2D = null
	if ResourceLoader.exists(path): tex = load(path) as Texture2D
	elif FileAccess.file_exists(path): tex = ImageTexture.create_from_image(Image.load_from_file(path))
	if tex == null: tex = preload("res://art_fallback.gd").make(name_value)
	if tex != null and ROLL.has(name_value):
		if not rolled.has(name_value):
			# Rotate the source picture itself, so the import cache can't differ.
			var raw := Image.load_from_file(ProjectSettings.globalize_path(path))
			rolled[name_value] = roll_texture(ImageTexture.create_from_image(raw) if raw != null else tex,ROLL[name_value])
		return rolled[name_value]
	return tex

static func roll_texture(tex: Texture2D, degrees: float) -> Texture2D:
	var src := tex.get_image()
	if src.is_compressed(): src.decompress()
	src.convert(Image.FORMAT_RGBA8)
	var w := src.get_width()
	var hh := src.get_height()
	var n := int(ceil(sqrt(float(w*w+hh*hh))))
	var dst := Image.create(n,n,false,Image.FORMAT_RGBA8)
	var a := deg_to_rad(degrees)
	var ca := cos(a)
	var sa := sin(a)
	var c := Vector2(w,hh)*0.5
	var dc := Vector2(n,n)*0.5
	for y in n:
		for x in n:
			var d := Vector2(x+0.5,y+0.5)-dc
			# Counter-clockwise on screen (y points down): inverse map.
			var sx := ca*d.x - sa*d.y + c.x
			var sy := sa*d.x + ca*d.y + c.y
			var ix := int(floor(sx))
			var iy := int(floor(sy))
			if ix >= 0 and iy >= 0 and ix < w and iy < hh: dst.set_pixel(x,y,src.get_pixel(ix,iy))
	var used := dst.get_used_rect()
	if used.has_area(): dst = dst.get_region(used)
	return ImageTexture.create_from_image(dst)

func exterior_panel(name_value: String, at: Vector3, width: float, angle: float) -> MeshInstance3D:
	var texture:Texture2D = h.v4.highway.view.get_texture() if name_value=="highway" else load_picture(name_value)
	if texture == null: return null
	var panel := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(width,width*float(texture.get_height())/texture.get_width())
	panel.mesh = quad
	var material := StandardMaterial3D.new()
	material.albedo_texture = texture
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	material.disable_fog = true
	panel.material_override = material
	panel.position = at
	panel.rotation_degrees.y = angle
	panel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	h.world.add_child(panel)
	exterior_panels.append(panel)
	return panel

# v0.93: nobody has washed the back window. Road dirt in the corners, runs from
# old rain, and it gets dark out there before it does anywhere else.
var rear_dirt: ShaderMaterial
func grime() -> ShaderMaterial:
	rear_dirt = ShaderMaterial.new()
	rear_dirt.shader = Shader.new()
	rear_dirt.shader.code = """shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, depth_draw_never;
uniform float dusk = 0.0;
uniform float rain = 0.0;
float hash(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
float soft(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1,0)), f.x), mix(hash(i + vec2(0,1)), hash(i + vec2(1,1)), f.x), f.y);
}
void fragment() {
	vec2 at = floor(UV * vec2(320.0, 200.0));
	vec2 u = at / vec2(320.0, 200.0);
	float n = soft(at * 0.05) * 0.6 + soft(at * 0.16) * 0.4;
	vec2 c = abs(u - vec2(0.5, 0.50)) * vec2(2.9, 2.5);
	float rim = smoothstep(0.55, 1.25, length(c) + n * 0.45);
	float runs = step(0.90, hash(vec2(floor(at.x / 2.0), 7.0))) * smoothstep(0.35, 0.75, n) * 0.22;
	float a = rim * 0.78 + runs + smoothstep(0.62, 0.9, n) * 0.16;
	vec3 dirt = mix(vec3(0.17, 0.15, 0.12), vec3(0.30, 0.28, 0.23), n);
	// The trees close over the road: dark from the top.
	float top = smoothstep(0.62, 0.22, u.y);
	float shade = clamp(0.20 + 0.34 * top + dusk * 0.42, 0.0, 0.9);
	vec3 col = mix(vec3(0.035, 0.045, 0.05), dirt * (1.0 - dusk * 0.7), a / max(0.001, a + shade));
	float all = 1.0 - (1.0 - min(a, 0.92)) * (1.0 - shade);
	if (rain > 0.0) {
		float lane = floor(at.x / 3.0);
		float y = fract(u.y * 0.9 - TIME * (0.12 + 0.2 * hash(vec2(lane, 1.0))) + hash(vec2(lane, 2.0)));
		float bead = step(1.0 - 0.18 * rain, hash(vec2(lane, 5.0))) * smoothstep(0.86, 1.0, y);
		col = mix(col, vec3(0.55, 0.62, 0.64), bead * 0.6);
		all = max(all, bead * 0.45);
	}
	ALBEDO = col;
	ALPHA = all;
}
"""
	return rear_dirt

func build_exterior_panels() -> void:
	h.v4.highway.build(h)
	windshield_landscape = exterior_panel("highway",Vector3(0,1.84,5.74),4.54,180.0)
	# Pushed back from the glass so the view has depth instead of sitting on the wall.
	var rear_view := exterior_panel("bagudsigt",Vector3(0,1.85,-6.2),4.6,0.0)
	if rear_view != null: rear_view.material_override.albedo_color = Color(0.82,0.86,0.86)
	rear_panel = rear_view
	if rear_view != null: rear_view.material_overlay = grime()
	var mirror: Node3D = h.get_meta("rear_view_mirror")
	var reflection := Sprite3D.new()
	reflection.texture = load_picture("bagudsigt")
	if reflection.texture != null:
		var region_size := reflection.texture.get_size()
		reflection.region_enabled = true
		reflection.region_rect = Rect2(region_size.x*0.08,region_size.y*0.30,region_size.x*0.84,region_size.x*0.84*0.33)
		reflection.pixel_size = 0.45/(region_size.x*0.84)
	reflection.flip_h = true
	reflection.modulate = Color("b4c8c2")
	reflection.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	reflection.position.z = -0.046
	reflection.rotation_degrees.y = 180.0
	mirror.add_child(reflection)
	frost.rear = reflection
	h.peephole_picture.get_node("Background").texture = load_picture("kighul")
	h.peephole_picture.get_node("Visitor").texture = art.get("Visitor sprite")


func load_props(file: String, grid: Vector2i, names: Array) -> void:
	var path := "res://art/%s.png" % file
	var source: Image
	if ResourceLoader.exists(path):
		var texture := load(path) as Texture2D
		if texture != null: source = texture.get_image()
	elif FileAccess.file_exists(path):
		source = Image.load_from_file(path)
	if source == null or source.is_empty(): return
	var cell := Vector2i(source.get_width()/grid.x, source.get_height()/grid.y)
	for index in names.size():
		var at := Vector2i(index % grid.x, index / grid.x) * cell + Vector2i(2,2)
		var tile := source.get_region(Rect2i(at,cell-Vector2i(4,4)))
		tile.convert(Image.FORMAT_RGBA8)
		for y in tile.get_height():
			for x in tile.get_width():
				var c := tile.get_pixel(x,y)
				var low := minf(c.r,minf(c.g,c.b))
				var high := maxf(c.r,maxf(c.g,c.b))
				var backdrop := smoothstep(0.52,0.79,low)*(1.0-smoothstep(0.035,0.15,high-low))
				c.a = smoothstep(0.52,0.92,c.a)*(1.0-backdrop)
				tile.set_pixel(x,y,c)
		# Crop to what actually survives the alpha cut, so sprites rest on surfaces.
		var used := opaque_rect(tile,0.46)
		if used.has_area(): art[names[index]] = ImageTexture.create_from_image(tile.get_region(used))

func opaque_rect(img: Image, threshold: float) -> Rect2i:
	var min_x := img.get_width()
	var min_y := img.get_height()
	var max_x := -1
	var max_y := -1
	for y in img.get_height():
		for x in img.get_width():
			if img.get_pixel(x,y).a > threshold:
				min_x = mini(min_x,x)
				max_x = maxi(max_x,x)
				min_y = mini(min_y,y)
				max_y = maxi(max_y,y)
	if max_x < 0: return Rect2i()
	return Rect2i(min_x,min_y,max_x-min_x+1,max_y-min_y+1)

func prop(parent: Node3D, label: String, foot: Vector3, height: float) -> Sprite3D:
	var sprite := Sprite3D.new()
	sprite.position = foot + Vector3.UP*height*0.5
	sprite.texture = art.get(label)
	if sprite.texture != null: sprite.pixel_size = height / sprite.texture.get_height()
	sprite.shaded = true
	sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	sprite.alpha_scissor_threshold = 0.46
	sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	sprite.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	sprite.double_sided = true
	if label.begins_with("scenery_") or label in ["door_spruce","hatch_spruce","door_fern","door_dry_grass"]:
		grove.register(sprite,label)
	parent.add_child(sprite)
	return sprite

func build_pickups() -> void:
	for object in h.interactables:
		var label: String = object.get_meta("label","")
		if label == "Pot":
			object.set_meta("alternate_view","kitchen")
			if art.get("Pot") != null:
				for c in object.get_children():
					if c is MeshInstance3D: c.visible = false
				var pot := prop(object,"Pot",Vector3.DOWN*0.11,0.30)
				pot.pixel_size = minf(pot.pixel_size,0.56/pot.texture.get_width())
				# The handle fills the right third of the image. Align the bowl with the burner.
				pot.offset.x=.112/pot.pixel_size
				pot.position.y = -0.104 + pot.pixel_size*pot.texture.get_height()*0.5
				contact_shadow(object,Vector3.DOWN*0.105,0.40)
		if label == "Bucket":
			var bucket := prop(object,label,Vector3.DOWN*0.21,0.42)
			if bucket.texture != null:
				bucket.pixel_size = minf(bucket.pixel_size,0.50/bucket.texture.get_width())
				bucket.position.y = -0.21 + bucket.pixel_size*bucket.texture.get_height()*0.5
	var radio := make_pickup(h.world,"Radio",Vector3(1.42,1.145,0.08),0.30,0.50,"cabin")
	var mug := make_pickup(h.world,"Enamel mug",Vector3(1.60,1.145,-0.72),0.16,0.20,"cabin")
	var board := make_pickup(h.world,"Cutting board",Vector3(1.90,1.145,-0.36),0.40,0.30,"cabin")
	for object in [radio,mug,board]:
		object.set_meta("alternate_view","kitchen")
	var board_sprite: Sprite3D = board.get_child(1)
	board_sprite.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	# Leans on the worktop against the tiles, top resting on the wall.
	board_sprite.rotation_degrees = Vector3(-9,-90,0)
	board.get_child(0).rotation_degrees.y = -90
	# Tool roll hangs on the end of the kitchen counter, above the bucket.
	toolkit = make_pickup(h.world,"Tool roll",Vector3(1.52,0.56,0.335),0.24,0.45,"cabin")
	var roll_sprite: Sprite3D = toolkit.get_child(1)
	roll_sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	roll_sprite.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	for c in toolkit.get_children():
		if c.name == "ContactShadow": c.queue_free()
	h.box(Vector3(1.52,0.835,0.312),Vector3(0.40,0.025,0.025),"metal")
	for x in [1.38,1.66]:
		h.box(Vector3(x,0.81,0.322),Vector3(0.02,0.05,0.02),"metal")
	var cells := [
		[1,2,"Canned food"],[2,1,"Jam"],[0,2,"Field ration"],[1,0,"Sardines"],
		[0,1,"Canned food"],[2,3,"Field ration"],[1,3,"Sardines"],[2,0,"Jam"],
		[0,3,"Canned food"],[2,2,"Sardines"],[1,1,"Field ration"],[0,0,"Canned food"]
	]
	for cell in cells:
		var foot := Vector3(-0.93+float(cell[1])*0.62,0.59+float(cell[0])*0.72,0.12)
		fridge_stock.append(make_pickup(h.fridge_food,cell[2],foot,0.34,0.45,"fridge"))

func make_pickup(parent: Node3D, label: String, foot: Vector3, height: float, width: float, view: String) -> Node3D:
	var area: Node3D = h.hotspot(label,Vector3.ZERO,Vector3(width,height,0.27))
	if parent != h.world: area.reparent(parent,false)
	area.position = foot + Vector3.UP*height*0.5
	area.set_meta("view",view)
	var card := prop(area,label,Vector3.DOWN*height*0.5,height)
	if card.texture != null:
		card.pixel_size = minf(card.pixel_size,width/card.texture.get_width())
		var actual_width := card.pixel_size*card.texture.get_width()
		var actual_height := card.pixel_size*card.texture.get_height()
		# v64: sink the foot a little into the surface, so the bottom edge
		# meets the board instead of hovering just above it.
		card.position.y = (actual_height-height)*0.5 - minf(0.015,actual_height*0.07)
		area.get_child(0).position.y = card.position.y
		area.get_child(0).shape.size = Vector3(actual_width,actual_height,0.16)
		if view != "fridge": contact_shadow(area,Vector3.DOWN*height*0.5,actual_width)
	return area

var shadow_material: StandardMaterial3D

# A soft dark oval under a sprite so it rests on the surface instead of floating.
func contact_shadow(parent: Node3D, foot: Vector3, width: float) -> MeshInstance3D:
	if shadow_material == null:
		var img := Image.create(32,16,false,Image.FORMAT_RGBA8)
		for y in 16:
			for x in 32:
				var d := Vector2((x-15.5)/16.0,(y-7.5)/8.0).length()
				var a := clampf(1.0-d,0.0,1.0)
				a = floorf(minf(a*1.8,1.0)*4.0)/4.0*0.85
				img.set_pixel(x,y,Color(0.05,0.03,0.02,a))
		shadow_material = StandardMaterial3D.new()
		shadow_material.albedo_texture = ImageTexture.create_from_image(img)
		shadow_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		shadow_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		shadow_material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		shadow_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	var quad := QuadMesh.new()
	# v64: a tight shadow right under the foot. The old one reached out
	# toward the camera (and sideways on the side shelves), which made the
	# things above it look as if they floated.
	quad.size = Vector2(width*0.95,width*0.32)
	var m := MeshInstance3D.new()
	m.name = "ContactShadow"
	m.mesh = quad
	m.material_override = shadow_material
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.rotation_degrees.x = -90
	m.position = foot + Vector3(0,0.004,0)
	parent.add_child(m)
	return m

func build_stock() -> void:
	stock_body = Node3D.new()
	h.world.add_child(stock_body)
	h.box(Vector3(-1.26,1.135,-4.26),Vector3(1.22,2.27,0.08),"trim",stock_body)
	for x in [-1.88,-0.64]:
		h.box(Vector3(x,1.135,-4.00),Vector3(0.09,2.27,0.53),"wood",stock_body)
	for y in [0.10,0.73,1.18,1.68,2.23]:
		h.box(Vector3(-1.26,y,-4.00),Vector3(1.32,0.065,0.54),"wood",stock_body)
		h.box(Vector3(-1.26,y+0.015,-3.73),Vector3(1.32,0.041,0.04),"oak_edge",stock_body)
	var positions := [
		Vector3(-1.55,1.72,-4.02),Vector3(-0.98,1.72,-3.92),
		Vector3(-1.50,1.22,-3.94),Vector3(-0.90,1.22,-4.05),Vector3(-1.56,0.77,-4.04),Vector3(-1.00,0.77,-3.93),
		Vector3(0.62,1.17,-4.22),Vector3(0.05,1.17,-4.22)
	]
	var random := RandomNumberGenerator.new()
	random.randomize()
	var labels := GEAR.duplicate()
	for index in range(labels.size()-1,0,-1):
		var other := random.randi_range(0,index)
		var previous: String = labels[index]
		labels[index] = labels[other]
		labels[other] = previous
	labels.append("Dog food")
	for index in labels.size():
		var label: String = labels[index]
		var hw := fit(label,shown_size(label,"storage",GEAR_SIZE.get(label,0.2)))
		var item := make_pickup(h.world,label,positions[index],hw.x,hw.y,"storage")
		var counter := Label3D.new()
		counter.name = "Count"
		counter.position = Vector3(0.18,-0.075,0.12)
		counter.font_size = 32
		counter.pixel_size = 0.002
		counter.modulate = Color("ead9ae")
		item.add_child(counter)
		stock.append(item)
	var access: Node3D = h.hotspot("Storage shelf",Vector3(-1.26,1.15,-3.76),Vector3(1.32,2.20,0.12))
	access.set_meta("outline_root",stock_body)
	access.set_meta("outline_extra",[h.get_meta("sideboard_root")])
	var lower_access: Node3D = h.hotspot("Storage shelf",Vector3(0.22,1.36,-3.93),Vector3(1.60,0.40,0.10))
	lower_access.set_meta("outline_root",stock_body)
	lower_access.set_meta("outline_extra",[h.get_meta("sideboard_root")])
	for area in h.interactables:
		if area.get_meta("label") == "Rear window":
			area.set_meta("alternate_view","storage")
			break

# Extra wall shelf on the right, between the door and the driver's seat.
func build_right_shelf() -> void:
	for y in [1.00,1.40,1.80]:
		h.box(Vector3(1.86,y,2.40),Vector3(0.30,0.04,1.00),"oak_edge")
		for z in [1.98,2.82]:
			h.box(Vector3(1.99,y-0.07,z),Vector3(0.04,0.10,0.04),"trim")
		h.box(Vector3(1.72,y+0.04,2.40),Vector3(0.02,0.04,1.00),"metal")

func build_decor() -> void:
	build_right_shelf()
	h.hotspot("Left shelf",Vector3(-1.62,1.15,2.02),Vector3(0.64,0.80,1.0))
	h.hotspot("Right shelf",Vector3(1.86,1.42,2.40),Vector3(0.34,1.02,1.02))
	# Treetops that show through the open roof hatch.
	var spruce := load_picture("forest_tree_spruce_tall")
	if spruce != null:
		art["hatch_spruce"] = spruce
		for spot in [Vector3(1.6,2.9,-3.2),Vector3(-2.2,2.9,-1.6),Vector3(-0.6,2.9,-4.4),Vector3(2.4,2.9,0.6)]:
			var tree := prop(h.world,"hatch_spruce",spot,6.5)
			tree.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	h.hotspot("Roof hatch",Vector3(0.11,2.64,-0.5),Vector3(0.84,0.12,0.78))
	for entry in DECOR:
		var label: String = entry[0]
		if label in preload("res://gear.gd").REMOVED: continue
		var texture := load_picture(entry[1])
		# v35: the rod is drawn in code until art/fishing_rod.png exists.
		if texture == null and entry[1] == "fishing_rod": texture = preload("res://outdoor_stop.gd").rod_placeholder()
		if texture == null: continue
		art[label] = texture
		# v38: real size, softly lifted to a readable minimum for its view.
		var hw := Vector2(entry[3],entry[3]*3.0)
		if REAL_SIZE.has(label): hw = fit(label,shown_size(label,entry[4],entry[3]))
		var item := make_pickup(h.world,label,entry[2],hw.x,hw.y,entry[4])
		if entry[5] != "": item.set_meta("alternate_view",entry[5])
		if LIE.has(label):
			# Laid on its side: the long edge rests on the surface.
			var card: Sprite3D = item.find_children("*","Sprite3D",false,false)[0]
			var img: Image = card.texture.get_image()
			var thick: float = card.pixel_size*(img.get_used_rect().size.x if img != null else card.texture.get_width())
			card.billboard = BaseMaterial3D.BILLBOARD_DISABLED
			item.rotation.z = deg_to_rad(LIE[label])
			item.position = entry[2] + Vector3(0,thick*0.5+0.005,0)
			for child in item.get_children():
				if child is MeshInstance3D: child.hide()
		if label == "Matches": h.set_meta("shelf_matches",item)

# Scenery at the stop: plants, rocks and goods, sized like the real thing.
func build_stop_scenery(kiosk: Node3D) -> void:
	var plants := [
		["fern",Vector3(5.95,0,8.75),0.75],["reeds",Vector3(5.75,0,8.35),0.95],
		["dry_grass",Vector3(7.75,0.1,8.75),0.40],["dry_grass",Vector3(10.05,0,8.10),0.45],
		["gray_rock",Vector3(5.55,0,7.35),0.38],["mossy_rock",Vector3(11.70,0,9.25),0.45],
		["brown_mushrooms",Vector3(6.95,0,7.85),0.13],["amanita_mushrooms",Vector3(5.30,0,9.45),0.18],
		["branch_pile",Vector3(12.05,0,8.05),0.35],["fallen_moss_log",Vector3(12.40,0,10.20),0.42],
		["white_flowers",Vector3(9.95,0.1,8.80),0.20],["oak_sapling",Vector3(4.55,0,8.70),1.30],
		["birch",Vector3(3.30,0,12.80),5.20],["pine_boughs",Vector3(11.10,0,7.70),0.25],
	]
	for p in plants:
		var tex := load_picture(p[0])
		if tex == null: continue
		var key: String = "scenery_" + p[0]
		art[key] = tex
		var sprite := prop(h.world,key,p[1],p[2])
		sprite.pixel_size = minf(sprite.pixel_size,p[2]*4.0/tex.get_width())
	# Goods left on the kiosk counter replace the plain boxes.
	var goods := [["peaches_jar",-0.45,0.26],["sardine_tin",0.0,0.14],["ration_pouch",0.45,0.26]]
	for g in goods:
		var tex := load_picture(g[0])
		if tex == null: continue
		art["goods_" + g[0]] = tex
		prop(kiosk,"goods_" + g[0],Vector3(g[1],-0.41,0.0),g[2])
	# Car parts leaning by the boarded door.
	for part in [["washer_fluid",Vector3(7.80,0.1,9.10),0.32],["jumper_cables",Vector3(6.80,0.1,9.15),0.30]]:
		var tex := load_picture(part[0])
		if tex == null: continue
		art["part_" + part[0]] = tex
		prop(h.world,"part_" + part[0],part[1],part[2])

func build_lantern() -> void:
	# Leave the shelf below the rear window free for dog food.
	lantern = make_pickup(h.world,"Lantern",Vector3(0.72,1.17,-4.18),0.32,0.28,"storage")
	lantern.set_meta("alternate_view","cabin")
	lantern_sprite = lantern.get_child(1)
	lantern_light = OmniLight3D.new()
	lantern_light.position = Vector3(-0.11,0.18,0.21)
	lantern_light.light_color = Color("ebb36d")
	lantern_light.light_energy = 1.65
	lantern_light.omni_range = 4.25
	lantern.add_child(lantern_light)
	set_lantern(false)

func set_lantern(lit: bool) -> void:
	lantern_light.visible = lit
	lantern_sprite.shaded = not lit

func sync_stock() -> void:
	sync_grove(h.night)
	toolkit.visible = h.tool_charges > 0
	if h.has_meta("shelf_matches") and h.survival != null: h.get_meta("shelf_matches").visible = h.survival.matches > 0
	for slot in stock:
		var amount: int = h.gear_count(slot.get_meta("label"))
		slot.visible = amount > 0
		slot.get_node("Count").text = str(amount) if amount > 1 else ""
	for i in fridge_stock.size(): fridge_stock[i].visible = i < h.food

func fir(root: Node3D, base: Vector3, height: float, width: float, variant: int) -> void:
	var key: String = ["forest_tree_spruce_dense","forest_tree_spruce_tall","forest_tree_pine_bent","forest_tree_spruce_dense"][variant%4]
	if not art.has(key): art[key] = load_picture(key)
	if art[key] != null:
		var pine := prop(root,key,base,height)
		pine.flip_h = variant%3 == 1
		pine.scale.x = clampf(3.2*width/height,0.68,1.05)
		grove.register(pine,key)
		return
	h.cylinder(base+Vector3.UP*height*0.28,width*0.10,height*0.56,"bark",root)
	for i in 4:
		var mesh := CylinderMesh.new()
		mesh.top_radius = width*0.08
		mesh.bottom_radius = width*(1.0-i*0.17)
		mesh.height = height*0.41
		mesh.radial_segments = 5
		var branch := MeshInstance3D.new()
		branch.mesh = mesh
		branch.material_override = h.materials["leaves_light" if (variant+i)%4 == 0 else "leaves"]
		branch.position = base + Vector3.UP*height*(0.39+i*0.14)
		branch.rotation.y = float(i+variant)*0.47
		root.add_child(branch)

func build_landscape() -> void:
	var ground := Vector3(0,-0.27,19)
	h.box(ground,Vector3(146,0.23,150),"grass")
	h.box(Vector3(7.5,-0.13,7.6),Vector3(9.4,0.10,12.5),"road")
	road = Node3D.new()
	h.world.add_child(road)
	build_road_mesh()
	var random := RandomNumberGenerator.new()
	random.seed = 713
	for i in 28:
		var z := 8.0+i*3.1
		if i%2 == 0:
			var dash: Node3D = h.box(Vector3(road_x(z),-0.058,z),Vector3(0.085,0.012,2.25),"cream",road)
			road_markers.append(dash)
			for vergeside in [-1,1]:
				var post := Node3D.new()
				post.position = Vector3(road_x(z) + vergeside*3.13,-0.16,z)
				road.add_child(post)
				h.box(Vector3(0,0.40,0),Vector3(0.12,0.80,0.12),"cream",post)
				h.box(Vector3(0,0.62,0),Vector3(0.13,0.18,0.13),"trim",post)
				h.box(Vector3(0,0.65,-0.071),Vector3(0.076,0.065,0.014),"cream",post)
				post.set_meta("offset_x",vergeside*3.13)
				road_markers.append(post)
		for side in [-1,1]:
			var x: float = side*(4.4+random.randf_range(0.2,8.0))
			if side > 0 and z < 17.0: continue
			var cluster := Node3D.new()
			cluster.position = Vector3(road_x(z)+x,-0.16,z)
			cluster.set_meta("offset_x",x)
			road.add_child(cluster)
			fir(cluster,Vector3.ZERO,random.randf_range(3.2,7.7),random.randf_range(0.57,1.26),i)
			road_details.append(cluster)
	for i in 23:
		var x := random.randf_range(-18,20)
		var z := random.randf_range(-21,2)
		if absf(x)<3.1: continue
		if x > 2.0 and x < 8.0 and z > -3.0: continue
		fir(h.world,Vector3(x,-0.16,z),random.randf_range(3.4,6.2),random.randf_range(0.55,1.04),i)
	build_stop()
	for i in 24:
		var x := random.randf_range(4.0,24.0)
		var z := random.randf_range(-6.5,21.0)
		if z > 4.0 and z < 12.5 and x < 12.4: continue
		if i%4 == 0:
			h.v4.ellipsoid(h.world,Vector3(x,-0.06,z),Vector3(0.90,0.38,0.70),"metal")
		else:
			h.v4.ellipsoid(h.world,Vector3(x,0.04,z),Vector3(0.75,0.43,0.68),"leaves")
	for i in 9:
		var x := random.randf_range(2.85,5.1)
		var z := random.randf_range(-3.3,2.8)
		h.box(Vector3(x,-0.145,z),Vector3(random.randf_range(0.12,0.45),0.03,0.29),"road")
	for i in 12:
		var z := 18.0 + i*4.3
		var x := road_x(z) - 4.12
		h.box(Vector3(x,0.28,z),Vector3(0.13,0.83,0.13),"bark")
		var rail: Node3D = h.box(Vector3(x,0.56,z+2.12),Vector3(0.13,0.17,4.35),"metal")
		rail.rotation.y = atan2(road_x(z+4.3)-road_x(z),4.3)
	for i in 8:
		var z := 17.0+i*10.0
		var x := road_x(z)+7.1
		h.cylinder(Vector3(x,1.8,z),0.082,3.96,"bark")
		h.box(Vector3(x,3.55,z),Vector3(0.98,0.10,0.10),"trim")
		if i < 7:
			for side in [-0.38,0.38]:
				h.v4.link(h.world,Vector3(x+side,3.62,z),Vector3(road_x(z+10.0)+7.1+side,3.62,z+10.0),0.014,"trim")
	for i in 20:
		var a := i*0.125
		var x := -25.0 + i*2.7
		var mound: Node3D = h.v4.ellipsoid(h.world,Vector3(x,-1.7,66.0+sin(a*8.0)*9.0),Vector3(10,8.0+sin(a*9.0)*4.0,12),"leaves")
		mound.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func road_x(z: float) -> float:
	var t := maxf(z-12.0,0.0)
	return 6.3*(1.0-cos(t*0.054))*smoothstep(0.0,24.0,t)

func build_road_mesh() -> void:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(-9,55):
		var a := i*2.0
		var b := a+2.0
		var left_a := Vector3(road_x(a)-2.82,-0.074,a)
		var right_a := Vector3(road_x(a)+2.82,-0.074,a)
		var left_b := Vector3(road_x(b)-2.82,-0.074,b)
		var right_b := Vector3(road_x(b)+2.82,-0.074,b)
		for point in [left_a,right_a,left_b,right_a,right_b,left_b]:
			surface.set_normal(Vector3.UP)
			surface.set_uv(Vector2(point.x,point.z)*0.25)
			surface.add_vertex(point)
	var asphalt := MeshInstance3D.new()
	asphalt.mesh = surface.commit()
	asphalt.material_override = h.materials.road
	road.add_child(asphalt)

func build_door_scenery() -> void:
	# In-world turnout seen through the peephole. The near ground remains clear for the rain action.
	h.box(Vector3(6.6,-0.135,1.45),Vector3(6.70,0.09,3.22),"road")
	for i in 8:
		var z := -5.2+i*1.52
		var x := 10.55+sin(i*0.72)*0.48
		h.box(Vector3(x,0.55,z),Vector3(0.14,1.38,0.16),"bark")
		if i < 7:
			var next_x := 10.55+sin((i+1)*0.72)*0.48
			for y in [0.39,0.84]:
				var slat: Node3D = h.box(Vector3((x+next_x)*0.50,y,z+0.76),Vector3(0.075,0.105,1.58),"wood")
				slat.rotation.y = atan2(next_x-x,1.52)
	var spruce := load_picture("forest_tree_spruce_dense")
	for i in 12:
		var x := 12.0 + float(i%3)*2.0
		var z := -9.5+float(i)*1.6
		if spruce != null:
			art["door_spruce"] = spruce
			prop(h.world,"door_spruce",Vector3(x,-0.16,z),4.6+float(i%4)*1.03)
		else:
			fir(h.world,Vector3(x,-0.16,z),4.6+float(i%4)*1.03,0.83+float(i%3)*0.23,i)
	for pair in [["fern",Vector3(4.2,-0.09,-0.4),0.5],["dry_grass",Vector3(4.9,-0.09,2.3),0.45],["fern",Vector3(8.6,-0.09,2.6),0.6],["dry_grass",Vector3(6.4,-0.09,-1.6),0.4]]:
		var t := load_picture(pair[0])
		if t == null: continue
		art["door_"+pair[0]] = t
		prop(h.world,"door_"+pair[0],pair[1],pair[2])
	var back := load_picture("forrude")
	if back != null:
		var plate := Sprite3D.new()
		plate.texture = back
		plate.region_enabled = true
		plate.region_rect = Rect2(0,0,back.get_width()*0.35,back.get_height()*0.75)
		plate.pixel_size = 22.0/(back.get_width()*0.35)
		plate.shaded = false
		plate.modulate = Color(0.82,0.86,0.86)
		plate.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		plate.position = Vector3(19.0,5.5,1.2)
		plate.rotation_degrees.y = -90
		h.world.add_child(plate)
		frost.side = plate
	for i in 9:
		var x := 7.9+cos(float(i)*2.4)*1.42
		var z := -2.0+float(i)*0.69
		h.v4.ellipsoid(h.world,Vector3(x,-0.12,z),Vector3(0.36,0.19,0.25),"trim")
	h.box(Vector3(7.6,0.26,-0.86),Vector3(0.92,0.16,0.62),"wood")
	for z in [-1.12,-0.58]:
		h.box(Vector3(7.6,0.05,z),Vector3(0.79,0.44,0.09),"trim")
	var fill := OmniLight3D.new()
	fill.position = Vector3(3.2,1.9,1.17)
	fill.light_color = Color("ebc199")
	fill.light_energy = 0.63
	fill.omni_range = 4.6
	h.world.add_child(fill)

func stop_label(parent: Node3D, words: String, at: Vector3, color: Color, font_size: int) -> void:
	var sign := Label3D.new()
	sign.text = words
	sign.position = at
	sign.rotation_degrees.y = 180
	sign.font_size = font_size
	sign.outline_size = 3
	sign.pixel_size = 0.0039
	sign.modulate = color
	sign.outline_modulate = Color("353028")
	parent.add_child(sign)

func build_stop() -> void:
	h.box(Vector3(8.7,0.98,10.6),Vector3(4.05,2.28,2.65),"wood")
	h.box(Vector3(8.7,2.15,10.56),Vector3(4.66,0.14,3.00),"trim")
	for strip in 12:
		h.box(Vector3(6.57+strip*0.386,2.236,10.54),Vector3(0.045,0.039,2.90),"metal")
	h.box(Vector3(8.7,0.025,9.30),Vector3(4.29,0.15,0.96),"road")
	h.box(Vector3(7.25,0.78,9.22),Vector3(0.78,1.80,0.11),"green")
	h.box(Vector3(7.46,0.82,9.04),Vector3(0.14,0.039,0.16),"metal")
	for y in [0.57,0.99]:
		var slat: Node3D = h.box(Vector3(7.25,y,9.10),Vector3(0.91,0.10,0.09),"oak_edge")
		slat.rotation_degrees.z = -9 if y < 0.8 else 7
	for i in 15:
		fir(h.world,Vector3(3.0+0.92*i,-0.16,14.4+sin(i*1.73)*2.1),2.6+float(i%5)*0.63,0.65+float(i%4)*0.16,i)

	var kiosk: Node3D = h.hotspot("Service kiosk",Vector3(8.93,1.31,9.08),Vector3(1.85,1.34,0.38))
	h.box(Vector3(0,-0.03,0.14),Vector3(1.57,0.84,0.085),"black",kiosk)
	h.box(Vector3(0,-0.48,-0.11),Vector3(1.85,0.105,0.51),"oak_edge",kiosk)
	for x in [-0.81,0.81]:
		h.box(Vector3(x,0.0,0.00),Vector3(0.095,0.99,0.15),"oak_edge",kiosk)
	h.box(Vector3(0,0.58,0.02),Vector3(1.90,0.28,0.13),"kitchen_tile",kiosk)
	stop_label(kiosk,"SERVICE",Vector3(0,0.58,-0.052),Color("fff0cb"),39)
	for i in 7:
		var x := -0.75+i*0.25
		var shade: Node3D = h.box(Vector3(x,0.35,-0.22),Vector3(0.25,0.042,0.54),"green" if i%2 == 0 else "oak_edge",kiosk)
		shade.rotation_degrees.x = 12.0
	build_stop_scenery(kiosk)

	var tank: Node3D = h.hotspot("Rain tank",Vector3(6.48,0.58,8.12),Vector3(0.89,1.36,0.82))
	h.cylinder(Vector3(0,-0.07,0),0.38,1.15,"blue",tank)
	for y in [-0.46,0.37,0.52]:
		h.cylinder(Vector3(0,y,0),0.396,0.058,"metal",tank)
	h.box(Vector3(0,-0.36,-0.40),Vector3(0.12,0.055,0.16),"metal",tank)
	h.box(Vector3(0,-0.407,-0.46),Vector3(0.07,0.081,0.06),"metal",tank)
	h.box(Vector3(0,0.33,-0.37),Vector3(0.53,0.19,0.035),"trim",tank)
	stop_label(tank,"WATER",Vector3(0,0.33,-0.395),Color("d4e4dd"),31)

	var cabinet: Node3D = h.hotspot("Rescue cabinet",Vector3(10.64,0.79,8.43),Vector3(0.83,1.64,0.55))
	h.box(Vector3(0,0.15,0.03),Vector3(0.72,1.25,0.41),"red",cabinet)
	h.box(Vector3(0,-0.54,0.13),Vector3(0.12,0.49,0.12),"metal",cabinet)
	h.box(Vector3(0,0.12,-0.19),Vector3(0.55,1.02,0.055),"trim",cabinet)
	var rescue_card := prop(cabinet,"Rescue badge",Vector3(0,0.12,-0.226),0.42)
	if rescue_card.texture != null:
		rescue_card.pixel_size = minf(rescue_card.pixel_size,0.51/rescue_card.texture.get_width())
	rescue_card.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	rescue_card.rotation_degrees.y = 180
	h.box(Vector3(0.29,0.00,-0.24),Vector3(0.058,0.16,0.066),"metal",cabinet)
	for sliver in [[-0.09,-0.20,32.0],[0.064,-0.36,-28.0],[0.15,-0.19,51.0]]:
		var crack: Node3D = h.box(Vector3(sliver[0],sliver[1],-0.228),Vector3(0.012,0.24,0.012),"cream",cabinet)
		crack.rotation_degrees.z = sliver[2]
	for target in [kiosk,tank,cabinet]:
		target.set_meta("view","stop")
		stop_targets.append(target)
		# v67: the kiosk stop is gone; the set stays unbuilt-on and unclickable.
		target.visible = false

	h.cylinder(Vector3(11.25,1.65,8.6),0.075,3.54,"metal")
	h.box(Vector3(10.97,3.39,8.58),Vector3(0.66,0.18,0.32),"trim")
	h.box(Vector3(10.91,3.28,8.58),Vector3(0.43,0.06,0.23),"cream")
	var light := OmniLight3D.new()
	light.position = Vector3(10.91,3.11,8.58)
	light.light_color = Color("ffcb86")
	light.light_energy = 1.65
	light.omni_range = 7.0
	h.world.add_child(light)

func build_actors() -> void:
	h.companion = Node3D.new()
	# v73: further down the bench and toward the aisle, so the jug on the
	# table never hides the passenger from the seat.
	h.companion.position = Vector3(-1.20,0.83,-1.72)
	h.world.add_child(h.companion)
	prop(h.companion,"Passenger",Vector3.ZERO,0.99)
	# v89: the dog and the cat are figures; pets.gd puts them here.
	var dog := Node3D.new()
	dog.position = Vector3(0.22,0.034,-2.10)
	h.world.add_child(dog)
	var cat := Node3D.new()
	cat.position = Vector3(-1.655,1.402,1.10)
	h.world.add_child(cat)
	h.v4.dog = dog
	h.v4.cat = cat
	var actor_points := {"Passenger":h.companion.position+Vector3.UP*0.62,"Dog":dog.position+Vector3.UP*0.42,"Cat":cat.position+Vector3.UP*0.17}
	for area in h.interactables:
		var label: String = area.get_meta("label","")
		if actor_points.has(label):
			area.position = actor_points[label]
			if label == "Dog": area.get_child(0).shape.size = Vector3(0.95,0.84,0.80)
			if label == "Cat": area.get_child(0).shape.size = Vector3(0.52,0.38,0.34)
			if label == "Passenger": area.get_child(0).shape.size = Vector3(0.70,1.15,0.35)

func build_visitor_dialogue() -> void:
	# Black speech box with teal text, set inside the door-viewer image.
	dialogue = PanelContainer.new()
	dialogue.position = Vector2(700,150)
	dialogue.custom_minimum_size = Vector2(430,0)
	dialogue.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var box := StyleBoxFlat.new()
	box.bg_color = Color(0.0,0.012,0.012,0.92)
	box.content_margin_left = 26
	box.content_margin_right = 26
	box.content_margin_top = 22
	box.content_margin_bottom = 24
	dialogue.add_theme_stylebox_override("panel",box)
	dialogue_tail = Polygon2D.new()
	dialogue_tail.visible = false
	h.add_child(dialogue_tail)
	h.add_child(dialogue)
	dialogue_text = Label.new()
	dialogue_text.custom_minimum_size.x = 378
	dialogue_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dialogue_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	dialogue_text.add_theme_font_size_override("font_size",20)
	dialogue_text.add_theme_color_override("font_color",Color("7fe3cf"))
	dialogue_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dialogue.add_child(dialogue_text)
	hide_visitor_dialogue()

func show_visitor_dialogue(speaker: String, line: String) -> void:
	dialogue_text.text = line if speaker == "Stranger" else "%s: %s" % [speaker,line]
	dialogue.show()
	if h.get("voices") != null: h.voices.speak(str(h.survival.visitor.get("id","")),line,"","door")
	# Typewriter reveal, and the visitor leans toward the door while talking.
	dialogue_text.visible_ratio = 0.0
	var chars := float(dialogue_text.text.length())
	var t := dialogue.create_tween()
	t.tween_property(dialogue_text,"visible_ratio",1.0,clampf(chars*0.022,0.3,2.2))
	var figure: Control = h.peephole_picture.get_node("Visitor")
	if figure.texture != null:
		figure.pivot_offset = figure.size*Vector2(0.5,0.18)
		var lean := figure.create_tween()
		lean.tween_property(figure,"scale",Vector2.ONE*1.035,0.18).set_trans(Tween.TRANS_SINE)
		lean.tween_property(figure,"scale",Vector2.ONE,0.5).set_trans(Tween.TRANS_SINE)

func hide_visitor_dialogue() -> void:
	if h.get("voices") != null: h.voices.hush()
	dialogue.hide()
	dialogue_tail.hide()

func build_rain() -> void:
	rain_mesh = GPUParticles3D.new()
	rain_mesh.amount = 460
	rain_mesh.lifetime = 0.72
	rain_mesh.position = Vector3(6.2,5.2,1.15)
	rain_mesh.visibility_aabb = AABB(Vector3(-7,-8,-10),Vector3(14,12,20))
	var flow := ParticleProcessMaterial.new()
	flow.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	flow.emission_box_extents = Vector3(3.2,0.5,5)
	flow.direction = Vector3(-0.06,-1,0.12)
	flow.spread = 4
	flow.initial_velocity_min = 6.0
	flow.initial_velocity_max = 8.0
	flow.gravity = Vector3(0,-7.0,0)
	rain_mesh.process_material = flow
	var drop := BoxMesh.new()
	drop.size = Vector3(0.014,0.27,0.014)
	var mist := StandardMaterial3D.new()
	mist.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mist.albedo_color = Color("879eb1")
	drop.material = mist
	rain_mesh.draw_pass_1 = drop
	rain_mesh.emitting = false
	h.world.add_child(rain_mesh)

func build_hatch() -> void:
	var center := Vector3(0.11,2.68,-0.5)
	for x in [-0.38,0.38]:
		h.box(center+Vector3(x,0,0),Vector3(0.077,0.095,0.74),"trim")
	for z in [-0.36,0.36]:
		h.box(center+Vector3(0,0,z),Vector3(0.83,0.095,0.08),"trim")
	hatch = Node3D.new()
	hatch.position = center+Vector3(0,0,0.29)
	h.world.add_child(hatch)
	h.box(Vector3(0,0,-0.29),Vector3(0.68,0.08,0.61),"metal",hatch)
	h.box(Vector3(0,-0.069,-0.41),Vector3(0.20,0.05,0.07),"trim",hatch)
	leak_drops = GPUParticles3D.new()
	leak_drops.amount = 7
	leak_drops.lifetime = 0.6
	leak_drops.position = center+Vector3(0.14,-0.11,-0.30)
	var flow := ParticleProcessMaterial.new()
	flow.gravity = Vector3(0,-6,0)
	leak_drops.process_material = flow
	leak_drops.draw_pass_1 = rain_mesh.draw_pass_1
	leak_drops.emitting = false
	h.world.add_child(leak_drops)

func show_leak() -> void:
	hatch.rotation_degrees.x = -14
	leak_drops.emitting = true

func cue_leak(use_tape: bool) -> void:
	var camera: Camera3D = h.camera
	var origin := camera.transform
	cinematic = true
	var look: Tween = h.create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	look.tween_property(camera,"position",Vector3(0.18,1.58,0.72),0.60)
	look.parallel().tween_property(camera,"rotation_degrees",Vector3(43,3,0),0.60)
	await look.finished
	if use_tape:
		var strip: MeshInstance3D = h.box(Vector3(0.31,2.42,-0.63),Vector3(0.35,0.018,0.08),"trim")
		var seal: Tween = h.create_tween().set_trans(Tween.TRANS_SINE)
		seal.tween_property(hatch,"rotation_degrees:x",0.0,0.31)
		seal.parallel().tween_property(strip,"position:y",2.63,0.34)
		await seal.finished
		leak_drops.emitting = false
		strip.queue_free()
	await h.get_tree().create_timer(0.46).timeout
	var back: Tween = h.create_tween().set_trans(Tween.TRANS_SINE)
	back.tween_property(camera,"transform",origin,0.51)
	await back.finished
	leak_drops.emitting = false
	cinematic = false

func cue_rain(item: Node3D) -> void:
	var camera: Camera3D = h.camera
	var original := camera.transform
	var origin := item.position
	cinematic = true
	rain_mesh.emitting = true
	await h.get_tree().create_timer(0.20).timeout
	var approach: Tween = h.create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	approach.tween_property(camera,"position",Vector3(0.64,1.29,1.10),0.60)
	approach.parallel().tween_property(camera,"rotation_degrees",Vector3(-17,-87,0),0.60)
	await approach.finished
	var open: Tween = h.create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	open.tween_property(door,"rotation_degrees:y",93.0,0.53)
	open.parallel().tween_property(item,"position",Vector3(1.46,0.76,1.12),0.43)
	open.tween_property(item,"position",Vector3(2.42,0.37,1.13),0.50)
	open.parallel().tween_property(camera,"position",Vector3(1.70,0.94,1.12),0.50)
	open.parallel().tween_property(camera,"rotation_degrees",Vector3(-29,-88,0),0.50)
	open.tween_property(item,"position",Vector3(2.55,0.27,1.13),0.26)
	await open.finished
	await h.get_tree().create_timer(0.52).timeout
	var shut: Tween = h.create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	shut.tween_property(item,"position",Vector3(1.43,0.64,1.14),0.40)
	shut.parallel().tween_property(camera,"position",Vector3(0.75,1.29,1.12),0.40)
	shut.parallel().tween_property(camera,"rotation_degrees",Vector3(-18,-87,0),0.40)
	shut.tween_property(door,"rotation_degrees:y",0.0,0.43)
	shut.parallel().tween_property(item,"position",origin,0.43)
	shut.tween_property(camera,"transform",original,0.57)
	await shut.finished
	rain_mesh.emitting = false
	cinematic = false

func tick_road(delta: float) -> void:
	for object in road_details:
		object.position.z -= delta*8.5
		if object.position.z < 6.4: object.position.z += 86.8
		object.position.x = road_x(object.position.z) + float(object.get_meta("offset_x",0.0))
	for marker in road_markers:
		marker.position.z -= delta*8.5
		if marker.position.z < 6.4: marker.position.z += 86.8
		var z := marker.position.z
		marker.position.x = road_x(z) + float(marker.get_meta("offset_x",0.0))
		marker.rotation.y = atan2(road_x(z+1.0)-road_x(z),1.0)
