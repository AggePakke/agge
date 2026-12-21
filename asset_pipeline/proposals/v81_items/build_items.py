"""Builds every held item of Still Here as a .glb.

    /opt/assetpipe/venv/bin/python build_items.py <game_root> <out_dir> [names...]

Sizes are real metres. Tools stand on their grip with the working edge at -Z;
everything with a front (labels, dials) faces +Z.
"""
import sys, os, math
import numpy as np
import kit
from kit import Item, patch, box_patch, mirror, speckle, braid, rrect, rx, ry, rz

kit.GAME = sys.argv[1]
OUT = sys.argv[2]
ONLY = sys.argv[3:]
os.makedirs(OUT, exist_ok=True)
ITEMS = {}
FL, TA, PO, FA = "props:0,0", "props:1,0", "props:0,1", "props:1,1"
CAN, RAD, BUC = "sprites:1,1", "sprites:2,1", "sprites:3,1"


def item(name):
    def deco(fn):
        ITEMS[name] = fn
        return fn
    return deco


def arc(cx, cy, r, a0, a1, n, z=0.0, ry_=None):
    ry_ = r if ry_ is None else ry_
    return [(cx + r*math.cos(math.radians(a0+(a1-a0)*i/(n-1))), cy + ry_*math.sin(math.radians(a0+(a1-a0)*i/(n-1))), z) for i in range(n)]


def swap(path):
    """x,y,z -> z,y,x : a curve drawn flat, turned edge-on."""
    return [(z, y, x) for x, y, z in path]


STEEL = lambda: box_patch("hatchet", 12, 16, 34, 32, 22, 16)
BLADE = lambda: patch("folding_hand_saw", [(48, 45), (72, 22), (78, 40), (56, 64)], 28, 20)
DARK = lambda s=3: speckle(["1c1a18", "26221e", "121110"], 16, 16, s)


# ------------------------------------------------------------------- tools
@item("Hatchet")
def hatchet(m):
    s = .45/127
    def shape(x, y, h):
        if y < 42 and not (x > 34 and y < 14) and x < 53:
            if x > 27 and y > 34: return h
            return float(np.interp(x, [2, 9, 16, 30, 52], [.0012, .005, .009, .0155, .0165]))
        return h
    m.relief("hatchet", s, (34, 118.5), .0135, edge=.5, axis="x", flip=True, hfn=shape, grid=8, cls="std")


@item("Crowbar")
def crowbar(m):
    s = .79/126
    m.relief("crowbar", s, (13, 116.5), .0125, edge=.6, axis="x", sx=.0044, hfn=lambda x, y, h: h*(.45 if y > 118 or x > 33 else 1), tol=.7, inset=1.0, grid=7, cls="std")


@item("Pocketknife")
def pocketknife(m):
    scale = patch("pocketknife", [(6, 32), (108, 2), (118, 28), (16, 64)], 104, 32, 1)   # stands up
    side = patch("pocketknife", [(12, 30), (66, 8), (68, 12), (14, 35)], 60, 5, 1)
    m.prism([(z, y) for z, y in rrect(.026, .108, .011, 3)], .015, scale, speckle(["6a5a40", "8a7a5a", "3a3024"], 40, 6), axis="x", bevel=.003, at=(0, .05, 0), wrap=True)
    m.prism([(z, y) for z, y in rrect(.02, .098, .008, 2)], .0185, scale[8:-8, 4:-4], speckle(["4a2016", "2c140e"], 10, 6), axis="x", bevel=.002, at=(0, .05, 0))
    # Blade: thick back, ground belly, a nail nick; the painted steel of the saw.
    bl = BLADE()
    spine, belly = [(.0085, .098), (.0085, .15), (.004, .18)], [(-.0015, .2), (-.007, .184), (-.0105, .16), (-.0105, .108), (-.007, .098)]
    P = spine + belly
    def add(pts, th):
        ys = [p[1] for p in P]
        uv = lambda p: ((p[0]+.0105)/.019, 1-(p[1]-.098)/.102)
        c = (.0015, .145)
        f = []
        for i in range(len(pts)):
            a, b = pts[i], pts[(i+1) % len(pts)]
            for sg in (1, -1):
                ha, hb = (th if a in spine else .0002), (th if b in spine else .0002)
                tri = [(sg*ha, a[1], a[0]), (sg*hb, b[1], b[0]), (sg*th, c[1], c[0])]
                f.append((tri[::-sg], [uv(q) for q in ((a, b, c)[::-sg])]))
        m.add(f, np.rot90(bl).copy(), cls="metal")
        for a, b in zip(spine, spine[1:]):
            m.add([([(th, a[1], a[0]), (-th, a[1], a[0]), (-th, b[1], b[0]), (th, b[1], b[0])], [(0, 0), (.2, 0), (.2, 1), (0, 1)])], np.rot90(bl).copy(), cls="metal")
    add(P, .0019)
    m.box((0, .101, 0), (.0135, .012, .021), patch("pocketknife", [(100, 10), (112, 7), (114, 22), (103, 26)], 12, 14), cls="metal")


@item("Hand saw")
def hand_saw(m):
    s = .15/112
    m.relief("folding_hand_saw", s, (104, 119), .0135, edge=.55, axis="x", clip=[(79, 0), (128, 0), (128, 128), (84, 128), (86, 40), (79, 28)], grid=9)
    # The blade is cut from the sprite, turned upright and swung open.
    import cv2
    src = kit.sprite("folding_hand_saw").copy()
    keep = np.zeros(src.shape[:2], np.uint8)
    cv2.fillPoly(keep, [np.array([(0, 128), (0, 90), (60, 20), (80, 8), (82, 40), (30, 110)], np.int32)], 1)
    src[..., 3] = np.where(keep > 0, src[..., 3], 0)
    ang = -math.degrees(math.atan2(82, 95)) - 0
    M = cv2.getRotationMatrix2D((64, 64), 0, 1)
    ax = np.array([80-3, 22-112], float); ax /= np.linalg.norm(ax)      # tip -> root
    # new x along the blade's normal, new y down = towards the root
    nx = np.array([-ax[1], ax[0]])
    W, H = 46, 128
    ys, xs = np.mgrid[0:H, 0:W]
    px = 3 + ax[0]*ys + nx[0]*(xs-23); py = 112 + ax[1]*ys + nx[1]*(xs-23)
    ok = (px >= 0) & (py >= 0) & (px < 128) & (py < 128)
    b = src[np.clip(py, 0, 127).astype(int), np.clip(px, 0, 127).astype(int)].copy()
    b[~ok, 3] = 0
    m.relief("", .0027, (23, 124), .0016, edge=.8, axis="x", img=b, tol=.55, inset=.6, grid=16, at=(0, .125, 0), flip=False, cls="metal")
    m.lathe([(0, .0165), (.009, .0165), (.011, .013), (.011, -.013), (.009, -.0165), (0, -.0165)], box_patch("folding_hand_saw", 92, 8, 106, 22, 12, 12), segs=8, rot=rz(90), at=(0, .137, .005), cls="metal")


