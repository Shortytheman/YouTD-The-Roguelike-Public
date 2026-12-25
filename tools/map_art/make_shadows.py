# Draws the shadows under everything that stands on the ground,
# so nothing looks like it floats:
#
#   art/map/shadows/props.png + data/map_prop_shadows.json
#       one for every map prop, made from the shape of its base
#   art/map/shadows/creep.png    under the feet of a creep
#
#   python tools/map_art/make_shadows.py      (needs numpy, Pillow)
#
# Towers need none: their slab lies flat on the ground, and the
# art already has the tower's shadow on it.
#
# Run it again after adding or changing a picture in
# art/map/props, then import. Two shadows on top of each other:
# a dark thin one right where the prop touches the ground, and a
# soft wide one around it.
import glob
import json
import os

import numpy as np
from PIL import Image, ImageFilter

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..")
PROPS = os.path.join(ROOT, "art", "map", "props")
OUT = os.path.join(ROOT, "art", "map", "shadows")

# Shadows are blurry, half the size of the props is enough
SHRINK = 2
# Free space around a prop for its shadow, part of its size
PAD = 0.22

# Flat on the ground or see-through: no shadow
NONE = {"puddle", "slime", "pond", "cobweb_spider", "web_strands"}
# Hangs on a wall, or small things lying next to each other: the
# shadow is the shape itself, a bit further down
SHAPE = {"torch", "banner", "chains", "ivy", "arrows", "bones", "broken_shield", "broken_sword", "broken_wheel", "cobblestones", "coins", "helmet", "horned_skull"}
# Long and thin: hardly any ground behind the front edge
THIN = {"fence", "palisade", "broken_wall", "broken_corner", "archway", "weapon_rack", "gravestones"}
# Steeper than this, the edge isn't on the ground any more but
# goes up the side (ground edges have a slope of 0.5)
MAX_SLOPE = 0.8


def blur(a, radius):
    im = Image.fromarray((np.clip(a, 0, 1) * 255).astype(np.uint8))
    return np.asarray(im.filter(ImageFilter.GaussianBlur(radius))).astype(float) / 255


def over(a, b):
    return 1 - (1 - a) * (1 - b)


def moved_down(a, n):
    n = int(round(n))
    out = np.zeros_like(a)
    out[n:] = a[:a.shape[0] - n]
    return out


# The front edge of the base: from the lowest point to both
# sides, over the lowest points, until it gets too steep
def find_base(low, columns):
    start = columns[np.argmax(low[columns])]
    line = [(start, low[start])]
    for side in (1, -1):
        x, y = start, low[start]
        points = []
        while True:
            ahead = columns[(columns - x) * side > 0]
            if len(ahead) == 0:
                break
            slope = (y - low[ahead]) / np.abs(ahead - x)
            i = np.argmin(slope + np.abs(ahead - x) * -1e-6)
            if slope[i] > MAX_SLOPE:
                break
            x, y = ahead[i], low[ahead[i]]
            points.append((x, y))
        line = line + points if side == 1 else points[::-1] + line
    return np.array([p[0] for p in line]), np.array([p[1] for p in line])


def make_prop_shadow(name, alpha):
    h, w = alpha.shape
    size = max(w, h)
    pad = int(np.ceil(PAD * size / 2)) * 2
    solid = np.pad((alpha > 0.4).astype(float), pad)
    yy, xx = np.mgrid[0:solid.shape[0], 0:solid.shape[1]]
    low = np.where(solid.any(0), solid.shape[0] - 1 - np.argmax(solid[::-1], axis=0), -1)
    columns = np.where(low >= 0)[0]
    lx, ly = find_base(low, columns)
    x0, x1 = lx[0], lx[-1]
    if name in SHAPE:
        tight = blur(moved_down(solid, size * 0.03), size * 0.018)
        soft = blur(moved_down(solid, size * 0.05), size * 0.05)
        alpha = over(0.75 * tight, 0.45 * soft)
        return alpha, pad, x0 - pad, x1 - pad

    width = max(x1 - x0, 6)
    front = np.interp(np.arange(solid.shape[1]), lx, ly)
    inside = (xx >= x0) & (xx <= x1)
    side = np.clip((xx - (x0 + x1) / 2) / (width / 2), -1, 1)
    depth = width * (0.05 if name in THIN else 0.30) * np.sqrt(1 - side ** 2)
    ground = (inside & (yy <= front) & (yy >= front - depth)).astype(float)
