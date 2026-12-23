# The Shroudwing's flight: strong beats that heave the body up,
# neck, tail and legs following late. Death: struck, it tumbles
# down and crashes, the shroud settling over it.
from motion import *
from sculpt import *

HOVER = 0.10


def wings(p, up, fore, tips, sweep, fold):
	for side, sign in (("L", 1), ("R", -1)):
		p.turn("arm." + side, x=-6 * sweep, y=-sign * up, z=sign * 10 * sweep)
		p.turn("fore." + side, y=-sign * fore, z=sign * (8 * sweep - 26 * fold))
		p.turn("flag." + side, x=-0.35 * (up + fore))
		for i, name in enumerate(("f1", "f2", "f3")):
			p.turn(name + "a." + side, y=-sign * tips * (1.0 - 0.18 * i), z=sign * (26 - 6 * i) * fold)
			p.turn(name + "b." + side, x=-0.18 * tips * i, y=-sign * tips * (0.95 - 0.2 * i), z=sign * 10 * fold)


# The wings' way from top (0) to bottom (1) and back (2). Steadier
# than a plain cosine, which rests at both ends: with 8 frames that
# gave pairs of nearly equal pictures and big jumps between them
def beat(k):
	k %= 2.0
	return 0.3 * math.cos(math.pi * k) + 0.7 * (1 - 2 * k if k < 1 else 2 * k - 3)


def fly_pose(s, u):
	p = Pose(s)
#	Highest just before u = 0, lowest just before u = 0.5, so that
#	the sheet's 8 frames lie evenly spread over the beat
	k = 2 * u + 0.05
	c, late, later = (beat(k - lag / math.pi) for lag in (0, 0.35, 0.85))
	rising = max(0.0, -math.sin(math.pi * k))
	p.turn("hips", x=-8 + 7 * wave(u, 0.05), shift=(0, 0.0, HOVER - 0.105 * swing(u, -0.10)))
	p.turn("chest", x=2 - 7 * wave(u, 0.02))
	p.turn("neck", x=4 + 7 * wave(u, 0.0))
	p.turn("neck2", x=4 + 6 * wave(u, -0.05))
	p.turn("head", x=2 - 6 * wave(u, -0.05))
	p.turn("jaw", x=6 + 6 * wave(u, 0.3))
	p.turn("tail", x=-9 * wave(u, -0.05) + 3, z=5 * wave(u, 0.2))
	p.turn("tail2", x=-14 * wave(u, -0.17), z=8 * wave(u, 0.08))
	p.turn("tail3", x=-18 * wave(u, -0.30), z=11 * wave(u, -0.05))
	wings(p, 6 + 40 * c, 4 + 18 * late, 18 * later - 2, -0.5 * math.sin(math.pi * k), 0.75 * rising)
	for side, phase in (("L", 0.0), ("R", 0.12)):
		p.turn("thigh." + side, x=26 + 11 * wave(u, -0.1 + phase))
		p.turn("shin." + side, x=12 + 15 * wave(u, -0.22 + phase))
		p.turn("foot." + side, x=14 + 16 * wave(u, -0.32 + phase))
	return p


def death_pose(s, t):
	p = Pose(s)
	hit = track([(0, 0), (0.13, 1), (0.45, 0.2), (0.6, 0)], t)
	drop = fall(0.12, 0.62, t)
	land = ease((t - 0.58) / 0.22)
	settle = ease((t - 0.62) / 0.5)
	hop = bump(0.62, 0.22, t)
	p.turn("hips", x=-8 - 26 * hit + 22 * drop + 6 * land, y=16 * drop - 6 * land, z=24 * drop, shift=(0, 0.02 * drop, HOVER * (1 - drop) + 0.06 * hit - 0.60 * drop + 0.05 * hop))
	p.turn("chest", x=-14 * hit + 10 * land, y=4 * land)
	p.turn("neck", x=-26 * hit + 6 * drop - 4 * land, z=16 * land)
	p.turn("neck2", x=-16 * hit + 6 * land, z=18 * land)
	p.turn("head", x=-20 * hit - 12 * land, y=26 * land, z=14 * land)
	p.turn("jaw", x=24 * hit + 14 * land)
	p.turn("tail", x=-18 * hit - 6 * drop + 2 * land, z=-20 * settle)
	p.turn("tail2", x=-24 * hit - 10 * drop + 18 * land, z=-28 * settle)
	p.turn("tail3", x=-20 * hit + 6 * land, z=-30 * settle)
	up = 10 + 34 * hit + 40 * drop - 44 * land - 12 * settle + 10 * hop
	wings(p, up, 6 + 10 * hit + 22 * drop - 16 * land - 4 * settle, 10 * hit + 24 * drop - 30 * land + 8 * settle, 0, 0.25 * hit + 0.85 * land)
	for side, sign in (("L", 1), ("R", -1)):
		p.turn("thigh." + side, x=26 - 30 * hit + 44 * land, y=-sign * 26 * land)
		p.turn("shin." + side, x=12 + 20 * hit + 26 * land)
		p.turn("foot." + side, x=14 + 30 * land)
	return p


def animate(s):
	return animate_creep(s, fly_pose, 24, death_pose, 1.3, {"creature": "Shroudwing", "type": "air", "height": 160, "cycle_distance": 0})
