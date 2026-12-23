extends Node
# Still Here v0.92 (Agge): the day before. You wake in the warm camper on a
# campsite. One thing at a time is needed, it glows, and it teaches itself:
# drink, eat, the bucket, sticks and the first daylight, the stove, the phone
# (and the goal), the peephole and a choice, the book. Then you drive home.
# Nothing can go wrong here. What you decide about the tape comes back.
const RECORDS := "user://records.cfg"
const LEAK_Y := 0.21
const CITY := "The police ask people to stay at home tonight."
const RADIO := [
	[2.0,"Radio: \"... third month of the quarantine down south. Officials say the line is holding. Up here, a wet Thursday. Drive carefully.\""],
	[8.5,"Radio: \"Duluth General has closed its doors to visitors. No reason was given.\""],
	[15.5,"Radio: \"... a woman bit two nurses, a witness says. Police call it a private matter.\""],
	[23.5,"Two police cars, very fast. Neither of them had its siren on until it saw you."],
	[30.0,"Radio: \"" + CITY + " We'll be back after this.\""],
]
const DRIVE := 38.0

static var carry := {}          # what goes on to the house and the run

signal over

var h
var active := false
var step := ""
var need := ""                  # the label that glows
var allow: Array = []           # labels that answer besides the needed one
var hit := ""
var hit_area: Object
var known := {}                 # gauges the player has met
var phone
var beam: StandardMaterial3D
var shells := {}
var dark: ColorRect
var lids: Array = []
var line: Label
var bucket_home := Vector3.INF
var gave := ""
var idle := 0.0
var nudge := ""
var quick := false              # tests: no waiting for the slow parts

static func played() -> bool:
	var cfg := ConfigFile.new()
	preload("res://save_game.gd").safe_load(cfg,RECORDS)
	return cfg.get_value("prologue","played",false)

static func remember() -> void:
	var cfg := ConfigFile.new()
	preload("res://save_game.gd").safe_load(cfg,RECORDS)
	cfg.set_value("prologue","played",true)
	preload("res://save_game.gd").safe_save(cfg,RECORDS)

func setup(host) -> void:
	h = host
	h.add_child(self)
	beam = StandardMaterial3D.new()
	beam.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	beam.cull_mode = BaseMaterial3D.CULL_FRONT
	beam.grow = true
	beam.grow_amount = 0.02
	beam.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	beam.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	beam.albedo_color = Color(0.95,0.82,0.42,0.3)
	var over_all := CanvasLayer.new()
	over_all.layer = 68
	add_child(over_all)
	dark = ColorRect.new()
	dark.color = Color(0.01,0.01,0.015,0.0)
	dark.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	over_all.add_child(dark)
	for i in 2:
		var lid := ColorRect.new()
		lid.color = Color(0.015,0.01,0.012)
		lid.size = Vector2(1280,370)
		lid.position = Vector2(0,-370 if i == 0 else 720)
		lid.mouse_filter = Control.MOUSE_FILTER_IGNORE
		over_all.add_child(lid)
		lids.append(lid)
	line = Label.new()
	line.add_theme_font_override("font",h.ui.font)
	line.add_theme_font_size_override("font_size",26)
	line.add_theme_color_override("font_color",Color("e9dfc4"))
	line.add_theme_color_override("font_outline_color",Color(0,0,0,0.9))
	line.add_theme_constant_override("outline_size",8)
	var band := StyleBoxFlat.new()
	band.bg_color = Color(0.02,0.018,0.015,0.78)
	band.set_content_margin_all(12)
	line.set_meta("band",band)
	line.position = Vector2(190,612)
	line.size = Vector2(900,80)
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	over_all.add_child(line)
	phone = h.phone_up()

func knows(gauge: String) -> bool: return known.has(gauge)

func begin() -> void:
	active = true
	carry = {}
	h.intro_active = false
	var s = h.survival
	h.day = 1
	h.energy = 6
	h.health = 100
	h.food = 5
	h.water = 8
	h.tape = 1
	s.wood = 0
	s.sticks = 0
	s.matches = maxi(s.matches,3)
	s.satiety = 46
	s.hydration = 34
	s.warmth = 48
	s.jobs.leak = 60
	h.outdoor.force_kind = "lake"
	s.place.arrive()
	s.place.stock.wood = maxi(int(s.place.stock.get("wood",0)),4)
	s.place.stock.sticks = 2
	h.outdoor.force_kind = ""
	s.place.set_windshield()
	rain(true)
	h.update_status()
	run()

