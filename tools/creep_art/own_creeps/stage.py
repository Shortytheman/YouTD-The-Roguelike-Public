# Camera, light and sheet rendering for the creeps, in the view and
# sheet layout that import_creeps.gd can cut. Rendered with Cycles,
# which gives soft shadows in folds, light through wings and
# glowing parts.
#
#   blender --background --factory-startup --python stage.py -- <creature.blend> <mode> <out.png> [key=value ...]
#
# Modes:
#   still   one picture        size= yaw= action= frame= samples= ground=1 fill= elev= outline=1
#   yaws    8 directions in a row
#   sheet   rows walk toward / walk away / death, like the current sheets
#           keep=1: only the death row, in the size of the sheet
#           that is there, whose walk rows stay as they are
#           keep=size: all rows again, in the size of that sheet
#   strip   one action in one direction   action= yaw=

import json
import math
import os
import sys
import tempfile

import bpy
import numpy as np
from bpy_extras.object_utils import world_to_camera_view
from mathutils import Vector

FILL = 0.8
# How fast a creep moves over the map, in pixels at zoom 1:
# DEFAULT_MOVE_SPEED * WC3_DISTANCE_TO_PIXELS
GAME_SPEED = 222.0 * (256 / 2 ** 0.5) / 128
OUTLINE_WIDTH = 2.0
OUTLINE_COLOR = (0.05, 0.035, 0.03)


def setup(blend, size, samples):
	bpy.ops.wm.open_mainfile(filepath=blend)
	scene = bpy.context.scene
	root = bpy.data.objects.new("Turntable", None)
	scene.collection.objects.link(root)
	for obj in list(scene.objects):
		if obj.type in ("CAMERA", "LIGHT"):
			bpy.data.objects.remove(obj)
		elif obj.parent is None and obj != root:
			obj.parent = root
	scene.render.engine = "CYCLES"
	prefs = bpy.context.preferences.addons["cycles"].preferences
	try:
		prefs.compute_device_type = "OPTIX"
		prefs.get_devices()
		for device in prefs.devices:
			device.use = device.type == "OPTIX"
		scene.cycles.device = "GPU"
	except TypeError:
		pass
	scene.cycles.samples = samples
	scene.cycles.use_denoising = True
	scene.cycles.max_bounces = 5
	scene.render.use_persistent_data = True
	scene.render.resolution_x = scene.render.resolution_y = size
	scene.render.film_transparent = True
	scene.render.image_settings.file_format = "PNG"
	scene.render.image_settings.color_mode = "RGBA"
	scene.view_settings.view_transform = "Standard"
	scene.view_settings.look = "None"
	world = bpy.data.worlds.new("World")
	scene.world = world
	world.use_nodes = True
	background = next(n for n in world.node_tree.nodes if n.type == "BACKGROUND")
	background.inputs[0].default_value = (0.30, 0.33, 0.40, 1)
	background.inputs[1].default_value = 0.34
#	Key from the upper left like on the towers, a cool light from
#	behind on the right that draws the creep's edge
	_sun(scene, "Key", 4.8, (1.0, 0.93, 0.82), 12, (-0.75, 0.10, 1.05))
	_sun(scene, "Front", 0.75, (1.0, 0.85, 0.7), 40, (0.2, -1.0, 0.35))
	_sun(scene, "Rim", 3.0, (0.55, 0.72, 1.0), 10, (0.95, 0.75, 0.55))
	data = bpy.data.cameras.new("Camera")
	data.type = "ORTHO"
	camera = bpy.data.objects.new("Camera", data)
	scene.collection.objects.link(camera)
	scene.camera = camera
	return scene, root, camera


# side, depth and up: where the light comes from as seen on the
# screen (depth: away from the viewer)
def _sun(scene, name, energy, color, angle, source):
	data = bpy.data.lights.new(name, type="SUN")
	data.energy = energy
	data.color = color
	data.angle = math.radians(angle)
	light = bpy.data.objects.new(name, data)
	scene.collection.objects.link(light)
	right = Vector((1, 1, 0)).normalized()
	away = Vector((-1, 1, 0)).normalized()
	direction = right * source[0] + away * source[1] + Vector((0, 0, 1)) * source[2]
	light.rotation_euler = direction.to_track_quat("Z", "Y").to_euler()


