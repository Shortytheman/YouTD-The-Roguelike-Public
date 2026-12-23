# The Knell's march: a slow, toppling stomp. The bell swings on its
# shoulders like it is being rung, the clapper against it, the
# crown of fire dragging behind.
from motion import *
from sculpt import *

STEP = 1.08
ON_GROUND = 0.39


def walk_pose(s, u):
	p = Pose(s)
	mid = ON_GROUND / 2
	c = swing(u, -mid)
	twist = swing(u)
	land = 4 * math.pi * (u - 0.165)
	drop = -0.165 - 0.070 * math.cos(land) - 0.015 * math.cos(2 * land + 0.7)
	p.turn("hips", x=8 + 3 * wave(2 * u, 0.05), y=6 * c, z=-10 * twist, shift=(0.075 * c, 0, drop))
	p.turn("chest", x=2 + 4 * wave(2 * u, -0.02), y=-7 * c, z=17 * twist)
	p.turn("bell", x=3.0 * wave(2 * u, -0.22), y=6.5 * swing(u, -mid - 0.16))
	p.turn("half.L")
	p.turn("half.R")
	p.turn("clapper", x=-9 + 12 * wave(2 * u, -0.30), y=-25 * swing(u, -mid - 0.10))
	p.turn("neck", x=-2 - 5 * wave(2 * u, -0.08), y=4 * c, z=-8 * twist)
	p.turn("head", x=1 - 6 * wave(2 * u, -0.15), y=5 * swing(u, -mid - 0.05), z=-7 * swing(u, -0.05))
	p.turn("jaw", x=-2 + 7 * wave(2 * u, 0.02))
#	The fire is blown back and licks from side to side
	p.turn("flame1", x=-13 + 5 * wave(2 * u, -0.10), y=6 * swing(u, -mid - 0.08))
	p.turn("flame2", x=-13 + 9 * wave(2 * u, -0.27), y=11 * swing(u, -mid - 0.20))
	p.turn("flame3", x=-15 + 14 * wave(2 * u, -0.45), y=17 * swing(u, -mid - 0.33))
	for side, sign, phase in (("L", 1, 0.0), ("R", -1, 0.5)):
		p.turn("arm." + side, x=26 * swing(u + phase, -0.03) - 2, y=sign * (-2 - 5 * wave(2 * u, 0.12)))
		p.turn("fore." + side, x=-15 + 17 * swing(u + phase, -0.12))
		p.turn("hand." + side, x=-5 + 20 * swing(u + phase, -0.21))
		p.turn("chime." + side, x=12 - 34 * swing(u + phase, -0.22), y=sign * 9 * wave(2 * u, -0.2))
		y, z, pitch = stride(u + phase, STEP, ON_GROUND, 0.27, toe_up=15, heel_up=40)
		plant(p, s, side, y, z, pitch, ball=-0.19, heel=0.19, x_out=0.02, bend_out=0.35)
	p.turn("cloth_f", x=-16 + 14 * wave(2 * u, 0.12), z=5 * twist)
	p.turn("cloth_b", x=15 + 10 * wave(2 * u, 0.18), z=5 * twist)
	return p


DEATH_SECONDS = 2.1