func rain(on: bool) -> void:
	h.survival.seasons.weather = "drizzle" if on else "clear"
	h.nightfx.raining = on
	if h.stage.rain_mesh != null: h.stage.rain_mesh.emitting = on
	h.sync_wear()

# ---------------------------------------------------------------- helpers

func say(t: String) -> void:
	h.message.text = t

func pause(sec: float) -> void:
	await get_tree().create_timer(0.05 if quick else sec).timeout

func until(test: Callable) -> void:
	while is_inside_tree() and not test.call(): await get_tree().process_frame

# One thing glows. Returns when it has been clicked.
func want(label: String, also: Array = []) -> void:
	need = label
	allow = also
	hit = ""
	idle = 0.0
	await until(func(): return hit == label or hit in also)
	need = ""
	allow = []

func learn(gauge: String) -> void:
	known[gauge] = true
	h.ui.hud.queue_redraw()

func fade_to(a: float, time: float) -> void:
	var t := create_tween()
	t.tween_property(dark,"color:a",a,0.05 if quick else time)
	await t.finished

const NOT_NOW := {
	"Water jug":"The water jug. Not now.","Fridge":"The fridge hums. Not now.","Bucket":"The bucket. It has one job, and it's good at it.",
	"Wood stove":"The little stove. One thing at a time.","Door":"It's still raining out there.","Peephole":"Nobody there. Only rain.",
	"Radio":"Three kinds of static and a weather report.","Dog":"The dog thumps its tail on the floor and watches the door.",
	"Cat":"The cat looks at you as if you were late.","Windshield":"Wet pines, and the lake behind them.","Rear window":"The road you came in on.",
}

# Every click in the camper comes through here while the day before lasts.
func click(area: Object) -> void:
	var label := str(area.get_meta("label",""))
	if area.has_meta("camp"):
		if step == "sticks" and label == "Dry branches":
			hit = label
			hit_area = area
		else: say("Sticks first. The rest can wait for better weather.")
		return
	if h.detail_mode == "fridge":
		if step == "eat" and h.food > 0 and label in ["Canned food","Field ration","Jam","Sardines"]: h.eat_from_fridge(area)
		return
	if label == need or label in allow:
		hit = label
		hit_area = area
		return
	say(NOT_NOW.get(label,"%s. It has its place." % label))

func _process(_delta: float) -> void:
	if not active: return
	idle += _delta
	var glow := 0.5+0.5*sin(Time.get_ticks_msec()*0.0042)
	beam.albedo_color.a = 0.30+0.45*glow
	for label in shells.keys():
		for m in shells[label]:
			if is_instance_valid(m): m.visible = label == need and h.detail_mode == "" and not h.animation_busy
	if need != "" and not shells.has(need): make_shell(need)
	if idle > 14.0 and need != "" and nudge != "":
		idle = 0.0
		say(nudge)

# The glow around the needed thing: its own shape, a little larger.
func make_shell(label: String) -> void:
	shells[label] = []
	for area in h.interactables:
		if not is_instance_valid(area) or area.get_meta("label","") != label or area.get_meta("view","cabin") != "cabin": continue
		var root = h.interaction_visuals.root_for(area)
		var found: Array = []
		h.interaction_visuals.make_contours(root,found)
		for m in found:
			m.name = "NeedContour"
			m.material_override = beam
			shells[label].append(m)
		for node in root.get_children():
			if node is Sprite3D and node.visible and node.texture != null:
				var g := Sprite3D.new()
				g.texture = h.interaction_visuals.outline_texture(node.texture,3)
				if g.texture == null: g.texture = node.texture
				g.pixel_size = node.pixel_size
				g.offset = node.offset
				g.billboard = node.billboard
				g.position = Vector3(0,0,-0.008)
				g.modulate = Color(1.0,0.86,0.42,0.75)
				g.transparent = true
				g.shaded = false
				g.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
				node.add_child(g)
				shells[label].append(g)
		if shells[label].is_empty():
			var lamp := OmniLight3D.new()
			lamp.light_color = Color("ffd98a")
			lamp.light_energy = 1.3
			lamp.omni_range = 0.9
			area.add_child(lamp)
			shells[label].append(lamp)

# ---------------------------------------------------------------- the day

func run() -> void:
	await wake()
	await look()
	await drink()
	await eat()
	await leak()
	await sticks()
	await stove()
	await message()
	await neighbour()
	await book()
	await leave()
	finish()

