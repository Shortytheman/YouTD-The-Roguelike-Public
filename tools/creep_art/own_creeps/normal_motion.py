# The Sexton's lope: long, uneven strides (one leg is worse), bent
# forward, lantern swinging, robe and spade a beat behind. Then its
# death: stagger, down on one knee, over sideways.
from motion import *
from sculpt import *

STEP = 1.05
ON_GROUND = 0.37


def walk_pose(s, u):
	p = Pose(s)
	mid = ON_GROUND / 2
	twist = swing(u)
	lean = swing(u, -mid)
#	The right leg is stiff: a lower lift and a harder drop onto it
	drop = -0.135 - 0.055 * math.cos(4 * math.pi * (u - mid + 0.02)) - 0.018 * swing(u, -mid - 0.5)
	p.turn("hips", x=13 + 3 * wave(2 * u, 0.05), y=5 * lean, z=-13 * twist, shift=(0.035 * lean, 0, drop))
	p.turn("belly", x=7 + 4 * wave(2 * u, 0.0), y=-3 * lean, z=9 * twist)
	p.turn("chest", x=9 + 5 * wave(2 * u, -0.05), y=-6 * lean, z=16 * twist)
	p.turn("neck", x=-12 - 4 * wave(2 * u, -0.10), z=-6 * twist)
	p.turn("head", x=-12 - 6 * wave(2 * u, -0.17), y=6 * swing(u, -mid - 0.06), z=-6 * twist)
	p.turn("jaw", x=7 + 7 * wave(2 * u, -0.02))
#	Left arm carries the lantern in front, right arm the spade
	p.turn("shoulder.L", y=5 * wave(2 * u, 0.25), z=4 * twist)
	p.turn("arm.L", x=-12 + 17 * swing(u, -0.03), y=-16)
	p.turn("fore.L", x=-42 + 13 * swing(u, -0.11))
	p.turn("hand.L", x=16 + 8 * swing(u, -0.18))
	p.turn("shoulder.R", y=-6 - 4 * wave(2 * u, 0.25), z=4 * twist)
	p.turn("arm.R", x=20 - 11 * swing(u, -0.03), y=12)
	p.turn("fore.R", x=-92 - 8 * swing(u, -0.11), z=10)
	p.turn("hand.R", x=18, y=0)
	p.put("spade", p.at("hand.R", s.head("spade")), x=-57 + 5 * wave(2 * u, -0.12), y=-5 + 5 * swing(u, -0.15), z=9 * twist)
#	The lantern hangs and swings from its ring
	p.put("lantern", p.at("hand.L", s.head("lantern")), x=20 * swing(u, -0.30) + 7 * wave(2 * u, 0.1), y=13 * wave(u, -0.10))
	plant(p, s, "L", *stride(u, STEP, ON_GROUND, 0.24), ball=-0.13, heel=0.12)
	plant(p, s, "R", *stride(u + 0.5, STEP, ON_GROUND, 0.17), ball=-0.13, heel=0.12, x_out=0.03, bend_out=0.5)
	p.turn("robe_f", x=-30 + 12 * math.cos(4 * math.pi * (u - 0.04)), z=7 * twist)
	p.turn("robe_b", x=24 + 13 * math.cos(4 * math.pi * (u - 0.09)), y=4 * lean, z=7 * swing(u, -0.1))
	p.turn("cape", x=20 + 12 * math.cos(4 * math.pi * (u - 0.13)), y=5 * swing(u, -mid - 0.1), z=7 * swing(u, -0.12))
	return p


DEATH_SECONDS = 1.6


