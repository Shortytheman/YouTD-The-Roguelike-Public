# What the two challenge creeps share: old funeral bells with blue
# ghost fire in them, and pale drowned flesh
import math

import numpy as np

from sculpt import *

IRON = (0.050, 0.095, 0.120)
PATINA = (0.070, 0.290, 0.340)
RIM = (0.36, 0.50, 0.50)
SKIN = (0.25, 0.42, 0.56)
SKIN_DARK = (0.075, 0.100, 0.145)
BRUISE = (0.16, 0.15, 0.30)
BONE = (0.66, 0.66, 0.58)
CLAW = (0.055, 0.065, 0.085)
ICE = (0.10, 0.55, 1.0)


# Cast metal: pitted, green-blue streaks running down, and lit
# blue where the fire touches it (light: 0..1 for each point)
def bell_detail(light, scale=1.0):
	def detail(p, n, color, cavity, edge):
		q = p * scale
		d = 0.006 * fbm(q, 7, 4, 3) - 0.010 * smoothstep(0.30, 0.55, noise(q, 15, 8)) - 0.012 * smoothstep(0.45, 0.8, edge) * smoothstep(0.0, 0.3, noise(q, 10, 4))
		run = fbm(q * np.array([1.0, 1.0, 0.16]), 7.5, 4, 5) + 0.35 * fbm(q, 9, 3, 6) + 0.35 * cavity
		green = smoothstep(0.02, 0.38, run) * 0.85
		color = color * (0.7 + 0.7 * np.clip(0.5 + fbm(q, 5, 4, 2), 0, 1))[:, None]
		color = color * (1 - green[:, None]) + np.array(PATINA) * (0.55 + 0.8 * np.clip(0.5 + fbm(q, 11, 3, 9), 0, 1))[:, None] * green[:, None]
		return (d / scale).astype(F), color, np.clip(light(p), 0, 1).astype(F)
	return detail


def skin_detail(scale=1.0, dark_below=1.1):
	def detail(p, n, color, cavity, edge):
		q = p * scale
		fiber = ridged(q * np.array([2.6, 2.6, 0.7]), 8.0, 3, 8)
		veins = smoothstep(0.92, 0.995, ridged(q + 0.05 * noise(q, 6, 9)[:, None], 4.4, 1, 21))
		d = 0.007 * fbm(q, 7, 3, 12) + 0.012 * (fiber - 0.5) - 0.012 * smoothstep(0.60, 0.95, ridged(q * np.array([1, 1, 3.0]), 5, 3, 3)) + 0.007 * veins
		bruise = smoothstep(0.05, 0.38, fbm(q, 2.6, 4, 40)) * 0.7
		color = color * (1 - bruise[:, None]) + np.array(BRUISE) * bruise[:, None]
		rot = smoothstep(0.16, 0.42, fbm(q, 3.2, 4, 90)) * 0.55
		color = color * (1 - rot[:, None]) + np.array([0.13, 0.22, 0.21]) * rot[:, None]
		color = color * (1 - 0.55 * veins[:, None]) + np.array([0.04, 0.10, 0.24]) * 0.55 * veins[:, None]
		color = color * (0.58 + 0.48 * smoothstep(0.05, dark_below, p[:, 2]))[:, None]
		return (d / scale).astype(F), color, np.zeros(len(p), dtype=F)
	return detail


def bone_detail(p, n, color, cavity, edge):
	return (0.0035 * fbm(p, 18, 3, 3)).astype(F), color * (0.66 + 0.62 * np.clip(0.5 + fbm(p, 8, 4, 2), 0, 1))[:, None], np.zeros(len(p), dtype=F)


# Tongues of fire around a middle: they lean out, then in and up.
# bones from low to high
def tongues(part, bones, rng, at, radius, height, count, width):
	at = np.array(at, dtype=float)
	for i in range(count):
		a = 2 * math.pi * (i + rng.uniform(-0.25, 0.25)) / count
		r = radius * rng.uniform(0.45, 1.0)
		h = height * rng.uniform(0.45, 0.85)
		out = np.array([math.sin(a), math.cos(a), 0.0])
		side = np.array([math.cos(a), -math.sin(a), 0.0]) * rng.uniform(-0.5, 0.5) * radius
		part.tube(bones, [at + out * r * 0.7, at + out * r * 1.15 + [0, 0, h * 0.35] + side * 0.4, at + out * r * 0.8 + [0, 0, h * 0.68] + side, at + out * r * 0.95 + [0, 0, h]], [width * 0.9, width, width * 0.55, width * 0.06], 11, k=0.05)
	part.tube(bones, [at, at + [0.02, 0, height * 0.4], at + [-0.05 * height, 0.03, height * 0.72], at + [0.05 * height, 0.06, height]], [radius * 0.85, radius * 0.80, radius * 0.40, 0.006], 14, k=0.08)


# Hottest low in the middle, blue at the tips
def flame_detail(low, high, seed=3):
	def detail(p, n, color, cavity, edge):
		up = np.clip((p[:, 2] - low) / (high - low), 0, 1)
		heat = 0.95 - 1.0 * up ** 0.8 + 0.5 * fbm(p * np.array([1, 1, 0.5]), 9, 3, seed) + 0.25 * cavity
		return (0.022 * fbm(p * np.array([1, 1, 0.45]), 9, 3, seed)).astype(F), color, np.clip(heat, 0, 1).astype(F)
	return detail


def glow_all(p, n, color, cavity, edge):
	return np.zeros(len(p), dtype=F), color, np.ones(len(p), dtype=F)


def materials():
	return {
		"Skin": make_material("Skin", blotch=0.4, blotch_scale=5, spots=0.35, spot_color=(0.05, 0.07, 0.13), fold_color=(0.012, 0.022, 0.045), edge_color=(0.66, 0.88, 1.0), edge=0.42, roughness=0.5, bump=0.45, bump_scale=48, subsurface=0.08),
		"Bell": make_material("Bell", blotch=0.4, blotch_scale=7, spots=0.35, spot_color=(0.02, 0.03, 0.04), fold_color=(0.006, 0.012, 0.018), edge_color=RIM, edge=0.65, roughness=0.5, bump=0.6, bump_scale=48, metallic=0.25, glow=ICE, glow_strength=0.8),
		"Bone": make_material("Bone", blotch=0.4, blotch_scale=9, spots=0.3, spot_color=(0.10, 0.11, 0.12), fold_color=(0.025, 0.030, 0.045), edge_color=(0.96, 0.97, 0.90), edge=0.4, roughness=0.5, bump=0.4, bump_scale=60),
		"Eyes": make_material("Eyes", blotch=0, spots=0, fold=0, edge=0, glow=(0.25, 0.75, 1.0), glow_strength=6),
		"Cloth": make_material("Cloth", blotch=0.5, blotch_scale=7, spots=0.35, fold_color=(0.010, 0.014, 0.022), edge_color=(0.42, 0.50, 0.54), edge=0.35, roughness=0.92, bump=0.6, bump_scale=90, specular=0.1),
		"Flame": make_flame("Flame"),
	}
