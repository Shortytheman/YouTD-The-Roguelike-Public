# "Tolling" (challenge mass): a small drowned thing that lives under
# a cracked bell like a snail in its shell and leaps on frog's legs,
# dragging the clapper behind it. The Knell's brood.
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
s.add("hips", (0, 0.20, 0.42), (0, 0.02, 0.50))
s.add("chest", (0, 0.02, 0.50), (0, -0.20, 0.58), "hips")
s.add("bell", (0, 0.21, 0.74), (0, 0.33, 1.00), "chest")
s.add("flame1", (0, 0.35, 1.03), (0, 0.38, 1.17), "bell")
s.add("flame2", (0, 0.38, 1.17), (0, 0.42, 1.34), "flame1")
s.add("neck", (0, -0.18, 0.56), (0, -0.30, 0.58), "chest")
s.add("head", (0, -0.30, 0.58), (0, -0.52, 0.54), "neck")
s.add("jaw", (0, -0.33, 0.50), (0, -0.50, 0.42), "head")
s.add("arm.L", (0.15, -0.14, 0.52), (0.36, -0.06, 0.36), "chest", True)
s.add("fore.L", (0.36, -0.06, 0.36), (0.31, -0.32, 0.13), "arm.L", True)
s.add("hand.L", (0.31, -0.32, 0.13), (0.32, -0.45, 0.03), "fore.L", True)
s.add("thigh.L", (0.15, 0.18, 0.40), (0.42, -0.08, 0.52), "hips", True)
s.add("shin.L", (0.42, -0.08, 0.52), (0.36, 0.28, 0.22), "thigh.L", True)
s.add("foot.L", (0.36, 0.28, 0.22), (0.39, -0.06, 0.03), "shin.L", True)
s.add("tail1", (0, 0.34, 0.40), (0, 0.58, 0.34), "hips")
s.add("tail2", (0, 0.58, 0.34), (0, 0.80, 0.30), "tail1")
s.add("tail3", (0, 0.80, 0.30), (0, 1.02, 0.28), "tail2")

# ------------------------------------------------------------ flesh
b = Part("Skin", 0.0058, SKIN)
b.ell("hips", (0, 0.18, 0.44), (0.16, 0.17, 0.13), (-15, 0, 0), k=0.05)
b.ell("chest", (0, -0.03, 0.52), (0.165, 0.20, 0.135), (-18, 0, 0), k=0.05)
b.cone("neck", (0, -0.16, 0.56), (0, -0.33, 0.57), 0.080, 0.066, k=0.04)
for k in range(5):
	b.ell("neck" if k < 2 else "chest", (0, -0.28 + 0.07 * k, 0.645 + 0.010 * k), (0.014, 0.024, 0.024), k=0.018)
b.displace = skin_detail(1.7, 0.6)

# Legs and arms are pieces of their own: they fold so far that skin
# grown together with the body or each other would stretch
legs = Part("Skin_legs", 0.0058, SKIN)
legs.ell("thigh.L", (0.13, 0.18, 0.41), (0.105, 0.110, 0.100), k=0.03, mir=True)
# great folded hind legs
legs.cone("thigh.L", (0.14, 0.17, 0.41), (0.41, -0.07, 0.515), 0.105, 0.062, k=0.04, mir=True)
legs.ell("thigh.L", (0.27, 0.03, 0.495), (0.165, 0.080, 0.090), (0, -18, -42), k=0.025, mir=True)
legs.ell("thigh.L", (0.30, 0.06, 0.425), (0.140, 0.070, 0.070), (0, -18, -42), k=0.022, mir=True)
legs.ell("shin.L", (0.42, -0.085, 0.52), (0.056, 0.054, 0.056), k=0.02, mir=True)
legs.cone("shin.L", (0.42, -0.06, 0.50), (0.36, 0.27, 0.235), 0.060, 0.033, k=0.025, mir=True)
legs.ell("shin.L", (0.405, 0.05, 0.405), (0.050, 0.115, 0.062), (-40, 0, 8), k=0.018, mir=True)
legs.ell("foot.L", (0.36, 0.285, 0.215), (0.038, 0.045, 0.042), k=0.02, mir=True)
legs.cone("foot.L", (0.36, 0.26, 0.195), (0.385, 0.06, 0.055), 0.038, 0.040, k=0.02, mir=True)
TOES = [(-0.095, 0.86), (-0.030, 1.06), (0.036, 1.02), (0.098, 0.82)]
for dx, long in TOES:
	legs.tube("foot.L", [(0.385 + dx * 0.25, 0.060, 0.050), (0.387 + dx * 0.75, 0.060 - 0.080 * long, 0.042), (0.389 + dx * 1.15, 0.060 - 0.165 * long, 0.024)], [0.031, 0.024, 0.017], 7, k=0.012, mir=True)
