# Turns the pictures from make_props.py into props in the look of
# the painted ones: smoothed like brush strokes, ink lines along
# edges, a dark outline. Cropped and sized for the game.
#
#   python tools/map_art/paint_props.py <folder from make_props.py> art/map/props <name=size on screen> ...

import os
import sys

import numpy as np
from PIL import Image, ImageFilter

# Props are stored this much bigger than shown at zoom 1, like
# in import_props.gd
STORE_SCALE = 1.5


def blur(a, r):
    # Mean over a square, by running sums
    k = 2 * r + 1
    p = np.pad(a, [(r + 1, r), (r + 1, r)] + [(0, 0)] * (a.ndim - 2), mode="edge")
    s = p.cumsum(0).cumsum(1)
    return (s[k:, k:] - s[:-k, k:] - s[k:, :-k] + s[:-k, :-k]) / (k * k)


# Kuwahara filter: every pixel takes the mean of the calmest
# square next to it, which looks like flat brush strokes
def brush(rgb, r):
    mean = blur(rgb, r)
    spread = (blur(rgb * rgb, r) - mean * mean).sum(2)
    best, result = None, None
    for dx in (-r, r):
        for dy in (-r, r):
            m = np.roll(mean, (dy, dx), (0, 1))
            v = np.roll(spread, (dy, dx), (0, 1))
            if best is None:
                best, result = v, m
            else:
                w = v < best
                best = np.where(w, v, best)
                result = np.where(w[..., None], m, result)
    return result


def grow(mask, r):
    return np.asarray(Image.fromarray((mask * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(r))) / 255.0


def main():
    source, out = sys.argv[1], sys.argv[2]
    for item in sys.argv[3:]:
        name, size = item.split("=")
        color = np.asarray(Image.open(os.path.join(source, name + "_color.png")).convert("RGBA")).astype(float) / 255
        lines = np.asarray(Image.open(os.path.join(source, name + "_lines.png")).convert("RGBA")).astype(float) / 255
        rgb, alpha = color[..., :3], color[..., 3]
        # Colors reach a bit past the edge, so the filter doesn't
        # mix in black
        weight = blur(alpha[..., None], 3)
        filled = np.where(alpha[..., None] > 0.5, rgb, blur(rgb * alpha[..., None], 3) / np.maximum(weight, 1e-3))
        target = int(size) * STORE_SCALE
        step = max(1, round(color.shape[0] / target * 0.9))
        rgb = brush(filled, step) * 0.65 + filled * 0.35
        # More contrast and color, like the painted ones
        grey = rgb.mean(2, keepdims=True)
        rgb = np.clip(grey + (rgb - grey) * 1.12, 0, 1)
        rgb = np.clip((rgb - 0.5) * 1.1 + 0.5, 0, 1)

        # Ink where the surface turns sharply
        n, na = lines[..., :3], lines[..., 3]
        edge = np.zeros(alpha.shape)
        for d in ((0, 1), (1, 0)):
            turned = np.abs(n - np.roll(n, d, (0, 1))).sum(2) * (na > 0.5) * (np.roll(na, d, (0, 1)) > 0.5)
            edge = np.maximum(edge, turned)
        ink = np.clip((edge - 0.28) / 0.4, 0, 1)
        wide = color.shape[0] / target
        ink = np.clip(grow(ink, 0.55 * wide) * 1.7, 0, 1) * 0.72
        rgb = rgb * (1 - ink[..., None]) + np.array([0.05, 0.045, 0.07]) * ink[..., None]

        # Outline around it all
        pad = int(4 * wide) + 2
        rgb = np.pad(rgb, ((pad, pad), (pad, pad), (0, 0)))
        alpha = np.pad(alpha, pad)
        outline = np.clip(grow((alpha > 0.4).astype(float), 1.25 * wide) * 3.2 - 0.25, 0, 1)
        total = np.maximum(alpha, outline)
        rgb = (rgb * alpha[..., None] + np.array([0.05, 0.045, 0.07]) * (total - alpha)[..., None]) / np.maximum(total, 1e-3)[..., None]
        image = Image.fromarray((np.dstack([rgb, total]).clip(0, 1) * 255).astype(np.uint8), "RGBA")
        image = image.crop(image.getchannel("A").point(lambda v: 255 if v > 12 else 0).getbbox())
        scale = target / max(image.size)
        image = image.resize((max(1, round(image.width * scale)), max(1, round(image.height * scale))), Image.LANCZOS)
        image.save(os.path.join(out, name + ".png"))
        print(name, image.size)


main()
