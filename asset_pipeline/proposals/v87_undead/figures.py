"""The 14 undead and the 4 new passengers, measured by hand on the sheets in
raw/ (sheet pixels, same names as in ../v79_cast/figures.py). The face line
("prof") is read from the side drawing by profile(); only the rows that matter
are written down here."""
import os
import numpy as np
from PIL import Image
from scipy import ndimage

HERE = os.path.dirname(os.path.abspath(__file__))

F = {
"undertaker": dict(h=1.88, ap=173, cx=328.5, pairs=[(53,651),(82,680),(104,702)], W=[(34,27),(54,27),(74,24),(92,19),(102,11)],
    nose=(648,660,365.5,665), back=285, crown=12, neck=(17,298,334), base=117, hip=55, ear=(297,320,651,675,13), pointed=True,
    hair=dict(open=[(21,0,341),(24,12,330),(28,21,324),(36,24,325),(46,25.5,325),(56,26,316),(72,26,300),(90,22,300)], top=10, low=(90,92,97)),
    collar=[dict(top=(118,110,103), bot=(150,132,116), wt=21, wb=36, yt=(336,296), yb=(350,290), gap=.36, tex=("B",966,1004,106,114))],
    tails=dict(rows=(238,384), open=52, flare=1.32)),
"parka": dict(h=1.68, ap=170, cx=325, pairs=[(55,652),(82,678),(98,697)], W=[(40,20),(56,23.5),(72,22.5),(86,18),(96,10)],
    nose=(649,661,357,666), back=274, crown=24, neck=(18,288,329), base=118, hip=52, coat=330, legtop=54,
    hair=dict(open=[(32,0,338),(36,12,333),(44,20,329),(56,23.5,326),(70,24,322),(86,20,318),(100,17,316)], top=22, low=(108,108,108), hw=34, hb=272),
    hood=dict(open=[(25,0,351),(30,10,344),(37,21,330),(48,29,317),(62,36,310),(80,42,305),(92,40,306),(106,27,314)], top=8, low=(116,112,108)),
    braids=[("front",26,29,104,205)], braid_y=322),
"scrubs": dict(h=1.66, ap=184, cx=327.5, pairs=[(56,654),(83,681),(101,700)], W=[(38,24),(56,26.5),(70,25.5),(86,20),(99,11)],
    nose=(652,664,357,669), back=280, crown=16, neck=(16.5,296,327), base=122, hip=50, hem=280, ear=(300,314,656,677,4),
    hair=dict(open=[(28,0,349),(36,12,338),(43,22,328),(52,26,324),(62,26.5,318),(72,26.5,299),(84,23,298)], top=13, low=(87,88,93))),
"tourist": dict(h=1.74, ap=188, cx=319.5, pairs=[(60,653),(86,679),(112,706)], W=[(38,30),(60,33),(80,33),(98,31),(110,22)],
    nose=(650,659,340,667), back=256, crown=23, neck=(29,256,326), base=126, hip=84, hem=317, dome=60, ear=(275,291,656,680,7),
    hair=dict(bald=True, open=[(29,21,300),(40,28,293),(52,32,294),(62,33,291),(72,33,274),(88,32,272)], top=(29,27,52), low=(94,95,99)),
    collar=[dict(top=(120,112,104), bot=(146,131,118), wt=31, wb=46, yt=(330,252), yb=(338,244), gap=.38, tex=("B",958,1036,105,117))]),
"student": dict(h=1.78, ap=176, cx=324, pairs=[(52,651),(77,676),(98,697)], W=[(38,25.5),(52,26.5),(66,25.5),(82,20.5),(95,12)],
    nose=(649,660,358,665), back=281, crown=14, neck=(18,297,331), base=118, hip=49, hem=284, ear=(300,316,655,674,8),
    hair=dict(open=[(28,0,345),(30,16,332),(36,23,326),(44,26,322),(54,26.5,318),(62,26.5,299),(78,25,297)], top=10, low=(82,83,90))),
"attendant": dict(h=1.78, ap=182, cx=324, pairs=[(49,642),(79,672),(99,693)], W=[(36,27),(50,28),(66,27),(84,22),(97,13)],
    nose=(641,652,358,657), back=278, crown=16, neck=(19,290,328), base=112, hip=57, ear=(295,311,646,668,8),
    cap=dict(top=7, low=(32,42,61), hw=36, hb=266, hf=343, tip=(367,623), root=(336,630)),
    hair=dict(nape=True, open=[(40,27,325),(50,28,321),(58,28,312),(66,28,295),(80,25,294)], top=(40,40,40), low=(83,84,90)),
    collar=[dict(top=(114,105,98), bot=(134,121,112), wt=20, wb=38, yt=(330,288), yb=(343,283), gap=.40, tex=("B",968,1012,101,111))]),
"fisherman": dict(h=1.80, ap=184, cx=329, pairs=[(51,644),(79,674),(121,718)], W=[(40,29),(52,31),(75,31),(95,31),(110,27),(119,16)],
    nose=(641,651,370,656), back=287, crown=14, neck=(27,286,348), base=130, hip=86, beard=(4,15), ear=(308,324,652,674,6),
    cap=dict(top=6, low=(35,52,70), hw=40.5, hb=280, hf=364),
    hair=dict(open=[(48,29,326),(58,30,320),(66,31,307),(80,31,303),(88,31,306)], top=(48,46,50), low=(88,88,92))),
"office": dict(h=1.80, ap=174, cx=328, pairs=[(55,653),(83,682),(104,702)], W=[(38,29.5),(55,29.5),(70,26.5),(88,22),(101,13)],
    nose=(650,663,364,668), back=282, crown=18, neck=(18,298,333), base=116, dome=54, hip=50, hem=284, ear=(303,319,656,679,6),
    hair=dict(bald=True, open=[(30,27,318),(42,29,322),(54,29,319),(62,29,302),(78,27,300)], top=(30,27,50), low=(88,88,93)),
    collar=[dict(top=(118,110,104), bot=(146,128,116), wt=20, wb=33, yt=(333,297), yb=(346,289), gap=.36, tex=("B",968,1008,106,114))]),
"bluetop": dict(h=1.66, ap=165, cx=330, pairs=[(56,654),(86,683),(103,701)], W=[(38,21),(57,23.5),(72,22.5),(88,18),(101,10)],
    nose=(654,664,372,670), back=296, crown=24, neck=(15.5,309,345), base=121, hip=49, hem=277,
    hair=dict(open=[(29,0,361),(35,6,356),(42,13,352),(50,21,346),(60,23.5,340),(74,23.5,332),(92,22,326),(112,19,322)], top=20, rag=6, low=(112,113,116))),
"plaid": dict(h=1.70, ap=182, cx=324.5, pairs=[(56,653),(83,681),(108,708)], W=[(38,23),(56,26),(75,26),(92,23),(106,14)],
    nose=(652,660,357,667), back=272, crown=20, neck=(23,276,326), base=120, hip=70, hem=292,
    hair=dict(open=[(28,0,340),(33,9,333),(41,18,326),(50,24,321),(62,26,318),(76,26,312),(94,24,306)], top=17, low=(97,98,102)),
    collar=[dict(top=(124,114,107), bot=(146,130,118), wt=24, wb=40, yt=(328,272), yb=(340,264), gap=.52, tex=("B",960,1018,109,114))]),
"oldtimer": dict(h=1.72, ap=158, cx=327, pairs=[(55,650),(84,678),(113,707)], W=[(38,28),(54,28.5),(72,27),(95,25),(110,15)],
    nose=(649,658,357,662), back=279, crown=20, neck=(20,293,330), dome=54, beard=(3,12), base=121, hip=48, hem=281, ear=(298,313,658,677,6),
    hair=dict(bald=True, open=[(43,28,313),(52,28.5,311),(60,28.5,300),(78,28,297)], top=(43,42,55), low=(92,94,98))),
"nightgown": dict(h=1.62, ap=177, cx=327, pairs=[(56,655),(84,682),(101,700)], W=[(40,20),(56,24),(72,23.5),(88,18),(99,10)],
    nose=(652,664,355,669), back=286, crown=23, neck=(16,295,326), base=122, hip=44, coat=402, legtop=42,
    hair=dict(open=[(30,0,340),(36,7,333),(44,15,327),(54,22,322),(66,24.5,318),(84,24,316),(110,21,314)], top=20, low=(121,121,121), rag=7, tuck=(85,279)),
    drape=dict(rows=(112,205), w=(32,34,16), lim=290), locks=[(-29,112,150,7),(29,112,150,7)], lock_y=314),
"varsity": dict(h=1.80, ap=171, cx=318, pairs=[(51,676),(77,703),(95,721)], W=[(36,24),(51,25),(66,23.5),(82,19),(93,11)],
    nose=(672,687,364,692), back=284, crown=15, neck=(16.5,296,333), base=112, hip=52, hem=286, ear=(303,319,678,701,8),
    hair=dict(open=[(29,0,354),(33,8,348),(38,18,338),(46,23.5,331),(54,25,326),(62,25,302),(80,24,300),(98,21,302)], top=10, rag=5, low=(104,106,110))),
"roadcrew": dict(h=1.88, ap=188, cx=317, pairs=[(52,644),(79,674),(108,708)], W=[(36,35),(50,37),(70,36),(95,34),(107,27)],
    nose=(640,650,373.5,656), back=276, crown=16, neck=(33,284,354), dome=54, base=127, hip=102, hem=322, ear=(301,320,645,673,9),
    hair=dict(bald=True, open=[(37,34,321),(46,36,327),(54,37,312),(62,37,300),(80,35,298)], top=(37,38,56), low=(85,86,89)),
    collar=[dict(top=(124,106,96), bot=(134,120,106), wt=35, wb=50, yt=(355,281), yb=(372,264), gap=.44, tex=("B",905,975,100,112))]),
"duck": dict(h=1.80, ap=203, cx=320.5, pairs=[(51,646),(104,699),(137,734)], W=[(28,23),(50,26.5),(70,24.5),(90,20),(115,16.5),(133,11)],
    nose=(645,662,360.5,668), back=275, crown=12, neck=(16.5,295,323), base=145, hip=66, hem=311, rise=.55,
    hair=dict(open=[(24,0,350),(25.5,18,344),(28,24,320),(40,26.5,312),(60,27.5,311),(76,25,312),(90,21,318)], top=8, low=(90,91,96))),
"mask": dict(h=1.74, ap=196, cx=331.5, pairs=[(63,661),(91,690),(110,708)], W=[(28,30),(48,35),(75,35.5),(95,34),(108,27)],
    nose=(660,676,379,682), back=274, crown=15, neck=(33,284,356), dome=50, base=124, hip=90, hem=322, ear=(303,319,668,693,7), reach=10, boxy=2.6,
    hair=dict(open=[(18,0,347),(21,18,338),(30,30,328),(44,34.5,317),(58,35.5,318),(68,35.5,302),(90,34,300)], top=12, low=(98,100,105)),
    collar=[dict(top=(126,114,107), bot=(148,130,118), wt=34, wb=47, yt=(356,283), yb=(364,274), gap=.44, tex=("B",952,1008,112,124))]),
"drowned": dict(h=1.66, ap=186, cx=326.5, pairs=[(55,652),(84,681),(101,698)], W=[(36,20),(54,23.5),(70,22.5),(88,17),(99,10)],
    nose=(655,668,350,673), back=278, crown=15, neck=(15,297,338), base=118, hip=50, coat=364, legtop=50, front=[(300,372),(330,366),(362,360),(372,351),(540,351),(552,420)],
    hair=dict(open=[(24,0,349),(29,9,345),(38,17,340),(52,21,337),(70,21,336),(90,19,337),(108,16,339)], top=10, low=(130,124,118), rag=9, tuck=(85,271), half=True),
    drape=dict(rows=(108,246), w=(38,38,20), lim=283), locks=[(-22,108,156,8),(-9,112,140,6),(26,112,165,7)], lock_y=338),
"grin": dict(h=1.78, ap=188, cx=328, pairs=[(51,630),(78,657),(101,680)], W=[(28,31),(45,35),(60,34),(80,32),(98,23)],
    nose=(628,640,361,645), back=261, crown=9, neck=(30,274,336), dome=46, base=114, hip=72, hem=272, ear=(291,310,637,662,14), reach=6,
    collar=[dict(top=(116,106,99), bot=(136,124,115), wt=31, wb=46, yt=(338,273), yb=(350,267), gap=.42, tex=("B",956,1014,102,112))]),
}
UNDEAD = [k for k in F if k not in ("duck", "mask", "drowned", "grin")]

