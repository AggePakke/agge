extends RefCounted
# Still Here v0.99: what earlier people left at a camp. Two places in front of
# the door, one on each side of the fire, get something different at every
# stop, so no two camps open on the same picture. Nothing here can be used;
# what can be used has its own spot in outdoor_stop.gd.

const Fit := preload("res://furniture.gd")
const LEFT := Vector2(-4.1,4.7)
const RIGHT := Vector2(4.9,6.0)
const ROOM := 1.5            # nothing grows this close to them
# name: which kinds of place it does not belong in
const NOT_IN := {"tent":["roadside","campground"],"picnic":["campground","woods","mountains"],"washing":["campground","roadside"],"dump":["lake","mountains","woods"],
	"fence":["lake","campground"],"timber":["roadside"],"bike":["mountains"]}
static func names() -> Array: return ["tent","shelter","picnic","washing","chairs","timber","dump","bike","luggage","fence"]

static func build(c) -> Dictionary:
	var all := {}
	for n in names():
		var g := Node3D.new()
		g.name = "Left_"+n
		g.visible = false
		c.root.add_child(g)
		all[n] = g
		match n:
			"tent":
				put(g,"tent",0,0,-18,1.0,{"canvas":["6f8892","9a7a4c","6f8060"][1]})
				put(g,"cooler",1.5,1.2,30)
				put(g,"heap",-0.2,1.75,60)
			"shelter":
				put(g,"lean_to",0,0,64,1.0,{"canvas":"7f8a70"})
				put(g,"bag",1.2,1.35,20,0.7)
			"picnic":
				put(g,"picnic",0,0,24)
				var mug := put(g,"pot",0.25,0.1,40)
				mug.position.y = 0.76
				put(g,"suitcase",1.35,0.7,70,0.9)
			"washing":
				put(g,"washing",0,0,12)
				put(g,"crate",0.5,0.75,-20)
			"chairs":
				put(g,"camp_chair",-0.4,-0.1,38,1.0,{"cloth":"a4604a"})
				put(g,"camp_chair",0.75,0.35,-24,1.0,{"cloth":"5d7f8a"})
				put(g,"cooler",0.25,0.75,8)
			"timber":
				put(g,"log",0,0,24,1.15)
				put(g,"log",0.35,0.52,31,0.95)
				put(g,"woodpile",-0.9,1.05,14)
				put(g,"woodpile",-0.36,1.12,9)
			"dump":
				put(g,"tyres",0,0,10)
				put(g,"bag",0.78,0.35,0)
				put(g,"bag",0.35,0.95,80,0.85)
				put(g,"jerrycan",-0.6,0.7,30)
				put(g,"carton",1.2,1.0,-30)
			"bike":
				var b := put(g,"bicycle",0,0,30)
				b.rotation_degrees = Vector3(82,30,0)
				b.position.y = 0.10
				put(g,"suitcase",0.9,0.75,-14)
				put(g,"papers",0.5,1.1,0,0.8)
			"luggage":
				put(g,"suitcase",-0.4,0,14)
				var s := put(g,"suitcase",0.35,0.25,-30,0.85,{"leather":"8fa4c0"})
				s.rotation_degrees = Vector3(-90,-30,0)
				s.position.y = 0.09
				put(g,"heap_two",0.9,0.75,40)
				put(g,"heap",0.1,0.85,120,1.0,{"cloth":"8a7446"})
			"fence":
				put(g,"fence",-1.7,0.2,-4)
				var f := put(g,"fence",1.35,0.3,6)
				f.rotation_degrees.z = -9.0
	return all

static func put(g: Node3D, piece: String, x: float, z: float, yaw := 0.0, size := 1.0, colours := {}) -> Node3D:
	return Fit.put(g,piece,Vector3(x,0,z),yaw,colours,Vector3.ONE*size)

# Which two stand here. The same stop always gets the same two.
static func show(c, all: Dictionary, kind: String, stop: int, salt: int) -> void:
	var fit: Array = names().filter(func(n): return not kind in NOT_IN.get(n,[]))
	var a := posmod(salt*7+stop*3,fit.size())
	var b := posmod(a+1+posmod(salt+stop*5,fit.size()-1),fit.size())
	for n in all: all[n].visible = false
	# Now and then one side is empty.
	var sides := [[fit[a],LEFT,18.0],[fit[b],RIGHT,-22.0]]
	if posmod(salt+stop,4) == 1: sides.pop_at(posmod(stop,2))
	for spec in sides:
		if spec[1] == RIGHT and c.camp_variant == 1: continue   # the tarp stands there
		var g: Node3D = all[spec[0]]
		var at: Vector2 = spec[1]
		g.visible = true
		g.position = Vector3(at.x,c.terrain.stand(kind,at.x,at.y),at.y)
		g.rotation_degrees.y = spec[2]+posmod(stop*37,40)-20

static func near(p: Vector2, r: float) -> bool:
	return p.distance_to(LEFT) < ROOM+r or p.distance_to(RIGHT) < ROOM+r