def death_pose(s, t):
	p = Pose(s)
	hit = track([(0, 0), (0.13, 1), (0.40, 0.45), (0.62, 0)], t)
	kneel = fall(0.30, 0.66, t)
	tip = fall(0.80, 1.20, t)
	hop = bump(1.20, 0.18, t)
	sink = ease((t - 1.2) / 0.3)
	p.turn("hips", x=-12 * hit + 12 * kneel + 26 * tip, y=6 * kneel + 74 * tip - 4 * hop, z=16 * tip, shift=(0.02 * kneel + 0.10 * tip, 0.10 * hit + 0.03 * kneel, -0.03 - 0.46 * kneel - 0.36 * tip + 0.03 * hop))
	p.turn("belly", x=-12 * hit + 12 * kneel + 8 * tip, y=6 * tip)
	p.turn("chest", x=-18 * hit + 20 * kneel + 4 * tip, y=8 * tip, z=14 * hit)
	p.turn("neck", x=-20 * hit + 14 * kneel - 4 * tip, y=6 * tip + 6 * sink)
	p.turn("head", x=-24 * hit + 14 * kneel, y=8 * tip + 8 * sink, z=-10 * hit)
	p.turn("jaw", x=24 * hit + 14 * tip)
	p.turn("shoulder.L", y=-10 * hit)
	p.turn("arm.L", x=26 * hit - 24 * kneel - 40 * tip, y=-46 * hit - 14 * kneel - 4 * tip)
	p.turn("fore.L", x=-20 - 30 * hit - 14 * kneel - 14 * tip)
	p.turn("hand.L", x=10 * kneel)
	p.turn("shoulder.R", y=8 * hit)
	p.turn("arm.R", x=20 - 34 * hit - 30 * kneel - 44 * tip, y=26 * hit + 8 * kneel)
	p.turn("fore.R", x=-60 + 10 * hit + 26 * kneel + 14 * tip)
	p.turn("hand.R", x=10)
#	The spade is let go and falls flat, the lantern drops and rolls
	loose = fall(0.34, 0.78, t)
	grip = p.at("hand.R", s.head("spade"))
	p.put("spade", grip.lerp(Vector((-0.42, 0.10, 0.045)), ease((t - 0.36) / 0.34)), x=-40 - 20 * hit - 32 * loose, y=-5 + 28 * loose, z=30 * loose)
	hook = p.at("hand.L", s.head("lantern"))
	down = fall(0.30, 0.62, t)
	floor = Vector((0.52, -0.34, 0.095 + 0.10 * bump(0.62, 0.22, t)))
	p.put("lantern", hook.lerp(floor, down), x=20 * hit - 88 * down, z=70 * ease((t - 0.62) / 0.5))
	for side, sign in (("L", 1), ("R", -1)):
		ankle = s.head("foot." + side)
#		Down on the right knee, the left foot stays planted
		if side == "R":
			y, z, pitch = 0.40 * kneel + 0.10 * tip + 0.16 * ease(t / 0.2) * (1 - kneel), 0.05 * kneel + 0.10 * math.sin(math.pi * min(1, kneel)), 138 * kneel
		else:
			y, z, pitch = -0.16 * ease((t - 0.16) / 0.2) * (1 - tip) + 0.22 * tip, 0.10 * tip, 40 * tip
		x = 0.05 * sign * kneel + (0.30 if side == "L" else 0.12) * tip
		p.reach("thigh." + side, "shin." + side, Vector((ankle.x + x, ankle.y + y, ankle.z + z)), (sign * 0.35 + 0.6 * tip, -1, 0.1))
		p.put("foot." + side, p.at("shin." + side, s.tail("shin." + side)), x=pitch, y=60 * tip)
	p.turn("robe_f", x=-6 * kneel - 14 * tip)
	p.turn("robe_b", x=-14 * hit + 6 * kneel - 8 * tip)
	p.turn("cape", x=-16 * hit + 8 * kneel - 8 * tip + 10 * bump(1.18, 0.3, t))
	return p


def animate(s):
	return animate_creep(s, walk_pose, 20, death_pose, DEATH_SECONDS, {"creature": "Sexton", "type": "normal", "height": 130, "cycle_distance": STEP / ON_GROUND})
