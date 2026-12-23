extends SceneTree


# Splits sprite sheets from art/towers/sheets/ into separate
# tower images in art/towers/source/, named using
# tools/tower_art/sheets.json. Run import_tower_sprites.gd
# afterwards.
#
# Towers are found by their outlines on the magenta
# background, not by a fixed grid, so they don't need to be
# perfectly spaced. They are then sorted in reading order:
# row by row, left to right.
#
# Run from outside the project:
#   godot --headless --script <project>/tools/tower_art/split_tower_sheets.gd -- <project folder>

const TowerArt = preload("tower_art.gd")

# Sheet file names given on the command line: only these are
# split. Empty: all sheets.
var _only_sheets: PackedStringArray = []

# The mask is downscaled by this factor to find towers faster
const MASK_SCALE: int = 4
# Nearby parts (sparks, flames) closer than this many mask
# pixels are joined to the same tower
const JOIN_DISTANCE: int = 4
# Parts smaller than this fraction of the typical tower are
# ignored (loose sparks, noise)
const MIN_RELATIVE_AREA: float = 0.12
# Space kept around each tower when cutting it out, in pixels
const PADDING: int = 12
# Frames per tower on animation sheets
const ANIMATION_FRAMES: int = 4
# Pixels more see-through than this don't connect parts of a
# frame (faint JPG noise would connect everything)
const PART_ALPHA: float = 0.3
# Drawn grid lines: rows or columns at most this many pixels
# wide, where at least this part of the pixels is darker than
# GRID_LINE_DARKNESS (red + green + blue)
const GRID_LINE_MAX_WIDTH: int = 8
const GRID_LINE_COVER: float = 0.85
const GRID_LINE_DARKNESS: float = 0.6
const GRID_LINE_MARGIN: int = 4


func _initialize():
	var project_dir: String = OS.get_cmdline_user_args()[0]
	_only_sheets = OS.get_cmdline_user_args().slice(1)
	var sheet_dir: String = project_dir.path_join("art/towers/sheets")
	var source_dir: String = project_dir.path_join("art/towers/source")
	DirAccess.make_dir_recursive_absolute(source_dir)

	var manifest_text: String = FileAccess.get_file_as_string(project_dir.path_join("tools/tower_art/sheets.json"))
	var manifest: Array = JSON.parse_string(manifest_text)
	var split_count: int = 0

	for sheet in manifest:
		if !_is_wanted(sheet["file"]):
			continue
		var sheet_path: String = _find_sheet_file(sheet_dir, sheet["file"])
		if sheet_path.is_empty():
			continue

		var expected: Array = sheet["towers"]
		var image: Image = Image.load_from_file(sheet_path)
		var keyed: Image = TowerArt.remove_magenta(image, false, sheet["file"].get_slice("_", 0))
		var boxes: Array = _find_towers(keyed)

		if boxes.size() != expected.size():
			print("WARNING %s: found %d towers, expected %d. Towers may be named wrong, check art/towers/source/ or generate the sheet again." % [sheet["file"], boxes.size(), expected.size()])

		boxes = _sort_reading_order(boxes)

		for i in range(mini(boxes.size(), expected.size())):
			var box: Rect2i = boxes[i]
			var tower: Image = _cut_out(keyed, box)
			tower.save_png(source_dir.path_join(expected[i] + ".png"))

		print("Split %s: %d towers" % [sheet["file"], mini(boxes.size(), expected.size())])
		split_count += 1

	split_count += _split_animation_sheets(project_dir)

	if split_count == 0:
		print("No sheets found. Save sheets in %s (or animation sheets in art/towers/animated_sheets) with the file names from the docs" % sheet_dir)
	else:
		print("Done. Now run import_tower_sprites.gd")

	quit()


# Accepts .png, .jpg or .webp with the manifest's base name
func _find_sheet_file(sheet_dir: String, file_name: String) -> String:
	var base_name: String = file_name.get_basename()
	for extension in ["png", "jpg", "jpeg", "webp"]:
		var path: String = sheet_dir.path_join(base_name + "." + extension)
		if FileAccess.file_exists(path):
			return path

	return ""


