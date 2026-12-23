# "Tumulus" (boss): a burial mound that got up and walks on its
# knuckles. On its back stands the stone chamber it was built
# around.
import json
import math
import os
import sys

import bpy
import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import sculpt
from sculpt import *

args = sys.argv[sys.argv.index("--") + 1:]
OUT = args[0]
DETAIL = float(args[1]) if len(args) > 1 else 1.0

clean_scene()

SKIN = (0.215, 0.130, 0.215)
SKIN_DARK = (0.070, 0.045, 0.075)
FLESH = (0.36, 0.08, 0.14)
BONE = (0.58, 0.48, 0.31)
EARTH = (0.105, 0.070, 0.042)
GRASS = (0.19, 0.21, 0.075)
STONE = (0.27, 0.27, 0.275)
ROOT = (0.20, 0.125, 0.070)
CLAW = (0.075, 0.06, 0.055)

s = Skeleton()
s.add("hips", (0, 0.58, 1.02), (0, 0.32, 1.18))
s.add("chest", (0, 0.32, 1.18), (0, -0.28, 1.48), "hips")
s.add("mound", (0, 0.15, 1.55), (0, 0.20, 2.30), "chest")
s.add("earth", (0, 0.16, 1.62), (0, 0.16, 2.10), "mound")
s.add("tomb", (0, 0.16, 1.85), (0, 0.16, 2.60), "mound")
# bone, middle, half size, turn
TOMB = [("wall1", (-0.235, 0.16, 2.16), (0.085, 0.215, 0.33), (4, -5, 6)), ("wall2", (0.235, 0.16, 2.14), (0.090, 0.205, 0.32), (-3, 6, -8)),
	("wall3", (0.0, 0.40, 2.12), (0.215, 0.070, 0.30), (-5, 0, 2)), ("cap", (0.01, 0.13, 2.545), (0.435, 0.330, 0.095), (-7, 5, 8))]
RING = [("stone1", (-0.52, -0.16, 1.90), (0.095, 0.060, 0.26), (14, -20, 30)), ("stone2", (0.54, -0.12, 1.90), (0.100, 0.060, 0.30), (12, 18, -25)),
	("stone3", (-0.62, 0.34, 1.86), (0.105, 0.065, 0.32), (-8, -24, 75)), ("stone4", (0.62, 0.40, 1.84), (0.095, 0.060, 0.25), (-12, 22, -70)),
	("stone5", (-0.30, 0.74, 1.82), (0.110, 0.065, 0.30), (-26, -8, 160)), ("stone6", (0.30, 0.76, 1.80), (0.100, 0.060, 0.35), (-28, 10, 200))]
for bone, at, _, _ in TOMB:
	s.add(bone, at, (at[0], at[1], at[2] + 0.2), "tomb")
for bone, at, _, _ in RING:
	s.add(bone, at, (at[0], at[1], at[2] + 0.2), "mound")
# Lumps of earth inside the mound, seen only when it bursts
CLODS = [(0.21 * math.cos(2.4 * i) * (1 + 0.06 * i), 0.20 + 0.21 * math.sin(2.4 * i) * (1 + 0.06 * i), 1.52 + 0.05 * (i % 3), 0.055 + 0.018 * (i % 4)) for i in range(12)]
for i, (x, y, z, r) in enumerate(CLODS):
	s.add("clod%d" % i, (x, y, z), (x, y, z + 0.1), "chest")
s.add("neck", (0, -0.36, 1.42), (0, -0.62, 1.40), "chest")
s.add("head", (0, -0.62, 1.40), (0, -1.05, 1.30), "neck")
s.add("jaw", (0, -0.68, 1.22), (0, -1.00, 1.02), "head")
s.add("beard", (0, -0.86, 1.05), (0, -0.90, 0.62), "jaw")
s.add("arm.L", (0.50, -0.24, 1.46), (0.86, -0.02, 0.92), "chest", True)
s.add("fore.L", (0.86, -0.02, 0.92), (0.82, -0.36, 0.30), "arm.L", True)
s.add("hand.L", (0.82, -0.36, 0.30), (0.83, -0.46, 0.04), "fore.L", True)
s.add("thigh.L", (0.26, 0.60, 0.96), (0.45, 0.34, 0.54), "hips", True)
s.add("shin.L", (0.45, 0.34, 0.54), (0.40, 0.66, 0.16), "thigh.L", True)
s.add("foot.L", (0.40, 0.66, 0.16), (0.43, 0.36, 0.04), "shin.L", True)
s.add("roots.L", (0.34, 0.15, 0.98), (0.36, 0.17, 0.62), "chest", True)

