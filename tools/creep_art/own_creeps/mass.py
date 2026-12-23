# "Rotling" (mass): a small green corpse that crawls on all fours,
# all mouth and elbows, with sacs of glowing rot and its own ribs
# breaking out of its back.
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

GREEN = (0.185, 0.31, 0.060)
DARK = (0.035, 0.085, 0.022)
PALE = (0.40, 0.43, 0.20)
FLESH = (0.36, 0.05, 0.06)
BONE = (0.50, 0.41, 0.23)
GRIME = (0.055, 0.045, 0.025)
CLAW = (0.07, 0.06, 0.03)
SAC = (0.70, 0.95, 0.16)

s = Skeleton()
s.add("hips", (0, 0.36, 0.50), (0, 0.16, 0.56))
s.add("chest", (0, 0.16, 0.56), (0, -0.20, 0.62), "hips")
s.add("neck", (0, -0.20, 0.60), (0, -0.34, 0.60), "chest")
s.add("head", (0, -0.34, 0.60), (0, -0.70, 0.56), "neck")
s.add("jaw", (0, -0.38, 0.50), (0, -0.68, 0.40), "head")
s.add("tail", (0, 0.44, 0.48), (0, 0.64, 0.50), "hips")
s.add("tail2", (0, 0.64, 0.50), (0, 0.86, 0.60), "tail")
s.add("arm.L", (0.17, -0.14, 0.58), (0.37, 0.05, 0.40), "chest", True)
s.add("fore.L", (0.37, 0.05, 0.40), (0.33, -0.15, 0.09), "arm.L", True)
s.add("hand.L", (0.33, -0.15, 0.09), (0.34, -0.30, 0.03), "fore.L", True)
s.add("thigh.L", (0.12, 0.34, 0.48), (0.28, 0.17, 0.34), "hips", True)
s.add("shin.L", (0.28, 0.17, 0.34), (0.24, 0.42, 0.12), "thigh.L", True)
s.add("foot.L", (0.24, 0.42, 0.12), (0.25, 0.26, 0.03), "shin.L", True)

b = Part("Skin", 0.0058, GREEN)
# trunk: humped shoulders, narrow waist, ribs
b.ell("chest", (0, -0.04, 0.60), (0.175, 0.24, 0.165), (-8, 0, 0), k=0.06)
b.ell("chest", (0, -0.03, 0.70), (0.13, 0.20, 0.115), (-6, 0, 0), k=0.05)
b.ell("hips", (0, 0.20, 0.56), (0.115, 0.18, 0.105), k=0.06)
b.ell("hips", (0, 0.37, 0.50), (0.135, 0.13, 0.115), k=0.05)
b.ell("chest", (0.14, -0.10, 0.62), (0.095, 0.13, 0.12), (0, -25, 0), k=0.03, mir=True)
for i in range(6):
	y = -0.13 + i * 0.062
	b.tube("chest" if i < 5 else "hips", [(0.07, y + 0.02, 0.72 - i * 0.012), (0.168 - i * 0.008, y, 0.62 - i * 0.004), (0.12 - i * 0.008, y - 0.03, 0.49 + i * 0.008), (0.03, y - 0.05, 0.465 + i * 0.010)], [0.012, 0.018, 0.017, 0.010], 9, k=0.014, mir=True)
for i in range(9):
	t = i / 8
	b.ell("chest" if t < 0.55 else "hips", (0, lerp(-0.18, 0.45, t), 0.795 - 0.24 * t ** 1.3 + 0.01 * math.sin(i)), (0.024, 0.030, 0.034), k=0.025)
