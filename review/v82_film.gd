extends SceneTree
# v82 film for Agge. FILM=items | people | drive. Run with --write-movie out.avi --fixed-fps 30.
var g
func _initialize() -> void: call_deferred("run")
func use(item: String) -> void:
	g.anims.held_use(item)
	while g.anims.held_node != null: await process_frame
	await create_timer(0.15).timeout
func run() -> void:
	g = load("res://main.tscn").instantiate()
	root.add_child(g)
	await create_timer(0.5).timeout
	var s = g.survival
	s.no_cues = true
	s.seasons.winter_day = 20
	s.place.forks_enabled = false
	g.food = 6
	g.energy = 4
	g.day = 8
	g.update_status()
	g.stage.sync_stock()
	match OS.get_environment("FILM"):
		"items":
			if g.looking_forward: g.turn_seat()
			await create_timer(1.0).timeout
			for item in ["First aid","Matches","Radio","Enamel mug","Road map","Jumper cables","Bandages","Flare"]: await use(item)
			g.open_fridge()
			await create_timer(1.5).timeout
			s.satiety = 30
			g.eat_from_fridge()
			await create_timer(2.8).timeout
		"people":
			if g.looking_forward: g.turn_seat()
			await create_timer(1.0).timeout
			for id in ["henning","mira","kenzie","dale","asha","sofie"]:
				for i in s.ROSTER.size():
					if s.ROSTER[i].id == id: s.passenger = s.person(i)
				s.passenger.trust = 55
				s.passenger.wound = ""
				s.passenger.infection = 0
				s.set_seat()
				await create_timer(0.5).timeout
				g.open_passenger_view()
				await create_timer(3.0).timeout
				g.close_detail()
				await create_timer(0.8).timeout
		"drive":
			if not g.looking_forward: g.turn_seat()
			g.stop_number = 0
			s.next_kind = "lake"
			await create_timer(0.9).timeout
			g.v4.drive_now()
			while not g.v4.driving: await process_frame
			while g.v4.driving: await process_frame
			await create_timer(1.0).timeout
	quit()
