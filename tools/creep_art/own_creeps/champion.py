# "Barrow Hulk" (champion): a grey, half-rotten giant that dug
# itself out of its grave and still carries the gravestone,
# chained to its back.
import json
import math
import os
import sys

import bpy
import numpy as np
from mathutils import Matrix, Vector

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import sculpt
from sculpt import *

args = sys.argv[sys.argv.index("--") + 1:]
OUT = args[0]
DETAIL = float(args[1]) if len(args) > 1 else 1.0

clean_scene()

SKIN = (0.285, 0.275, 0.215)
SKIN_DARK = (0.12, 0.085, 0.115)
FLESH = (0.42, 0.19, 0.15)
BONE = (0.55, 0.43, 0.27)
HORN = (0.13, 0.10, 0.08)
STONE = (0.21, 0.22, 0.225)
MOSS = (0.16, 0.20, 0.07)
IRON = (0.15, 0.12, 0.11)
RUST = (0.33, 0.13, 0.05)
CLOTH = (0.27, 0.055, 0.032)

s = Skeleton()
s.add("hips", (0, 0.10, 0.98), (0, 0.09, 1.14))
s.add("belly", (0, 0.09, 1.14), (0, 0.06, 1.36), "hips")
s.add("chest", (0, 0.06, 1.36), (0, -0.10, 1.68), "belly")
s.add("neck", (0, -0.16, 1.62), (0, -0.30, 1.68), "chest")
s.add("head", (0, -0.30, 1.68), (0, -0.52, 1.66), "neck")
s.add("jaw", (0, -0.36, 1.60), (0, -0.58, 1.50), "head")
s.add("slab", (0, 0.22, 1.40), (0, 0.42, 1.95), "chest")
s.add("shoulder.L", (0.14, -0.04, 1.64), (0.44, 0.0, 1.62), "chest", True)
s.add("arm.L", (0.44, 0.0, 1.62), (0.66, 0.08, 1.16), "shoulder.L", True)
s.add("fore.L", (0.66, 0.08, 1.16), (0.70, -0.12, 0.70), "arm.L", True)
s.add("hand.L", (0.70, -0.12, 0.70), (0.70, -0.20, 0.46), "fore.L", True)
s.add("thigh.L", (0.20, 0.10, 0.96), (0.27, -0.05, 0.53), "hips", True)
s.add("shin.L", (0.27, -0.05, 0.53), (0.29, 0.10, 0.12), "thigh.L", True)
s.add("foot.L", (0.29, 0.10, 0.12), (0.31, -0.13, 0.04), "shin.L", True)
s.add("cloth_f", (0, -0.12, 0.98), (0, -0.18, 0.55), "hips")
s.add("cloth_b", (0, 0.32, 0.98), (0, 0.38, 0.55), "hips")