@item("Fishing rod")
def fishing_rod(m):
    cork = box_patch("fishing_rod", 11, 890, 19, 960, 10, 48)
    m.lathe([(0, .185), (.009, .185), (.013, .175), (.0125, .11), (.015, .06), (.0135, .015), (.0155, .0), (.015, -.02), (0, -.022)], mirror(cork, 3), segs=8)
    m.lathe([(.011, .235), (.0125, .23), (.0125, .185), (0, .185)], speckle(["2a2a2c", "3c3c40", "18181a"], 16, 16), segs=8)
    m.lathe([(.007, .32), (.012, .31), (.0125, .235), (0, .235)], mirror(box_patch("fishing_rod", 11, 760, 19, 800, 10, 24), 3), segs=8)
    pole = speckle(["2c3230", "3c4440", "1c201e"], 12, 64, 5)
    m.tube([(0, .31, 0), (0, .55, 0), (0, .8, .002), (0, 1.02, .006)], .0062, pole, sides=5, taper=[1, .78, .52, .3])
    for y in (.36, .55, .72, .87, 1.0):
        q = 1 - (y-.3)*.6
        m.tube([(0, y, .004), (0, y+.012*q, .02*q)], .0016, speckle(["8a8e90", "b0b4b6"], 6, 6), sides=4, cls="metal")
        m.tube([(0.0075*q*math.cos(a), y+.012*q, .024*q+.0075*q*math.sin(a)) for a in np.arange(6)*math.tau/6], .0014, speckle(["a0a4a6", "d0d4d6"], 6, 6), sides=4, closed=True, cls="metal")
        m.lathe([(.0072*q, y+.004), (.0072*q, y-.005)], speckle(["7a2a1e", "50180f"], 8, 4), segs=6)
    # The spinning reel hangs on the far side of the grip: foot, body, spool, bail and crank.
    g = speckle(["4a4c50", "5e6166", "2c2e32", "7a7e84"], 20, 20, 8)
    m.tube([(0, .21, .01), (0, .205, .03), (0, .2, .045)], .006, g, sides=5, cls="metal")
    m.lathe([(0, .022), (.014, .02), (.018, .008), (.016, -.012), (0, -.016)], g, segs=8, at=(0, .195, .05), cls="metal")
    m.lathe([(0, .036), (.013, .036), (.0215, .032), (.0215, .027), (.014, .025), (.014, .004), (.022, .002), (.022, -.003), (0, -.003)], mirror(box_patch("fishing_rod", 58, 770, 92, 812, 24, 20), 2), segs=9, at=(0, .225, .05), cls="metal")
    m.tube([(.022, .222, .05), (.027, .245, .058), (.012, .262, .07), (-.012, .262, .07), (-.027, .245, .058), (-.022, .222, .05)], .0017, speckle(["b0b4b6", "8a8e90"], 6, 8), sides=4, cls="metal")
    m.tube([(.012, .193, .05), (.034, .19, .05), (.044, .168, .052)], .0032, g, sides=5, cls="metal")
    m.lathe([(0, .009), (.006, .008), (.007, 0), (.006, -.008), (0, -.009)], cork, segs=6, rot=rz(90), at=(.052, .167, .052))
    # Line and float (the painted bobber).
    m.node("line", (0, 1.02, .006))
    m.tube([(0, 0, 0), (0, -.15, 0)], .0007, speckle(["d8dcd8", "eef0ee"], 4, 4), sides=3, node="line")
    m.turned("bobber", (94, 0), (94, 238), [(10, 0), (11, .24), (52, .27), (88, .42), (90, .55), (62, .78), (10, 1)], .042, y0=-.185, fill=.85, w=36, h=40, segs=8, node="line")


@item("Flashlight")
def flashlight(m):
    # Lens at the top, tail cap at the grip.
    m.turned(FL, (392, 236), (112, 236), [(128, 0), (130, .05), (118, .15), (74, .34), (64, .40), (64, .82), (70, .84), (76, .86), (76, .985), (66, 1)], .2, y0=.004, r_scale=.42, back="mirror", segs=10)
    m.disc(.0384, .204, box_patch(FL, 366, 116, 426, 356, 20, 20), inner=.032, segs=10)
    lens = speckle(["fff0c0", "ffe49a", "fffbe6"], 16, 16, 4)
    m.disc(.0325, .196, lens, segs=10, cls="glow")
    m.lathe([(.032, .196), (.032, .204)], speckle(["2a2a24"], 4, 4), segs=10)
    m.disc(.0198, .004, speckle(["3a3c22", "2a2c18"], 12, 12), up=False)
    m.box((0, .112, .0205), (.012, .036, .009), box_patch(FL, 240, 148, 322, 192, 16, 10, 1), bevel=.003)


@item("Flare")
def flare(m):
    ang = [(18, .2), (18, .245), (13.5, .26), (13.5, .57), (16, .58), (16, .97), (13, 1)]
    m.turned("emergency_flare", (93, 13), (19, 111), [(q*.9, t) for q, t in ang], .268, y0=-.006, back="mirror", segs=10)
    m.disc(.026, .0, speckle(["2a2622", "3a342e"], 10, 10), up=False)
    m.tube([(0, .10, .036), (0, .092, .05), (0, .03, .052), (0, .02, .036)], .0042, speckle(["3a3632", "24211e"], 8, 8), sides=5)
    m.disc(.026, .2085, speckle(["4a1a10", "2a100a", "c8a070"], 10, 10))
    m.node("cap", (0, .235, 0))
    m.turned("emergency_flare", (93, 13), (19, 111), [(15.5, .0), (17, .02), (17, .15), (15, .165), (15, .2)], .268, y0=-.241, back="mirror", segs=10, node="cap")
    m.disc(.034, .027, box_patch("emergency_flare", 84, 3, 98, 12, 12, 12), node="cap")


@item("Matches")
def matches(m):
    red = patch("matches", [(42, 94), (112, 76), (112, 96), (42, 117)], 64, 20)
    end = patch("matches", [(13, 74), (34, 92), (34, 114), (14, 98)], 24, 20)
    shell = [(x, y) for x, y in rrect(.074, .05, .009, 3)]
    m.prism(shell, .026, speckle(["3a1c14", "24110c"], 20, 14), mirror(red, 4), speckle(["8a2018", "6a1810"], 16, 12), axis="y", at=(0, .013, 0), wrap=True)
    rim = [(x, .0265, z) for x, z in rrect(.073, .049, .009, 3)]
    m.tube(rim, .0016, box_patch("matches", 44, 90, 90, 93, 24, 4, 1), sides=4, closed=True)
    # Loose matches lie in the tin, heads to the right.
    wood = patch("matches", [(24, 80), (78, 57), (80, 61), (26, 84)], 40, 5)
    head = patch("matches", [(80, 52), (92, 48), (96, 55), (84, 60)], 8, 8)
    for i, (z, a, y) in enumerate(((-.014, 4, .0275), (-.006, -3, .0285), (.003, 2, .0275), (.012, -5, .0282), (-.001, 7, .031))):
        R = ry(a)
        m.box((0, y, z), (.05, .0032, .0032), wood, rot=R, bevel=.0004)
        m.box(tuple(np.array((0, y, z)) + R @ (.027, 0, 0)), (.009, .0052, .0052), head, rot=R, bevel=.0013)
    m.node("lid", (0, .027, -.0245))
    lid = rz(0)
    m.prism([(x, y) for x, y in rrect(.076, .05, .009, 3)], .011, mirror(red, 1, 2), mirror(red[:8], 4), patch("matches", [(16, 30), (94, 9), (90, 40), (15, 60)], 48, 32), axis="y", at=(0, .0055, .025), wrap=True, bevel=.002, node="lid")
    m.node("stick", (.006, .0, .0))
    m.box((0, .025, 0), (.0034, .05, .0034), np.rot90(wood).copy(), node="stick", bevel=.0004)
    m.lathe([(0, .0585), (.003, .057), (.0036, .052), (.0022, .047), (0, .046)], head, segs=6, node="stick")


@item("Storm lighter")
def storm_lighter(m):
    front = patch("storm_lighter", [(35, 72), (90, 72), (90, 120), (35, 120)], 52, 46)
    side = patch("storm_lighter", [(94, 70), (103, 64), (103, 112), (94, 119)], 14, 46)
    m.box((0, .023, 0), (.04, .046, .0145), front, {"left": side, "right": side, "top": speckle(["8a8478", "6a655c"], 10, 6)}, bevel=.0022, cls="metal")
    m.box((0, .0462, 0), (.0405, .0025, .015), box_patch("storm_lighter", 36, 65, 88, 69, 30, 4), bevel=.0006, cls="metal")
    m.box((-.001, .056, 0), (.017, .019, .0105), patch("storm_lighter", [(52, 36), (79, 34), (79, 61), (53, 63)], 26, 27), bevel=.0015, cls="metal")
    m.box((-.001, .0657, 0), (.011, .001, .006), DARK(), bevel=0)
    m.lathe([(0, .003), (.0055, .003), (.0058, 0), (.0055, -.003), (0, -.003)], speckle(["5a5854", "3a3834", "8a8680"], 24, 6), segs=9, rot=rx(90), at=(.0125, .0595, 0), cls="metal")
    m.box((.0125, .051, 0), (.004, .008, .007), box_patch("storm_lighter", 82, 58, 92, 65, 8, 6), bevel=.0006, cls="metal")
    m.node("lid", (.0205, .047, 0))
    lid = patch("storm_lighter", [(19, 9), (42, 14), (32, 60), (6, 52)], 30, 26)
    m.box((-.0205, .0125, 0), (.04, .025, .0145), lid, {"bottom": DARK()}, bevel=.0022, node="lid", cls="metal")
    m.lathe([(0, .0075), (.0022, .0075), (.0022, -.0075), (0, -.0075)], speckle(["b0aa9c", "7a756a"], 8, 8), segs=6, rot=rx(90), node="lid", cls="metal")