# Returns bounding boxes (full resolution) of separate
# towers on the keyed image
func _find_towers(image: Image) -> Array:
	var mask_w: int = image.get_width() / MASK_SCALE
	var mask_h: int = image.get_height() / MASK_SCALE

#	Downscaled opaque mask
	var mask: PackedByteArray = PackedByteArray()
	mask.resize(mask_w * mask_h)
	for y in range(mask_h):
		for x in range(mask_w):
			var opaque: bool = image.get_pixel(x * MASK_SCALE + MASK_SCALE / 2, y * MASK_SCALE + MASK_SCALE / 2).a > 0.5
			mask[y * mask_w + x] = 1 if opaque else 0

#	Grow the mask so nearby parts join the same tower
	var grown: PackedByteArray = mask.duplicate()
	for y in range(mask_h):
		for x in range(mask_w):
			if mask[y * mask_w + x] == 0:
				continue
			for dy in range(-JOIN_DISTANCE, JOIN_DISTANCE + 1):
				for dx in range(-JOIN_DISTANCE, JOIN_DISTANCE + 1):
					var nx: int = x + dx
					var ny: int = y + dy
					if nx >= 0 && ny >= 0 && nx < mask_w && ny < mask_h:
						grown[ny * mask_w + nx] = 1

#	Label connected regions
	var label: PackedInt32Array = PackedInt32Array()
	label.resize(mask_w * mask_h)
	label.fill(-1)
	var regions: Array = []

	for start in range(mask_w * mask_h):
		if grown[start] == 0 || label[start] != -1:
			continue

		var region_id: int = regions.size()
		var stack: Array[int] = [start]
		label[start] = region_id
		var min_p: Vector2i = Vector2i(mask_w, mask_h)
		var max_p: Vector2i = Vector2i(-1, -1)
		var area: int = 0

		while !stack.is_empty():
			var index: int = stack.pop_back()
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
					label[n_index] = region_id
					stack.append(n_index)

		if area > 0:
			regions.append({"area": area, "rect": Rect2i(min_p * MASK_SCALE, (max_p - min_p + Vector2i.ONE) * MASK_SCALE)})

	if regions.is_empty():
		return []

#	Drop small loose parts
	var areas: Array = regions.map(func(r): return r["area"])
	areas.sort()
	var typical_area: int = areas[areas.size() / 2]
	var boxes: Array = []
	for region in regions:
		if region["area"] >= typical_area * MIN_RELATIVE_AREA:
			boxes.append(region["rect"])

	return boxes


# Sorts boxes row by row, left to right
func _sort_reading_order(boxes: Array) -> Array:
	var by_y: Array = boxes.duplicate()
	by_y.sort_custom(func(a, b): return a.get_center().y < b.get_center().y)

	var heights: Array = boxes.map(func(b): return b.size.y)
	heights.sort()
	var typical_height: float = heights[heights.size() / 2] if !heights.is_empty() else 1.0

	var rows: Array = []
	for box in by_y:
		if rows.is_empty() || box.get_center().y - rows.back()[0].get_center().y > typical_height * 0.5:
			rows.append([box])
		else:
			rows.back().append(box)

	var result: Array = []
	for row in rows:
		row.sort_custom(func(a, b): return a.get_center().x < b.get_center().x)
		result.append_array(row)

	return result


# Cuts a tower out on a transparent background.
# import_tower_sprites.gd sees the transparency and doesn't
# remove magenta again.
func _cut_out(keyed: Image, box: Rect2i) -> Image:
	var padded: Rect2i = box.grow(PADDING).intersection(Rect2i(Vector2i.ZERO, keyed.get_size()))
	var piece: Image = keyed.get_region(padded)

	var result: Image = Image.create(piece.get_width(), piece.get_height(), false, Image.FORMAT_RGBA8)
	result.fill(Color(0, 0, 0, 0))
	result.blend_rect(piece, Rect2i(Vector2i.ZERO, piece.get_size()), Vector2i.ZERO)

	return result


