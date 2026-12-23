# "Knell" (challenge boss): a drowned giant wearing a cracked
# funeral bell as its body. A small ghost fire burns in
# the broken crown; the clapper swings between
# its legs. The bell is two halves that split when it dies.
import json
import math
import os
import sys

import bpy
import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from bells import *
from sculpt import *

args = sys.argv[sys.argv.index("--") + 1:]
OUT = args[0]
DETAIL = float(args[1]) if len(args) > 1 else 1.0

clean_scene()

s = Skeleton()
s.add("hips", (0, 0.06, 1.08), (0, 0.05, 1.40))
s.add("chest", (0, 0.05, 1.40), (0, 0.04, 2.10), "hips")
s.add("bell", (0, 0.04, 2.16), (0, 0.04, 1.10), "chest")
s.add("half.L", (0, 0.04, 1.62), (0, 0.04, 1.90), "bell")
s.add("half.R", (0, 0.04, 1.62), (0, 0.04, 1.90), "bell")
s.add("clapper", (0, 0.10, 1.60), (0, 0.10, 0.72), "chest")
s.add("neck", (0, 0.00, 2.12), (0, -0.16, 2.36), "chest")
s.add("head", (0, -0.16, 2.36), (0, -0.42, 2.44), "neck")
s.add("jaw", (0, -0.18, 2.32), (0, -0.42, 2.24), "head")
s.add("flame1", (0, 0.12, 2.20), (0, 0.13, 2.42), "chest")
s.add("flame2", (0, 0.13, 2.42), (0, 0.15, 2.64), "flame1")
s.add("flame3", (0, 0.15, 2.64), (0, 0.18, 2.92), "flame2")
s.add("arm.L", (0.36, 0.02, 1.90), (0.88, 0.16, 1.44), "chest", True)
s.add("fore.L", (0.88, 0.16, 1.44), (0.98, -0.16, 0.86), "arm.L", True)
s.add("hand.L", (0.98, -0.16, 0.86), (1.00, -0.24, 0.50), "fore.L", True)
s.add("chime.L", (1.055, 0.03, 1.02), (1.055, 0.03, 0.70), "fore.L", True)
s.add("thigh.L", (0.24, 0.06, 1.08), (0.31, -0.07, 0.62), "hips", True)
s.add("shin.L", (0.31, -0.07, 0.62), (0.29, 0.12, 0.15), "thigh.L", True)
s.add("foot.L", (0.29, 0.12, 0.15), (0.32, -0.16, 0.04), "shin.L", True)
s.add("cloth_f", (0, -0.30, 1.12), (0, -0.34, 0.55), "hips")
s.add("cloth_b", (0, 0.42, 1.12), (0, 0.46, 0.55), "hips")

# ------------------------------------------------------------ flesh
b = Part("Skin", 0.0095, SKIN)
b.ell("hips", (0, 0.06, 1.12), (0.30, 0.22, 0.22), k=0.08)
b.cone("chest", (0, 0.05, 1.30), (0, 0.04, 1.95), 0.16, 0.20, k=0.08)
b.ell("chest", (0, 0.03, 1.74), (0.30, 0.20, 0.26), k=0.06)
b.cone("chest", (0.02, 0.03, 1.92), (0.34, 0.03, 1.92), 0.17, 0.15, k=0.06, mir=True)
b.cone("neck", (0, 0.02, 2.05), (0, -0.16, 2.33), 0.13, 0.095, k=0.06)
for k in range(9):
	b.ell("chest" if k > 1 else "hips", (0, 0.20 + 0.025 * math.sin(k * 0.4), 1.16 + 0.10 * k), (0.026, 0.040, 0.034), k=0.03)
