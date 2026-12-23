# Sculpting library for the game's own creeps: everything is made
# from numbers in here, no downloaded meshes, textures or motion.
#
# A creature is a list of soft shapes (round cones, ellipsoids)
# that melt into each other as a signed distance field, like clay.
# The field becomes a mesh through OpenVDB (comes with Blender).
# Every shape knows its bone and its color, so the finished mesh
# gets its skin weights and paint from the shapes around each
# vertex. Skin detail (folds, cracks, veins) is pushed into the
# mesh with noise written below.
#
# Creatures face -Y, up is +Z, their left is +X.

import math

import bpy
import numpy as np
import openvdb
from mathutils import Matrix, Vector

F = np.float32


def V(*a):
	return np.array(a, dtype=F)


# ---------------------------------------------------------- noise

def _hash(ix, iy, iz, seed):
	n = (ix.astype(np.int64) * 374761393 + iy.astype(np.int64) * 668265263 + iz.astype(np.int64) * 1274126177 + seed * 1442695040888963) & 0xFFFFFFFF
	n = ((n ^ (n >> 13)) * 1274126177) & 0xFFFFFFFF
	n = ((n ^ (n >> 16)) * 2246822519) & 0xFFFFFFFF
	return (n ^ (n >> 15)) & 0xFFFFFFFF


_GRADS = np.array([[1, 1, 0], [-1, 1, 0], [1, -1, 0], [-1, -1, 0], [1, 0, 1], [-1, 0, 1], [1, 0, -1], [-1, 0, -1],
	[0, 1, 1], [0, -1, 1], [0, 1, -1], [0, -1, -1], [1, 1, 0], [-1, 1, 0], [0, -1, 1], [0, -1, -1]], dtype=F)


# Gradient noise, about -1..1
def noise(p, scale=1.0, seed=0):
	p = np.asarray(p, dtype=np.float64) * scale
	i = np.floor(p).astype(np.int64)
	f = (p - i).astype(F)
	w = f * f * f * (f * (f * 6 - 15) + 10)
	out = np.zeros(len(p), dtype=F)
	for dx in (0, 1):
		for dy in (0, 1):
			for dz in (0, 1):
				g = _GRADS[_hash(i[:, 0] + dx, i[:, 1] + dy, i[:, 2] + dz, seed) & 15]
				d = f - np.array([dx, dy, dz], dtype=F)
				weight = (w[:, 0] if dx else 1 - w[:, 0]) * (w[:, 1] if dy else 1 - w[:, 1]) * (w[:, 2] if dz else 1 - w[:, 2])
				out += weight * np.einsum("ij,ij->i", g, d)
	return out * 1.1


def fbm(p, scale=1.0, octaves=4, seed=0, gain=0.5):
	total, amp, norm = 0, 1.0, 0
	for o in range(octaves):
		total = total + amp * noise(p, scale * 2 ** o, seed + o * 17)
		norm += amp
		amp *= gain
	return total / norm


# Sharp crests, 0..1: veins, folds
def ridged(p, scale=1.0, octaves=3, seed=0):
	total, amp, norm = 0, 1.0, 0
	for o in range(octaves):
		total = total + amp * (1 - np.abs(noise(p, scale * 2 ** o, seed + o * 31))) ** 2
		norm += amp
		amp *= 0.5
	return total / norm


# Distances to the nearest and second nearest random point, and
# the nearest point's own random number
def cells(p, scale=1.0, seed=0):
	p = np.asarray(p, dtype=np.float64) * scale
	i = np.floor(p).astype(np.int64)
	f1 = np.full(len(p), 9.0)
	f2 = np.full(len(p), 9.0)
	cell_id = np.zeros(len(p))
	for dx in (-1, 0, 1):
		for dy in (-1, 0, 1):
			for dz in (-1, 0, 1):
				c = i + [dx, dy, dz]
				q = np.stack([_hash(c[:, 0], c[:, 1], c[:, 2], seed + s) / 4294967296.0 for s in (1, 2, 3)], axis=1)
				d = np.linalg.norm(c + q - p, axis=1)
				closer = d < f1
				f2 = np.where(closer, f1, np.minimum(f2, d))
				cell_id = np.where(closer, q[:, 0], cell_id)
				f1 = np.where(closer, d, f1)
	return f1.astype(F), f2.astype(F), cell_id.astype(F)


def smoothstep(a, b, x):
	t = np.clip((x - a) / (b - a), 0, 1)
	return t * t * (3 - 2 * t)


# ------------------------------------------------ distance shapes

def _norm(v):
	v = np.asarray(v, dtype=F)
	return v / max(1e-9, float(np.linalg.norm(v)))


