extends SceneTree


# Imports the icon sheets from art/icons/sheets/ (part 3 of
# docs/remaining_art_prompts.txt):
# - finds each sheet's grid from its magenta lines
# - cuts every cell named in tools/icon_art/icon_cells.json
# - makes art/icons/<atlas>.png: the new icons at the same
#   places as in the old atlas, so every region stays right,
#   with nothing in the cells no icon uses
# - points the icon resources (resources/icons/) at the new
#   atlases
#
# Run with the project, then import:
#   godot --headless --path <project> --script res://tools/icon_art/import_icons.gd
#   godot --headless --path <project> --import

const CELLS_PATH: String = "res://tools/icon_art/icon_cells.json"
const SHEETS_DIR: String = "art/icons/sheets"
const OUT_DIR: String = "art/icons"
# A column or row is a grid line when this much of it is magenta
const LINE_FRACTION: float = 0.35
# Cut this much off each side of a cell, for the magenta corners
# of rounded cell frames
const INSET: float = 0.045

var _project_dir: String
var _sheets: Dictionary = {}
# Old atlas path -> new atlas image
var _atlases: Dictionary = {}


func _initialize():
	_project_dir = ProjectSettings.globalize_path("res://")
	var cells: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(CELLS_PATH))
	cells.erase("_comment")

	var icon_count: int = 0
	for sheet_name in cells:
		var sheet_cells: Array = _get_cells(sheet_name)
		if sheet_cells.is_empty():
			continue
		for icon in cells[sheet_name]:
			var entry: Variant = cells[sheet_name][icon]
			var cell_image: Image
			if entry is Array:
				cell_image = _get_cells(entry[0])[int(entry[1])].duplicate()
				_set_hue(cell_image, entry[2])
			else:
				cell_image = sheet_cells[int(entry)]
			if _place_icon(icon, cell_image):
				icon_count += 1

	for atlas_path in _atlases:
		var out_path: String = _project_dir.path_join(OUT_DIR).path_join(atlas_path.get_file())
		_atlases[atlas_path].save_png(out_path)
	print("ICONS %d ATLASES %d" % [icon_count, _atlases.size()])

	quit()


# The cells of a sheet, row by row, as square images
func _get_cells(sheet_name: String) -> Array:
	if _sheets.has(sheet_name):
		return _sheets[sheet_name]

	var source: String = _find_image(sheet_name)
	if source.is_empty():
		print("MISSING %s" % sheet_name)
		_sheets[sheet_name] = []
		return []

	var image: Image = Image.load_from_file(source)
	image.convert(Image.FORMAT_RGBA8)
	var columns: Array = _find_spans(image, true)
	var rows: Array = _find_spans(image, false)
	print("%s: %d x %d cells" % [sheet_name, columns.size(), rows.size()])

	var result: Array = []
	for row in rows:
		for column in columns:
			var rect: Rect2i = Rect2i(column.x, row.x, column.y - column.x, row.y - row.x)
			var inset: Vector2i = Vector2i(rect.size * INSET)
			rect = rect.grow_individual(-inset.x, -inset.y, -inset.x, -inset.y)
#			Square, from the middle
			var side: int = mini(rect.size.x, rect.size.y)
			rect = Rect2i(rect.get_center() - Vector2i(side, side) / 2, Vector2i(side, side))
			result.append(image.get_region(rect))
	_sheets[sheet_name] = result

	return result


# Spans [start, end) between the magenta grid lines, along x
# (columns) or y (rows). The dark border some sheets have
# around the grid is left out because it's thin.
func _find_spans(image: Image, along_x: bool) -> Array:
	var length: int = image.get_width() if along_x else image.get_height()
	var across: int = image.get_height() if along_x else image.get_width()
	var is_line: Array[bool] = []
	for i in range(length):
		var magenta_count: int = 0
		for j in range(0, across, 2):
			var color: Color = image.get_pixel(i, j) if along_x else image.get_pixel(j, i)
			if _is_magenta(color):
				magenta_count += 1
		is_line.append(magenta_count > LINE_FRACTION * across / 2.0)

	var spans: Array = []
	var start: int = -1
	for i in range(length + 1):
		var line: bool = i == length || is_line[i]
		if !line && start == -1:
			start = i
		elif line && start != -1:
			spans.append(Vector2i(start, i))
			start = -1

	var widest: int = 0
	for span in spans:
		widest = maxi(widest, span.y - span.x)

	return spans.filter(func(span: Vector2i) -> bool: return span.y - span.x > widest * 0.5)


