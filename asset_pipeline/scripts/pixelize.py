"""Turn any render (Jolteon, Blender, Godot capture) into a Still Here pixel plate or sprite.
  python pixelize.py in.png out.png --scale 0.5 --palette ../palettes/still_here_plates.json --dither 0.35
Options: --width W (instead of --scale), --extra '#ffb347,#ffd27a' (add light colours such as fire/lamps),
         --no-palette, --alpha (keep transparency; sprites), --outline (1px dark rim on alpha edge)
Box-downsamples (premultiplied), applies a 4x4 Bayer ordered dither scaled by --dither, then snaps each
pixel to the nearest palette colour in CIELAB. Ordered dither avoids the banding of plain nearest-colour
snapping and stays stable between animation frames (no error-diffusion crawl)."""
import argparse, json, os
import numpy as np
from PIL import Image

BAYER = np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]], float) / 16.0 - 0.47


def to_lab(rgb):
    c = rgb / 255.0
    c = np.where(c > 0.04045, ((c + 0.055) / 1.055) ** 2.4, c / 12.92)
    M = np.array([[0.4124, 0.3576, 0.1805], [0.2126, 0.7152, 0.0722], [0.0193, 0.1192, 0.9505]])
    xyz = c @ M.T / np.array([0.9505, 1.0, 1.089])
    f = np.where(xyz > 0.008856, np.cbrt(xyz), 7.787 * xyz + 16 / 116)
    return np.stack([116 * f[..., 1] - 16, 500 * (f[..., 0] - f[..., 1]), 200 * (f[..., 1] - f[..., 2])], -1)


def load_palette(path, extra=""):
    cols = json.load(open(path))["colors"] if path else []
    cols += [c for c in extra.split(",") if c.strip()]
    return np.array([[int(c.strip()[i:i + 2], 16) for i in (1, 3, 5)] for c in cols], float)


def pixelize(img, width=None, scale=0.5, pal=None, dither=0.35, alpha=False, outline=False):
    img = img.convert("RGBA")
    w = width or max(1, round(img.width * scale)); h = max(1, round(img.height * w / img.width))
    a = np.asarray(img, float)
    # premultiplied box filter
    pm = a.copy(); pm[..., :3] *= pm[..., 3:4] / 255.0
    small = np.asarray(Image.fromarray(pm.astype(np.uint8), "RGBA").resize((w, h), Image.BOX), float)
    al = small[..., 3]
    rgb = np.where(al[..., None] > 0, small[..., :3] * 255.0 / np.maximum(al[..., None], 1), 0)
    if pal is not None and len(pal):
        th = np.tile(BAYER, (h // 4 + 1, w // 4 + 1))[:h, :w]
        spread = 48.0 * dither
        rgb_d = np.clip(rgb + th[..., None] * spread, 0, 255)
        lab = to_lab(rgb_d); pl = to_lab(pal)
        idx = np.empty((h, w), int)
        for y0 in range(0, h, 64):  # chunk to bound memory
            d = ((lab[y0:y0 + 64, :, None, :] - pl[None, None]) ** 2).sum(-1)
            idx[y0:y0 + 64] = d.argmin(-1)
        rgb = pal[idx]
    out = np.zeros((h, w, 4), np.uint8); out[..., :3] = rgb.astype(np.uint8)
    mask = al > 115 if alpha else np.ones((h, w), bool)
    out[..., 3] = np.where(mask, 255, 0)
    if alpha and outline:
        e = np.zeros_like(mask)
        e[1:] |= mask[:-1]; e[:-1] |= mask[1:]; e[:, 1:] |= mask[:, :-1]; e[:, :-1] |= mask[:, 1:]
        e &= ~mask
        dark = pal[np.argmin(pal.sum(1))] if pal is not None else (20, 16, 14)
        out[e, :3] = dark; out[e, 3] = 255
    return Image.fromarray(out, "RGBA" if alpha else "RGBA").convert("RGBA" if alpha else "RGB")


if __name__ == "__main__":
    here = os.path.dirname(os.path.abspath(__file__))
    ap = argparse.ArgumentParser()
    ap.add_argument("inp"); ap.add_argument("out")
    ap.add_argument("--scale", type=float, default=0.5); ap.add_argument("--width", type=int)
    ap.add_argument("--palette", default=os.path.join(here, "..", "palettes", "still_here_plates.json"))
    ap.add_argument("--no-palette", action="store_true"); ap.add_argument("--extra", default="")
    ap.add_argument("--dither", type=float, default=0.35)
    ap.add_argument("--alpha", action="store_true"); ap.add_argument("--outline", action="store_true")
    a = ap.parse_args()
    pal = None if a.no_palette else load_palette(a.palette, a.extra)
    pixelize(Image.open(a.inp), a.width, a.scale, pal, a.dither, a.alpha, a.outline).save(a.out)
    print("wrote", a.out)
