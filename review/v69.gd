extends SceneTree
# v69 review: packing for a day out, the passenger's bag, and the house raid
# with a 3D crowbar in hand. Pictures go to STILL_HERE_REVIEW_DIR.
var g
var ok := true
var raid_done := false
var got := {}
func shot(name: String, wait: float = 0.6) -> void:
	await create_timer(wait).timeout
	await RenderingServer.frame_post_draw
	g.get_viewport().get_texture().get_image().save_png(OS.get_environment("STILL_HERE_REVIEW_DIR") + "/" + name + ".png")

func check(cond: bool, what: String) -> void:
	print(("OK   " if cond else "FAIL ") + what)
	if not cond: ok = false

func choice_named(s, text: String):
	for c in s.live_choices:
		if str(c.label).begins_with(text): return c
	return null

func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(OS.get_environment("STILL_HERE_REVIEW_DIR"))
	g = load("res://main.tscn").instantiate()
	root.add_child(g)
	await create_timer(0.8).timeout
	g.apply_intro({"Hatchet":true,"Crowbar":true,"Dog":true,"Flashlight":true,"Rope":true,"Bucket":true,"Pot":true})
	g.flashlight_uses = 3
	var s = g.survival
	s.no_cues = true
	g.day = 8
	g.energy = 6
	g.food = 6
	s.bottles_full = 4
	# 1. The packing card lists what you have, on the things themselves.
	# v0.98: only the two you have least of are offered, so be well off for the rest.
	s.medicine = 6
	s.jobs.fuel = 100
	s.jobs.forest_card()
	await create_timer(0.2).timeout
	var food = choice_named(s,"Food")
	check(food != null,"targets offered")
	await s.pick(food)
	await create_timer(0.2).timeout
	var take_hatchet = choice_named(s,"Take: hatchet")
	check(take_hatchet != null,"hatchet can be packed")
	check(choice_named(s,"Take: fishing rod") == null,"no fishing rod offered without one")
	check(choice_named(s,"The dog comes along") != null,"the dog can come along")
	await shot("v69_01_packing",0.3)
	await s.pick(take_hatchet)
	await create_timer(0.1).timeout
	await s.pick(choice_named(s,"Take: crowbar"))
	await create_timer(0.1).timeout
	await s.pick(choice_named(s,"The dog comes along"))
	await create_timer(0.1).timeout
	check(s.outing.packed.size() == 3,"three things packed")
	var full = choice_named(s,"Your bag is full")
	check(full != null,"a fourth thing is refused")
	check(s.outing.slot_layer != null,"three slots show what's in the bag")
	s.outing.unpack("Hatchet")
	check(s.outing.packed.size() == 2,"the cross puts a thing back")
	s.outing.packed.append("Hatchet")
	s.outing.pack_card(s.outing.who,s.outing.target,false)
	await shot("v69_02_packed",0.3)
	# 2. A plain day out (no house this time).
	s.outing.raids_enabled = false
	var wood_before: int = s.wood
	var go = choice_named(s,"Set out")
	check(go != null,"set out offered")
	await s.pick(go)
	await create_timer(4.5).timeout
	check(s.jobs.forest_day == g.day,"the day out happened")
	check(g.energy <= 2,"it cost four daylight")
	print("DAY OUT: ",s.card_body.text)
	await shot("v69_03_back",0.2)
	s.continue_night()
	# 3. The house: a crowbar and a flashlight in hand.
	s.outing.raids_enabled = true
	var runner := func():
		got = await s.outing.run_raid(["Crowbar","Flashlight"])
		raid_done = true
	runner.call()
	await create_timer(1.4).timeout
	var r = s.outing.raid
	check(r != null and r.phase == "raid","the house scene runs")
	check(r.held_model != null,"a 3D crowbar is held")
	check(r.light_model != null,"a 3D flashlight is held")
	check(r.zombies.size() >= 1 and r.zombies.size() <= 3,"one to three of them in the house")
	check(r.pickups.size() >= 4,"things lie around (%d)" % r.pickups.size())
	await shot("v69_04_raid_enter",0.2)
	# Look into the house.
	r.look_yaw = 180.0
	r.look_pitch = -10.0
	r.body.position += Vector3(0,0,1.6)
	await shot("v69_05_raid_inside",0.4)
	# Put one in front and strike it.
	var z: Dictionary = r.zombies[0]
	var fwd: Vector3 = -r.camera.global_transform.basis.z
	fwd.y = 0
	z.node.position = r.body.position + fwd.normalized()*1.35
	z.state = "hunt"
	z.stun = 0.0
	r.swing_cd = 0.0
	await shot("v69_06_zombie_close",0.05)
	r.strike()
	check(z.stun > 2.0 and z.down,"the crowbar knocks it down")
	await shot("v69_07_struck",0.35)
	# Take something.
	var a: Area3D = null
	for p in r.pickups:
		if is_instance_valid(p): a = p
	if a != null:
		r.focus = a
		r.raid_interact()
	check(r.held.size() == 1,"you hold what you took")
	print("phase before leave: ",r.phase)
	r.leave("door")
	await create_timer(1.6).timeout
	print("phase after: ",r.phase," result ",r.result)
	check(raid_done,"the house hands back")
	s.outing.fade.color.a = 0.0   # the caller fades back in after the walk home
	check(got.get("carried",[]).size() == 1,"what you carried comes out")
	var text: String = s.outing.raid_text(got,["Crowbar","Flashlight"])
	print("RAID: ",text)
	check(g.intro_active == false,"back in the camper view (cull %d)" % g.camera.cull_mask)
	await shot("v69_08_after",0.3)
	# 4. The passenger's bag goes and comes back.
	s.passenger = s.person(0)
	s.passenger.trust = 80
	s.set_seat()
	s.expedition_card()
	await create_timer(0.2).timeout
	await s.pick(choice_named(s,"Food"))
	await create_timer(0.2).timeout
	await s.pick(choice_named(s,"Take: hatchet"))
	await create_timer(0.1).timeout
	var send = choice_named(s,"Send them")
	check(send != null,"send them offered")
	await s.pick(send)
	await create_timer(0.2).timeout
	check(not s.gear.has("Hatchet"),"the hatchet left with them")
	var lines := []
	s.passenger.away_days = 1
	s.passenger.away_stop = g.stop_number
	s.expedition_return(lines)
	print("RETURN: ",lines)
	var back: bool = s.gear.has("Hatchet") or str(lines).contains("without")
	check(back or s.passenger.is_empty(),"the hatchet comes back with them, or the line says why not")
	# 5. The fork: you see two roads and arrive where you chose.
	s.passenger = {}
	s.set_seat()
	g.energy = 4
	s.jobs.fuel = 60
	s.hide_card(); s.morning_active = false; g.event_active = false
	if not g.looking_forward:
		g.turn_seat()
		await create_timer(0.9).timeout
	# Find a stop where the road splits.
	while not s.place.fork_here(): g.stop_number += 1
	s.place.ensure()
	var pair: Array = s.place.fork_kinds()
	g.v4.drive()
	await create_timer(0.3).timeout
	check(s.card.visible and s.card_title.text == "THE ROAD SPLITS","a fork before the drive")
	print("FORK: ",s.card_body.text," ",pair)
	await shot("v69_09_fork",0.2)
	var stop_before: int = g.stop_number
	await s.pick(choice_named(s,"Take the right road"))
	# Codex' drive is longer now (fade out, the road, park, fade in).
	for i in 110:
		if g.stop_number != stop_before: break
		await create_timer(0.25).timeout
	check(g.stop_number == stop_before+1,"the drive happened")
	check(s.place.kind == pair[1],"arrived where the right road led (%s)" % s.place.kind)
	await shot("v69_10_arrived",0.3)
	print("V69_OK" if ok else "V69_FAIL")
	quit()