# ------------------------------------------------------------ skin
b = Part("Skin", 0.0085, SKIN)
# trunk: pot belly under a barrel chest, hunched back
b.ell("hips", (0, 0.11, 0.98), (0.27, 0.22, 0.19), k=0.1)
b.ell("hips", (0.13, 0.22, 0.95), (0.16, 0.15, 0.18), k=0.08, mir=True)
b.ell("belly", (0, 0.02, 1.16), (0.31, 0.29, 0.24), (12, 0, 0), k=0.1)
b.ell("belly", (0, -0.07, 1.10), (0.24, 0.23, 0.18), k=0.08)
b.ell("chest", (0, 0.04, 1.44), (0.37, 0.28, 0.28), (18, 0, 0), k=0.1)
b.ell("chest", (0, 0.14, 1.58), (0.33, 0.24, 0.22), (30, 0, 0), k=0.1)
b.ell("chest", (0.17, -0.18, 1.45), (0.18, 0.10, 0.13), (-15, 0, -18), k=0.022, mir=True)
b.ell("belly", (0.27, 0.05, 1.28), (0.10, 0.20, 0.17), (15, 10, 0), k=0.05, mir=True)
# lats and shoulder blades
b.cone("chest", (0.36, 0.10, 1.52), (0.22, 0.17, 1.16), 0.13, 0.08, k=0.07, mir=True)
b.ell("chest", (0.20, 0.27, 1.58), (0.13, 0.08, 0.17), (20, -15, 0), k=0.05, mir=True)
# traps up to the neck
b.cone("chest", (0.32, 0.02, 1.72), (0.08, -0.13, 1.76), 0.12, 0.13, k=0.08, mir=True)
b.cone("neck", (0, -0.08, 1.66), (0, -0.33, 1.69), 0.18, 0.15, k=0.08)
b.cone("neck", (0.12, -0.12, 1.70), (0.08, -0.32, 1.64), 0.06, 0.05, k=0.03, mir=True)
# head: small, wedged between the shoulders, heavy brow, underbite
b.ell("head", (0, -0.41, 1.73), (0.125, 0.15, 0.12), k=0.06)
b.ell("head", (0, -0.50, 1.665), (0.095, 0.09, 0.08), k=0.05)
b.cone("head", (0.095, -0.500, 1.750), (0.02, -0.545, 1.735), 0.036, 0.034, k=0.025, mir=True)
b.ell("head", (0.085, -0.50, 1.665), (0.045, 0.055, 0.035), k=0.025, mir=True)
b.ell("head", (0, -0.575, 1.685), (0.035, 0.035, 0.03), k=0.02)
b.cone("jaw", (0.11, -0.39, 1.61), (0.07, -0.555, 1.565), 0.055, 0.05, k=0.03, mir=True)
b.cone("jaw", (0.07, -0.56, 1.565), (-0.07, -0.56, 1.565), 0.05, 0.05, k=0.03)
b.cone("jaw", (0, -0.42, 1.57), (0, -0.52, 1.55), 0.08, 0.06, k=0.04)
b.cut(Ell((0.055, -0.565, 1.712), (0.032, 0.035, 0.020), (0, 12, 0)), 0.012, True, (0.03, 0.01, 0.01))
b.cut(Cone((0.085, -0.60, 1.612), (-0.085, -0.60, 1.612), 0.016, 0.016), 0.012, color=(0.10, 0.02, 0.02))
b.cut(Cone((0.10, -0.55, 1.615), (0.105, -0.47, 1.63), 0.013, 0.006), 0.01, True, (0.10, 0.02, 0.02))
b.cut(Ell((0.016, -0.606, 1.675), (0.009, 0.016, 0.011)), 0.006, True, (0.05, 0.01, 0.01))
b.cone("head", (0.125, -0.40, 1.73), (0.185, -0.33, 1.755), 0.032, 0.010, k=0.02, mir=True, flat_dir=(0, 1, -0.4), flat=0.5)
# shoulders and arms: the forearms are bigger than the thighs
b.ell("arm.L", (0.46, 0.01, 1.60), (0.18, 0.19, 0.185), (0, 20, 0), k=0.035, mir=True)
b.ell("arm.L", (0.53, -0.05, 1.42), (0.105, 0.125, 0.18), (0, -22, 0), k=0.022, mir=True)
b.ell("arm.L", (0.60, 0.09, 1.36), (0.11, 0.115, 0.19), (-8, -22, 0), k=0.025, mir=True)
b.cone("arm.L", (0.45, 0.0, 1.60), (0.65, 0.07, 1.18), 0.13, 0.10, k=0.05, mir=True)
b.ell("fore.L", (0.725, 0.03, 1.04), (0.125, 0.145, 0.22), (22, -4, 0), k=0.03, mir=True)
b.ell("fore.L", (0.645, -0.03, 1.02), (0.10, 0.125, 0.19), (22, 4, 0), k=0.018, mir=True)
b.cone("fore.L", (0.67, 0.06, 1.14), (0.70, -0.11, 0.72), 0.12, 0.095, k=0.05, mir=True)
b.ell("hand.L", (0.70, -0.155, 0.61), (0.068, 0.118, 0.095), (15, 0, 0), k=0.045, mir=True)
FINGERS = [(-0.285, 0.90), (-0.200, 1.08), (-0.112, 1.02), (-0.030, 0.82)]
for y, l in FINGERS:
	root = lerp(-0.155, y, 0.72)
	b.tube("hand.L", [(0.705, root, 0.575), (0.752, y, 0.495), (0.748, y - 0.012, 0.495 - 0.115 * l), (0.700, y - 0.016, 0.495 - 0.20 * l)], [0.040, 0.0365, 0.031, 0.022], 10, k=0.012, mir=True)
	b.ell("hand.L", (0.755, y, 0.497), 0.040, k=0.012, mir=True)
