# Renders the explosion and blood effects from scratch, no
# outside models or textures:
#   art/effects/explosion_frame1-8.png   fire and smoke
#   art/effects/blood_frame1-8.png       a burst of blood
#   art/effects/ichor_frame1-8.png       the same in green
#   art/effects/blood_pool1-3.png        pools under corpses
#
#   blender --background --factory-startup --python render_effects.py -- <out dir> [kind ...] [samples=64]

import math
import os
import random
import sys

import bpy
from mathutils import Vector

FRAMES = 8
SIZE = 256
# Camera angle over the ground, like the creeps
ELEVATION = 30.0
BLOOD = (0.17, 0.002, 0.003)
ICHOR = (0.10, 0.27, 0.012)


def lerp(a, b, t):
	return a + (b - a) * max(0.0, min(1.0, t))


def new_scene(width, height, view, samples, center=(0, 0, 0), sky=0.35):
	bpy.ops.wm.read_factory_settings(use_empty=True)
	scene = bpy.context.scene
	scene.world = bpy.data.worlds.new("World")
	scene.world.use_nodes = True
	background = scene.world.node_tree.nodes.get("Background") or scene.world.node_tree.nodes.new("ShaderNodeBackground")
	background.inputs[0].default_value = (0.75, 0.8, 0.9, 1)
	background.inputs[1].default_value = sky
	scene.render.engine = "CYCLES"
	try:
		prefs = bpy.context.preferences.addons["cycles"].preferences
		prefs.compute_device_type = "OPTIX"
		prefs.get_devices()
		for device in prefs.devices:
			device.use = device.type == "OPTIX"
		scene.cycles.device = "GPU"
	except (TypeError, KeyError):
		pass
	scene.cycles.samples = samples
	scene.cycles.use_denoising = True
	scene.cycles.max_bounces = 4
	scene.cycles.volume_bounces = 1
	scene.render.film_transparent = True
	scene.render.resolution_x = width
	scene.render.resolution_y = height
	scene.render.image_settings.file_format = "PNG"
	scene.render.image_settings.color_mode = "RGBA"
	scene.view_settings.view_transform = "Standard"

	camera = bpy.data.objects.new("Camera", bpy.data.cameras.new("Camera"))
	camera.data.type = "ORTHO"
	camera.data.ortho_scale = view
	angle = math.radians(ELEVATION)
	camera.location = Vector(center) + Vector((0, -math.cos(angle), math.sin(angle))) * 10
	camera.rotation_euler = (math.radians(90 - ELEVATION), 0, 0)
	scene.collection.objects.link(camera)
	scene.camera = camera

	sun = bpy.data.objects.new("Sun", bpy.data.lights.new("Sun", "SUN"))
	sun.data.energy = 4.0
	sun.data.angle = 0.15
	sun.rotation_euler = (math.radians(38), math.radians(-30), 0)
	scene.collection.objects.link(sun)
	return scene


def render(scene, path):
	scene.render.filepath = path
	bpy.ops.render.render(write_still=True)


# --- Explosion: a cloud of noise that burns out from the inside