legs.paint(Ell((0.38, 0.05, 0.06), (0.16, 0.24, 0.09)), SKIN_DARK, 0.10, 0.85, True)
legs.displace = skin_detail(1.7, 0.6)
arms = Part("Skin_arms", 0.0058, SKIN)
arms.ell("arm.L", (0.125, -0.14, 0.53), (0.064, 0.068, 0.062), k=0.02, mir=True)
arms.cone("arm.L", (0.13, -0.14, 0.53), (0.36, -0.06, 0.36), 0.056, 0.034, k=0.03, mir=True)
arms.ell("arm.L", (0.25, -0.11, 0.45), (0.080, 0.045, 0.046), (0, 36, 18), k=0.02, mir=True)
arms.ell("arm.L", (0.36, -0.055, 0.36), 0.040, k=0.015, mir=True)
arms.cone("fore.L", (0.36, -0.07, 0.35), (0.31, -0.31, 0.145), 0.040, 0.027, k=0.02, mir=True)
arms.ell("fore.L", (0.355, -0.13, 0.31), (0.038, 0.075, 0.046), (42, 0, 0), k=0.015, mir=True)
arms.ell("hand.L", (0.31, -0.345, 0.105), (0.040, 0.052, 0.036), (30, 0, 0), k=0.02, mir=True)
FINGERS = [(-0.062, 0.90), (-0.018, 1.10), (0.028, 1.05), (0.072, 0.85)]
for dx, long in FINGERS:
	arms.tube("hand.L", [(0.312 + dx * 0.5, -0.370, 0.095), (0.312 + dx, -0.415, 0.082), (0.312 + dx * 1.25, -0.415 - 0.060 * long, 0.030)], [0.019, 0.017, 0.012], 7, k=0.008, mir=True)
arms.paint(Ell((0.31, -0.40, 0.07), (0.11, 0.12, 0.08)), SKIN_DARK, 0.09, 0.85, True)
arms.displace = skin_detail(1.7, 0.6)

# ------------------------------------------------------------- bell
i = Part("Bell", 0.0062, IRON)
TILT = (-25, 0, 0)
TURN = euler(*TILT)
TOP = np.array([0, 0.345, 1.030])
PROFILE = [(0.105, 0.03), (0.195, -0.02), (0.225, -0.09), (0.242, -0.27), (0.278, -0.42), (0.345, -0.54), (0.385, -0.60)]


def on_bell(angle, r, z):
	a = math.radians(angle)
	return TOP + TURN @ np.array([r * math.sin(a), -r * math.cos(a), z])


bell(i, "bell", TOP, PROFILE, 0.040, TILT, k=0.012)
for z, r, h in ((-0.125, 0.236, 0.013), (-0.165, 0.238, 0.008), (-0.415, 0.286, 0.012), (-0.580, 0.392, 0.020)):
	i.ops.append(Op(Disc(on_bell(0, 0, z + h), on_bell(0, 0, z - h), r, r + 0.006), "add", "bell", 0.008, IRON))