b.tube("hand.L", [(0.665, -0.22, 0.63), (0.605, -0.29, 0.565), (0.585, -0.325, 0.47)], [0.042, 0.036, 0.026], 8, k=0.02, mir=True)
# legs: short and thick
b.cone("thigh.L", (0.19, 0.10, 0.92), (0.27, -0.03, 0.56), 0.175, 0.115, k=0.07, mir=True)
b.ell("thigh.L", (0.24, -0.03, 0.74), (0.12, 0.10, 0.18), (18, -6, 0), k=0.025, mir=True)
b.ell("thigh.L", (0.25, 0.13, 0.76), (0.10, 0.09, 0.17), (12, -6, 0), k=0.025, mir=True)
b.ell("shin.L", (0.27, -0.09, 0.53), (0.075, 0.06, 0.075), k=0.035, mir=True)
b.cone("shin.L", (0.27, -0.02, 0.52), (0.29, 0.09, 0.15), 0.105, 0.075, k=0.045, mir=True)
b.ell("shin.L", (0.285, 0.10, 0.38), (0.090, 0.085, 0.14), (-12, 0, 0), k=0.022, mir=True)
b.ell("foot.L", (0.29, 0.10, 0.09), (0.075, 0.085, 0.08), k=0.04, mir=True)
b.cone("foot.L", (0.29, 0.05, 0.09), (0.31, -0.11, 0.055), 0.075, 0.072, k=0.04, mir=True, flat_dir=(0, 0, 1), flat=0.8)
for x, y, r in [(0.235, -0.185, 0.042), (0.295, -0.215, 0.036), (0.345, -0.200, 0.034), (0.388, -0.165, 0.030)]:
	b.cone("foot.L", (lerp(0.305, x, 0.6), -0.09, 0.052), (x, y, 0.034), 0.04, r, k=0.02, mir=True)
# spine ridge and folds
for i in range(7):
	t = i / 6
	b.ell("chest" if t > 0.35 else "belly", (0, lerp(0.30, 0.10, t ** 2.2) + 0.075, lerp(1.10, 1.80, t)), 0.035, k=0.04)
for z, r in ((1.24, 0.30), (1.03, 0.25)):
	b.cut(Cone((0.17, -0.235, z), (0, -0.30, z - 0.02), 0.010, 0.012), 0.035, True)
b.cut(Ell((0, -0.315, 1.10), (0.02, 0.03, 0.025)), 0.03)
b.cut(Cone((0, -0.29, 1.34), (0, -0.30, 1.52), 0.010, 0.014), 0.05)
for i in range(3):
	b.cut(Cone((0.28, -0.13 + 0.03 * i, 1.33 - 0.055 * i), (0.36, 0.05, 1.37 - 0.055 * i), 0.006, 0.004), 0.03, True)
# an old wound: ribs showing on its left flank
b.cut(Ell((-0.27, -0.17, 1.27), (0.10, 0.09, 0.105), (0, 0, 30)), 0.03, color=(0.20, 0.03, 0.025))
# paint
b.paint(Ell((0, -0.24, 1.12), (0.20, 0.14, 0.18)), (0.45, 0.40, 0.33), 0.16, 0.7)
b.paint(Ell((0, -0.60, 1.62), (0.09, 0.05, 0.03)), FLESH, 0.05, 0.7)
b.paint(Ell((0.70, -0.20, 0.45), (0.12, 0.16, 0.12)), SKIN_DARK, 0.16, 0.85, True)
b.paint(Ell((0.30, -0.08, 0.02), (0.14, 0.24, 0.05)), SKIN_DARK, 0.14, 0.85, True)
b.paint(Ell((0.27, -0.13, 0.53), 0.05), FLESH, 0.07, 0.45, True)
b.paint(Ell((0.68, 0.17, 1.16), 0.05), FLESH, 0.08, 0.45, True)
b.paint(Ell((0, 0.30, 1.55), (0.45, 0.13, 0.35)), SKIN_DARK, 0.18, 0.6)


