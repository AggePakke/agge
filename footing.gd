extends RefCounted

# Place roots on the actual mesh surface. Snow is a thin coating.
static func surface(c,k:String,x:float,z:float) -> float:
	return c.terrain.stand(k,x,z)+(0.008 if c.light_winter else 0.0)

static func settle(c):
	var key := str([c.grove.sprites.size(),c.light_winter])
	if c.get_meta("placement","")==key: return
	c.set_meta("placement",key)
	arrange(c)
	for spr in c.grove.sprites:
		var k: String = c.kind_of(spr.get_parent())
		if k=="" or spr.texture==null: continue
		var pos: Vector3 = spr.position
		var height: float = spr.texture.get_height()*spr.pixel_size
		spr.position.y=surface(c,k,pos.x,pos.z)+height*0.5
	for area in c.branch_areas:
		var pos: Vector3 = area.global_position-c.ORIGIN
		area.position.y=0.21+surface(c,area.get_meta("kind"),pos.x,pos.z)

# Clear only the roots of trunks, not the transparent rectangle of the whole canopy.
static func radius(spr:Sprite3D)->float:
	var tag: String = spr.get_meta("plant","")
	var width: float = spr.texture.get_width()*spr.pixel_size
	if "tree" in tag: return clampf(width*0.062,0.12,0.36)
	if "rock" in tag or "boulder" in tag or "log" in tag or "stump" in tag: return clampf(width*0.36,0.09,0.72)
	return clampf(width*0.13,0.045,0.16)

static func clear(c,k:String,p:Vector2,r:float,taken:Array)->bool:
	if p.distance_to(Vector2(0,4.4))<r+0.9: return false
	if absf(p.x-2.79)<r+0.7 and absf(p.y-3.8)<r+0.55: return false
	if absf(p.x)<0.76+r and absf(p.y-5.95)<0.24+r: return false
	if absf(p.x+1.5)<0.34+r and absf(p.y-4.1)<0.7+r: return false
	if preload("res://camp_things.gd").near(p,r): return false
	if k=="lake":
		if absf(p.x-3.15)<r+0.73 and p.y>10.1-r: return false
		var b := (p-Vector2(-6.6,9.7)).rotated(deg_to_rad(14))
		if absf(b.x)<r+0.57 and absf(b.y)<r+1.54: return false
	if k=="house" and absf(p.y-11.5)<r+0.10 and absf(p.x)>1.3: return false
	# v0.94: nothing with a trunk grows where people walk or in what is built.
	if r>=0.12 or k in ["roadside","campground"]:
		for line in c.terrain.PATHS.get(k,[]):
			if c.terrain.to_line(p,line)<r+(0.55 if r<0.22 else 2.0): return false
		if k in ["lake","woods"] and (p.distance_to(Vector2(-3,7.7))<r+1.0 or c.terrain.to_line(p,[[-1.9,5.3],[-3,7.6]])<r+0.8): return false
	# Big trees keep their branches out of your face where you stand.
	if r>=0.22 and p.distance_to(Vector2(2.7,-1.7))<6.4: return false
	if absf(p.x-2.7)<1.6+r and p.y<2.0 and p.y> -3.5: return false
	for pad in c.terrain.PADS.get(k,[]):
		if absf(p.x-pad[0])<pad[2]+r and absf(p.y-pad[1])<pad[3]+r: return false
	if k=="campground" and (p.distance_to(Vector2(-0.6,9.4))<r+1.2 or p.distance_to(Vector2(7.4,7.0))<r+0.9 or absf(p.x-8.1)<1.8+r and absf(p.y-10.0)<0.5+r): return false
	if k=="roadside" and p.y>8.2+r and p.y<12.2+r and p.x>-7.5-r and p.x<8.0+r and r>0.05: return false
	if k=="mountains" and absf(p.x-5.6)<0.9+r and absf(p.y-10.2)<2.6: return false
	if r<9.0 and c.more.WRECK.has(k):
		var car: Array = c.more.WRECK[k]
		if p.distance_to(Vector2(car[0],car[1]))<r+2.1: return false
	for a in c.branch_areas:
		if a.get_meta("kind")!=k: continue
		var at: Vector3 = a.global_position-c.ORIGIN
		if p.distance_to(Vector2(at.x,at.z))<r+0.45: return false
	for used in taken:
		if p.distance_squared_to(Vector2(used.x,used.y))<pow(r+used.z,2): return false
	return true

static func arrange(c):
	var groups := {}
	for spr in c.grove.sprites:
		var k: String = c.kind_of(spr.get_parent())
		if k=="" or spr.texture==null: continue
		if not groups.has(k): groups[k]=[]
		var r := radius(spr)
		var origin := Vector2(spr.position.x,spr.position.z)
		# Both berry states share the same location and never appear together.
		if spr in c.berry_bare: continue
		var loc := origin
		if not spr.has_meta("root_set"):
			for j in 128:
				if clear(c,k,loc,r,groups[k]): break
				var offset := Vector2.from_angle(2.4*j)*0.25*sqrt(j+1.0)
				loc = origin+offset
				if k=="lake": loc.y=minf(loc.y,maxf(origin.y,9.8))
				if k=="mountains" and absf(origin.y-10.2)>0.9 and absf(loc.y-10.2)<0.94:
					loc.y=10.2+signf(origin.y-10.2)*0.96
			spr.position.x=loc.x
			spr.position.z=loc.y
			if spr.has_meta("base_x"): spr.set_meta("base_x",loc.x)
			spr.set_meta("root_set",true)
		groups[k].append(Vector3(loc.x,loc.y,r))
	for i in mini(c.berry_full.size(),c.berry_bare.size()):
		if not c.berry_full[i] or not c.berry_bare[i]: continue
		c.berry_bare[i].position.x=c.berry_full[i].position.x
		c.berry_bare[i].position.z=c.berry_full[i].position.z