def explosion(out_dir, samples):
	for frame in range(FRAMES):
		t = frame / (FRAMES - 1)
		scene = new_scene(SIZE, SIZE, 2.45, samples, (0, 0, 0.1))
		radius = lerp(0.45, 0.98, 1 - (1 - t) ** 2.6)
		heat = max(0.0, 1.0 - t * 1.35)
		erosion = max(0.0, t - 0.35) * 1.25

		bpy.ops.mesh.primitive_cube_add(size=2.9)
		cube = bpy.context.object
		material = bpy.data.materials.new("Fire")
		material.use_nodes = True
		tree = material.node_tree
		tree.nodes.clear()

		def node(kind, **inputs):
			made = tree.nodes.new(kind)
			for name, value in inputs.items():
				made.inputs[int(name[1:])].default_value = value
			return made

		def math_node(operation, a, b=0.0, clamp=False):
			made = tree.nodes.new("ShaderNodeMath")
			made.operation = operation
			made.use_clamp = clamp
			for i, value in enumerate((a, b)):
				if isinstance(value, (int, float)):
					made.inputs[i].default_value = value
				else:
					tree.links.new(value, made.inputs[i])
			return made.outputs[0]

		def noise(scale, detail, w):
			made = tree.nodes.new("ShaderNodeTexNoise")
			made.noise_dimensions = "4D"
			made.inputs["Scale"].default_value = scale
			made.inputs["Detail"].default_value = detail
			made.inputs["Roughness"].default_value = 0.6
			made.inputs["W"].default_value = w
			tree.links.new(moved.outputs[0], made.inputs["Vector"])
			return made.outputs[0]

		coordinates = tree.nodes.new("ShaderNodeTexCoord")
		moved = tree.nodes.new("ShaderNodeVectorMath")
		moved.operation = "SUBTRACT"
		moved.inputs[1].default_value = (0, 0, lerp(-0.1, 0.25, t))
		tree.links.new(coordinates.outputs["Object"], moved.inputs[0])
		length = tree.nodes.new("ShaderNodeVectorMath")
		length.operation = "LENGTH"
		tree.links.new(moved.outputs[0], length.inputs[0])
		distance = length.outputs["Value"]

		big = math_node("SUBTRACT", noise(1.9, 6.0, 3.0 + t * 0.5), 0.5)
		field = math_node("ADD", math_node("SUBTRACT", radius * 0.86, distance), math_node("MULTIPLY", big, 1.5))
		holes = math_node("MULTIPLY", math_node("SUBTRACT", noise(3.2, 5.0, 9.0 + t), 0.72 - erosion * 0.62), 3.0 * erosion)
		field = math_node("SUBTRACT", field, math_node("MAXIMUM", holes, 0.0))
		density = math_node("MULTIPLY", math_node("MULTIPLY", field, 9.0, True), lerp(34.0, 1.6, t ** 0.7))

		flame = math_node("ADD", math_node("MULTIPLY", field, 1.5), math_node("MULTIPLY", math_node("SUBTRACT", noise(3.6, 5.0, 20.0 + t), 0.5), 1.9))
		flame = math_node("ADD", flame, lerp(-0.75, 0.42, heat), True)
		ramp = tree.nodes.new("ShaderNodeValToRGB")
		stops = [(0.0, (0.0, 0.0, 0.0)), (0.22, (0.3, 0.018, 0.002)), (0.45, (1.0, 0.13, 0.008)), (0.7, (1.0, 0.42, 0.05)), (1.0, (1.0, 0.85, 0.45))]
		ramp.color_ramp.elements[0].color = (*stops[0][1], 1)
		ramp.color_ramp.elements[1].position = 1.0
		ramp.color_ramp.elements[1].color = (*stops[-1][1], 1)
		for position, color in stops[1:-1]:
			ramp.color_ramp.elements.new(position).color = (*color, 1)
		tree.links.new(flame, ramp.inputs[0])

		volume = tree.nodes.new("ShaderNodeVolumePrincipled")
		volume.inputs["Color"].default_value = (0.3, 0.27, 0.25, 1)
		tree.links.new(density, volume.inputs["Density"])
		tree.links.new(ramp.outputs[0], volume.inputs["Emission Color"])
		tree.links.new(math_node("MULTIPLY", density, 1.25), volume.inputs["Emission Strength"])
		output = tree.nodes.new("ShaderNodeOutputMaterial")
		tree.links.new(volume.outputs[0], output.inputs["Volume"])
		cube.data.materials.append(material)

#		Embers fly out faster than the cloud
		rng = random.Random(5)
		ember = bpy.data.materials.new("Ember")
		ember.use_nodes = True
		shader = ember.node_tree.nodes["Principled BSDF"]
		shader.inputs["Base Color"].default_value = (0, 0, 0, 1)
		shader.inputs["Emission Color"].default_value = (1, 0.35, 0.05, 1)
		shader.inputs["Emission Strength"].default_value = 3.5 * max(0.25, 1 - t)
		for i in range(34):
			direction = Vector((rng.gauss(0, 1), rng.gauss(0, 1), rng.gauss(0.35, 1))).normalized()
			speed = rng.uniform(0.75, 1.3)
			reach = speed * (1 - (1 - t) ** 2.2) + 0.12
			position = direction * reach + Vector((0, 0, -0.35 * t * t))
			size = rng.uniform(0.012, 0.028) * (1 - t) ** 0.6
			if size < 0.003:
				continue
			bpy.ops.mesh.primitive_uv_sphere_add(segments=8, ring_count=6, radius=size, location=position)
			spark = bpy.context.object
			spark.scale = (1, 1, 1 + 2.5 * (1 - t))
			spark.rotation_euler = direction.to_track_quat("Z", "Y").to_euler()
			spark.data.materials.append(ember)
		render(scene, os.path.join(out_dir, "explosion_frame%d.png" % (frame + 1)))


# --- Blood: drops thrown up that fall and lie flat

def liquid(color, name="Liquid"):
	material = bpy.data.materials.new(name)
	material.use_nodes = True
	shader = material.node_tree.nodes["Principled BSDF"]
	shader.inputs["Base Color"].default_value = (*color, 1)
	shader.inputs["Roughness"].default_value = 0.3
	shader.inputs["Specular IOR Level"].default_value = 0.3
	shader.inputs["Subsurface Weight"].default_value = 0.0
	return material


def add_drop(ball, position, size, flat=1.0):
	element = ball.elements.new(type="ELLIPSOID")
	element.co = position
	element.radius = size * 2.0
	element.size_x = element.size_y = 1.0
	element.size_z = flat
	element.stiffness = 2.0


