extends SceneTree
# v0.97: the four calm moments. ONLY=coffee,song,cat,seat. Headless: that they
# come, that every choice works, and how often.
var g
var dir := OS.get_environment("STILL_HERE_REVIEW_DIR")
var on := false
var n := 0
var tag := ""
func man() -> void:
	while true:
		await create_timer(float(OS.get_environment("PIC")) if OS.has_environment("PIC") else 1.6).timeout
		if not on: continue
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s/%s_%02d.png" % [dir,tag,n])
		n += 1

func _initialize() -> void:
	root.size = Vector2i(1280,720)
	g = load("res://main.tscn").instantiate()
	root.add_child(g)
	await create_timer(1.0).timeout
	var s = g.survival
	if g.looking_forward: g.turn_seat()
	await create_timer(0.9).timeout
	var screen := DisplayServer.get_name() != "headless"
	if screen: man()
	var bad := 0
	s.no_cues = not screen
	var only := OS.get_environment("ONLY").split(",",false)
	if only.is_empty(): only = ["coffee","song","cat","seat"]
	g.has_cat = true
	g.has_dog = true
	for what in only:
		for pick in ([0] if screen else [0,1]):
			g.day += 4
			g.water = 9
			g.food = 5
			s.matches = 3
			s.passenger = {}
			if what in ["coffee","song"]:
				for i in s.ROSTER.size():
					if str(s.ROSTER[i].id) == "pearl": s.passenger = s.person(i)
				if not s.passenger.has("trust"): s.passenger["trust"] = 55
			s.set_seat()
			s.gear.sync()
			s.seasons.weather = "drizzle" if what == "coffee" else "clear"
			if what == "coffee":
				g.nightfx.raining = true
				if g.stage.rain_mesh != null: g.stage.rain_mesh.emitting = true
			g.calm.missing = "Dale"
			g.calm.missing_day = g.day-3
			g.calm.forced = what
			s.hide_card()
			var shown: bool = g.calm.card()
			var b: Array = s.live_choices.duplicate()
			if not shown or b.size() < 2:
				bad += 1
				print("BAD no card for ",what," ",b.size())
				continue
			await create_timer(1.0).timeout
			tag = what
			n = 0
			on = true
			s.pick(b[pick])
			await create_timer(0.8).timeout
			var before: float = g.ticks
			while g.pov.playing: await create_timer(0.2).timeout
			await create_timer(1.6).timeout
			on = false
			print("CALM %s/%d %.0fs | %s | busy %s" % [what,pick,g.ticks-before,s.card_body.text if s.get("card_body") != null else "",g.animation_busy])
			if g.animation_busy or g.calm.kit != null: bad += 1
			s.hide_card()
			g.clear_choices()
			g.event_active = false
			g.nightfx.raining = false
	if not screen:
		var got := {}
		for r in 40:
			g.calm.reset()
			for d in range(2,41):
				g.day = d
				s.seasons.weather = ["clear","drizzle","fog","clear"][randi()%4]
				if g.calm.card(): got[g.calm.last] = int(got.get(g.calm.last,0))+1
				s.hide_card()
				g.clear_choices()
				g.event_active = false
		print("in 40 runs of 40 days: ",got)
	print("CALM_OK" if bad == 0 else "CALM_BAD %d" % bad)
	quit()