# Splits animation sheets from art/towers/animated_sheets/
# (one row per tower, 4 frames per row) into 2x2 images in
# art/towers/animated/, named using
# tools/tower_art/animation_sheets.json. The importer then
# handles them like single animated images.
func _split_animation_sheets(project_dir: String) -> int:
	var sheet_dir: String = project_dir.path_join("art/towers/animated_sheets")
	var animated_dir: String = project_dir.path_join("art/towers/animated")
	var alternative_dir: String = animated_dir.path_join("alternatives")
	var manifest_path: String = project_dir.path_join("tools/tower_art/animation_sheets.json")
	if !FileAccess.file_exists(manifest_path):
		return 0

	DirAccess.make_dir_recursive_absolute(sheet_dir)
	DirAccess.make_dir_recursive_absolute(animated_dir)

	var manifest: Array = JSON.parse_string(FileAccess.get_file_as_string(manifest_path))
	var split_count: int = 0

#	A single tower remade as a 2x2 image in art/towers/remakes/
#	replaces its row of the sheet
	var remakes: Dictionary = _copy_remakes(project_dir, animated_dir)

	for sheet in manifest:
		if !_is_wanted(sheet["file"]):
			continue
		var sheet_path: String = _find_sheet_file(sheet_dir, sheet["file"])
		if sheet_path.is_empty():
			continue

		var expected: Array = sheet["towers"]
		var sheet_image: Image = Image.load_from_file(sheet_path)
		var line_count: int = _remove_grid_lines(sheet_image)
		if line_count > 0:
			print("NOTE: %s has %d drawn grid lines, removed them" % [sheet["file"], line_count])
		var original: Image = sheet_image.duplicate()
		var keyed: Image = TowerArt.remove_magenta(sheet_image, false, sheet["file"].get_slice("_", 0))
		var cell_size: Vector2 = Vector2(keyed.get_width() / float(ANIMATION_FRAMES), keyed.get_height() / float(expected.size()))
		TowerArt.soften_straight_cuts(keyed, cell_size, [cell_size.x, cell_size.x * 2, cell_size.x * 3])
		var size: Vector2i = keyed.get_size()
		var row_bands: Array = _find_bands(keyed, Rect2i(Vector2i.ZERO, size), true, expected.size())

#		Hybrid sheets: every row has its own two elements, so the
#		magenta tint is removed row by row (see
#		TowerArt.remove_magenta())
		if sheet.has("elements"):
			for i in range(expected.size()):
				var band_rect: Rect2i = Rect2i(0, row_bands[i].x, size.x, row_bands[i].y - row_bands[i].x)
				var row_keyed: Image = TowerArt.remove_magenta(original.get_region(band_rect), false, sheet["elements"][i])
				TowerArt.soften_straight_cuts(row_keyed, Vector2(cell_size.x, band_rect.size.y), [cell_size.x, cell_size.x * 2, cell_size.x * 3])
				keyed.blit_rect(row_keyed, Rect2i(Vector2i.ZERO, band_rect.size), band_rect.position)