def set_action(rig, name):
	action = bpy.data.actions[name]
	if rig.animation_data is None:
		rig.animation_data_create()
	rig.animation_data.action = action
	if len(action.slots) > 0 and rig.animation_data.action_slot is None:
		rig.animation_data.action_slot = action.slots[0]
	return action


def aim(camera, elevation=30.0):
	camera.rotation_euler = (math.radians(90 - elevation), 0, math.radians(45))
	bpy.context.view_layer.update()


def bounds(camera, meshes):
	q = camera.matrix_world.to_quaternion()
	right, up = np.array(q @ Vector((1, 0, 0))), np.array(q @ Vector((0, 1, 0)))
	depsgraph = bpy.context.evaluated_depsgraph_get()
	lo, hi = np.full(2, 1e9), np.full(2, -1e9)
	for mesh in meshes:
		evaluated = mesh.evaluated_get(depsgraph)
		data = evaluated.data
		p = np.empty(len(data.vertices) * 3, dtype=np.float32)
		data.vertices.foreach_get("co", p)
		p = p.reshape(-1, 3)[::5]
		m = np.array(evaluated.matrix_world)
		p = p @ m[:3, :3].T + m[:3, 3]
		uv = np.stack([p @ right, p @ up], axis=1)
		lo, hi = np.minimum(lo, uv.min(axis=0)), np.maximum(hi, uv.max(axis=0))
	return lo, hi


def place(camera, lo, hi):
	q = camera.matrix_world.to_quaternion()
	center = q @ Vector((1, 0, 0)) * float(lo[0] + hi[0]) / 2 + q @ Vector((0, 1, 0)) * float(lo[1] + hi[1]) / 2
	camera.location = center + q @ Vector((0, 0, 1)) * 50
	bpy.context.view_layer.update()


def shoot(scene, size):
	path = os.path.join(tempfile.gettempdir(), "own_creep_%d.png" % os.getpid())
	scene.render.filepath = path
	bpy.ops.render.render(write_still=True)
	image = bpy.data.images.load(path)
	pixels = np.array(image.pixels[:], dtype=np.float32).reshape(size, size, 4)
	bpy.data.images.remove(image)
	os.remove(path)
	return grade(pixels)


def _blur(a, radius):
	kernel = np.exp(-0.5 * (np.arange(-3 * radius, 3 * radius + 1) / radius) ** 2)
	kernel /= kernel.sum()
	for axis in (0, 1):
		a = np.apply_along_axis(lambda v: np.convolve(v, kernel, mode="same"), axis, a)
	return a


# Deeper darks, stronger color and crisper forms, like paint
def grade(pixels):
	size = pixels.shape[0]
	alpha = pixels[:, :, 3]
	color = pixels[:, :, :3]
	light = color @ np.array([0.3, 0.59, 0.11], dtype=np.float32)
	for radius, amount in ((max(1, round(size / 340)), 0.45), (max(2, round(size / 50)), 0.45)):
		area = _blur(light * alpha, radius) / np.maximum(_blur(alpha, radius), 1e-3)
		light = np.clip(light + (light - area) * amount, 0, 1)
	curved = np.clip(light, 0, 1)
	curved = curved * 0.45 + 0.55 * (curved * curved * (3 - 2 * curved))
	old = np.maximum(color @ np.array([0.3, 0.59, 0.11], dtype=np.float32), 1e-3)
	color = color * (curved / old)[:, :, None]
	color = curved[:, :, None] + (color - curved[:, :, None]) * 1.28
	out = pixels.copy()
	out[:, :, :3] = np.clip(color, 0, 1)
	return out