@item("Binoculars")
def binoculars(m):
    R = rx(90)      # the eyepieces look at you, the big lenses away
    prof = [(12, 0), (14, .02), (14, .10), (11.5, .12), (11.5, .22), (15, .24), (17, .34), (18, .40), (17.5, .68), (21, .70), (22, .98), (20, 1)]
    glass = patch("binoculars", [(69, 80), (88, 74), (90, 96), (70, 100)], 20, 20)
    for x in (-.036, .036):
        m.turned("binoculars", (96, 24), (82, 93), [(h*.92, t) for h, t in prof], .125, y0=-.0625, back="mirror", rot=R, at=(x, 0, 0), segs=9)
        m.disc(.022, .0615, box_patch("binoculars", 69, 80, 70, 81, 4, 4), rot=R, at=(x, 0, 0), segs=9)
        m.disc(.015, .0622, speckle(["0c0e10", "15191c"], 8, 8), rot=R, at=(x, 0, 0), segs=9)
        m.disc(.0345, -.0628, glass, up=False, rot=R, at=(x, 0, 0), segs=9)
    m.box((0, .004, -.004), (.044, .012, .036), patch("binoculars", [(26, 34), (46, 26), (40, 46), (20, 54)], 20, 20), bevel=.003)
    m.box((0, .002, .03), (.044, .01, .012), patch("binoculars", [(26, 34), (46, 26), (40, 46), (20, 54)], 20, 20), bevel=.003)
    m.turned("binoculars", (66, 32), (53, 62), [(9, 0), (10.5, .05), (10.5, .42), (7, .46), (6.5, 1)], .055, y0=-.012, r_scale=.75, back="mirror", rot=R, at=(0, .012, 0), segs=8)
    strap = patch("binoculars", [(80, 10), (112, 14), (111, 21), (80, 17)], 32, 8, 1)
    P = [(-.064, .0, .02), (-.08, -.03, .02), (-.07, -.08, .012), (-.03, -.108, .004), (.02, -.112, .0), (.06, -.092, .006), (.08, -.045, .016), (.064, 0, .02)]
    m.tube(P, .0085, strap, sides=4, flat=.22)


# -------------------------------------------------------------- water, health
@item("Canteen")
def canteen(m):
    s = .205/120
    # The covered body, then neck and cap; the strap and the tear are painted on.
    m.relief("canteen", s, (47, 118), .036, edge=.42, clip=[(0, 24), (36, 22), (62, 22), (72, 34), (94, 44), (94, 120), (0, 120)], grid=13, soft=30)
    m.turned("canteen", (50, 1), (50, 27), [(12, 0), (14.5, .06), (14.5, .66), (9.5, .7), (9.5, 1)], .048, y0=.153, r_scale=.95, back="mirror", segs=9)
    m.disc(.0225, .2008, box_patch("canteen", 37, 1, 62, 5, 14, 10), segs=9)
    m.tube([(.024, .19, 0), (.05, .19, .0), (.066, .175, .0), (.066, .155, .0), (.05, .14, .004)], .0022, box_patch("canteen", 70, 10, 84, 14, 12, 4, 1), sides=4)


@item("Water filter")
def water_filter(m):
    top, bot = (78, 4), (21, 114)
    m.turned("squeeze_water_filter", top, bot, [(17, .265), (21, .28), (21, .42), (17, .435), (17, .80), (21, .815), (21, .985), (17, 1)], .205, y0=-.01, back="mirror", segs=10)
    m.disc(.027, .1395, speckle(["22241f", "32362c"], 10, 10))
    m.turned("squeeze_water_filter", top, bot, [(9, 0), (8, .04), (7, .10), (9.5, .15), (10, .19), (13, .195), (13.5, .265)], .205, y0=-.01, back="mirror", segs=8)
    m.disc(.0145, .195, box_patch("squeeze_water_filter", 72, 2, 82, 8, 8, 8), segs=8)
    m.disc(.027, -.01, speckle(["2c2f25", "1c1e18"], 10, 10), up=False)
    tie = speckle(["2a2c28", "3a3c36", "1a1b18"], 8, 12, 4)
    m.tube([(.02, .142, 0), (.045, .15, .006), (.078, .13, .01), (.083, .092, .012)], .0026, tie, sides=4)
    m.turned("squeeze_water_filter", (81, 82), (85, 106), [(17, .1), (16, .5), (15, 1)], .034, y0=.058, r_scale=.8, back="mirror", rot=rz(-12), at=(.0705, .004, .012), segs=9)
    m.disc(.017, .06, DARK(), rot=rz(-12), at=(.0705, .031, .012), segs=9)


@item("Water tablets")
def tablets(m):
    card = patch("purification_tablets", [(52, 1), (113, 21), (64, 127), (1, 105)], 60, 108)
    foil = speckle(["8c8f96", "a2a5ab", "74777e", "b8bbc0"], 8, 60, 2, [.4, .3, .2, .1])
    m.prism([(x, y) for x, y in rrect(.062, .112, .007, 3)], .0022, card, mirror(foil, 8), mirror(foil, 8), at=(0, .052, 0), bevel=.0005)
    top = box_patch("purification_tablets", 53, 9, 69, 22, 14, 14)
    edge = box_patch("purification_tablets", 54, 22, 68, 26, 14, 4)
    n = 0
    for i in range(4):
        for j in (-1, 1):
            at = (j*.0142, .0165 + i*.0243, .0012)
            if (i, j) == (2, -1):
                m.node("pill", at)
                m.lathe([(.0098, .0055), (.0106, .004), (.0106, .0)], mirror(edge, 2), segs=8, rot=rx(90), node="pill")
                m.disc(.0098, .0055, top, segs=8, rot=rx(90), node="pill")
                m.disc(.0102, 0, top, segs=8, rot=rx(90), node="pill", up=False)
                m.disc(.0106, .0004, DARK(), segs=8, rot=rx(90), at=at)
                continue
            m.lathe([(.0088, .0062), (.0108, .004), (.0112, .0)], mirror(edge, 2), segs=8, rot=rx(90), at=at)
            m.disc(.0088, .0062, top, segs=8, rot=rx(90), at=at)


@item("Medicine")
def medicine(m):
    f = [(16, .13), (19.5, .14), (19.5, .205), (15, .215), (15, .30), (20, .345), (26, .40), (27.5, .46), (27.5, .90), (25, .965), (21, 1)]
    m.turned("medicine_bottle", (28, 0), (28, 119), f, .118, back="edge", segs=10)
    m.disc(.021, 0, speckle(["3a140a", "240c06"], 8, 8), up=False)
    m.turned("medicine_bottle", (28, 0), (28, 119), [(12, .045), (15, .07), (13.5, .16)], .122, y0=0, back="mirror", segs=8)
    m.disc(.0123, .1165, box_patch("medicine_bottle", 13, 0, 43, 8, 16, 12), segs=8)


@item("Bandages")
def bandages(m):
    weave = patch("bandage_roll", [(60, 32), (84, 26), (84, 56), (60, 46)], 24, 28)
    m.lathe([(.034, .064), (.0365, .061), (.0365, .003), (.034, .0)], mirror(weave, 6), segs=11, at=(0, .004, 0))
    spiral = box_patch("bandage_roll", 1, 1, 84, 32, 48, 48)
    m.disc(.034, .068, spiral, segs=11, inner=.009)
    m.disc(.034, .004, spiral, up=False, segs=11)
    m.lathe([(.009, .05), (.009, .068)], DARK(), segs=8)
    m.disc(.009, .05, DARK(), segs=8)
    # The loose end, with the old stains.
    cloth = patch("bandage_roll", [(20, 42), (116, 68), (104, 114), (20, 98)], 72, 44)
    m.node("tail", (.0, .036, .0366))
    pts = [(0, 0), (.02, -.0005), (.04, .003), (.058, .001), (.074, .006)]
    f, b = [], []
    for i in range(4):
        (x0, z0), (x1, z1) = pts[i], pts[i+1]
        u0, u1 = i/4, (i+1)/4
        d0, d1 = -.004*i, -.004*(i+1)
        q = [(x0, -.03+d0, z0), (x1, -.03+d1, z1), (x1, .03+d1, z1), (x0, .03+d0, z0)]
        u = [(u0, 1), (u1, 1), (u1, 0), (u0, 0)]
        f.append((q, u)); b.append(([(x, y, z-.0012) for x, y, z in q[::-1]], u[::-1]))
    m.add(f + b, cloth, node="tail")