#		Image generators sometimes draw two versions of every
#		animation side by side (8 frames per row). The left
#		ones are used, the right ones are saved to
#		art/towers/animated/alternatives/. Swap the files to
#		use those instead.
#		NOTE: checked per row, because an attack effect can
#		cover a gap in one row
		var double_rows: int = 0
		for band in row_bands:
			var row_rect: Rect2i = Rect2i(0, band.x, size.x, band.y - band.x)
			if !_find_gap_cuts(keyed, row_rect, false, ANIMATION_FRAMES * 2).is_empty():
				double_rows += 1

		var frames_per_row: int = ANIMATION_FRAMES
		if double_rows * 2 >= row_bands.size():
			frames_per_row = ANIMATION_FRAMES * 2
			DirAccess.make_dir_recursive_absolute(alternative_dir)

		for i in range(expected.size()):
			var row_rect: Rect2i = Rect2i(0, row_bands[i].x, size.x, row_bands[i].y - row_bands[i].x)
			var column_bands: Array = _find_bands(keyed, row_rect, false, frames_per_row)

			if remakes.has(expected[i]):
				continue

			for set_index in range(frames_per_row / ANIMATION_FRAMES):
				var set_bands: Array = column_bands.slice(set_index * ANIMATION_FRAMES, (set_index + 1) * ANIMATION_FRAMES)
				var grid: Image = _make_frame_grid(keyed, row_rect, set_bands)
				var out_dir: String = animated_dir if set_index == 0 else alternative_dir
				grid.save_png(out_dir.path_join(expected[i] + ".png"))

		print("Split animation sheet %s: %d towers" % [sheet["file"], expected.size()])
		if frames_per_row > ANIMATION_FRAMES:
			print("NOTE: %s has two versions of every animation. Using the left ones, the right ones are in %s" % [sheet["file"], alternative_dir])
		split_count += 1

	return split_count


# Lays out 4 frames (column bands of a row) as a 2x2 grid of
# equal cells, on a transparent background
func _make_frame_grid(keyed: Image, row_rect: Rect2i, bands: Array) -> Image:
	var cell_size: Vector2i = Vector2i.ZERO
	for band in bands:
		cell_size = cell_size.max(Vector2i(band.y - band.x, row_rect.size.y))

	var grid: Image = Image.create(cell_size.x * 2, cell_size.y * 2, false, Image.FORMAT_RGBA8)
	grid.fill(Color(0, 0, 0, 0))
	for frame_index in range(bands.size()):
		var band: Vector2i = bands[frame_index]
		var frame_rect: Rect2i = Rect2i(band.x, row_rect.position.y, band.y - band.x, row_rect.size.y)
		var cell_pos: Vector2i = Vector2i(frame_index % 2, frame_index / 2) * cell_size
		var centered: Vector2i = cell_pos + (cell_size - frame_rect.size) / 2
		var frame: Image = keyed.get_region(frame_rect)
		_remove_neighbor_parts(frame)
		TowerArt.soften_straight_cuts(frame, Vector2(frame.get_size()))
		grid.blend_rect(frame, Rect2i(Vector2i.ZERO, frame.get_size()), centered)

	return grid


# Splits a rect of the keyed image into "count" bands (rows
# if "horizontal", else columns), cutting at the widest empty
# gaps. Falls back to equal bands if there aren't enough
# gaps, for example when an attack effect crosses a gap.
# Returns Vector2i(start, end) for each band.
func _find_bands(image: Image, rect: Rect2i, horizontal: bool, count: int) -> Array:
	var length: int = rect.size.y if horizontal else rect.size.x
	var cuts: Array = _find_gap_cuts(image, rect, horizontal, count)
	if cuts.is_empty():
		for i in range(1, count):
			cuts.append(length * i / count)

	var offset: int = rect.position.y if horizontal else rect.position.x
	var bounds: Array = [0] + cuts + [length]
	var bands: Array = []
	for i in range(count):
		bands.append(Vector2i(offset + bounds[i], offset + bounds[i + 1]))

	return bands


# Returns where to cut the rect into "count" bands at the
# widest empty gaps (relative to the rect), or an empty array
# if there aren't enough real gaps
func _find_gap_cuts(image: Image, rect: Rect2i, horizontal: bool, count: int) -> Array:
	var length: int = rect.size.y if horizontal else rect.size.x
	var across: int = rect.size.x if horizontal else rect.size.y

	var empty: Array[bool] = []
	for i in range(length):
		var opaque_count: int = 0
		for j in range(0, across, 2):
			var p: Vector2i = rect.position + (Vector2i(j, i) if horizontal else Vector2i(i, j))
			if image.get_pixelv(p).a > 0.5:
				opaque_count += 1
		empty.append(opaque_count <= 1)