def outline(pixels, width):
	alpha = pixels[:, :, 3]
	grown = alpha.copy()
	for dy in range(-width, width + 1):
		for dx in range(-width, width + 1):
			if dx * dx + dy * dy <= width * width:
				grown = np.maximum(grown, np.roll(np.roll(alpha, dy, axis=0), dx, axis=1))
	a = alpha[:, :, None]
	out = np.zeros_like(pixels)
	out[:, :, :3] = pixels[:, :, :3] * a + np.array(OUTLINE_COLOR) * (1 - a)
	out[:, :, 3] = np.maximum(alpha, grown)
	return out


def save(pixels, path):
	h, w = pixels.shape[:2]
	image = bpy.data.images.new("out", w, h, alpha=True)
	image.pixels = pixels.ravel()
	image.filepath_raw = path
	image.file_format = "PNG"
	image.save()
	bpy.data.images.remove(image)
	print("SAVED", path)


def ground_plane(scene):
	bpy.ops.mesh.primitive_plane_add(size=60)
	plane = bpy.context.object
	material = bpy.data.materials.new("Ground")
	material.use_nodes = True
	tree = material.node_tree
	bsdf = next(n for n in tree.nodes if n.type == "BSDF_PRINCIPLED")
	noise = tree.nodes.new("ShaderNodeTexNoise")
	noise.inputs["Scale"].default_value = 60
	noise.inputs["Detail"].default_value = 8
	ramp = tree.nodes.new("ShaderNodeValToRGB")
	ramp.color_ramp.elements[0].color = (0.016, 0.013, 0.011, 1)
	ramp.color_ramp.elements[1].color = (0.075, 0.06, 0.05, 1)
	tree.links.new(noise.outputs[0], ramp.inputs[0])
	tree.links.new(ramp.outputs[0], bsdf.inputs["Base Color"])
	plane.data.materials.append(material)
	bsdf.inputs["Roughness"].default_value = 0.95
	bump = tree.nodes.new("ShaderNodeBump")
	bump.inputs["Strength"].default_value = 0.5
	bump.inputs["Distance"].default_value = 0.03
	tree.links.new(noise.outputs[0], bump.inputs["Height"])
	tree.links.new(bump.outputs[0], bsdf.inputs["Normal"])


def main():
	args = sys.argv[sys.argv.index("--") + 1:]
	blend, mode, out = args[:3]
	opt = dict(a.split("=", 1) for a in args[3:])
	size = int(opt.get("size", 512))
	samples = int(opt.get("samples", 48))
	columns = int(opt.get("columns", 8))
	scene, root, camera = setup(blend, size, samples)
#	Everything that glows goes out while the creep dies
	glows = [(n.inputs[1], n.inputs[1].default_value) for m in bpy.data.materials if m.node_tree for n in m.node_tree.nodes if n.name == "Glow"]
	rig = next(o for o in scene.objects if o.type == "ARMATURE")
	meshes = [o for o in scene.objects if o.type == "MESH"]
	info = json.loads(scene.get("creep_info", "{}"))
	aim(camera, float(opt.get("elev", 30)))

	def turn(yaw):
		root.rotation_euler = (0, 0, math.radians(yaw))

	if mode in ("still", "yaws"):
		if "action" in opt:
			set_action(rig, opt["action"])
		scene.frame_set(int(opt.get("frame", 1)))
		yaws = [float(opt.get("yaw", 90))] if mode == "still" else [0, 45, 90, 135, 180, 225, 270, 315]
		if opt.get("ground") == "1":
			ground_plane(scene)
			scene.render.film_transparent = False
		pictures = []
		for yaw in yaws:
			turn(yaw)
			bpy.context.view_layer.update()
			lo, hi = bounds(camera, meshes)
			camera.data.ortho_scale = float(max(hi - lo)) / float(opt.get("fill", 0.88))
			place(camera, lo, hi)
			picture = shoot(scene, size)
			if opt.get("outline") == "1":
				picture = outline(picture, max(1, round(size / 128)))
			pictures.append(picture)
		save(np.concatenate(pictures, axis=1), out)
		return

	if mode == "sheet":
		rows = [("Walk", 90.0), ("Walk", -90.0), ("Death", 90.0)]
	else:
		rows = [(opt["action"], float(opt.get("yaw", 90)))]
	boxes = []
	for name, yaw in rows:
		start, end = set_action(rig, name).frame_range
		turn(yaw)
		lo, hi = np.full(2, 1e9), np.full(2, -1e9)
		for t in np.linspace(start, end, 9):
			scene.frame_set(int(round(t)))
			a, b = bounds(camera, meshes)
			lo, hi = np.minimum(lo, a), np.maximum(hi, b)
		boxes.append((lo, hi))
