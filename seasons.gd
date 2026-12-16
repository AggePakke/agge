extends RefCounted
# Still Here v56: winter, a permanent event (Agge). Some time in the fourth
# or fifth week (different every run) the first snow falls, and it stays.
# From then on: nights eat more of you, cold nights come more often, water
# is harder to find (the streams freeze), hunting and fishing get worse, and
# a lit stove matters. Rain becomes snow you can melt, if you have a fire.
# Radio and the sky warn you a few days ahead.

var s
var h
var winter_day := 0
var winter := false
var warned := false
var melt_day := -1

func setup(survival) -> void:
	s = survival
	h = survival.h
	# v69: on the long dark the winter comes early.
	winter_day = h.rng.randi_range(12,18) if s.hard() else h.rng.randi_range(18,30)

# Called from overnight(), before the morning text is built.
func morning(lines: Array) -> void:
	roll_weather(lines)
	if winter: return  # v57: the cold now lives in survival.warmth
	if not warned and h.day >= winter_day - 3:
		warned = true
		lines.append("Geese overhead all morning, flying south in long lines. The air smells of metal.")
	if h.day >= winter_day:
		winter = true
		if h.music != null: h.music.play("winter")
		first_snow_pending = true

var first_snow_pending := false

func first_snow_card() -> bool:
	if not first_snow_pending: return false
	first_snow_pending = false
	s.jobs.open_card("Winter","You wake to a white world. Snow on the hood, on the road, on everything, and more coming down. It won't go away again.\nFrom now on nights are colder and hungrier, the water runs thin under the ice, and game hides. A fire matters. Snow melts into water, with a fire and a pot.")
	s.add_choice({"label":"Pull the blankets closer","win":func():
		s.change_mood(-4)
		return "Mood -4. You count what's in the fridge twice."})
	return true

# Extra hunger and thirst every night in winter.
func night_hunger() -> int:
	return 6 if winter else 0

# v57: a hot day dries you out by night.
func night_thirst() -> int:
	return 5 if weather == "heat" else 0

func cold_weight(w: Dictionary) -> void:
	if not winter: return
	w["kulde"] = int(w.get("kulde",8))*3 + 6
	w["m_freeze"] = int(w.get("m_freeze",0)) + 6
	for k in ["regn","laek","hagl"]:
		if w.has(k): w[k] = int(w[k]/3)

# v57: the day's weather, told in a sentence, nudging the day's odds.
var weather := "clear"
const WEATHER_TEXT := {
	"fog":["Fog this morning, thick enough to lose the hood in. Things out there won't see you either.","A white fog sits on the road. Sounds come from nowhere."],
	"heat":["It's hot already at dawn. Everything will be thirstier today, you too.","No wind, no cloud, a white sun. A thirsty day."],
	"storm":["Black clouds from the west and rain sideways. A day to stay inside, if you can.","Thunder before breakfast. The road will be a river."],
	"wind":["A hard wind from behind, carrying every sound and smell down the road.","The wind is up. The camper creaks on its springs."],
	"drizzle":["A thin drizzle. You set the %s out and get a little water. Water +1.","Gray drizzle all morning. A little runs off the roof into the %s. Water +1."]}
# v68 (continuity): with nothing to catch it in, the rain just falls.
const DRIZZLE_DRY := ["A thin drizzle on the roof. Nothing to catch it in.","Gray drizzle all morning. It runs off the roof into the mud."]

func roll_weather(lines: Array) -> void:
	var r: float = h.rng.randf()
	if r < 0.55: weather = "clear"
	elif r < 0.70: weather = "fog"
	elif r < 0.80: weather = "heat" if not winter else "clear"
	elif r < 0.87: weather = "wind"
	elif r < 0.92: weather = "storm"
	else: weather = "drizzle" if not winter else "fog"
	if weather == "clear": return
	var t: Array = WEATHER_TEXT[weather]
	if weather == "drizzle":
		var vessel := ""
		for v in ["Bucket","Pot"]:
			if h.owns(v): vessel = v.to_lower(); break
		if vessel == "":
			lines.append(DRIZZLE_DRY[h.rng.randi() % DRIZZLE_DRY.size()])
			return
		lines.append(t[h.rng.randi() % t.size()] % vessel)
		s.give("water",1)
		return
	lines.append(t[h.rng.randi() % t.size()])