def skin_detail(p, n, color, cavity, edge):
	wrinkle = ridged(p * np.array([1.0, 1.0, 3.2]), 5.5, 3, 3)
	limb = smoothstep(0.34, 0.5, np.abs(p[:, 0]))
	fiber = ridged(p * np.array([3.0, 3.0, 0.7]), 9.0, 2, 8)
	veins = ridged(p + 0.05 * noise(p, 6, 9)[:, None], 4.2, 1, 21)
	veins = smoothstep(0.93, 0.995, veins) * limb * smoothstep(1.7, 1.4, p[:, 2])
	f1, f2, cid = cells(p, 13, 4)
	warts = smoothstep(0.30, 0.05, f1) * (cid > 0.80)
	lumps = fbm(p, 7, 3, 12)
	head = smoothstep(-0.34, -0.42, p[:, 1]) * smoothstep(1.45, 1.52, p[:, 2])
	d = 0.008 * lumps - 0.014 * smoothstep(0.62, 0.95, wrinkle) * (1 - 0.6 * limb) * (1 - 0.6 * head)
	d += 0.007 * (fiber - 0.5) * limb + 0.008 * veins + 0.014 * warts * (1 - head)
	rot = smoothstep(0.12, 0.40, fbm(p, 2.6, 4, 40))
	d -= 0.008 * rot * (1 - head)
	color = color * (1 - 0.55 * rot[:, None]) + np.array([0.27, 0.10, 0.085]) * 0.55 * rot[:, None]
	color = color * (1 - 0.35 * veins[:, None]) + np.array([0.12, 0.13, 0.19]) * 0.35 * veins[:, None]
	green = smoothstep(0.10, 0.45, fbm(p, 1.9, 3, 77)) * 0.35
	color = color * (1 - green[:, None]) + np.array([0.20, 0.25, 0.12]) * green[:, None]
#	Darker toward the ground, so the big shapes read when small
	color = color * (0.62 + 0.45 * smoothstep(0.1, 1.5, p[:, 2]))[:, None]
	return d.astype(F), color, np.zeros(len(p), dtype=F)


b.displace = skin_detail

# ------------------------------------------- bone, teeth and claws
h = Part("Bone", 0.0050, BONE)
for x, z, r, l in [(0.026, 1.603, 0.010, 0.035), (0.080, 1.606, 0.017, 0.085), (0.052, 1.605, 0.010, 0.035)]:
	h.tube("jaw", [(x, -0.592 + x * 0.35, z - 0.03), (x * 1.10, -0.607 + x * 0.35, z + l * 0.4), (x * 1.22, -0.592 + x * 0.35, z + l)], [r, r * 0.9, r * 0.25], 6, mir=True, tip_color=(0.75, 0.68, 0.5))
for x in (0.022, 0.048):
	h.tube("head", [(x, -0.578, 1.635), (x, -0.590, 1.605)], [0.011, 0.004], 4, mir=True)
# bone growing out of the shoulders and forearms
for pts, r in [
	([(0.42, 0.05, 1.74), (0.50, 0.08, 1.86), (0.50, 0.04, 1.97)], 0.050),
	([(0.53, 0.00, 1.70), (0.65, 0.02, 1.80), (0.69, -0.02, 1.90)], 0.044),
	([(0.52, 0.13, 1.66), (0.62, 0.20, 1.74), (0.65, 0.20, 1.82)], 0.036)]:
	h.tube("arm.L", pts, [r, r * 0.8, r * 0.12], 12, mir=True, tip_color=(0.78, 0.70, 0.52), color=(0.42, 0.33, 0.22))
for pts, r in [
	([(0.76, 0.12, 1.12), (0.82, 0.24, 1.17), (0.82, 0.32, 1.27)], 0.040),
	([(0.78, 0.08, 1.00), (0.85, 0.18, 1.02), (0.87, 0.26, 1.09)], 0.034),
	([(0.77, 0.02, 0.88), (0.83, 0.11, 0.88), (0.85, 0.17, 0.93)], 0.028)]:
	h.tube("fore.L", pts, [r, r * 0.8, r * 0.12], 10, mir=True, tip_color=(0.78, 0.70, 0.52), color=(0.42, 0.33, 0.22))
for y, l in FINGERS:
	y -= 0.016
	h.tube("hand.L", [(0.712, y, 0.507 - 0.20 * l), (0.676, y - 0.006, 0.460 - 0.20 * l), (0.615, y - 0.008, 0.435 - 0.20 * l)], [0.0215, 0.0185, 0.003], 7, mir=True, color=HORN, tip_color=(0.34, 0.26, 0.16))
