# "Shroudwing" (air): a starved flyer whose wings are its own
# burial shroud, stretched over long bare fingers.
import json
import math
import os
import sys

import bpy
import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from sculpt import *

args = sys.argv[sys.argv.index("--") + 1:]
OUT = args[0]
DETAIL = float(args[1]) if len(args) > 1 else 1.0

clean_scene()

SKIN = (0.22, 0.14, 0.13)
SKIN_DARK = (0.075, 0.045, 0.055)
FLESH = (0.36, 0.07, 0.05)
BONE = (0.55, 0.45, 0.28)
CLAW = (0.06, 0.05, 0.04)
SHROUD = (0.40, 0.045, 0.050)
FRAY = (0.62, 0.36, 0.24)

s = Skeleton()
s.add("hips", (0, 0.34, 0.80), (0, 0.14, 0.92))
s.add("chest", (0, 0.14, 0.92), (0, -0.20, 1.04), "hips")
s.add("neck", (0, -0.20, 1.05), (0, -0.44, 1.17), "chest")
s.add("neck2", (0, -0.44, 1.17), (0, -0.62, 1.15), "neck")
s.add("head", (0, -0.62, 1.15), (0, -1.02, 0.98), "neck2")
s.add("jaw", (0, -0.64, 1.07), (0, -0.96, 0.92), "head")
s.add("tail", (0, 0.40, 0.76), (0, 0.72, 0.66), "hips")
s.add("tail2", (0, 0.72, 0.66), (0, 1.02, 0.66), "tail")
s.add("tail3", (0, 1.02, 0.66), (0, 1.30, 0.76), "tail2")
SHOULDER, ELBOW, WRIST = (0.14, -0.10, 1.05), (0.50, 0.08, 1.17), (0.86, -0.22, 1.25)
FINGERS = {
	"f1": [WRIST, (1.24, -0.27, 1.30), (1.62, -0.04, 1.23)],
	"f2": [WRIST, (1.16, 0.08, 1.23), (1.38, 0.50, 1.10)],
	"f3": [WRIST, (0.94, 0.30, 1.17), (0.97, 0.78, 1.01)],
}
s.add("arm.L", SHOULDER, ELBOW, "chest", True)
s.add("fore.L", ELBOW, WRIST, "arm.L", True)
for name, (a, m, z) in FINGERS.items():
	s.add(name + "a.L", a, m, "fore.L", True)
	s.add(name + "b.L", m, z, name + "a.L", True)
FLAG = [ELBOW, (0.50, 0.40, 1.05), (0.50, 0.74, 0.90)]
s.add("flag.L", ELBOW, FLAG[2], "arm.L", True)
s.add("thigh.L", (0.09, 0.34, 0.78), (0.17, 0.22, 0.57), "hips", True)
s.add("shin.L", (0.17, 0.22, 0.57), (0.15, 0.42, 0.36), "thigh.L", True)
s.add("foot.L", (0.15, 0.42, 0.36), (0.15, 0.36, 0.20), "shin.L", True)

