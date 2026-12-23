extends SceneTree


# Prepares the map textures from art/map/textures/ (see
# docs/map_texture_prompts.md) for the map painter:
# - scales them to TEXTURE_SIZE
# - makes them tile without seams: the image is blended with a
#   copy shifted by half its size, through a soft mask that
#   hides the seams of each in the middle of the other
# - evens out brightness differences across the image, so no
#   big light or dark patches repeat visibly
# - applies a brightness factor per texture (BRIGHTNESS)
#
# Saves them to art/map/painted/<name>.png, which the map shader
# uses. Run from outside the project:
#   godot --headless --script <project>/tools/map_art/prepare_map_textures.gd -- <project folder>
# Then import (godot --headless --path <project> --import).

const TEXTURE_SIZE: int = 1024
const NAMES: Array[String] = ["plateau", "plateau_worn", "road", "wall", "wall_top", "wilds"]
# Brightness factor per texture, 1 is unchanged
const BRIGHTNESS: Dictionary = {
	"wilds": 1.25,
}
# How much large-scale brightness differences are evened out,
# 0 is not at all, 1 completely
const EVEN_OUT: float = 0.5
# Highlights above this brightness are softened, so bright specks
# don't stand out when the texture repeats
const HIGHLIGHT_START: float = 0.45


func _initialize():
	var project_dir: String = OS.get_cmdline_user_args()[0]
	var source_dir: String = project_dir.path_join("art/map/textures")
	var out_dir: String = project_dir.path_join("art/map/painted")
	DirAccess.make_dir_recursive_absolute(out_dir)

	for name in NAMES:
		var path: String = _find(source_dir, name)
		if path.is_empty():
			print("MISSING %s" % name)
			continue
		var image: Image = Image.load_from_file(path)
		image.convert(Image.FORMAT_RGB8)
		image.resize(TEXTURE_SIZE, TEXTURE_SIZE, Image.INTERPOLATE_LANCZOS)
		_even_out(image)
		_soften_highlights(image)
		image = _make_tileable(image)
		var brightness: float = BRIGHTNESS.get(name, 1.0)
		if brightness != 1.0:
			_scale_brightness(image, brightness)
		image.save_png(out_dir.path_join(name + ".png"))
		print("Prepared %s" % name)

	quit()


func _find(dir: String, name: String) -> String:
	for extension in ["png", "jpg", "jpeg", "webp"]:
		var path: String = dir.path_join(name + "." + extension)
		if FileAccess.file_exists(path):
			return path

	return ""


# Divides out a very blurred copy, so slow brightness changes
# across the image (lighter on one side) don't repeat as a
# visible pattern when tiled
func _even_out(image: Image):
	var blurred: Image = image.duplicate()
	blurred.resize(8, 8, Image.INTERPOLATE_BILINEAR)
	blurred.resize(image.get_width(), image.get_height(), Image.INTERPOLATE_BILINEAR)
	var average: Color = _average(image)
	for y in range(image.get_height()):
		for x in range(image.get_width()):
			var c: Color = image.get_pixel(x, y)
			var b: Color = blurred.get_pixel(x, y)
			var corrected: Color = Color(
				c.r * average.r / maxf(0.02, b.r),
				c.g * average.g / maxf(0.02, b.g),
				c.b * average.b / maxf(0.02, b.b))
			image.set_pixel(x, y, c.lerp(corrected, EVEN_OUT).clamp())


func _average(image: Image) -> Color:
	var small: Image = image.duplicate()
	small.resize(1, 1, Image.INTERPOLATE_BILINEAR)

	return small.get_pixel(0, 0)


# Blends the image with a copy shifted by half its size. The
# mask is 1 in the middle and 0 at the borders, so the shifted
# copy (whose seams are in the middle) is used near the
# borders, where the original has its seams.
func _make_tileable(image: Image) -> Image:
	var size: int = image.get_width()
	var half: int = size / 2
	var result: Image = Image.create(size, size, false, Image.FORMAT_RGB8)
	for y in range(size):
		for x in range(size):
			var mx: float = 1.0 - absf(x - half) / float(half)
			var my: float = 1.0 - absf(y - half) / float(half)
			var mask: float = smoothstep(0.0, 0.6, minf(mx, my))
			var original: Color = image.get_pixel(x, y)
			var shifted: Color = image.get_pixel((x + half) % size, (y + half) % size)
			result.set_pixel(x, y, shifted.lerp(original, mask))

	return result


func _scale_brightness(image: Image, factor: float):
	for y in range(image.get_height()):
		for x in range(image.get_width()):
			image.set_pixel(x, y, (image.get_pixel(x, y) * factor).clamp())


# Compresses brightness above HIGHLIGHT_START, keeping hue
func _soften_highlights(image: Image):
	for y in range(image.get_height()):
		for x in range(image.get_width()):
			var c: Color = image.get_pixel(x, y)
			var brightness: float = c.get_luminance()
			if brightness <= HIGHLIGHT_START:
				continue
			var softened: float = HIGHLIGHT_START + (brightness - HIGHLIGHT_START) * 0.35
			image.set_pixel(x, y, (c * (softened / brightness)).clamp())
