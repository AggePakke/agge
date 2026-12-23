extends SceneTree
# v0.98: the six stories in three parts. Headless: every part, every way in,
# every choice, that all of them end, and how often they come in forty days.
# With a screen: a picture of each part. SHOW=fox:1,leak:3:left ...
var g
var dir := OS.get_environment("STILL_HERE_REVIEW_DIR")
var bad := 0
var seen := {}
var longest := 0

func ready_up(s) -> void:
	g.water = 9
	g.food = 6
	g.health = 80
	g.energy = 6
	g.batteries = 3
	g.bandages = 2
	g.tape = 2
	g.blankets = 2
	s.medicine = 2
	s.medkits = 1
	s.matches = 3
	s.scrap = 6
	s.jobs.fuel = 60
	s.jobs.wear = 20
	s.passenger = {}
	g.has_dog = false
	s.gear.sync()
	s.hide_card()
	g.event_active = false

func wander(s, id: String, part: int, path: String) -> void:
	var key := "%s:%d:%s" % [id,part,path]
	if seen.has(key): return
	seen[key] = true
	var count := 1
	var i := 0
	while i < count:
		ready_up(s)
		s.strands.live = {}
		s.strands.forced = key
		if not s.strands.card():
			print("BAD no card ",key)
			bad += 1
			return
		var b: Array = s.live_choices.duplicate()
		count = b.size()
		var words: int = s.card_body.text.split(" ",false).size()
		longest = maxi(longest,words)
		if words > 34 or count < 1 or count > 4:
			print("BAD %s: %d words, %d choices" % [key,words,count])
			bad += 1
		var label: String = b[i].label
		s.pick(b[i])
		await create_timer(0.5).timeout
		print("%s [%s] -> %s" % [key,label,str(s.card_body.text).replace("\n"," ")])
		var now: Dictionary = s.strands.live.duplicate(true)
		if now.has(id):
			if int(now[id].part) != part+1 or part >= 3:
				print("BAD stuck ",key," ",now)
				bad += 1
			else: await wander(s,id,part+1,str(now[id].path))
		i += 1

func _initialize() -> void:
	root.size = Vector2i(1280,720)
	g = load("res://main.tscn").instantiate()
	root.add_child(g)
	await create_timer(1.0).timeout
	var s = g.survival
	if g.looking_forward: g.turn_seat()
	await create_timer(0.9).timeout
	g.day = 8
	if DisplayServer.get_name() != "headless":
		s.no_cues = false
		for one in OS.get_environment("SHOW").split(",",false):
			ready_up(s)
			s.strands.live = {}
			s.strands.ended = {}
			s.strands.forced = one
			g.clear_choices()
			s.strands.card()
			var tag: String = one.replace(":","_")
			for k in 2:
				await create_timer(2.0).timeout
				await RenderingServer.frame_post_draw
				root.get_texture().get_image().save_png("%s/%s_%d.png" % [dir,tag,k])
			while g.pov.playing: await create_timer(0.2).timeout
			if OS.has_environment("PICK"):
				s.pick(s.live_choices[int(OS.get_environment("PICK"))])
				await create_timer(2.5).timeout
				await RenderingServer.frame_post_draw
				root.get_texture().get_image().save_png("%s/%s_after.png" % [dir,tag])
		quit()
		return
	for id in s.strands.IDS:
		await wander(s,id,1,"")
	var begun := 0
	var over := 0
	for run in 40:
		s.strands.reset()
		for d in range(2,41):
			g.day = d
			ready_up(s)
			if s.strands.card(): s.pick(s.live_choices[g.rng.randi()%s.live_choices.size()])
		begun += s.strands.ended.size()+s.strands.live.size()
		over += s.strands.ended.size()
	print("Forty days: %.1f begun, %.1f ended" % [begun/40.0,over/40.0])
	print("Longest %d words" % longest)
	print("STRANDS_OK" if bad == 0 else "STRANDS_BAD %d" % bad)
	quit()