@item("First aid")
def first_aid(m):
    top = patch(FA, [(292, 62), (628, 72), (600, 240), (236, 226)], 64, 46)
    front = patch(FA, [(232, 290), (588, 306), (584, 380), (242, 364)], 64, 14)
    red = front[:, :20]
    box = [(x, y) for x, y in rrect(.176, .118, .016, 3)]
    m.prism(box, .05, speckle(["5a1a14", "461410"], 20, 14), mirror(front[:, 6:24], 6), speckle(["4a1610", "38100c"], 16, 12), axis="y", at=(0, .025, 0), wrap=True)
    m.tube([(x, .051, z) for x, z in box], .0028, patch(FA, [(236, 280), (420, 292), (420, 298), (236, 286)], 30, 4, 1), sides=4, closed=True, cls="metal")
    # What is inside: a roll of gauze, a bottle, plasters.
    g = patch("bandage_roll", [(60, 32), (84, 26), (84, 56), (60, 46)], 20, 20)
    m.lathe([(0, .025), (.014, .025), (.014, -.025), (0, -.025)], mirror(g, 3), segs=8, rot=rz(90), at=(-.045, .052, -.02))
    m.lathe([(0, .022), (.012, .022), (.012, -.022), (0, -.022)], mirror(g, 3), segs=8, rot=rz(90) , at=(-.05, .051, .022))
    m.lathe([(0, .036), (.007, .036), (.007, .026), (.013, .02), (.013, -.03), (0, -.03)], box_patch("medicine_bottle", 6, 62, 50, 96, 22, 18), segs=8, rot=rz(80), at=(.045, .052, -.024))
    m.box((.04, .053, .02), (.05, .008, .032), box_patch("sterile_gauze", 14, 10, 110, 116, 28, 24), bevel=.001)
    m.node("lid", (0, .053, -.058))
    side = patch(FA, [(234, 240), (590, 262), (588, 294), (234, 272)], 64, 8)
    m.prism(box, .022, top, mirror(side[:, 4:24], 6), speckle(["6a5a48", "7a6a56", "52443a"], 24, 16), axis="y", at=(0, .011, .058), wrap=True, bevel=.005, node="lid")
    m.box((0, .004, .119), (.022, .026, .006), patch(FA, [(382, 268), (446, 270), (444, 348), (384, 344)], 14, 18), bevel=.0012, node="lid", cls="metal")
    m.tube([(-.03, .02, .105), (-.026, .031, .108), (.026, .031, .108), (.03, .02, .105)], .0032, speckle(["7a6240", "4a3a24"], 6, 8), sides=5, node="lid", cls="metal")


@item("Tape")
def tape(m):
    R = rx(90)
    side = patch(TA, [(246, 236), (540, 296), (530, 396), (252, 352)], 48, 20)
    face = box_patch(TA, 219, 70, 682, 272, 56, 56)
    m.lathe([(.05, .0225), (.052, .021), (.052, -.021), (.05, -.0225)], mirror(side[:, 6:36], 6), segs=14, rot=R)
    for up in (True, False):
        m.disc(.05, .0225 if up else -.0225, face, up=up, inner=.03, segs=14, rot=R)
    card = patch(TA, [(345, 150), (560, 150), (545, 210), (360, 210)], 30, 10)
    m.lathe([(.03, -.0225), (.03, .0225)], mirror(card, 4), segs=14, rot=R)
    m.lathe([(.0265, .021), (.0265, -.021)][::-1], mirror(card, 4), segs=14, rot=R)
    for z in (.021, -.021):
        m.disc(.0305, z, card, up=z > 0, inner=.0265, segs=14, rot=R)
    # A torn end that lifts off the roll.
    m.node("strip", (.0505, 0, 0))
    q = [(0, .0), (.004, -.028), (.0025, -.05), (.009, -.068)]
    f = []
    for i in range(3):
        (x0, y0), (x1, y1) = q[i], q[i+1]
        p = [(x0, y0, .0205), (x1, y1, .0205), (x1, y1, -.0205), (x0, y0, -.0205)]
        u = [(0, i/3), (0, (i+1)/3), (1, (i+1)/3), (1, i/3)]
        f += [(p, u), ([(x-.0012, y, z) for x, y, z in p[::-1]], u[::-1])]
    m.add(f, np.rot90(side).copy(), node="strip")


# ------------------------------------------------------------- rope and wire
ROPE = ["4a2c10", "9a6a20", "c8962c", "e0b450"]


@item("Rope")
def rope(m):
    st = braid(ROPE, 12, 12)
    r = np.random.default_rng(4)
    for i in range(8):
        n = 14
        a0 = i*.35
        kx, ky, z = .068 + .006*(i % 3) + .002*i % .01, .052 + .005*((i+1) % 3), -.018 + .012*(i % 4)
        P = [(kx*math.cos(a0+math.tau*k/n) + .003*math.sin(k*2+i), .06 + ky*math.sin(a0+math.tau*k/n) + .003*math.cos(k*3+i), z + .006*math.sin(k*1.3+i*2)) for k in range(n)]
        m.tube(P, .0068, st, sides=5, closed=True)
    # The turns that hold the hank together.
    for i in range(4):
        c = np.array([.066 - i*.001, .035 + i*.0125 - .006, 0])
        P = [(c[0] + .024*math.cos(t), c[1] + .008*math.sin(t), .034*math.sin(t)) for t in np.arange(9)*math.tau/9]
        m.tube(P, .0066, st, sides=5, closed=True)
    m.node("end", (.05, .01, .022))
    P = [(0, 0, 0), (-.022, -.02, .008), (-.05, -.034, .006), (-.078, -.05, .004)]
    m.tube(P, .0068, st, sides=5, node="end")
    m.tube([(-.076, -.049, .004), (-.084, -.054, .004), (-.093, -.06, .004)], .0095, st, sides=6, taper=[.9, 1.15, .6], node="end")


@item("Snare")
def snare(m):
    wire = braid(["3a3438", "6a6064", "9a9094", "c0b8ba"], 8, 8)
    m.node("loop", (0, .17, 0))
    P = [(0, .078*math.cos(t), .088*math.sin(t)) for t in np.arange(16)*math.tau/16]
    m.tube(P, .0024, wire, sides=4, closed=True, node="loop")
    # Wrapped knot and eye at the bottom, a tail to the stakes.
    for i in range(5):
        m.tube([(.0065*math.cos(t), .092 - i*.006, .0065*math.sin(t)) for t in np.arange(6)*math.tau/6], .003, wire, sides=4, closed=True)
    m.tube([(0, .066, 0), (.002, .05, .008), (0, .034, .0)], .0024, wire, sides=4)
    side = patch("snare_trap", [(40, 56), (48, 57), (40, 92), (32, 90)], 10, 44)
    for x, a, k in ((.010, 9, 1), (-.010, -11, .92)):
        m.lathe([(0, .052), (.0085, .05), (.0098, .045), (.0095, -.03), (.0052, -.052), (0, -.075)], mirror(side, 4), segs=6, rot=rx(a) @ np.diag([k, k, k]), at=(x, .0, 0))
        for y in (.027, .032, .037):
            m.tube([tuple(np.array((x, 0, 0)) + rx(a) @ (.0108*k*math.cos(t), y*k, .0108*k*math.sin(t))) for t in np.arange(6)*math.tau/6], .0022, wire, sides=4, closed=True)


# --------------------------------------------------------------------- paper
def map_picture():
    """The folded map opened out: the same paper, woods, water and roads."""
    W, H = 144, 92
    pap = mirror(patch("folded_map", [(74, 44), (104, 50), (98, 68), (66, 62)], 36, 23), 4, 4)[:H, :W].astype(int)
    pap = (pap*.35 + np.array([214, 184, 140])*.65)
    r = np.random.default_rng(7)
    ys, xs = np.mgrid[0:H, 0:W]
    img = pap + r.integers(-7, 7, (H, W, 1))
    green = np.zeros((H, W), bool)
    for cx, cy, rr in ((22, 20, 15), (38, 36, 12), (96, 18, 13), (120, 66, 17), (60, 74, 14), (10, 70, 11)):
        green |= (xs-cx)**2*(.7) + (ys-cy)**2 + 26*np.sin(xs*.6+cy)+24*np.cos(ys*.7+cx) < rr*rr
    img[green] = img[green]*.35 + np.array([124, 138, 78])*.65
    for a in range(0, W, 24): img[:, a] = img[:, a]*.8
    for a in range(0, H, 23): img[a] = img[a]*.8
    def line(f, col, w, dash=0):
        for x in range(W*2):
            t = x/2
            y = f(t)
            for k in range(w):
                yy = int(y+k)
                if 0 <= yy < H and not (dash and int(t/dash) % 2): img[yy, int(t)] = col
    line(lambda x: 26 + 10*math.sin(x*.05) + 4*math.sin(x*.17), (118, 150, 160), 3)
    line(lambda x: 80 - x*.3 + 5*math.sin(x*.11), (150, 62, 40), 2)
    line(lambda x: 14 + x*.42 + 3*math.sin(x*.2), (112, 78, 52), 1, 3)
    line(lambda x: 60 + 8*math.sin(x*.07+1), (112, 78, 52), 1)
    for x in range(H*2):
        y = x/2; xx = int(70 + 14*math.sin(y*.06) + y*.2); img[int(y), xx:xx+2] = (150, 62, 40)
    lake = (xs-84)**2/150 + (ys-50)**2/50 + .25*np.sin(xs*.9) < 1
    img[lake] = (118, 150, 160)
    # The pencilled cross and circle of whoever had it before you.
    for k in range(-4, 5):
        img[40+k, 118+k] = img[40-k, 118+k] = (120, 24, 18)
    for t in np.linspace(0, 6.3, 60): img[int(72+6*math.sin(t)), int(40+8*math.cos(t))] = (120, 24, 18)
    return np.clip(img, 0, 255).astype(np.uint8)


