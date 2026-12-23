# "Sexton" (normal): a starved gravedigger in yellowed burial
# linen, running with its spade over the shoulder and a corpse
# lantern swinging from the other hand.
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

SKIN = (0.36, 0.28, 0.20)
SKIN_DARK = (0.13, 0.085, 0.065)
FLESH = (0.36, 0.09, 0.06)
BONE = (0.60, 0.50, 0.31)
LINEN = (0.60, 0.47, 0.26)
LINEN_DIRT = (0.095, 0.060, 0.032)
WOOD = (0.17, 0.095, 0.045)
IRON = (0.17, 0.15, 0.14)
RUST = (0.33, 0.13, 0.05)

s = Skeleton()
s.add("hips", (0, 0.05, 0.96), (0, 0.06, 1.10))
s.add("belly", (0, 0.06, 1.10), (0, 0.04, 1.28), "hips")
s.add("chest", (0, 0.04, 1.28), (0, -0.09, 1.52), "belly")
s.add("neck", (0, -0.11, 1.50), (0, -0.21, 1.60), "chest")
s.add("head", (0, -0.21, 1.60), (0, -0.40, 1.62), "neck")
s.add("jaw", (0, -0.27, 1.55), (0, -0.40, 1.47), "head")
s.add("shoulder.L", (0.05, -0.05, 1.47), (0.215, -0.03, 1.47), "chest", True)
s.add("arm.L", (0.215, -0.03, 1.47), (0.29, 0.05, 1.15), "shoulder.L", True)
s.add("fore.L", (0.29, 0.05, 1.15), (0.30, -0.08, 0.86), "arm.L", True)
s.add("hand.L", (0.30, -0.08, 0.86), (0.30, -0.13, 0.68), "fore.L", True)
s.add("thigh.L", (0.105, 0.05, 0.93), (0.135, -0.03, 0.51), "hips", True)
s.add("shin.L", (0.135, -0.03, 0.51), (0.14, 0.07, 0.10), "thigh.L", True)
s.add("foot.L", (0.14, 0.07, 0.10), (0.15, -0.14, 0.03), "shin.L", True)
s.add("robe_f", (0, -0.09, 0.98), (0, -0.12, 0.55), "hips")
s.add("robe_b", (0, 0.20, 0.98), (0, 0.24, 0.50), "hips")
s.add("cape", (0, 0.13, 1.52), (0, 0.24, 1.05), "chest")
GRIP = (-0.30, -0.13, 0.76)
s.add("spade", GRIP, (-0.30, -0.13, 1.30), "hand.R")
HOOK = (0.30, -0.14, 0.70)
s.add("lantern", HOOK, (0.30, -0.14, 0.42), "hand.L")

# ------------------------------------------------------------ body
b = Part("Skin", 0.0068, SKIN)
b.ell("hips", (0, 0.06, 0.97), (0.135, 0.095, 0.105), k=0.05)
b.ell("belly", (0, 0.045, 1.13), (0.095, 0.070, 0.13), k=0.05)
b.ell("chest", (0, -0.005, 1.36), (0.155, 0.115, 0.165), (18, 0, 0), k=0.05)
b.ell("chest", (0, 0.035, 1.47), (0.145, 0.095, 0.085), (30, 0, 0), k=0.05)
b.ell("chest", (0.075, -0.085, 1.42), (0.070, 0.035, 0.060), (-10, 0, -14), k=0.02, mir=True)
for i in range(6):
	z = 1.385 - i * 0.040
	b.tube("chest" if i < 4 else "belly", [(0.150 - 0.006 * i, 0.03, z + 0.045), (0.150 - 0.008 * i, -0.055, z + 0.010), (0.085, -0.118 + 0.007 * i, z - 0.020), (0.022, -0.120 + 0.010 * i, z - 0.016)], [0.010, 0.013, 0.013, 0.008], 9, k=0.012, mir=True)