b = Part("Skin", 0.0062, SKIN)
b.ell("chest", (0, -0.03, 0.99), (0.150, 0.235, 0.165), (-20, 0, 0), k=0.05)
b.cone("chest", (0, -0.17, 0.90), (0, 0.07, 0.80), 0.045, 0.035, k=0.05)
b.ell("hips", (0, 0.20, 0.89), (0.085, 0.17, 0.085), (-28, 0, 0), k=0.05)
b.ell("hips", (0, 0.36, 0.79), (0.105, 0.115, 0.095), (-20, 0, 0), k=0.04)
b.ell("chest", (0.10, -0.12, 0.99), (0.085, 0.12, 0.13), (0, -20, 0), k=0.03, mir=True)
b.ell("chest", (0.10, 0.02, 1.10), (0.09, 0.15, 0.055), (-20, 18, 0), k=0.03, mir=True)
b.ell("arm.L", (0.155, -0.09, 1.05), (0.085, 0.085, 0.08), k=0.035, mir=True)
b.cone("arm.L", (0.15, -0.09, 1.05), (0.49, 0.075, 1.17), 0.062, 0.034, k=0.03, mir=True)
b.ell("arm.L", (0.29, -0.02, 1.115), (0.11, 0.050, 0.052), (0, -18, 26), k=0.02, mir=True)
b.ell("arm.L", (0.50, 0.08, 1.17), 0.040, k=0.02, mir=True)
b.cone("fore.L", (0.50, 0.07, 1.17), (0.85, -0.21, 1.25), 0.038, 0.026, k=0.02, mir=True)
b.ell("fore.L", (0.60, -0.005, 1.20), (0.10, 0.038, 0.040), (0, -10, -38), k=0.015, mir=True)
b.ell("fore.L", (0.86, -0.22, 1.25), 0.034, k=0.015, mir=True)
b.tube(["neck", "neck2"], [(0, -0.15, 1.04), (0, -0.32, 1.12), (0, -0.48, 1.185), (0, -0.65, 1.145)], [0.105, 0.072, 0.058, 0.066], 12, k=0.04)
for i in range(3):
	b.tube(["neck", "neck2"], [(0.05, -0.16, 1.00 + i * 0.025), (0.055, -0.34, 1.085 + i * 0.03), (0.045, -0.58, 1.11 + i * 0.03)], [0.016, 0.014, 0.012], 8, k=0.02, mir=True)
b.tube(["tail", "tail2", "tail3"], [(0, 0.38, 0.79), (0, 0.72, 0.665), (0, 1.02, 0.665), (0, 1.30, 0.76)], [0.070, 0.040, 0.024, 0.010], 18, k=0.04, tip_color=SKIN_DARK)
b.ell("thigh.L", (0.115, 0.30, 0.71), (0.060, 0.080, 0.125), (28, 0, 0), k=0.03, mir=True)
b.cone("thigh.L", (0.09, 0.33, 0.77), (0.165, 0.225, 0.58), 0.065, 0.036, k=0.03, mir=True)
b.cone("shin.L", (0.17, 0.225, 0.57), (0.15, 0.415, 0.37), 0.036, 0.020, k=0.02, mir=True)
b.ell("shin.L", (0.165, 0.30, 0.51), (0.030, 0.055, 0.045), (-45, 0, 0), k=0.015, mir=True)
TOES = [(-0.055, -0.11, 0.0), (0.0, -0.14, 0.0), (0.055, -0.11, 0.0), (0.0, 0.095, 0.01)]
for dx, dy, dz in TOES:
	b.tube("foot.L", [(0.15, 0.415, 0.355), (0.15 + dx * 0.7, 0.39 + dy * 0.55, 0.305), (0.15 + dx * 1.1, 0.385 + dy, 0.245)], [0.026, 0.021, 0.015], 7, k=0.012, mir=True)
for i, q in enumerate(curve([(0, -0.40, 1.225), (0, -0.16, 1.16), (0, 0.12, 1.045), (0, 0.40, 0.875)], 11)):
	t = i / 11
	b.ell("neck" if t < 0.2 else "chest" if t < 0.66 else "hips", q, (0.017, 0.022, 0.030), k=0.018)
b.paint(Ell((0, 0.05, 1.12), (0.2, 0.7, 0.10)), SKIN_DARK, 0.09, 0.6)
b.paint(Ell((0.10, -0.10, 0.92), (0.10, 0.20, 0.10)), FLESH, 0.07, 0.6, True)
b.paint(Ell((0, -0.64, 1.13), 0.08), FLESH, 0.05, 0.8)
b.paint(Ell((0.15, 0.38, 0.33), (0.10, 0.18, 0.12)), SKIN_DARK, 0.08, 0.9, True)


