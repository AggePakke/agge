extends RefCounted

# Small islands of existing painted props, kept clear of camp interactions.
const G=preload("res://footing.gd")
const PATCHES={
	"lake":[[-7.6,9.3],[-2.2,9.4],[.55,9.15],[5.3,9.4],[8.1,9.25]],
	"mountains":[[-8.,8.7],[-5.3,8.5],[-.85,8.7],[4.2,8.55],[6.8,8.65]],
	"woods":[[-6.,5.],[-3.3,7.8],[-1.45,10.4],[3.4,9.2],[5.5,6.35],[7.,5.1]],
	"roadside":[[-8.6,7.4],[-5.8,8.2],[-1.4,8.2],[1.6,8.0],[6.4,7.8],[9.2,8.2]],
	"campground":[[-8.6,8.9],[-2.2,12.6],[1.6,8.2],[3.0,12.8],[7.6,11.6],[9.6,8.4]],
	"house":[[-8.8,10.8],[-6.3,10.8],[-1.9,10.8],[3.7,10.8],[6.3,10.8],[9.1,10.8]]
}
const PLANTS={
	"lake":["shore_reeds_tall_alt","forest_cattails_clump","shore_reeds_tall","forest_rocks_round"],
	"mountains":["creek_rocks_alt","forest_grass_tall","mossy_rock","forest_fern_low"],
	"woods":["forest_tree_balsam_sapling","forest_fern_low","forest_deadfall_branches","fern"],
	"roadside":["forest_grass_tall","dry_grass","forest_fern_low","forest_grass_tall"],
	"campground":["forest_fern_low","forest_tree_balsam_sapling","fern","forest_grass_tall"],
	"house":["forest_grass_tall","dry_grass","forest_bush_blueberry","forest_rocks_round"]
}
const HEIGHTS={"lake":[1.35,.96,1.12,.31],"mountains":[.53,.71,.36,.46],"woods":[1.85,.56,.27,.39],"house":[.95,.58,.75,.32],"roadside":[.95,.55,.5,.8],"campground":[.5,1.3,.4,.7]}

static func dress(c,k:String):
	var r:=RandomNumberGenerator.new()
	r.seed=1149+k.hash()
	if k=="woods":
		c.plant("fallen_moss_log",Vector3(-3.9,0,9.3),.56)
		for i in 6:
			var stem:Sprite3D=c.plant("amanita_mushrooms" if i%3==0 else "brown_mushrooms",Vector3(3.8+.41*i,0,5.3+.32*sin(i*2.)),.16+.03*(i%3))
			if stem: c.summer_cover.append(stem)
	for anchor in PATCHES[k]:
		for i in (3 if k in ['lake','mountains'] else 5):
			var id:=i%4
			var x:float=anchor[0]+r.randf_range(-.74,.74)
			var z:float=anchor[1]-r.randf_range(0,.68)
			if k=='lake' and (-7.35<x and x< -5.3 or x>1.55 and x<4.4): continue
			if k=="woods" and absf(x-1.)<1.6: continue
			var spr:Sprite3D=c.plant(PLANTS[k][id],Vector3(x,0,z),HEIGHTS[k][id]*r.randf_range(.66,1.12))
			if spr: spr.flip_h=r.randf()<.5

static func shoulders(c,a):
	var r:=RandomNumberGenerator.new()
	r.seed=833
	for side in [-1,1]:
		for i in 27:
			var x:=r.randf_range(-22.,92.)
			if absf(x-a.TURN_X)<11.: continue
			for j in 3:
				var p:=Vector3(x+.77*j,-.015,a.ROAD_Z+side*r.randf_range(5.5,7.9))
				if a.near_track(p,4.1): continue
				var keys:=["forest_fern_low","dry_grass","forest_grass_tall","forest_rocks_round"]
				c.plant(keys[(j+i)%4],p,r.randf_range(.32,.85))

# A free, visible spot near foot for an animal of this size, or INF.
static func place(c,foot:Vector3,height:float,radius:float)->Vector3:
	var taken:Array=[]
	for obj in c.grove.sprites:
		if c.kind_of(obj.get_parent())!=c.kind or not obj.visible: continue
		taken.append(Vector3(obj.position.x,obj.position.z,G.radius(obj)))
	for i in 160:
		var at:=Vector2(foot.x,foot.z)+Vector2.from_angle(2.4*i)*.48*sqrt(i)
		if height<.9 and i>96:
			at=Vector2((-1. if foot.x<0 else 1.)*2.1,7.3)+Vector2.from_angle(i*2.4)*.21*sqrt(i-96)
		if height<.9 and (absf(at.x)>4.4 or at.y>7.5): continue
		if height<.9 and at.distance_to(Vector2(-4.3,7.3))<1.15: continue
		if c.kind=="lake": at.y=minf(at.y,9.3-radius)
		if c.kind=="mountains" and absf(at.y-10.2)<1.9+radius: continue
		if c.kind=="house": at.y=minf(at.y,9.5)
		if c.kind=="roadside": at.y=minf(at.y,8.0)
		# v0.94: seen from where you stand now, a few steps out from the door.
		var seen:=from_eye(c,at)
		if at.y<5.2 or absf(seen.x)>minf(8.,seen.y*.60-radius): continue
		if c.camp_variant==1 and at.distance_to(Vector2(3.6,6.7))<1.28+radius: continue
		# A fox can have clear feet and still be hidden by foreground logs.
		if height<.9:
			var hidden:=false
			for low in [Vector3(0,5.95,.72),Vector3(-1.5,4.1,.62),Vector3(2.5,3.8,.34),Vector3(0,4.4,.62)]:
				var near:=from_eye(c,Vector2(low.x,low.y))
				if near.y<seen.y and absf(seen.x*near.y/seen.y-near.x)<low.z+.12 and 1.62*(1.-near.y/seen.y)<.5: hidden=true
			if hidden: continue
		if height<2. and sight_blocked(c,at,height,taken): continue
		if not G.clear(c,c.kind,at,radius,taken): continue
		return Vector3(at.x,G.surface(c,c.kind,at.x,at.y),at.y)
	return Vector3.INF

# To the side of, and out along, the line you look when you come out.
static func from_eye(c,at:Vector2)->Vector2:
	var eye:=Vector2(c.CAMP_EYE.x,c.CAMP_EYE.z)
	var out:=(Vector2(c.CAMP_LOOK.x,c.CAMP_LOOK.z)-eye).normalized()
	return Vector2((at-eye).dot(Vector2(out.y,-out.x)),(at-eye).dot(out))

static func sight_blocked(c,at:Vector2,height:float,items:Array)->bool:
	var seen:=from_eye(c,at)
	for item in items:
		var it:=from_eye(c,Vector2(item.x,item.y))
		if it.y<2.0 or it.y>seen.y: continue
		var factor:float=it.y/seen.y
		var x:float=seen.x*factor
		if absf(it.x-x)<item.z+.18 and 1.62*(1.-factor)+height*.65*factor<1.:
			return true
	return false
