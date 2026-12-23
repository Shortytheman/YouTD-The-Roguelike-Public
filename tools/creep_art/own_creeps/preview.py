# Pictures to judge a creep by, from its finished sheet, at the
# size import_creeps.gd shows it in the game. Normal Python with
# Pillow, not Blender:
#   python preview.py <sheet.png> <out folder> <name>
#
# Makes <name>_walk.gif (real speed, toward and away, over a ground
# that moves like in the game, with shadow and health bar),
# <name>_death.gif and <name>_contact.png.
import json
import math
import sys

from PIL import Image, ImageDraw

sheet_path, out, name = sys.argv[1:4]
sheet = Image.open(sheet_path).convert("RGBA")
info = json.load(open(sheet_path[:-4] + ".json"))
n, size = info["columns"], info["frame_size"]
FLOOR = (74, 66, 54)
AIR = info["type"] == "air"
GAME_SPEED = 222.0 * (256 / 2 ** 0.5) / 128

rows = [[sheet.crop((c * size, r * size, (c + 1) * size, (r + 1) * size)) for c in range(n)] for r in range(3)]


def drawn(row):
	boxes = [im.getchannel("A").point(lambda v: 255 if v > 76 else 0).getbbox() for im in row]
	return min(b[0] for b in boxes) - 2, min(b[1] for b in boxes) - 2, max(b[2] for b in boxes) + 2, max(b[3] for b in boxes) + 2


tall = max(drawn(rows[r])[3] - drawn(rows[r])[1] for r in (0, 1))
scale = info["height"] / tall
small = []
for r in range(3):
	small.append([im.resize((round(size * scale),) * 2, Image.LANCZOS) for im in rows[r]])
grounds = [(g[0] * scale, g[1] * scale) for g in info["ground"]]
wide = max(max(g[0] - drawn(rows[r])[0] * scale, drawn(rows[r])[2] * scale - g[0]) for r, g in enumerate(grounds))
above = max(g[1] - drawn(rows[r])[1] * scale for r, g in enumerate(grounds))
below = max(drawn(rows[r])[3] * scale - g[1] for r, g in enumerate(grounds))
above = max(above, info["height"] + 6)
LIFT = 90 if AIR else 0
w, h = int(2 * wide + 24), int(above + max(below, 24 if not AIR else 0) + 44 + LIFT)
gx, gy = w // 2, int(above + 32)
bar = gy - info["height"] - 22


# Paving in the map's 2:1 view, moved by `shift` pixels of walking
def floor(shift, spacing, way):
	im = Image.new("RGBA", (w * 2, h * 2), FLOOR + (255,))
	draw = ImageDraw.Draw(im)
	k = spacing / math.sqrt(2)
	for i in range(-40, 41):
		for along in (0, 1):
			o = i * spacing + (-shift * way if along else 0.0)
#			Lines across the walk move, lines along it don't
			a, b = (o, -3000), (o, 3000)
			if not along:
				a, b = (-3000, o), (3000, o)
			pts = [(2 * (gx + (x - y) * 0.70711), 2 * (gy + LIFT + (x + y) * 0.35355)) for x, y in (a, b)]
			draw.line(pts, fill=(58, 51, 41, 255), width=3)
	return im.resize((w, h), Image.LANCZOS)


def shadow(im):
	s = Image.new("RGBA", (w, h), (0, 0, 0, 0))
	draw = ImageDraw.Draw(s)
	width = min(wide * 2, info["height"]) * 0.55 * (0.7 if AIR else 1)
	for i in range(12):
		f = 1 - i / 12
		draw.ellipse((gx - width / 2 * f, gy + LIFT - width / 4 * f, gx + width / 2 * f, gy + LIFT + width / 4 * f), fill=(0, 0, 0, int((80 if AIR else 130) * (i + 1) / 12)))
	im.alpha_composite(s)


def frame(r, c, shift, spacing, way, with_bar=True):
	im = floor(shift, spacing, way)
	shadow(im)
	im.alpha_composite(small[r][c], (round(gx - grounds[r][0]), round(gy - grounds[r][1]))) if gx >= grounds[r][0] and gy >= grounds[r][1] else im.paste(small[r][c], (round(gx - grounds[r][0]), round(gy - grounds[r][1])), small[r][c])
	if with_bar:
		draw = ImageDraw.Draw(im)
		draw.rectangle((gx - 30, bar, gx + 30, bar + 6), fill=(20, 15, 12))
		draw.rectangle((gx - 29, bar + 1, gx + 18, bar + 5), fill=(160, 40, 30))
	return im.convert("RGB")


def gif(frames, path, delays):
	palette = Image.new("RGB", (frames[0].width, frames[0].height * min(6, len(frames))))
	for i in range(min(6, len(frames))):
		palette.paste(frames[i * len(frames) // min(6, len(frames))], (0, i * frames[0].height))
	palette = palette.quantize(255, method=Image.Quantize.MEDIANCUT)
	done = [f.quantize(palette=palette, dither=Image.Dither.NONE) for f in frames]
	done[0].save(path, save_all=True, append_images=done[1:], duration=delays, loop=0, disposal=1)


# Two pictures in time between drawn frames, so the floor glides
cycle = n / info["walk_fps"]
walked = cycle * GAME_SPEED
spacing = walked / max(1, round(walked / 90))
steps = n * max(1, round(cycle / n / 0.035))
frames, times = [], []
for i in range(steps):
	c = int(i * n / steps)
	shift = walked * i / steps
	left, right = frame(0, c, shift, spacing, 1), frame(1, c, shift, spacing, -1)
	both = Image.new("RGB", (w * 2, h))
	both.paste(left, (0, 0))
	both.paste(right, (w, 0))
	frames.append(both)
# GIF times are in hundredths of a second: spread the rounding
marks = [round(cycle * 100 * i / steps) * 10 for i in range(steps + 1)]
gif(frames, f"{out}/{name}_walk.gif", [max(20, b - a) for a, b in zip(marks, marks[1:])])
delay = 1000 / info["death_fps"]
gif([frame(2, c, 0, spacing, 1, c < 1) for c in range(n)], f"{out}/{name}_death.gif", [int(delay)] * (n - 1) + [1200])

contact = Image.new("RGB", (w * n, h * 3), FLOOR)
for r in range(3):
	for c in range(n):
		contact.paste(frame(r, c, (walked * c / n) if r < 2 else 0, spacing, 1 if r != 1 else -1, r < 2), (c * w, r * h))
contact.save(f"{out}/{name}_contact.png")
print("walk cycle %.2f s, %.1f fps, shown at %.3f" % (cycle, info["walk_fps"], scale))