# neck and the big head: a wide, flat, toad-like skull that is
# mostly mouth
b.cone("neck", (0, -0.16, 0.63), (0, -0.38, 0.60), 0.135, 0.135, k=0.06)
b.ell("head", (0, -0.45, 0.635), (0.185, 0.19, 0.105), (10, 0, 0), k=0.05)
b.ell("head", (0, -0.60, 0.585), (0.135, 0.13, 0.065), (12, 0, 0), k=0.05)
b.ell("head", (0, -0.375, 0.700), (0.150, 0.155, 0.110), k=0.05)
b.cut(Ell((0.185, -0.47, 0.615), (0.030, 0.060, 0.030)), 0.035, True)
b.cone("head", (0.165, -0.42, 0.655), (0.075, -0.625, 0.650), 0.040, 0.026, k=0.022, mir=True)
b.ell("head", (0.165, -0.42, 0.575), (0.060, 0.10, 0.060), k=0.03, mir=True)
b.cone("jaw", (0.165, -0.40, 0.50), (0.095, -0.655, 0.405), 0.050, 0.036, k=0.02, mir=True)
b.cone("jaw", (0.095, -0.655, 0.405), (-0.095, -0.655, 0.405), 0.036, 0.036, k=0.02)
b.cone("jaw", (0, -0.42, 0.455), (0, -0.60, 0.395), 0.105, 0.075, k=0.04, flat_dir=(0, 0.3, 1), flat=0.45)
b.cone("jaw", (0, -0.28, 0.52), (0, -0.44, 0.45), 0.09, 0.09, k=0.05)
b.cut(Ell((0, -0.56, 0.498), (0.130, 0.19, 0.048), (16, 0, 0)), 0.02, color=FLESH)
b.cut(Ell((0.026, -0.715, 0.615), (0.011, 0.016, 0.009)), 0.008, True, (0.02, 0.04, 0.01))
b.cone("jaw", (0, -0.42, 0.485), (0, -0.62, 0.440), 0.052, 0.030, k=0.01, color=(0.45, 0.10, 0.10), flat_dir=(0, 0, 1), flat=0.55)
for x, y, z, r in [(0.120, -0.565, 0.667, 0.021), (0.152, -0.500, 0.672, 0.016), (0.082, -0.625, 0.655, 0.013)]:
	b.cut(Ell((x + 0.006, y - 0.008, z), r), 0.008, True, (0.02, 0.05, 0.01))
# front limbs: long, elbows out
b.ell("arm.L", (0.20, -0.12, 0.60), (0.085, 0.095, 0.095), k=0.035, mir=True)
b.cone("arm.L", (0.19, -0.12, 0.58), (0.365, 0.045, 0.41), 0.070, 0.044, k=0.03, mir=True)
b.ell("arm.L", (0.30, -0.03, 0.51), (0.055, 0.095, 0.055), (30, 0, -45), k=0.02, mir=True)
b.ell("arm.L", (0.37, 0.055, 0.405), (0.043, 0.047, 0.047), k=0.02, mir=True)
b.cone("fore.L", (0.37, 0.04, 0.39), (0.335, -0.14, 0.11), 0.050, 0.036, k=0.025, mir=True)
b.ell("fore.L", (0.375, -0.02, 0.31), (0.050, 0.055, 0.10), (32, 0, 0), k=0.02, mir=True)
b.ell("hand.L", (0.335, -0.17, 0.07), (0.055, 0.060, 0.038), k=0.025, mir=True)
FINGERS = [(-0.085, -0.10, 0.9), (-0.03, -0.155, 1.0), (0.035, -0.15, 1.0), (0.088, -0.085, 0.85)]
for dx, dy, l in FINGERS:
	b.tube("hand.L", [(0.335 + dx * 0.35, -0.19, 0.062), (0.335 + dx * 0.8, -0.17 + dy * 0.6, 0.070), (0.335 + dx, -0.17 + dy, 0.030)], [0.026, 0.023, 0.017], 7, k=0.015, mir=True)