# ------------------------------------------------------------ body
b = Part("Skin", 0.0115, SKIN)
b.ell("chest", (0, -0.12, 1.36), (0.52, 0.46, 0.42), (-14, 0, 0), k=0.12)
b.ell("chest", (0, 0.20, 1.30), (0.46, 0.44, 0.36), k=0.12)
b.ell("hips", (0, 0.52, 1.06), (0.36, 0.32, 0.29), k=0.10)
b.ell("chest", (0, 0.02, 1.06), (0.36, 0.46, 0.20), k=0.10)
b.ell("chest", (0.25, -0.38, 1.28), (0.24, 0.17, 0.22), (0, 0, -20), k=0.045, mir=True)
b.cone("neck", (0, -0.34, 1.46), (0, -0.66, 1.42), 0.27, 0.20, k=0.10)
b.cone("neck", (0.26, -0.26, 1.60), (0.12, -0.62, 1.50), 0.13, 0.09, k=0.06, mir=True)
b.ell("head", (0, -0.74, 1.40), (0.205, 0.20, 0.185), k=0.06)
b.cone("jaw", (0.165, -0.68, 1.23), (0.115, -0.96, 1.115), 0.080, 0.062, k=0.04, mir=True)
b.cone("jaw", (0.115, -0.965, 1.11), (-0.115, -0.965, 1.11), 0.066, 0.066, k=0.03)
b.cone("jaw", (0, -0.70, 1.16), (0, -0.90, 1.10), 0.11, 0.08, k=0.05)
# arms like gateposts
b.ell("arm.L", (0.54, -0.22, 1.42), (0.25, 0.27, 0.27), (0, 20, 0), k=0.06, mir=True)
b.cone("arm.L", (0.52, -0.22, 1.42), (0.85, -0.03, 0.95), 0.20, 0.145, k=0.06, mir=True)
b.ell("arm.L", (0.72, -0.20, 1.19), (0.13, 0.13, 0.23), (-8, -32, 0), k=0.030, mir=True)
b.ell("arm.L", (0.71, 0.02, 1.16), (0.14, 0.13, 0.24), (18, -32, 0), k=0.030, mir=True)
b.ell("fore.L", (0.86, 0.0, 0.92), (0.135, 0.13, 0.13), k=0.04, mir=True)
b.cone("fore.L", (0.86, -0.04, 0.90), (0.82, -0.35, 0.32), 0.165, 0.135, k=0.05, mir=True)
b.ell("fore.L", (0.93, -0.12, 0.72), (0.12, 0.16, 0.23), (28, 0, 0), k=0.028, mir=True)
b.ell("fore.L", (0.78, -0.16, 0.70), (0.11, 0.15, 0.22), (28, 0, 0), k=0.028, mir=True)
b.ell("hand.L", (0.82, -0.40, 0.21), (0.155, 0.145, 0.150), k=0.05, mir=True)
for i in range(4):
	x = 0.70 + 0.083 * i
	b.tube("hand.L", [(x, -0.44, 0.25), (x + 0.004, -0.57, 0.16), (x + 0.004, -0.53, 0.055), (x, -0.42, 0.050)], [0.066, 0.064, 0.056, 0.044], 9, k=0.016, mir=True)
	b.ell("hand.L", (x, -0.560, 0.175), 0.064, k=0.014, mir=True)