@item("Road map")
def road_map(m):
    img = map_picture()
    back = mirror(patch("folded_map", [(74, 44), (104, 50), (98, 68), (66, 62)], 36, 23), 1, 3)
    w, h, t = .085, .165, .0011
    # Four panels in a row, hinged in a zigzag; item_anims folds and unfolds them.
    def panel(node, k, x0):
        strip = img[:, k*36:(k+1)*36]
        reg, bk = m.tex(np.repeat(np.repeat(strip, 1, 0), 1, 1)), m.tex(back)
        m.add([([(x0, -.0, t), (x0+w, 0, t), (x0+w, h, t), (x0, h, t)], [(0, 1), (1, 1), (1, 0), (0, 0)])], reg, node=node)
        m.add([([(x0, h, -t), (x0+w, h, -t), (x0+w, 0, -t), (x0, 0, -t)], [(0, 1), (1, 1), (1, 0), (0, 0)])], bk, node=node)
        for a, b in (((x0, 0), (x0+w, 0)), ((x0+w, 0), (x0+w, h)), ((x0+w, h), (x0, h)), ((x0, h), (x0, 0))):
            m.add([([(a[0], a[1], t), (a[0], a[1], -t), (b[0], b[1], -t), (b[0], b[1], t)], [(0, 0), (1, 0), (1, .1), (0, .1)])], bk, node=node)
    panel("", 1, -w)
    m.node("right", (0, 0, 0)); panel("right", 2, 0)
    m.node("right2", (w, 0, 0), "right"); panel("right2", 3, 0)
    m.node("left", (-w, 0, 0)); panel("left", 0, -w)


# ------------------------------------------------------------ car and power
@item("Batteries")
def batteries(m):
    for n, x, top, bot in (("b0", -.017, (47, 43), (26, 90)), ("b1", .017, (70, 50), (50, 98))):
        m.node(n, (x, 0, 0))
        m.turned("batterier", top, bot, [(7.5, 0), (8.8, .03), (8.8, .97), (8, 1)], .05, r_scale=.83, back="mirror", segs=9, node=n)
        m.disc(.0066, .05, speckle(["a86a30", "8a5424"], 8, 8), node=n, segs=9)
        m.disc(.0066, .0, speckle(["8a8680", "6a6660"], 8, 8), node=n, up=False, segs=9)
        m.lathe([(0, .0545), (.0032, .054), (.0036, .05)], speckle(["c8c0b4", "8a8478"], 8, 6), node=n, segs=6, cls="metal")


@item("Patch kit")
def patch_kit(m):
    out = patch("tire_patch_kit", [(16, 119), (118, 113), (120, 121), (20, 126)], 60, 8)
    inner = patch("tire_patch_kit", [(10, 62), (103, 50), (120, 109), (20, 115)], 64, 42)
    lid_in = patch("tire_patch_kit", [(8, 17), (101, 5), (101, 47), (8, 55)], 60, 38)
    box = rrect(.11, .072, .011, 3)
    m.prism(box, .024, inner, mirror(out[1:, 4:24], 6, 2), speckle(["4a4038", "5a4a3a", "6a4226"], 16, 12), axis="y", at=(0, .012, 0), wrap=True)
    m.tube([(x, .025, z) for x, z in box], .002, out[:4, :24].transpose(1, 0, 2).copy(), sides=4, closed=True, cls="metal")
    m.turned("tire_patch_kit", (100, 56), (80, 106), [(5.5, 0), (5.5, .16), (4, .2), (8, .26), (8.5, .8), (9.5, 1)], .052, y0=-.026, squash=.55, r_scale=.75, back="mirror", rot=rx(-90) @ rz(-16), at=(.026, .0295, .002), segs=8)
    m.box((.043, .0265, .018), (.018, .004, .022), box_patch("tire_patch_kit", 98, 86, 116, 106, 12, 12), bevel=.0005)
    pt = patch("tire_patch_kit", [(48, 76), (77, 85), (66, 110), (33, 102)], 26, 26)
    m.box((-.034, .0258, .012), (.028, .002, .026), pt, rot=ry(14), bevel=.0004)
    m.node("lid", (0, .0255, -.036))
    m.prism(box, .012, mirror(lid_in, 1, 1)[::-1].copy(), mirror(out[:, 4:24], 6), lid_in, axis="y", at=(0, .006, .036), wrap=True, bevel=.003, node="lid")
    m.node("patch", (-.02, .0285, -.002))
    m.box((0, 0, 0), (.032, .0022, .03), pt, node="patch", rot=ry(-8), bevel=.0004)