# A round cone from a (radius ra) to b (radius rb), squashed
# to `flat` of its thickness along the direction flat_dir
class Cone:
	def __init__(self, a, b, ra, rb, flat_dir=None, flat=1.0):
		self.a, self.b = np.asarray(a, dtype=F), np.asarray(b, dtype=F)
		self.ra, self.rb = ra, rb
		self.flat_dir = None if flat_dir is None else _norm(flat_dir)
		self.flat = flat
		self.size = (ra + rb) / 2

	def bounds(self):
		r = max(self.ra, self.rb) * max(1.0, self.flat)
		return np.minimum(self.a, self.b) - r, np.maximum(self.a, self.b) + r

	def dist(self, x, y, z):
		a, ba = self.a, self.b - self.a
		px, py, pz = x - a[0], y - a[1], z - a[2]
		if self.flat_dir is not None:
			n = self.flat_dir
			along = (px * n[0] + py * n[1] + pz * n[2]) * F(1.0 / self.flat - 1.0)
			px, py, pz = px + along * n[0], py + along * n[1], pz + along * n[2]
			ba = ba + n * float(ba @ n) * (1.0 / self.flat - 1.0)
		l2 = float(ba @ ba)
		rr = self.ra - self.rb
		if l2 <= rr * rr + 1e-9:
			if self.ra >= self.rb:
				d = np.sqrt(px * px + py * py + pz * pz) - self.ra
			else:
				d = np.sqrt((px - ba[0]) ** 2 + (py - ba[1]) ** 2 + (pz - ba[2]) ** 2) - self.rb
		else:
			a2 = l2 - rr * rr
			il2 = 1.0 / l2
			yy = px * ba[0] + py * ba[1] + pz * ba[2]
			zz = yy - l2
			x2 = (px * l2 - ba[0] * yy) ** 2 + (py * l2 - ba[1] * yy) ** 2 + (pz * l2 - ba[2] * yy) ** 2
			y2 = yy * yy * l2
			z2 = zz * zz * l2
			k = np.sign(rr) * rr * rr * x2
			d = (np.sqrt(np.maximum(0, x2 * a2 * il2)) + yy * rr) * il2 - self.ra
			d = np.where(np.sign(yy) * a2 * y2 < k, np.sqrt(x2 + y2) * il2 - self.ra, d)
			d = np.where(np.sign(zz) * a2 * z2 > k, np.sqrt(x2 + z2) * il2 - self.rb, d)
		return (d * min(1.0, self.flat)).astype(F)


# An ellipsoid with radii r, turned by rot (degrees around x, y, z)
class Ell:
	def __init__(self, c, r, rot=(0, 0, 0)):
		self.c = np.asarray(c, dtype=F)
		self.r = np.asarray((r, r, r) if np.isscalar(r) else r, dtype=F)
		self.m = euler(*rot).astype(F)
		self.size = float(np.min(self.r))

	def bounds(self):
		e = np.sqrt(((self.m * self.r[None, :]) ** 2).sum(axis=1))
		return self.c - e, self.c + e

	def dist(self, x, y, z):
		px, py, pz = x - self.c[0], y - self.c[1], z - self.c[2]
		q = [px * self.m[0, i] + py * self.m[1, i] + pz * self.m[2, i] for i in range(3)]
		k0 = np.sqrt(sum((q[i] / self.r[i]) ** 2 for i in range(3)))
		k1 = np.sqrt(sum((q[i] / self.r[i] ** 2) ** 2 for i in range(3)))
		return np.where(k0 < 1e-4, -np.min(self.r), k0 * (k0 - 1.0) / np.maximum(k1, 1e-6)).astype(F)


# A box with rounded edges
class Box:
	def __init__(self, c, half, rot=(0, 0, 0), round=0.02):
		self.c = np.asarray(c, dtype=F)
		self.r = np.asarray(half, dtype=F)
		self.m = (rot if isinstance(rot, np.ndarray) else euler(*rot)).astype(F)
		self.round = round
		self.size = float(np.min(self.r))

	def bounds(self):
		e = (np.abs(self.m) * self.r[None, :]).sum(axis=1)
		return self.c - e, self.c + e

	def dist(self, x, y, z):
		px, py, pz = x - self.c[0], y - self.c[1], z - self.c[2]
		q = [np.abs(px * self.m[0, i] + py * self.m[1, i] + pz * self.m[2, i]) - (self.r[i] - self.round) for i in range(3)]
		outside = np.sqrt(sum(np.maximum(v, 0) ** 2 for v in q))
		return (outside + np.minimum(np.maximum(np.maximum(q[0], q[1]), q[2]), 0) - self.round).astype(F)


def euler(x, y, z):
	return np.array(Matrix.Rotation(math.radians(z), 3, "Z") @ Matrix.Rotation(math.radians(y), 3, "Y") @ Matrix.Rotation(math.radians(x), 3, "X"))


def _mirror_shape(s):
	import copy
	m = copy.copy(s)
	flip = np.array([-1, 1, 1], dtype=F)
	if isinstance(s, Cone):
		m.a, m.b = s.a * flip, s.b * flip
		m.flat_dir = None if s.flat_dir is None else s.flat_dir * flip
	else:
		m.c = s.c * flip
#		Mirroring a rotation: the axes are flipped, and since the
#		shape is symmetric in itself a flipped axis is the same
		m.m = s.m * flip[:, None]
	return m


# Points along a smooth curve through the given ones
def curve(points, count=12):
	pts = [np.asarray(p, dtype=np.float64) for p in points]
	pts = [2 * pts[0] - pts[1]] + pts + [2 * pts[-1] - pts[-2]]
	out = []
	segments = len(pts) - 3
	for i in range(count + 1):
		t = i / count * segments
		s = min(int(t), segments - 1)
		t -= s
		p0, p1, p2, p3 = pts[s:s + 4]
		out.append(0.5 * (2 * p1 + (p2 - p0) * t + (2 * p0 - 5 * p1 + 4 * p2 - p3) * t * t + (3 * p1 - p0 - 3 * p2 + p3) * t ** 3))
	return out


def lerp(a, b, t):
	return a + (b - a) * t


# ---------------------------------------------------------- sculpt

class Op:
	def __init__(self, shape, mode, bone, k, color, soft=0.05, amount=1.0):
		self.shape, self.mode, self.bone, self.k, self.color = shape, mode, bone, k, color
		self.soft, self.amount = soft, amount


def _mirror_bone(bone):
	return bone[:-2] + ".R" if bone and bone.endswith(".L") else bone


