extends SceneTree


# Writes docs/ability_icon_prompts.txt: prompts for one unique
# icon per tower ability, aura and active ability (abilities of
# all tiers of a tower share one icon, by their English name),
# plus icons for items whose icon doesn't show what they are.
# Each prompt is complete on its own, with the style.
#
# Also writes tools/icon_art/ability_icon_cells.json: which
# ability goes in which cell of which sheet, for the importer.
#
# Only abilities that aren't done yet are written: once a
# sheet is imported, its abilities have their own icon in
# NEW_ICON_DIR and are left out the next time this runs.
#
# Run with the project:
#   godot --headless --path <project> --script res://tools/icon_art/generate_ability_icon_prompts.gd

const OUT_PATH: String = "res://docs/ability_icon_prompts.txt"
const CELLS_PATH: String = "res://tools/icon_art/ability_icon_cells.json"
# Where the importer puts the new icons, one per ability:
# <kind>_<slug>.tres
const NEW_ICON_DIR: String = "res://resources/icons/ability_unique"
const PER_SHEET: int = 9
const COLUMNS: int = 3
# Most words of an ability's description used in a prompt
const DESCRIPTION_WORDS: int = 14
# Openings left out of descriptions
const FILLER_OPENINGS: Array[String] = ["whenever this tower attacks, it has a chance to ", "whenever this tower hits a creep, it has a chance to ", "each attack has a chance to ", "each attack of this tower has a chance to ", "on attack, this tower has a chance to ", "this tower has a chance to ", "has a chance to ", "this tower "]
# Words a shortened description shouldn't end on
const SMALL_WORDS: Array[String] = ["a", "an", "the", "and", "or", "to", "of", "in", "on", "at", "by", "for", "with", "from", "its", "it", "that", "which", "this", "but", "into", "onto"]
# Data table, kind and the tower table's column listing them
const TABLES: Array = [
	["res://data/ability_properties.csv", "ability", "ability list"],
	["res://data/aura_properties.csv", "aura", "aura list"],
	["res://data/autocast_properties.csv", "autocast", "autocast list"],
]
# Items whose icon shows something else than the item. Item id
# -> what to draw.
const ITEM_FIXES: Dictionary = {
	170: "a cluster of glittering crystallized dragon scales, blue and silver, overlapping like armor, with a faint inner glow",
}

var _tag_regex: RegEx = RegEx.create_from_string("\\[[^\\]]*\\]")
var _number_regex: RegEx = RegEx.create_from_string("[-+]?[0-9]+([.,][0-9]+)?%?")


func _initialize():
#	Ids used by towers, per kind, and which towers use them
	var tower_users: Dictionary = {"ability": {}, "aura": {}, "autocast": {}}
	var file: FileAccess = FileAccess.open("res://data/tower_properties.csv", FileAccess.READ)
	var header: PackedStringArray = file.get_csv_line()
	var family_column: int = header.find("family id")
	while !file.eof_reached():
		var row: PackedStringArray = file.get_csv_line()
		if row.size() < header.size():
			continue
		for table in TABLES:
			var column: int = header.find(table[2])
			for id_text in row[column].split(",", false):
				var id: int = id_text.strip_edges().to_int()
				if !tower_users[table[1]].has(id):
					tower_users[table[1]][id] = {}
				tower_users[table[1]][id][row[family_column]] = row[0]

