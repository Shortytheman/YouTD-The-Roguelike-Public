extends SceneTree


# Imports the effect sheets from art/effects/sheets/ (see
# docs/effect_prompts.md) and puts the new art into the game's
# effect scenes:
# - cuts every row (an effect type) into 4 frames, removes the
#   magenta background and saves art/effects/<type>_frameN.png
# - rewrites every effect scene in src/effects/ (mapped in
#   tools/effect_art/effects.json) to show its type's frames,
#   keeping its color, its size on screen and how long it plays
# - draws art/effects/review/effects.png to check the cut-outs
#
# The old effects' size, speed and offsets are in
# tools/effect_art/effect_originals.json.
#
# Run with the project (it loads the effect scenes):
#   godot --headless --path <project> --script res://tools/effect_art/import_effects.gd
# Then import (godot --headless --path <project> --import).

const FRAMES: int = 4
const PADDING: int = 10
# Longest side of the saved frames
const FRAME_SIZE: int = 256
# Looping effects play their 4 frames in this many seconds at
# least, so they don't flicker
const MIN_LOOP_DURATION: float = 0.6
# How far from an even grid line (part of a row) rows can end
const ROW_EDGE_SEARCH: float = 0.2
# Size of all effects compared to the old ones. The new
# frames are cropped tight, the old ones had lots of empty
# space, so at the same frame size the new effects look
# much bigger.
const EFFECT_SIZE_SCALE: float = 0.5
# Size of the lightning beam frames, see _make_beam_frames()
const BEAM_SIZE: Vector2i = Vector2i(256, 48)

var _project_dir: String
var _originals: Dictionary = {}


func _initialize():
	_project_dir = ProjectSettings.globalize_path("res://")
	_originals = JSON.parse_string(FileAccess.get_file_as_string("res://tools/effect_art/effect_originals.json"))
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tools/effect_art/effects.json"))
	var manifest: Array = JSON.parse_string(FileAccess.get_file_as_string("res://tools/effect_art/effect_sheets.json"))

	var frame_sizes: Dictionary = {}
	for sheet in manifest:
		var path: String = _find_sheet(sheet["file"])
		if path.is_empty():
			print("MISSING %s" % sheet["file"])
			continue
		var image: Image = Image.load_from_file(path)
		image.convert(Image.FORMAT_RGBA8)
		_remove_magenta_grey(image)
		var types: Array = sheet["types"]
		var cell: Vector2 = Vector2(image.get_width() / float(FRAMES), image.get_height() / float(types.size()))
		var row_edges: Array[int] = _find_row_edges(image, types.size())
		for row in range(types.size()):
			frame_sizes[types[row]] = _save_frames(image, row, cell, types[row], row_edges)
		print("%s: %d effect types" % [sheet["file"], types.size()])

	if frame_sizes.has("lightning_strike"):
		_make_beam_frames()
	_draw_review(frame_sizes.keys())

	var count: int = 0
	for effect_name in data["effects"]:
		var type: String = data["effects"][effect_name]
		if !frame_sizes.has(type):
			continue
		if _rewrite_effect(effect_name, type, frame_sizes[type]):
			count += 1
	print("Rewrote %d effect scenes" % count)
	quit()


func _find_sheet(file_name: String) -> String:
	for extension in ["png", "jpg", "jpeg", "webp"]:
		var path: String = _project_dir.path_join("art/effects/sheets/%s.%s" % [file_name.get_basename(), extension])
		if FileAccess.file_exists(path):
			return path

	return ""


# Effects are drawn in grey and white, so every pixel is a grey
# mixed with the magenta background (1, 0, 1). For a grey v at
# opacity a: green = a * v and red = blue = a * v + 1 - a, so
# a = 1 - (red + blue) / 2 + green, and v = green / a.
func _remove_magenta_grey(image: Image):
	var data: PackedByteArray = image.get_data()
	for i in range(image.get_width() * image.get_height()):
		var r: float = data[i * 4] / 255.0
		var g: float = data[i * 4 + 1] / 255.0
		var b: float = data[i * 4 + 2] / 255.0
		var a: float = clampf(1.0 - (r + b) / 2.0 + g, 0.0, 1.0)