# One piece of the creature with its own material
class Part:
	def __init__(self, name, voxel, color=(0.5, 0.5, 0.5)):
		self.name, self.voxel, self.color = name, voxel, color
		self.ops = []
		self.displace = None

	def _put(self, shape, mode, bone, k, color, mir, **kw):
		self.ops.append(Op(shape, mode, bone, k, color or self.color, **kw))
		if mir:
			self.ops.append(Op(_mirror_shape(shape), mode, _mirror_bone(bone), k, color or self.color, **kw))

	def cone(self, bone, a, b, ra, rb, k=0.05, color=None, mir=False, flat_dir=None, flat=1.0):
		self._put(Cone(a, b, ra, rb, flat_dir, flat), "add", bone, k, color, mir)

	def ell(self, bone, c, r, rot=(0, 0, 0), k=0.05, color=None, mir=False):
		self._put(Ell(c, r, rot), "add", bone, k, color, mir)

	def box(self, bone, c, half, rot=(0, 0, 0), round=0.02, k=0.0, color=None, mir=False):
		self._put(Box(c, half, rot, round), "add", bone, k, color, mir)

#	A smooth tapering tube: horns, claws, tails, fingers
	def tube(self, bone, points, radii, count=10, k=0.02, color=None, mir=False, tip_color=None, flat_dir=None, flat=1.0):
		pts = curve(points, count)
		rs = np.interp(np.linspace(0, 1, count + 1), np.linspace(0, 1, len(radii)), radii)
		base = color or self.color
		for i in range(count):
			c = base if tip_color is None else tuple(lerp(np.array(base), np.array(tip_color), (i / max(1, count - 1)) ** 1.3))
			b = bone if isinstance(bone, str) else bone[min(len(bone) - 1, int(i / count * len(bone)))]
			self._put(Cone(pts[i], pts[i + 1], float(rs[i]), float(rs[i + 1]), flat_dir, flat), "add", b, k if i == 0 else min(k, float(rs[i]) * 0.5), c, mir)

	def cut(self, shape, k=0.02, mir=False, color=None):
		self._put(shape, "cut", None, k, color, mir)
		if color is not None:
			self._put(shape, "paint", None, 0, color, mir, soft=max(k, 0.015))

	def paint(self, shape, color, soft=0.05, amount=1.0, mir=False):
		self._put(shape, "paint", None, 0, color, mir, soft=soft, amount=amount)

#	Returns the mesh's vertices, faces and per-vertex paint and weights
	def build(self, skeleton, scale=1.0):
		voxel = self.voxel * scale
		margin = 0.10
		adds = [o for o in self.ops if o.mode == "add"]
		lo = np.min([o.shape.bounds()[0] for o in adds], axis=0) - 0.05 - 2 * voxel
		hi = np.max([o.shape.bounds()[1] for o in adds], axis=0) + 0.05 + 2 * voxel
		n = np.ceil((hi - lo) / voxel).astype(int) + 1
		field = np.full(n, 0.2, dtype=F)
		axes = [lo[i] + np.arange(n[i], dtype=F) * voxel for i in range(3)]
		for op in self.ops:
			if op.mode == "paint":
				continue
			a, b = op.shape.bounds()
			i0 = np.clip(np.floor((a - margin - op.k - lo) / voxel).astype(int), 0, n - 1)
			i1 = np.clip(np.ceil((b + margin + op.k - lo) / voxel).astype(int) + 1, 1, n)
			s = tuple(slice(i0[i], i1[i]) for i in range(3))
			x = axes[0][s[0]][:, None, None]
			y = axes[1][s[1]][None, :, None]
			z = axes[2][s[2]][None, None, :]
			d = op.shape.dist(x, y, z)
			old = field[s]
			if op.mode == "add":
				if op.k > 0:
					h = np.maximum(op.k - np.abs(old - d), 0) / op.k
					field[s] = np.minimum(old, d) - h * h * op.k * 0.25
				else:
					field[s] = np.minimum(old, d)
			else:
				d = -d
				if op.k > 0:
					h = np.maximum(op.k - np.abs(old - d), 0) / op.k
					field[s] = np.maximum(old, d) + h * h * op.k * 0.25
				else:
					field[s] = np.maximum(old, d)

		grid = openvdb.FloatGrid(0.2)
		grid.copyFromArray(field)
		points, quads = grid.convertToQuads(0.0)
		p = points.astype(F) * voxel + lo.astype(F)
		quads = quads.astype(np.int64)
		p, quads = _drop_small_islands(p, quads)
#		Outward faces
		if _volume(p, quads) < 0:
			quads = quads[:, ::-1]
		normal = vertex_normals(p, quads)

		def sample(q):
			g = np.clip((q - lo) / voxel, 0, n - 1.001)
			i = g.astype(int)
			f = (g - i).astype(F)
			total = 0
			for dx in (0, 1):
				for dy in (0, 1):
					for dz in (0, 1):
						w = (f[:, 0] if dx else 1 - f[:, 0]) * (f[:, 1] if dy else 1 - f[:, 1]) * (f[:, 2] if dz else 1 - f[:, 2])
						total = total + w * field[i[:, 0] + dx, i[:, 1] + dy, i[:, 2] + dz]
			return total

#		How closed in each spot is (0 open, 1 deep fold), and how
#		much it sticks out, from the field itself
		cavity = np.zeros(len(p), dtype=F)
		edge = np.zeros(len(p), dtype=F)
		for h, w in ((0.02, 0.35), (0.045, 0.35), (0.09, 0.3)):
			cavity += w * np.clip(1 - sample(p + normal * h) / h, 0, 1)
			if h < 0.06:
				edge += 0.5 * np.clip(1 + sample(p - normal * h) / h, 0, 1)