#	One entry per kind and English name: [kind, name, short
#	description, ids, tower names]
	var entries: Dictionary = {}
	for table in TABLES:
		var kind: String = table[1]
		var data: FileAccess = FileAccess.open(table[0], FileAccess.READ)
		var columns: PackedStringArray = data.get_csv_line()
		var id_column: int = columns.find("id")
		var english_column: int = columns.find("name_english")
		var name_column: int = columns.find("name")
		var short_column: int = columns.find("description_short")
		while !data.eof_reached():
			var row: PackedStringArray = data.get_csv_line()
			if row.size() < columns.size():
				continue
			var id: int = row[id_column].to_int()
			if !tower_users[kind].has(id) || row[english_column].is_empty():
				continue
			var key: String = "%s_%s" % [kind, _slug(row[english_column])]
			if !entries.has(key):
				var display_name: String = TranslationServer.translate(row[name_column]) if !row[name_column].is_empty() else row[english_column]
				var description: String = TranslationServer.translate(row[short_column]) if !row[short_column].is_empty() else ""
				entries[key] = {"kind": kind, "name": display_name, "description": _clean(description), "ids": [], "towers": {}}
			entries[key]["ids"].append(id)
			for family in tower_users[kind][id]:
				entries[key]["towers"][tower_users[kind][id][family]] = true

	var cells: Array = []
	var keys: Array = entries.keys()
	keys.sort()
	for key in keys:
		if ResourceLoader.exists(NEW_ICON_DIR.path_join(key + ".tres")):
			continue
		var entry: Dictionary = entries[key]
		var towers: Array = entry["towers"].keys()
		towers.sort()
		var what: String = entry["name"]
		if !entry["description"].is_empty():
			what += " (%s)" % _short(entry["description"])
		cells.append({"key": key, "kind": entry["kind"], "ids": entry["ids"], "what": what})

	for item_id in ITEM_FIXES:
		var key: String = "item_%d" % item_id
		if ResourceLoader.exists(NEW_ICON_DIR.path_join(key + ".tres")):
			continue
		cells.append({"key": key, "kind": "item", "ids": [item_id], "what": "%s (%s)" % [_item_name(item_id), ITEM_FIXES[item_id]]})

	_write(cells)
	quit()


func _item_name(item_id: int) -> String:
	var items: FileAccess = FileAccess.open("res://data/item_properties.csv", FileAccess.READ)
	items.get_csv_line()
	while !items.eof_reached():
		var row: PackedStringArray = items.get_csv_line()
		if row.size() > 1 && row[0].to_int() == item_id:
			return row[1]

	return ""


func _slug(text: String) -> String:
	var slug: String = ""
	for c in text.to_lower():
		slug += c if (c >= "a" && c <= "z") || (c >= "0" && c <= "9") else "_"
	while slug.contains("__"):
		slug = slug.replace("__", "_")

	return slug.trim_prefix("_").trim_suffix("_")


# Descriptions without color tags and numbers, so the picture
# prompt doesn't invite text
# The first sentence, at most DESCRIPTION_WORDS words, lower
# case start, no full stop
func _short(text: String) -> String:
	var sentence: String = text.get_slice(". ", 0).trim_suffix(".")
#	What the ability does matters for the picture, not when
	for opening in FILLER_OPENINGS:
		if sentence.to_lower().begins_with(opening):
			sentence = sentence.substr(opening.length())
			break
	var words: PackedStringArray = sentence.split(" ", false)
	if words.size() > DESCRIPTION_WORDS:
		words = words.slice(0, DESCRIPTION_WORDS)
#		Don't end on a small word
		while words.size() > 4 && SMALL_WORDS.has(words[-1].to_lower().trim_suffix(",")):
			words = words.slice(0, words.size() - 1)
	var short_text: String = " ".join(words).trim_suffix(",")

	return short_text.left(1).to_lower() + short_text.substr(1)


func _clean(text: String) -> String:
	text = _tag_regex.sub(text, "", true)
	text = _number_regex.sub(text, "", true)
	text = text.replace("\n", " ")
	while text.contains("  "):
		text = text.replace("  ", " ")
	text = text.replace(" .", ".").replace(" ,", ",").replace("by at", "at").strip_edges()

	return text