# long arms out of the holes in the bell's sides
b.cone("arm.L", (0.36, 0.02, 1.90), (0.86, 0.15, 1.46), 0.150, 0.092, k=0.05, mir=True)
b.ell("arm.L", (0.60, 0.05, 1.735), (0.21, 0.120, 0.125), (0, 42, 14), k=0.03, mir=True)
b.ell("arm.L", (0.71, 0.13, 1.56), (0.17, 0.095, 0.095), (0, 42, 14), k=0.025, mir=True)
b.ell("arm.L", (0.88, 0.165, 1.44), (0.098, 0.105, 0.098), k=0.03, mir=True)
b.cone("fore.L", (0.88, 0.14, 1.42), (0.975, -0.14, 0.90), 0.100, 0.072, k=0.04, mir=True)
b.ell("fore.L", (0.955, 0.075, 1.22), (0.085, 0.115, 0.20), (28, -8, 0), k=0.025, mir=True)
b.ell("fore.L", (0.870, 0.035, 1.21), (0.080, 0.105, 0.19), (28, -8, 0), k=0.020, mir=True)
b.ell("hand.L", (0.985, -0.185, 0.785), (0.066, 0.110, 0.100), (14, 0, 0), k=0.04, mir=True)
FINGERS = [(-0.300, 0.94), (-0.222, 1.10), (-0.145, 1.04), (-0.070, 0.86)]
for y, l in FINGERS:
	b.tube("hand.L", [(0.988, lerp(-0.185, y, 0.7), 0.755), (1.020, y, 0.655), (1.012, y - 0.010, 0.655 - 0.125 * l), (0.965, y - 0.016, 0.655 - 0.225 * l)], [0.038, 0.034, 0.029, 0.020], 10, k=0.012, mir=True)
	b.ell("hand.L", (1.022, y, 0.655), 0.038, k=0.012, mir=True)
b.tube("hand.L", [(0.950, -0.26, 0.80), (0.885, -0.33, 0.725), (0.870, -0.36, 0.62)], [0.040, 0.034, 0.024], 8, k=0.02, mir=True)
# legs that carry all that metal
b.cone("thigh.L", (0.22, 0.06, 1.08), (0.31, -0.05, 0.66), 0.190, 0.125, k=0.06, mir=True)
b.ell("thigh.L", (0.30, -0.06, 0.84), (0.115, 0.105, 0.20), (18, -8, 0), k=0.025, mir=True)
b.ell("thigh.L", (0.30, 0.09, 0.86), (0.110, 0.100, 0.19), (12, -8, 0), k=0.025, mir=True)
b.ell("shin.L", (0.31, -0.10, 0.62), (0.085, 0.070, 0.085), k=0.03, mir=True)
b.cone("shin.L", (0.31, -0.04, 0.60), (0.29, 0.11, 0.19), 0.110, 0.074, k=0.04, mir=True)
b.ell("shin.L", (0.31, 0.10, 0.44), (0.092, 0.090, 0.16), (-14, 0, 0), k=0.022, mir=True)
b.ell("foot.L", (0.29, 0.12, 0.11), (0.080, 0.092, 0.095), k=0.04, mir=True)
b.cone("foot.L", (0.29, 0.07, 0.10), (0.32, -0.13, 0.062), 0.082, 0.080, k=0.04, mir=True, flat_dir=(0, 0, 1), flat=0.8)
TOES = [(0.240, -0.220, 0.046), (0.305, -0.250, 0.040), (0.360, -0.235, 0.038), (0.405, -0.195, 0.034)]
for x, y, r in TOES:
	b.cone("foot.L", (lerp(0.315, x, 0.6), -0.11, 0.058), (x, y, 0.038), 0.044, r, k=0.02, mir=True)
b.paint(Ell((1.00, -0.24, 0.60), (0.12, 0.20, 0.18)), SKIN_DARK, 0.20, 0.85, True)
b.paint(Ell((0.32, -0.08, 0.04), (0.18, 0.28, 0.08)), SKIN_DARK, 0.18, 0.85, True)
b.displace = skin_detail(0.85, 1.4)

