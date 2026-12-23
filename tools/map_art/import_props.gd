extends SceneTree


# Imports the prop sheets from art/map/props/sheets/ (see
# docs/prop_prompts.md and data/map_props.json):
# - removes the magenta background and grid lines
# - cuts each sheet into its 16 props, crops them and saves
#   art/map/props/<prop>.png, sized for the game
# - draws art/map/props/review/props.png to check the cut-outs
#
# The game places the props on the map, see MapProps.
#
# Run with the project, then import:
#   godot --headless --path <project> --script res://tools/map_art/import_props.gd
#   godot --headless --path <project> --import

const ROWS: int = 4
const COLUMNS: int = 4
# Props are stored this much bigger than shown at zoom 1, so
# they stay sharp when zoomed in
const STORE_SCALE: float = 1.5
# How far from an even grid line (part of a cell) cells can end
const EDGE_SEARCH: float = 0.2
# Grid lines are dark along this much of their length
const GRID_LINE_DARK_FRACTION: float = 0.85
# Pixels cleared on each side of a grid line
const GRID_LINE_EDGE: int = 3
# Pixels cleared along the edges of every cell: what's left
# of grid lines that weren't dark enough to be found (props
# never touch their cell edges)
const CELL_BORDER: int = 8

var _project_dir: String


func _initialize():
	_project_dir = ProjectSettings.globalize_path("res://")
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/map_props.json"))
	var out_dir: String = _project_dir.path_join("art/map/props")
	var review_list: Array = []

	for sheet in data["sheets"]:
#		Made in Blender, see make_props.py
		if sheet["file"] == "":
			continue
		var path: String = _find_sheet(sheet["file"])
		if path.is_empty():
			print("MISSING %s" % sheet["file"])
			continue

		var image: Image = Image.load_from_file(path)
		image.convert(Image.FORMAT_RGBA8)
		_remove_magenta(image)
		_remove_grid_lines(image)
		var row_edges: Array[int] = _find_edges(image, ROWS, false)
		var column_edges: Array[int] = _find_edges(image, COLUMNS, true)

		var props: Array = sheet["props"]
		for i in range(props.size()):
			var prop: Dictionary = props[i]
			if prop.get("skip", false):
				continue

			var row: int = i / COLUMNS
			var column: int = i % COLUMNS
			var cell: Rect2i = Rect2i(column_edges[column], row_edges[row], column_edges[column + 1] - column_edges[column], row_edges[row + 1] - row_edges[row])
			var frame: Image = image.get_region(cell)
			_clear_border(frame, CELL_BORDER)
			frame = frame.get_region(_get_drawn_rect(frame))
			if prop.get("grey", false):
				_make_grey(frame)
			var size: float = prop["size"] * STORE_SCALE
			var s: float = size / maxi(frame.get_width(), frame.get_height())
			frame.resize(maxi(1, roundi(frame.get_width() * s)), maxi(1, roundi(frame.get_height() * s)), Image.INTERPOLATE_LANCZOS)
			frame.save_png(out_dir.path_join("%s.png" % prop["name"]))
			review_list.append(prop["name"])
		print("%s: %d props" % [sheet["file"], props.size()])

	_draw_review(review_list)
	quit()


func _find_sheet(file_name: String) -> String:
	for extension in ["png", "jpg", "jpeg", "webp"]:
		var path: String = _project_dir.path_join("art/map/props/sheets/%s.%s" % [file_name.get_basename(), extension])
		if FileAccess.file_exists(path):
			return path

	return ""


# Removes the magenta background, also from the soft edges
# where the props' colors are mixed with it
func _remove_magenta(image: Image):
	var data: PackedByteArray = image.get_data()
	for i in range(image.get_width() * image.get_height()):
		var r: float = data[i * 4] / 255.0
		var g: float = data[i * 4 + 1] / 255.0
		var b: float = data[i * 4 + 2] / 255.0
#		How much the pixel looks like magenta: red and blue
#		both well above green
		var magenta: float = minf(r, b) - g
		var a: float = clampf((0.55 - magenta) / 0.3, 0.0, 1.0)
		if a <= 0.0:
			data[i * 4 + 3] = 0
			continue
#		Take the magenta out of partly see-through edges
		if a < 1.0:
			r = clampf((r - (1.0 - a)) / a, 0.0, 1.0)
			b = clampf((b - (1.0 - a)) / a, 0.0, 1.0)
			g = clampf(g / a, 0.0, 1.0)
		data[i * 4] = int(r * 255)
		data[i * 4 + 1] = int(g * 255)
		data[i * 4 + 2] = int(b * 255)
		data[i * 4 + 3] = int(a * 255)
	image.set_data(image.get_width(), image.get_height(), false, Image.FORMAT_RGBA8, data)


