extends RefCounted
# Still Here v0.100 (Agge): the game said YOU ARE PREPARED and never showed
# with what. Everything you can click in an event, and every job outside, now
# has a small paper tag at the place where it is. The tag is a button too, so
# a thing that is behind something, or behind you, can always be used. It says
# what the thing is and what a job costs in daylight, never what it leads to.

const SUN := 20.0
const EDGE := 14.0

var h
var layer: Control
var made := {}          # key: {"tag": Button, "area": Node3D}
var showing := ""

func setup(host) -> void:
	h = host
	layer = Control.new()
	layer.name = "Tags"
	layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.z_index = 12
	h.add_child(layer)

# What the tags are for right now: "event", "camp" or "".
func scene() -> String:
	var s = h.survival
	if h.animation_busy or h.turning or h.health <= 0 or h.intro_active or h.v4.driving: return ""
	# Even while the camera is held by a scene: a card with things to use is
	# never up without a way to use them.
	if s.card.visible and not s.prepared.is_empty():
		if s.night_phase == "choose" and s.night_final_queued: return ""
		return "event"
	if h.before() and h.prologue != null and h.prologue.need != "" and h.detail_mode == "": return "need"
	if s.card.visible or h.event_active or (h.stage != null and h.stage.cinematic): return ""
	var o = h.outdoor
	if o != null and o.active and o.station == "camp" and h.detail_mode == "camp" and not o.busy() and o.zstate != "coming" and h.choices.get_child_count() <= 1: return "camp"
	return ""

func tick() -> void:
	var now := scene()
	var want := {}
	if now == "event":
		for area in h.survival.prepared:
			# Something you cannot pay for is not something you can use.
			# And once its answers are up, they stand where the tag was.
			if is_instance_valid(area) and h.survival.usable(area) and area != asked(): want[area] = [str(area.get_meta("label","")),0]
	elif now == "need":
		for area in h.interactables:
			if is_instance_valid(area) and area.is_visible_in_tree() and str(area.get_meta("label","")) == h.prologue.need and area.get_meta("view","cabin") == "cabin" and area.get_meta("forward",false) == h.looking_forward: want[area] = [h.prologue.need,0]
	elif now == "camp":
		var near := []
		for area in h.outdoor.spots:
			if is_instance_valid(area) and area.visible: near.append(area)
		var eye: Vector3 = h.camera.global_position
		near.sort_custom(func(a,b): return eye.distance_squared_to(a.global_position) < eye.distance_squared_to(b.global_position))
		for area in near:
			var label := str(area.get_meta("label",""))
			if label == "Dry branches" and want.values().any(func(w): return w[0] == label): continue
			var cost: int = h.outdoor.asks(label)
			if h.before() and label != "Dry branches": cost = -1
			if cost >= 0: want[area] = [label,cost]
	for area in made.keys():
		if not is_instance_valid(area) or not want.has(area) or made[area].get_meta("words") != want[area]:
			made[area].queue_free()
			made.erase(area)
	for area in want:
		if not made.has(area): made[area] = make(area,want[area])
	if not made.is_empty(): place()

# The thing whose answers are shown right now.
func asked() -> Node3D:
	for c in h.survival.card_choices.get_children():
		if c.has_meta("picker") and not c.is_queued_for_deletion(): return c.get_meta("picker")
	return null

func make(area: Node3D, what: Array) -> Button:
	var b := Button.new()
	b.set_meta("words",what)
	b.text = str(what[0])
	b.focus_mode = Control.FOCUS_NONE
	b.action_mode = BaseButton.ACTION_MODE_BUTTON_PRESS
	b.add_theme_font_size_override("font_size",17)
	b.add_theme_stylebox_override("normal",h.ui.paper(Color("e6d6ad"),Color("8a6f48"),0,false))
	b.add_theme_stylebox_override("hover",h.ui.paper(Color("fbeec4"),Color("a8433a"),0,false))
	b.add_theme_stylebox_override("pressed",h.ui.paper(Color("fbeec4"),Color("a8433a"),0,false))
	var suns: int = what[1]
	if suns > 0:
		# Room on the right for the suns the job takes.
		for k in ["normal","hover","pressed"]: b.get_theme_stylebox(k).content_margin_right = 20.0+suns*SUN
		b.draw.connect(func():
			b.draw_rect(Rect2(b.size.x-12.0-suns*SUN,5.0,suns*SUN+6.0,b.size.y-10.0),Color("3a2b22"))
			for i in suns: b.draw_texture_rect(h.ui.sky_icon("hud_sun"),Rect2(Vector2(b.size.x-8.0-(suns-i)*SUN,(b.size.y-18.0)*0.5),Vector2(18,18)),false))
	b.pressed.connect(func(): press(area))
	layer.add_child(b)
	return b

# The thing whose tag the mouse is on.
func over() -> Node3D:
	for area in made:
		if is_instance_valid(area) and made[area].is_hovered(): return area
	return null

# True when the tag already says what a hover label would.
func names(area: Node) -> bool:
	for a in made: made[a].modulate = Color(1.0,1.0,1.0) if a != area else Color(1.12,1.08,0.9)
	return area != null and made.has(area) and not area.has_meta("prepared_label")

func press(area: Node3D) -> void:
	if not is_instance_valid(area): return
	if h.survival.prepared.has(area): h.survival.pick_prepared(area)
	elif h.outdoor.active or h.before(): h.activate(area)

# Over the thing; at the edge of the picture when it is outside of it.
func place() -> void:
	var cam: Camera3D = h.camera
	var scale: Vector2 = layer.size/Vector2(h.viewport.size)
	var spots := []
	# What lies on top of the picture: the card, a page of the guide, the list.
	var papers := []
	if h.survival.card.visible: papers.append(h.survival.card_box.get_global_rect())
	if h.guide != null and h.guide.note.visible: papers.append(h.guide.note.get_global_rect())
	if h.first.note != null and h.first.note.visible: papers.append(h.first.note.get_global_rect())
	for area in made:
		var b: Button = made[area]
		b.reset_size()
		var top: Vector3 = area.global_position+Vector3(0,height(area),0)
		var local: Vector3 = cam.global_transform.affine_inverse()*top
		var at := Vector2.ZERO
		if local.z < -0.1: at = cam.unproject_position(top)*scale
		else: at = Vector2(-1.0 if local.x < 0.0 else layer.size.x+1.0,460.0)
		at -= Vector2(b.size.x*0.5,b.size.y+4.0)
		at.x = clampf(at.x,EDGE,layer.size.x-b.size.x-EDGE)
		at.y = clampf(at.y,96.0,600.0-b.size.y)
		for r in papers:
			if r.intersects(Rect2(at,b.size)): at.y = minf(r.end.y+4.0,600.0-b.size.y)
		# Never slides away from under the mouse.
		if b.is_hovered(): at = b.position
		spots.append([at,b])
	# Two things close together: the lower one moves down.
	spots.sort_custom(func(x,y): return x[0].y < y[0].y)
	for i in spots.size():
		var moved := true
		var guard := 0
		while moved and guard < 12:
			moved = false
			guard += 1
			if spots[i][1].is_hovered(): break
			for k in i:
				var a := Rect2(spots[k][0],spots[k][1].size).grow(3.0)
				var r := Rect2(spots[i][0],spots[i][1].size)
				if a.intersects(r):
					spots[i][0].y = a.end.y+1.0
					moved = true
		spots[i][1].position = spots[i][0].round()

func height(area: Node3D) -> float:
	for c in area.get_children():
		if c is CollisionShape3D and c.shape is BoxShape3D: return minf(c.shape.size.y*0.5,0.45)
	return 0.15