b.tube("hand.L", [(0.68, -0.34, 0.27), (0.615, -0.44, 0.19), (0.640, -0.53, 0.10)], [0.066, 0.056, 0.040], 7, k=0.02, mir=True)
# short hind legs
b.cone("thigh.L", (0.24, 0.58, 0.96), (0.44, 0.36, 0.58), 0.225, 0.140, k=0.07, mir=True)
b.ell("thigh.L", (0.40, 0.44, 0.80), (0.15, 0.19, 0.20), (-30, -20, 0), k=0.035, mir=True)
b.ell("shin.L", (0.45, 0.34, 0.55), (0.105, 0.095, 0.105), k=0.03, mir=True)
b.cone("shin.L", (0.45, 0.37, 0.53), (0.40, 0.64, 0.20), 0.125, 0.085, k=0.04, mir=True)
b.ell("shin.L", (0.42, 0.55, 0.42), (0.095, 0.105, 0.14), (35, 0, 0), k=0.03, mir=True)
b.ell("foot.L", (0.40, 0.67, 0.12), (0.095, 0.105, 0.11), k=0.04, mir=True)
b.cone("foot.L", (0.40, 0.62, 0.12), (0.43, 0.42, 0.075), 0.095, 0.095, k=0.04, mir=True, flat_dir=(0, 0, 1), flat=0.75)
for dx in (-0.085, 0.0, 0.080):
	b.cone("foot.L", (0.43 + dx * 0.6, 0.42, 0.07), (0.43 + dx * 1.2, 0.30, 0.045), 0.055, 0.046, k=0.02, mir=True)
# folds, a torn side with the ribs open
for z in (1.13, 1.26):
	b.cut(Cone((0.30, -0.50, z), (0, -0.56, z - 0.04), 0.014, 0.018), 0.05, True)
b.cut(Ell((-0.46, 0.14, 1.20), (0.15, 0.24, 0.20), (0, 14, 0)), 0.05, color=(0.17, 0.025, 0.05))
b.cut(Ell((0.47, 0.22, 1.16), (0.12, 0.18, 0.16), (0, -14, 0)), 0.05, color=(0.17, 0.025, 0.05))
b.paint(Ell((0, 0.0, 0.96), (0.40, 0.60, 0.14)), (0.42, 0.27, 0.36), 0.18, 0.6)
b.paint(Ell((0.82, -0.46, 0.14), (0.26, 0.26, 0.20)), SKIN_DARK, 0.20, 0.85, True)
b.paint(Ell((0.42, 0.44, 0.06), (0.20, 0.36, 0.14)), SKIN_DARK, 0.18, 0.85, True)
b.paint(Ell((0, -0.95, 1.20), (0.17, 0.12, 0.08)), FLESH, 0.06, 0.8)


def skin_detail(p, n, color, cavity, edge):
	limb = smoothstep(0.50, 0.68, np.abs(p[:, 0]))
	wrinkle = ridged(p * np.array([1.0, 1.0, 2.6]), 3.6, 3, 3)
	d = 0.012 * fbm(p, 5, 3, 12) - 0.019 * smoothstep(0.60, 0.95, wrinkle) * (1 - 0.45 * limb)
	d += 0.010 * (ridged(p * np.array([2.6, 2.6, 0.7]), 6.0, 2, 8) - 0.5) * limb
	f1, f2, cid = cells(p, 8, 4)
	warts = smoothstep(0.32, 0.05, f1) * (cid > 0.82)
	d += 0.020 * warts
	rot = smoothstep(0.08, 0.36, fbm(p, 1.9, 4, 40)) * 0.55
	color = color * (1 - rot[:, None]) + np.array([0.26, 0.065, 0.10]) * rot[:, None]
	pale = smoothstep(0.10, 0.42, fbm(p, 2.6, 4, 71)) * 0.55
	color = color * (1 - pale[:, None]) + np.array([0.36, 0.29, 0.31]) * pale[:, None]
	veins = smoothstep(0.94, 0.995, ridged(p + 0.06 * noise(p, 4, 9)[:, None], 2.8, 1, 21))
	d += 0.010 * veins
	color = color * (1 - 0.5 * veins[:, None]) + np.array([0.10, 0.04, 0.16]) * 0.5 * veins[:, None]
#	Earth still clings to it from above
	soil = smoothstep(0.05, 0.5, fbm(p, 4, 4, 5) + 0.6 * n[:, 2] - 0.12 + 0.6 * (p[:, 2] - 1.45)) * 0.9
	color = color * (1 - soil[:, None]) + np.array(EARTH) * soil[:, None]
	color = color * (0.62 + 0.45 * smoothstep(0.1, 1.3, p[:, 2]))[:, None]
	return d.astype(F), color, np.zeros(len(p), dtype=F)


b.displace = skin_detail

