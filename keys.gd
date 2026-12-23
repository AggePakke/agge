extends RefCounted
# Still Here v69 (I): keys the player can change (Settings > Controls).
# Arrow keys always work too for moving and looking.

const PATH := "user://settings.cfg"

const ACTIONS := [
	["forward","Move forward",KEY_W],
	["back","Move back",KEY_S],
	["left","Move left / look left",KEY_A],
	["right","Move right / look right",KEY_D],
	["run","Run",KEY_SHIFT],
	["sneak","Sneak (house)",KEY_CTRL],
	["use","Take / use (house)",KEY_E],
	["drop","Drop (house)",KEY_Q],
	["drive","Drive off (house)",KEY_F],
	["kitchen","Kitchen",KEY_K],
	["light","Flashlight",KEY_L],
	["diary","Road book",KEY_J],
	["turn","Turn the seat",KEY_SPACE],
]

static var map := {}

static func load_keys() -> void:
	map.clear()
	for a in ACTIONS: map[a[0]] = a[2]
	var cfg := ConfigFile.new()
	if cfg.load(PATH) != OK: return
	for a in ACTIONS:
		map[a[0]] = int(cfg.get_value("keys",a[0],a[2]))

static func save_keys() -> void:
	var cfg := ConfigFile.new()
	cfg.load(PATH)
	for k in map: cfg.set_value("keys",k,map[k])
	cfg.save(PATH)

static func code(action: String) -> int:
	if map.is_empty(): load_keys()
	return int(map.get(action,KEY_NONE))

static func down(action: String) -> bool:
	return Input.is_key_pressed(code(action))

static func is_key(event: InputEvent, action: String) -> bool:
	return event is InputEventKey and (event.keycode == code(action) or event.physical_keycode == code(action))

static func set_key(action: String, keycode: int) -> void:
	if map.is_empty(): load_keys()
	# A key does one thing: whatever had it before gets this action's old key.
	var old: int = code(action)
	for k in map:
		if k != action and int(map[k]) == keycode: map[k] = old
	map[action] = keycode
	save_keys()

static func reset() -> void:
	map.clear()
	for a in ACTIONS: map[a[0]] = a[2]
	save_keys()

static func name_of(action: String) -> String:
	return OS.get_keycode_string(code(action))

# "WASD" while the four movement keys are the defaults, else the four names.
static func move_words() -> String:
	var four := [name_of("forward"),name_of("left"),name_of("back"),name_of("right")]
	if "".join(four) == "WASD": return "WASD"
	return "/".join(four)
