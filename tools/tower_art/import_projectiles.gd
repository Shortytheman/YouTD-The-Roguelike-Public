extends SceneTree


# Imports the attack objects (projectiles) from the sheets in
# art/projectiles/sheets/ (see docs/projectile_prompts.md):
# - finds the background color (usually magenta, sometimes a
#   dark purple) and removes it and any drawn grid lines
# - cuts out every object, in reading order, named using
#   tools/tower_art/projectile_sheets.json
# - saves art/projectiles/<tower>.png, or for animated objects
#   <tower>_frame1.png to _frame4.png
# - writes a visual scene for every tower in
#   src/projectiles/projectile_visuals/towers/<tower>.tscn,
#   which towers use for their attacks
# - draws all objects to art/projectiles/review/ to check them
#
# Run from outside the project:
#   godot --headless --script <project>/tools/tower_art/import_projectiles.gd -- <project folder> [sheet names]
# Then let Godot import the new images (godot --headless --path <project> --import).

const TowerArt = preload("tower_art.gd")

# Longest side of the saved images, in pixels
const IMAGE_SIZE: int = 160
# Mask scale and how far apart (mask pixels) parts of one
# object can be, see _find_objects()
const MASK_SCALE: int = 3
const JOIN_DISTANCE: int = 3
# Parts smaller than this part of a typical object are
# sparkles, attached to the nearest object
const MIN_RELATIVE_AREA: float = 0.12
const PADDING: int = 8
# Pixels left out at the sides of each cell when cutting by grid,
# so drawn grid lines and the neighbour's edge aren't included
const GRID_CELL_INSET: int = 4
# Drawn grid lines: at most this wide, covering at least this
# part of the image
const GRID_LINE_MAX_WIDTH: int = 8
const GRID_LINE_COVER: float = 0.8
# How much the colors along a grid line may differ
const GRID_LINE_COLOR_RANGE: float = 0.15
const ANIMATION_FRAMES: int = 4
# Unique towers' objects are shown this much bigger
const UNIQUE_SIZE_SCALE: float = 1.3
# How close a pixel must be to a second background color to
# count as that background
const SECOND_BACKGROUND_DISTANCE: float = 0.12

const VISUAL_SCRIPT: String = "res://src/projectiles/projectile_visuals/tower_projectile_visual.gd"

var _project_dir: String
var _kinds: Dictionary = {}
# From projectile_fixes.json: {"skip": {sheet file: [object
# numbers]}} for objects the image generator drew too many,
# "split" for objects drawn touching, "grid" for sheets cut
# cell by cell
var _fixes: Dictionary = {}
# Splits of the sheet being imported, see _import_still()
var _current_splits: Array = []
# [columns, rows] of the sheet being imported when it's cut by
# its grid, see _find_objects_in_grid()
var _current_grid: Array = []
# Family slug -> rarity, from data/tower_properties.csv
var _rarities: Dictionary = {}


func _initialize():
	var args: PackedStringArray = OS.get_cmdline_user_args()
	_project_dir = args[0]
	var only_sheets: PackedStringArray = args.slice(1)
	var sheet_dir: String = _project_dir.path_join("art/projectiles/sheets")
	var out_dir: String = _project_dir.path_join("art/projectiles")
	var scene_dir: String = _project_dir.path_join("src/projectiles/projectile_visuals/towers")
	DirAccess.make_dir_recursive_absolute(scene_dir)

	var projectiles: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(_project_dir.path_join("tools/tower_art/projectiles.json")))
	for slug in projectiles:
		_kinds[slug] = projectiles[slug]["kind"]
	_load_rarities()
	var manifest: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(_project_dir.path_join("tools/tower_art/projectile_sheets.json")))
	var fixes_path: String = _project_dir.path_join("tools/tower_art/projectile_fixes.json")
	if FileAccess.file_exists(fixes_path):
		_fixes = JSON.parse_string(FileAccess.get_file_as_string(fixes_path))

	var review_list: Array = []