@item("Jumper cables")
def jumper_cables(m):
    red = mirror(patch("jumper_cables", [(20, 14), (40, 6), (42, 11), (23, 19)], 14, 10, 1), 1, 1)
    blk = patch("jumper_cables", [(24, 50), (34, 26), (39, 29), (29, 54)], 10, 14)
    for i in range(6):
        n = 14
        rr = .042 + .0085*(i % 3)
        P = [((rr*1.15)*math.cos(math.tau*k/n), -.058 + rr*.86*math.sin(math.tau*k/n), -.012 + .013*(i // 2) + .004*math.sin(k*1.7+i)) for k in range(n)]
        m.tube(P, .0062, red if i in (0, 3, 4) else blk, sides=5, closed=True)
    m.box((0, -.013, .0), (.018, .03, .046), box_patch("jumper_cables", 63, 4, 75, 34, 10, 20), bevel=.004)
    copper = patch("jumper_cables", [(29, 90), (45, 82), (56, 108), (42, 114)], 18, 26)
    for k, (x, hand, wire) in enumerate((( -.035, [(7, 66), (24, 60), (34, 90), (24, 98)], red), (.035, [(116, 66), (100, 74), (94, 96), (104, 100)], blk))):
        n = m.node(f"c{k}", (x, 0, 0))
        sg = -1 if k == 0 else 1
        grip = patch("jumper_cables", hand, 16, 34)[::-1].copy()
        m.tube([(sg*.022, -.06, .02), (sg*.02, -.035, .02), (sg*.006, -.014, .008), (0, .004, 0)], .0066, wire, sides=5, node=n)
        # Two handles sprung apart at the bottom, copper jaws above.
        big = lambda ps: [(x*1.55, y*1.12) for x, y in ps]
        m.prism(big([(-.013, -.004), (-.003, -.004), (.003, .055), (.002, .066), (-.008, .066), (-.011, .05)]), .028, grip, axis="z", bevel=.003, node=n)
        m.prism(big([(-.008, .06), (.002, .06), (.0035, .072), (.0015, .08), (.0035, .088), (.001, .096), (.002, .108), (-.004, .112), (-.009, .098)]), .023, copper, axis="z", bevel=.0025, node=n, cls="metal")
        m.lathe([(0, .0155), (.006, .0155), (.006, -.0155), (0, -.0155)], speckle(["d8a070", "9a6034"], 6, 6), segs=6, rot=rx(90), at=(.0045, .069, 0), node=n, cls="metal")
        j = m.node(f"jaw{k}", (.0045, .069, 0), n)
        m.prism(big([(.010, -.066), (.0, -.066), (-.002, -.01), (0, .003), (.007, .003), (.009, -.012)]), .028, grip, axis="z", bevel=.003, node=j)
        m.prism(big([(.0068, -.002), (-.001, -.002), (-.0005, .01), (.0015, .018), (-.0005, .026), (.002, .034), (.0, .046), (.005, .05), (.0085, .036)]), .023, copper, axis="z", bevel=.0025, node=j, cls="metal")


@item("Lantern")
def lantern(m):
    N = "campinglanterne"
    s = .19/105
    t = lambda y: (y-26)/105
    m.turned(N, (31, 26), (31, 131), [(8, t(27)), (10.5, t(29)), (10.5, t(33)), (18, t(36)), (28, t(45)), (29.5, t(48)), (29.5, t(52)), (25, t(54))], .19, segs=10, back="mirror")
    m.disc(.019, .1885, box_patch(N, 24, 26, 42, 32, 12, 12), segs=10)
    glass = box_patch(N, 22, 57, 50, 90, 30, 34)
    m.lathe([(24*s, (131-54)*s), (28.5*s, (131-66)*s), (28.5*s, (131-80)*s), (25.5*s, (131-94)*s)], mirror(glass, 3), segs=10, cls="glow")
    m.turned(N, (31, 26), (31, 131), [(26, t(93)), (27, t(95)), (24, t(98)), (25.5, t(101)), (28, t(112)), (28, t(119)), (30.5, t(121)), (30.5, t(128)), (28, t(131))], .19, segs=10, back="edge")
    m.disc(28*s, 0, speckle(["1e2a26", "141c1a"], 10, 10), up=False, segs=10)
    bar = box_patch(N, 52, 58, 55, 90, 4, 32)
    for k in range(5):
        a = math.tau*k/5 + .3
        P = [((h+1.2)*s*math.sin(a), (131-y)*s, (h+1.2)*s*math.cos(a)) for h, y in ((24, 53), (28.5, 66), (28.5, 80), (25.5, 95))]
        m.tube(P, .0027, bar, sides=4)
    m.lathe([(0, .012), (.014, .012), (.0155, .009), (.0155, 0)], mirror(box_patch(N, 33, 104, 50, 120, 14, 14), 2), segs=9, rot=rx(90), at=(.014, (131-112)*s, .047))
    m.disc(.0138, .0122, box_patch(N, 34, 103, 50, 120, 16, 16), segs=9, rot=rx(90), at=(.014, (131-112)*s, .047))
    m.node("handle", (0, (131-50)*s, 0))
    gp = box_patch(N, 57, 12, 61, 38, 5, 26)
    m.tube([(-.057, .0, 0), (-.057, .056, 0), (-.041, .08, 0), (.041, .083, 0), (.057, .058, 0), (.057, 0, 0)], .0038, gp, sides=4, node="handle")
    for x in (-.056, .056):
        m.lathe([(0, .005), (.0055, .004), (.0055, -.004), (0, -.005)], box_patch(N, 0, 40, 5, 47, 6, 6), segs=6, rot=rz(90), at=(x, (131-50)*s, 0))


@item("Radio")
def radio(m):
    front = box_patch(RAD, 54, 172, 394, 373, 104, 62)
    edge = box_patch(RAD, 96, 178, 356, 194, 64, 8)
    m.prism(rrect(.21, .124, .011, 3), .068, front, mirror(edge, 4), speckle(["4a463a", "565042", "3a362c", "6a4a30"], 48, 30, 3), at=(0, .07, 0), wrap=True, bevel=.004)
    m.box((.0555, .0935, .0342), (.071, .032, .002), box_patch(RAD, 258, 222, 372, 266, 40, 16), bevel=0, cls="glow")
    for y in (.0,):
        for i in range(6):
            m.box((-.0425, .108-i*.0135, .0352), (.096, .0042, .0036), box_patch(RAD, 78, 224, 236, 230, 40, 3), bevel=.0008)
    m.node("knob", (.0565, .046, .034))
    m.lathe([(.0148, .016), (.0172, .013), (.0172, 0)], mirror(box_patch(RAD, 300, 290, 352, 330, 16, 12), 2), segs=9, rot=rx(90), node="knob")
    m.disc(.0148, .016, box_patch(RAD, 302, 288, 350, 338, 16, 16), segs=9, rot=rx(90), node="knob")
    m.box((0, .0095, .0168), (.0022, .012, .001), DARK(), node="knob", bevel=0)
    m.node("antenna", (-.058, .133, -.012))
    m.tube([(0, 0, 0), (.066, .034, 0), (.137, .07, 0)], .0036, patch(RAD, [(130, 168), (345, 58), (350, 66), (135, 176)], 48, 5, 1), sides=5, taper=[1, .75, .5], node="antenna", cls="metal")
    m.lathe([(0, .006), (.0046, .003), (.0046, -.003), (0, -.006)], speckle(["7a7060", "a09480"], 6, 6), segs=6, at=(.14, .0715, 0), node="antenna", cls="metal")
    m.box((-.058, .1335, -.012), (.022, .007, .014), edge, bevel=.002)
    for x in (-.08, .08):
        m.box((x, .004, 0), (.017, .01, .05), speckle(["26221c", "1a1713"], 8, 8), bevel=.002)
    # The strap of a radio that is carried.
    m.tube([(-.104, .10, 0), (-.113, .13, .004), (-.08, .16, .008), (0, .168, .01), (.08, .16, .008), (.113, .13, .004), (.104, .10, 0)], .0085, patch("gear_hand_crank_radio", [(3, 62), (9, 60), (11, 88), (4, 86)], 8, 20), sides=4, flat=.25)


# ------------------------------------------------------- kitchen and comfort
@item("Wool socks")
def wool_socks(m):
    s = .215/120
    one = [(0, 0), (99, 0), (97, 30), (86, 48), (84, 72), (62, 102), (40, 101), (30, 96), (0, 98)]
    m.relief("wool_socks", s, (56, 60), .024, edge=.3, soft=22, clip=one, at=(0, 0, .014), grid=12)
    # Its pair, half behind it.
    m.relief("wool_socks", s, (56, 60), .024, edge=.3, soft=22, clip=one, at=(.024, -.016, -.03), grid=12, rot=rz(-7))


@item("Cutting board")
def cutting_board(m):
    s = .3/132
    board = kit.sprite("skaerebraet").copy()
    # The board is clean under the opener: cover it with its own planks.
    clean = board.copy()
    strip = board[24:132, 3:13, :3]
    for x in range(16, 72):
        q = (x-16) % 20
        clean[24:126, x, :3] = strip[:102, q if q < 10 else 19-q]
    m.relief("", s, (43.5, 66), .0085, edge=.8, soft=4, img=clean, grid=26, inset=2)
    red = lambda q: patch("skaerebraet", q, 10, 56)
    M = lambda x, y: ((x-43.5)*s, (66-y)*s)
    for q, a, b in (([(38, 54), (46, 58), (24, 118), (14, 112)], (43, 57), (20, 112)), ([(52, 58), (60, 62), (41, 122), (31, 118)], (56, 61), (37, 118))):
        (x0, y0), (x1, y1) = M(*a), M(*b)
        ln = math.hypot(x1-x0, y1-y0)
        m.box(((x0+x1)/2, (y0+y1)/2, .0125), (.0205, ln, .009), red(q), rot=rz(math.degrees(math.atan2(x0-x1, y0-y1))*-1), bevel=.003)
    m.relief("skaerebraet", s, (43.5, 66), .003, edge=.8, clip=[(40, 48), (46, 28), (58, 24), (72, 22), (76, 34), (72, 54), (58, 60)], at=(0, 0, .0125), grid=20, tol=1.5, cls="metal")
    m.box((.0, (66-78)*s, .0165), (.112, .025, .0035), patch("skaerebraet", [(20, 64), (68, 78), (65, 91), (17, 76)], 50, 12), rot=rz(-15), bevel=.001)


@item("Enamel mug")
def enamel_mug(m):
    N = "emaljekrus"
    s = .1/104
    body = box_patch(N, 11, 50, 99, 119, 88, 64)
    th = (np.arange(120)+.5)/120*math.tau - math.pi
    q = np.where(np.cos(th) >= 0, np.sin(th), np.sign(np.sin(th))*(.45+.55*np.abs(np.sin(th))))
    wrap = body[:, np.clip(((q*.97+1)/2*88).astype(int), 0, 87)]
    m.lathe([(47*s, 96*s), (46*s, 90*s), (45.5*s, 14*s), (44*s, 5*s), (40*s, 0)], wrap, segs=12, vs=[0, .06, .84, .93, 1])
    m.tube([(48.5*s*math.sin(t), 97*s, 48.5*s*math.cos(t)) for t in np.arange(12)*math.tau/12], .0034, box_patch(N, 20, 44, 88, 47, 40, 5, 1), sides=5, closed=True)
    cream = patch(N, [(20, 14), (90, 12), (86, 32), (24, 34)], 48, 24)
    m.lathe([(43.5*s, 5*s), (44.5*s, 97*s)], mirror(cream, 2), segs=12)
    m.disc(43.5*s, 5*s, cream, segs=12)
    m.disc(40*s, 0, speckle(["2f5a4c", "254a3e", "6a3a1e"], 12, 12), up=False, segs=12)
    m.node("water", (0, 78*s, 0))
    m.disc(44.3*s, 0, speckle(["6a8a92", "7c9aa2", "5a7a84"], 14, 14, 2), segs=12, node="water")
    m.tube([(.044, .083, 0), (.062, .084, 0), (.074, .074, 0), (.077, .056, 0), (.071, .036, 0), (.058, .025, 0), (.043, .024, 0)], .0066, box_patch(N, 122, 50, 130, 78, 8, 22), sides=6, flat=.8)


def bottle(m, sp):
    prof = [(5, .115), (6, .14), (9, .175), (15, .25), (17.5, .31), (17.5, .36), (16.5, .37), (16.5, .50), (17.8, .52), (17.8, .62), (16.8, .64), (17.8, .66), (17.8, .92), (14, .98), (11, 1)]
    m.turned(sp, (19.5, 0), (19.5, 107), prof, .27, back="edge", segs=10, fill=.86, w=64)
    m.disc(.028, 0, speckle(["2a3a48", "1c2832"], 10, 10), up=False)
    m.node("cap", (0, .2425, 0))
    m.turned(sp, (19.5, 0), (19.5, 107), [(8, .02), (8.5, .035), (8.5, .115)], .27, y0=-.2425, back="mirror", segs=9, node="cap", fill=.85)
    m.disc(.0202, .022, box_patch(sp, 12, 4, 27, 10, 10, 8), node="cap", segs=9)
    m.disc(.0126, .001, DARK(), segs=8, at=(0, .239, 0))


@item("Water bottle")
def water_bottle(m): bottle(m, "water_bottle_full")


@item("Empty bottle")
def empty_bottle(m): bottle(m, "water_bottle_empty")


@item("Dog food")
def dog_food(m):
    N = "hundefoder"
    front = patch(N, [(7, 32), (61, 39), (57, 118), (3, 109)], 58, 80)
    side = patch(N, [(63, 38), (75, 20), (81, 104), (59, 118)], 26, 80)
    shoulder = patch(N, [(20, 14), (74, 15), (61, 38), (7, 31)], 58, 24)
    plain = patch(N, [(44, 64), (60, 68), (58, 90), (46, 87)], 15, 22)
    m.frustum((0, .09, 0), (.17, .085), (.158, .08), .18, front, {"back": mirror(side[:, :22], 2, 1), "left": side, "right": side, "top": plain, "bottom": plain}, bevel=.006)
    m.frustum((0, .2, 0), (.157, .078), (.14, .02), .042, shoulder, {"left": side[:24], "right": side[:24], "back": shoulder}, bevel=0)
    roll = patch(N, [(20, 1), (74, 4), (74, 13), (18, 11)], 56, 10)
    m.node("top", (0, .22, 0))
    m.box((0, .008, .004), (.142, .022, .026), roll, bevel=.004, node="top")


@item("Emergency blanket")
def blanket(m):
    N = "noedtaeppe"
    top = patch(N, [(31, 10), (106, 24), (92, 62), (15, 45)], 78, 44)
    side = patch(N, [(15, 46), (90, 63), (90, 69), (15, 55)], 78, 10)
    end = patch(N, [(93, 60), (106, 26), (107, 32), (92, 69)], 40, 10)
    m.box((0, .017, 0), (.15, .028, .095), side, {"top": top, "left": end, "right": end, "back": side}, bevel=.004)
    film = patch(N, [(4, 60), (22, 8), (28, 9), (12, 60)], 6, 40)
    sheet = mirror(film, 12, 1)
    m.prism([(x*(1+.03*math.sin(i*2.1)), y*(1+.04*math.cos(i*1.7))) for i, (x, y) in enumerate(rrect(.182, .126, .006, 3))], .003, sheet, film, sheet, axis="y", at=(0, .0015, 0))
    # Opened: a crackling gold sheet, hidden until item_anims unfolds it.
    m.node("sheet", (0, .03, 0))
    n = 6
    r = np.random.default_rng(3)
    Z = r.uniform(-.012, .012, (n+1, n+1))
    gold = patch(N, [(34, 14), (92, 24), (80, 54), (22, 42)], 64, 40)
    f = []
    for i in range(n):
        for j in range(n):
            p = lambda a, b: ((a/n-.5)*.46, (b/n)*.34, Z[a, b])
            uv = lambda a, b: (a/n, 1-b/n)
            for tri in (((i, j), (i+1, j), (i+1, j+1)), ((i, j), (i+1, j+1), (i, j+1))):
                f.append(([p(*q) for q in tri], [uv(*q) for q in tri]))
    m.add(f, gold, node="sheet", cls="metal")


@item("Sardines")
def sardines(m):
    N = "sardiner"
    front = patch(N, [(41, 58), (117, 27), (117, 54), (41, 84)], 80, 26)
    plain = patch(N, [(8, 44), (36, 57), (36, 82), (8, 70)], 28, 26)
    box = rrect(.112, .066, .017, 3)
    n = len(box)
    # wrap: polygon runs right-back-left-front; the fish sits on the front.
    per = np.concatenate([mirror(plain, 3), front, mirror(plain, 1)], 1)
    fish = patch("sardine_tin", [(10, 44), (62, 30), (100, 58), (40, 84)], 70, 40)
    m.prism(box, .028, speckle(["8a7a5a", "6a5a40"], 24, 16), mirror(plain, 6), speckle(["6a5a50", "54463e"], 24, 16), axis="y", at=(0, .014, 0), wrap=True)
    m.add([([(-.042, .003, .0333), (.042, .003, .0333), (.042, .0255, .0333), (-.042, .0255, .0333)], [(0, 1), (1, 1), (1, 0), (0, 0)])], front)
    for y in (.0015, .027):
        m.tube([(x, y, z) for x, z in box], .0022, patch(N, [(3, 36), (38, 56), (38, 60), (3, 40)], 24, 4, 1), sides=4, closed=True, cls="metal")
    m.prism(rrect(.1, .054, .013, 3), .002, fish, axis="y", at=(0, .0285, 0))
    m.node("lid", (-.052, .03, 0))
    top = patch(N, [(3, 32), (77, 2), (117, 22), (39, 54)], 84, 48)
    m.prism(box, .0018, top, plain, speckle(["b0a088", "9a8a72"], 24, 16), axis="y", at=(.052, .0005, 0), node="lid", cls="metal")
    m.tube([(.018+.0125*math.cos(t), .0035, .0085*math.sin(t)) for t in np.arange(8)*math.tau/8], .0018, speckle(["b8a890", "8a7a66"], 6, 6), sides=4, closed=True, node="lid", cls="metal")


def jar(m, sp, cx, prof, lidprof, H, scale, lid_top, content, back_from=.66):
    m.turned(sp, (cx, 0), (cx, H), prof, scale, back="edge", segs=11, fill=.9, back_from=back_from)
    s = scale/H
    m.disc(prof[-1][0]*s, scale*(1-prof[-1][1]), speckle(content, 10, 10), up=False, segs=11)
    y = scale*(1-prof[0][1])
    m.disc(prof[0][0]*s, y, speckle(content, 14, 14, 6), segs=11)
    m.node("lid", (0, y, 0))
    m.turned(sp, (cx, 0), (cx, H), lidprof, scale, y0=-y, back="mirror", segs=11, node="lid", cls="metal")
    m.disc(lidprof[0][0]*s, scale*(1-lidprof[0][1])-y, lid_top, segs=11, node="lid", cls="metal")


@item("Jam")
def jam(m):
    jar(m, "syltetoej", 43, [(36, .27), (37, .32), (42.5, .38), (43, .45), (43, .86), (40, .95), (35, 1)], [(38, .16), (41, .175), (41, .27), (40, .29)], 119, .128,
        box_patch("syltetoej", 9, 2, 80, 22, 28, 28), ["6a1210", "8a1a14", "3c0a0a"], .9)


@item("Peaches")
def peaches(m):
    jar(m, "peaches_jar", 39.5, [(31, .235), (32, .28), (37, .34), (39, .40), (39, .88), (36, .96), (31, 1)], [(31, .10), (34, .115), (34, .215), (31, .235)], 118, .15,
        box_patch("peaches_jar", 8, 1, 72, 13, 28, 28), ["d8761a", "f0982a", "a84414"])


@item("Field ration")
def field_ration(m):
    N = "feltration"
    front = patch(N, [(24, 43), (117, 23), (117, 49), (21, 71)], 92, 30)
    top = patch(N, [(3, 20), (94, 1), (118, 21), (25, 41)], 92, 26)
    end = patch(N, [(2, 22), (23, 43), (20, 71), (2, 52)], 26, 30)
    m.box((0, .025, 0), (.155, .05, .062), front, {"top": top, "left": end, "right": end[:, ::-1].copy(), "back": front[:, ::-1].copy(), "bottom": top}, bevel=.005)
    # The folded paper ends stand off a little.
    for sg in (-1, 1):
        m.add([([(sg*.0785, .046, .024), (sg*.0785, .046, -.024), (sg*.084, .022, 0)][::sg], [(0, 0), (1, 0), (.5, .6)][::sg])], end)
        m.add([([(sg*.0785, .046, -.024), (sg*.0785, .046, .024), (sg*.084, .022, 0)][::sg], [(0, 0), (1, 0), (.5, .6)][::sg])], end)


@item("Canned food")
def canned_food(m):
    # Seen from above in the sprite, so the wall is read at the front of the tin.
    s = .072/270
    wall = box_patch(CAN, 96, 236, 352, 350, 64, 30)
    th = (np.arange(88)+.5)/88*math.tau - math.pi
    lab = np.where(np.cos(th) >= 0, np.sin(th)*.93, np.sign(np.sin(th))*(.72+.24*np.abs(np.sin(th))))
    img = wall[:, np.clip(((lab+1)/2*64).astype(int), 0, 63)]
    m.lathe([(.0405, .05), (.0405, .005)], img, segs=12)
    rim = box_patch(CAN, 180, 362, 270, 373, 30, 5)
    for y0, y1 in ((.055, .049), (.006, .0)):
        m.lathe([(.0405, y0), (.0432, y0-.0012), (.0432, y1+.0012), (.0405, y1)], mirror(rim, 2), segs=12, cls="metal")
    m.disc(.0405, 0, box_patch(CAN, 96, 148, 356, 222, 28, 28), up=False, segs=12)
    m.disc(.0405, .0505, speckle(["8a3a1a", "a8522a", "6a2812", "c07a3a"], 18, 18, 9, [.4, .25, .2, .15]), segs=12)
    m.node("lid", (0, .0535, -.0395))
    top = box_patch(CAN, 96, 148, 356, 222, 40, 40)
    m.disc(.0405, .0006, top, segs=12, at=(0, 0, .0395), node="lid", cls="metal")
    m.disc(.0405, .0, speckle(["c0b494", "a89a7a"], 18, 18), segs=12, at=(0, 0, .0395), node="lid", up=False, cls="metal")


@item("Pot")
def pot(m):
    wall = box_patch(PO, 135, 222, 505, 372, 92, 36)
    th = (np.arange(120)+.5)/120*math.tau - math.pi
    q = np.sin(th)*.95
    m.lathe([(.1, .095), (.0985, .02), (.094, .006), (.084, 0)], wall[:, np.clip(((q+1)/2*70).astype(int), 0, 91)], segs=12, vs=[0, .8, .93, 1])
    rim = patch(PO, [(150, 185), (330, 216), (330, 224), (150, 193)], 50, 5, 1)
    m.tube([(.101*math.sin(t), .096, .101*math.cos(t)) for t in np.arange(12)*math.tau/12], .0036, rim, sides=5, closed=True)
    ins = box_patch(PO, 170, 90, 470, 190, 40, 24)
    m.lathe([(.092, .006), (.097, .096)], mirror(ins, 2), segs=12)
    m.disc(.092, .006, speckle(["12161e", "1a202c", "0c0f16"], 16, 16), segs=12)
    m.disc(.084, 0, speckle(["15181f", "3a2416", "20262e"], 16, 16), up=False, segs=12)
    m.node("soup", (0, .062, 0))
    m.disc(.0955, 0, speckle(["8a4a20", "a8642c", "6a3414", "c89040"], 24, 24, 5, [.5, .25, .15, .1]), segs=12, node="soup")
    grip = patch(PO, [(560, 160), (740, 100), (752, 140), (570, 195)], 40, 9, 1)
    m.tube([(.097, .078, 0), (.13, .084, 0), (.19, .098, 0), (.235, .106, 0)], .0125, grip, sides=6, flat=.42, taper=[1, .85, .9, 1.15])
    m.tube([(.235+.011*math.cos(t), .1065, .011*math.sin(t)) for t in np.arange(8)*math.tau/8], .0042, grip, sides=4, closed=True)
    for z in (-.012, .012):
        m.lathe([(0, .003), (.004, .002), (.0045, 0)], speckle(["b08a50", "7a5a30"], 6, 6), segs=6, rot=rz(-90), at=(.1, .06, z), cls="metal")
    m.box((.1005, .064, 0), (.005, .028, .044), patch(PO, [(450, 232), (515, 210), (520, 262), (452, 288)], 18, 14), bevel=.0015)


@item("Bucket")
def bucket(m):
    # The painted bail hangs across the front: take the zinc above it, the
    # ring under the rim and the foot, and leave the bail to the real one.
    q = np.abs(np.sin((np.arange(120)+.5)/120*math.tau - math.pi))
    look = lambda part: part[:, np.clip((q*(part.shape[1]-1)).astype(int), 0, part.shape[1]-1)]
    zinc = patch(BUC, [(232, 226), (326, 222), (316, 268), (232, 300)], 40, 40)
    img = np.concatenate([look(patch(BUC, [(232, 176), (342, 166), (332, 212), (232, 222)], 40, 18)), look(np.clip(zinc*1.3, 0, 255).astype(np.uint8)), look(patch(BUC, [(232, 352), (318, 342), (312, 374), (232, 392)], 40, 12))], 0)
    m.lathe([(.138, .26), (.128, .19), (.131, .186), (.126, .178), (.103, .022), (.107, .018), (.104, 0)], img, segs=12, vs=[0, .22, .24, .27, .88, .9, 1])
    m.tube([(.14*math.sin(t), .262, .14*math.cos(t)) for t in np.arange(12)*math.tau/12], .0052, patch(BUC, [(110, 148), (230, 162), (230, 170), (110, 156)], 40, 6, 1), sides=5, closed=True, cls="metal")
    ins = box_patch(BUC, 120, 104, 330, 150, 48, 24)
    m.lathe([(.1, .012), (.134, .262)], mirror(ins, 2), segs=12)
    m.disc(.1, .012, speckle(["2a2e2c", "202422"], 16, 16), segs=12)
    m.disc(.104, 0, speckle(["4a4c46", "5a5c54", "5a3a22"], 16, 16), up=False, segs=12)
    m.node("water", (0, .17, 0))
    m.disc(.121, 0, speckle(["4a6a78", "5a7c8a", "3c5a68"], 24, 24, 5), segs=12, node="water")
    wire = speckle(["8a8478", "6a6458", "7a4a2a"], 6, 10)
    m.node("bail", (0, .236, 0))
    m.tube([(.15*math.cos(math.pi*k/10), .135*math.sin(math.pi*k/10), 0) for k in range(11)], .0036, wire, sides=4, node="bail", cls="metal")
    for sg in (-1, 1):
        m.box((sg*.141, .236, 0), (.012, .03, .026), patch(BUC, [(346, 152), (362, 152), (362, 180), (346, 180)], 8, 12), bevel=.003, cls="metal")


@item("Water bladder")
def bladder(m):
    s = .3/120
    m.relief("collapsible_water_bladder", s, (52, 122), .046, edge=.25, soft=32, clip=[(0, 22), (56, 22), (90, 30), (107, 40), (107, 128), (0, 128)], grid=12)
    m.turned("collapsible_water_bladder", (72, 0), (66, 26), [(14, .04), (15, .1), (15, .7), (11, .74), (11, 1)], .066, y0=0, r_scale=.8, back="mirror", rot=rz(-10), at=(.036, .232, 0), segs=9)
    m.disc(.028, .0635, box_patch("collapsible_water_bladder", 60, 1, 84, 5, 10, 8), rot=rz(-10), at=(.036, .232, 0), segs=9)


@item("Tool roll")
def tool_roll(m):
    N = "vaerktoejsrulle"
    R = rz(-90)
    m.turned(N, (131, 29), (1, 29), [(22, .0), (26, .02), (26, .98), (22, 1)], .3, y0=-.15, back="mirror", rot=R, segs=9, side=-1)
    end = box_patch(N, 113, 12, 130, 50, 16, 16)
    for up in (True, False):
        m.disc(.0508, .15 if up else -.15, end, up=up, rot=R, segs=9)
    for px in (27, 102):
        x = .3*(px/132 - .5)
        m.turned(N, (px+6, 29), (px-6, 29), [(26, 0), (26, 1)], .0275, y0=-.0137, r_scale=1.06, back="mirror", rot=R, at=(x, 0, 0), segs=9, side=-1)
        for d in (.0137, -.0137):
            m.disc(.0634, d, speckle(["4a2a16", "3a2010"], 8, 8), up=d > 0, inner=.057, rot=R, at=(x, 0, 0), segs=9)


@item("Jack handle")
def jack_handle(m):
    N = "jack_handle"
    st = patch(N, [(56, 60), (66, 58), (74, 84), (64, 88)], 8, 24)
    m.tube([(0, 0, 0), (0, .035, 0), (0, .1, -.002), (0, .13, -.02), (0, .15, -.1), (0, .165, -.125), (0, .3, -.13)], .0095, st, sides=6, cls="metal")
    m.turned(N, (127, 8), (78, 20), [(8, 0), (10, .05), (10, .95), (8, 1)], .13, y0=-.13, r_scale=.72, back="mirror", segs=8)
    m.disc(.0155, -.13, DARK(), up=False, segs=8)
    soc = patch(N, [(12, 92), (34, 82), (40, 102), (20, 114)], 20, 20)
    m.lathe([(.015, .04), (.0195, .036), (.0195, 0), (.014, -.004)], mirror(soc, 6), segs=6, at=(0, .3, -.13), cls="metal")
    m.disc(.015, .04, DARK(), segs=6, at=(0, .3, -.13))


if __name__ == "__main__":
    tot = 0
    for name, fn in ITEMS.items():
        if ONLY and name not in ONLY:
            continue
        m = Item(name)
        fn(m)
        tot += m.write(os.path.join(OUT, name.lower().replace(" ", "_") + ".glb"))
    print("total", tot)
