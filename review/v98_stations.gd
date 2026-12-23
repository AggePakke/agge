extends SceneTree
# v0.98: every place you can walk to in every camp, with everything you could
# own: at most four things to press and about 25 words.
var g
var over := 0
var seen := 0
func look(where: String) -> void:
	var n := 0
	for b in g.choices.get_children():
		if b is Button and b.visible and not b.is_queued_for_deletion(): n += 1
	var w: int = Array(g.message.text.replace("\n"," ").split(" ",false)).size()
	seen += 1
	if n > 4 or n == 0 or w > 30:
		over += 1
		print("OVER ",where," buttons ",n," words ",w,": ",g.message.text)
func _initialize() -> void:
	g = load("res://main.tscn").instantiate()
	root.add_child(g)
	await create_timer(0.8).timeout
	var s = g.survival
	var o = g.outdoor
	s.story.phone_day = 99
	for t in ["Hatchet","Hand saw","Pocketknife","Pot","Bucket","Fishing rod","Tool roll","Snare","Water filter","Enamel mug","Binoculars","Crowbar"]: if not s.gear.has(t) and s.gear.area_for(t) != null: s.gear.area_for(t).visible = true
	var i := 0
	for k in o.KINDS:
		i += 1
		g.day = 8+i
		g.energy = 6
		s.matches = 4
		s.raw_meat = 2
		s.sticks = 2
		s.wood = 2
		g.stop_number = 3+i
		s.place.stop = -1
		o.force_kind = k
		s.place.ensure()
		o.enter()
		await create_timer(2.0).timeout
		o.threat = -99.0
		look(k)
		for st in o.STATIONS:
			if st == "camp": continue
			var here := false
			for q in o.spots:
				if str(q.get_meta("label","")) == st and q.is_visible_in_tree(): here = true
			if not here: continue
			o.threat = -99.0
			if o.has_method("use_spot"): pass
			await o.walk_to(st)
			while o.walking: await process_frame
			await create_timer(0.2).timeout
			look(k+" / "+st)
			if st in ["Lake shore","Creek"]:
				s.jobs.water_day = -1
				await o.fill(st,["Bucket","the bucket",4])
				look(k+" / water")
		o.on_close()
		g.close_detail(true)
		await create_timer(0.5).timeout
	print("STATIONS_%s seen %d over %d" % ["OK" if over == 0 else "BAD",seen,over])
	quit()