#	Tower attack objects, and the objects of tower and item
#	abilities (named "<behavior file>__<projectile name>")
	var ability_projectiles: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(_project_dir.path_join("tools/tower_art/ability_projectiles.json")))
	for key in ability_projectiles:
		_kinds[key.replace(":", "__")] = ability_projectiles[key]["kind"]
	var ability_manifest: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(_project_dir.path_join("tools/tower_art/ability_projectile_sheets.json")))
	var ability_scene_dir: String = _project_dir.path_join("src/projectiles/projectile_visuals/abilities")
	DirAccess.make_dir_recursive_absolute(ability_scene_dir)

	var sheet_list: Array = []
	for entry in [[manifest, scene_dir], [ability_manifest, ability_scene_dir]]:
		for sheet in entry[0]["still"]:
			sheet_list.append([sheet, false, entry[1]])
		for sheet in entry[0]["animated"]:
			sheet_list.append([sheet, true, entry[1]])
	for entry in sheet_list:
		var sheet: Dictionary = entry[0]
		var is_animated: bool = entry[1]
		var sheet_scene_dir: String = entry[2]
		if !only_sheets.is_empty() && !only_sheets.has(sheet["file"]) && !only_sheets.has(sheet["file"].get_basename()):
			continue
		var path: String = _find_sheet_file(sheet_dir, sheet["file"])
		if path.is_empty():
			print("MISSING %s" % sheet["file"])
			continue

		var image: Image = Image.load_from_file(path)
		image.convert(Image.FORMAT_RGBA8)
		var background_list: Array[Color] = TowerArt.get_background_colors(image)
		if !is_animated:
			_add_cell_colors(image, sheet["towers"].size() + _fixes.get("skip", {}).get(sheet["file"], []).size(), background_list)
		var background: Color = background_list[0] if !background_list.is_empty() else Color(1, 0, 1)
#		Magenta-like backgrounds (lighter or darker shades) become
#		pure magenta, which remove_magenta() handles best
		if TowerArt.is_magenta(background):
			_replace_color(image, background, Color(1, 0, 1))
			background = Color(1, 0, 1)
#		A second background (and pure magenta grid lines or empty
#		cells on a purple sheet) becomes the main one
		for other in background_list.slice(1):
			_replace_color(image, other, background)
		if !TowerArt.is_magenta(background):
			_replace_color(image, Color(1, 0, 1), background)
		var line_count: int = _remove_grid_lines(image, background)
		var keyed: Image
		if TowerArt.is_magenta(background):
			keyed = TowerArt.remove_magenta(image, false, sheet["file"].get_slice("_", 0))
		else:
			keyed = TowerArt.remove_background(image, background)
		var notes: String = ""
		if !TowerArt.is_magenta(background):
			notes += ", background %s" % background.to_html(false)
		if line_count > 0:
			notes += ", removed %d grid lines" % line_count

		var towers: Array = sheet["towers"]
		if is_animated:
			_import_animated(keyed, towers, out_dir)
			print("%s: %d animated objects%s" % [sheet["file"], towers.size(), notes])
		else:
			_current_splits = _fixes.get("split", {}).get(sheet["file"], [])
			_current_grid = _fixes.get("grid", {}).get(sheet["file"], [])
			var found: int = _import_still(keyed, towers, out_dir, _fixes.get("skip", {}).get(sheet["file"], []))
			if found != towers.size():
				_draw_boxes(keyed, out_dir.path_join("review/%s_boxes.png" % sheet["file"].get_basename()))
			var warning: String = "" if found == towers.size() else " WARNING: found %d objects, expected %d, check the review image" % [found, towers.size()]
			print("%s: %d objects%s%s" % [sheet["file"], mini(found, towers.size()), notes, warning])

		for slug in towers:
			_write_visual_scene(sheet_scene_dir, slug, out_dir)
			review_list.append(slug)

	_draw_review(out_dir, review_list)
	quit()