def skin_detail(p, n, color, cavity, edge):
	d = 0.004 * fbm(p, 13, 3, 2) - 0.007 * smoothstep(0.55, 1.0, ridged(p * np.array([1.0, 2.0, 0.8]), 10, 2, 4))
	raw = smoothstep(0.12, 0.40, fbm(p, 5, 3, 9)) * 0.7
	color = color * (1 - raw[:, None]) + np.array([0.24, 0.05, 0.035]) * raw[:, None]
	pale = smoothstep(0.15, 0.45, fbm(p, 8, 3, 29)) * 0.45
	color = color * (1 - pale[:, None]) + np.array([0.38, 0.28, 0.20]) * pale[:, None]
	return (d - 0.004 * raw).astype(F), color, np.zeros(len(p), dtype=F)


b.displace = skin_detail

# --------------------------------------------- bones: skull, ribs, wings
h = Part("Bone", 0.0045, BONE)
# a long skull, half bird and half horse
h.ell("head", (0, -0.675, 1.160), (0.090, 0.115, 0.082), (18, 0, 0), k=0.03)
h.tube("head", [(0, -0.70, 1.150), (0, -0.84, 1.095), (0, -0.97, 1.020), (0, -1.050, 0.925)], [0.074, 0.050, 0.038, 0.007], 12, k=0.035)
h.cone("head", (0.070, -0.665, 1.190), (0.043, -0.800, 1.143), 0.027, 0.019, k=0.02, mir=True)
h.cone("head", (0.074, -0.640, 1.115), (0.040, -0.830, 1.060), 0.021, 0.014, k=0.015, mir=True)
h.cut(Ell((0.068, -0.728, 1.142), (0.032, 0.040, 0.029), (18, 0, 0)), 0.012, True, (0.03, 0.012, 0.01))
h.cut(Ell((0.031, -0.905, 1.077), (0.012, 0.040, 0.010), (28, 0, 0)), 0.008, True, (0.05, 0.02, 0.015))
h.cut(Cone((0, -0.60, 1.250), (0, -0.82, 1.158), 0.007, 0.004), 0.012, color=(0.12, 0.07, 0.03))
for i in range(6):
	t = i / 5
	y, z = lerp(-0.760, -0.965, t), lerp(1.075, 0.985, t)
	h.cone("head", (0.034 - 0.014 * t, y, z), (0.036 - 0.014 * t, y - 0.012, z - 0.040 + 0.014 * t), 0.0085, 0.002, k=0.004, mir=True)
	h.cone("jaw", (0.030 - 0.012 * t, y + 0.012, z - 0.085), (0.033 - 0.012 * t, y - 0.002, z - 0.050), 0.0075, 0.002, k=0.004, mir=True)
h.tube("jaw", [(0.060, -0.640, 1.085), (0.040, -0.76, 0.998), (0.018, -0.94, 0.905), (0.0, -1.000, 0.880)], [0.021, 0.019, 0.016, 0.010], 9, k=0.01, mir=True)
# swept back horns, one of them broken
h.tube("head", [(0.052, -0.625, 1.205), (0.105, -0.50, 1.290), (0.150, -0.33, 1.310), (0.165, -0.19, 1.365)], [0.028, 0.025, 0.018, 0.003], 14, k=0.012, color=(0.20, 0.15, 0.09), tip_color=(0.62, 0.52, 0.34))
h.tube("head", [(-0.052, -0.625, 1.205), (-0.105, -0.50, 1.290), (-0.135, -0.40, 1.305)], [0.028, 0.025, 0.019], 9, k=0.012, color=(0.20, 0.15, 0.09), tip_color=(0.50, 0.40, 0.24))
for i in range(6):
	y, z = -0.155 + i * 0.058, 1.060 - i * 0.024
	h.tube("chest", [(0.055, y + 0.02, z + 0.060), (0.152 - 0.007 * i, y - 0.005, z - 0.030), (0.112 - 0.006 * i, y - 0.045, z - 0.130), (0.022, y - 0.065, z - 0.180)], [0.010, 0.0145, 0.013, 0.009], 10, mir=True, k=0.004)