#		Paint and bones: the shapes closest to each vertex
		x, y, z = p[:, 0], p[:, 1], p[:, 2]
		color_sum = np.zeros((len(p), 3), dtype=F)
		weight_sum = np.zeros(len(p), dtype=F)
		bones = sorted({o.bone for o in adds})
		bone_dist = np.full((len(p), len(bones)), 9.0, dtype=F)
		for op in adds:
			d = np.maximum(op.shape.dist(x, y, z), -0.03)
			w = np.exp(-np.clip(d, -0.03, 0.4) / 0.014)
			color_sum += w[:, None] * np.array(op.color, dtype=F)
			weight_sum += w
			j = bones.index(op.bone)
#			Bigger shapes blend their bones wider
			bone_dist[:, j] = np.minimum(bone_dist[:, j], d / max(0.03, min(0.13, op.shape.size * 0.8)))
		color = color_sum / np.maximum(weight_sum, 1e-12)[:, None]
		for op in self.ops:
			if op.mode == "paint":
				d = op.shape.dist(x, y, z)
				a = (1 - smoothstep(-op.soft * 0.3, op.soft, d)) * op.amount
				color = color * (1 - a[:, None]) + np.array(op.color, dtype=F) * a[:, None]
		weights = _bone_weights(bone_dist, bones, skeleton, quads)

		if self.displace is not None:
			offset, color, extra = self.displace(p, normal, color, cavity, edge)
			p = p + normal * offset[:, None]
#			The new detail's own folds and crests
			mean = neighbor_mean(p, quads)
			normal = vertex_normals(p, quads)
			curvature = np.einsum("ij,ij->i", mean - p, normal) / voxel
			curvature = 0.5 * curvature + 0.5 * neighbor_mean(curvature[:, None], quads)[:, 0]
			cavity = np.clip(cavity + np.clip(curvature * 2.2, 0, 0.5), 0, 1)
			edge = np.clip(edge + np.clip(-curvature * 2.2, 0, 0.5), 0, 1)
		else:
			extra = np.zeros(len(p), dtype=F)
		return {"p": p, "faces": quads, "color": np.clip(color, 0, 1), "cavity": cavity, "edge": edge, "extra": extra, "bones": bones, "weights": weights}


def _volume(p, q):
	a, b, c, d = p[q[:, 0]], p[q[:, 1]], p[q[:, 2]], p[q[:, 3]]
	return float(np.einsum("ij,ij->i", a, np.cross(b, c)).sum() + np.einsum("ij,ij->i", a, np.cross(c, d)).sum())


def vertex_normals(p, q):
	n = np.cross(p[q[:, 2]] - p[q[:, 0]], p[q[:, 3]] - p[q[:, 1]])
	out = np.zeros_like(p)
	for i in range(q.shape[1]):
		for axis in range(3):
			out[:, axis] += np.bincount(q[:, i], n[:, axis], len(p)).astype(F)
	return out / np.maximum(np.linalg.norm(out, axis=1), 1e-12)[:, None]


def neighbor_mean(values, q):
	total = np.zeros_like(values)
	count = np.zeros(len(values), dtype=F)
	for i in range(4):
		for j in ((i + 1) % 4, (i + 3) % 4):
			for axis in range(values.shape[1]):
				total[:, axis] += np.bincount(q[:, i], values[q[:, j], axis], len(values)).astype(F)
			count += np.bincount(q[:, i], minlength=len(values)).astype(F)
	return total / np.maximum(count, 1)[:, None]


# Loose crumbs from thin shapes go
def _drop_small_islands(p, q, keep=60):
	label = np.arange(len(p))
	while True:
		low = label[q].min(axis=1)
		new = label.copy()
		for i in range(4):
			np.minimum.at(new, q[:, i], low)
		new = new[new]
		if np.array_equal(new, label):
			break
		label = new
	size = np.bincount(label, minlength=len(p))
	good = size[label] >= keep
	index = np.cumsum(good) - 1
	q = q[good[q].all(axis=1)]
	return p[good], index[q]


# Smooth weights from how close each bone's shapes are. A vertex
# only follows its closest bone and the bones joined to that one,
# so an arm brushing the belly doesn't stick to it.
def _bone_weights(dist, bones, skeleton, quads):
	main = dist.argmin(axis=1)
	near = dist - dist.min(axis=1)[:, None]
	w = np.clip(1 - near, 0, 1) ** 2
	allowed = np.zeros((len(bones), len(bones)), dtype=bool)
	for i, a in enumerate(bones):
		for j, b in enumerate(bones):
			allowed[i, j] = a == b or skeleton.parent(a) == b or skeleton.parent(b) == a
	w *= allowed[main]
	for _ in range(6):
		w = 0.4 * w + 0.6 * neighbor_mean(w, quads)
	if w.shape[1] > 4:
		cut = np.sort(w, axis=1)[:, -4][:, None]
		w = np.where(w >= cut, w, 0)
	return w / np.maximum(w.sum(axis=1), 1e-9)[:, None]


# -------------------------------------------------------- skeleton

class Skeleton:
	def __init__(self):
		self.bones = {}

	def add(self, name, head, tail, parent=None, mir=False):
		self.bones[name] = (np.asarray(head, dtype=float), np.asarray(tail, dtype=float), parent)
		if mir:
			flip = np.array([-1, 1, 1.0])
			self.bones[_mirror_bone(name)] = (np.asarray(head) * flip, np.asarray(tail) * flip, _mirror_bone(parent))

	def parent(self, name):
		return self.bones[name][2]

	def head(self, name):
		return Vector(self.bones[name][0])

	def tail(self, name):
		return Vector(self.bones[name][1])

	def build(self):
		data = bpy.data.armatures.new("Rig")
		rig = bpy.data.objects.new("Rig", data)
		bpy.context.scene.collection.objects.link(rig)
		bpy.context.view_layer.objects.active = rig
		bpy.ops.object.mode_set(mode="EDIT")
		for name, (head, tail, parent) in self.bones.items():
			bone = data.edit_bones.new(name)
			bone.head, bone.tail = Vector(head), Vector(tail)
			if parent:
				bone.parent = data.edit_bones[parent]
		bpy.ops.object.mode_set(mode="OBJECT")
		self.rig = rig
		self.rest = {b.name: b.matrix_local.copy() for b in data.bones}
		return rig