func wake() -> void:
	step = "wake"
	h.animation_busy = true
	dark.color.a = 1.0
	var cam: Camera3D = h.camera
	var home := cam.transform
	cam.position = home.origin+Vector3(0.1,-0.28,0.18)
	cam.rotation_degrees = Vector3(26,8,13)
	line.text = ""
	await pause(1.2)
	line.text = "Thursday. Rain on the roof."
	await pause(2.6)
	line.text = ""
	for i in 2: lids[i].position.y = 0 if i == 0 else 350
	dark.color.a = 0.0
	# Two slow blinks, then up.
	for beat in [[-90.0,440.0,0.7],[0.0,350.0,0.35],[-370.0,720.0,1.3]]:
		var t := create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		var time: float = 0.05 if quick else beat[2]
		t.tween_property(lids[0],"position:y",beat[0],time)
		t.tween_property(lids[1],"position:y",beat[1],time)
		await t.finished
	var up := create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	var rise: float = 0.05 if quick else 1.6
	up.tween_property(cam,"position",home.origin,rise)
	up.tween_property(cam,"rotation_degrees",Vector3(-6,0,0),rise)
	await up.finished
	h.animation_busy = false

func look() -> void:
	step = "look"
	say("Three days by the lake and not one fish. Still. It's warm in here, and it's yours.")
	await pause(3.2)
	say("Move the mouse to the edge of the screen to look around.")
	var seen := [false,false]
	var since := Time.get_ticks_msec()
	await until(func():
		if h.yaw > 14.0: seen[0] = true
		if h.yaw < -14.0: seen[1] = true
		return (seen[0] and seen[1]) or Time.get_ticks_msec()-since > (300 if quick else 14000))

func drink() -> void:
	step = "drink"
	learn("water")
	say("Your mouth is dry. The water is in the jug.")
	nudge = "The water jug, on top of the fridge. Click it."
	await want("Water jug",["Enamel mug"])
	h.drink_water()
	await pause(2.2)
	say("Better. What's in the jug is all there is, until you fill it again.")
	await pause(2.8)

func eat() -> void:
	step = "eat"
	learn("hunger")
	say("Hungry, too. Food lives in the fridge.")
	nudge = "The fridge. Click it to look inside."
	while true:
		await want("Fridge")
		var had: int = h.food
		h.open_fridge()
		await until(func(): return h.food < had or h.detail_mode != "fridge")
		if h.food < had: break
		say("You closed it again. You're still hungry.")
	await pause(1.8)
	if h.detail_mode == "fridge": say("Cold beans. Breakfast of kings. Right-click or Esc to go back.")
	await until(func(): return h.detail_mode == "")
	await pause(0.4)

func leak() -> void:
	step = "leak"
	h.sound.play_fx("drip",-6.0)
	say("Drip. The hatch again. The bucket is by the door.")
	nudge = "Drip. Drip. The bucket, on the floor by the door."
	await want("Bucket")
	var area: Node3D = null
	for a in h.interactables:
		if a.get_meta("label","") == "Bucket": area = a
	if area != null:
		bucket_home = area.position
		var drip: Node3D = h.get_meta("leak_drip")
		var to := Vector3(drip.position.x,bucket_home.y,drip.position.z)
		var t := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		t.tween_property(area,"position",bucket_home.lerp(to,0.5)+Vector3(0,0.22,0),0.05 if quick else 0.45)
		t.tween_property(area,"position",to,0.05 if quick else 0.45)
		await t.finished
		h.sound.play_fx("thump",-16.0,1.3)
	await pause(0.7)
	h.sound.play_fx("drip",-5.0,1.2)
	h.water = mini(24,h.water+2)
	h.update_status()
	say("Plink. Rain is water too, if you give it something to land in.")
	await pause(3.0)

