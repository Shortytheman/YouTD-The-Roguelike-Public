extends SceneTree


# Imports the title art from art/title/ (see
# docs/title_art_prompts.md). Each picture can be a .png or a
# .jpg, the newer one is used.
# - title_logo and icon: removes the magenta background, saves
#   title_logo_keyed.png and icon_keyed.png
# - title_background.jpg: saved as title_background.png, which
#   the title screen uses
# - splash.png: the logo with empty space around it, for the
#   boot splash. Godot stretches the splash to fill the window,
#   the empty space keeps the logo at SPLASH_LOGO_SIZE of it.
# - icon.ico: Windows icon in several sizes, for the window
#   and the exported .exe
#
# Run from outside the project:
#   godot --headless --script <project>/tools/tower_art/import_title_art.gd -- <project folder>

const TowerArt = preload("tower_art.gd")

const ICO_SIZES: Array[int] = [256, 128, 64, 48, 32, 16]
# Groups of pixels smaller than this part of the biggest group
# are specks, see _remove_specks()
const SPECK_RATIO: float = 0.002
const SPLASH_LOGO_SIZE: float = 0.8


func _initialize():
	var title_dir: String = OS.get_cmdline_user_args()[0].path_join("art/title")

	for name in ["title_logo", "icon"]:
		var source: String = _get_source(title_dir, name)
		if source.is_empty():
			print("SKIPPED %s: not found" % name)
			continue
		var image: Image = Image.load_from_file(source)
		image.convert(Image.FORMAT_RGBA8)
		image = TowerArt.remove_magenta(image, false)
		image = _trim_faint(image)
		image.save_png(title_dir.path_join(name + "_keyed.png"))
		print("Saved %s_keyed.png %s" % [name, image.get_size()])

		if name == "icon":
			_save_ico(_make_square(image), title_dir.path_join("icon.ico"))
		else:
			_save_splash(image, title_dir.path_join("splash.png"))

	var background_jpg: String = title_dir.path_join("title_background.jpg")
	var background_png: String = title_dir.path_join("title_background.png")
	if _get_source(title_dir, "title_background") == background_jpg:
		var background: Image = Image.load_from_file(background_jpg)
		background.save_png(background_png)
		print("Saved title_background.png %s" % background.get_size())

	quit()


# The newer of name.png and name.jpg, or "" if there's none
func _get_source(dir: String, name: String) -> String:
	var source: String = ""
	var source_time: int = -1
	for extension in ["png", "jpg"]:
		var path: String = dir.path_join("%s.%s" % [name, extension])
		if FileAccess.file_exists(path) && FileAccess.get_modified_time(path) > source_time:
			source = path
			source_time = FileAccess.get_modified_time(path)

	return source


# The logo centered on a transparent image, so that it takes
# SPLASH_LOGO_SIZE of the width and height
func _save_splash(logo: Image, path: String):
	var size: Vector2i = Vector2i((Vector2(logo.get_size()) / SPLASH_LOGO_SIZE).round())
	var splash: Image = Image.create(size.x, size.y, false, Image.FORMAT_RGBA8)
	splash.fill(Color(0, 0, 0, 0))
	splash.blit_rect(logo, Rect2i(Vector2i.ZERO, logo.get_size()), (size - logo.get_size()) / 2)
	splash.save_png(path)
	print("Saved splash.png %s" % splash.get_size())


# Centers the image on a transparent square, so it isn't
# stretched in the icon
func _make_square(image: Image) -> Image:
	var side: int = maxi(image.get_width(), image.get_height())
	var square: Image = Image.create(side, side, false, Image.FORMAT_RGBA8)
	square.fill(Color(0, 0, 0, 0))
	square.blit_rect(image, Rect2i(Vector2i.ZERO, image.get_size()), (Vector2i(side, side) - image.get_size()) / 2)

	return square


# Writes an .ico file with PNG images (supported since
# Windows Vista)
func _save_ico(image: Image, path: String):
	var pngs: Array[PackedByteArray] = []
	for size in ICO_SIZES:
		var resized: Image = image.duplicate()
		resized.resize(size, size, Image.INTERPOLATE_LANCZOS)
		pngs.append(resized.save_png_to_buffer())

	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	file.store_16(0)
	file.store_16(1)
	file.store_16(ICO_SIZES.size())

	var data_offset: int = 6 + 16 * ICO_SIZES.size()
	for i in range(ICO_SIZES.size()):
		var size: int = ICO_SIZES[i]
#		NOTE: 0 means 256 in the ico header
		file.store_8(size % 256)
		file.store_8(size % 256)
		file.store_8(0)
		file.store_8(0)
		file.store_16(1)
		file.store_16(32)
		file.store_32(pngs[i].size())
		file.store_32(data_offset)
		data_offset += pngs[i].size()

	for png in pngs:
		file.store_buffer(png)

	print("Saved icon.ico (%s)" % ", ".join(ICO_SIZES.map(func(s): return str(s))))


# Removes nearly invisible pixels (JPG noise in the
# background) and small specks apart from the picture, like the
# image generator's watermark in a corner, then trims the image
# to what's left. Trimming to the picture alone keeps it
# centered where the game centers the image.
func _trim_faint(image: Image) -> Image:
	for y in range(image.get_height()):
		for x in range(image.get_width()):
			if image.get_pixel(x, y).a < 0.1:
				image.set_pixel(x, y, Color(0, 0, 0, 0))

	_remove_specks(image)

	return image.get_region(image.get_used_rect())


# Clears groups of touching pixels which are much smaller than
# the biggest group. Separate parts of the picture, like a row
# of gems, are big enough to stay.
func _remove_specks(image: Image):
	var width: int = image.get_width()
	var height: int = image.get_height()
	var group_of: PackedInt32Array = PackedInt32Array()
	group_of.resize(width * height)
	group_of.fill(-1)
	var group_pixels: Array[PackedInt32Array] = []

	for start in range(width * height):
		if group_of[start] != -1 || image.get_pixel(start % width, start / width).a == 0:
			continue

		var group: int = group_pixels.size()
		var pixels: PackedInt32Array = PackedInt32Array()
		var stack: PackedInt32Array = PackedInt32Array([start])
		group_of[start] = group
		while !stack.is_empty():
			var i: int = stack[stack.size() - 1]
			stack.resize(stack.size() - 1)
			pixels.append(i)
			var x: int = i % width
			var y: int = i / width
			for next in [i - 1 if x > 0 else -1, i + 1 if x < width - 1 else -1, i - width if y > 0 else -1, i + width if y < height - 1 else -1]:
				if next != -1 && group_of[next] == -1 && image.get_pixel(next % width, next / width).a > 0:
					group_of[next] = group
					stack.append(next)
		group_pixels.append(pixels)

	var biggest: int = 0
	for pixels in group_pixels:
		biggest = maxi(biggest, pixels.size())

	var removed: int = 0
	for pixels in group_pixels:
		if pixels.size() >= biggest * SPECK_RATIO:
			continue
		for i in pixels:
			image.set_pixel(i % width, i / width, Color(0, 0, 0, 0))
		removed += 1
	if removed > 0:
		print("Removed %d specks" % removed)