#	Keys one pose. moves: bone -> matrix that takes the bone from
#	where it was modelled to where it is in this pose
	def key(self, moves, frame):
		for name, (_, _, parent) in self.bones.items():
			move = moves[name]
			before = moves[parent] if parent else Matrix.Identity(4)
			basis = self.rest[name].inverted() @ before.inverted() @ move @ self.rest[name]
			bone = self.rig.pose.bones[name]
			bone.rotation_mode = "QUATERNION"
			loc, rot, size = basis.decompose()
			bone.location = loc
			previous = getattr(self, "_last", {}).get(name)
			if previous is not None and previous.dot(rot) < 0:
				rot.negate()
			self.__dict__.setdefault("_last", {})[name] = rot.copy()
			bone.rotation_quaternion = rot
			bone.scale = size
			bone.keyframe_insert("location", frame=frame)
			bone.keyframe_insert("scale", frame=frame)
			bone.keyframe_insert("rotation_quaternion", frame=frame)

	def start_action(self, name):
		self._last = {}
		action = bpy.data.actions.new(name)
		action.use_fake_user = True
		if self.rig.animation_data is None:
			self.rig.animation_data_create()
		self.rig.animation_data.action = action
		return action


# Builds one pose, bone by bone. Turns are in degrees around the
# world axes as the creature was modelled: +x nods forward/down,
# +y leans to its right side, +z turns to its left.
class Pose:
#	How far the worst foot target was out of reach: then a foot
#	lifts off or slides
	stretch = 0.0

	def __init__(self, skeleton):
		self.s = skeleton
		self.moves = {}

	def turn(self, name, x=0.0, y=0.0, z=0.0, shift=(0, 0, 0)):
		parent = self.s.parent(name)
		before = self.moves[parent] if parent else Matrix.Identity(4)
		head = self.s.head(name)
		r = Matrix.Rotation(math.radians(z), 4, "Z") @ Matrix.Rotation(math.radians(y), 4, "Y") @ Matrix.Rotation(math.radians(x), 4, "X")
		self.moves[name] = before @ Matrix.Translation(head + Vector(shift)) @ r @ Matrix.Translation(-head)

	def at(self, name, point):
		return self.moves[name] @ Vector(point)

#	Two bones reaching for a point: upper starts at its parent's
#	joint, lower ends at target. bend: the way the middle joint
#	points
	def reach(self, upper, lower, target, bend):
		parent = self.s.parent(upper)
		a = self.moves[parent] @ self.s.head(upper)
		rest_a, rest_m, rest_b = self.s.head(upper), self.s.head(lower), self.s.tail(lower)
		l1, l2 = (rest_m - rest_a).length, (rest_b - rest_m).length
		target = Vector(target)
		line = target - a
		Pose.stretch = max(Pose.stretch, line.length - (l1 + l2) * 0.999)
		dist = min(max(line.length, abs(l1 - l2) * 1.02 + 1e-4), (l1 + l2) * 0.999)
		along = line.normalized()
		bend = Vector(bend)
		side = (bend - along * bend.dot(along)).normalized()
		cos = (l1 * l1 + dist * dist - l2 * l2) / (2 * l1 * dist)
		sin = math.sqrt(max(0.0, 1 - cos * cos))
		middle = a + along * (l1 * cos) + side * (l1 * sin)
		end = a + along * dist
		rest_side = rest_m - rest_a - (rest_b - rest_a) * ((rest_m - rest_a).dot(rest_b - rest_a) / (rest_b - rest_a).length_squared)
		rest_plane = (rest_b - rest_a).cross(rest_side)
		plane = along.cross(side)
		self.moves[upper] = _align(rest_a, rest_m, rest_plane, a, middle, plane)
		self.moves[lower] = _align(rest_m, rest_b, rest_plane, middle, end, plane)
		return end

#	A bone put at a point with a turn of its own (feet)
	def put(self, name, point, x=0.0, y=0.0, z=0.0):
		r = Matrix.Rotation(math.radians(z), 4, "Z") @ Matrix.Rotation(math.radians(y), 4, "Y") @ Matrix.Rotation(math.radians(x), 4, "X")
		self.moves[name] = Matrix.Translation(Vector(point)) @ r @ Matrix.Translation(-self.s.head(name))


def _align(a0, b0, n0, a1, b1, n1):
	def frame(a, b, n):
		u = (b - a).normalized()
		w = (n - u * n.dot(u)).normalized()
		return Matrix((u, w, u.cross(w))).transposed().to_4x4()
	return Matrix.Translation(a1) @ frame(a1, b1, n1) @ frame(a0, b0, n0).inverted() @ Matrix.Translation(-a0)


# Strips of burial cloth wound around a limb from a to z
def wrap(part, rng, bone, a, z, ra, rz, turns, width):
	a, z = np.array(a, dtype=float), np.array(z, dtype=float)
	d = (z - a) / np.linalg.norm(z - a)
	side = np.cross(d, [0, 0, 1.0] if abs(d[2]) < 0.95 else [0, 1.0, 0])
	side /= np.linalg.norm(side)
	up = np.cross(side, d)
	steps = int(turns * 12)
	pts = []
	for i in range(steps + 1):
		t = i / steps
		angle = 2 * math.pi * turns * t
		pts.append(a + (z - a) * t + (side * math.cos(angle) + up * math.sin(angle)) * lerp(ra, rz, t))
	for q0, q1 in zip(pts[:-1], pts[1:]):
		middle = (q0 + q1) / 2 - a
		part.cone(bone, q0, q1, width, width, k=0.004, flat_dir=middle - d * (middle @ d), flat=0.30, color=tuple(np.array(part.color) * rng.uniform(0.6, 1.1)))


