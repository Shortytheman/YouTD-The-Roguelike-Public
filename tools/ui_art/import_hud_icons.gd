extends SceneTree


# Makes the top bar icons from single pictures on magenta in
# art/hud/ (end of docs/remaining_art_prompts.txt):
# - resource_lives.jpg -> resource_lives.png, the portal lives
#   icon
# - menu_towers.jpg -> menu_towers.png, the Towers menu button
# The background and anything faint around the picture (like
# ghost text) is removed, then the picture is centered in a
# square icon.
#
# Run with the project, then import:
#   godot --headless --path <project> --script res://tools/ui_art/import_hud_icons.gd
#   godot --headless --path <project> --import


const HUD_DIR: String = "art/hud"
const ICON_SIZE: int = 128
# Icon name -> empty space around the picture, in pixels of
# the final icon. The Towers icon sits in a round button, so it
# needs more room to stay clear of the faded edge.
const ICON_PADDING: Dictionary = {
	"resource_lives": 4,
	"menu_towers": 8,
}
# Pixels at least this solid count as the picture, fainter
# ones outside of it are cut off
const SOLID_ALPHA: float = 0.9
# Icons whose pockets of magenta closed in by the outline are
# removed too. Not the portal: its purple swirl would go.
const CLEAR_POCKETS: Array[String] = ["menu_towers"]


func _initialize():
	for icon_name in ICON_PADDING:
		var source_path: String = ProjectSettings.globalize_path("res://%s/%s.jpg" % [HUD_DIR, icon_name])
		var image: Image = Image.load_from_file(source_path)
		if image == null:
			push_error("Missing %s" % source_path)
			continue
		image.convert(Image.FORMAT_RGBA8)
		_remove_magenta(image, CLEAR_POCKETS.has(icon_name))
		image = image.get_region(_get_solid_rect(image))
		var icon: Image = _fit_to_icon(image, ICON_PADDING[icon_name])
		var out_path: String = ProjectSettings.globalize_path("res://%s/%s.png" % [HUD_DIR, icon_name])
		icon.save_png(out_path)
		print("Saved %s" % out_path)

	quit()


# Removes the magenta background, also from the soft edges
# where the image's colors are mixed with it. Only the magenta
# connected to the image's border is removed, so purple inside
# the picture (like the portal's swirl) stays.
func _remove_magenta(image: Image, clear_pockets: bool):
	var width: int = image.get_width()
	var height: int = image.get_height()
	var data: PackedByteArray = image.get_data()

#	Flood fill from the border through pixels which are at
#	least partly magenta. With clear_pockets, also from pure
#	magenta pixels closed in by the outline, like inside a flag.
	var is_background: PackedByteArray = PackedByteArray()
	is_background.resize(width * height)
	var stack: PackedInt32Array = PackedInt32Array()
	for x in range(width):
		stack.append(x)
		stack.append((height - 1) * width + x)
	for y in range(height):
		stack.append(y * width)
		stack.append(y * width + width - 1)
	if clear_pockets:
		for i in range(width * height):
			if _get_magenta_alpha(data, i) <= 0.0:
				stack.append(i)
	while !stack.is_empty():
		var i: int = stack[stack.size() - 1]
		stack.resize(stack.size() - 1)
		if is_background[i] == 1 || _get_magenta_alpha(data, i) >= 1.0:
			continue
		is_background[i] = 1
		var x: int = i % width
		var y: int = i / width
		if x > 0: stack.append(i - 1)
		if x < width - 1: stack.append(i + 1)
		if y > 0: stack.append(i - width)
		if y < height - 1: stack.append(i + width)

	for i in range(width * height):
		if is_background[i] == 0:
			continue
		var r: float = data[i * 4] / 255.0
		var g: float = data[i * 4 + 1] / 255.0
		var b: float = data[i * 4 + 2] / 255.0
		var a: float = _get_magenta_alpha(data, i)
#		Cleared to black, so scaling doesn't bleed magenta
#		into the edges
		if a <= 0.0:
			data[i * 4] = 0
			data[i * 4 + 1] = 0
			data[i * 4 + 2] = 0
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
	image.set_data(width, height, false, Image.FORMAT_RGBA8, data)


# How much of the pixel is picture rather than magenta: 0 for
# pure magenta, 1 for no magenta
func _get_magenta_alpha(data: PackedByteArray, i: int) -> float:
	var r: float = data[i * 4] / 255.0
	var g: float = data[i * 4 + 1] / 255.0
	var b: float = data[i * 4 + 2] / 255.0
	var magenta: float = minf(r, b) - g

	return clampf((0.55 - magenta) / 0.3, 0.0, 1.0)


# The box around the solid pixels, grown a little to keep the
# soft edge
func _get_solid_rect(image: Image) -> Rect2i:
	var min_pos: Vector2i = image.get_size()
	var max_pos: Vector2i = Vector2i(-1, -1)
	for y in range(image.get_height()):
		for x in range(image.get_width()):
			if image.get_pixel(x, y).a >= SOLID_ALPHA:
				min_pos = min_pos.min(Vector2i(x, y))
				max_pos = max_pos.max(Vector2i(x, y))
	var rect: Rect2i = Rect2i(min_pos, max_pos - min_pos + Vector2i.ONE).grow(3)

	return rect.intersection(Rect2i(Vector2i.ZERO, image.get_size()))


# The picture scaled to fit inside the icon with the padding,
# centered, keeping its shape
func _fit_to_icon(picture: Image, padding: int) -> Image:
	var space: float = ICON_SIZE - padding * 2
	var s: float = minf(space / picture.get_width(), space / picture.get_height())
	var size: Vector2i = Vector2i(maxi(1, roundi(picture.get_width() * s)), maxi(1, roundi(picture.get_height() * s)))
	var scaled: Image = picture.duplicate()
	scaled.resize(size.x, size.y, Image.INTERPOLATE_LANCZOS)
	var icon: Image = Image.create_empty(ICON_SIZE, ICON_SIZE, false, Image.FORMAT_RGBA8)
	icon.blit_rect(scaled, Rect2i(Vector2i.ZERO, size), (Vector2i(ICON_SIZE, ICON_SIZE) - size) / 2)

	return icon