# ------------------------------------------------------------- bell
AT = (0, 0.04, 2.24)
PROFILE = [(0.20, 0.05), (0.375, -0.04), (0.430, -0.16), (0.455, -0.45), (0.500, -0.75), (0.575, -0.98), (0.690, -1.14), (0.715, -1.22)]
# points along each crack, its width from the first to the last. The
# first and third run up the seam between the two halves
CRACKS = [
	([(0.05, -0.80, 1.00), (-0.03, -0.62, 1.24), (0.06, -0.56, 1.42), (-0.04, -0.50, 1.62), (0.04, -0.46, 1.86), (0.0, -0.42, 2.06)], (0.090, 0.024)),
	([(0.05, -0.56, 1.45), (0.20, -0.52, 1.58), (0.29, -0.43, 1.70)], (0.035, 0.010)),
	([(-0.05, 0.90, 1.00), (0.04, 0.70, 1.26), (-0.07, 0.60, 1.44), (0.04, 0.56, 1.66), (-0.03, 0.52, 1.94), (0.0, 0.48, 2.10)], (0.100, 0.024)),
	([(-0.05, 0.62, 1.46), (-0.22, 0.56, 1.62), (-0.29, 0.46, 1.80)], (0.040, 0.010)),
	([(-0.66, -0.30, 1.00), (-0.50, -0.26, 1.20), (-0.46, -0.16, 1.40)], (0.100, 0.012)),
]
crack_points = []
for pts, (r0, r1) in CRACKS:
	line = curve(pts, 12)
	for j in range(12):
		crack_points.append((line[j], line[j + 1], lerp(r0, r1, j / 12), lerp(r0, r1, (j + 1) / 12)))


def half(sign):
	side = "L" if sign > 0 else "R"
	bone = "half." + side
	i = Part("Bell_" + side, 0.0100, IRON)
	bell(i, bone, AT, PROFILE, 0.060)
	for z, r, h in ((-0.245, 0.468, 0.022), (-0.315, 0.470, 0.012), (-0.80, 0.545, 0.016), (-0.875, 0.572, 0.022), (-1.185, 0.735, 0.034)):
		i.ops.append(Op(Disc((0, 0.04, 2.24 + z + h), (0, 0.04, 2.24 + z - h), r, r + 0.012), "add", bone, 0.012, IRON))
#	mourners in relief around the waist
	for k in range(12):
		a = 2 * math.pi * (k + 0.5) / 12
		x, y = math.sin(a), math.cos(a)
		r = 0.482
		i.ell(bone, (x * r, 0.04 + y * r, 1.835), (0.034, 0.034, 0.042), k=0.015)
		i.cone(bone, (x * (r + 0.006), 0.04 + y * (r + 0.006), 1.755), (x * (r + 0.020), 0.04 + y * (r + 0.020), 1.555), 0.036, 0.052, k=0.02)
#	the loops it hung from
	for a in (60, 120, 240, 300):
		x, y = math.sin(math.radians(a)), -math.cos(math.radians(a))
		up = 0.12 * (a % 7) / 6
		i.tube(bone, [(x * 0.27, 0.04 + y * 0.27, 2.20), (x * 0.35, 0.04 + y * 0.35, 2.34), (x * 0.31, 0.04 + y * 0.31, 2.34 + up), (x * 0.22, 0.04 + y * 0.22, 2.40 + up)], [0.060, 0.050, 0.045, 0.030], 7, k=0.03)
#	hollow, also behind the bands and the relief
	inside = [(max(0.02, r - 0.062), z) for r, z in PROFILE]
	for (r0, z0), (r1, z1) in zip(inside[1:-1], inside[2:]):
		i.ops.append(Op(Disc((0, 0.04, 2.24 + z0 - (0.03 if z0 > -0.1 else 0)), (0, 0.04, 2.24 + z1 - (0.05 if z1 < -1.2 else 0)), r0, r1), "cut", None, 0.0, IRON))
	i.cut(Cone((0, 0.05, 2.10), (0, 0.05, 2.45), 0.215, 0.240), 0.02)
#	holes for the arms
	i.cut(Ell((0.50, 0.05, 1.86), (0.22, 0.20, 0.20)), 0.02, True)
	for q0, q1, w0, w1 in crack_points:
		inward = np.array([-q0[0], 0.04 - q0[1], 0.0])
		inward /= np.linalg.norm(inward)
		i.cut(Cone(q0, q1, w0, w1, flat_dir=inward, flat=3.0), 0.006)
	i.cut(Box((-sign * 1.5, 0, 1.6), (1.5, 1.5, 1.5), round=0.001), 0.0)
	i.displace = bell_detail(light)
	return i