#	Gaps between opaque parts, not at the edges
	var gaps: Array = []
	var gap_start: int = -1
	var seen_opaque: bool = false
	for i in range(length):
		if empty[i]:
			if gap_start == -1 && seen_opaque:
				gap_start = i
		else:
			if gap_start != -1:
				gaps.append(Vector2i(gap_start, i))
			gap_start = -1
			seen_opaque = true

	if gaps.size() < count - 1:
		return []

	var cuts: Array = []
	gaps.sort_custom(func(a, b): return (a.y - a.x) > (b.y - b.x))
	for gap in gaps.slice(0, count - 1):
		cuts.append((gap.x + gap.y) / 2)
	cuts.sort()

#	Gaps inside a frame (like between a creature and its
#	projectile) give uneven bands, gaps between frames give
#	bands of about the same size
	var bounds: Array = [0] + cuts + [length]
	for i in range(count):
		if bounds[i + 1] - bounds[i] < length * 0.6 / count:
			return []

	return cuts


# Wide parts (wings, weapons) sometimes reach into the next
# frame's cell. Removes loose parts that touch the left or
# right edge of the frame and aren't connected to the main
# subject.
#
# Solid parts are found first (faint JPG noise and glows
# would connect everything), then every faint pixel goes
# with the nearest solid part, and faint parts without any
# solid part are removed if they touch the side.
func _remove_neighbor_parts(frame: Image):
	var w: int = frame.get_width()
	var h: int = frame.get_height()
	var data: PackedByteArray = frame.get_data()
	var solid_alpha: int = int(PART_ALPHA * 255)
	var faint_alpha: int = 5

	var owner: PackedInt32Array = PackedInt32Array()
	owner.resize(w * h)
	owner.fill(-1)
	var part_sizes: Array[int] = []
	var part_at_side: Array[bool] = []

#	Solid parts
	for start in range(w * h):
		if owner[start] != -1 || data[start * 4 + 3] <= solid_alpha:
			continue

		var part: int = part_sizes.size()
		var size: int = 0
		var at_side: bool = false
		var stack: PackedInt32Array = PackedInt32Array([start])
		owner[start] = part
		while !stack.is_empty():
			var index: int = stack[stack.size() - 1]
			stack.resize(stack.size() - 1)
			size += 1
			var x: int = index % w
			if x == 0 || x == w - 1:
				at_side = true
			for n_index in _get_neighbors(index, w, h):
				if owner[n_index] == -1 && data[n_index * 4 + 3] > solid_alpha:
					owner[n_index] = part
					stack.append(n_index)

		part_sizes.append(size)
		part_at_side.append(at_side)

	if part_sizes.is_empty():
		return

#	Faint pixels go with the nearest solid part
	var queue: PackedInt32Array = PackedInt32Array()
	for index in range(w * h):
		if owner[index] != -1:
			queue.append(index)
	var head: int = 0
	while head < queue.size():
		var index: int = queue[head]
		head += 1
		for n_index in _get_neighbors(index, w, h):
			if owner[n_index] == -1 && data[n_index * 4 + 3] > faint_alpha:
				owner[n_index] = owner[index]
				queue.append(n_index)

#	Faint parts that no solid part reaches
	for start in range(w * h):
		if owner[start] != -1 || data[start * 4 + 3] <= faint_alpha:
			continue

		var part: int = part_sizes.size()
		var at_side: bool = false
		var stack: PackedInt32Array = PackedInt32Array([start])
		owner[start] = part
		while !stack.is_empty():
			var index: int = stack[stack.size() - 1]
			stack.resize(stack.size() - 1)
			var x: int = index % w
			if x == 0 || x == w - 1:
				at_side = true
			for n_index in _get_neighbors(index, w, h):
				if owner[n_index] == -1 && data[n_index * 4 + 3] > faint_alpha:
					owner[n_index] = part
					stack.append(n_index)

		part_sizes.append(0)
		part_at_side.append(at_side)

	var main_part: int = part_sizes.find(part_sizes.max())
	for index in range(w * h):
		var part: int = owner[index]
		if part != -1 && part != main_part && part_at_side[part]:
			data[index * 4 + 3] = 0

	frame.set_data(w, h, false, Image.FORMAT_RGBA8, data)