# Rung one last time: thrown back by the blow with the bell swinging,
# down on its knees, over onto the bell, which splits in two like an
# egg. What was inside lies there, bare and small, and the fire
# goes out. The 8 pictures are 0.3 s apart.
def death_pose(s, t):
	p = Pose(s)

	def at(*values):
		return track([(0.3 * i, v) for i, v in enumerate(values)], t)

	p.turn("hips", x=at(8, -15, 6, 36, 80, 82, 80), y=at(3, 6, 4, -3, 0, 4, 5), z=at(0, -6, 5, 3, 0),
		shift=(at(0, 0, 0.02, 0.02, 0), at(0, 0.13, 0.10, 0.02, 0.10, 0.22, 0.25), at(-0.12, -0.11, -0.56, -0.50, -0.35, -0.72, -0.86)))
	p.turn("chest", x=at(2, -17, 9, 12, 20, 10, 9), y=at(-3, -5, 0, 0, 0), z=at(0, 14, -5, 0, 0))
	p.turn("bell", x=at(0, 7, -5, 5, 0), y=at(0, 14, -13, 7, 0))
	p.turn("clapper", x=at(-9, 22, -30, -40, -26, -15), y=at(0, -40, 34, -12, 14, 20))
	p.turn("neck", x=at(-2, -20, 16, -8, -30, -40, -36, -34), z=at(0, -10, 6, 0, 0, 8, 12))
	p.turn("head", x=at(1, -24, 20, -10, -22, -14, -8, -6), y=at(0, 0, 0, 0, 0, 12, 24, 32))
	p.turn("jaw", x=at(-2, 24, 4, 22, 16, 6, 4))
	p.turn("flame1", x=at(-13, -8, -30, -34, -24, -62, -70), y=at(0, 12, -14, 6, 0, 8))
	p.turn("flame2", x=at(-13, 20, -34, -30, -10, -20, -20), y=at(0, 18, -18, 8, 0, 10))
	p.turn("flame3", x=at(-15, 26, -30, -26, 6, -12, -12), y=at(0, 22, -22, 10, 0, 14))
	flat = at(0, 0, 0, 0.3, 0.8, 1, 1)
	arms = {
		"L": ([(0.96, -0.30, 0.78), (1.36, -0.30, 1.72), (1.06, -0.42, 0.62), (0.92, -1.02, 0.50), (1.14, -1.18, 0.16), (1.10, -1.08, 0.46), (1.16, -1.10, 0.28), (1.22, -1.14, 0.11)], (0, -20, 0, -46, -78, -80), (0, 0, 0, 10, 24, 30)),
		"R": ([(-0.96, 0.02, 0.80), (-1.30, -0.10, 1.50), (-0.98, -0.30, 0.60), (-0.98, -0.80, 0.55), (-0.86, -1.36, 0.16), (-0.70, -1.38, 0.13), (-0.68, -1.40, 0.11)], (0, -10, 0, -40, -78, -80), (0, 0, 0, 10, -8, -14))}
	legs = {
		"L": ([(0, -0.25, 0), (0, 0.16, 0), (0.06, 0.46, 0.05), (0.08, 0.52, 0.04), (0.16, 0.78, 0.0), (0.22, 0.95, -0.05), (0.24, 0.98, -0.05)], (0, 0, 130, 136, 150, 156)),
		"R": ([(0, 0.25, 0.04), (0, -0.12, 0), (0.06, 0.42, 0.05), (0.08, 0.50, 0.04), (0.10, 0.74, 0.0), (0.12, 0.86, -0.05), (0.12, 0.88, -0.05)], (25, 0, 130, 136, 150, 156))}
	for side, sign in (("L", 1), ("R", -1)):
		wrist, pitch, out = arms[side]
		p.reach("arm." + side, "fore." + side, at(*[Vector(v) for v in wrist]), (sign * 0.9, 0.7 - 0.5 * flat, 0.4 - 0.3 * flat))
		p.put("hand." + side, p.at("fore." + side, s.tail("fore." + side)), x=at(*pitch), z=sign * at(*out))
		p.turn("chime." + side, x=at(12, 40, -30, -30, -70), y=sign * at(0, 20, -10, 0, -20))
		away, tilt = legs[side]
		off = at(*[Vector(v) for v in away])
		p.reach("thigh." + side, "shin." + side, s.head("foot." + side) + Vector((sign * off.x, off.y, off.z)), (sign * (0.35 + 0.8 * flat), -1 + 0.7 * flat, 0))
		p.put("foot." + side, p.at("shin." + side, s.tail("shin." + side)), x=at(*tilt), z=sign * 14 * flat)
	p.turn("cloth_f", x=at(-16, 8, -10, 0, 14, 26, 26))
	p.turn("cloth_b", x=at(15, -10, 4, -10, -24, -20))
#	The halves: one rocks to rest like a bowl, the other falls over
#	onto its open side
	p.turn("half.L")
	p.turn("half.R")
	fly(p, s, "half.L", t, 1.14, 2.0, (1.16, 0.26, 0.17), turned(z=-24) @ turned(x=100) @ turned(z=90), 0.22)
	rock = 16 * math.exp(-3.5 * max(0, t - 1.66)) * math.sin(11 * max(0, t - 1.66))
	fly(p, s, "half.R", t, 1.14, 1.66, (-1.12, 0.18, 0.60), turned(z=20) @ turned(x=101) @ turned(z=90 + rock), 0.16)
	return p


def animate(s):
	return animate_creep(s, walk_pose, 26, death_pose, DEATH_SECONDS, {"creature": "Knell", "type": "challenge_boss", "height": 270, "cycle_distance": STEP / ON_GROUND})