def wrap_detail(p, n, color, cavity, edge):
	return (0.004 * fbm(p, 24, 3, 4)).astype(F), color * (0.45 + 0.9 * np.clip(0.5 + fbm(p, 12, 3, 8), 0, 1))[:, None], np.zeros(len(p), dtype=F)


WRAP_LOOK = dict(blotch=0.5, blotch_scale=16, spots=0.4, spot_color=(0.12, 0.05, 0.03), fold_color=(0.03, 0.02, 0.01), edge_color=(0.55, 0.48, 0.34), edge=0.35, roughness=0.95, bump=0.5, bump_scale=150, specular=0.1)


# A hanging sheet of torn cloth. at(u, v) gives the point for u
# across (0..1) and v down (0..1); bones is (name at the top, name
# below). The lower edge is eaten away and there are holes.
def cloth_sheet(at, bones, color, dirt, fray, seed, columns=70, rows=60, folds=0.03, ragged=0.35, out=(0, -1, 0)):
	u, v = np.meshgrid(np.linspace(0, 1, columns), np.linspace(0, 1, rows))
	u, v = u.ravel(), v.ravel()
	p = np.array([at(a, b) for a, b in zip(u, v)], dtype=np.float64)
	zero = u * 0
	strands = np.stack([u * 8, v * 0.8, zero + seed], axis=1)
	fine = np.stack([u * 21, v * 2.0, zero + seed], axis=1)
	fold = noise(strands, 1.0, seed) + 0.35 * noise(fine, 1.0, seed + 1)
	p += np.array(out)[None, :] * (folds * fold * smoothstep(0.0, 0.35, v))[:, None]
	length = 1 - ragged * np.clip(0.55 + 0.9 * noise(np.stack([u * 7, zero, zero + seed], axis=1), 1.0, seed + 2) + 0.5 * noise(np.stack([u * 24, zero, zero], axis=1), 1.0, seed + 3), 0, 1.3)
	rot = fbm(np.stack([u * 5, v * 4, zero + seed], axis=1), 1.0, 3, seed + 4)
	gone = (v > length) | ((rot > 0.42) & (v > 0.3))
	light = np.clip(0.6 + 0.55 * fold + 0.5 * fbm(p, 9, 3, seed), 0.15, 1.3)
	c = np.array(color) * light[:, None]
	low = smoothstep(0.25, 1.0, v + 0.35 * fbm(p, 7, 3, seed + 6)) * 0.75
	c = c * (1 - low[:, None]) + np.array(dirt) * low[:, None]
	rim = smoothstep(0.10, 0.0, length - v) * 0.6
	c = c * (1 - rim[:, None]) + np.array(fray) * rim[:, None]
	grid = np.arange(columns * rows).reshape(rows, columns)
	quad = np.stack([grid[:-1, :-1].ravel(), grid[:-1, 1:].ravel(), grid[1:, 1:].ravel(), grid[1:, :-1].ravel()], axis=1)
	quad = quad[gone[quad].sum(axis=1) < 2]
	used = np.zeros(len(p), dtype=bool)
	used[quad.ravel()] = True
	index = np.cumsum(used) - 1
	below = smoothstep(0.0, 0.25, v)
	return {"p": p[used].astype(F), "faces": index[quad], "color": np.clip(c, 0, 1)[used].astype(F), "cavity": np.clip(-0.9 * fold, 0, 0.7)[used].astype(F), "edge": np.clip(0.5 * fold, 0, 0.6)[used].astype(F),
		"extra": np.zeros(used.sum(), dtype=F), "bones": list(bones), "weights": np.stack([1 - below, below], axis=1)[used].astype(F)}


# ------------------------------------------------- Blender objects

def make_object(name, data, rig, material):
	mesh = bpy.data.meshes.new(name)
	faces = data["faces"]
	mesh.vertices.add(len(data["p"]))
	mesh.vertices.foreach_set("co", data["p"].astype(F).ravel())
	k = faces.shape[1]
	mesh.loops.add(len(faces) * k)
	mesh.loops.foreach_set("vertex_index", faces.astype(np.int32).ravel())
	mesh.polygons.add(len(faces))
	mesh.polygons.foreach_set("loop_start", np.arange(0, len(faces) * k, k, dtype=np.int32))
	mesh.update(calc_edges=True)
	mesh.validate()
	mesh.polygons.foreach_set("use_smooth", np.ones(len(faces), dtype=bool))
	attribute = mesh.attributes.new("paint", "FLOAT_COLOR", "POINT")
	attribute.data.foreach_set("color", np.concatenate([data["color"], np.ones((len(data["p"]), 1))], axis=1).astype(F).ravel())
	for key in ("cavity", "edge", "extra"):
		attribute = mesh.attributes.new(key, "FLOAT", "POINT")
		attribute.data.foreach_set("value", data[key].astype(F))
	attribute = mesh.attributes.new("rest", "FLOAT_VECTOR", "POINT")
	attribute.data.foreach_set("vector", data["p"].astype(F).ravel())
	mesh.materials.append(material)
	obj = bpy.data.objects.new(name, mesh)
	bpy.context.scene.collection.objects.link(obj)
	for j, bone in enumerate(data["bones"]):
		group = obj.vertex_groups.new(name=bone)
		w = data["weights"][:, j]