# For odds: hunting, fishing, foraging and water.
func mods() -> Array:
	return [[winter,-12,"winter: everything is frozen or hiding"],[weather == "fog",6,"the fog hides you"],
		[weather == "heat",-6,"the heat wears you down"],[weather == "wind",-5,"the wind carries your scent"],[weather == "storm",-12,"the storm"],
		[s.past == "hunter",10,"you grew up hunting"],[s.past == "nurse",-6,"you never learned the woods"],[s.past == "mechanic",-5,"your knee"]]

func water_scale() -> float:
	return 0.6 if winter else 1.0

# Snow can be melted on the stove: a winter-only water source.
func can_melt() -> bool:
	return winter and s.stove_day == h.day

func tint(base: Color) -> Color:
	if winter: ensure_snow()
	return base.lerp(Color(0.92,0.95,1.0),0.5) if winter else base

func snow_texture() -> ImageTexture:
	var img := Image.create(160,90,false,Image.FORMAT_RGBA8)
	var r := RandomNumberGenerator.new()
	r.seed = 77
	for y in 90:
		for x in 160:
			var ground := clampf((float(y)-58.0)/10.0,0.0,1.0)
			var bump := sin(x*0.21)*2.0 + sin(x*0.07+1.0)*3.0
			if float(y) > 58.0 + bump: ground = maxf(ground,0.75)
			var a := 0.16 + 0.7*ground + r.randf_range(-0.05,0.05)
			if r.randf() < 0.012: a = 0.9
			img.set_pixel(x,y,Color(0.93,0.95,1.0,clampf(a,0.0,0.92)))
	return ImageTexture.create_from_image(img)

# Snow falling past the windshield and the rear window.
var snow: Array = []
func ensure_snow() -> void:
	if not snow.is_empty() or h.world == null: return
	# A layer of snow over every outside picture: white ground, pale air.
	var tex := snow_texture()
	for panel in h.stage.exterior_panels:
		if not is_instance_valid(panel): continue
		var q := MeshInstance3D.new()
		var qm := QuadMesh.new()
		qm.size = (panel.mesh as QuadMesh).size
		q.mesh = qm
		var m := StandardMaterial3D.new()
		m.albedo_texture = tex
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		m.disable_fog = true
		q.material_override = m
		var toward: Vector3 = panel.to_local(Vector3(0,1.7,0))
		q.position = Vector3(0,0,signf(toward.z)*0.015)
		q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		panel.add_child(q)
		snow.append(q)
	for spot in [[Vector3(0,2.4,5.5),Vector3(2.4,0.4,0.12)],[Vector3(0,2.4,-5.3),Vector3(1.6,0.4,0.5)],[Vector3(2.6,2.4,0.8),Vector3(0.3,0.4,2.0)]]:
		var p := CPUParticles3D.new()
		p.amount = 90
		p.lifetime = 3.0
		p.preprocess = 3.0
		p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		p.emission_box_extents = spot[1]
		p.direction = Vector3(0.2,-1,0)
		p.spread = 15.0
		p.gravity = Vector3(0,-0.6,0)
		p.initial_velocity_min = 0.5
		p.initial_velocity_max = 0.9
		var q := QuadMesh.new()
		q.size = Vector2(0.025,0.025)
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.95,0.97,1.0)
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		q.material = m
		p.mesh = q
		p.position = spot[0]
		h.world.add_child(p)
		p.emitting = true
		snow.append(p)
