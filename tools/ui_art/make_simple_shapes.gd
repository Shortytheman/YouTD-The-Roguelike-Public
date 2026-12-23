extends SceneTree


# Draws the simple shapes the game tints and animates
# (they replaced old images from assets/misc/):
# - ring_1..5: the frames of the pulsing dot (resources/misc/
#   pulsing_dot.tres), soft rings of different sizes
# - soft_dot: default projectile and blizzard shards
# - sparkle: the gold particle on auto-cast and fresh-item
#   buttons
# - debug_marker: debug sprites (camera origin, spell dummy)
#
# Run with the project, then import:
#   godot --headless --path <project> --script res://tools/ui_art/make_simple_shapes.gd
#   godot --headless --path <project> --import

const OUT_DIR: String = "res://art/ui/shapes"


func _initialize():
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))

#	Ring radius and width as a fraction of the image, like the
#	old frames: a wide soft ring, then thinner brighter ones
	var rings: Array = [[0.36, 0.1, 0.6], [0.3, 0.05, 1.0], [0.36, 0.07, 1.0], [0.33, 0.06, 0.6], [0.0, 0.14, 0.9]]
	for i in range(rings.size()):
		_save(_draw_ring(512, rings[i][0], rings[i][1], rings[i][2]), "ring_%d" % (i + 1))
	_save(_draw_ring(32, 0.0, 0.35, 1.0), "soft_dot")
	_save(_draw_ring(11, 0.0, 0.45, 1.0, Color(1.0, 0.92, 0.5)), "sparkle")
	_save(_draw_debug_marker(64), "debug_marker")

	quit()


# A soft ring: brightest at the radius, fading over the width.
# Radius 0 makes a soft dot.
func _draw_ring(size: int, radius: float, width: float, brightness: float, color: Color = Color.WHITE) -> Image:
	var image: Image = Image.create_empty(size, size, false, Image.FORMAT_RGBA8)
	var center: Vector2 = Vector2(size, size) / 2.0
	for y in range(size):
		for x in range(size):
			var distance: float = (Vector2(x, y) + Vector2(0.5, 0.5)).distance_to(center) / size
			var alpha: float = clampf(1.0 - absf(distance - radius) / width, 0.0, 1.0)
			alpha = smoothstep(0.0, 1.0, alpha) * brightness
			image.set_pixel(x, y, Color(color, alpha))

	return image


# A plain cross in a circle, only seen when debugging
func _draw_debug_marker(size: int) -> Image:
	var image: Image = _draw_ring(size, 0.42, 0.05, 1.0)
	for i in range(size):
		for offset in [-1, 0, 1]:
			var middle: int = size / 2 + offset
			image.set_pixel(i, middle, Color.WHITE)
			image.set_pixel(middle, i, Color.WHITE)

	return image


func _save(image: Image, shape_name: String):
	image.save_png(ProjectSettings.globalize_path(OUT_DIR.path_join(shape_name + ".png")))
	print("%s %s" % [shape_name, image.get_size()])