# --------------------------------------- the mound, with its grass
g = Part("Earth", 0.0120, EARTH)
g.ell("earth", (0, 0.16, 1.62), (0.66, 0.68, 0.42), (-6, 0, 0), k=0.10)
g.ell("earth", (0.05, 0.36, 1.66), (0.52, 0.48, 0.42), k=0.12)
g.ell("earth", (-0.22, -0.16, 1.70), (0.36, 0.32, 0.24), k=0.10)
g.ell("earth", (0.30, -0.10, 1.66), (0.32, 0.30, 0.24), k=0.10)
rng = np.random.default_rng(3)
for i in range(46):
	a = rng.uniform(0, 2 * math.pi)
	r = 0.60 + rng.uniform(-0.04, 0.08)
	x, y, z = r * math.sin(a), 0.18 + r * math.cos(a), 1.60 + rng.uniform(-0.12, 0.10)
	l = rng.uniform(0.10, 0.26)
	g.tube("earth", [(x * 0.96, 0.18 + (y - 0.18) * 0.96, z), (x * 1.10, 0.18 + (y - 0.18) * 1.10, z - l * 0.35), (x * 1.12, 0.18 + (y - 0.18) * 1.12, z - l)], [0.040, 0.030, 0.006], 6, k=0.03)


def earth_detail(p, n, color, cavity, edge):
	d = 0.030 * fbm(p, 5, 4, 3) + 0.012 * ridged(p, 14, 2, 5)
	top = smoothstep(0.15, 0.75, n[:, 2] + 0.55 * fbm(p, 4, 3, 7))
	tufts = top * smoothstep(-0.15, 0.4, noise(p * np.array([1, 1, 0.3]), 26, 9))
	d += 0.030 * tufts
	color = color * (0.6 + 0.9 * np.clip(0.5 + fbm(p, 7, 4, 2), 0, 1))[:, None]
	grass = np.array(GRASS) * (0.55 + 0.9 * np.clip(0.5 + noise(p, 13, 31), 0, 1))[:, None]
	a = np.clip(0.35 * top + 0.65 * tufts, 0, 0.95)[:, None]
	return d.astype(F), color * (1 - a) + grass * a, np.zeros(len(p), dtype=F)


g.displace = earth_detail
clods = []
for i, (x, y, z, r) in enumerate(CLODS):
	part = Part("Earth_clod%d" % i, 0.0110, EARTH)
	part.ell("clod%d" % i, (x, y, z), (r, r * 0.85, r * 0.75), (20 * i, 35 * i, 0), k=0.0)
	part.displace = earth_detail
	clods.append(part)

# ------------------------------------ the dolmen and standing stones
# Each stone is a piece of its own, so that all can break apart
stones = []


def slab(bone, at, half, rot):
	part = Part("Stone_" + bone, 0.0105, STONE)
	part.box(bone, at, half, sculpt.euler(*rot), 0.035, k=0.0)
	stones.append(part)


for bone, at, half, rot in TOMB + RING:
	slab(bone, at, half, rot)
t = Part("Stone_small", 0.0105, STONE)
stones.append(t)
for x, y, z, r in [(-0.18, -0.36, 1.86, 0.09), (0.16, -0.40, 1.84, 0.07), (0.44, 0.62, 1.88, 0.08), (-0.52, 0.60, 1.84, 0.075)]:
	t.ell("earth", (x, y, z), (r, r * 0.8, r * 0.65), (10, 20, 30), k=0.0)


def stone_detail(p, n, color, cavity, edge):
	f1, f2, cid = cells(p, 4.5, 9)
	d = 0.016 * fbm(p, 6, 4, 3) - 0.014 * smoothstep(0.30, 0.0, f2 - f1) * (cid > 0.6)
	d -= 0.034 * smoothstep(0.35, 0.7, edge) * smoothstep(0.0, 0.35, noise(p, 9, 4))
	moss = smoothstep(0.05, 0.4, fbm(p, 3, 4, 55) + 0.40 * n[:, 2] + 0.25 * cavity - 0.10)
	d += 0.012 * moss * (0.6 + 0.6 * noise(p, 34, 6))
	color = color * (0.75 + 0.55 * fbm(p, 4, 4, 8))[:, None]
	color = color * (1 - moss[:, None] * 0.8) + np.array(GRASS) * 0.8 * moss[:, None] * 0.8
#	The chamber is black inside
	inside = smoothstep(0.30, 0.10, np.sqrt(p[:, 0] ** 2 + (p[:, 1] - 0.13) ** 2)) * smoothstep(1.80, 1.95, p[:, 2]) * smoothstep(2.52, 2.40, p[:, 2])
	return d.astype(F), color * (1 - 0.88 * inside)[:, None], np.zeros(len(p), dtype=F)