# hind limbs
b.ell("thigh.L", (0.17, 0.30, 0.46), (0.080, 0.125, 0.095), (35, 0, -40), k=0.035, mir=True)
b.cone("thigh.L", (0.13, 0.33, 0.47), (0.275, 0.175, 0.345), 0.085, 0.050, k=0.03, mir=True)
b.cone("shin.L", (0.28, 0.18, 0.335), (0.245, 0.41, 0.135), 0.050, 0.030, k=0.025, mir=True)
b.ell("shin.L", (0.275, 0.27, 0.275), (0.042, 0.075, 0.05), (-40, 0, 0), k=0.02, mir=True)
b.ell("foot.L", (0.24, 0.42, 0.115), 0.034, k=0.02, mir=True)
b.cone("foot.L", (0.24, 0.41, 0.10), (0.25, 0.27, 0.040), 0.032, 0.036, k=0.02, mir=True)
for dx in (-0.055, 0.0, 0.055):
	b.tube("foot.L", [(0.25 + dx * 0.3, 0.27, 0.045), (0.25 + dx * 0.9, 0.21, 0.045), (0.25 + dx * 1.3, 0.165, 0.024)], [0.024, 0.021, 0.016], 6, k=0.012, mir=True)
b.cone("tail", (0, 0.42, 0.50), (0, 0.53, 0.485), 0.062, 0.030, k=0.03)
# sacs of rot on the back
rng = np.random.default_rng(11)
sacs = [(0.085, 0.02, 0.765, 0.068), (-0.07, -0.07, 0.800, 0.058), (0.02, 0.13, 0.735, 0.054), (-0.10, 0.07, 0.735, 0.050), (0.115, -0.09, 0.745, 0.043),
	(-0.065, 0.20, 0.665, 0.042), (0.075, 0.24, 0.645, 0.038), (0.0, 0.31, 0.62, 0.032), (0.155, 0.05, 0.69, 0.032), (-0.155, -0.03, 0.70, 0.036), (0.20, -0.15, 0.68, 0.030), (-0.21, -0.12, 0.665, 0.028)]
for x, y, z, r in sacs:
	b.ell("chest" if y < 0.18 else "hips", (x, y, z), (r, r, r * 1.05), k=0.014, color=GREEN)
	b.paint(Ell((x, y, z), r * 0.98), SAC, r * 0.10, 1.0)
b.paint(Ell((0, -0.10, 0.44), (0.13, 0.55, 0.08)), PALE, 0.09, 0.8)
b.paint(Ell((0, 0.10, 0.80), (0.10, 0.50, 0.08)), DARK, 0.09, 0.0)
b.paint(Ell((0.335, -0.22, 0.03), (0.11, 0.14, 0.09)), GRIME, 0.11, 0.85, True)
b.paint(Ell((0.25, 0.26, 0.03), (0.10, 0.20, 0.09)), GRIME, 0.11, 0.85, True)
b.paint(Ell((0.34, 0.02, 0.36), (0.07, 0.10, 0.08)), GRIME, 0.08, 0.6, True)
b.paint(Cone((0.15, -0.47, 0.535), (0.0, -0.72, 0.535), 0.022, 0.022), FLESH, 0.028, 0.85, True)
b.paint(Cone((0.15, -0.44, 0.475), (0.0, -0.69, 0.425), 0.022, 0.022), FLESH, 0.028, 0.75, True)
b.paint(Ell((0.17, 0.02, 0.60), (0.05, 0.13, 0.08)), FLESH, 0.06, 0.55, True)
b.paint(Ell((0, 0.50, 0.49), 0.03), FLESH, 0.05, 0.9)
b.paint(Ell((0, -0.50, 0.71), (0.12, 0.16, 0.03)), DARK, 0.05, 0.55)


SNOUT = -0.43


# A short face: everything ahead of the cheeks pushed back
def shorten(part):
	def y(v):
		return v if v > SNOUT else SNOUT + (v - SNOUT) * 0.50
	for op in part.ops:
		sh = op.shape
		if isinstance(sh, Cone):
			sh.a, sh.b = sh.a.copy(), sh.b.copy()
			sh.a[1], sh.b[1] = y(sh.a[1]), y(sh.b[1])
		else:
			front, rear = y(sh.c[1] - sh.r[1]), y(sh.c[1] + sh.r[1])
			sh.c, sh.r = sh.c.copy(), sh.r.copy()
			sh.c[1], sh.r[1] = (front + rear) / 2, (rear - front) / 2


