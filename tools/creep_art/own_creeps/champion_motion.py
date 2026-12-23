# The Barrow Hulk's walk and death, made from formulas: feet move
# back at the walking speed while they are on the ground (so they
# don't slide), hips, arms and gravestone follow with their weight.
import math

from motion import *
from sculpt import *

FPS = 30
WALK_FRAMES = 24
STEP = 1.16      # how far a foot travels back while on the ground
ON_GROUND = 0.38 # part of the cycle a foot is on the ground


# Foot position (y, height, pitch) at cycle time u
def foot(u, step, lift):
	u %= 1.0
	if u < ON_GROUND:
		t = u / ON_GROUND
		y = -step / 2 + step * t
		pitch = -16 * (1 - ease(t / 0.18)) + 38 * ease((t - 0.62) / 0.38)
		return y, 0.0, pitch
	t = (u - ON_GROUND) / (1 - ON_GROUND)
	y = step / 2 - step * (ease(t) * 1.0)
	return y, lift * math.sin(math.pi * t) ** 1.0 * (1 - 0.25 * t), 38 * (1 - ease(t / 0.55)) - 16 * ease((t - 0.45) / 0.55)


def place_leg(p, s, side, y, z, pitch, x_out=0.0, bend_out=0.25):
	sign = 1 if side == "L" else -1
	ankle = s.head("foot." + side)
#	The foot turns around its ball when the heel lifts, around
#	the heel when the toes are up
	pivot = Vector((ankle.x, -0.19, 0.0)) if pitch > 0 else Vector((ankle.x, 0.16, 0.0))
	turn = Matrix.Rotation(math.radians(pitch), 4, "X")
	offset = Vector((sign * x_out, y, z))
	new_ankle = pivot + turn @ (ankle - pivot) + offset
	p.reach("thigh." + side, "shin." + side, new_ankle, (sign * bend_out, -1, 0.05))
	end = p.at("shin." + side, s.tail("shin." + side))
	p.put("foot." + side, end, x=pitch)


def walk_pose(s, u):
	p = Pose(s)
	left, right = foot(u, STEP, 0.24), foot(u + 0.5, STEP, 0.24)
	mid = ON_GROUND / 2
#	A heavy charge: sinks deep into each landing, then is thrown up
#	and forward, tipping over the standing leg
	drop = -0.118 - 0.070 * math.cos(4 * math.pi * (u - 0.16)) - 0.015 * math.cos(8 * math.pi * (u - 0.10))
	sway = 0.065 * math.cos(2 * math.pi * (u - mid))
	p.turn("hips", x=11 + 4 * wave(2 * u, 0.05), y=4.5 * math.cos(2 * math.pi * (u - mid)), z=-11 * math.cos(2 * math.pi * u), shift=(sway, 0, drop))
	twist = math.cos(2 * math.pi * u)
	p.turn("belly", x=3 + 2 * wave(2 * u, 0.1), y=-2 * math.cos(2 * math.pi * (u - mid)), z=7 * twist)
	p.turn("chest", x=3 + 6 * wave(2 * u, -0.02), y=-4 * math.cos(2 * math.pi * (u - mid - 0.04)), z=13 * twist)
	p.turn("neck", x=-5 - 4 * wave(2 * u, -0.08), z=-6 * twist)
	p.turn("head", x=-9 - 5 * wave(2 * u, -0.14), y=3 * math.cos(2 * math.pi * (u - mid)), z=-5 * twist)
	p.turn("jaw", x=8 + 8 * wave(2 * u, 0.02))
	p.turn("slab", x=4.5 * wave(2 * u, -0.22), y=2.5 * math.cos(2 * math.pi * (u - mid - 0.12)))
	for side, sign, phase in (("L", 1, 0.0), ("R", -1, 0.5)):
#		Arms swing against their leg, forearm and hand trailing
		swing = math.cos(2 * math.pi * (u + phase - 0.03))
		late = math.cos(2 * math.pi * (u + phase - 0.11))
		p.turn("shoulder." + side, x=0, y=sign * (3 + 3 * wave(2 * u, 0.3)), z=sign * 4 * swing)
		p.turn("arm." + side, x=31 * swing + 2, y=sign * (-10 - 3 * wave(2 * u, 0.1)))
		p.turn("fore." + side, x=-26 + 20 * late)
		p.turn("hand." + side, x=-4 + 19 * math.cos(2 * math.pi * (u + phase - 0.20)))
	place_leg(p, s, "L", *left, x_out=0.02)
	place_leg(p, s, "R", *right, x_out=0.02)
