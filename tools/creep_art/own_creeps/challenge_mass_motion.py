# The Tolling's leaps: lands on hands and feet, sinks deep, kicks off
# with both legs and sails, the bell and the clapper on its chain
# always a moment late. Death: knocked over backward out of its bell.
from motion import *
from sculpt import *

STEP = 0.96
ON_GROUND = 0.28
JUMP = 0.33


def walk_pose(s, u):
	p = Pose(s)
	if u < ON_GROUND:
		k = u / ON_GROUND
		height = 0.07 - 0.21 * math.sin(math.pi * k ** 0.85)
	else:
		k = (u - ON_GROUND) / (1 - ON_GROUND)
		height = 0.07 + JUMP * 4 * k * (1 - k)
#	Nose up when it kicks off, down before it lands
	nose = swing(u, -0.36)
	p.turn("hips", x=3 - 19 * nose, y=2.5 * wave(u, 0.1), shift=(0, 0, height))
	p.turn("chest", x=2 - 7 * swing(u, -0.30))
	p.turn("bell", x=-3 + 9 * swing(u, -0.62), y=4 * wave(u, -0.1))
	p.turn("flame1", x=-22 + 24 * swing(u, -0.72), y=8 * wave(u, 0.1))
	p.turn("flame2", x=-16 + 30 * swing(u, -0.84), y=14 * wave(u, -0.05))
	p.turn("neck", x=-2 + 9 * swing(u, -0.36))
	p.turn("head", x=-5 + 9 * swing(u, -0.42))
	p.turn("jaw", x=5 + 13 * swing(u, -0.42))
	p.turn("tail1", x=19 + 14 * swing(u, -0.58), z=7 * wave(u, 0.0))
	p.turn("tail2", x=6 + 18 * swing(u, -0.70), z=11 * wave(u, -0.12))
	p.turn("tail3", x=0 + 22 * swing(u, -0.82), z=14 * wave(u, -0.24))
	for side, late in (("L", 0.0), ("R", 0.025)):
		y, z, pitch = stride(u - late + 0.005, STEP, ON_GROUND, 0.50, toe_up=12, heel_up=62)
		limb(p, s, "thigh", "shin", "foot", side, y + 0.06, z, pitch, bend=(0.85, -0.9, 0.5), tip=0.02)
		y, z, pitch = stride(u - late + 0.03, 0.62, 0.18, 0.44, toe_up=0, heel_up=45)
		limb(p, s, "arm", "fore", "hand", side, y, z, pitch, bend=(0.9, 0.7, 0.2), tip=0.02)
	return p


DEATH_SECONDS = 1.4


# Knocked over backward in mid-air: the bell comes down first and
# rolls off, the thing itself lands on its back, twitches and lies
# with its legs apart. The 8 pictures are 0.2 s apart.
def death_pose(s, t):
	p = Pose(s)

	def at(*values):
		return track([(0.2 * i, v) for i, v in enumerate(values)], t)

	flat = at(0, 0, 0.1, 0.6, 1, 1)
	p.turn("hips", x=at(-4, -48, -120, -176, -182, -180), y=at(0, 8, 14, 6, 0), z=at(0, -8, -14, -10, -8),
		shift=(at(0, 0, -0.04, -0.08, -0.10), at(0, 0.03, 0, -0.12, -0.16), at(0, 0.22, 0.44, -0.10, -0.17, -0.215)))
	p.turn("chest", x=at(0, -16, -12, 8, 4, 2))
	p.turn("neck", x=at(0, -22, -20, 14, 22, 16))
	p.turn("head", x=at(0, -20, -18, 16, 18, 10, 14, 10), y=at(0, 0, 8, 14, 20, 24, 14, 34))
	p.turn("jaw", x=at(4, 26, 20, 30, 18, 12, 16, 12))
	p.turn("tail1", x=at(6, -26, -40, 30, 18, 12), z=at(0, 10, 0, 24, 34))
	p.turn("tail2", x=at(4, -34, -46, 10, 0), z=at(0, 14, 0, 30, 40))
	p.turn("tail3", x=at(2, -40, -50, 0, -4), z=at(0, 16, 0, 26, 36))
	arms = {
		"L": [(0.31, -0.36, 0.16), (0.50, -0.42, 0.85), (0.52, -0.10, 1.10), (0.60, 0.26, 0.42), (0.58, 0.40, 0.07), (0.46, 0.36, 0.26), (0.48, 0.38, 0.22), (0.56, 0.44, 0.06)],
		"R": [(-0.31, -0.28, 0.14), (-0.46, -0.30, 0.95), (-0.55, 0.05, 1.05), (-0.66, 0.30, 0.36), (-0.70, 0.36, 0.07), (-0.70, 0.36, 0.05), (-0.70, 0.36, 0.05)]}
	legs = {
		"L": [(0.36, 0.38, 0.22), (0.44, 0.10, 0.34), (0.50, -0.42, 0.95), (0.60, -0.66, 0.62), (0.58, -0.62, 0.12), (0.52, -0.62, 0.42), (0.54, -0.62, 0.30), (0.60, -0.60, 0.07)],
		"R": [(-0.36, 0.20, 0.30), (-0.42, -0.12, 0.44), (-0.52, -0.55, 0.85), (-0.52, -0.76, 0.50), (-0.52, -0.72, 0.10), (-0.52, -0.72, 0.07), (-0.52, -0.72, 0.07)]}
	for side, sign in (("L", 1), ("R", -1)):
		p.reach("arm." + side, "fore." + side, at(*[Vector(v) for v in arms[side]]), (sign, 0.3, 0.5 - 0.5 * flat))
		p.put("hand." + side, p.at("fore." + side, s.tail("fore." + side)), x=at(0, -40, -110, -168, -190, -182), z=sign * at(0, 10, 20, -20, -34))
		p.reach("thigh." + side, "shin." + side, at(*[Vector(v) for v in legs[side]]), (sign, -0.5 + 0.4 * flat, 0.6 - 0.5 * flat))
		p.put("foot." + side, p.at("shin." + side, s.tail("shin." + side)), x=at(20, 20, -40, -90, -46, -70 if side == "L" else -34, -52 if side == "L" else -32, -32), y=sign * at(0, 0, 0, 10, 40, 40), z=sign * at(0, 5, 10, 30, 62, 66))
#	The bell flies off, bounces once and rolls to a stop with its
#	mouth to the viewer
	p.turn("bell", x=at(-3, 14, 10, 0), y=at(0, -8, 0))
	fly(p, s, "bell", t, 0.22, 0.66, (0.62, 0.40, 0.38), turned(z=135) @ turned(x=131) @ turned(z=-150), 0.34)
	fly(p, s, "bell", t, 0.66, 1.34, (1.04, 0.06, 0.30), turned(z=118) @ turned(x=131) @ turned(z=70), 0.10)
	p.turn("flame1", x=at(-10, 34, 40, 10))
	p.turn("flame2", x=at(-10, 38, 44, 10))
	return p


def animate(s):
	return animate_creep(s, walk_pose, 20, death_pose, DEATH_SECONDS, {"creature": "Tolling", "type": "challenge_mass", "height": 105, "cycle_distance": STEP / ON_GROUND})