def skin_detail(p, n, color, cavity, edge):
	sac = smoothstep(0.40, 0.60, color[:, 0]) * smoothstep(0.62, 0.80, color[:, 1]) * smoothstep(0.55, 0.62, p[:, 2])
	wrinkle = ridged(p * np.array([0.7, 2.4, 0.9]), 9, 2, 3)
	f1, f2, cid = cells(p, 26, 4)
	warts = smoothstep(0.38, 0.05, f1) * (cid > 0.82) * smoothstep(-0.2, 0.5, n[:, 2])
	d = 0.005 * fbm(p, 11, 3, 12) - 0.0055 * smoothstep(0.55, 1.0, wrinkle)
	limb = smoothstep(0.19, 0.26, np.abs(p[:, 0])) * smoothstep(0.08, 0.14, p[:, 2])
	d -= 0.006 * limb * smoothstep(0.45, 0.95, ridged(p * np.array([2.6, 1.0, 0.9]), 13, 2, 19))
	d = d * (1 - sac) + 0.007 * warts * (1 - sac)
#	Bands and blotches on the back, light warts
	back = smoothstep(0.0, 0.8, n[:, 2])
	band = smoothstep(-0.08, 0.22, noise(p * np.array([0.6, 1.6, 1.0]), 6.5, 31) + 0.15 * noise(p, 22, 5)) * (0.45 + 0.55 * back) * (1 - sac) * 0.85
	color = color * (1 - band[:, None]) + np.array(DARK) * band[:, None]
	w = 0.6 * warts * (1 - sac)
	color = color * (1 - w[:, None]) + np.array(PALE) * w[:, None]
	veins = smoothstep(0.90, 0.99, ridged(p, 17, 1, 9)) * sac
	color = color * (1 - 0.65 * veins[:, None]) + np.array([0.10, 0.22, 0.02]) * 0.65 * veins[:, None]
	raw = smoothstep(0.20, 0.42, fbm(p, 5.5, 3, 61)) * (1 - sac) * 0.8
	d -= 0.005 * raw
	color = color * (1 - raw[:, None]) + np.array([0.20, 0.045, 0.03]) * raw[:, None]
	mud = smoothstep(-0.05, 0.40, fbm(p, 6, 4, 90) + 0.55 * cavity + 0.5 * smoothstep(0.40, 0.05, p[:, 2]) - 0.12 - 0.30 * smoothstep(0.2, 0.9, n[:, 2])) * (1 - sac) * 0.85
	color = color * (1 - mud[:, None]) + np.array(GRIME) * mud[:, None]
	glow = sac * (1 - 0.8 * veins) * (0.35 + 0.65 * smoothstep(0.1, 0.8, n[:, 2])) * (1 - 0.7 * np.clip(cavity * 1.5, 0, 1))
	return d.astype(F), color, glow.astype(F)


b.displace = skin_detail
shorten(b)

h = Part("Bone", 0.0038, BONE)
# needle teeth, uneven
rng = np.random.default_rng(5)
for i in range(9):
	t = i / 8
	a = math.radians(lerp(8, 100, t))
	x, y = 0.118 * math.sin(a), -0.535 - 0.158 * math.cos(a)
	l = rng.uniform(0.035, 0.062) * (1.25 if i in (2, 5) else 0.9)
	h.tube("head", [(x, y, 0.548 - 0.012 * t), (x * 1.05, y - 0.006, 0.548 - l * 0.6), (x * 0.99, y + 0.006, 0.548 - l)], [0.0115, 0.009, 0.0025], 5, mir=True)
	x, y = 0.108 * math.sin(a), -0.525 - 0.148 * math.cos(a)
	l = rng.uniform(0.04, 0.075) * (1.25 if i in (1, 4) else 0.85)
	h.tube("jaw", [(x, y, 0.418 + 0.055 * t), (x * 1.08, y - 0.010, 0.425 + 0.055 * t + l * 0.6), (x * 1.04, y - 0.002, 0.425 + 0.055 * t + l)], [0.0125, 0.010, 0.0025], 5, mir=True)
for dx, dy, l in FINGERS:
	x, y = 0.335 + dx, -0.17 + dy
	h.tube("hand.L", [(x, y + 0.012, 0.034), (x + dx * 0.25, y - 0.032, 0.040), (x + dx * 0.4, y - 0.068, 0.006)], [0.0155, 0.013, 0.003], 7, mir=True, color=CLAW, tip_color=(0.25, 0.20, 0.10))