#	Same zoom in every row, like import_creeps.gd expects
	zoom = max(float(max(hi - lo)) for lo, hi in boxes) / FILL
	sheet = np.zeros((len(rows) * size, columns * size, 4), dtype=np.float32)
	ground = []
	old = None
	if "keep" in opt:
		with open(os.path.splitext(out)[0] + ".json") as file:
			old = json.load(file)
		zoom = size / old["pixels_per_unit"]
	if opt.get("keep") == "size":
		old = None
	elif old is not None:
		image = bpy.data.images.load(out)
		sheet[:] = np.array(image.pixels[:], dtype=np.float32).reshape(sheet.shape)
		bpy.data.images.remove(image)
		sheet[:size] = 0
	camera.data.ortho_scale = zoom
	for r, (name, yaw) in enumerate(rows):
		if old is not None and name == "Walk":
			ground.append(old["ground"][r])
			continue
		start, end = set_action(rig, name).frame_range
		turn(yaw)
		place(camera, *boxes[r])
		g = world_to_camera_view(scene, camera, Vector((0, 0, 0)))
		ground.append([round(g.x * size, 1), round((1 - g.y) * size, 1)])
		for c in range(columns):
			t = c / (columns - 1) if name == "Death" else c / columns
			frame = start + (end - start) * t
			scene.frame_set(int(frame), subframe=frame - int(frame))
			for socket, value in glows:
				socket.default_value = value * (max(0.0, min(1.0, 1.15 - 1.25 * t)) if name == "Death" else 1.0)
			picture = outline(shoot(scene, size), max(1, round(OUTLINE_WIDTH * size / 512)))
			y = (len(rows) - 1 - r) * size
			sheet[y:y + size, c * size:(c + 1) * size] = picture
			print("FRAME", name, yaw, c, flush=True)
	save(sheet, out)
	info.update({"columns": columns, "frame_size": size, "ground": ground, "pixels_per_unit": round(size / zoom, 2), "rows": rows})
#	The step cycle takes as long as the creep needs to walk that
#	far in the game, at the size import_creeps.gd gives it, so its
#	feet don't slide
	if mode == "sheet":
		tall = 0
		for r in range(2):
			row = sheet[(2 - r) * size:(3 - r) * size, :, 3].max(axis=1) > 0.3
			tall = max(tall, np.nonzero(row)[0][-1] - np.nonzero(row)[0][0] + 5)
		units = tall / (size / zoom)
		game_pixels = info["height"] / units
		if info.get("cycle_distance"):
			info["walk_seconds"] = round(info["cycle_distance"] * game_pixels / GAME_SPEED, 3)
		info["shown_height"] = info["height"]
		for r in range(len(rows)):
			for c in range(columns):
				a = sheet[(len(rows) - 1 - r) * size:(len(rows) - r) * size, c * size:(c + 1) * size, 3]
				if max(a[0].max(), a[-1].max(), a[:, 0].max(), a[:, -1].max()) > 0.02:
					print("ERROR: cut off at the cell's edge", rows[r], c)
	if old is not None:
		info["walk_seconds"] = old["walk_seconds"]
	info["walk_fps"] = round(columns / info.get("walk_seconds", 1.0), 2)
	info["death_fps"] = round((columns - 1) / info.get("death_seconds", 1.4), 2)
	print("INFO", info)
	with open(os.path.splitext(out)[0] + ".json", "w") as file:
		json.dump(info, file)


main()