func sticks() -> void:
	step = "cold"
	learn("warmth")
	say("Cold, now that you're awake. The stove is in the back.")
	nudge = "The little wood stove, in the back."
	await want("Wood stove")
	say("Matches, yes. Sticks, no. There are always some lying along the trees outside.")
	nudge = "The side door. There are sticks outside."
	await want("Door")
	h.clear_choices()
	say("The side door.")
	var go := [false]
	h.button("Step outside",func(): go[0] = true,h.choices)
	await until(func(): return go[0])
	step = "sticks"
	h.outdoor.step_outside()
	await until(func(): return h.outdoor.active and not h.outdoor.walking)
	learn("daylight")
	h.clear_choices()
	say("Wet air and pines. The suns up top are your day. Work costs some of it. Click the dry branches.")
	while h.survival.sticks <= 0:
		hit = ""
		await until(func(): return hit == "Dry branches" or not h.outdoor.active)
		if not h.outdoor.active:
			say("Still no sticks. The door.")
			await want("Door")
			h.outdoor.step_outside()
			await until(func(): return h.outdoor.active and not h.outdoor.walking)
			h.clear_choices()
			continue
		h.clear_choices()
		say("What a job costs is on the button. Eating and drinking are free.")
		var took := [false]
		h.button("Gather sticks · 1 daylight",func(): took[0] = true,h.choices)
		await until(func(): return took[0] or not h.outdoor.active)
		if took[0]:
			await h.outdoor.gather_sticks(hit_area)
			if h.survival.sticks <= 0: h.survival.give("sticks",1)
			say("An armful of sticks, and one sun gone. Six a day. That's all anybody gets.")
	await until(func(): return not h.outdoor.active and h.detail_mode == "")

func stove() -> void:
	step = "stove"
	say("Back in the dry.")
	nudge = "The stove. You have sticks now."
	await want("Wood stove")
	h.look_view("stove",Vector3(0.84,1.74,-2.94),Vector3(1.46,1.10,-3.85),52)
	say("Dry sticks, and a match.")
	var lit := [false]
	h.button("Light the stove",func(): lit[0] = true,h.choices)
	await until(func(): return lit[0])
	h.clear_choices()
	await h.survival.light_stove()
	h.clear_choices()
	h.survival.warmth = 82
	h.update_status()
	say("It catches. The whole camper smells of pine.")
	await pause(3.0)
	if h.detail_mode != "": h.close_detail()
	await pause(0.6)

func message() -> void:
	step = "phone"
	say("Something buzzes on the seat next to you.")
	phone.charge = 62
	phone.clock_text = "11:20"
	phone.signal_bars = 2
	phone.buzz(2)
	await pause(1.4)
	var pick: int = await phone.ask("Cal",[
		["cal","Whitefish this weekend? Island's empty. Just us and the old fire tower."],
		["cal","They say it's only down south, but I'm going up ahead tonight. You bring the camper."]],
		["I'll be there.","Are there fish?"])
	await pause(1.3)
	var reply := [["Good.","Knew it."],["There's beer.","Fish are your problem."]][pick] as Array
	for one in [reply[0]+" "+reply[1],"North on 71, same as always. If you get lost: C and an arrow. Like when we were kids."]:
		h.sound.play_fx("buzz",-13.0)
		await phone.bubble("cal",one)
		phone.note("Cal","cal",one)
		phone.hint.text = "Put it away" if one.begins_with("North") else "Click to go on"
		await phone.wait_click(0.2 if quick else 0.0)
	await phone.sink()
	carry.answer = pick
	say("Your brother. Whitefish Island, up on Lake of the Woods.")
	await pause(2.8)

func neighbour() -> void:
	step = "knock"
	h.sound.play_fx("knock",-3.0)
	if h.pets != null and h.pets.has_method("hear"): h.pets.hear("knock")
	say("Somebody's at the door. Look before you open. Always.")
	nudge = "The peephole in the side door."
	await want("Peephole",["Door"])
	var v: Dictionary = {}
	for p in h.survival.ROSTER:
		if p.id == "henning": v = p.duplicate()
	v.asked_who = true
	h.survival.visitor = {}
	h.show_lens()
	say("")
	h.guest.arrive(v)
	h.survival.visitor = v
	var told := [""]
	h.stage.show_visitor_dialogue("Stranger","Morning, neighbor. Sorry to bother you in the rain.")
	h.clear_choices()
	h.button("Who are you?",func(): told[0] = "who",h.choices)
	await until(func(): return told[0] != "")
	h.stage.show_visitor_dialogue("Earl","Earl. Two spots down, the old brown trailer. Been coming here thirty years.")
	h.clear_choices()
	told[0] = ""
	h.button("What do you need?",func(): told[0] = "need",h.choices)
	await until(func(): return told[0] != "")
	h.stage.show_visitor_dialogue("Earl","A hose went on my truck. You wouldn't have a bit of tape? I can't pay you.")
	h.clear_choices()
	told[0] = ""
	h.button("Give Earl the tape",func(): told[0] = "gave",h.choices)
	h.button("Say you don't have any",func(): told[0] = "lied",h.choices)
	await until(func(): return told[0] != "")
	gave = told[0]
	h.clear_choices()
	if gave == "gave":
		h.tape = maxi(0,h.tape-1)
		h.stage.show_visitor_dialogue("Earl","That's kind. I don't forget a thing like that. You drive safe.")
	else:
		h.stage.show_visitor_dialogue("Earl","No? Well. I thought I saw a roll on the shelf there. My eyes aren't what they were.")
	h.update_status()
	await pause(4.2)
	h.survival.visitor = {}
	h.guest.clear()
	h.close_detail(true)
	carry.neighbour = gave
	h.survival.story.meet(v,"Two spots down at the lake. "+("I gave him my tape." if gave == "gave" else "I told him I had no tape. He could see it."))
	h.survival.story.folk.back().says = "Morning, neighbor. Sorry to bother you in the rain."
	say("You hear his boots go off through the puddles. People remember." if gave == "gave" else "The roll is right there on the shelf. He saw it. People remember.")
	await pause(3.6)