# wing fingers: long bare bones with knuckles
for name, (a, m, z) in FINGERS.items():
	a, m, z = np.array(a), np.array(m), np.array(z)
	h.tube(name + "a.L", [a, (a + m) / 2 + np.array([0, -0.015, 0.012]), m], [0.024, 0.016, 0.019], 8, mir=True, k=0.008)
	h.tube(name + "b.L", [m, (m + z) / 2 + np.array([0.012, -0.010, 0.02]), z], [0.019, 0.012, 0.003], 9, mir=True, k=0.008)
	h.ell(name + "a.L", m, 0.025, mir=True, k=0.01)
h.tube("fore.L", [(0.86, -0.23, 1.255), (0.875, -0.33, 1.320), (0.865, -0.42, 1.300)], [0.026, 0.020, 0.003], 9, mir=True, k=0.01, color=CLAW, tip_color=(0.30, 0.24, 0.15))
h.tube("arm.L", [(0.50, 0.085, 1.185), (0.505, 0.13, 1.25), (0.50, 0.19, 1.285)], [0.020, 0.014, 0.003], 6, mir=True, k=0.01)
for dx, dy, dz in TOES:
	x, y = 0.15 + dx * 1.1, 0.385 + dy
	side = 1 if dy > 0 else -1
	h.tube("foot.L", [(x, y, 0.252), (x + dx * 0.15, y + side * 0.022, 0.200), (x, y - side * 0.012, 0.145)], [0.017, 0.0135, 0.002], 7, mir=True, color=CLAW, tip_color=(0.30, 0.24, 0.15))
# bone blade at the end of the tail
h.tube("tail3", [(0, 1.27, 0.75), (0, 1.38, 0.80), (0, 1.52, 0.90)], [0.022, 0.055, 0.004], 9, flat_dir=(1, 0, 0), flat=0.3, k=0.005)
h.displace = lambda p, n, color, cavity, edge: ((0.0025 * fbm(p, 26, 3, 3)).astype(F), color * (0.72 + 0.55 * np.clip(0.5 + fbm(p, 11, 3, 2), 0, 1))[:, None], np.zeros(len(p), dtype=F))

e = Part("Eyes", 0.003, (0.10, 0.02, 0.01))
e.ell("head", (0.060, -0.730, 1.142), 0.018, mir=True, k=0.0)
e.displace = lambda p, n, color, cavity, edge: (np.zeros(len(p), dtype=F), color, np.ones(len(p), dtype=F))

# ----------------------------------------------- the shroud: rags
r = Part("Rags", 0.0055, SHROUD)
rng = np.random.default_rng(8)


def rag(bone, start, direction, length, width):
	a = np.array(start, dtype=float)
	d = np.array(direction, dtype=float)
	side = np.array([rng.uniform(-0.3, 0.3), 0, rng.uniform(-0.2, 0.1)])
	r.tube(bone, [a, a + d * length * 0.45 + side * 0.03, a + d * length + side * 0.10], [width * 0.8, width, width * 0.15], 8, k=0.015, flat_dir=np.cross(d, [d[2], 0.3, -d[0]]) + np.array([1e-3, 0, 0]), flat=0.28)


for i in range(13):
	a = math.radians(-100 + 200 * i / 12)
	rag("neck", (0.10 * math.sin(a), -0.20 + 0.03 * math.cos(a), 1.06 + 0.075 * math.cos(a)), (0.45 * math.sin(a), 0.42, -0.55 + 0.35 * math.cos(a)), rng.uniform(0.22, 0.40), 0.036)
for i in range(9):
	a = math.radians(-120 + 240 * i / 8)
	rag("hips", (0.10 * math.sin(a), 0.36, 0.79 + 0.07 * math.cos(a)), (0.30 * math.sin(a), 0.55, -0.75), rng.uniform(0.25, 0.46), 0.034)