#		NOTE: JPG noise in the background
		a = clampf((a - 0.04) / 0.96, 0.0, 1.0)
		var v: float = clampf(g / a, 0.0, 1.0) if a > 0.01 else 0.0
		var v8: int = int(v * 255)
		data[i * 4] = v8
		data[i * 4 + 1] = v8
		data[i * 4 + 2] = v8
		data[i * 4 + 3] = int(a * 255)
	image.set_data(image.get_width(), image.get_height(), false, Image.FORMAT_RGBA8, data)


# Saves the 4 frames of one row, cropped to the area all 4 use
# together (so the effect doesn't jump), and returns their size
func _save_frames(image: Image, row: int, cell: Vector2, type: String, row_edges: Array[int]) -> Vector2i:
	var frames: Array[Image] = []
	var union: Rect2i = Rect2i()
	cell.y = row_edges[row + 1] - row_edges[row]
	for column in range(FRAMES):
		var rect: Rect2i = Rect2i(Vector2i(int(column * cell.x), row_edges[row]), Vector2i(int(cell.x), int(cell.y)))
		var frame: Image = image.get_region(rect)
		frames.append(frame)
		var used: Rect2i = frame.get_used_rect()
		if used.size != Vector2i.ZERO:
			union = used if union.size == Vector2i.ZERO else union.merge(used)

#	NOTE: centered on the cell's middle, so the effect stays
#	centered on its unit like the old ones
	var center: Vector2i = Vector2i(int(cell.x), int(cell.y)) / 2
	var half: Vector2i = Vector2i(maxi(center.x - union.position.x, union.end.x - center.x), maxi(center.y - union.position.y, union.end.y - center.y)) + Vector2i(PADDING, PADDING)
	var crop: Rect2i = Rect2i(center - half, half * 2).intersection(Rect2i(Vector2i.ZERO, frames[0].get_size()))

	var size: Vector2i = Vector2i.ZERO
	for column in range(FRAMES):
		var frame: Image = frames[column].get_region(crop)
		var s: float = minf(1.0, FRAME_SIZE / float(maxi(frame.get_width(), frame.get_height())))
		frame.resize(maxi(1, roundi(frame.get_width() * s)), maxi(1, roundi(frame.get_height() * s)), Image.INTERPOLATE_LANCZOS)
		frame.save_png(_project_dir.path_join("art/effects/%s_frame%d.png" % [type, column + 1]))
		size = frame.get_size()

	return size


# Swaps the frames of an effect scene for the new ones, keeping
# the old effect's color, size on screen, offset and duration.
# What the old effects were like (frame size, scale, offset,
# speed) is kept in tools/effect_art/effect_originals.json, so
# this always works from the old values, not from an earlier
# run's.
func _rewrite_effect(effect_name: String, type: String, new_size: Vector2i) -> bool:
	var scene_path: String = "res://src/effects/%s.tscn" % effect_name
	if !_originals.has(effect_name):
		print("SKIPPED %s: not in effect_originals.json" % effect_name)
		return false
	var original: Dictionary = _originals[effect_name]

	var scene: PackedScene = ResourceLoader.load(scene_path, "PackedScene", ResourceLoader.CACHE_MODE_IGNORE)
	if scene == null:
		print("SKIPPED %s: couldn't load" % effect_name)
		return false
	var root: Node = scene.instantiate()
	var sprite: AnimatedSprite2D = root.get_node_or_null(NodePath(original["sprite"])) as AnimatedSprite2D
	if sprite == null:
		root.free()
		return false

	var animation: StringName = StringName(original["animation"])
	var old_size: Vector2 = Vector2(original["old_size"][0], original["old_size"][1])
	var loops: bool = original["loop"]
	var duration: float = original["frame_count"] / maxf(0.1, original["speed"])
	if loops:
		duration = maxf(duration, MIN_LOOP_DURATION)

	var new_frames: SpriteFrames = SpriteFrames.new()
	new_frames.remove_animation(&"default")
	new_frames.add_animation(animation)
	new_frames.set_animation_loop(animation, loops)
	new_frames.set_animation_speed(animation, FRAMES / duration)
	for i in range(FRAMES):
		new_frames.add_frame(animation, load("res://art/effects/%s_frame%d.png" % [type, i + 1]))
	sprite.sprite_frames = new_frames