# NOTE: sheets keep their number once given out (saved in
# CELLS_PATH), so the file names already used stay right.
# Imported sheets are left out of the document, new abilities
# go on new sheets after the last one.
func _write(cells: Array):
	var sheets: Dictionary = {}
	if FileAccess.file_exists(CELLS_PATH):
		sheets = JSON.parse_string(FileAccess.get_file_as_string(CELLS_PATH))
	var placed: Dictionary = {}
	for sheet_name in sheets:
		for cell in sheets[sheet_name]:
			placed[cell["key"]] = true
	var new_cells: Array = cells.filter(func(cell): return !placed.has(cell["key"]))
	var not_done: Dictionary = {}
	for cell in cells:
		not_done[cell["key"]] = true

	var last_number: int = 0
	for sheet_name in sheets:
		last_number = maxi(last_number, sheet_name.get_slice("_", 2).to_int())
	for start in range(0, new_cells.size(), PER_SHEET):
		last_number += 1
		sheets["ability_icons_%02d" % last_number] = new_cells.slice(start, start + PER_SHEET)

	var sheet_names: Array = sheets.keys()
	sheet_names.sort()
	var open_sheets: Array = sheet_names.filter(func(sheet_name): return sheets[sheet_name].any(func(cell): return not_done.has(cell["key"])))

	var text: String = "YOUTD - THE ROGUELIKE: UNIQUE ABILITY ICONS\n"
	text += "============================================\n\n"
	text += "One icon for every tower ability, aura and active ability (all tiers of a\n"
	text += "tower share it), plus items whose icon doesn't fit. %d icons on %d sheets still to make.\n\n" % [cells.size(), open_sheets.size()]
	text += "Make each picture in Gemini with the whole prompt: everything from \">\"\n"
	text += "down to and with \"NO TEXT ANYWHERE!\",\n"
	text += "and save it in art/icons/sheets/ with the file name in the heading\n"
	text += "(PNG or JPG). When sheets are imported, they're removed from this list.\n\n"
	text += "If Gemini writes text or numbers into a picture, or gets the grid wrong,\n"
	text += "ask it again for the same picture.\n\n"

	for sheet_name in open_sheets:
		text += _sheet_prompt(sheet_name, sheets[sheet_name])

	FileAccess.open(OUT_PATH, FileAccess.WRITE).store_string(text)
	FileAccess.open(CELLS_PATH, FileAccess.WRITE).store_string(JSON.stringify(sheets, "\t"))
	print("ABILITY ICONS %d SHEETS %d" % [cells.size(), open_sheets.size()])


# Grid of a sheet: 3x3, or smaller for a last sheet with fewer
# icons (4 icons: 2x2)
static func grid_size(count: int) -> Vector2i:
	if count >= PER_SHEET:
		return Vector2i(COLUMNS, PER_SHEET / COLUMNS)
	var columns: int = ceili(sqrt(count))

	return Vector2i(columns, ceili(count / float(columns)))


# NOTE: short on purpose. With long prompts Gemini lost track
# of the grid and drew extra rows and columns.
func _sheet_prompt(sheet_name: String, cells: Array) -> String:
	var grid: Vector2i = grid_size(cells.size())
	var row_names: Array = ["Top row", "Middle row", "Bottom row"] if grid.y == 3 else ["Top row", "Bottom row"]
	if grid.y == 1:
		row_names = ["The row"]
	var cell_text: String = ""
	for row in range(grid.y):
		var row_cells: Array = cells.slice(row * grid.x, row * grid.x + grid.x)
		cell_text += "%s, left to right: %s. " % [row_names[row], "; ".join(row_cells.map(func(cell): return cell["what"]))]

	var count_text: String = "exactly %d icons, %d rows of %d" % [cells.size(), grid.y, grid.x]
	var prompt: String = "Pictures only, no text anywhere. A square image (1:1, as tall as it is wide) with a sheet of %s, square fantasy game ability icons in a grid, every cell a perfect square, separated by thin solid magenta (#FF00FF) lines with a magenta border. Each icon fills its square: a bold, simple picture of the ability on its own dark blue-grey painted background with a soft colored glow, clear dark outlines, painted shading, in the style of early 2000s fantasy strategy game icons. Show the ability, not a tower. No health bars, no interface elements. %sOnly %s in a square image, nothing more." % [count_text, cell_text, count_text]

	return "--- %s.png ---\n\n> %s\n\nNO TEXT ANYWHERE!\n\n\n" % [sheet_name, prompt]
