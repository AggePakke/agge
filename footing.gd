extends RefCounted

# Place roots on the actual mesh surface. Snow is a thin coating.
static func surface(c,k:String,x:float,z:float) -> float:
	var y := 0.008 if c.light_winter and z<10.38 else -0.01
	if k=="mountains" and absf(z-10.2)<1.70:
		y=0.015 if absf(z-10.2)<0.90 else 0.01
	if k=="lake" and z>=9.65:
		if z>10.4: y=c.WATER_Y
		for bank in c.shore:
			if absf(x-bank.position.x)<=1.4 and absf(z-bank.position.z)<=0.70: y=maxf(y,0.006)
	for hill in c.mounds:
		if hill.get_parent()!=c.kind_roots.get(k): continue
		var d := Vector2((x-hill.position.x)/1.25,(z-hill.position.z)/0.9).length_squared()
		if d<1.0: y=maxf(y,hill.position.y+hill.scale.y*0.5*sqrt(1-d))
	return y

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
	if k=="lake":
		if absf(p.x-3.15)<r+0.73 and p.y>10.1-r: return false
		var b := (p-Vector2(-6.6,9.7)).rotated(deg_to_rad(14))
		if absf(b.x)<r+0.57 and absf(b.y)<r+1.54: return false
	if k=="house" and absf(p.y-11.5)<r+0.10 and absf(p.x)>1.3: return false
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