#		In steps, vertices with the same weight at once: fast enough
		steps = np.round(w * 50).astype(int)
		for step in range(1, 51):
			index = np.nonzero(steps == step)[0]
			if len(index):
				group.add(index.tolist(), step / 50.0, "REPLACE")
	if rig is not None:
		obj.parent = rig
		modifier = obj.modifiers.new("Rig", "ARMATURE")
		modifier.object = rig
	return obj


# Painted skin, bone, stone and so on: the sculpt's colors with
# blotches, dark folds, worn light edges and fine bumps
def make_material(name, blotch=0.35, blotch_scale=5.0, spot_color=(0.05, 0.03, 0.03), spots=0.3, fold_color=(0.03, 0.015, 0.02), fold=0.9,
		edge_color=(0.9, 0.85, 0.7), edge=0.25, roughness=0.6, bump=0.3, bump_scale=40.0, cells_bump=0.0, cells_scale=30.0,
		glow=None, glow_strength=6.0, subsurface=0.0, translucent=0.0, stretch=(1, 1, 1), specular=0.4, metallic=0.0):
	material = bpy.data.materials.new(name)
	material.use_nodes = True
	tree = material.node_tree
	nodes, links = tree.nodes, tree.links
	bsdf = next(n for n in nodes if n.type == "BSDF_PRINCIPLED")
	output = next(n for n in nodes if n.type == "OUTPUT_MATERIAL")

	def attr(key, socket):
		node = nodes.new("ShaderNodeAttribute")
		node.attribute_name = key
		return node.outputs[socket]

	def mix(blend, factor, a, b):
		node = nodes.new("ShaderNodeMix")
		node.data_type = "RGBA"
		node.blend_type = blend
		node.clamp_result = True
		for value, socket in ((factor, node.inputs["Factor"]), (a, node.inputs[6]), (b, node.inputs[7])):
			if isinstance(value, (int, float)):
				socket.default_value = value
			elif isinstance(value, tuple):
				socket.default_value = value + (1.0,)
			else:
				links.new(value, socket)
		return node.outputs[2]

	def ramp(value, a, b, out_a=0.0, out_b=1.0):
		node = nodes.new("ShaderNodeMapRange")
		node.interpolation_type = "SMOOTHSTEP"
		links.new(value, node.inputs["Value"])
		for key, v in (("From Min", a), ("From Max", b), ("To Min", out_a), ("To Max", out_b)):
			node.inputs[key].default_value = v
		return node.outputs["Result"]

	mapping = nodes.new("ShaderNodeMapping")
	mapping.inputs["Scale"].default_value = stretch
	links.new(attr("rest", "Vector"), mapping.inputs["Vector"])
	where = mapping.outputs["Vector"]

	def tex_noise(scale, detail=5.0, rough=0.6, distortion=0.0):
		node = nodes.new("ShaderNodeTexNoise")
		links.new(where, node.inputs["Vector"])
		node.inputs["Scale"].default_value = scale
		node.inputs["Detail"].default_value = detail
		node.inputs["Roughness"].default_value = rough
		node.inputs["Distortion"].default_value = distortion
		return node.outputs["Fac"] if "Fac" in node.outputs else node.outputs[0]

	color = attr("paint", "Color")
	big = tex_noise(blotch_scale, 6, 0.65, 0.6)
	color = mix("MULTIPLY", blotch, color, _gray(nodes, links, ramp(big, 0.35, 0.65, 0.25, 1.0)))
	color = mix("SCREEN", blotch * 0.35, color, _gray(nodes, links, ramp(tex_noise(blotch_scale * 2.7, 4, 0.6), 0.5, 0.75, 0.0, 0.5)))
	if spots > 0:
		spot = nodes.new("ShaderNodeMath")
		spot.operation = "MULTIPLY"
		links.new(ramp(tex_noise(blotch_scale * 4.5, 3, 0.55, 0.4), 0.58, 0.68), spot.inputs[0])
		spot.inputs[1].default_value = spots
		color = mix("MIX", spot.outputs[0], color, spot_color)
	color = mix("MIX", ramp(attr("cavity", "Fac"), 0.16, 0.85, 0.0, fold), color, fold_color)
	color = mix("MIX", ramp(attr("edge", "Fac"), 0.35, 0.95, 0.0, edge), color, edge_color)
	links.new(color, bsdf.inputs["Base Color"])
	links.new(ramp(big, 0.3, 0.7, roughness - 0.1, min(1.0, roughness + 0.15)), bsdf.inputs["Roughness"])
	bsdf.inputs["Specular IOR Level"].default_value = specular
	bsdf.inputs["Metallic"].default_value = metallic
	if subsurface > 0:
		bsdf.inputs["Subsurface Weight"].default_value = subsurface
		bsdf.inputs["Subsurface Scale"].default_value = 0.03
		bsdf.inputs["Subsurface Radius"].default_value = (1.0, 0.45, 0.25)

	height = nodes.new("ShaderNodeBump")
	height.inputs["Strength"].default_value = bump
	height.inputs["Distance"].default_value = 0.012
	links.new(tex_noise(bump_scale, 6, 0.7), height.inputs["Height"])
	last = height
	if cells_bump > 0:
		voronoi = nodes.new("ShaderNodeTexVoronoi")
		voronoi.feature = "DISTANCE_TO_EDGE"
		voronoi.inputs["Scale"].default_value = cells_scale
		links.new(where, voronoi.inputs["Vector"])
		last = nodes.new("ShaderNodeBump")
		last.inputs["Strength"].default_value = cells_bump
		last.inputs["Distance"].default_value = 0.01
		links.new(ramp(voronoi.outputs["Distance"], 0.0, 0.18), last.inputs["Height"])
		links.new(height.outputs["Normal"], last.inputs["Normal"])
	links.new(last.outputs["Normal"], bsdf.inputs["Normal"])