for i in range(7):
	t = i / 6
	rag("tail" if t < 0.5 else "tail2", (0, lerp(0.48, 0.98, t), lerp(0.70, 0.645, t)), (rng.uniform(-0.2, 0.2), 0.45, -0.85), rng.uniform(0.12, 0.22), 0.024)


def rag_detail(p, n, color, cavity, edge):
	light = np.clip(0.5 + fbm(p, 7, 3, 6), 0, 1)
	return (0.006 * fbm(p * np.array([2, 1, 1]), 13, 3, 4)).astype(F), color * (0.45 + 0.8 * light)[:, None], np.zeros(len(p), dtype=F)


r.displace = rag_detail


# --------------------------------------------- the shroud: wings
# Cloth sheets between the fingers: each sheet runs from the base
# of two ribs to their tips, hangs through between them and is
# eaten away at the edge
def wing(sign):
	side = ".L" if sign > 0 else ".R"
	ribs = [(np.array(curve(FINGERS[f], 40)), [f + "a" + side, f + "b" + side]) for f in ("f1", "f2", "f3")]
	ribs.append((np.array(curve(FLAG, 40)), ["flag" + side]))
	ribs.append((np.array(curve([SHOULDER, (0.105, 0.16, 0.96), (0.07, 0.47, 0.78)], 40)), ["chest", "hips"]))
	names = sorted({n for _, bones in ribs for n in bones} | {"fore" + side, "arm" + side})
	columns, rows = 44, 64
	points, colors, weights, cavities, edges, faces, offset = [], [], [], [], [], [], 0
	for k in range(4):
		(pa, ba), (pb, bb) = ribs[k], ribs[k + 1]
		sg, tg = np.meshgrid(np.linspace(0, 1, columns), np.linspace(0, 1, rows))
		sg, tg = sg.ravel(), tg.ravel()
		arch = np.clip(np.sin(np.pi * sg), 0, 1)
		t = tg * (1 - (0.30, 0.30, 0.24, 0.16)[k] * arch ** 0.8)
		i = np.clip((t * 40).astype(int), 0, 39)
		f = (t * 40 - i)[:, None]
		q = (pa[i] * (1 - f) + pa[i + 1] * f) * (1 - sg)[:, None] + (pb[i] * (1 - f) + pb[i + 1] * f) * sg[:, None]
		belly = arch * np.sin(np.pi * np.clip(t * 0.9, 0, 1)) * (0.075, 0.085, 0.09, 0.05)[k]
		creases = 0.013 * noise(np.stack([sg * 9 + k * 7, t * 1.3, sg * 0], axis=1), 1.0, 3) + 0.006 * noise(np.stack([sg * 23, t * 3, sg * 0 + k], axis=1), 1.0, 5)
		q[:, 2] += -belly + creases * arch
		w = np.zeros((len(q), len(names)), dtype=F)
		for bones, part in ((ba, 1 - sg), (bb, sg)):
			if len(bones) == 1:
				w[:, names.index(bones[0])] += part
			else:
				second = smoothstep(0.40, 0.60, t)
				w[:, names.index(bones[0])] += part * (1 - second)
				w[:, names.index(bones[1])] += part * second
