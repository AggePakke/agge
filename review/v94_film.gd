extends SceneTree
# v0.94 clips, for --write-movie. PART=wood | water | threat | inside | winter
var g
var s
var o
func hold(t: float) -> void: await create_timer(t).timeout

func camp(kind: String) -> void:
	g.close_detail(true)
	g.event_active = false
	g.stop_number += 1
	s.place.stop = -1
	o.force_kind = kind
	s.place.ensure()
	g.v4.highway.snapshot = ""
	g.energy = 6
	o.closed_day = -1
	o.enter(true)
	await hold(4.2)
	o.threat = -50.0

func stand(label: String) -> void:
	o.walk_to(label)
	while o.walking: await process_frame

func _initialize() -> void:
	g = load("res://main.tscn").instantiate()
	root.add_child(g)
	await hold(0.8)
	s = g.survival
	o = g.outdoor
	s.story.phone_day = 99
	for k in ["water","homes","daylight","look","turn","needs","end_day","prepared","door","drive","light","outside","day2","day3"]: g.guide.seen[k] = true
	g.day = 7
	for t in ["Hatchet","Hand saw","Pocketknife","Pot","Bucket","Fishing rod","Tool roll"]:
		if s.gear.area_for(t) != null: s.gear.area_for(t).visible = true
	s.matches = 4; g.tape = 3; g.bandages = 2; g.food = 6; g.water = 10; s.wood = 1; s.sticks = 0
	g.update_status()
	match OS.get_environment("PART"):
		"wood":
			await camp("woods")
			var area: Node3D = null
			for a in o.branch_areas: if a.visible: area = a
			await o.gather_sticks(area)
			await o.cut_wood(area,"Hatchet")
			await stand("Campfire")
			g.energy = 6; s.raw_meat = 2
			await o.light_fire()
			await hold(1.4)
			await o.roast()
			await hold(1.0)
		"water":
			await camp("lake")
			await stand("Lake shore")
			await o.fill("Lake shore",["Bucket","the bucket",4])
			await stand("Dock")
			g.energy = 6
			o.start_fishing()
			while not o.line.visible or o.casting: await process_frame
			await hold(1.2)
			o.show_catch("The line snags on a sunken backpack. Inside: rope.")
			await hold(3.2)
		"threat":
			await camp("campground")
			await hold(0.8)
			o.force_beast = "wolf"
			o.release_zombie()
			await hold(9.5)
			s.card.hide()
			o.threat_over(false)
			await hold(1.5)
		"inside":
			g.health = 50; s.wound = 1
			await g.use_bandage()
			await hold(0.6)
			s.jobs.wear = 60
			await s.jobs.repaired(s.jobs.REPAIRS[1],true)
			await hold(1.0)
			g.energy = 6
			await s.jobs.reinforce()
			await hold(1.0)
		"winter":
			s.seasons.winter = true
			s.seasons.winter_day = 1
			await camp("lake")
			await stand("Dock")
			g.energy = 6
			o.start_fishing()
			while g.chores.running != "" or not o.line.visible or o.casting: await process_frame
			await hold(1.5)
	print("FILM_OK")
	quit()