# Some sheets have dark grid lines between the props: lines
# dark almost all the way across the picture. Their soft
# edges go too.
func _remove_grid_lines(image: Image):
	var w: int = image.get_width()
	var h: int = image.get_height()
	var clear_rows: Array[int] = []
	for y in range(h):
		var dark: int = 0
		for x in range(0, w, 2):
			if _is_dark(image.get_pixel(x, y)):
				dark += 1
		if dark > w / 2 * GRID_LINE_DARK_FRACTION:
			clear_rows.append(y)
	var clear_columns: Array[int] = []
	for x in range(w):
		var dark: int = 0
		for y in range(0, h, 2):
			if _is_dark(image.get_pixel(x, y)):
				dark += 1
		if dark > h / 2 * GRID_LINE_DARK_FRACTION:
			clear_columns.append(x)

	for line_y in clear_rows:
		for y in range(maxi(0, line_y - GRID_LINE_EDGE), mini(h, line_y + GRID_LINE_EDGE + 1)):
			for x in range(w):
				image.set_pixel(x, y, Color(0, 0, 0, 0))
	for line_x in clear_columns:
		for x in range(maxi(0, line_x - GRID_LINE_EDGE), mini(w, line_x + GRID_LINE_EDGE + 1)):
			for y in range(h):
				image.set_pixel(x, y, Color(0, 0, 0, 0))


func _is_dark(c: Color) -> bool:
	return c.a > 0.5 && c.get_luminance() < 0.35


# Cell edges: near each even grid line, the line with the
# least drawn on it
func _find_edges(image: Image, count: int, vertical: bool) -> Array[int]:
	var length: int = image.get_width() if vertical else image.get_height()
	var across: int = image.get_height() if vertical else image.get_width()
	var step: float = length / float(count)
	var edges: Array[int] = [0]
	for k in range(1, count):
		var guess: int = int(step * k)
		var search: int = int(step * EDGE_SEARCH)
		var best: int = guess
		var best_sum: float = INF
		for i in range(guess - search, guess + search):
			var sum: float = 0.0
			for j in range(0, across, 3):
				sum += image.get_pixel(i, j).a if vertical else image.get_pixel(j, i).a
#			NOTE: ties go to the line closest to the grid line
			sum += absf(i - guess) * 0.01
			if sum < best_sum:
				best_sum = sum
				best = i
		edges.append(best)
	edges.append(length)

	return edges


# Removes all color, keeping brightness and see-through
func _make_grey(frame: Image):
	for y in range(frame.get_height()):
		for x in range(frame.get_width()):
			var c: Color = frame.get_pixel(x, y)
			var v: float = c.get_luminance()
			frame.set_pixel(x, y, Color(v, v, v, c.a))


func _clear_border(frame: Image, border: int):
	var w: int = frame.get_width()
	var h: int = frame.get_height()
	for y in range(h):
		for x in range(w):
			if x < border || y < border || x >= w - border || y >= h - border:
				frame.set_pixel(x, y, Color(0, 0, 0, 0))


# The area of a prop that's drawn on, ignoring faint specks
func _get_drawn_rect(frame: Image) -> Rect2i:
	var rect: Rect2i = Rect2i()
	var found: bool = false
	for y in range(frame.get_height()):
		for x in range(frame.get_width()):
			if frame.get_pixel(x, y).a > 0.3:
				if !found:
					rect = Rect2i(x, y, 1, 1)
					found = true
				else:
					rect = rect.expand(Vector2i(x, y)).expand(Vector2i(x + 1, y + 1))
	if !found:
		return Rect2i(0, 0, 1, 1)

	return rect.grow(3).intersection(Rect2i(Vector2i.ZERO, frame.get_size()))


func _draw_review(prop_list: Array):
	var review_dir: String = _project_dir.path_join("art/map/props/review")
	DirAccess.make_dir_recursive_absolute(review_dir)
	if !FileAccess.file_exists(review_dir.path_join(".gdignore")):
		FileAccess.open(review_dir.path_join(".gdignore"), FileAccess.WRITE).store_string("")
	var cell: int = 150
	var columns: int = 8
	var rows: int = ceili(prop_list.size() / float(columns))
	var out: Image = Image.create(cell * columns, cell * rows, false, Image.FORMAT_RGBA8)
	out.fill(Color(0.3, 0.27, 0.22))
	for i in range(prop_list.size()):
		var image: Image = Image.load_from_file(_project_dir.path_join("art/map/props/%s.png" % prop_list[i]))
		image.convert(Image.FORMAT_RGBA8)
		var s: float = minf(1.0, (cell - 6) / float(maxi(image.get_width(), image.get_height())))
		image.resize(maxi(1, int(image.get_width() * s)), maxi(1, int(image.get_height() * s)))
		var pos: Vector2i = Vector2i((i % columns) * cell, (i / columns) * cell) + (Vector2i(cell, cell) - image.get_size()) / 2
		out.blend_rect(image, Rect2i(Vector2i.ZERO, image.get_size()), pos)
	out.save_png(review_dir.path_join("props.png"))