# Cuts out the objects of a still sheet in reading order and
# returns how many were found
func _import_still(keyed: Image, towers: Array, out_dir: String, skip: Array = []) -> int:
	var expected: int = towers.size() + skip.size() - _current_splits.size()
	var boxes: Array
	if _current_grid.is_empty():
		boxes = _find_objects_matching(keyed, expected)
		boxes = _sort_reading_order(boxes)
	else:
		boxes = _find_objects_in_grid(keyed, int(_current_grid[0]), int(_current_grid[1]))
#	Objects drawn touching each other, see projectile_fixes.json:
#	{"split": {sheet: [[object number, where (0-1 of its width)]]}}
	var split_list: Array = _current_splits.duplicate()
	split_list.sort_custom(func(a, b): return a[0] > b[0])
	for split in split_list:
		var index: int = int(split[0]) - 1
		if index < 0 || index >= boxes.size():
			continue
		var box: Rect2i = boxes[index]
		var left_width: int = int(box.size.x * float(split[1]))
		boxes[index] = Rect2i(box.position, Vector2i(left_width, box.size.y))
		boxes.insert(index + 1, Rect2i(box.position + Vector2i(left_width, 0), Vector2i(box.size.x - left_width, box.size.y)))
#	Objects the image generator drew too many, see
#	projectile_fixes.json (numbers start at 1)
	var skip_numbers: Array = skip.map(func(n): return int(n))
	skip_numbers.sort()
	skip_numbers.reverse()
	for number in skip_numbers:
		if number >= 1 && number <= boxes.size():
			boxes.remove_at(number - 1)
	for i in range(mini(boxes.size(), towers.size())):
		var region: Rect2i = boxes[i].grow(PADDING).intersection(Rect2i(Vector2i.ZERO, keyed.get_size()))
		var object: Image = keyed.get_region(region)
		object = object.get_region(object.get_used_rect())
		_save_scaled(object, out_dir.path_join("%s.png" % towers[i]))

	return boxes.size()


# One object per grid cell, in reading order, for sheets where
# objects touch their cell edges (a beam, a smoke trail) and
# finding them by their shape merges or shifts them, see
# projectile_fixes.json: {"grid": {sheet: [columns, rows]}}.
# Empty cells are left out.
func _find_objects_in_grid(image: Image, columns: int, rows: int) -> Array:
	var boxes: Array = []
	var cell: Vector2 = Vector2(image.get_width() / float(columns), image.get_height() / float(rows))
	for row in range(rows):
		for column in range(columns):
			var rect: Rect2i = Rect2i(Vector2i(int(column * cell.x), int(row * cell.y)), Vector2i(int(cell.x), int(cell.y))).grow(-GRID_CELL_INSET)
			var used: Rect2i = image.get_region(rect).get_used_rect()
			if used.get_area() < cell.x * cell.y * 0.01:
				continue
			boxes.append(Rect2i(rect.position + used.position, used.size))

	return boxes


# Finds objects, trying other join distances if the default
# doesn't give the expected number (glows touching each other
# merge objects, a gap in a lightning bolt splits one)
func _find_objects_matching(image: Image, expected: int) -> Array:
	var boxes: Array = _find_objects(image, JOIN_DISTANCE)
	if boxes.size() == expected:
		return boxes
	for join_distance in [2, 4, 1, 5, 6, 0]:
		var other: Array = _find_objects(image, join_distance)
		if other.size() == expected:
			return other

	return boxes