#   Where it really touches the ground, not between two legs
    near = (columns >= x0) & (columns <= x1) & (low[columns] > front[columns] - size * 0.05)
    touch = np.zeros_like(solid)
    band = max(2, size * 0.03)
    for x in columns[near]:
        touch[int(low[x] - band):int(low[x] + size * 0.012 + 1), x] = 1
    tight = np.maximum(blur(touch, size * 0.014), 0.8 * blur(ground, size * 0.014))
    soft = blur(moved_down(np.asarray(Image.fromarray((ground * 255).astype(np.uint8)).filter(ImageFilter.MaxFilter(2 * int(size * 0.03) + 1))) / 255.0, size * 0.015), size * 0.045)
    return over(0.8 * tight, 0.62 * soft), pad, x0 - pad, x1 - pad


def save_shadow(path, alpha):
    a = (np.clip(alpha, 0, 1) * 255 + 0.5).astype(np.uint8)
    zero = np.zeros_like(a)
    Image.fromarray(np.dstack([zero, zero, zero, a]), "RGBA").save(path)


def make_props():
    shadows = []
    for path in sorted(glob.glob(os.path.join(PROPS, "*.png"))):
        name = os.path.splitext(os.path.basename(path))[0]
        if name in NONE:
            continue
        art = np.asarray(Image.open(path).convert("RGBA"))[..., 3] / 255.0
        alpha, pad, x0, x1 = make_prop_shadow(name, art)
#       Even sizes, so the middle of both pictures is the same
        shape = [int(np.ceil(n / SHRINK)) for n in alpha.shape]
        small = np.zeros((shape[0] * SHRINK, shape[1] * SHRINK))
        small[:alpha.shape[0], :alpha.shape[1]] = alpha
        small = small.reshape(shape[0], SHRINK, shape[1], SHRINK).mean(axis=(1, 3))
        shadows.append([name, small, pad, int(x0), int(x1)])

#   All in one picture, in rows
    shadows.sort(key=lambda s: -s[1].shape[0])
    sheet_width = 1024
    x = y = row = 0
    places = {}
    for name, a, pad, x0, x1 in shadows:
        h, w = a.shape
        if x + w > sheet_width:
            x, y, row = 0, y + row + 2, 0
        places[name] = (x, y)
        x += w + 2
        row = max(row, h)
    sheet = np.zeros((y + row, sheet_width))
    data = {}
    for name, a, pad, x0, x1 in shadows:
        px, py = places[name]
        h, w = a.shape
        sheet[py:py + h, px:px + w] = a
        data[name] = {"region": [px, py, w, h], "pad": pad, "base": [x0, x1]}
    save_shadow(os.path.join(OUT, "props.png"), sheet)
    lines = ['\t"%s": %s' % (name, json.dumps(data[name])) for name in sorted(data)]
    with open(os.path.join(ROOT, "data", "map_prop_shadows.json"), "w", newline="\n") as f:
        f.write('{\n\t"shrink": %d,\n%s\n}\n' % (SHRINK, ",\n".join(lines)))
    print("%d props, %s" % (len(data), sheet.shape))


# Dark under the feet, soft around. A circle, the game makes it
# flat and as wide as the creep.
def make_creep():
    n = 96
    yy, xx = np.mgrid[0:n, 0:n]
    r = np.hypot(xx + 0.5 - n / 2, yy + 0.5 - n / 2) / (n / 2)
    t = np.clip(1 - r, 0, 1)
    save_shadow(os.path.join(OUT, "creep.png"), np.clip(1.15 * t * t * (3 - 2 * t), 0, 0.92))


os.makedirs(OUT, exist_ok=True)
make_props()
make_creep()
