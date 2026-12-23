extends SceneTree


# Imports the single images from art/effects/singles/ (see
# "Single images" in docs/effect_prompts.md) into their effect
# scenes:
# - removes the magenta background, crops and saves
#   art/effects/<name>.png
# - rewrites the scene to show it, as big on screen as the old
#   image (the game scales some of them further, like the
#   growing egg and the small witch doctor wards)
#
# Run with the project, then import, then run again (the
# scenes need the imported images):
#   godot --headless --path <project> --script res://tools/effect_art/import_singles.gd
#   godot --headless --path <project> --import

# Image -> scene, size of the longest side on screen and where
# the image sits: "ground" = bottom on the effect's position,
# otherwise this offset is kept
const SINGLES: Dictionary = {
	"egg": {"scene": "barrel", "size": 100, "anchor": "ground"},
	"target_arrow": {"scene": "target_arrow", "size": 90, "anchor": Vector2(0, -100)},
	"witch_doctor_ward": {"scene": "witch_doctor_ward", "size": 256, "anchor": "ground"},
}
# Images are stored this much bigger than shown, so they stay
# sharp when zoomed in
const STORE_SCALE: float = 1.5

var _project_dir: String


func _initialize():
	_project_dir = ProjectSettings.globalize_path("res://")
	for single in SINGLES:
		var source: String = _find_image(single)
		if source.is_empty():
			print("MISSING %s" % single)
			continue

		var image: Image = Image.load_from_file(source)
		image.convert(Image.FORMAT_RGBA8)
		_remove_magenta(image)
		image = image.get_region(_get_drawn_rect(image))
		var size: float = SINGLES[single]["size"] * STORE_SCALE
		var s: float = size / maxi(image.get_width(), image.get_height())
		image.resize(maxi(1, roundi(image.get_width() * s)), maxi(1, roundi(image.get_height() * s)), Image.INTERPOLATE_LANCZOS)
		image.save_png(_project_dir.path_join("art/effects/%s.png" % single))
		print("%s: %s" % [single, image.get_size()])

		var texture_path: String = "res://art/effects/%s.png" % single
		if !ResourceLoader.exists(texture_path):
			print("  import the project, then run again to update the scene")
			continue
		_rewrite_scene(single, texture_path, image.get_size())

	quit()


func _find_image(single: String) -> String:
	for extension in ["png", "jpg", "jpeg", "webp"]:
		var path: String = _project_dir.path_join("art/effects/singles/%s.%s" % [single, extension])
		if FileAccess.file_exists(path):
			return path

	return ""


# Removes the magenta background, also from the soft edges
# where the image's colors are mixed with it
func _remove_magenta(image: Image):
	var data: PackedByteArray = image.get_data()
	for i in range(image.get_width() * image.get_height()):
		var r: float = data[i * 4] / 255.0
		var g: float = data[i * 4 + 1] / 255.0
		var b: float = data[i * 4 + 2] / 255.0
		var magenta: float = minf(r, b) - g
		var a: float = clampf((0.55 - magenta) / 0.3, 0.0, 1.0)
		if a <= 0.0:
			data[i * 4 + 3] = 0
			continue
		if a < 1.0:
			r = clampf((r - (1.0 - a)) / a, 0.0, 1.0)
			b = clampf((b - (1.0 - a)) / a, 0.0, 1.0)
			g = clampf(g / a, 0.0, 1.0)
		data[i * 4] = int(r * 255)
		data[i * 4 + 1] = int(g * 255)
		data[i * 4 + 2] = int(b * 255)
		data[i * 4 + 3] = int(a * 255)
	image.set_data(image.get_width(), image.get_height(), false, Image.FORMAT_RGBA8, data)


# The area that's drawn on, ignoring faint background noise
func _get_drawn_rect(image: Image) -> Rect2i:
	var rect: Rect2i = Rect2i()
	var found: bool = false
	for y in range(image.get_height()):
		for x in range(image.get_width()):
			if image.get_pixel(x, y).a > 0.3:
				if !found:
					rect = Rect2i(x, y, 1, 1)
					found = true
				else:
					rect = rect.expand(Vector2i(x, y)).expand(Vector2i(x + 1, y + 1))

	return rect.grow(4).intersection(Rect2i(Vector2i.ZERO, image.get_size()))


func _rewrite_scene(single: String, texture_path: String, image_size: Vector2i):
	var config: Dictionary = SINGLES[single]
	var scene_path: String = "res://src/effects/%s.tscn" % config["scene"]
#	NOTE: frames, scale and offset are set fully each run, so
#	it works on the current scene
	var current: PackedScene = ResourceLoader.load(scene_path, "PackedScene", ResourceLoader.CACHE_MODE_IGNORE)
	var sprite: AnimatedSprite2D = current.instantiate()
	var frames: SpriteFrames = SpriteFrames.new()
	frames.add_frame(&"default", load(texture_path))
	sprite.sprite_frames = frames
	sprite.scale = Vector2.ONE / STORE_SCALE
	if config["anchor"] is Vector2:
		sprite.offset = config["anchor"] * STORE_SCALE
	else:
		sprite.offset = Vector2(0, -image_size.y / 2.0)

	var packed: PackedScene = PackedScene.new()
	packed.pack(sprite)
	var uid: int = ResourceLoader.get_resource_uid(scene_path)
	ResourceSaver.save(packed, scene_path)
	if uid != ResourceUID.INVALID_ID:
		ResourceSaver.set_uid(scene_path, uid)
	sprite.free()
	print("  rewrote %s" % scene_path)