def burst(out_dir, samples, name, color):
	rng = random.Random(11)

	def fly(lift, speed):
		angle = rng.uniform(0, math.tau)
		return Vector((math.cos(angle) * math.cos(lift), math.sin(angle) * math.cos(lift), math.sin(lift))) * speed

#	Jets: long thin streaks that break up, and a mist of small
#	drops between them
	jets = [(fly(rng.uniform(0.15, 1.35), rng.uniform(1.3, 2.9)), rng.uniform(0.02, 0.045), rng.uniform(0.05, 0.13)) for i in range(30)]
	mist = [(fly(rng.uniform(0.0, 1.5), rng.uniform(0.5, 3.2)), 0.007 + 0.021 * rng.random() ** 3) for i in range(230)]

	def place(velocity, moment):
#		Slows down in the air and falls
		return velocity * (moment - 0.42 * moment * moment) + Vector((0, 0, 0.32 - 2.3 * moment * moment))

	for frame in range(FRAMES):
		t = (frame + 0.7) / FRAMES
		time = t * 0.95
		scene = new_scene(SIZE, SIZE, 2.7, samples, (0, 0, 0.45), 0.12)
		ball = bpy.data.metaballs.new("Blood")
		ball.resolution = 0.03
		ball.render_resolution = 0.009
		ball.threshold = 0.25
		blob = bpy.data.objects.new("Blood", ball)
		scene.collection.objects.link(blob)
		ball.materials.append(liquid(color))
		fade = lerp(1.0, 0.45, (t - 0.5) * 2)
		for velocity, size, length in jets:
			for step in range(12):
				along = step / 11
				moment = time - length * along
				if moment <= 0.0:
					continue
				position = place(velocity, moment)
#				Breaks up into drops over time
				knot = 0.62 + 0.38 * math.cos(step * 2.1 + velocity.x * 9)
				radius = size * (1 - 0.72 * along) * lerp(1.0, knot, t * 2.2)
				if position.z > 0:
					add_drop(ball, position, radius)
				elif step in (0, 4, 8):
					add_drop(ball, Vector((position.x, position.y, 0)), radius * 1.25 * fade, 0.22)
		for velocity, size in mist:
			position = place(velocity, time)
			if position.z > 0:
				add_drop(ball, position, size)
			else:
				add_drop(ball, Vector((position.x, position.y, 0)), size * 1.2 * fade, 0.25)
		render(scene, os.path.join(out_dir, "%s_frame%d.png" % (name, frame + 1)))


def pools(out_dir, samples):
	for variant in range(3):
		rng = random.Random(30 + variant * 7)
		scene = new_scene(256, 128, 2.45, samples, (0, 0, 0), 0.1)
		ball = bpy.data.metaballs.new("Pool")
		ball.resolution = 0.04
		ball.render_resolution = 0.014
		ball.threshold = 0.3
		blob = bpy.data.objects.new("Pool", ball)
		scene.collection.objects.link(blob)
		ball.materials.append(liquid(tuple(c * 0.5 for c in BLOOD)))
#		Runs out in a few uneven tongues, with loose drops around
		tongues = [(rng.uniform(0, math.tau), rng.uniform(0.45, 0.95)) for i in range(11)]
		for i in range(26):
			angle = rng.uniform(0, math.tau)
			distance = 0.4 * math.sqrt(rng.random())
			add_drop(ball, Vector((math.cos(angle) * distance, math.sin(angle) * distance, 0)), rng.uniform(0.06, 0.13), 0.13)
		for angle, reach in tongues:
			for step in range(7):
				along = 0.25 + (reach - 0.25) * step / 6
				bend = angle + 0.35 * math.sin(step * 0.8 + angle)
				add_drop(ball, Vector((math.cos(bend) * along, math.sin(bend) * along, 0)), 0.085 * (1 - step * 0.1) * rng.uniform(0.8, 1.15), 0.13)
		for i in range(60):
			angle = rng.choice(tongues)[0] + rng.gauss(0, 0.35)
			distance = rng.uniform(0.72, 1.08)
			add_drop(ball, Vector((math.cos(angle) * distance, math.sin(angle) * distance, 0)), 0.008 + 0.03 * rng.random() ** 2, 0.2)
		render(scene, os.path.join(out_dir, "blood_pool%d.png" % (variant + 1)))


def main():
	arguments = sys.argv[sys.argv.index("--") + 1:]
	out_dir = os.path.abspath(arguments[0])
	samples = 64
	kinds = []
	for argument in arguments[1:]:
		if argument.startswith("samples="):
			samples = int(argument[8:])
		else:
			kinds.append(argument)
	kinds = kinds or ["explosion", "blood", "ichor", "pool"]
	if "explosion" in kinds:
		explosion(out_dir, samples)
	if "blood" in kinds:
		burst(out_dir, samples, "blood", BLOOD)
	if "ichor" in kinds:
		burst(out_dir, samples, "ichor", ICHOR)
	if "pool" in kinds:
		pools(out_dir, samples)


main()
