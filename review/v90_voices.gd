extends SceneTree
# v0.90: the voice test as a film with sound. Three people, the same line in
# five moods, then the old mumble. MODE=clip films it, else it only measures.
var g
func _initialize() -> void: call_deferred("run")
func run() -> void:
	g = load("res://main.tscn").instantiate()
	root.add_child(g)
	await create_timer(0.8).timeout
	var s = g.survival
	if g.looking_forward: g.turn_seat()
	await create_timer(0.9).timeout
	for p in [g.sound.wind,g.sound.life,g.sound.heart]: p.stream_paused = true
	g.ui.show_hud(false)
	const LINE := "I heard it again last night. Did you? It was... right outside, by the door."
	const NAMES := {"dewey":"Dewey","mortimer":"Mortimer","pearl":"Nana Pearl"}
	for id in NAMES:
		if OS.has_environment("ONLY") and OS.get_environment("ONLY") != id: continue
		for i in 60:
			var p: Dictionary = s.person(i)
			if str(p.get("id","")) == id:
				p.trust = 50
				s.passenger = p
				break
		s.set_seat()
		await create_timer(0.3).timeout
		g.look_view("passenger",s.cast.talk_from(),s.cast.face(),50)
		await create_timer(0.7).timeout
		for mood in g.voices.MOODS:
			g.message.text = "%s, %s" % [NAMES[id],mood]
			g.voices.speak(id,LINE,mood)
			print("VOICE ",id," ",g.voices.said[-1])
			await create_timer(float(g.voices.said[-1][3])+0.8).timeout
		g.message.text = "%s, the old mumble" % NAMES[id]
		g.voices.tapes[id] = {}
		g.voices.speak(id,LINE)
		await create_timer(3.6).timeout
		g.close_detail(true)
	print("VOICES_OK")
	quit()
