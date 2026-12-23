extends SceneTree
# v0.100: look at who is knocking, step back without an answer, and the night
# must still ask. Then sleep on it.
var g
func _initialize() -> void:
	g = load("res://main.tscn").instantiate()
	root.add_child(g)
	await create_timer(0.8).timeout
	var s = g.survival
	s.no_cues = true
	g.day = 4
	s.tonight = "banken"
	s.visitor = s.new_visitor()
	g.start_event()
	await create_timer(0.8).timeout
	var ok := true
	for i in 2:
		s.pick(s.live_choices.filter(func(c): return c.label == "Look outside")[0])
		var t := 0
		while g.detail_mode == "" and t < 200:
			t += 1
			await process_frame
		await create_timer(0.5).timeout
		g.close_detail()
		await create_timer(1.0).timeout
		ok = ok and s.card.visible and s.sleep_pill.visible and g.event_active
		print("KNOCK ",i," card ",s.card.visible," sleep ",s.sleep_pill.visible," tags ",g.tags.made.size()," prep ",s.prepared.size()," ev ",g.event_active," phase ",s.night_phase," scene ",g.tags.scene()," queued ",s.night_final_queued)
	s.sleep_pill.pressed.emit()
	await create_timer(2.0).timeout
	print("KNOCK end ",s.night_phase," ",s.card.visible," ",s.card_body.text," ",g.night)
	ok = ok and "leave" in s.card_body.text
	print("KNOCK_OK" if ok else "KNOCK_BAD")
	quit()