#		Near the arm the cloth follows the arm
		near = (1 - smoothstep(0.0, 0.16, t)) * (1.0 if k >= 2 else 0.0)
		w *= (1 - near)[:, None]
		w[:, names.index(("fore" if k == 2 else "arm") + side)] += near
		seed = 11 + k + (40 if sign < 0 else 0)
		rib_near = np.minimum(sg, 1 - sg)
		eaten = tg + 0.20 * fbm(q, 9, 3, seed) + 0.10 * noise(np.stack([sg * 16, t * 0.5, sg * 0 + k], axis=1), 1.0, seed) > 0.965 - 0.05 * arch
		rot = fbm(q, 6.5, 3, seed + 5)
		holes = (rot > 0.40) & (rib_near > 0.10) & (tg > 0.25)
		rim = smoothstep(0.72, 0.98, tg + 0.12 * fbm(q, 12, 2, seed))
		around = smoothstep(0.24, 0.40, rot) * (tg > 0.25)
		light = np.clip(0.60 + 0.9 * fbm(q, 5, 4, 21), 0.15, 1.2)
		c = np.array(SHROUD) * light[:, None]
		stain = smoothstep(0.0, 0.4, fbm(q, 3.5, 3, 33)) * 0.6
		c = c * (1 - stain[:, None]) + np.array([0.075, 0.028, 0.035]) * stain[:, None]
		pale = np.clip(0.65 * rim + 0.5 * around, 0, 0.8)
		c = c * (1 - pale[:, None]) + np.array(FRAY) * pale[:, None]
		grid = np.arange(columns * rows).reshape(rows, columns)
		quad = np.stack([grid[:-1, :-1].ravel(), grid[:-1, 1:].ravel(), grid[1:, 1:].ravel(), grid[1:, :-1].ravel()], axis=1)
		gone = (eaten | holes) & (rib_near > 0.02)
		quad = quad[gone[quad].sum(axis=1) < 2]
		faces.append(quad + offset)
		offset += len(q)
		points.append(q)
		colors.append(c)
		weights.append(w)
		cavities.append(0.55 * (1 - smoothstep(0.0, 0.09, rib_near)))
		edges.append(0.5 * rim)
	p = np.concatenate(points).astype(F)
	if sign < 0:
		p[:, 0] *= -1
	faces = np.concatenate(faces)
	if sign > 0:
		faces = faces[:, ::-1]
	used = np.zeros(len(p), dtype=bool)
	used[faces.ravel()] = True
	index = np.cumsum(used) - 1
	return {"p": p[used], "faces": index[faces], "color": np.concatenate(colors)[used].astype(F), "cavity": np.concatenate(cavities)[used].astype(F), "edge": np.concatenate(edges)[used].astype(F),
		"extra": np.zeros(used.sum(), dtype=F), "bones": names, "weights": np.concatenate(weights)[used]}


rig = s.build()
materials = {
	"Skin": make_material("Skin", blotch=0.4, blotch_scale=9, spots=0.3, spot_color=(0.03, 0.015, 0.02), fold_color=(0.02, 0.008, 0.010), edge_color=(0.60, 0.46, 0.36), edge=0.5, roughness=0.5, bump=0.4, bump_scale=70),
	"Bone": make_material("Bone", blotch=0.4, blotch_scale=14, spots=0.25, spot_color=(0.14, 0.09, 0.04), fold_color=(0.05, 0.03, 0.015), edge_color=(0.95, 0.88, 0.68), edge=0.4, roughness=0.5, bump=0.35, bump_scale=80),
	"Rags": make_material("Rags", blotch=0.5, blotch_scale=10, spots=0.3, fold_color=(0.03, 0.006, 0.01), edge_color=(0.62, 0.40, 0.28), edge=0.45, roughness=0.9, bump=0.5, bump_scale=110, specular=0.1),
	"Shroud": make_material("Shroud", blotch=0.35, blotch_scale=9, spots=0.35, spot_color=(0.05, 0.012, 0.018), fold_color=(0.05, 0.01, 0.015), edge_color=(0.66, 0.46, 0.32), edge=0.35, roughness=0.9, bump=0.45, bump_scale=130, specular=0.1, translucent=0.42),
	"Eyes": make_material("Eyes", blotch=0, spots=0, fold=0, edge=0, glow=(1.0, 0.22, 0.03), glow_strength=9),
}
for part in (b, h, r, e):
	data = part.build(s, DETAIL)
	print("PART", part.name, len(data["p"]), flush=True)
	make_object(part.name, data, rig, materials[part.name])
for sign in (1, -1):
	make_object("Wing.L" if sign > 0 else "Wing.R", wing(sign), rig, materials["Shroud"])

from air_motion import animate
bpy.context.scene["creep_info"] = json.dumps(animate(s))
bpy.ops.wm.save_as_mainfile(filepath=OUT, compress=True)
print("BUILT", OUT)