h.tube("hand.L", [(0.587, -0.325, 0.485), (0.590, -0.340, 0.42), (0.620, -0.335, 0.375)], [0.0215, 0.018, 0.003], 7, mir=True, color=HORN, tip_color=(0.34, 0.26, 0.16))
for x, y, r in [(0.232, -0.215, 0.024), (0.297, -0.243, 0.020), (0.350, -0.226, 0.019), (0.394, -0.188, 0.017)]:
	h.tube("foot.L", [(x, y + 0.02, 0.045), (x, y - 0.015, 0.035), (x, y - 0.03, 0.014)], [r, r * 0.85, r * 0.3], 5, mir=True, color=HORN)
for i in range(4):
	z = 1.345 - i * 0.048
	h.tube("belly", [(-0.33, -0.03, z + 0.02), (-0.30, -0.13, z), (-0.20, -0.215, z - 0.015)], [0.015, 0.017, 0.013], 7)


def bone_detail(p, n, color, cavity, edge):
	rings = noise(p, 30, 3) * 0.0025 + 0.003 * ridged(p, 12, 2, 5)
	return rings.astype(F), color * (0.8 + 0.35 * noise(p, 9, 2))[:, None], np.zeros(len(p), dtype=F)


h.displace = bone_detail

# --------------------------------------------------- the gravestone
g = Part("Stone", 0.0085, STONE)
tilt = sculpt.euler(-7, 6, 4)
center = np.array([0.02, 0.43, 1.60])


def on_slab(x, y, z):
	return tuple(center + tilt @ np.array([x, y, z]))


g.box("slab", on_slab(0, 0, -0.10), (0.315, 0.070, 0.46), tilt, 0.02)
g.ops.append(Op(Cone(on_slab(0, 0, 0.36), on_slab(0, 0.0001, 0.36), 0.315, 0.315, tilt[:, 1], 0.225), "add", "slab", 0.01, STONE))
g.box("slab", on_slab(0, 0.0, -0.54), (0.36, 0.095, 0.075), tilt, 0.02)
# raised rim and a carved sign on the back: a sun going down
g.cut(Box(on_slab(0, 0.085, -0.05), (0.245, 0.030, 0.36), tilt, 0.015), 0.01)
g.ops.append(Op(Cone(on_slab(0, 0.085, 0.31), on_slab(0, 0.0851, 0.31), 0.245, 0.245, tilt[:, 1], 0.12), "cut", None, 0.01, STONE))
sign = (1.0, 0.0, 0.0)
for k in range(5):
	a = math.radians(18 + 36 * k)
	g.cut(Cone(on_slab(math.cos(a) * 0.115, 0.052, 0.13 + math.sin(a) * 0.115), on_slab(math.cos(a) * 0.19, 0.052, 0.13 + math.sin(a) * 0.19), 0.017, 0.011), 0.005, color=sign)
g.cut(Ell(on_slab(0, 0.055, 0.13), (0.075, 0.02, 0.075), (-7, 6, 4)), 0.005, color=sign)
g.cut(Cone(on_slab(-0.20, 0.052, 0.045), on_slab(0.20, 0.052, 0.045), 0.015, 0.015), 0.005, color=sign)
for k, w in enumerate((0.17, 0.13, 0.16)):
	g.cut(Cone(on_slab(-w, 0.052, -0.06 - 0.075 * k), on_slab(w * 0.9, 0.052, -0.06 - 0.075 * k), 0.012, 0.010), 0.005, color=sign)
# broken corner and a crack
g.cut(Ell(on_slab(0.36, 0, 0.52), (0.17, 0.3, 0.20), (0, 20, 0)), 0.01)
g.cut(Ell(on_slab(-0.36, 0.05, -0.10), (0.07, 0.2, 0.06), (0, 30, 0)), 0.01)
crack = [on_slab(0.20, 0.06, 0.36), on_slab(0.10, 0.06, 0.24), on_slab(0.13, 0.06, 0.05), on_slab(-0.02, 0.06, -0.14), on_slab(0.03, 0.06, -0.38)]
for a, c in zip(crack[:-1], crack[1:]):
	g.cut(Cone(a, c, 0.009, 0.008), 0.004, color=(0.05, 0.05, 0.045))