for (r0, z0), (r1, z1) in zip(PROFILE[1:-1], PROFILE[2:]):
	i.ops.append(Op(Disc(on_bell(0, 0, z0 - (0.03 if z0 > -0.05 else 0)), on_bell(0, 0, z1 - (0.04 if z1 < -0.59 else 0)), r0 - 0.042, r1 - 0.042), "cut", None, 0.0, IRON))
for a in (55, 125, 235, 305):
	i.tube("bell", [on_bell(a, 0.13, -0.01), on_bell(a, 0.175, 0.06), on_bell(a, 0.15, 0.11 + 0.03 * (a % 2))], [0.032, 0.028, 0.014], 6, k=0.015)
i.cut(Cone(on_bell(0, 0, -0.06), on_bell(0, 0, 0.12), 0.100, 0.115), 0.01)
# broken rim: a gap over the face, room for the legs, cracks
CRACKS = [([(8, 0.38, -0.66), (-4, 0.33, -0.50), (9, 0.27, -0.38), (-3, 0.25, -0.24)], (0.120, 0.008)), ([(74, 0.40, -0.66), (66, 0.35, -0.52), (76, 0.28, -0.40)], (0.115, 0.008)), ([(-74, 0.40, -0.66), (-68, 0.35, -0.52), (-80, 0.28, -0.38)], (0.115, 0.008)),
	([(168, 0.42, -0.66), (178, 0.35, -0.52), (166, 0.28, -0.38), (176, 0.25, -0.22), (165, 0.23, -0.10)], (0.052, 0.010)), ([(-150, 0.42, -0.66), (-143, 0.35, -0.53), (-150, 0.30, -0.44)], (0.040, 0.006))]
for pts, (r0, r1) in CRACKS:
	line = curve([on_bell(*q) for q in pts], 9)
	for j in range(9):
		inward = TOP - line[j]
		axis = TURN @ np.array([0, 0, 1.0])
		inward = inward - axis * (inward @ axis)
		i.cut(Cone(line[j], line[j + 1], lerp(r0, r1, j / 9), lerp(r0, r1, (j + 1) / 9), flat_dir=inward, flat=3.0), 0.005)


def light(p):
	return 0.5 * smoothstep(0.17, 0.05, np.linalg.norm(p - (TOP + TURN @ np.array([0, 0, 0.03])), axis=1))


i.displace = bell_detail(light, 1.7)

# the clapper on its chain, its tail
t = Part("Bell_tail", 0.0052, IRON)
links = curve([(0, 0.32, 0.41), (0, 0.50, 0.355), (0, 0.72, 0.315), (0, 0.90, 0.295)], 9)
for n in range(9):
	q0, q1 = links[n], links[n + 1]
	d = (q1 - q0) / np.linalg.norm(q1 - q0)
	side = np.array([1.0, 0, 0]) if n % 2 else np.cross(d, [1.0, 0, 0])
	ring = [(q0 + q1) / 2 + d * 0.046 * math.cos(a) + side * 0.024 * math.sin(a) for a in np.linspace(0, 2 * math.pi, 9)]
	bone = "tail1" if n < 4 else "tail2" if n < 7 else "tail3"
	for c0, c1 in zip(ring[:-1], ring[1:]):
		t.cone(bone, c0, c1, 0.0105, 0.0105, k=0.0)
t.ell("tail3", (0, 0.975, 0.285), (0.068, 0.078, 0.068), k=0.02)
t.cone("tail3", (0, 1.03, 0.28), (0, 1.09, 0.275), 0.026, 0.020, k=0.015)
t.displace = bell_detail(lambda p: np.zeros(len(p)), 1.7)