for part in stones:
	part.displace = stone_detail

# ----------------------------------- the giant's face, ribs, claws
h = Part("Bone", 0.0075, BONE)
h.ell("head", (0, -0.80, 1.44), (0.215, 0.185, 0.185), (8, 0, 0), k=0.04)
h.cone("head", (0.165, -0.905, 1.475), (0.035, -0.975, 1.465), 0.055, 0.050, k=0.03, mir=True)
h.ell("head", (0, -0.945, 1.33), (0.125, 0.075, 0.095), k=0.05)
h.cone("head", (0.185, -0.86, 1.34), (0.095, -0.965, 1.315), 0.045, 0.036, k=0.03, mir=True)
h.cut(Ell((0.088, -0.985, 1.395), (0.062, 0.085, 0.050), (0, 14, 0)), 0.018, True, (0.03, 0.012, 0.02))
h.cut(Ell((0.020, -1.020, 1.315), (0.018, 0.045, 0.036), (0, 14, 0)), 0.012, True, (0.03, 0.012, 0.02))
h.cut(Cone((0.03, -0.92, 1.60), (0.10, -0.86, 1.62), 0.010, 0.007), 0.01, color=(0.06, 0.03, 0.03))
h.cut(Cone((0.10, -0.86, 1.62), (0.13, -0.72, 1.60), 0.009, 0.004), 0.01, color=(0.06, 0.03, 0.03))
for i in range(5):
	a = math.radians(8 + 19 * i)
	x, y = 0.108 * math.sin(a), -0.905 - 0.105 * math.cos(a)
	h.cone("head", (x, y, 1.265), (x * 1.03, y, 1.195), 0.022, 0.014, k=0.005, mir=True)
	h.cone("jaw", (x * 1.05, y - 0.006, 1.140), (x * 1.08, y - 0.008, 1.200 + (0.09 if i == 2 else 0)), 0.022, 0.012 if i != 2 else 0.005, k=0.005, mir=True)
for i in range(5):
	y = -0.02 + 0.092 * i
	h.tube("chest", [(-0.44, y, 1.40), (-0.545, y - 0.015, 1.22), (-0.44, y - 0.05, 1.03)], [0.022, 0.028, 0.020], 8, k=0.004)
for i in range(4):
	y = 0.09 + 0.090 * i
	h.tube("chest", [(0.45, y, 1.34), (0.535, y - 0.015, 1.18), (0.44, y - 0.05, 1.02)], [0.020, 0.026, 0.018], 8, k=0.004)
for dx in (-0.085, 0.0, 0.080):
	x = 0.43 + dx * 1.2
	h.tube("foot.L", [(x, 0.30, 0.060), (x, 0.245, 0.050), (x, 0.215, 0.016)], [0.036, 0.030, 0.008], 6, mir=True, color=CLAW, tip_color=(0.26, 0.20, 0.13))
for i, (y, z, l) in enumerate([(0.10, 0.96, 0.20), (0.06, 0.80, 0.17), (0.00, 0.66, 0.14)]):
	h.tube("fore.L", [(0.95, y - 0.02, z), (1.04, y + 0.06, z + 0.04), (1.05, y + 0.06 + l * 0.6, z + 0.04 + l * 0.5)], [0.050, 0.038, 0.006], 9, mir=True, color=(0.36, 0.28, 0.18), tip_color=(0.70, 0.60, 0.42))
h.displace = lambda p, n, color, cavity, edge: ((0.005 * fbm(p, 14, 3, 3)).astype(F), color * (0.62 + 0.70 * np.clip(0.5 + fbm(p, 6, 4, 2), 0, 1))[:, None], np.zeros(len(p), dtype=F))

e = Part("Eyes", 0.005, (0.08, 0.02, 0.12))
e.ell("head", (0.082, -0.950, 1.392), 0.026, mir=True, k=0.0)
e.displace = lambda p, n, color, cavity, edge: (np.zeros(len(p), dtype=F), color, np.ones(len(p), dtype=F))

# --------------------------------------------- roots: beard and belly
r = Part("Roots", 0.0080, ROOT)
rng = np.random.default_rng(12)


