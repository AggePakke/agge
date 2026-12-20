"""Build a shared palette from the game's existing sprites so new renders match them.
Usage: python extract_palette.py <art_dir> <out.json> [--colors 48]
Median-cut on opaque pixels of every RGBA sprite in art_dir (plates/RGB images skipped)."""
import sys, glob, json, argparse
from PIL import Image

ap = argparse.ArgumentParser()
ap.add_argument("art_dir"); ap.add_argument("out"); ap.add_argument("--colors", type=int, default=48)
ap.add_argument("--plates", action="store_true", help="use opaque RGB plates (backgrounds) instead of RGBA sprites")
ap.add_argument("--glob", default="*.png")
a = ap.parse_args()
px = []
for f in sorted(glob.glob(a.art_dir.rstrip("/") + "/" + a.glob)):
    im = Image.open(f)
    if not a.plates and im.mode != "RGBA":
        continue
    im = im.convert("RGBA")
    im.thumbnail((64, 64))
    px += [p[:3] for p in im.get_flattened_data() if p[3] > 200]
strip = Image.new("RGB", (len(px), 1)); strip.putdata(px)
q = strip.quantize(colors=a.colors, method=Image.Quantize.MEDIANCUT)
pal = q.getpalette()[: a.colors * 3]
cols = sorted({tuple(pal[i:i + 3]) for i in range(0, len(pal), 3)}, key=lambda c: sum(c))
json.dump({"source": a.art_dir, "pixels": len(px), "colors": ["#%02x%02x%02x" % c for c in cols]}, open(a.out, "w"), indent=1)
sw = Image.new("RGB", (len(cols) * 8, 8))
for i, c in enumerate(cols):
    sw.paste(c, (i * 8, 0, i * 8 + 8, 8))
sw.resize((len(cols) * 16, 16), Image.NEAREST).save(a.out.replace(".json", ".png"))
print(len(cols), "colours from", len(px), "pixels")
