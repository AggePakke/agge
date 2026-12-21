extends SceneTree
# v83: Tess is gone, everyone who can knock has a picture, and an old run
# saved with Tess goes on with Dale.
func _initialize() -> void:
	call_deferred("run")
func run() -> void:
	create_timer(60.0).timeout.connect(func(): print("V83_TIMEOUT"); quit(1))
	var g = load("res://main.tscn").instantiate()
	root.add_child(g)
	await create_timer(1.0).timeout
	var s = g.survival
	var ok := true
	for p in s.ROSTER:
		if p.name == "Tess" or p.id == "sofie": ok = false
		if not s.people.OWN.has(p.id) or not g.company.PERSONAL.has(p.id) or not g.company.THREAD.has(p.id) or not s.GIFTS.has(p.id):
			print("V83 missing texts: ",p.id); ok = false
	for k in 120:
		var v: Dictionary = s.new_visitor()
		if s.visitor_texture(v) == null: print("V83 no picture: ",v.id); ok = false
	s.walker_idx = 2
	s.passenger = {"id":"sofie","name":"Tess","sprite":"passenger_braids","trait":"mechanic","trust":71,"wound":"","aboard":3}
	s.replace_removed_people()
	if s.passenger.name != "Dale" or s.passenger.trust != 71 or not s.has_picture(s.walker_idx): print("V83 old run ",s.passenger); ok = false
	s.set_seat()
	if not s.cast.visible(): print("V83 Dale not seated"); ok = false
	print("V83_PEOPLE_OK" if ok else "V83_PEOPLE_FAIL")
	quit(0 if ok else 1)
