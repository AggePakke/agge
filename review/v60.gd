extends SceneTree
# v60 review: tool wear and cracks, hatchet and crowbar, zombie fights, upgrade costs, talk energy.
var g
func shot(name: String, wait: float = 0.6) -> void:
	await create_timer(wait).timeout
	await RenderingServer.frame_post_draw
	g.get_viewport().get_texture().get_image().save_png(OS.get_environment("STILL_HERE_REVIEW_DIR") + "/" + name + ".png")
func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(OS.get_environment("STILL_HERE_REVIEW_DIR"))
	g = load("res://main.tscn").instantiate()
	root.add_child(g)
	await create_timer(0.8).timeout
	var s = g.survival
	var ok := true
	print("OWNS hatchet ", s.gear.has("Hatchet"), " crowbar ", s.gear.has("Crowbar"), " tool roll ", g.owns("Tool roll"))
	if not s.gear.has("Hatchet") or not s.gear.has("Crowbar"): ok = false
	g.open_storage()
	await shot("v01_storage_new_tools",0.8)
	# Wear the filter down until it cracks, then breaks.
	s.gear.durability["Water filter"] = 4
	var lines := []
	for i in 3: lines.append(s.gear.wear("Water filter"))
	print("FILTER ", lines, " cracked ", s.gear.cracked.has("Water filter"))
	if not s.gear.cracked.has("Water filter"): ok = false
	g.close_detail(true)
	g.open_kitchen()
	await shot("v02_cracked_filter",0.8)
	print("FILTER last ", s.gear.wear("Water filter"), " has ", s.gear.has("Water filter"))
	if s.gear.has("Water filter"): ok = false
	g.close_detail(true)
	# Hatchet splits wood for free.
	s.wood = 0
	var e0: int = g.energy
	s.gear.click("Hatchet")
	for b in g.choices.get_children():
		if b is Button and b.text.begins_with("Split"): b.pressed.emit()
	print("HATCHET wood ", s.wood, " energy ", e0, "->", g.energy, " ", g.message.text)
	if s.wood != 0 or g.energy != e0 or not g.message.text.contains("outside"): ok = false  # v68: firewood is cut outside
	# Upgrade costs climb.
	var c0: Dictionary = s.up.cost_of("rack")
	var e_0: int = s.up.energy_cost()
	s.upgrades["door"] = true; s.upgrades["bars"] = true
	var c2: Dictionary = s.up.cost_of("rack")
	print("UPGRADE scrap ", c0.scrap, "->", c2.scrap, " energy ", e_0, "->", s.up.energy_cost())
	if c2.scrap <= c0.scrap or s.up.energy_cost() <= e_0: ok = false
	s.upgrades.clear()
	# Zombie fights: count bites and scratches over many fights.
	var bites := 0
	var scratches := 0
	for i in 400:
		s.bitten = false; s.wound = 0
		s.current_event = "vandrere"
		g.health = 100
		s.ev.hurt(8,16)
		if s.bitten: bites += 1
		if s.wound > 0: scratches += 1
		s.fight_note = ""
		if not s.gear.has("Hatchet"): s.gear.area_for("Hatchet").visible = true
		s.gear.durability.erase("Hatchet")
	print("FIGHT 400 with ", s.weapon(), ": bites ", bites, " scratches ", scratches)
	if bites > 20: ok = false
	# Monsters: small hurt and a bad night.
	s.current_event = "m_child"
	s.bitten = false
	g.health = 100
	var d: int = s.ev.hurt(10,16)
	print("MONSTER dmg ", d, " bad_night ", s.bad_night)
	if d > 5 or not s.bad_night: ok = false
	s.current_event = ""
	s.bitten = false
	print("V60_OK" if ok else "V60_FAIL")
	quit()