def root(bones, start, drop, spread, width, seed_side=0.0):
	x, y, z = start
	pts = [(x, y, z)]
	for k in (0.35, 0.7, 1.0):
		pts.append((x + spread[0] * k + rng.uniform(-0.05, 0.05), y + spread[1] * k + rng.uniform(-0.04, 0.04), z - drop * k))
	r.tube(bones, pts, [width, width * 0.75, width * 0.45, width * 0.12], 11, k=0.012)


for i in range(11):
	a = math.radians(-75 + 15 * i)
	root(["jaw", "beard"], (0.15 * math.sin(a), -0.86 - 0.11 * math.cos(a), 1.10), rng.uniform(0.28, 0.58) * (1 - 0.4 * abs(math.sin(a))), (0.05 * math.sin(a), 0.02), 0.030)
for side, name in ((1, "roots.L"), (-1, "roots.R")):
	for i in range(7):
		root(name, (side * rng.uniform(0.20, 0.46), rng.uniform(-0.15, 0.45), 1.05), rng.uniform(0.25, 0.50), (side * 0.03, 0.03), 0.028)
for side in (1, -1):
	bone = "fore.L" if side > 0 else "fore.R"
	for turn in range(2):
		pts = []
		for k in range(9):
			f = k / 8
			a = f * 5.0 + turn * 3.1
			c = np.array([lerp(0.86, 0.82, f), lerp(-0.04, -0.34, f), lerp(0.88, 0.34, f)])
			rr = lerp(0.205, 0.150, f)
			pts.append((side * (c[0] + rr * math.cos(a)), c[1] + rr * math.sin(a) * 0.95, c[2] + 0.05 * math.sin(a)))
		r.tube(bone, pts, [0.010, 0.030, 0.026, 0.024, 0.008], 26, k=0.01)
r.displace = lambda p, n, color, cavity, edge: ((0.005 * fbm(p, 16, 3, 3)).astype(F), color * (0.55 + 0.9 * np.clip(0.5 + fbm(p, 9, 3, 2), 0, 1))[:, None], np.zeros(len(p), dtype=F))

rig = s.build()
materials = {
	"Skin": make_material("Skin", blotch=0.4, blotch_scale=3.5, spots=0.35, spot_color=(0.06, 0.03, 0.07), fold_color=(0.025, 0.010, 0.030), edge_color=(0.66, 0.54, 0.66), edge=0.42, roughness=0.55, bump=0.5, bump_scale=32, cells_bump=0.15, cells_scale=38, subsurface=0.08),
	"Earth": make_material("Earth", blotch=0.45, blotch_scale=5, spots=0.3, spot_color=(0.04, 0.03, 0.02), fold_color=(0.015, 0.010, 0.007), edge_color=(0.36, 0.33, 0.17), edge=0.4, roughness=0.95, bump=0.9, bump_scale=36, specular=0.1),
	"Stone": make_material("Stone", blotch=0.4, blotch_scale=4, spots=0.4, spot_color=(0.10, 0.10, 0.09), fold_color=(0.02, 0.02, 0.018), edge_color=(0.76, 0.75, 0.70), edge=0.5, roughness=0.85, bump=0.8, bump_scale=22, specular=0.2),
	"Bone": make_material("Bone", blotch=0.45, blotch_scale=7, spots=0.3, spot_color=(0.14, 0.09, 0.05), fold_color=(0.05, 0.028, 0.025), edge_color=(0.94, 0.87, 0.68), edge=0.4, roughness=0.55, bump=0.45, bump_scale=48),
	"Eyes": make_material("Eyes", blotch=0, spots=0, fold=0, edge=0, glow=(0.55, 0.10, 1.0), glow_strength=3.2),
	"Roots": make_material("Roots", blotch=0.45, blotch_scale=9, spots=0.3, fold_color=(0.03, 0.017, 0.010), edge_color=(0.50, 0.37, 0.23), edge=0.45, roughness=0.9, bump=0.7, bump_scale=60, specular=0.1),
}
for part in (b, g, *clods, *stones, h, e, r):
	data = part.build(s, DETAIL)
	print("PART", part.name, len(data["p"]), flush=True)
	make_object(part.name, data, rig, materials[part.name.split("_")[0]])

from boss_motion import animate
bpy.context.scene["creep_info"] = json.dumps(animate(s))
bpy.ops.wm.save_as_mainfile(filepath=OUT, compress=True)
print("BUILT", OUT)
