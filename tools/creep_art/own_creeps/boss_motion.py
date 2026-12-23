# The Tumulus' knuckle walk: a slow, rolling gait where the whole
# hill sinks onto each fist, stones and roots shaking after. Its
# death: rears up, the arms give way, it crashes down and settles.
from motion import *
from sculpt import *

STEP = 1.16
ON_GROUND = 0.40


def walk_pose(s, u):
	p = Pose(s)
	mid = ON_GROUND / 2
	c = swing(u, -mid)
	land = 4 * math.pi * (u - mid + 0.03)
	drop = -0.085 - 0.070 * math.cos(land) - 0.014 * math.cos(2 * land + 0.6)
	twist = swing(u)
	p.turn("hips", x=3 + 3.5 * wave(2 * u, 0.10), y=6 * c, z=8 * twist, shift=(-0.055 * c, 0, drop))
	p.turn("chest", x=-1 - 5 * wave(2 * u, 0.02), y=-12 * c, z=-15 * twist)
	p.turn("mound", x=2.2 * wave(2 * u, -0.14), y=3.0 * swing(u, -mid - 0.12))
	rest_of_mound(p, s)
	p.turn("neck", x=4 + 6 * wave(2 * u, -0.06), y=5 * c, z=7 * twist)
	p.turn("head", x=2 + 6 * wave(2 * u, -0.13), y=7 * swing(u, -mid - 0.06), z=6 * swing(u, -0.08))
	p.turn("jaw", x=5 + 8 * wave(2 * u, 0.03))
	p.turn("beard", x=-8 + 13 * wave(2 * u, -0.25), y=11 * swing(u, -mid - 0.20))
	for side, sign, phase in (("L", 1, 0.0), ("R", -1, 0.5)):
		y, z, pitch = stride(u + phase, STEP, ON_GROUND, 0.34, toe_up=0, heel_up=30)
		limb(p, s, "arm", "fore", "hand", side, y, z, pitch, bend=(0.95, 0.9, 0.35), tip=0.08)
		y, z, pitch = stride(u + phase + 0.5, STEP * 0.999, ON_GROUND, 0.18, toe_up=8, heel_up=30)
		limb(p, s, "thigh", "shin", "foot", side, y, z, pitch, bend=(0.8, -1.0, 0.25), tip=0.05)
		p.turn("roots." + side, x=-10 + 12 * wave(2 * u, -0.22), y=sign * 3 + 10 * swing(u, -mid - 0.2))
	return p


DEATH_SECONDS = 2.1
LOOSE = ["earth", "tomb", "wall1", "wall2", "wall3", "cap"] + ["stone%d" % i for i in range(1, 7)] + ["clod%d" % i for i in range(12)]


# Everything the giant carries stays where it is on its back
def rest_of_mound(p, s):
	for name in LOOSE:
		p.turn(name)


# Where each stone ends: around the giant, the tomb in ruins by
# its head
RUINS = [
	("wall1", 0.64, 1.14, (-0.62, -1.52, 0.10), (0, 90, 30), 0.35, 0), ("wall2", 0.66, 1.22, (-1.42, -0.98, 0.12), (0, 82, -35), 0.45, 0),
	("wall3", 0.62, 1.10, (-0.12, -1.72, 0.09), (90, 0, 20), 0.30, 0), ("cap", 0.62, 1.30, (-0.92, -1.22, 0.42), (84, 14, 50), 0.80, 0),
	("stone1", 0.74, 1.30, (-1.30, 0.22, 0.30), (30, 0, 60), 0.60, 1), ("stone2", 0.74, 1.40, (0.78, -0.88, 0.30), (10, 0, -30), 0.75, 1),
	("stone3", 0.75, 1.42, (-1.15, 0.78, 0.42), (20, 0, 110), 0.70, 1), ("stone4", 0.75, 1.44, (1.05, 0.55, 0.34), (15, 0, 15), 0.75, 1),
	("stone5", 0.76, 1.56, (-0.42, 1.42, 0.12), (74, 0, 170), 0.35, 0), ("stone6", 0.76, 1.60, (0.42, 1.36, 0.16), (66, 0, 200), 0.35, 0)]


# What doesn't lie still yet: the capstone stands on its edge for a
# moment and topples, the standing stones roll on
ROLLS = [
	("cap", 1.55, 1.95, (-1.08, -1.30, 0.29), (16, -15, 35), 0.05, 0), ("stone1", 1.36, 1.72, (-1.58, 0.30, 0.08), (90, 0, 60), 0.05, 0),
	("stone2", 1.44, 1.95, (1.02, -1.08, 0.08), (90, 0, -30), 0.06, 0), ("stone3", 1.48, 2.05, (-1.42, 0.92, 0.08), (90, 0, 110), 0.06, 0),
	("stone4", 1.50, 1.85, (1.42, 0.62, 0.08), (90, 0, 15), 0.05, 0)]