func _is_magenta(color: Color) -> bool:
	return color.r > 0.5 && color.b > 0.5 && color.g < 0.45 && minf(color.r, color.b) - color.g > 0.3


# Turns the colored parts of the image to another hue, for icons
# made from another icon's picture
func _set_hue(image: Image, hue: float):
	for y in range(image.get_height()):
		for x in range(image.get_width()):
			var color: Color = image.get_pixel(x, y)
			if color.s > 0.2:
				color.h = hue
				image.set_pixel(x, y, color)


func _place_icon(icon: String, cell_image: Image) -> bool:
	var tres_path: String = "res://resources/icons/%s.tres" % icon
	if !FileAccess.file_exists(tres_path):
		print("NO RESOURCE %s" % icon)
		return false

	var text: String = FileAccess.get_file_as_string(tres_path)
	var path_regex: RegEx = RegEx.create_from_string("path=\"(res://(?:assets|art)/icons/[a-z_]+\\.png)\"")
	var region_regex: RegEx = RegEx.create_from_string("region = Rect2\\(([0-9.]+), ([0-9.]+), ([0-9.]+), ([0-9.]+)\\)")
	var path_match: RegExMatch = path_regex.search(text)
	var region_match: RegExMatch = region_regex.search(text)
	if path_match == null || region_match == null:
		print("CAN'T READ %s" % tres_path)
		return false

	var atlas_path: String = "res://%s/%s" % [OUT_DIR, path_match.get_string(1).get_file()]
	if !_atlases.has(atlas_path):
		_atlases[atlas_path] = _make_empty_atlas(atlas_path)
	var region: Rect2i = Rect2i(int(region_match.get_string(1).to_float()), int(region_match.get_string(2).to_float()), int(region_match.get_string(3).to_float()), int(region_match.get_string(4).to_float()))
	var icon_image: Image = cell_image.duplicate()
	icon_image.resize(region.size.x, region.size.y, Image.INTERPOLATE_LANCZOS)
	_atlases[atlas_path].blit_rect(icon_image, Rect2i(Vector2i.ZERO, region.size), region.position)

#	Point the resource at the new atlas. The uid is left out,
#	the path finds it.
	var new_path: String = "res://%s/%s" % [OUT_DIR, atlas_path.get_file()]
	var ext_regex: RegEx = RegEx.create_from_string("\\[ext_resource type=\"Texture2D\"[^\\]]*path=\"res://(?:assets|art)/icons/[a-z_]+\\.png\"([^\\]]*)\\]")
	var ext_match: RegExMatch = ext_regex.search(text)
	text = text.replace(ext_match.get_string(0), "[ext_resource type=\"Texture2D\" path=\"%s\"%s]" % [new_path, ext_match.get_string(1)])
	FileAccess.open(tres_path, FileAccess.WRITE).store_string(text)

	return true


# An empty atlas the size of the old one (the new atlas when this
# was run before)
func _make_empty_atlas(atlas_path: String) -> Image:
	var size_from: String = atlas_path
	if !FileAccess.file_exists(atlas_path):
		size_from = "res://assets/icons/%s" % atlas_path.get_file()
	var size: Vector2i = Image.load_from_file(ProjectSettings.globalize_path(size_from)).get_size()

	return Image.create_empty(size.x, size.y, false, Image.FORMAT_RGBA8)


func _find_image(sheet_name: String) -> String:
	for extension in ["png", "jpg", "jpeg", "webp"]:
		var path: String = _project_dir.path_join(SHEETS_DIR).path_join("%s.%s" % [sheet_name, extension])
		if FileAccess.file_exists(path):
			return path

	return ""