# Animated sheets: one row per object, 4 frames. Frames keep
# their position inside their grid cell (the generator was
# asked to keep it the same), cropped to what all 4 frames use
# together, so the object doesn't jitter.
func _import_animated(keyed: Image, towers: Array, out_dir: String):
	var cell: Vector2 = Vector2(keyed.get_width() / float(ANIMATION_FRAMES), keyed.get_height() / float(towers.size()))
	for row in range(towers.size()):
		var cells: Array[Image] = []
		var union: Rect2i = Rect2i()
		for column in range(ANIMATION_FRAMES):
			var rect: Rect2i = Rect2i(Vector2i(int(column * cell.x), int(row * cell.y)), Vector2i(int(cell.x), int(cell.y)))
			var frame: Image = keyed.get_region(rect)
			cells.append(frame)
			var used: Rect2i = frame.get_used_rect()
			if used.size != Vector2i.ZERO:
				union = used if union.size == Vector2i.ZERO else union.merge(used)

		union = union.grow(PADDING).intersection(Rect2i(Vector2i.ZERO, cells[0].get_size()))
		for column in range(ANIMATION_FRAMES):
			var frame: Image = cells[column].get_region(union)
			_save_scaled(frame, out_dir.path_join("%s_frame%d.png" % [towers[row], column + 1]))


func _save_scaled(image: Image, path: String):
	var longest: int = maxi(image.get_width(), image.get_height())
	if longest > IMAGE_SIZE:
		var s: float = IMAGE_SIZE / float(longest)
		image.resize(maxi(1, roundi(image.get_width() * s)), maxi(1, roundi(image.get_height() * s)), Image.INTERPOLATE_LANCZOS)
	image.save_png(path)


# Bounding boxes of the objects on a keyed sheet. Small parts
# (sparkles, lightning branches) are added to the nearest big
# part instead of being objects of their own.
func _find_objects(image: Image, join_distance: int = JOIN_DISTANCE) -> Array:
	var mask_w: int = image.get_width() / MASK_SCALE
	var mask_h: int = image.get_height() / MASK_SCALE
	var mask: PackedByteArray = PackedByteArray()
	mask.resize(mask_w * mask_h)
	for y in range(mask_h):
		for x in range(mask_w):
			mask[y * mask_w + x] = 1 if image.get_pixel(x * MASK_SCALE + 1, y * MASK_SCALE + 1).a > 0.25 else 0

	var grown: PackedByteArray = mask.duplicate()
	for y in range(mask_h):
		for x in range(mask_w):
			if mask[y * mask_w + x] == 0:
				continue
			for dy in range(-join_distance, join_distance + 1):
				for dx in range(-join_distance, join_distance + 1):
					var nx: int = x + dx
					var ny: int = y + dy
					if nx >= 0 && ny >= 0 && nx < mask_w && ny < mask_h:
						grown[ny * mask_w + nx] = 1

	var label: PackedInt32Array = PackedInt32Array()
	label.resize(mask_w * mask_h)
	label.fill(-1)
	var regions: Array = []
	for start in range(mask_w * mask_h):
		if grown[start] == 0 || label[start] != -1:
			continue
		var stack: PackedInt32Array = PackedInt32Array([start])
		label[start] = regions.size()
		var min_p: Vector2i = Vector2i(mask_w, mask_h)
		var max_p: Vector2i = Vector2i(-1, -1)
		var area: int = 0
		while !stack.is_empty():
			var index: int = stack[stack.size() - 1]
			stack.resize(stack.size() - 1)
			var p: Vector2i = Vector2i(index % mask_w, index / mask_w)
			if mask[index] == 1:
				area += 1
				min_p = min_p.min(p)
				max_p = max_p.max(p)
			for offset in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var n: Vector2i = p + offset
				if n.x < 0 || n.y < 0 || n.x >= mask_w || n.y >= mask_h:
					continue
				var n_index: int = n.y * mask_w + n.x
				if grown[n_index] == 1 && label[n_index] == -1:
					label[n_index] = regions.size()
					stack.append(n_index)
		if area > 0:
			regions.append({"area": area, "rect": Rect2i(min_p * MASK_SCALE, (max_p - min_p + Vector2i.ONE) * MASK_SCALE)})

	if regions.is_empty():
		return []

	var areas: Array = regions.map(func(r): return r["area"])
	areas.sort()
	var typical: int = areas[areas.size() / 2]