b.cone("neck", (0, -0.06, 1.49), (0, -0.23, 1.61), 0.062, 0.050, k=0.03)
b.ell("arm.L", (0.215, -0.03, 1.46), (0.072, 0.072, 0.075), k=0.03, mir=True)
b.cone("arm.L", (0.215, -0.03, 1.46), (0.288, 0.045, 1.16), 0.055, 0.038, k=0.03, mir=True)
b.ell("arm.L", (0.245, -0.025, 1.33), (0.042, 0.050, 0.095), (12, -14, 0), k=0.018, mir=True)
b.ell("fore.L", (0.29, 0.050, 1.15), 0.040, k=0.018, mir=True)
b.cone("fore.L", (0.29, 0.045, 1.14), (0.30, -0.075, 0.87), 0.044, 0.030, k=0.02, mir=True)
b.ell("fore.L", (0.305, 0.010, 1.055), (0.040, 0.047, 0.085), (24, 0, 0), k=0.016, mir=True)
b.ell("hand.L", (0.30, -0.105, 0.80), (0.034, 0.058, 0.060), (12, 0, 0), k=0.02, mir=True)
# fists: fingers closed around the shaft and the lantern's ring
for i in range(4):
	y = -0.172 + i * 0.030
	b.tube("hand.L", [(0.312, lerp(-0.105, y, 0.8), 0.775), (0.338, y, 0.735), (0.318, y - 0.004, 0.700), (0.285, y - 0.004, 0.708), (0.278, y, 0.735)], [0.019, 0.018, 0.016, 0.014, 0.011], 9, k=0.006, mir=True)
b.tube("hand.L", [(0.280, -0.125, 0.80), (0.262, -0.172, 0.765), (0.285, -0.195, 0.725)], [0.019, 0.017, 0.013], 6, k=0.01, mir=True)
b.cone("thigh.L", (0.10, 0.05, 0.93), (0.135, -0.02, 0.53), 0.080, 0.048, k=0.04, mir=True)
b.ell("thigh.L", (0.125, -0.015, 0.75), (0.052, 0.050, 0.13), (10, -4, 0), k=0.02, mir=True)
b.ell("shin.L", (0.135, -0.045, 0.51), (0.043, 0.038, 0.045), k=0.018, mir=True)
b.cone("shin.L", (0.135, -0.02, 0.50), (0.14, 0.065, 0.12), 0.046, 0.030, k=0.025, mir=True)
b.ell("shin.L", (0.14, 0.050, 0.38), (0.040, 0.046, 0.095), (-12, 0, 0), k=0.018, mir=True)
b.ell("foot.L", (0.14, 0.075, 0.065), (0.036, 0.046, 0.055), k=0.02, mir=True)
b.cone("foot.L", (0.14, 0.05, 0.07), (0.152, -0.10, 0.038), 0.036, 0.040, k=0.02, mir=True, flat_dir=(0, 0, 1), flat=0.75)
for i, (dx, y) in enumerate([(-0.036, -0.168), (-0.010, -0.178), (0.014, -0.170), (0.036, -0.152)]):
	b.cone("foot.L", (0.152 + dx * 0.6, -0.09, 0.034), (0.152 + dx, y, 0.020), 0.020, 0.018 if i == 0 else 0.0145, k=0.01, mir=True)
b.paint(Ell((0.30, -0.12, 0.74), (0.07, 0.10, 0.11)), SKIN_DARK, 0.09, 0.8, True)
b.paint(Ell((0.15, -0.04, 0.03), (0.09, 0.20, 0.09)), SKIN_DARK, 0.10, 0.9, True)
b.paint(Ell((0, -0.10, 1.28), (0.12, 0.06, 0.10)), FLESH, 0.07, 0.55)


def skin_detail(p, n, color, cavity, edge):
	d = 0.004 * fbm(p, 12, 3, 2) - 0.006 * smoothstep(0.55, 1.0, ridged(p * np.array([1.6, 1.6, 0.8]), 11, 2, 4))
	raw = smoothstep(0.10, 0.38, fbm(p, 5, 3, 9)) * 0.7
	color = color * (1 - raw[:, None]) + np.array([0.24, 0.06, 0.04]) * raw[:, None]
	grime = smoothstep(0.0, 0.4, fbm(p, 6, 4, 19)) * 0.6
	color = color * (1 - grime[:, None]) + np.array(SKIN_DARK) * grime[:, None]
	return (d - 0.003 * raw).astype(F), color, np.zeros(len(p), dtype=F)


b.displace = skin_detail