#	Rags hang down whatever the hips do, and flap
	p.turn("cloth_f", x=-20 + 14 * math.cos(4 * math.pi * (u - 0.05)), z=5 * twist)
	p.turn("cloth_b", x=11 + 9 * math.cos(4 * math.pi * (u - 0.02)), z=5 * twist)
	return p


DEATH_SECONDS = 1.5


# Hit, buckles to its knees, then falls on its face with the
# gravestone on top
def death_pose(s, t):
	p = Pose(s)
	kneel = fall(0.22, 0.58, t)
	drop = fall(0.72, 1.12, t)
	bounce = math.sin(math.pi * min(1, max(0, (t - 1.12) / 0.2))) * (1 if t > 1.12 else 0)
	hit = track([(0, 0), (0.14, 1), (0.42, 0.35), (0.7, 0)], t)
	hip_z = -0.02 - 0.48 * kneel - 0.255 * drop + 0.02 * bounce
	hip_y = 0.06 * hit + 0.05 * kneel + 0.22 * drop
	p.turn("hips", x=-8 * hit + 8 * kneel + 70 * drop, y=4 * kneel, z=5 * kneel, shift=(0.02 * kneel, hip_y, hip_z))
	p.turn("belly", x=-10 * hit + 10 * kneel - 4 * drop)
	p.turn("chest", x=-14 * hit + 16 * kneel - 14 * drop + 3 * bounce, z=8 * hit - 6 * kneel, y=3 * drop)
	p.turn("neck", x=-14 * hit + 14 * kneel - 50 * drop)
	p.turn("head", x=-20 * hit + 16 * kneel - 50 * drop, z=22 * drop, y=10 * drop)
	p.turn("jaw", x=22 * hit + 8 * drop)
	p.turn("slab", x=6 * hit + 5 * kneel - 3 * drop + 7 * bounce, y=4 * drop)
	for side, sign in (("L", 1), ("R", -1)):
		p.turn("shoulder." + side, y=sign * -8 * hit)
		p.turn("arm." + side, x=26 * hit + 6 * kneel - (118 if side == "L" else 62) * drop, y=sign * (-34 * hit - 12 * kneel - (12 if side == "L" else 30) * drop))
		p.turn("fore." + side, x=-46 * hit - 24 * kneel - (6 if side == "L" else 10) * drop, z=sign * (4 if side == "L" else 40) * drop)
#		From swinging free to the hands on the ground
		floor = ease((t - 0.36) / 0.24)
		wrist = p.at("fore." + side, s.tail("fore." + side))
		lying = Vector((0.72, -1.02, 0.10)) if side == "L" else Vector((-0.92, -0.18, 0.10))
		ground = Vector((sign * 0.62, -0.48, 0.30)).lerp(lying, drop)
		p.reach("arm." + side, "fore." + side, wrist.lerp(ground, floor), (sign * 0.9, 0.7, 0.5))
		flat = -10 * hit * (1 - floor) - 30 * floor - 58 * drop
		p.put("hand." + side, p.at("fore." + side, s.tail("fore." + side)), x=flat, z=sign * (18 if side == "L" else 40) * drop)
#		Knees to the ground, shins behind them
		stagger = (0.16 if side == "L" else -0.10) * ease(t / 0.2) * (1 - kneel)
		ankle = s.head("foot." + side)
		back = 0.42 * kneel + 0.44 * drop + stagger
		up = 0.06 * kneel - 0.05 * drop + 0.16 * math.sin(math.pi * min(1.0, kneel))
		target = Vector((ankle.x + sign * 0.05 * kneel, ankle.y + back, ankle.z + up))
		p.reach("thigh." + side, "shin." + side, target, (sign * 0.35, -1, 0.0 - 0.6 * drop))
		p.put("foot." + side, p.at("shin." + side, s.tail("shin." + side)), x=138 * kneel + 14 * drop, z=sign * 12 * kneel)
	p.turn("cloth_f", x=-8 * kneel + 20 * drop)
	p.turn("cloth_b", x=-10 * hit - 8 * kneel - 12 * drop)
	return p


def animate(s):
	s.start_action("Walk")
	for f in range(WALK_FRAMES + 1):
		s.key(walk_pose(s, f / WALK_FRAMES).moves, 1 + f)
	print("PART walk legs too short by", round(Pose.stretch, 3))
	s.start_action("Death")
	last = round(DEATH_SECONDS * FPS)
	for f in range(last + 1):
		s.key(death_pose(s, f / FPS).moves, 1 + f)
	return {"creature": "Barrow Hulk", "type": "champion", "height": 170, "walk_seconds": WALK_FRAMES / FPS, "death_seconds": DEATH_SECONDS, "cycle_distance": STEP / ON_GROUND}