#	Thin straight lines are leftovers of drawn grid lines
	regions = regions.filter(func(r): return !_is_line(r["rect"]))
	var big: Array = regions.filter(func(r): return r["area"] >= typical * MIN_RELATIVE_AREA)
	var small: Array = regions.filter(func(r): return r["area"] < typical * MIN_RELATIVE_AREA)
	var boxes: Array = big.map(func(r): return r["rect"])
	for part in small:
		var nearest: int = 0
		var nearest_distance: float = INF
		for i in range(boxes.size()):
			var distance: float = Vector2(boxes[i].get_center()).distance_to(Vector2(part["rect"].get_center()))
			if distance < nearest_distance:
				nearest_distance = distance
				nearest = i
#		NOTE: only close sparkles, a far away speck is noise
		if nearest_distance < image.get_width() / 10.0:
			boxes[nearest] = boxes[nearest].merge(part["rect"])

	return boxes


# Row by row, left to right
func _sort_reading_order(boxes: Array) -> Array:
	var by_y: Array = boxes.duplicate()
	by_y.sort_custom(func(a, b): return a.get_center().y < b.get_center().y)
	var heights: Array = boxes.map(func(b): return b.size.y)
	heights.sort()
	var typical_height: float = heights[heights.size() / 2] if !heights.is_empty() else 1.0

	var rows: Array = []
	for box in by_y:
		if rows.is_empty() || box.get_center().y - rows.back()[0].get_center().y > typical_height * 0.7:
			rows.append([box])
		else:
			rows.back().append(box)

	var result: Array = []
	for row in rows:
		row.sort_custom(func(a, b): return a.get_center().x < b.get_center().x)
		result.append_array(row)

	return result


# Thin rows or columns where nearly every pixel differs from
# the background are drawn grid lines (any color). They're
# painted with the background color.
func _remove_grid_lines(image: Image, background: Color) -> int:
	var w: int = image.get_width()
	var h: int = image.get_height()
	var removed: int = 0
	for horizontal in [true, false]:
		var line_count: int = h if horizontal else w
		var line_length: int = w if horizontal else h
		var covered: PackedFloat32Array = PackedFloat32Array()
		covered.resize(line_count)
		for line in range(line_count):
#			NOTE: a grid line is one even color all along. A row
#			through a row of wide objects (dragons with spread
#			wings) also differs from the background nearly
#			everywhere, but in many colors.
			var line_colors: Array[Color] = []
			for along in range(0, line_length, 2):
				var c: Color = image.get_pixel(along, line) if horizontal else image.get_pixel(line, along)
				if _color_distance(c, background) > 0.08:
					line_colors.append(c)
			var even_count: int = 0
			if !line_colors.is_empty():
				var median: Color = line_colors[line_colors.size() / 2]
				for c in line_colors:
					if _color_distance(c, median) < GRID_LINE_COLOR_RANGE:
						even_count += 1
			covered[line] = even_count / ceilf(line_length / 2.0)

		var line: int = 0
		while line < line_count:
			if covered[line] < GRID_LINE_COVER:
				line += 1
				continue
			var end: int = line
			while end + 1 < line_count && covered[end + 1] >= GRID_LINE_COVER:
				end += 1
			if end - line + 1 <= GRID_LINE_MAX_WIDTH:
				for l in range(maxi(0, line - 2), mini(line_count, end + 3)):
					for along in range(line_length):
						if horizontal:
							image.set_pixel(along, l, background)
						else:
							image.set_pixel(l, along, background)
				removed += 1
			line = end + 1

	return removed


func _color_distance(a: Color, b: Color) -> float:
	return maxf(absf(a.r - b.r), maxf(absf(a.g - b.g), absf(a.b - b.b)))


func _find_sheet_file(sheet_dir: String, file_name: String) -> String:
	for extension in ["png", "jpg", "jpeg", "webp"]:
		var path: String = sheet_dir.path_join(file_name.get_basename() + "." + extension)
		if FileAccess.file_exists(path):
			return path

	return ""