for dx in (-0.055, 0.0, 0.055):
	h.tube("foot.L", [(0.25 + dx * 1.3, 0.172, 0.027), (0.25 + dx * 1.5, 0.135, 0.030), (0.25 + dx * 1.6, 0.108, 0.006)], [0.0145, 0.012, 0.003], 6, mir=True, color=CLAW, tip_color=(0.25, 0.20, 0.10))
shorten(h)
# its own ribs, broken out through the back between the sacs
RIBS = [(-0.13, 0.745, 0.20, 1.0), (-0.045, 0.765, 0.25, 0.85), (0.055, 0.745, 0.23, 1.0), (0.150, 0.690, 0.18, 0.7)]
for y, z, l, right in RIBS:
	bone = "chest" if y < 0.15 else "hips"
	for sign, size in ((1, 1.0), (-1, right)):
		m = l * size
		h.tube(bone, [(sign * 0.055, y, z), (sign * (0.10 + m * 0.40), y + 0.02, z + m * 0.38), (sign * (0.11 + m * 0.62), y + 0.04, z + m * 0.80), (sign * (0.10 + m * 0.55), y + 0.05, z + m * 1.15)], [0.015, 0.0145, 0.011, 0.003 if size == 1.0 else 0.011], 12, color=(0.30, 0.20, 0.10), tip_color=(0.60, 0.52, 0.33))
# bare spine down the back
for i, c in enumerate(curve([(0, -0.20, 0.775), (0, 0.02, 0.825), (0, 0.24, 0.690), (0, 0.44, 0.575), (0, 0.54, 0.520)], 12)):
	bone = "chest" if c[1] < 0.16 else "hips"
	h.ell(bone, c, (0.024, 0.018, 0.022), k=0.004)
	h.cone(bone, c, (0, c[1] + 0.022, c[2] + 0.036), 0.012, 0.006, k=0.008)

k = Part("Skull", 0.0048, BONE)
k.ell("head", (0, -0.452, 0.640), (0.176, 0.186, 0.110), (10, 0, 0), k=0.05)
k.ell("head", (0, -0.375, 0.706), (0.145, 0.150, 0.112), k=0.05)
k.ell("head", (0, -0.605, 0.592), (0.128, 0.128, 0.068), (12, 0, 0), k=0.05)
k.cone("head", (0.158, -0.42, 0.664), (0.072, -0.625, 0.658), 0.040, 0.027, k=0.022, mir=True)
for x, y, z, r in [(0.120, -0.565, 0.667, 0.021), (0.152, -0.500, 0.672, 0.016), (0.082, -0.625, 0.655, 0.013)]:
	k.cut(Ell((x + 0.006, y - 0.008, z), r * 1.5), 0.01, True, (0.05, 0.03, 0.01))
k.cut(Ell((0.017, -0.715, 0.635), (0.014, 0.060, 0.024), (0, 18, 0)), 0.008, True, (0.04, 0.015, 0.01))


def skull_detail(p, n, color, cavity, edge):
#	Under the skin except where it's torn: the top of the head
	torn = 0.60 * smoothstep(0.600, 0.700, p[:, 2]) + 0.85 * fbm(p, 9, 4, 6) - 0.9 * smoothstep(-0.34, -0.22, p[:, 1]) + 0.30 * smoothstep(-0.46, -0.54, p[:, 1])
	show = smoothstep(0.30, 0.42, torn)
	rim = show * (1 - smoothstep(0.42, 0.58, torn))
	color = color * (0.8 + 0.4 * fbm(p, 14, 3, 2))[:, None]
	f1, f2, cid = cells(p + 0.035 * noise(p, 14, 3)[:, None], 6.0, 14)
	crack = smoothstep(0.05, 0.0, f2 - f1) * show * smoothstep(-0.25, 0.1, noise(p, 8, 71))
	stain = smoothstep(-0.05, 0.4, fbm(p, 7, 3, 44))
	color = color * (1 - 0.55 * stain[:, None]) + np.array([0.20, 0.13, 0.05]) * 0.55 * stain[:, None]
	color = color * (1 - 0.85 * crack[:, None]) + np.array([0.05, 0.03, 0.015]) * 0.85 * crack[:, None]
	color = color * (1 - 0.8 * rim[:, None]) + np.array([0.22, 0.035, 0.03]) * 0.8 * rim[:, None]
	return (-0.032 * (1 - show) - 0.006 * crack + 0.002 * fbm(p, 30, 2, 5)).astype(F), color, np.zeros(len(p), dtype=F)