# Only the broken crown, where the fire sits
def light(p):
	return 0.55 * smoothstep(2.14, 2.30, p[:, 2]) * smoothstep(0.36, 0.20, np.hypot(p[:, 0], p[:, 1] - 0.05))


halves = [half(1), half(-1)]
# clapper, cuffs and the little bells on its wrists
i = Part("Bell_small", 0.0085, IRON)
i.cone("clapper", (0, 0.10, 1.50), (0, 0.10, 0.86), 0.030, 0.034, k=0.01)
i.ell("clapper", (0, 0.10, 0.80), (0.105, 0.105, 0.125), k=0.03)
i.cone("clapper", (0, 0.10, 0.70), (0, 0.10, 0.62), 0.038, 0.030, k=0.02)
for sign, side in ((1, "L"), (-1, "R")):
	c = lerp(np.array([0.88, 0.14, 1.42]), np.array([0.975, -0.14, 0.90]), 0.80)
	d = np.array([0.095, -0.28, -0.52]) / 0.598
	f = np.array([sign, 1, 1.0])
	i.ops.append(Op(Disc((c - d * 0.042) * f, (c + d * 0.042) * f, 0.108, 0.104), "add", "fore." + side, 0.0, IRON))
	for n, z in enumerate((0.985, 0.930, 0.875)):
		x, y = sign * 1.055, 0.030
		ring = [(x + (0.024 * math.sin(t) if n % 2 else 0), y + (0 if n % 2 else 0.024 * math.sin(t)), z + 0.036 * math.cos(t)) for t in np.linspace(0, 2 * math.pi, 9)]
		for q0, q1 in zip(ring[:-1], ring[1:]):
			i.cone("chime." + side, q0, q1, 0.0115, 0.0115, k=0.0)
	bell(i, "chime." + side, (sign * 1.055, 0.030, 0.845), [(0.035, 0.0), (0.062, -0.025), (0.074, -0.105), (0.105, -0.165)], 0.022)
i.displace = bell_detail(lambda p: np.zeros(len(p)))

# ---------------------------------------------- skull, ribs, claws
h = Part("Bone", 0.0065, BONE)
h.ell("head", (0, -0.25, 2.50), (0.150, 0.180, 0.150), (10, 0, 0), k=0.03)
h.cone("head", (0.110, -0.375, 2.505), (0.025, -0.425, 2.490), 0.040, 0.036, k=0.025, mir=True)
h.tube("head", [(0, -0.36, 2.44), (0, -0.455, 2.375), (0, -0.500, 2.280)], [0.085, 0.066, 0.052], 6, k=0.04)
h.cone("head", (0.128, -0.33, 2.42), (0.066, -0.44, 2.365), 0.034, 0.026, k=0.02, mir=True)
h.cut(Ell((0.064, -0.440, 2.445), (0.046, 0.075, 0.034), (0, 20, 0)), 0.014, True, (0.01, 0.02, 0.05))
h.cut(Ell((0.015, -0.530, 2.360), (0.012, 0.040, 0.034), (0, 10, 0)), 0.010, True, (0.01, 0.02, 0.05))
h.cut(Cone((-0.03, -0.38, 2.66), (-0.09, -0.24, 2.68), 0.009, 0.005), 0.01, color=(0.04, 0.05, 0.07))
h.cut(Cone((-0.03, -0.38, 2.66), (-0.055, -0.44, 2.56), 0.008, 0.004), 0.01, color=(0.04, 0.05, 0.07))
for k in range(4):
	x = 0.012 + 0.021 * k
	y = -0.545 + 0.030 * (k / 3) ** 2 + 0.030 * (k / 3)
	h.cone("head", (x, y, 2.290), (x, y, 2.215), 0.0125, 0.007, k=0.004, mir=True)
	h.cone("jaw", (x, y + 0.012, 2.150), (x, y + 0.004, 2.210), 0.0120, 0.007, k=0.004, mir=True)
