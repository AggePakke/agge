extends SceneTree
# v74c: winter is prepared for. Wood cut in the snow is wet and gives less
# heat; dry wood from before goes first; a night by the stove dries some.
# The snow slows the horde and costs more fuel.
var g
func _initialize():
	create_timer(120.0).timeout.connect(func(): print("V74C_TIMEOUT"); quit(1))
	call_deferred("run")
func run():
	g = load("res://main.tscn").instantiate(); root.add_child(g)
	await create_timer(1.0).timeout
	var s = g.survival
	var ok := true
	s.wood = 0; s.wet_wood = 0
	s.seasons.winter = false
	s.give("wood",2)
	s.seasons.winter = true
	s.give("wood",2)
	if s.wood != 4 or s.wet_wood != 2: print("V74C counts ",s.wood," ",s.wet_wood); ok = false
	g.day = 30
	s.light_stove()
	if s.stove_day == g.day and (s.wood != 2 or s.wet_wood != 2 or s.stove_wet_day == g.day): print("V74C dry first ",s.wood," ",s.wet_wood); ok = false
	g.day = 31
	s.stove_day = -1
	s.light_stove()
	if s.stove_day == g.day and (s.wood != 0 or s.stove_wet_day != g.day): print("V74C wet burn ",s.wood," ",s.wet_wood); ok = false
	if s.stove_day == g.day and not "wet wood" in g.message.text: print("V74C no note: ",g.message.text); ok = false
	var c_summer := 0
	var c_winter := 0
	s.seasons.winter = false; c_summer = s.jobs.drive_cost()
	s.seasons.winter = true; c_winter = s.jobs.drive_cost()
	if c_winter <= c_summer: ok = false
	var lines := []
	s.seasons.winter = false; s.seasons.warned = false
	s.seasons.winter_day = 40
	for d in range(28,41):
		g.day = d
		s.seasons.morning(lines)
	print("V74C signs: ",lines.filter(func(l): return "Frost" in l or "birches" in l or "Geese" in l))
	print("V74C_OK" if ok else "V74C_FAIL")
	quit(0)
