extends SceneTree


# Imports the unique ability icon sheets from art/icons/sheets/
# (docs/ability_icon_prompts.txt, cells in
# tools/icon_art/ability_icon_cells.json):
# - finds each sheet's grid from its magenta lines; a sheet with
#   the wrong number of icons is skipped (ask Gemini again)
# - saves the icons as art/icons/ability_unique/<sheet>.png, an
#   atlas in the sheet's layout, 128 px per icon
# - makes resources/icons/ability_unique/<key>.tres per icon
# - points the abilities' (or items') rows in data/ at them
#
# Afterwards, run generate_ability_icon_prompts.gd again, so the
# imported sheets drop out of the prompt document.
#
# Run with the project, then import:
#   godot --headless --path <project> --script res://tools/icon_art/import_ability_icons.gd
#   godot --headless --path <project> --import

const CELLS_PATH: String = "res://tools/icon_art/ability_icon_cells.json"
const SHEETS_DIR: String = "art/icons/sheets"
const ATLAS_DIR: String = "res://art/icons/ability_unique"
const ICON_DIR: String = "res://resources/icons/ability_unique"
const ICON_SIZE: int = 128
const DATA_FILES: Dictionary = {
	"ability": "res://data/ability_properties.csv",
	"aura": "res://data/aura_properties.csv",
	"autocast": "res://data/autocast_properties.csv",
	"item": "res://data/item_properties.csv",
}
# A column or row is a grid line when this much of it is magenta
const LINE_FRACTION: float = 0.35
# Cut this much off each side of a cell, for the magenta corners
# of rounded cell frames
const INSET: float = 0.045

var _project_dir: String
# Data file -> its text, changed as icons are pointed at
var _data_texts: Dictionary = {}


func _initialize():
	_project_dir = ProjectSettings.globalize_path("res://")
	var sheets: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(CELLS_PATH))
	for kind in DATA_FILES:
		_data_texts[DATA_FILES[kind]] = FileAccess.get_file_as_string(DATA_FILES[kind])
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(ATLAS_DIR))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(ICON_DIR))

	var sheet_names: Array = sheets.keys()
	sheet_names.sort()
	var icon_count: int = 0
	var sheet_count: int = 0
	for sheet_name in sheet_names:
		var source: String = _find_image(sheet_name)
		if source.is_empty():
			continue
		var cells: Array = sheets[sheet_name]
		var expected: Vector2i = _grid_size(cells.size())
		var image: Image = Image.load_from_file(source)
		image.convert(Image.FORMAT_RGBA8)
		var columns: Array = _find_spans(image, true)
		var rows: Array = _find_spans(image, false)
		if columns.size() != expected.x || rows.size() != expected.y:
			print("SKIPPED %s: %d x %d icons, should be %d x %d" % [sheet_name, columns.size(), rows.size(), expected.x, expected.y])
			continue

		var atlas: Image = Image.create_empty(ICON_SIZE * expected.x, ICON_SIZE * expected.y, false, Image.FORMAT_RGBA8)
		for i in range(cells.size()):
			var column: Vector2i = columns[i % expected.x]
			var row: Vector2i = rows[i / expected.x]
			var rect: Rect2i = Rect2i(column.x, row.x, column.y - column.x, row.y - row.x)
			var inset: Vector2i = Vector2i(rect.size * INSET)
			rect = rect.grow_individual(-inset.x, -inset.y, -inset.x, -inset.y)
#			Square, from the middle
			var side: int = mini(rect.size.x, rect.size.y)
			rect = Rect2i(rect.get_center() - Vector2i(side, side) / 2, Vector2i(side, side))
			var icon: Image = image.get_region(rect)
			icon.resize(ICON_SIZE, ICON_SIZE, Image.INTERPOLATE_LANCZOS)
			var cell_position: Vector2i = Vector2i(i % expected.x, i / expected.x) * ICON_SIZE
			atlas.blit_rect(icon, Rect2i(Vector2i.ZERO, icon.get_size()), cell_position)
			_write_icon(cells[i], sheet_name, cell_position)
			icon_count += 1

		atlas.save_png(ProjectSettings.globalize_path(ATLAS_DIR.path_join(sheet_name + ".png")))
		sheet_count += 1
		print("%s: %d icons" % [sheet_name, cells.size()])

	for path in _data_texts:
		FileAccess.open(path, FileAccess.WRITE).store_string(_data_texts[path])
	print("IMPORTED %d ICONS FROM %d SHEETS" % [icon_count, sheet_count])

	quit()


# Makes the icon resource and points the ability's rows at it
func _write_icon(cell: Dictionary, sheet_name: String, cell_position: Vector2i):
	var icon_path: String = ICON_DIR.path_join(cell["key"] + ".tres")
	var tres: String = "[gd_resource type=\"AtlasTexture\" load_steps=2 format=3]\n\n"
	tres += "[ext_resource type=\"Texture2D\" path=\"%s\" id=\"1_atlas\"]\n\n" % ATLAS_DIR.path_join(sheet_name + ".png")
	tres += "[resource]\natlas = ExtResource(\"1_atlas\")\nregion = Rect2(%d, %d, %d, %d)\n" % [cell_position.x, cell_position.y, ICON_SIZE, ICON_SIZE]
	FileAccess.open(icon_path, FileAccess.WRITE).store_string(tres)

	var data_path: String = DATA_FILES[cell["kind"]]
	var lines: PackedStringArray = _data_texts[data_path].split("\n")
	var icon_regex: RegEx = RegEx.create_from_string("res://resources/icons/[a-z_]+/[a-z0-9_]+\\.tres")
	for id in cell["ids"]:
#		NOTE: aura and autocast tables quote their ids
		var prefix: String = "%d," % int(id)
		var quoted_prefix: String = "\"%d\"," % int(id)
		for line_index in range(lines.size()):
			if lines[line_index].begins_with(prefix) || lines[line_index].begins_with(quoted_prefix):
				var found: RegExMatch = icon_regex.search(lines[line_index])
				if found != null:
					lines[line_index] = lines[line_index].replace(found.get_string(0), icon_path)
	_data_texts[data_path] = "\n".join(lines)


# Same as grid_size() in generate_ability_icon_prompts.gd
func _grid_size(count: int) -> Vector2i:
	if count >= 9:
		return Vector2i(3, 3)
	var columns: int = ceili(sqrt(count))

	return Vector2i(columns, ceili(count / float(columns)))


# Spans [start, end) between the magenta grid lines, along x
# (columns) or y (rows). Thin dark borders around the grid are
# left out.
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


func _find_image(sheet_name: String) -> String:
	for extension in ["png", "jpg", "jpeg", "webp"]:
		var path: String = _project_dir.path_join(SHEETS_DIR).path_join("%s.%s" % [sheet_name, extension])
		if FileAccess.file_exists(path):
			return path

	return ""
