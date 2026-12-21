extends CanvasLayer
# Still Here v74 (point 5): reading and playing comfort.
#   - Colour vision: a correction filter over the whole picture, so the warm
#     and cold cues (the green hover glow, red warnings, amber lamps) stay apart.
#   - Clear highlight: a stronger hover glow for those who need it; the
#     default is kept quiet.
#   - Controller: the left stick moves the pointer, A clicks, B goes back,
#     the shoulders look left and right, Y turns the seat, X opens the diary.

var h
var filter: ColorRect
var filter_mat: ShaderMaterial

const MODES := ["Normal","Red-green","Blue-yellow"]

const DALTON := """
shader_type canvas_item;
uniform sampler2D screen: hint_screen_texture, filter_nearest;
uniform int mode = 0;
void fragment() {
	vec3 c = texture(screen, SCREEN_UV).rgb;
	float L = 17.8824*c.r + 43.5161*c.g + 4.11935*c.b;
	float M = 3.45565*c.r + 27.1554*c.g + 3.86714*c.b;
	float S = 0.0299566*c.r + 0.184309*c.g + 1.46709*c.b;
	float l = L; float m = M; float s = S;
	if (mode == 1) { m = 0.494207*L + 1.24827*S; }
	else { s = -0.395913*L + 0.801109*M; }
	vec3 sim = vec3(
		0.0809444479*l - 0.130504409*m + 0.116721066*s,
		-0.0102485335*l + 0.0540193266*m - 0.113614708*s,
		-0.000365296938*l - 0.00412161469*m + 0.693511405*s);
	vec3 err = c - sim;
	vec3 fix = vec3(0.0, 0.7*err.r + err.g, 0.7*err.r + err.b);
	COLOR = vec4(clamp(c + fix, 0.0, 1.0), 1.0);
}
"""

func setup(host) -> void:
	h = host
	layer = 110
	process_mode = Node.PROCESS_MODE_ALWAYS
	h.add_child(self)
	filter = ColorRect.new()
	filter.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	filter.mouse_filter = Control.MOUSE_FILTER_IGNORE
	filter_mat = ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = DALTON
	filter_mat.shader = sh
	filter.material = filter_mat
	filter.visible = false
	add_child(filter)
	apply()

func apply() -> void:
	var pm = h.pause_menu
	var mode: int = int(pm.colour_vision) if pm != null else 0
	filter.visible = mode > 0
	filter_mat.set_shader_parameter("mode",mode)
	low_detail(pm != null and pm.low_detail)
	var iv = h.interaction_visuals
	if iv != null and iv.outline_material != null:
		var clear: bool = pm != null and pm.clear_hover
		iv.outline_material.set_shader_parameter("glow_color",Color(0.68,0.88,0.61,0.26 if clear else 0.085))
		iv.halo_strength = 2.0 if clear else 0.7

# ---------- low detail ----------
# Shadows are the dearest thing in the picture on a weak graphics chip. The
# camper keeps its lamp light, only without cast shadows.
var low_defaults := {}
func low_detail(on: bool) -> void:
	if not on and low_defaults.is_empty(): return
	var vp: Viewport = h.get_viewport()
	var subs: Array = h.find_children("*","SubViewport",true,false)
	if on and low_defaults.is_empty():
		for l in [h.get("sun"),h.get("lamp")]:
			if l is Light3D: low_defaults[l] = l.shadow_enabled
		if vp != null: low_defaults[vp] = vp.positional_shadow_atlas_size
		for v in subs: low_defaults[v] = (v as SubViewport).positional_shadow_atlas_size
	for k in low_defaults:
		if not is_instance_valid(k): continue
		if k is Light3D: k.shadow_enabled = false if on else bool(low_defaults[k])
		elif k is Viewport: k.positional_shadow_atlas_size = 512 if on else int(low_defaults[k])
	RenderingServer.directional_shadow_atlas_set_size(1024 if on else 4096,true)
	if not on: low_defaults.clear()

# ---------- controller ----------
const STICK_SPEED := 900.0
const DEAD := 0.18
var held := {}

func _process(delta: float) -> void:
	var pads := Input.get_connected_joypads()
	if pads.is_empty(): return
	var id: int = pads[0]
	var v := Vector2(Input.get_joy_axis(id,JOY_AXIS_LEFT_X),Input.get_joy_axis(id,JOY_AXIS_LEFT_Y))
	if v.length() > DEAD:
		var vp: Viewport = h.get_viewport()
		var size := Vector2(vp.get_visible_rect().size)
		var pos: Vector2 = vp.get_mouse_position() + v*v.length()*STICK_SPEED*delta
		pos = pos.clamp(Vector2.ZERO,size-Vector2.ONE)
		vp.warp_mouse(pos)
	pad_button(id,JOY_BUTTON_A,"click")
	pad_button(id,JOY_BUTTON_B,"esc")
	pad_button(id,JOY_BUTTON_START,"esc")
	pad_button(id,JOY_BUTTON_LEFT_SHOULDER,"left")
	pad_button(id,JOY_BUTTON_RIGHT_SHOULDER,"right")
	pad_button(id,JOY_BUTTON_Y,"turn")
	pad_button(id,JOY_BUTTON_X,"diary")

func pad_button(id: int, button: int, what: String) -> void:
	var down := Input.is_joy_button_pressed(id,button)
	var was: bool = held.get(button,false)
	if down == was: return
	held[button] = down
	if what == "click":
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = down
		e.position = h.get_viewport().get_mouse_position()
		e.global_position = e.position
		Input.parse_input_event(e)
		return
	var k := InputEventKey.new()
	k.pressed = down
	if what == "esc": k.keycode = KEY_ESCAPE
	else: k.keycode = preload("res://keys.gd").code(what)
	k.physical_keycode = k.keycode
	Input.parse_input_event(k)