def stone_detail(p, n, color, cavity, edge):
	f1, f2, cid = cells(p, 7, 9)
	lit = smoothstep(0.45, 0.85, color[:, 0] - color[:, 1])
	color = np.where(color[:, :1] - color[:, 1:2] > 0.08, np.array([0.16, 0.07, 0.03], dtype=F), color)
	d = 0.010 * fbm(p, 9, 4, 3) - 0.010 * smoothstep(0.35, 0.0, f2 - f1) * (cid > 0.6)
	chips = smoothstep(0.35, 0.7, edge) * smoothstep(0.0, 0.35, noise(p, 14, 4))
	d -= 0.022 * chips
	moss = smoothstep(0.05, 0.4, fbm(p, 4, 4, 55) + 0.35 * n[:, 2] + 0.25 * cavity) * (1 - lit)
	d += 0.012 * moss * (0.6 + 0.6 * noise(p, 45, 6))
	color = color * (0.75 + 0.5 * fbm(p, 5, 4, 8))[:, None]
	color = color * (1 - moss[:, None] * 0.85) + np.array(MOSS) * moss[:, None] * 0.85
	return d.astype(F), color, (lit * (0.10 + 1.0 * smoothstep(-0.25, 0.35, fbm(p, 8, 3, 2)))).astype(F)


g.displace = stone_detail

# ------------------------------------------------- iron: chains, belt
c = Part("Iron", 0.0060, IRON)


def chain(points, bones, size, count):
	pts = curve(points, count)
	for i in range(count):
		a, z = pts[i], pts[i + 1]
		d = (z - a) / np.linalg.norm(z - a)
		mid = (a + z) / 2
		out = mid - np.array([0, 0.05, 1.40])
		out[2] *= 0.3
		side = np.cross(d, out / np.linalg.norm(out))
		side /= np.linalg.norm(side)
		if i % 2:
			side = np.cross(d, side)
		w = size * 0.55
		half = np.linalg.norm(z - a) * 0.62
		bone = bones[min(len(bones) - 1, int(i / count * len(bones)))]
		ring = [mid + d * half * math.cos(t) + side * w * math.sin(t) for t in np.linspace(0, 2 * math.pi, 11)]
		for q in range(10):
			c.cone(bone, ring[q], ring[q + 1], size * 0.23, size * 0.23, k=0.0, color=tuple(lerp(np.array(IRON), np.array(RUST), 0.5 * (i * 37 % 10) / 10)))


# across the chest, over both shoulders
chain([(0.27, 0.36, 1.70), (0.235, 0.14, 1.865), (0.20, -0.08, 1.80), (0.16, -0.27, 1.60), (0.02, -0.345, 1.42), (-0.17, -0.335, 1.24), (-0.36, -0.13, 1.14), (-0.36, 0.14, 1.12), (-0.24, 0.36, 1.18)], ["chest"] * 5 + ["belly"] * 4, 0.062, 34)
chain([(-0.27, 0.36, 1.70), (-0.235, 0.14, 1.865), (-0.20, -0.08, 1.80), (-0.16, -0.27, 1.60), (-0.02, -0.355, 1.42)], ["chest"], 0.062, 18)
c.tube("chest", [(0.05, -0.345, 1.42), (0, -0.365, 1.47), (-0.05, -0.345, 1.42), (0, -0.365, 1.37), (0.05, -0.345, 1.42)], [0.017, 0.017], 14, k=0.0)
# belt
ring = [(0.32 * math.sin(t), 0.09 - 0.285 * math.cos(t), 0.975 + 0.02 * math.cos(t)) for t in np.linspace(0, 2 * math.pi, 25)]
for a, z in zip(ring[:-1], ring[1:]):
	c.cone("hips", a, z, 0.042, 0.042, k=0.0, color=(0.10, 0.06, 0.04), flat_dir=(0, 0, 1), flat=1.0)
c.ell("hips", (0, -0.215, 0.995), (0.075, 0.035, 0.075), k=0.01, color=IRON)
# broken shackle on its right wrist
ring = [(-0.70 + 0.118 * math.sin(t), -0.10 - 0.128 * math.cos(t), 0.735 + 0.05 * math.cos(t)) for t in np.linspace(0, 2 * math.pi, 17)]
for a, z in zip(ring[:-1], ring[1:]):
	c.cone("fore.R", a, z, 0.034, 0.034, k=0.0)


