# Small helpers for the creeps' formula-made motion
import math

from mathutils import Matrix, Vector


def wave(u, shift=0.0):
	return math.sin(2 * math.pi * (u + shift))


def swing(u, shift=0.0):
	return math.cos(2 * math.pi * (u + shift))


def ease(t):
	t = min(1.0, max(0.0, t))
	return t * t * (3 - 2 * t)


# Between keys: t in seconds -> value, smooth
def track(keys, t):
	if t <= keys[0][0]:
		return keys[0][1]
	for (t0, a), (t1, b) in zip(keys[:-1], keys[1:]):
		if t <= t1:
			return a + (b - a) * ease((t - t0) / (t1 - t0))
	return keys[-1][1]


# Falling speeds up, so it lands hard
def fall(t0, t1, t):
	k = min(1.0, max(0.0, (t - t0) / (t1 - t0)))
	return k * k


# A small bump after t0, lasting length
def bump(t0, length, t):
	return math.sin(math.pi * (t - t0) / length) if t0 < t < t0 + length else 0.0


# Where a foot is at cycle time u: how far back (y), how high and
# its pitch. On the ground it moves back at one steady speed, the
# creep's walking speed, so it doesn't slide.
def stride(u, step, on_ground, lift, toe_up=16.0, heel_up=38.0):
	u %= 1.0
	if u < on_ground:
		t = u / on_ground
		return -step / 2 + step * t, 0.0, -toe_up * (1 - ease(t / 0.2)) + heel_up * ease((t - 0.6) / 0.4)
	t = (u - on_ground) / (1 - on_ground)
	return step / 2 - step * ease(t), lift * math.sin(math.pi * t) * (1 - 0.25 * t), heel_up * (1 - ease(t / 0.55)) - toe_up * ease((t - 0.45) / 0.55)


# Puts a leg's foot at (y, z) with a pitch, turning around its
# ball or its heel
def plant(p, s, side, y, z, pitch, ball, heel, x_out=0.0, bend_out=0.25):
	sign = 1 if side == "L" else -1
	ankle = s.head("foot." + side)
	pivot = Vector((ankle.x, ball if pitch > 0 else heel, 0.0))
	target = pivot + Matrix.Rotation(math.radians(pitch), 4, "X") @ (ankle - pivot) + Vector((sign * x_out, y, z))
	p.reach("thigh." + side, "shin." + side, target, (sign * bend_out, -1, 0.05))
	p.put("foot." + side, p.at("shin." + side, s.tail("shin." + side)), x=pitch)


# Keys the walk (seamless: the last key is the first again) and death
def animate_creep(s, walk, frames, death, seconds, info, fps=30):
	s.start_action("Walk")
	for f in range(frames + 1):
		s.key(walk(s, (f / frames) % 1.0).moves, 1 + f)
	print("PART walk legs too short by", round(type(walk(s, 0.0)).stretch, 3))
	s.start_action("Death")
	for f in range(round(seconds * fps) + 1):
		s.key(death(s, f / fps).moves, 1 + f)
	info.update({"walk_seconds": frames / fps, "death_seconds": seconds})
	return info


# One of four legs: upper and lower bone reach for the point where
# the paw is, the paw turns around its tips when it lifts
def limb(p, s, upper, lower, end, side, y, z, pitch, bend, tip=0.05, x_out=0.0):
	sign = 1 if side == "L" else -1
	joint = s.head(end + "." + side)
	pivot = Vector((joint.x, s.tail(end + "." + side).y - tip, 0.0))
	target = pivot + Matrix.Rotation(math.radians(pitch), 4, "X") @ (joint - pivot) + Vector((sign * x_out, y, z))
	p.reach(upper + "." + side, lower + "." + side, target, (sign * bend[0], bend[1], bend[2]))
	p.put(end + "." + side, p.at(lower + "." + side, s.tail(lower + "." + side)), x=pitch)


# Turned around x, then y, then z, in degrees
def turned(x=0, y=0, z=0):
	return Matrix.Rotation(math.radians(z), 4, "Z") @ Matrix.Rotation(math.radians(y), 4, "Y") @ Matrix.Rotation(math.radians(x), 4, "X")


# A piece that breaks loose at t0, flies in an arc and lies at `to`
# from t1 on, turned by turn (degrees), after whole extra spins
def fly(p, s, name, t, t0, t1, to, turn, high=0.4, spins=0, size=(1, 1, 1)):
	base = s.head(name)
	k = min(1.0, max(0.0, (t - t0) / (t1 - t0)))
	start = p.moves[name] @ Matrix.Translation(base)
	end = (turn if isinstance(turn, Matrix) else turned(*turn)).to_quaternion()
	place = start.to_translation().lerp(Vector(to), k) + Vector((0, 0, 4 * high * k * (1 - k) + 0.05 * bump(t1, 0.16, t)))
	spin = Matrix.Rotation(2 * math.pi * spins * k, 4, Vector((0.8, 0.5, 0.2)))
	p.moves[name] = Matrix.Translation(place) @ spin @ start.to_quaternion().slerp(end, k).to_matrix().to_4x4() @ Matrix.Diagonal((*size, 1)) @ Matrix.Translation(-base)
