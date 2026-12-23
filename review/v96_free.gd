extends "res://review/v96_views.gd"
# v0.96: every ability is played with its scene, and the camper has to be yours
# again afterwards. Headless with --fixed-fps.
func _initialize() -> void:
	g = load("res://main.tscn").instantiate()
	root.add_child(g)
	await create_timer(1.0).timeout
	s = g.survival
	g.day = 11
	s.place.forks_enabled = false
	var bad := 0
	for id in s.talents.T:
		if not s.talents.T[id].has("act") or s.talents.T[id].act == "" or id == "tiny": continue
		for liar in [false,true]:
			s.no_cues = false
			board(id)
			s.passenger.liar = liar
			s.talents.braced_until = -1
			s.jobs.wear = 60
			s.jobs.fuel = 60
			s.fever = 1
			g.health = 50
			s.satiety = 40
			g.energy = 3
			await create_timer(0.5).timeout
			g.clear_choices()
			s.talents.use()
			await create_timer(5.0).timeout
			var t := 0.0
			while g.animation_busy and t < 60.0:
				await create_timer(0.5).timeout
				t += 0.5
			await create_timer(1.0).timeout
			var ok: bool = not g.animation_busy and not g.pov.playing
			print("%s%s: %s  %s" % [id," (liar)" if liar else "","free" if ok else "STUCK",g.message.text.left(60)])
			if not ok:
				bad += 1
				g.animation_busy = false
			g.close_detail(true)
			g.event_active = false
			s.hide_card()
	print("FREE_OK" if bad == 0 else "FREE_BAD %d" % bad)
	quit()