def iron_detail(p, n, color, cavity, edge):
	r = smoothstep(-0.1, 0.4, fbm(p, 11, 3, 4))
	return (0.004 * fbm(p, 22, 3, 2)).astype(F), color * (1 - 0.6 * r[:, None]) + np.array(RUST) * 0.6 * r[:, None], np.zeros(len(p), dtype=F)


c.displace = iron_detail

# ------------------------------------------------------------ cloth
CLOTH_DIRT = (0.045, 0.030, 0.024)
CLOTH_FRAY = (0.36, 0.22, 0.14)


def front(u, v):
	x = (u - 0.5) * 2
	return (x * (0.255 + 0.03 * v), -0.225 - 0.045 * v + 0.115 * x * x, 0.985 - 0.56 * v)


def back(u, v):
	x = (u - 0.5) * 2
	return (x * (0.275 + 0.05 * v), 0.385 + 0.07 * v - 0.105 * x * x, 0.985 - 0.58 * v)


sheets = [cloth_sheet(front, ("hips", "cloth_f"), CLOTH, CLOTH_DIRT, CLOTH_FRAY, 4, folds=0.05), cloth_sheet(back, ("hips", "cloth_b"), CLOTH, CLOTH_DIRT, CLOTH_FRAY, 9, folds=0.055, out=(0, 1, 0))]

# ------------------------------------------------------------- eyes
e = Part("Eyes", 0.004, (0.10, 0.03, 0.01))
e.ell("head", (0.055, -0.547, 1.712), (0.019, 0.016, 0.014), mir=True, k=0.0)
e.displace = lambda p, n, color, cavity, edge: (np.zeros(len(p), dtype=F), color, np.ones(len(p), dtype=F))

rig = s.build()
materials = {
	"Skin": make_material("Skin", blotch=0.45, blotch_scale=4.5, spots=0.35, spot_color=(0.10, 0.05, 0.05), fold_color=(0.045, 0.018, 0.02), edge_color=(0.72, 0.68, 0.56), edge=0.45, roughness=0.55, bump=0.45, bump_scale=45, cells_bump=0.16, cells_scale=55, subsurface=0.12),
	"Bone": make_material("Bone", blotch=0.4, blotch_scale=9, spots=0.2, spot_color=(0.15, 0.08, 0.04), fold_color=(0.06, 0.03, 0.015), edge_color=(0.95, 0.88, 0.70), edge=0.35, roughness=0.5, bump=0.4, bump_scale=60, stretch=(1, 1, 0.4)),
	"Stone": make_material("Stone", blotch=0.4, blotch_scale=6, spots=0.4, spot_color=(0.10, 0.10, 0.09), fold_color=(0.02, 0.02, 0.015), edge_color=(0.75, 0.74, 0.68), edge=0.5, roughness=0.85, bump=0.8, bump_scale=30, specular=0.2, glow=(1.0, 0.16, 0.015), glow_strength=0.75),
	"Iron": make_material("Iron", blotch=0.4, blotch_scale=14, spots=0.4, spot_color=(0.28, 0.10, 0.03), fold_color=(0.02, 0.01, 0.01), edge_color=(0.65, 0.58, 0.50), edge=0.6, roughness=0.5, bump=0.5, bump_scale=60, metallic=0.35),
	"Cloth": make_material("Cloth", blotch=0.5, blotch_scale=7, spots=0.4, fold_color=(0.03, 0.008, 0.008), edge_color=(0.48, 0.24, 0.15), edge=0.35, roughness=0.9, bump=0.6, bump_scale=90, specular=0.1),
	"Eyes": make_material("Eyes", blotch=0, spots=0, fold=0, edge=0, glow=(1.0, 0.30, 0.03), glow_strength=14),
}
for i, sheet in enumerate(sheets):
	make_object("Cloth%d" % i, sheet, rig, materials["Cloth"])
for part in (b, h, g, c, e):
	data = part.build(s, DETAIL)
	print("PART", part.name, len(data["p"]), flush=True)
	make_object(part.name, data, rig, materials[part.name])

from champion_motion import animate
info = animate(s)
bpy.context.scene["creep_info"] = json.dumps(info)
bpy.ops.wm.save_as_mainfile(filepath=OUT, compress=True)
print("BUILT", OUT)