func book() -> void:
	step = "book"
	say("The road book, top right. Everything you know goes in there. J opens it.")
	nudge = "The book, in the top right corner."
	h.survival.diary.clear()
	h.survival.story.add_page("By the lake","Three days of rain, no fish. The hatch drips. Cal wants Whitefish this weekend: the island, the fire tower, him and me. North on 71." + (" Gave Earl my tape." if gave == "gave" else " Told Earl I had no tape. I had tape."))
	var turned := [false]
	while not turned[0]:
		await until(func(): return h.has_node("Diary"))
		var b = h.get_node("Diary")
		await until(func():
			if not is_instance_valid(b) or b.is_queued_for_deletion(): return true
			if b.turns > 0: turned[0] = true
			return false)
		await get_tree().process_frame
		if not turned[0]: say("Turn a page while you're at it: the corners, the arrow keys or the mouse wheel.")
	h.survival.diary_unread = false

func leave() -> void:
	step = "leave"
	say("The rain is giving up. Home first, then north.")
	await pause(2.4)
	await fade_to(1.0,0.9)
	line.text = "Late afternoon."
	rain(false)
	if bucket_home != Vector3.INF:
		for a in h.interactables:
			if a.get_meta("label","") == "Bucket": a.position = bucket_home
	h.energy = 1
	h.update_status()
	await pause(1.6)
	line.text = ""
	await fade_to(0.0,0.9)
	step = "seat"
	learn("fuel")
	say("Press %s to turn to the road." % preload("res://keys.gd").name_of("turn"))
	nudge = ""
	await until(func(): return h.looking_forward and not h.turning)
	say("Then the windshield.")
	nudge = "Click the windshield."
	await want("Windshield")
	h.clear_choices()
	say("Two hours home. Pack, sleep, and up to Cal in the morning.")
	var go := [false]
	h.button("Drive home",func(): go[0] = true,h.choices)
	await until(func(): return go[0])
	h.clear_choices()
	say("")
	await drive_home()

func drive_home() -> void:
	step = "drive"
	var v = h.v4
	h.animation_busy = true
	v.driving = true
	v.drive_clock = 0.0
	var time := 3.0 if quick else DRIVE
	# The road never arrives anywhere here; the picture goes dark first.
	v.highway.start(h,time+12.0,true)
	v.highway.patrol(23.0*time/DRIVE)
	h.get_tree().create_timer(22.0*time/DRIVE).timeout.connect(func(): h.sound.play_fx("siren",-10.0))
	v.engine_sound()
	var at := 0
	var gone := false
	while v.drive_clock < time-0.4:
		if at < RADIO.size() and v.drive_clock*(DRIVE/time) >= float(RADIO[at][0]):
			line.add_theme_stylebox_override("normal",line.get_meta("band"))
			line.text = str(RADIO[at][1])
			if h.sound != null and line.text.begins_with("Radio"): h.sound.play_fx("tick",-24.0,0.7)
			at += 1
		if not gone and v.drive_clock > time-2.2:
			gone = true
			create_tween().tween_property(dark,"color:a",1.0,1.6)
		await get_tree().process_frame
	dark.color.a = 1.0
	line.text = ""
	h.audio.stop()
	v.driving = false
	v.highway.stop()
	h.animation_busy = false

func finish() -> void:
	step = "done"
	active = false
	carry.folk = h.survival.story.folk.duplicate(true)
	carry.phone = h.survival.story.phone.duplicate(true)
	remember()
	over.emit()
	if get_tree().current_scene != h: return
	preload("res://title_screen.gd").skip_once = true
	preload("res://house_phase.gd").arriving = true
	get_tree().reload_current_scene()