# ------------------------------------------------------------ skull
h = Part("Bone", 0.0040, BONE)
h.ell("head", (0, -0.265, 1.675), (0.088, 0.112, 0.095), (10, 0, 0), k=0.02)
h.ell("head", (0, -0.345, 1.615), (0.060, 0.050, 0.060), k=0.025)
h.cone("head", (0.070, -0.335, 1.648), (0.030, -0.375, 1.655), 0.024, 0.021, k=0.014, mir=True)
h.cone("head", (0.074, -0.315, 1.600), (0.040, -0.365, 1.592), 0.017, 0.014, k=0.012, mir=True)
h.cut(Ell((0.036, -0.374, 1.627), (0.024, 0.036, 0.021)), 0.008, True, (0.03, 0.012, 0.01))
h.cut(Ell((0.008, -0.393, 1.590), (0.008, 0.022, 0.015), (0, 14, 0)), 0.005, True, (0.03, 0.012, 0.01))
h.tube("jaw", [(0.068, -0.265, 1.575), (0.058, -0.315, 1.505), (0.032, -0.375, 1.478), (0.0, -0.388, 1.475)], [0.018, 0.018, 0.016, 0.017], 9, mir=True, k=0.008)
for i in range(5):
	a = math.radians(6 + 19 * i)
	x, y = 0.044 * math.sin(a), -0.345 - 0.050 * math.cos(a)
	h.cone("head", (x, y, 1.565), (x * 1.02, y, 1.536), 0.0085, 0.006, k=0.003, mir=True)
	h.cone("jaw", (x * 0.92, y + 0.008, 1.492), (x * 0.95, y + 0.006, 1.518), 0.008, 0.0055, k=0.003, mir=True)
h.displace = lambda p, n, color, cavity, edge: ((0.002 * fbm(p, 26, 3, 3)).astype(F), color * (0.7 + 0.55 * np.clip(0.5 + fbm(p, 14, 3, 2), 0, 1))[:, None], np.zeros(len(p), dtype=F))

e = Part("Eyes", 0.003, (0.10, 0.07, 0.02))
e.ell("head", (0.036, -0.362, 1.627), 0.0135, mir=True, k=0.0)
e.displace = lambda p, n, color, cavity, edge: (np.zeros(len(p), dtype=F), color, np.ones(len(p), dtype=F))

# ------------------------------------- linen: hood, wraps, belt cord
c = Part("Linen", 0.0062, LINEN)
# the hood: a thick shell, opened toward the face, with a peak that
# hangs back
c.ell("head", (0, -0.245, 1.690), (0.128, 0.150, 0.132), (8, 0, 0), k=0.03)
c.tube("head", [(0, -0.20, 1.76), (0, -0.09, 1.815), (0, 0.03, 1.790), (0, 0.10, 1.715)], [0.105, 0.075, 0.045, 0.012], 10, k=0.05)
c.cone("neck", (0, -0.15, 1.62), (0, -0.05, 1.50), 0.115, 0.155, k=0.05)
c.ell("chest", (0, -0.005, 1.500), (0.215, 0.150, 0.065), (22, 0, 0), k=0.05)
c.ell("arm.L", (0.215, -0.02, 1.475), (0.092, 0.095, 0.070), (0, 24, 0), k=0.035, mir=True)
c.cut(Ell((0, -0.345, 1.640), (0.096, 0.150, 0.110), (4, 0, 0)), 0.018, color=(0.06, 0.035, 0.02))
c.cut(Ell((0, -0.255, 1.655), (0.100, 0.125, 0.105), (8, 0, 0)), 0.01, color=(0.05, 0.03, 0.02))
c.cut(Ell((0, -0.33, 1.53), (0.080, 0.110, 0.075)), 0.02, color=(0.07, 0.04, 0.025))
c.cut(Ell((0, -0.02, 1.40), (0.165, 0.125, 0.085), (18, 0, 0)), 0.01)
for i in range(7):
	a = math.radians(-60 + 20 * i)
	c.cut(Cone((0.10 * math.sin(a), 0.085 - 0.03 * abs(math.sin(a)), 1.66), (0.19 * math.sin(a), 0.150 - 0.05 * abs(math.sin(a)), 1.50), 0.004, 0.009), 0.022)
rng = np.random.default_rng(4)
w = Part("Wraps", 0.0050, (0.50, 0.38, 0.19))
wrap(w, rng, "fore.L", (0.290, 0.030, 1.11), (0.300, -0.065, 0.895), 0.048, 0.034, 3.4, 0.019)
wrap(w, rng, "fore.R", (-0.290, 0.030, 1.11), (-0.300, -0.065, 0.895), 0.048, 0.034, 2.4, 0.019)
wrap(w, rng, "shin.L", (0.135, -0.005, 0.44), (0.140, 0.060, 0.15), 0.054, 0.034, 4.2, 0.021)
wrap(w, rng, "shin.R", (-0.135, -0.005, 0.40), (-0.140, 0.060, 0.15), 0.052, 0.034, 3.0, 0.021)
wrap(w, rng, "belly", (0, 0.05, 1.20), (0, 0.055, 1.04), 0.100, 0.122, 2.6, 0.026)
w.tube("fore.L", [(0.33, 0.0, 1.02), (0.37, 0.05, 0.93), (0.36, 0.09, 0.83)], [0.014, 0.017, 0.004], 8, k=0.006, flat_dir=(1, 0, 0), flat=0.3)
w.displace = wrap_detail


