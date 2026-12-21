extends SceneTree

func _initialize() -> void:
	var game = load("res://main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	var s = game.survival
	s.seasons.winter = true
	s.seasons.weather = "clear"
	s.night_event = ""
	game.blankets = 0
	game.has_dog = false
	game.has_cat = false
	s.passenger = {}
	game.day = 11
	var readings := []
	for scenario in ["none","kindling","wood","campfire","meal","combined","expired"]:
		s.stove_day = 10 if scenario in ["kindling","wood","combined"] else -1
		s.stove_wood_day = 10 if scenario in ["wood","combined"] else -1
		s.fire_warm_day = 10 if scenario in ["campfire","combined"] else -1
		s.meal_day = 10 if scenario in ["meal","combined"] else -1
		if scenario == "expired":
			s.stove_day = 9
			s.stove_wood_day = 9
			s.fire_warm_day = 9
			s.meal_day = 9
		s.warmth = 40
		game.health = 100
		s.overnight_warmth([])
		print("WINTER ",scenario," warmth=",s.warmth," health=",game.health)
		readings.append(s.warmth)
	var passed := readings == [28,34,46,34,33,57,28]
	print("HEAT_OK" if passed else "HEAT_FAIL")
	game.queue_free()
	await process_frame
	quit(0 if passed else 1)