#	Same frame size on screen as the old frames, times
#	EFFECT_SIZE_SCALE. The offset stays the same on screen.
	var ratio: float = maxf(old_size.x, old_size.y) / float(maxi(new_size.x, new_size.y)) * EFFECT_SIZE_SCALE
	sprite.scale = Vector2(original["scale"][0], original["scale"][1]) * ratio
	sprite.offset = Vector2(original["offset"][0], original["offset"][1]) / ratio

	var packed: PackedScene = PackedScene.new()
	packed.pack(root)
	var uid: int = ResourceLoader.get_resource_uid(scene_path)
	ResourceSaver.save(packed, scene_path)
	if uid != ResourceUID.INVALID_ID:
		ResourceSaver.set_uid(scene_path, uid)
	root.free()

	return true



# The lightning beam between two units (src/sprites/
# lightning_animation.tscn) is the lightning strike turned on
# its side, stretched between the units by InterpolatedSprite
func _make_beam_frames():
	for i in range(FRAMES):
		var frame: Image = Image.load_from_file(_project_dir.path_join("art/effects/lightning_strike_frame%d.png" % (i + 1)))
		frame.rotate_90(CLOCKWISE)
		frame.resize(BEAM_SIZE.x, BEAM_SIZE.y, Image.INTERPOLATE_LANCZOS)
		frame.save_png(_project_dir.path_join("art/effects/lightning_beam_frame%d.png" % (i + 1)))


func _draw_review(types: Array):
	var review_dir: String = _project_dir.path_join("art/effects/review")
	DirAccess.make_dir_recursive_absolute(review_dir)
	if !FileAccess.file_exists(review_dir.path_join(".gdignore")):
		FileAccess.open(review_dir.path_join(".gdignore"), FileAccess.WRITE).store_string("")
	var cell: int = 150
	var out: Image = Image.create(cell * FRAMES, cell * types.size(), false, Image.FORMAT_RGBA8)
	out.fill(Color(0.18, 0.2, 0.25))
	var tints: Array[Color] = [Color(0.6, 1.0, 0.4), Color(1.0, 0.6, 0.3), Color(0.5, 0.8, 1.0), Color(0.9, 0.6, 1.0)]
	for row in range(types.size()):
		for column in range(FRAMES):
			var frame: Image = Image.load_from_file(_project_dir.path_join("art/effects/%s_frame%d.png" % [types[row], column + 1]))
			var s: float = (cell - 6) / float(maxi(frame.get_width(), frame.get_height()))
			frame.resize(maxi(1, int(frame.get_width() * s)), maxi(1, int(frame.get_height() * s)))
#			Tinted like in the game
			var tint: Color = tints[row % tints.size()]
			for y in range(frame.get_height()):
				for x in range(frame.get_width()):
					frame.set_pixel(x, y, frame.get_pixel(x, y) * tint)
			out.blend_rect(frame, Rect2i(Vector2i.ZERO, frame.get_size()), Vector2i(column * cell + (cell - frame.get_width()) / 2, row * cell + (cell - frame.get_height()) / 2))
	out.save_png(review_dir.path_join("effects.png"))


# Where rows end: near each even grid line, the line with the
# least effect on it (image generators don't draw an exact
# grid, and effects reach close to the cell edges)
func _find_row_edges(image: Image, rows: int) -> Array[int]:
	var h: int = image.get_height()
	var w: int = image.get_width()
	var row_height: float = h / float(rows)
	var edges: Array[int] = [0]
	for k in range(1, rows):
		var guess: int = int(row_height * k)
		var search: int = int(row_height * ROW_EDGE_SEARCH)
		var best: int = guess
		var best_sum: float = INF
		for y in range(maxi(1, guess - search), mini(h - 1, guess + search)):
			var sum: float = 0.0
			for x in range(0, w, 3):
				sum += image.get_pixel(x, y).a
#			NOTE: ties go to the line closest to the grid line
			sum += absf(y - guess) * 0.01
			if sum < best_sum:
				best_sum = sum
				best = y
		edges.append(best)
	edges.append(h)

	return edges
