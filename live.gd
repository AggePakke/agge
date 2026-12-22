extends SubViewport
# Still Here v89: a picture that is alive. One figure in its own little world,
# drawn at the game's low resolution on nothing at all, to be shown wherever a
# painted cut-out used to stand: in the peephole, on the curtain, on a card.
# Since it is a picture, no hand or snout can ever come through a wall.

var figure: Node3D
var cam: Camera3D
var key: DirectionalLight3D
var env: Environment

func _init() -> void:
	transparent_bg = true
	own_world_3d = true
	msaa_3d = Viewport.MSAA_DISABLED
	render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var we := WorldEnvironment.new()
	env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0,0,0,0)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("c8ccd0")
	env.ambient_light_energy = 0.62
	we.environment = env
	add_child(we)
	key = DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-38,-34,0)
	key.light_energy = 0.75
	add_child(key)
	cam = Camera3D.new()
	add_child(cam)

func stage(who: Node3D, pixels: Vector2i) -> void:
	size = pixels
	figure = who
	add_child(who)
	cam.current = true

# From the front and slightly above, the way a door viewer sees you.
func lens(eye_height: float, away: float, fov: float, down := 0.0) -> void:
	cam.projection = Camera3D.PROJECTION_PERSPECTIVE
	cam.fov = fov
	cam.position = Vector3(0,eye_height,away)
	cam.rotation_degrees = Vector3(-down,0,0)

# Straight from one side, no perspective: for shadows. yaw 90 sees it walk left.
func profile(yaw: float, height: float) -> void:
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = height
	cam.position = Vector3(0,height*0.5,4)
	figure.rotation_degrees.y = yaw

func night(on: bool) -> void:
	env.ambient_light_color = Color("5a6a84") if on else Color("c8ccd0")
	env.ambient_light_energy = 0.55 if on else 0.62
	key.light_color = Color("a9bfe0") if on else Color.WHITE
	key.light_energy = 0.42 if on else 0.75