h.tube("jaw", [(0.130, -0.24, 2.36), (0.118, -0.30, 2.225), (0.066, -0.47, 2.130), (0.0, -0.525, 2.120)], [0.030, 0.032, 0.032, 0.034], 9, k=0.015, mir=True)
for k in range(5):
	z = 1.86 - 0.095 * k
	h.tube("chest", [(0.06, 0.225, z + 0.03), (0.22, 0.175, z), (0.300 - 0.012 * k, 0.03, z - 0.045), (0.20, -0.13, z - 0.075)], [0.016, 0.021, 0.021, 0.014], 9, k=0.004, mir=True)
for y, l in FINGERS:
	z = 0.655 - 0.225 * l
	h.tube("hand.L", [(0.972, y - 0.014, z + 0.01), (0.935, y - 0.020, z - 0.045), (0.885, y - 0.022, z - 0.080)], [0.0215, 0.018, 0.003], 7, mir=True, color=CLAW, tip_color=(0.30, 0.36, 0.40))
h.tube("hand.L", [(0.872, -0.36, 0.635), (0.875, -0.378, 0.565), (0.900, -0.375, 0.515)], [0.0215, 0.018, 0.003], 7, mir=True, color=CLAW, tip_color=(0.30, 0.36, 0.40))
for x, y, r in TOES:
	h.tube("foot.L", [(x, y - 0.01, 0.050), (x, y - 0.045, 0.040), (x, y - 0.065, 0.014)], [r * 0.62, r * 0.55, r * 0.2], 5, mir=True, color=CLAW)
# bones pushing out of the shoulders and elbows
for bone, pts, r in [
	("arm.L", [(0.66, 0.08, 1.80), (0.76, 0.12, 1.90), (0.80, 0.10, 2.01)], 0.042), ("arm.L", [(0.77, 0.12, 1.67), (0.88, 0.17, 1.74), (0.93, 0.16, 1.83)], 0.036),
	("arm.L", [(0.90, 0.22, 1.46), (0.96, 0.34, 1.52), (0.97, 0.42, 1.62)], 0.042)]:
	h.tube(bone, pts, [r, r * 0.8, r * 0.1], 10, mir=True, color=(0.36, 0.38, 0.36), tip_color=(0.80, 0.80, 0.70))
h.displace = bone_detail

e = Part("Eyes", 0.004, (0.02, 0.08, 0.15))
e.ell("head", (0.060, -0.418, 2.446), (0.024, 0.024, 0.021), mir=True, k=0.0)
e.displace = glow_all

# ------------------------------------------------------ ghost fire
rng = np.random.default_rng(6)
f = Part("Flame", 0.0100, (0.1, 0.5, 1.0))
tongues(f, ["flame1", "flame2", "flame3"], rng, (0, 0.12, 2.18), 0.135, 0.74, 7, 0.050)
f.displace = flame_detail(2.22, 2.84)

# ----------------------------------------------- shroud under the rim
CLOTH, DIRT, FRAY = (0.085, 0.120, 0.155), (0.022, 0.028, 0.038), (0.28, 0.36, 0.40)


def front(u, v):
	x = (u - 0.5) * 2
	return (x * (0.31 + 0.05 * v), -0.27 - 0.08 * v + 0.12 * x * x, 1.22 - 0.72 * v)


def back(u, v):
	x = (u - 0.5) * 2
	return (x * (0.33 + 0.06 * v), 0.38 + 0.10 * v - 0.12 * x * x, 1.22 - 0.74 * v)


sheets = [cloth_sheet(front, ("hips", "cloth_f"), CLOTH, DIRT, FRAY, 14, folds=0.05), cloth_sheet(back, ("hips", "cloth_b"), CLOTH, DIRT, FRAY, 19, folds=0.055, out=(0, 1, 0))]

rig = s.build()
look = materials()
for part in (b, *halves, i, h, e, f):
	data = part.build(s, DETAIL)
	print("PART", part.name, len(data["p"]), flush=True)
	obj = make_object(part.name, data, rig, look[part.name.split("_")[0]])
	if part is f:
		obj.visible_shadow = False
for k, data in enumerate(sheets):
	make_object("Cloth%d" % k, data, rig, look["Cloth"])

from challenge_boss_motion import animate
bpy.context.scene["creep_info"] = json.dumps(animate(s))
bpy.ops.wm.save_as_mainfile(filepath=OUT, compress=True)
print("BUILT", OUT)