# Visual scene of a tower's attack object, see
# TowerProjectileVisual
func _write_visual_scene(scene_dir: String, slug: String, out_dir: String):
	var frame_paths: Array = []
	if FileAccess.file_exists(out_dir.path_join("%s_frame1.png" % slug)):
		for i in range(ANIMATION_FRAMES):
			frame_paths.append("res://art/projectiles/%s_frame%d.png" % [slug, i + 1])
	else:
		frame_paths.append("res://art/projectiles/%s.png" % slug)

	var text: String = ""
	text += "[gd_scene load_steps=%d format=3]\n\n" % (frame_paths.size() + 2)
	text += "[ext_resource type=\"Script\" path=\"%s\" id=\"1_script\"]\n" % VISUAL_SCRIPT
	for i in range(frame_paths.size()):
		text += "[ext_resource type=\"Texture2D\" path=\"%s\" id=\"frame_%d\"]\n" % [frame_paths[i], i]
	text += "\n[node name=\"TowerProjectileVisual\" type=\"Node2D\"]\n"
	text += "script = ExtResource(\"1_script\")\n"
	text += "kind = \"%s\"\n" % _kinds.get(slug, "point")
	if _rarities.get(slug.get_slice("__", 0), "") == "unique":
		text += "size_scale = %s\n" % UNIQUE_SIZE_SCALE
	var frame_refs: Array = []
	for i in range(frame_paths.size()):
		frame_refs.append("ExtResource(\"frame_%d\")" % i)
	text += "frames = Array[Texture2D]([%s])\n" % ", ".join(frame_refs)

	FileAccess.open(scene_dir.path_join(slug + ".tscn"), FileAccess.WRITE).store_string(text)


# All imported objects on a game-like background, with their
# name order, to check the cut-outs
func _draw_review(out_dir: String, slugs: Array):
	if slugs.is_empty():
		return
	var review_dir: String = out_dir.path_join("review")
	DirAccess.make_dir_recursive_absolute(review_dir)
	if !FileAccess.file_exists(review_dir.path_join(".gdignore")):
		FileAccess.open(review_dir.path_join(".gdignore"), FileAccess.WRITE).store_string("")

	var cell: int = 110
	var columns: int = 12
	var rows: int = ceili(slugs.size() / float(columns))
	var out: Image = Image.create(cell * columns, cell * rows, false, Image.FORMAT_RGBA8)
	out.fill(Color(0.62, 0.52, 0.4))
	for i in range(slugs.size()):
		var path: String = out_dir.path_join("%s.png" % slugs[i])
		if !FileAccess.file_exists(path):
			path = out_dir.path_join("%s_frame1.png" % slugs[i])
		var img: Image = Image.load_from_file(path)
		if img == null:
			continue
		img.convert(Image.FORMAT_RGBA8)
		var s: float = minf(1.0, (cell - 10) / float(maxi(img.get_width(), img.get_height())))
		img.resize(maxi(1, int(img.get_width() * s)), maxi(1, int(img.get_height() * s)), Image.INTERPOLATE_BILINEAR)
		var origin: Vector2i = Vector2i((i % columns) * cell, (i / columns) * cell)
		out.blend_rect(img, Rect2i(Vector2i.ZERO, img.get_size()), origin + (Vector2i(cell, cell) - img.get_size()) / 2)
	out.save_png(review_dir.path_join("objects.png"))
	print("Review: %s" % review_dir.path_join("objects.png"))


# Paints pixels close to "color" with "background" (a second
# background of the sheet). Pixels mixed with "color" (soft
# glow edges) are moved towards "background" the same amount.
func _replace_color(image: Image, color: Color, background: Color):
	var data: PackedByteArray = image.get_data()
	for i in range(image.get_width() * image.get_height()):
		var c: Color = Color8(data[i * 4], data[i * 4 + 1], data[i * 4 + 2])
		if _color_distance(c, color) < SECOND_BACKGROUND_DISTANCE:
			data[i * 4] = background.r8
			data[i * 4 + 1] = background.g8
			data[i * 4 + 2] = background.b8
	image.set_data(image.get_width(), image.get_height(), false, Image.FORMAT_RGBA8, data)


