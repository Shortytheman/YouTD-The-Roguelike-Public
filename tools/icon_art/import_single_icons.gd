extends SceneTree


# Cuts icon sheets from art/icons/sheets/ into one picture per
# icon (parts 5 and 6 of docs/remaining_art_prompts.txt):
# - attack_types: the icon of each attack type, used by the
#   attack button in a tower's Abilities row (see
#   AttackType.get_icon_path())
# - icons_30: icons for the items which used a tower's icon. The
#   items are pointed at their new icons in
#   data/item_properties.csv.
# A sheet can be a .png or a .jpg. Its grid is found from the
# magenta lines, the cells are read row by row.
#
# Run with the project, then import:
#   godot --headless --path <project> --script res://tools/icon_art/import_single_icons.gd
#   godot --headless --path <project> --import

const SHEETS_DIR: String = "art/icons/sheets"
const ITEM_PROPERTIES_PATH: String = "data/item_properties.csv"
const ICON_SIZE: int = 128
# A column or row is a grid line when this much of it is magenta
const LINE_FRACTION: float = 0.35
# Cut this much off each side of a cell, for the magenta corners
# of rounded cell frames
const INSET: float = 0.045

# Sheet -> where its icons go, their names row by row, and for
# items the item id of each icon
const SHEETS: Dictionary = {
	"attack_types": {
		"dir": "art/icons/attack_types",
		"names": ["physical", "decay", "energy", "essence", "elemental", "arcane"],
	},
	"icons_30": {
		"dir": "art/icons/items",
		"names": ["vulshoks_claws", "archers_hood", "forcefield_generator", "beast_head", "panda_dress", "enchanted_bird_figurine", "wand_of_mana_zap", "libram_of_grace", "master_thiefs_shroud", "old_hunter"],
		"item_ids": [3, 5, 126, 134, 150, 157, 166, 180, 224, 242],
	},
#	Part 7. Goes into the element atlas which
#	resources/icons/elements/*.tres cut, 4 icons per row. Only
#	the first 7 cells are read, extra rows are ignored.
	"element_icons": {
		"atlas": "art/icons/elements.png",
		"atlas_columns": 4,
		"names": ["ice", "nature", "fire", "astral", "darkness", "iron", "storm"],
	},
}

var _project_dir: String


func _initialize():
	_project_dir = ProjectSettings.globalize_path("res://")

	for sheet_name in SHEETS:
		var sheet: Image = _load_sheet(sheet_name)
		if sheet == null:
			print("SKIPPED %s: no picture in %s" % [sheet_name, SHEETS_DIR])
			continue

		var info: Dictionary = SHEETS[sheet_name]
		var names: Array = info["names"]
		var columns: Array = _find_spans(sheet, true)
		var rows: Array = _find_spans(sheet, false)
		if columns.size() * rows.size() < names.size():
			push_error("%s: found %d x %d cells, need %d. Check the magenta grid." % [sheet_name, columns.size(), rows.size(), names.size()])
			continue

		if info.has("atlas"):
			_save_atlas(sheet, info, columns, rows)
			continue

		DirAccess.make_dir_recursive_absolute(_project_dir.path_join(info["dir"]))
		for i in range(names.size()):
			var column: Vector2i = columns[i % columns.size()]
			var row: Vector2i = rows[i / columns.size()]
			var icon: Image = _cut_cell(sheet, Rect2i(column.x, row.x, column.y - column.x, row.y - row.x))
			icon.save_png(_project_dir.path_join(info["dir"]).path_join("%s.png" % names[i]))

		print("Saved %d icons from %s (%d x %d grid) to %s" % [names.size(), sheet_name, columns.size(), rows.size(), info["dir"]])

		if info.has("item_ids"):
			_point_items_at_icons(info)

	quit()


# The newer of the sheet's .png and .jpg
func _load_sheet(sheet_name: String) -> Image:
	var path: String = ""
	var newest: int = -1
	for extension in ["png", "jpg"]:
		var candidate: String = _project_dir.path_join(SHEETS_DIR).path_join("%s.%s" % [sheet_name, extension])
		if FileAccess.file_exists(candidate) && FileAccess.get_modified_time(candidate) > newest:
			path = candidate
			newest = FileAccess.get_modified_time(candidate)
	if path.is_empty():
		return null

	var image: Image = Image.load_from_file(path)
	image.convert(Image.FORMAT_RGBA8)

	return image


# Puts the sheet's icons into one atlas, row by row, instead of
# one picture per icon
func _save_atlas(sheet: Image, info: Dictionary, columns: Array, rows: Array):
	var names: Array = info["names"]
	var atlas_columns: int = info["atlas_columns"]
	var atlas_rows: int = ceili(names.size() / float(atlas_columns))
	var atlas: Image = Image.create_empty(ICON_SIZE * atlas_columns, ICON_SIZE * atlas_rows, false, Image.FORMAT_RGBA8)
	for i in range(names.size()):
		var column: Vector2i = columns[i % columns.size()]
		var row: Vector2i = rows[i / columns.size()]
		var icon: Image = _cut_cell(sheet, Rect2i(column.x, row.x, column.y - column.x, row.y - row.x))
		atlas.blit_rect(icon, Rect2i(Vector2i.ZERO, icon.get_size()), Vector2i(i % atlas_columns, i / atlas_columns) * ICON_SIZE)
	atlas.save_png(_project_dir.path_join(info["atlas"]))

	print("Saved %d icons (%d x %d grid) to %s" % [names.size(), columns.size(), rows.size(), info["atlas"]])


# The cell without its magenta edges, as a square icon
func _cut_cell(sheet: Image, cell: Rect2i) -> Image:
	var inset: Vector2i = Vector2i(Vector2(cell.size) * INSET)
	var inner: Rect2i = cell.grow_individual(-inset.x, -inset.y, -inset.x, -inset.y)
	var side: int = mini(inner.size.x, inner.size.y)
	var square: Rect2i = Rect2i(inner.position + (inner.size - Vector2i(side, side)) / 2, Vector2i(side, side))
	var icon: Image = sheet.get_region(square)
	icon.resize(ICON_SIZE, ICON_SIZE, Image.INTERPOLATE_LANCZOS)

	return icon


# Points each item at its icon in the item table. Only the icon
# path in that item's line changes.
func _point_items_at_icons(info: Dictionary):
	var csv_path: String = _project_dir.path_join(ITEM_PROPERTIES_PATH)
	var lines: PackedStringArray = FileAccess.get_file_as_string(csv_path).split("\n")
	var changed: int = 0
	for i in range(info["item_ids"].size()):
		var item_id: int = info["item_ids"][i]
		var icon_path: String = "res://%s/%s.png" % [info["dir"], info["names"][i]]
		for line_index in range(lines.size()):
			var line: String = lines[line_index]
			if !line.begins_with("%d," % item_id):
				continue

			var regex: RegEx = RegEx.create_from_string("res://[^\",]*\\.(tres|png)")
			var found: RegExMatch = regex.search(line)
			if found != null && found.get_string() != icon_path:
				lines[line_index] = line.replace(found.get_string(), icon_path)
				changed += 1

	FileAccess.open(csv_path, FileAccess.WRITE).store_string("\n".join(lines))
	print("Pointed %d items at their new icons" % changed)


# Spans [start, end) between the magenta grid lines, along x
# (columns) or y (rows). Same as in import_icons.gd.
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