# ---------------------------------------------------- skull, claws
h = Part("Bone", 0.0040, BONE)
h.ell("head", (0, -0.385, 0.605), (0.115, 0.130, 0.105), (8, 0, 0), k=0.02)
h.ell("head", (0, -0.480, 0.540), (0.074, 0.056, 0.050), k=0.03)
h.cone("head", (0.088, -0.445, 0.605), (0.020, -0.500, 0.595), 0.026, 0.023, k=0.018, mir=True)
h.cut(Ell((0.050, -0.500, 0.572), (0.036, 0.055, 0.032), (0, 18, 0)), 0.010, True, (0.01, 0.02, 0.05))
h.cut(Ell((0.010, -0.540, 0.525), (0.009, 0.024, 0.018), (0, 10, 0)), 0.006, True, (0.01, 0.02, 0.05))
h.cut(Cone((0.03, -0.44, 0.71), (0.07, -0.34, 0.705), 0.006, 0.004), 0.006, color=(0.04, 0.05, 0.07))
h.tube("jaw", [(0.088, -0.36, 0.530), (0.078, -0.42, 0.455), (0.040, -0.520, 0.425), (0.0, -0.545, 0.420)], [0.022, 0.024, 0.022, 0.022], 8, k=0.012, mir=True)
for k in range(4):
	x, y = 0.010 + 0.019 * k, -0.538 + 0.013 * k
	h.cone("head", (x, y, 0.500), (x, y - 0.004, 0.455 - 0.012 * (k == 2)), 0.0095, 0.004, k=0.003, mir=True)
	h.cone("jaw", (x, y + 0.004, 0.432), (x, y + 0.001, 0.470 + 0.014 * (k == 3)), 0.0090, 0.004, k=0.003, mir=True)
for dx, l in FINGERS:
	x, y = 0.312 + dx * 1.25, -0.415 - 0.060 * l
	h.tube("hand.L", [(x, y + 0.004, 0.036), (x + dx * 0.1, y - 0.028, 0.030), (x + dx * 0.15, y - 0.046, 0.008)], [0.0125, 0.0105, 0.002], 6, mir=True, color=CLAW, tip_color=(0.34, 0.42, 0.46))
for dx, l in TOES:
	x, y = 0.389 + dx * 1.15, 0.060 - 0.165 * l
	h.tube("foot.L", [(x, y + 0.004, 0.030), (x + dx * 0.1, y - 0.036, 0.030), (x + dx * 0.15, y - 0.060, 0.008)], [0.0165, 0.0135, 0.002], 6, mir=True, color=CLAW, tip_color=(0.34, 0.42, 0.46))
h.tube("shin.L", [(0.425, -0.11, 0.545), (0.455, -0.175, 0.590), (0.460, -0.200, 0.655)], [0.028, 0.021, 0.003], 7, mir=True, color=(0.36, 0.38, 0.36), tip_color=(0.80, 0.80, 0.70))
h.tube("shin.L", [(0.365, 0.29, 0.240), (0.375, 0.355, 0.255), (0.375, 0.400, 0.300)], [0.021, 0.016, 0.002], 6, mir=True, color=(0.36, 0.38, 0.36), tip_color=(0.80, 0.80, 0.70))
h.displace = bone_detail

e = Part("Eyes", 0.003, (0.02, 0.08, 0.15))
e.ell("head", (0.048, -0.478, 0.572), 0.0140, mir=True, k=0.0)
e.displace = glow_all

# ------------------------------------------------------ ghost fire
f = Part("Flame", 0.0060, (0.1, 0.5, 1.0))
tongues(f, ["flame1", "flame2"], np.random.default_rng(4), TOP + TURN @ np.array([0, 0, -0.02]), 0.072, 0.36, 6, 0.028)
f.displace = flame_detail(1.02, 1.34)

rig = s.build()
look = materials()
for part in (b, legs, arms, i, t, h, e, f):
	data = part.build(s, DETAIL)
	print("PART", part.name, len(data["p"]), flush=True)
	obj = make_object(part.name, data, rig, look[part.name.split("_")[0]])
	if part is f:
		obj.visible_shadow = False

from challenge_mass_motion import animate
bpy.context.scene["creep_info"] = json.dumps(animate(s))
bpy.ops.wm.save_as_mainfile(filepath=OUT, compress=True)
print("BUILT", OUT)