#	"extra" in the sculpt: where it glows
	if glow is not None:
		bsdf.inputs["Emission Color"].default_value = glow + (1.0,)
		strength = nodes.new("ShaderNodeMath")
		strength.name = "Glow"
		strength.operation = "MULTIPLY"
		links.new(attr("extra", "Fac"), strength.inputs[0])
		strength.inputs[1].default_value = glow_strength
		links.new(strength.outputs[0], bsdf.inputs["Emission Strength"])
	if translucent > 0:
		through = nodes.new("ShaderNodeBsdfTranslucent")
		links.new(mix("MULTIPLY", 0.25, color, (1.0, 0.5, 0.3)), through.inputs["Color"])
		join = nodes.new("ShaderNodeMixShader")
		join.inputs[0].default_value = translucent
		links.new(bsdf.outputs[0], join.inputs[1])
		links.new(through.outputs[0], join.inputs[2])
		links.new(join.outputs[0], output.inputs["Surface"])
	return material


def _gray(nodes, links, value):
	node = nodes.new("ShaderNodeCombineColor")
	for i in range(3):
		links.new(value, node.inputs[i])
	return node.outputs[0]


def clean_scene():
	bpy.ops.wm.read_factory_settings(use_empty=True)
	bpy.context.scene.render.fps = 30


# Ghost fire: "extra" runs from the core (1) to the tips (0). Thin
# and see-through at its rim. The node "Glow" is its strength: at
# 0 the fire is gone, not black
def make_flame(name, deep=(0.01, 0.10, 0.85), body=(0.05, 0.50, 1.0), core=(0.65, 0.95, 1.0), strength=1.0):
	material = bpy.data.materials.new(name)
	material.use_nodes = True
	nodes, links = material.node_tree.nodes, material.node_tree.links
	nodes.clear()
	heat = nodes.new("ShaderNodeAttribute")
	heat.attribute_name = "extra"
	ramp = nodes.new("ShaderNodeValToRGB")
	ramp.color_ramp.elements[0].color = deep + (1.0,)
	ramp.color_ramp.elements[1].color = core + (1.0,)
	ramp.color_ramp.elements.new(0.5).color = body + (1.0,)
	links.new(heat.outputs["Fac"], ramp.inputs[0])
	glow = nodes.new("ShaderNodeMath")
	glow.name = "Glow"
	glow.operation = "MULTIPLY"
	glow.inputs[0].default_value = 1.0
	glow.inputs[1].default_value = strength
	emission = nodes.new("ShaderNodeEmission")
	links.new(ramp.outputs[0], emission.inputs["Color"])
	emission.inputs["Strength"].default_value = 1.15
	facing = nodes.new("ShaderNodeLayerWeight")
	facing.inputs["Blend"].default_value = 0.35
	solid = nodes.new("ShaderNodeMapRange")
	links.new(facing.outputs["Facing"], solid.inputs["Value"])
	for key, value in (("From Min", 0.25), ("From Max", 0.95), ("To Min", 0.92), ("To Max", 0.25)):
		solid.inputs[key].default_value = value
	amount = nodes.new("ShaderNodeMath")
	amount.operation = "MULTIPLY"
	amount.use_clamp = True
	links.new(solid.outputs["Result"], amount.inputs[0])
	links.new(glow.outputs[0], amount.inputs[1])
	clear = nodes.new("ShaderNodeBsdfTransparent")
	join = nodes.new("ShaderNodeMixShader")
	links.new(amount.outputs[0], join.inputs[0])
	links.new(clear.outputs[0], join.inputs[1])
	links.new(emission.outputs[0], join.inputs[2])
	output = nodes.new("ShaderNodeOutputMaterial")
	links.new(join.outputs[0], output.inputs["Surface"])
	return material


# A round hollow thing like a bell: profile = (radius, z) from the
# top down, wall = thickness. As stacked cones, hollowed after
def bell(part, bone, at, profile, wall, tilt=(0, 0, 0), k=0.02):
	m = euler(*tilt)
	at = np.array(at, dtype=float)
	up = m @ np.array([0, 0, 1.0])
	for (r0, z0), (r1, z1) in zip(profile[:-1], profile[1:]):
		part.ops.append(Op(Disc(at + up * z0, at + up * z1, r0, r1), "add", bone, k, part.color))
	inner = [(max(0.01, r - wall), z - (wall if i == 0 else 0)) for i, (r, z) in enumerate(profile)]
	inner.append((inner[-1][0] + 0.01, inner[-1][1] - 0.1))
	for (r0, z0), (r1, z1) in zip(inner[:-1], inner[1:]):
		part.ops.append(Op(Disc(at + up * z0, at + up * z1, r0, r1), "cut", None, 0.0, part.color))


# A cone cut off flat at both ends
class Disc:
	def __init__(self, a, b, ra, rb):
		self.a, self.b, self.ra, self.rb = np.asarray(a, dtype=F), np.asarray(b, dtype=F), ra, rb
		self.size = (ra + rb) / 2

	def bounds(self):
		r = max(self.ra, self.rb)
		return np.minimum(self.a, self.b) - r, np.maximum(self.a, self.b) + r

	def dist(self, x, y, z):
		d = self.b - self.a
		length = float(np.linalg.norm(d))
		d = d / length
		px, py, pz = x - self.a[0], y - self.a[1], z - self.a[2]
		h = px * d[0] + py * d[1] + pz * d[2]
		r = np.sqrt(np.maximum(px * px + py * py + pz * pz - h * h, 0))
		slope = (self.rb - self.ra) / length
		side = (r - (self.ra + slope * h)) / math.sqrt(1 + slope * slope)
		return np.maximum(side, np.maximum(-h, h - length)).astype(F)