# The 8 pixels around a pixel, as indices
func _get_neighbors(index: int, w: int, h: int) -> PackedInt32Array:
	var x: int = index % w
	var y: int = index / w
	var result: PackedInt32Array = PackedInt32Array()
	for dy in [-1, 0, 1]:
		for dx in [-1, 0, 1]:
			if dx == 0 && dy == 0:
				continue
			var nx: int = x + dx
			var ny: int = y + dy
			if nx >= 0 && ny >= 0 && nx < w && ny < h:
				result.append(ny * w + nx)

	return result


# Copies 2x2 images of single towers from art/towers/remakes/
# to art/towers/animated/, for towers that were remade on
# their own. Returns the slugs that have a remake.
func _copy_remakes(project_dir: String, animated_dir: String) -> Dictionary:
	var remake_dir: String = project_dir.path_join("art/towers/remakes")
	var remakes: Dictionary = {}
	if !DirAccess.dir_exists_absolute(remake_dir):
		return remakes

	for file_name in DirAccess.get_files_at(remake_dir):
		if !(file_name.get_extension().to_lower() in ["png", "jpg", "jpeg", "webp"]):
			continue
		var image: Image = Image.load_from_file(remake_dir.path_join(file_name))
		if image == null:
			continue
		var slug: String = file_name.get_basename()
		image.save_png(animated_dir.path_join(slug + ".png"))
		remakes[slug] = true
		print("Remake: %s" % slug)

	return remakes


func _is_wanted(sheet_file: String) -> bool:
	return _only_sheets.is_empty() || _only_sheets.has(sheet_file) || _only_sheets.has(sheet_file.get_basename())


# Image generators sometimes draw dark grid lines between the
# frames. They would connect all frames into one, so they're
# filled in from both sides: thin rows or columns where nearly every
# pixel is dark.
# Returns how many lines were removed.
func _remove_grid_lines(image: Image) -> int:
	image.convert(Image.FORMAT_RGBA8)
	var w: int = image.get_width()
	var h: int = image.get_height()
	var removed: int = 0

	for horizontal in [true, false]:
		var line_count: int = h if horizontal else w
		var line_length: int = w if horizontal else h
		var covered: PackedFloat32Array = PackedFloat32Array()
		covered.resize(line_count)
		for line in range(line_count):
			var count: int = 0
			for along in range(0, line_length, 2):
				var c: Color = image.get_pixel(along, line) if horizontal else image.get_pixel(line, along)
				if c.r + c.g + c.b < GRID_LINE_DARKNESS:
					count += 1
			covered[line] = count / ceilf(line_length / 2.0)

		var line: int = 0
		while line < line_count:
			if covered[line] < GRID_LINE_COVER:
				line += 1
				continue
			var end: int = line
			while end + 1 < line_count && covered[end + 1] >= GRID_LINE_COVER:
				end += 1
			if end - line + 1 <= GRID_LINE_MAX_WIDTH:
#				Fill the line in from the pixels on both sides of it,
#				so a tower that crosses it isn't cut in two (magenta
#				on both sides gives magenta).
#				NOTE: JPG blurs the line, so a few pixels around it go too
				var first: int = maxi(0, line - GRID_LINE_MARGIN)
				var last: int = mini(line_count - 1, end + GRID_LINE_MARGIN)
				for along in range(line_length):
					var before: Color = Color(1, 0, 1)
					var after: Color = Color(1, 0, 1)
					if first > 0:
						before = image.get_pixel(along, first - 1) if horizontal else image.get_pixel(first - 1, along)
					if last < line_count - 1:
						after = image.get_pixel(along, last + 1) if horizontal else image.get_pixel(last + 1, along)
					for l in range(first, last + 1):
						var t: float = float(l - first + 1) / (last - first + 2)
						var c: Color = before.lerp(after, t)
						if horizontal:
							image.set_pixel(along, l, c)
						else:
							image.set_pixel(l, along, c)
				removed += 1
			line = end + 1

	return removed