# The right arm gives way, it dives on its face and its skull hits
# the ground; the tomb is thrown over its head and breaks apart; its
# arm claws at the air and sinks while the earth slides down over it:
# a burial mound again. The 8 pictures are 0.3 s apart.
def death_pose(s, t):
	p = Pose(s)

	def at(*values):
		return track([(0.3 * i, v) for i, v in enumerate(values)], t)

	p.turn("hips", x=at(0, -7, 20, 25, 6, 5), y=at(0, -13, -11, -4, 5, -5), z=at(0, 9, 5, 0, 5, 6),
		shift=(at(0, -0.10, -0.08, 0, 0.03, 0.03), at(0, 0.06, -0.04, -0.06, 0.12, 0.15), at(0, -0.17, -0.12, -0.10, -0.68, -0.75)))
	p.turn("chest", x=at(-1, -4, 18, 20, 8, 8), y=at(0, -15, -9, 2, -2, -3), z=at(0, 12, 5, 0, 0, 0))
	p.turn("mound", x=at(0, -4, 5, -3, 0), y=at(0, -5, -5, 0, 0))
	rest_of_mound(p, s)
	p.turn("neck", x=at(4, -28, 16, -13, -8, -1, -1), z=at(0, -12, 0, 5, 8, 9))
	p.turn("head", x=at(2, -26, 18, -8, -14, 1, 1), y=at(0, 10, 0, 0, -6, 4, -6, -26), z=at(0, -8, 0, 4, 8, 10))
	p.turn("jaw", x=at(5, 32, 12, 26, 18, 7, 6))
	p.turn("beard", x=at(-8, 28, -55, -70, -104, -112))
	arms = {
		"L": ([(0.82, -0.36, 0.30), (1.02, -0.52, 0.32), (1.30, -1.00, 0.95), (1.62, -0.52, 0.95), (1.46, -0.55, 1.32), (1.12, -0.96, 1.16), (1.30, -0.82, 0.62), (1.66, 0.00, 0.17)], (0, 0, -40, -60, -100, -124, -84, -72), (0, 0, 20, 45, 30, 10, 20, 70)),
		"R": ([(-0.82, -0.36, 0.30), (-0.62, 0.05, 0.20), (-0.85, 0.12, 0.50), (-1.38, -0.12, 0.85), (-1.48, -0.30, 0.18), (-1.48, -0.34, 0.17)], (0, 48, 10, -50, -72, -72), (0, 0, 10, 40, 55, 55))}
	legs = {
		"L": ([(0, 0, 0), (0, 0, 0), (0.02, 0.04, 0.02), (0.12, 0.34, 0.42), (0.44, 0.32, -0.02), (0.46, 0.34, -0.04)], (0, 0, 24, 60, 44, 40)),
		"R": ([(0, 0, 0), (0.06, 0, 0), (0.06, 0.08, 0.05), (0.16, 0.48, 0.66), (0.44, 0.46, 0.0), (0.46, 0.48, -0.04)], (0, 0, 32, 80, 48, 40))}
	flat = at(0, 0, 0.2, 0.5, 1, 1)
	for side, sign in (("L", 1), ("R", -1)):
		wrist, pitch, out = arms[side]
		p.reach("arm." + side, "fore." + side, at(*[Vector(v) for v in wrist]), (sign * (0.95 - 0.65 * flat), 0.9, 0.35 - 0.1 * flat))
		p.put("hand." + side, p.at("fore." + side, s.tail("fore." + side)), x=at(*pitch), z=sign * at(*out))
		away, tilt = legs[side]
		off = at(*[Vector(v) for v in away])
		p.reach("thigh." + side, "shin." + side, s.head("foot." + side) + Vector((sign * off.x, off.y, off.z)), (sign * (0.8 + 1.2 * flat), -1.0, 0.25 - 0.25 * flat))
		p.put("foot." + side, p.at("shin." + side, s.tail("shin." + side)), x=at(*tilt), z=sign * 55 * flat)
		p.turn("roots." + side, x=at(-10, 14, -20, -40, -40), y=-sign * 88 * flat)

#	The tomb rocks, tips forward and is thrown off
	p.turn("tomb", x=at(0, -7, 15, 40, 40), y=at(0, -9, -6, 0))
	for name in ("wall1", "wall2", "wall3", "cap"):
		p.turn(name)
	for name, t0, t1, to, turn, high, spins in RUINS:
		fly(p, s, name, t, t0, t1, to, turn, high, spins)
	for name, t0, t1, to, turn, high, spins in ROLLS:
		fly(p, s, name, t, t0, t1, to, turn, high, spins)
#	The earth jumps with the blow, bursts, and slumps to the ground
	slump = ease((t - 0.95) / 0.95)
	fly(p, s, "earth", t, 0.80, 1.85, (-0.02, 0.50, 0.36), (0, 0, 6), 0.14, 0, (1 + 0.30 * slump, 1 + 0.18 * slump, 1 - 0.22 * slump))
	for i in range(12):
		a = 2.4 * i + 0.5
		far = 1.18 + 0.13 * (i % 4)
		fly(p, s, "clod%d" % i, t, 0.70 + 0.01 * (i % 5), 1.30 + 0.05 * (i % 6), (far * math.cos(a), 0.25 + far * math.sin(a), 0.045), (50 * i, 30 * i, 0), 0.75 + 0.16 * (i % 3), 1)
	return p


def animate(s):
	return animate_creep(s, walk_pose, 28, death_pose, DEATH_SECONDS, {"creature": "Tumulus", "type": "boss", "height": 250, "cycle_distance": STEP / ON_GROUND})