def linen_detail(p, n, color, cavity, edge):
	folds = ridged(p * np.array([1.6, 1.0, 0.55]), 7.5, 2, 3)
	d = 0.010 * (folds - 0.6) + 0.004 * fbm(p, 20, 3, 8)
	color = color * (0.42 + 0.85 * np.clip(0.5 + fbm(p, 6, 4, 6) + 0.25 * (folds - 0.6), 0, 1.1))[:, None]
	dirt = smoothstep(0.0, 0.4, fbm(p, 4.5, 4, 13) + 0.45 * cavity) * 0.75
	return d.astype(F), color * (1 - dirt[:, None]) + np.array(LINEN_DIRT) * dirt[:, None], np.zeros(len(p), dtype=F)


c.displace = linen_detail

# ---------------------------------------------- spade and lantern
t = Part("Tools", 0.0050, WOOD)
gx, gy, gz = GRIP
t.tube("spade", [(gx, gy, gz - 0.42), (gx + 0.006, gy, gz), (gx - 0.006, gy, gz + 0.42), (gx, gy, gz + 0.80)], [0.019, 0.018, 0.019, 0.020], 14)
t.cone("spade", (gx - 0.060, gy, gz - 0.43), (gx + 0.060, gy, gz - 0.43), 0.020, 0.020, k=0.008)
m = Part("Iron", 0.0050, IRON)
m.cone("spade", (gx, gy, gz + 0.70), (gx, gy, gz + 0.86), 0.029, 0.034, k=0.01)
m.box("spade", (gx, gy, gz + 1.00), (0.115, 0.017, 0.140), (0, 0, 0), 0.014, k=0.02)
m.cone("spade", (gx, gy, gz + 1.08), (gx, gy, gz + 1.20), 0.113, 0.030, k=0.02, flat_dir=(0, 1, 0), flat=0.15)
m.cut(Ell((gx + 0.12, gy, gz + 1.16), (0.055, 0.06, 0.05)), 0.004)
m.cut(Ell((gx - 0.055, gy, gz + 1.215), (0.030, 0.06, 0.035)), 0.004)
lx, ly, lz = HOOK
ring = [(lx + 0.034 * math.cos(q), ly, lz - 0.030 + 0.034 * math.sin(q)) for q in np.linspace(0, 2 * math.pi, 13)]
for q0, q1 in zip(ring[:-1], ring[1:]):
	m.cone("lantern", q0, q1, 0.0085, 0.0085)
m.cone("lantern", (lx, ly, lz - 0.070), (lx, ly, lz - 0.120), 0.014, 0.062, k=0.005)
m.cone("lantern", (lx, ly, lz - 0.122), (lx, ly, lz - 0.130), 0.076, 0.076, flat_dir=(0, 0, 1), flat=0.25)
m.cone("lantern", (lx, ly, lz - 0.300), (lx, ly, lz - 0.310), 0.078, 0.078, flat_dir=(0, 0, 1), flat=0.28)
for q in np.linspace(0, 2 * math.pi, 7)[:-1]:
	m.cone("lantern", (lx + 0.064 * math.cos(q), ly + 0.064 * math.sin(q), lz - 0.13), (lx + 0.064 * math.cos(q), ly + 0.064 * math.sin(q), lz - 0.30), 0.009, 0.009)


def iron_detail(p, n, color, cavity, edge):
	r = smoothstep(-0.1, 0.4, fbm(p, 11, 3, 4))
	return (0.004 * fbm(p, 18, 3, 2)).astype(F), color * (1 - 0.6 * r[:, None]) + np.array(RUST) * 0.6 * r[:, None], np.zeros(len(p), dtype=F)