k.displace = skull_detail
shorten(k)
e = Part("Eyes", 0.003, (0.10, 0.07, 0.01))
for x, y, z, r in [(0.120, -0.565, 0.667, 0.0165), (0.152, -0.500, 0.672, 0.0125), (0.082, -0.625, 0.655, 0.0100)]:
	e.ell("head", (x, y, z), r, mir=True, k=0.0)
shorten(e)
e.displace = lambda p, n, color, cavity, edge: (np.zeros(len(p), dtype=F), color, np.ones(len(p), dtype=F))

WRAP = (0.30, 0.25, 0.17)
w = Part("Wraps", 0.0048, WRAP)
rng = np.random.default_rng(21)
wrap(w, rng, "fore.L", (0.368, 0.02, 0.34), (0.340, -0.12, 0.14), 0.060, 0.044, 3.2, 0.022)
wrap(w, rng, "shin.R", (-0.272, 0.25, 0.28), (-0.250, 0.385, 0.155), 0.048, 0.036, 2.4, 0.020)
wrap(w, rng, "hips", (0, 0.13, 0.605), (0, 0.27, 0.530), 0.118, 0.112, 2.6, 0.026)
w.tube("hips", [(0.09, 0.24, 0.47), (0.11, 0.27, 0.36), (0.09, 0.31, 0.27)], [0.024, 0.026, 0.006], 8, k=0.01, flat_dir=(1, 0, 0), flat=0.25)
w.tube("fore.L", [(0.375, -0.02, 0.27), (0.42, 0.04, 0.19), (0.41, 0.09, 0.13)], [0.018, 0.020, 0.005], 8, k=0.01, flat_dir=(1, 0, 0), flat=0.25)
w.displace = wrap_detail

rig = s.build()
materials = {
	"Skin": make_material("Skin", blotch=0.35, blotch_scale=9, spots=0.35, spot_color=(0.02, 0.09, 0.015), fold_color=(0.010, 0.035, 0.012), edge_color=(0.50, 0.56, 0.28), edge=0.45, roughness=0.55, bump=0.45, bump_scale=70, cells_bump=0.12, cells_scale=90, subsurface=0.10, glow=(0.42, 1.0, 0.05), glow_strength=0.95),
	"Bone": make_material("Bone", blotch=0.3, blotch_scale=16, spots=0.15, spot_color=(0.15, 0.10, 0.04), fold_color=(0.05, 0.04, 0.015), edge_color=(0.95, 0.92, 0.70), edge=0.35, roughness=0.45, bump=0.25, bump_scale=90),
	"Skull": make_material("Skull", blotch=0.4, blotch_scale=12, spots=0.25, spot_color=(0.12, 0.08, 0.03), fold_color=(0.05, 0.03, 0.01), edge_color=(0.92, 0.88, 0.66), edge=0.4, roughness=0.55, bump=0.4, bump_scale=70),
	"Wraps": make_material("Wraps", **WRAP_LOOK),
	"Eyes": make_material("Eyes", blotch=0, spots=0, fold=0, edge=0, glow=(1.0, 0.75, 0.05), glow_strength=5),
}
for part in (b, h, k, w, e):
	data = part.build(s, DETAIL)
	print("PART", part.name, len(data["p"]), flush=True)
	make_object(part.name, data, rig, materials[part.name])

from mass_motion import animate
bpy.context.scene["creep_info"] = json.dumps(animate(s))
bpy.ops.wm.save_as_mainfile(filepath=OUT, compress=True)
print("BUILT", OUT)
