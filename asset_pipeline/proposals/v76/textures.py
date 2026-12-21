# v76: small pixel textures for the road-block models (PS1 look: 64-128 px,
# painted detail, nearest filtering). Run with any python that has PIL.
import random, sys, os
from PIL import Image, ImageDraw
out = sys.argv[1] if len(sys.argv) > 1 else "."
os.makedirs(out, exist_ok=True)
R = random.Random(76)

def noise_fill(img, base, spread, ppx=1):
    px = img.load()
    w, h = img.size
    for y in range(h):
        for x in range(w):
            v = R.randint(-spread, spread)
            px[x, y] = tuple(max(0, min(255, c + v)) for c in base)

def bark():
    im = Image.new("RGB", (64, 128))
    noise_fill(im, (78, 60, 46), 10)
    d = ImageDraw.Draw(im)
    for i in range(26):
        x = R.randint(0, 63); y = R.randint(0, 127); L = R.randint(10, 40)
        d.line([(x, y), (x + R.randint(-2, 2), y + L)], fill=(44, 33, 26), width=1)
    for i in range(30):
        x = R.randint(0, 63); y = R.randint(0, 127)
        d.point((x, y), fill=(120, 104, 84))
    for i in range(6):   # lichen
        x = R.randint(0, 60); y = R.randint(0, 120)
        d.ellipse([x, y, x + R.randint(2, 5), y + R.randint(2, 4)], fill=(118, 128, 96))
    im.save(f"{out}/bark.png")

def needles():
    im = Image.new("RGB", (64, 64))
    noise_fill(im, (30, 46, 32), 7)
    d = ImageDraw.Draw(im)
    for i in range(220):
        x = R.randint(0, 63); y = R.randint(0, 63)
        c = R.choice([(20, 32, 22), (44, 64, 42), (52, 72, 46), (16, 26, 18)])
        d.line([(x, y), (x + R.randint(-3, 3), y + R.randint(1, 3))], fill=c)
    d.line([(32, 0), (32, 63)], fill=(60, 44, 32), width=2)  # the branch stem
    im.save(f"{out}/needles.png")

def dirt():
    im = Image.new("RGB", (64, 64))
    noise_fill(im, (72, 56, 40), 14)
    d = ImageDraw.Draw(im)
    for i in range(14):   # roots
        x = R.randint(0, 63); y = R.randint(0, 63)
        d.line([(x, y), (x + R.randint(-14, 14), y + R.randint(-14, 14))], fill=(110, 86, 60), width=R.choice([1, 2]))
    for i in range(18):   # stones
        x = R.randint(0, 62); y = R.randint(0, 62)
        g = R.randint(100, 140)
        d.rectangle([x, y, x + R.randint(1, 2), y + 1], fill=(g, g, g - 6))
    im.save(f"{out}/dirt.png")

def wood_end():
    im = Image.new("RGB", (32, 32))
    noise_fill(im, (170, 140, 96), 8)
    d = ImageDraw.Draw(im)
    for r in range(3, 16, 3):
        d.ellipse([16 - r, 16 - r, 16 + r, 16 + r], outline=(140, 108, 70))
    im.save(f"{out}/wood_end.png")

def paint(name, base, rust=0.18, burnt=False):
    im = Image.new("RGB", (64, 64))
    noise_fill(im, base, 6)
    d = ImageDraw.Draw(im)
    n = int(60 * rust)
    for i in range(n):
        x = R.randint(0, 63); y = R.randint(0, 63); s = R.randint(1, 3) if not burnt else R.randint(1, 4)
        c = R.choice([(112, 62, 34), (92, 50, 30), (140, 84, 46)])
        if burnt: c = R.choice([(24, 22, 20), (128, 70, 38), (112, 106, 98), (90, 56, 34), (18, 16, 16)])
        d.ellipse([x, y, x + s, y + s // 2 + 1], fill=c)
    for i in range(8):   # dirt streaks down the panels
        x = R.randint(0, 63)
        d.line([(x, 40), (x, 63)], fill=tuple(int(c * 0.75) for c in base))
    if not burnt:
        for i in range(5):   # scratches
            x = R.randint(0, 60); y = R.randint(0, 60)
            d.line([(x, y), (x + R.randint(4, 12), y + R.randint(-2, 2))], fill=(170, 170, 160))
    im.save(f"{out}/{name}.png")

def glass(name, broken=False):
    im = Image.new("RGB", (32, 32))
    noise_fill(im, (52, 66, 74), 4)
    d = ImageDraw.Draw(im)
    d.line([(4, 28), (14, 4)], fill=(120, 140, 150))
    d.line([(9, 30), (19, 8)], fill=(92, 110, 120))
    if broken:
        cx, cy = 20, 14
        for i in range(9):
            d.line([(cx, cy), (cx + R.randint(-14, 14), cy + R.randint(-14, 14))], fill=(170, 186, 190))
        d.ellipse([cx - 3, cy - 3, cx + 3, cy + 3], outline=(190, 200, 205))
    im.save(f"{out}/{name}.png")

def tire():
    im = Image.new("RGB", (32, 32))
    noise_fill(im, (26, 26, 26), 4)
    d = ImageDraw.Draw(im)
    for x in range(0, 32, 4):
        d.line([(x, 0), (x, 31)], fill=(40, 40, 40))
    im.save(f"{out}/tire.png")

def hub():
    im = Image.new("RGB", (32, 32), (26, 26, 26))
    d = ImageDraw.Draw(im)
    d.ellipse([7, 7, 25, 25], fill=(120, 116, 108))
    d.ellipse([13, 13, 19, 19], fill=(70, 66, 60))
    for i in range(6):
        d.point((R.randint(8, 24), R.randint(8, 24)), fill=(110, 64, 40))
    im.save(f"{out}/hub.png")

def interior():
    im = Image.new("RGB", (32, 32))
    noise_fill(im, (34, 30, 28), 6)
    im.save(f"{out}/interior.png")

def lamp(name, col):
    im = Image.new("RGB", (16, 16), (30, 30, 30))
    d = ImageDraw.Draw(im)
    d.rectangle([2, 3, 13, 12], fill=col)
    d.line([(3, 4), (12, 4)], fill=tuple(min(255, c + 60) for c in col))
    im.save(f"{out}/{name}.png")

def trim():
    im = Image.new("RGB", (16, 16))
    noise_fill(im, (38, 38, 36), 4)
    im.save(f"{out}/trim.png")

def warn():
    im = Image.new("RGB", (32, 32), (176, 34, 28))
    d = ImageDraw.Draw(im)
    for i in range(0, 32, 6):
        d.line([(i, 0), (i, 31)], fill=(210, 60, 44))
    im.save(f"{out}/warn.png")

bark(); needles(); dirt(); wood_end(); tire(); hub(); interior(); trim(); warn()
paint("paint_green", (84, 104, 92), rust=0.1); paint("paint_rust", (120, 88, 62), rust=0.35)
paint("paint_burnt", (62, 56, 52), rust=0.9, burnt=True); paint("paint_blue", (70, 86, 110), rust=0.22)
glass("glass"); glass("glass_broken", True)
lamp("headlamp", (216, 208, 170)); lamp("taillamp", (150, 40, 32))
print("textures ok")