m.displace = iron_detail
t.displace = lambda p, n, color, cavity, edge: ((0.0025 * noise(p * np.array([3, 3, 0.4]), 30, 5)).astype(F), color * (0.6 + 0.8 * np.clip(0.5 + fbm(p * np.array([3, 3, 0.4]), 14, 3, 2), 0, 1))[:, None], np.zeros(len(p), dtype=F))
g = Part("Flame", 0.0050, (0.10, 0.07, 0.03))
g.ell("lantern", (lx, ly, lz - 0.215), (0.052, 0.052, 0.080), k=0.0)
g.displace = lambda p, n, color, cavity, edge: (np.zeros(len(p), dtype=F), color, (0.55 + 0.5 * smoothstep(-0.10, 0.10, lz - 0.215 - p[:, 2] + 0.05 * noise(p, 18, 3))).astype(F))


# ------------------------------------------------- the hanging robe
def front(u, v):
	x = (u - 0.5) * 2
	return (x * (0.155 + 0.07 * v), -0.075 - 0.055 * v + 0.10 * x * x, 1.01 - 0.52 * v)


def back(u, v):
	x = (u - 0.5) * 2
	return (x * (0.165 + 0.10 * v), 0.165 + 0.07 * v - 0.09 * x * x, 1.02 - 0.64 * v)


def cape(u, v):
	x = (u - 0.5) * 2
	return (x * (0.200 + 0.08 * v), 0.135 + 0.085 * v - 0.075 * x * x, 1.53 - 0.62 * v)


FRAY = (0.70, 0.58, 0.36)
sheets = [
	cloth_sheet(front, ("hips", "robe_f"), LINEN, LINEN_DIRT, FRAY, 4, folds=0.045, ragged=0.42),
	cloth_sheet(back, ("hips", "robe_b"), LINEN, LINEN_DIRT, FRAY, 9, folds=0.055, ragged=0.38, out=(0, 1, 0)),
	cloth_sheet(cape, ("chest", "cape"), LINEN, LINEN_DIRT, FRAY, 15, folds=0.055, ragged=0.45, out=(0, 1, 0)),
]

rig = s.build()
CLOTH_LOOK = dict(blotch=0.45, blotch_scale=8, spots=0.35, spot_color=(0.14, 0.05, 0.025), fold_color=(0.04, 0.024, 0.012), edge_color=(0.78, 0.66, 0.42), edge=0.35, roughness=0.95, bump=0.5, bump_scale=130, specular=0.1)
materials = {
	"Skin": make_material("Skin", blotch=0.45, blotch_scale=9, spots=0.35, spot_color=(0.08, 0.04, 0.03), fold_color=(0.03, 0.014, 0.012), edge_color=(0.66, 0.54, 0.40), edge=0.45, roughness=0.55, bump=0.45, bump_scale=70),
	"Bone": make_material("Bone", blotch=0.4, blotch_scale=16, spots=0.25, spot_color=(0.14, 0.09, 0.04), fold_color=(0.05, 0.03, 0.015), edge_color=(0.95, 0.88, 0.68), edge=0.4, roughness=0.5, bump=0.35, bump_scale=90),
	"Eyes": make_material("Eyes", blotch=0, spots=0, fold=0, edge=0, glow=(1.0, 0.72, 0.22), glow_strength=7),
	"Linen": make_material("Linen", **CLOTH_LOOK),
	"Wraps": make_material("Wraps", **WRAP_LOOK),
	"Tools": make_material("Tools", blotch=0.4, blotch_scale=12, spots=0.3, fold_color=(0.03, 0.015, 0.008), edge_color=(0.46, 0.32, 0.18), edge=0.45, roughness=0.8, bump=0.5, bump_scale=60, stretch=(3, 3, 0.4)),
	"Iron": make_material("Iron", blotch=0.4, blotch_scale=14, spots=0.4, spot_color=(0.28, 0.10, 0.03), fold_color=(0.02, 0.01, 0.01), edge_color=(0.70, 0.66, 0.60), edge=0.6, roughness=0.5, bump=0.5, bump_scale=60, metallic=0.35),
	"Flame": make_material("Flame", blotch=0, spots=0, fold=0, edge=0, glow=(1.0, 0.62, 0.16), glow_strength=2.2),
}
for i, sheet in enumerate(sheets):
	make_object("Robe%d" % i, sheet, rig, materials["Linen"])
for part in (b, h, e, c, w, t, m, g):
	data = part.build(s, DETAIL)
	print("PART", part.name, len(data["p"]), flush=True)
	make_object(part.name, data, rig, materials[part.name])

from normal_motion import animate
bpy.context.scene["creep_info"] = json.dumps(animate(s))
bpy.ops.wm.save_as_mainfile(filepath=OUT, compress=True)
print("BUILT", OUT)