# The clean back line under hair and hood: (front row, side x).
BACK = {"drowned": (255, 288), "nightgown": (212, 280)}


def boxes(w, h):
    mx, my = (640, 602) if w < 1300 else (656, 597)
    return (0, 0, mx, my), (0, my, mx, h), (mx, 0, w, my)


def profile(d, edge):
    """Face line at the telling rows; an open mouth only makes a shallow dent
    and hair over the forehead is not taken for skin."""
    (_, eye), (_, mouth), (_, chin) = d["pairs"]
    n0, _, _, n2 = d["nose"]
    rows = sorted({eye - 26, eye - 15, min(eye - 8, n0 - 2), n0, n2 + 1, mouth - 7 if mouth - 7 > n2 + 2 else n2 + 2, mouth, mouth + 7, chin - 6, chin - 1})
    x = {r: float(edge(r)) - 0.5 for r in rows}
    brow = min(eye - 8, n0 - 2)
    x[brow] = min(x[brow], x[n0] + 4)
    for r in rows:
        if r < brow:
            x[r] = min(x[r], x[brow] - (brow - r) * .30)
    lips = min(x[n2 + 1], x[mouth + 7])
    x[mouth] = max(x[mouth], lips - 4)
    for r, b in zip(rows[-2:], d.get("beard", (0, 0))):      # a beard tapers off
        x[r] -= b
    return [(r, x[r]) for r in rows]


def crotch(m, cx, ap):
    c = np.flatnonzero(~m[ap:, int(round(cx))])
    return int(ap + c[0])


def load():
    cast = {}
    for k, d in F.items():
        p = "../v87_undead/raw/%s.png" % k
        a = np.array(Image.open(os.path.join(HERE, "raw", k + ".png")))
        h, w = a.shape[:2]
        f, s, b = boxes(w, h)
        def mask(q):
            m = a[q[1]:q[3], q[0]:q[2], 3] > 128
            l, n = ndimage.label(m)
            return l == 1 + np.argmax(ndimage.sum(m, l, range(1, n + 1)))
        ms = mask(s)
        d["prof"] = profile(d, lambda r: np.flatnonzero(ms[int(r) - s[1]])[-1] + s[0])
        cr = crotch(mask(f), d["cx"], d["ap"])
        cast[k] = dict(sheet=p, front=f, side=s, back=b, height=d["h"], armpit=d["ap"], crotch=cr)
    return cast