# For sheets where the wrong number of objects was found: the
# keyed sheet with numbered boxes around what was found
func _draw_boxes(keyed: Image, path: String):
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var out: Image = Image.create(keyed.get_width(), keyed.get_height(), false, Image.FORMAT_RGBA8)
	out.fill(Color(0.62, 0.52, 0.4))
	out.blend_rect(keyed, Rect2i(Vector2i.ZERO, keyed.get_size()), Vector2i.ZERO)
	var boxes: Array = _sort_reading_order(_find_objects(keyed))
	for i in range(boxes.size()):
		var box: Rect2i = boxes[i]
		var color: Color = Color.from_hsv(i / float(boxes.size()), 1, 1)
		for x in range(box.position.x, box.end.x):
			for y in [box.position.y, box.end.y - 1]:
				out.set_pixel(clampi(x, 0, out.get_width() - 1), clampi(y, 0, out.get_height() - 1), color)
		for y in range(box.position.y, box.end.y):
			for x in [box.position.x, box.end.x - 1]:
				out.set_pixel(clampi(x, 0, out.get_width() - 1), clampi(y, 0, out.get_height() - 1), color)
#		NOTE: number shown as dots, 1 dot per object number
		for d in range(i + 1):
			var p: Vector2i = box.position + Vector2i(4 + (d % 10) * 5, 4 + (d / 10) * 5)
			out.fill_rect(Rect2i(p, Vector2i(3, 3)).intersection(Rect2i(Vector2i.ZERO, out.get_size())), color)
	out.save_png(path)


# A rect at most a few pixels thick and much longer
func _is_line(rect: Rect2i) -> bool:
	var thin: int = mini(rect.size.x, rect.size.y)
	var long: int = maxi(rect.size.x, rect.size.y)

	return thin <= MASK_SCALE * 2 && long >= thin * 8


# Image generators sometimes fill the grid cells with a
# lighter or darker shade than the background. The corners of
# every cell are always empty, so their colors are added as
# backgrounds too (if they're not close to one already).
func _add_cell_colors(image: Image, count: int, background_list: Array[Color]):
	var columns: int = mini(5, count)
	var rows: int = ceili(count / float(columns))
	var cell: Vector2 = Vector2(image.get_width() / float(columns), image.get_height() / float(rows))
	var inset: Vector2 = cell * 0.06
	for row in range(rows):
		for column in range(columns):
			var origin: Vector2 = Vector2(column, row) * cell
			for corner in [Vector2(0, 0), Vector2(1, 0), Vector2(0, 1), Vector2(1, 1)]:
				var p: Vector2 = origin + inset + corner * (cell - inset * 2)
				var c: Color = image.get_pixelv(Vector2i(p))
				var known: bool = false
				for other in background_list:
					if _color_distance(c, other) < SECOND_BACKGROUND_DISTANCE:
						known = true
						break
#				NOTE: only purple and pink shades, a corner could
#				still touch a big object
				var is_purple: bool = c.r > c.g + 0.25 && c.b > c.g + 0.25
				if !known && is_purple:
					background_list.append(c)


func _load_rarities():
	var file: FileAccess = FileAccess.open(_project_dir.path_join("data/tower_properties.csv"), FileAccess.READ)
	var header: PackedStringArray = file.get_csv_line()
	var sprite_column: int = header.find("sprite path")
	var rarity_column: int = header.find("rarity")
	while !file.eof_reached():
		var line: PackedStringArray = file.get_csv_line()
		if line.size() > maxi(sprite_column, rarity_column):
			_rarities[TowerArt.get_family_slug(line[sprite_column])] = line[rarity_column]
