extends RefCounted

# Small islands of existing painted props, kept clear of camp interactions.
const G=preload("res://footing.gd")
const PATCHES={
	"lake":[[-7.6,9.3],[-2.2,9.4],[.55,9.15],[5.3,9.4],[8.1,9.25]],
	"mountains":[[-8.,8.7],[-5.3,8.5],[-.85,8.7],[4.2,8.55],[6.8,8.65]],
	"woods":[[-6.,5.],[-3.3,7.8],[-1.45,10.4],[3.4,9.2],[5.5,6.35],[7.,5.1]],
	"house":[[-8.8,10.8],[-6.3,10.8],[-1.9,10.8],[3.7,10.8],[6.3,10.8],[9.1,10.8]]
}
const PLANTS={
	"lake":["shore_reeds_tall_alt","forest_cattails_clump","shore_reeds_tall","forest_rocks_round"],
	"mountains":["creek_rocks_alt","forest_grass_tall","mossy_rock","forest_fern_low"],
	"woods":["forest_tree_balsam_sapling","forest_fern_low","forest_deadfall_branches","fern"],
	"house":["forest_grass_tall","dry_grass","forest_bush_blueberry","forest_rocks_round"]
}
const HEIGHTS={"lake":[1.35,.96,1.12,.31],"mountains":[.53,.71,.36,.46],"woods":[1.85,.56,.27,.39],"house":[.95,.58,.75,.32]}

static func dress(c,k:String):
	var r:=RandomNumberGenerator.new()
	r.seed=1149+k.hash()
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

static func animal(c,w:Sprite3D,foot:Vector3):
	var taken:Array=[]
	for obj in c.grove.sprites:
		if c.kind_of(obj.get_parent())!=c.kind or not obj.visible: continue
		taken.append(Vector3(obj.position.x,obj.position.z,G.radius(obj)))
	var height:=w.texture.get_height()*w.pixel_size
	var radius:=clampf(.36*w.texture.get_width()*w.pixel_size,.16,1.12)
	for i in 64:
		var at:=Vector2(foot.x,foot.z)+Vector2.from_angle(2.4*i)*.48*sqrt(i)
		if c.kind=="lake": at.y=minf(at.y,9.3-radius)
		if c.kind=="mountains" and absf(at.y-10.2)<1.9+radius: continue
		if c.kind=="house": at.y=minf(at.y,9.5)
		if at.y<5.2 or absf(at.x)>8.: continue
		if not G.clear(c,c.kind,at,radius,taken): continue
		w.position=Vector3(at.x,G.surface(c,c.kind,at.x,at.y)+height*.5,at.y)
		w.show()
		return
	w.hide()
