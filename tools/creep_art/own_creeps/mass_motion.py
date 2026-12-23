# The Rotling's scuttle (a trot: diagonal legs together) and death
from motion import *
from sculpt import *

FPS = 30
WALK_FRAMES = 16
WALK_SECONDS = 0.5
STEP = 0.72
ON_GROUND = 0.36
DEATH_SECONDS = 1.1


def paw(u, step, lift):
	u %= 1.0
	if u < ON_GROUND:
		t = u / ON_GROUND
		return -step / 2 + step * t, 0.0, 30 * ease((t - 0.6) / 0.4)
	t = (u - ON_GROUND) / (1 - ON_GROUND)
	return step / 2 - step * ease(t), lift * math.sin(math.pi * t), 30 * (1 - ease(t / 0.4)) + 25 * math.sin(math.pi * t)


def leg(p, s, upper, lower, end, side, y, z, pitch, bend, x_out=0.0):
	sign = 1 if side == "L" else -1
	joint = s.head(end + "." + side)
	tip = s.tail(end + "." + side)
	pivot = Vector((tip.x, tip.y - 0.05, 0.0))
	turn = Matrix.Rotation(math.radians(pitch), 4, "X")
	target = pivot + turn @ (joint - pivot) + Vector((sign * x_out, y, z))
	p.reach(upper + "." + side, lower + "." + side, target, (sign * bend[0], bend[1], bend[2]))
	p.put(end + "." + side, p.at(lower + "." + side, s.tail(lower + "." + side)), x=pitch)


def walk_pose(s, u):
	p = Pose(s)
	c = swing(u, -ON_GROUND / 2)
	bob = 0.055 * math.cos(4 * math.pi * (u - ON_GROUND / 2 - 0.27))
	p.turn("hips", x=3 * wave(2 * u, 0.1), y=6 * c, z=11 * swing(u), shift=(0, 0, -0.035 + bob))
	p.turn("chest", x=2 - 4 * wave(2 * u, 0.0), y=-3 * c, z=-20 * swing(u))
	p.turn("neck", x=-4 + 4 * wave(2 * u, -0.05), z=7 * swing(u))
	p.turn("head", x=-5 + 5 * wave(2 * u, -0.12), y=5 * c, z=7 * swing(u))
	p.turn("jaw", x=4 + 11 * wave(2 * u, 0.15))
	p.turn("tail", x=6 * wave(2 * u, 0.2), z=20 * swing(u, -0.15))
	p.turn("tail2", x=8 * wave(2 * u, 0.05), z=28 * swing(u, -0.30))
	for side, phase in (("L", 0.0), ("R", 0.5)):
		leg(p, s, "arm", "fore", "hand", side, *paw(u + phase, STEP, 0.13), bend=(0.8, 0.9, 0.35))
		leg(p, s, "thigh", "shin", "foot", side, *paw(u + phase + 0.5, STEP, 0.11), bend=(0.7, -1.0, 0.25))
	return p


# Thrown up by the hit, lands on its side with curled legs
def death_pose(s, t):
	p = Pose(s)
	hit = track([(0, 0), (0.12, 1), (0.4, 0)], t)
	jump = 0.24 * math.sin(math.pi * min(1, t / 0.42)) if t < 0.42 else 0
	roll = ease(t / 0.46)
	settle = bump(0.46, 0.18, t)
	twitch = bump(0.72, 0.10, t) + 0.6 * bump(0.86, 0.08, t)
	curl = ease((t - 0.30) / 0.35)
	p.turn("hips", x=-14 * hit, y=-104 * roll + 7 * settle, z=-12 * roll, shift=(0.10 * roll, -0.02 * roll, -0.225 * roll + jump + 0.03 * settle))
	p.turn("chest", x=-16 * hit + 12 * curl, y=-5 * roll, z=-10 * curl)
	p.turn("neck", x=-20 * hit + 6 * curl, y=4 * roll)
	p.turn("head", x=-22 * hit + 4 * curl + 8 * twitch, y=14 * roll)
	p.turn("jaw", x=20 * hit + 16 * curl)
	p.turn("tail", x=-20 * hit + 10 * curl, z=22 * curl)
	p.turn("tail2", x=-25 * hit, z=36 * curl + 14 * twitch)
	for side, sign in (("L", 1), ("R", -1)):
		top = 1 if side == "L" else 0.55
		p.turn("arm." + side, x=-30 * hit + 24 * curl, y=sign * (-34 * hit + 42 * curl * top) + 6 * twitch * sign, z=sign * 14 * curl)
		p.turn("fore." + side, x=-25 * hit - 52 * curl - 14 * twitch, y=sign * 24 * curl)
		p.turn("hand." + side, x=30 * hit + 58 * curl)
		p.turn("thigh." + side, x=22 * hit - 14 * curl, y=sign * (-30 * hit + 34 * curl * top))
		p.turn("shin." + side, x=-22 * hit + 26 * curl + 16 * twitch, y=sign * 10 * curl)
		p.turn("foot." + side, x=30 * hit + 38 * curl)
	return p


def animate(s):
	s.start_action("Walk")
	for f in range(WALK_FRAMES + 1):
		s.key(walk_pose(s, f / WALK_FRAMES).moves, 1 + f)
	print("PART walk legs too short by", round(Pose.stretch, 3))
	s.start_action("Death")
	for f in range(round(DEATH_SECONDS * FPS) + 1):
		s.key(death_pose(s, f / FPS).moves, 1 + f)
	return {"creature": "Rotling", "type": "mass", "height": 95, "walk_seconds": WALK_SECONDS, "death_seconds": DEATH_SECONDS, "cycle_distance": STEP / ON_GROUND}
