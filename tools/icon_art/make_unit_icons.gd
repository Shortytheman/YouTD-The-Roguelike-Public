extends SceneTree


# Makes the tower and creep icons from the new unit art, on a
# dark painted background with a colored glow, like the item
# icons:
# - tower icons (resources/icons/tower_icons/): each tower's
#   first frame, glow in its rarity's color (common green,
#   uncommon blue, rare purple, unique gold), so the rarity
#   shows in the tower stash
# - creep icons (resources/icons/creep_icons/, picked by
#   UnitIcons from category and size): the creep of that size
#   (all categories use the same creeps), glow in a color for
#   the category
# The icons go into new atlases in art/icons/ with the old
# atlases' layout (cells no icon uses stay empty), and the icon
# resources are pointed at them.
#
# Run with the project, then import:
#   godot --headless --path <project> --script res://tools/icon_art/make_unit_icons.gd -- --lan-test=tool
# With "--ability-icons" it makes the copies of tower icons used
# by abilities, see _make_ability_icons().
#   godot --headless --path <project> --import
# ("--lan-test" keeps the game's save files out of it.)
#
# With "--new-towers" it only makes icons for towers that don't
# have one in resources/icons/tower_icons/ yet, in the same
# style, into their own atlas (NEW_TOWER_ATLAS), and points
# the towers at them in data/tower_properties.csv. The other
# icons are left as they are.

const TOWER_ICON_DIR: String = "res://resources/icons/tower_icons"
const CREEP_ICON_DIR: String = "res://resources/icons/creep_icons"
# Like Rarity's colors in the game
const RARITY_COLORS: Dictionary = {
	"common": Color.GREEN,
	"uncommon": Color.ROYAL_BLUE,
	"rare": Color.MEDIUM_PURPLE,
	"unique": Color.GOLD,
}
const CATEGORY_COLORS: Dictionary = {
	"humanoid": Color(0.85, 0.7, 0.45),
	"orc": Color(0.45, 0.8, 0.3),
	"nature": Color(0.3, 0.75, 0.55),
	"magic": Color(0.4, 0.55, 1.0),
	"undead": Color(0.65, 0.35, 0.85),
	"challenge": Color(1.0, 0.3, 0.2),
}
# Creep icon size name -> art/creeps/<folder>/frames.png
const CREEP_SIZES: Dictionary = {"normal": "normal", "mass": "mass", "champion": "champion", "boss": "boss", "air": "air"}
# frames.png is 6 rows of 4 frames, the first is walking
# toward the viewer
const CREEP_FRAME_ROWS: int = 6
const CREEP_FRAME_COLUMNS: int = 4
# The glowing edge of tower icons: from this fraction of the
# way to the border, this strong at the border
const EDGE_GLOW_START: float = 0.72
const EDGE_GLOW_STRENGTH: float = 0.7
const BACKGROUND_DARK: Color = Color(0.04, 0.05, 0.07)
const BACKGROUND_LIGHT: Color = Color(0.13, 0.16, 0.2)

# Atlas for towers added after the original icon atlases, see
# _make_new_tower_icons()
const NEW_TOWER_ATLAS: String = "res://art/icons/tower_icons_new.png"
const ICON_SIZE: int = 128
# Copies of tower icons for abilities, see _make_ability_icons()
const ABILITY_ICON_ATLAS: String = "res://art/icons/ability_tower_icons.png"
const ABILITY_ICON_DIR: String = "res://resources/icons/ability_icons"
const ABILITY_ICON_GLOW: Color = Color(0.55, 0.62, 0.75)
const ABILITY_ICON_USERS: Array[String] = [
	"res://data/ability_properties.csv",
	"res://data/aura_properties.csv",
	"res://data/autocast_properties.csv",
	"res://data/wave_special_properties.csv",
	"res://data/wisdom_upgrades.csv",
]
const NEW_TOWER_ATLAS_COLUMNS: int = 8

# Old atlas path -> new atlas image
var _atlases: Dictionary = {}


func _initialize():
	if OS.get_cmdline_user_args().has("--new-towers"):
		print("NEW TOWER ICONS %d" % _make_new_tower_icons())
		quit()

		return

	if OS.get_cmdline_user_args().has("--challenge-icons"):
		print("CHALLENGE CREEP ICONS %d" % _make_challenge_creep_icons())
		quit()

		return

	if OS.get_cmdline_user_args().has("--ability-icons"):
		print("ABILITY ICONS %d" % _make_ability_icons())
		quit()

		return

	var tower_count: int = _make_tower_icons()
	var creep_count: int = _make_creep_icons()
	for old_path in _atlases:
		_atlases[old_path].save_png(ProjectSettings.globalize_path("res://art/icons/%s" % old_path.get_file()))
	print("TOWER ICONS %d CREEP ICONS %d" % [tower_count, creep_count])
	quit()


func _make_tower_icons() -> int:
#	Icon -> [sprite scene, rarity, tier] of the tower's lowest
#	tier
	var towers: Dictionary = {}
	var file: FileAccess = FileAccess.open("res://data/tower_properties.csv", FileAccess.READ)
	var header: PackedStringArray = file.get_csv_line()
	var tier_column: int = header.find("tier")
	var rarity_column: int = header.find("rarity")
	var icon_column: int = header.find("icon path")
	var sprite_column: int = header.find("sprite path")
	while !file.eof_reached():
		var row: PackedStringArray = file.get_csv_line()
		if row.size() <= sprite_column:
			continue
		var icon: String = row[icon_column]
		var tier: int = row[tier_column].to_int()
		if !towers.has(icon) || tier < towers[icon][2]:
			towers[icon] = [row[sprite_column], row[rarity_column], tier]

	var count: int = 0
	for icon_file in DirAccess.get_files_at(TOWER_ICON_DIR):
		if !icon_file.ends_with(".tres"):
			continue
		var icon_path: String = TOWER_ICON_DIR.path_join(icon_file)
		if !towers.has(icon_path):
			print("NO TOWER USES %s" % icon_path)
			continue
		var frame: Image = _load_first_frame(towers[icon_path][0])
		if frame == null:
			print("NO ART FOR %s" % icon_path)
			continue
#		The front of the stone platform is cut off at the icon's
#		bottom edge, so the tower itself is bigger
		frame = frame.get_region(Rect2i(0, 0, frame.get_width(), int(frame.get_height() * 0.85)))
		var glow: Color = RARITY_COLORS.get(towers[icon_path][1], Color.GRAY)
		if _place_icon(icon_path, frame, glow, true):
			count += 1

	return count


func _make_creep_icons() -> int:
	var frames: Dictionary = {}
	for size_name in CREEP_SIZES:
		var sheet: Image = Image.load_from_file(ProjectSettings.globalize_path("res://art/creeps/%s/frames.png" % CREEP_SIZES[size_name]))
		sheet.convert(Image.FORMAT_RGBA8)
		var frame_size: Vector2i = Vector2i(sheet.get_width() / CREEP_FRAME_COLUMNS, sheet.get_height() / CREEP_FRAME_ROWS)
		var frame: Image = sheet.get_region(Rect2i(Vector2i.ZERO, frame_size))
		frames[size_name] = frame.get_region(frame.get_used_rect())

	var count: int = 0
	for icon_file in DirAccess.get_files_at(CREEP_ICON_DIR):
		if !icon_file.ends_with(".tres"):
			continue
#		<category>_<size>.tres
		var parts: PackedStringArray = icon_file.get_basename().split("_")
		var category: String = parts[0]
		var size_name: String = parts[-1]
		if !frames.has(size_name):
			print("NO CREEP ART FOR %s" % icon_file)
			continue
		var glow: Color = CATEGORY_COLORS.get(category, Color.GRAY)
		if _place_icon(CREEP_ICON_DIR.path_join(icon_file), frames[size_name], glow):
			count += 1

	return count


# Challenge creeps have their own art (art/creeps/challenge_*),
# so their icons get their own atlas: the creep icon atlas is
# full. Run with "-- --challenge-icons".
func _make_challenge_creep_icons() -> int:
	var atlas_file: String = "creep_icons_challenge.png"
	var size_list: Array[String] = ["boss", "mass"]
	var atlas: Image = Image.create_empty(ICON_SIZE * size_list.size(), ICON_SIZE, false, Image.FORMAT_RGBA8)
	var count: int = 0
	for i in range(size_list.size()):
		var size_name: String = size_list[i]
		var sheet: Image = Image.load_from_file(ProjectSettings.globalize_path("res://art/creeps/challenge_%s/frames.png" % size_name))
		sheet.convert(Image.FORMAT_RGBA8)
		var frame_size: Vector2i = Vector2i(sheet.get_width() / CREEP_FRAME_COLUMNS, sheet.get_height() / CREEP_FRAME_ROWS)
		var frame: Image = sheet.get_region(Rect2i(Vector2i.ZERO, frame_size))
		frame = frame.get_region(frame.get_used_rect())
		var icon: Image = _make_icon(frame, Vector2i(ICON_SIZE, ICON_SIZE), CATEGORY_COLORS["challenge"], false)
		atlas.blit_rect(icon, Rect2i(Vector2i.ZERO, icon.get_size()), Vector2i(i * ICON_SIZE, 0))

		var icon_path: String = CREEP_ICON_DIR.path_join("challenge_challenge_%s.tres" % size_name)
		var text: String = FileAccess.get_file_as_string(icon_path)
		text = RegEx.create_from_string("path=\"res://(?:assets|art)/icons/[a-z_]+\\.png\"").sub(text, "path=\"res://art/icons/%s\"" % atlas_file)
		text = RegEx.create_from_string("region = Rect2\\([^)]*\\)").sub(text, "region = Rect2(%d, 0, %d, %d)" % [i * ICON_SIZE, ICON_SIZE, ICON_SIZE])
		FileAccess.open(icon_path, FileAccess.WRITE).store_string(text)
		count += 1

	atlas.save_png(ProjectSettings.globalize_path("res://art/icons/%s" % atlas_file))

	return count


# Paints the icon into the new copy of the icon's atlas, at its
# region, and points the icon resource at the new atlas
func _place_icon(icon_path: String, picture: Image, glow: Color, glowing_edge: bool = false) -> bool:
	var text: String = FileAccess.get_file_as_string(icon_path)
	var ext_regex: RegEx = RegEx.create_from_string("\\[ext_resource type=\"Texture2D\"[^\\]]*path=\"res://(?:assets|art)/icons/([a-z_]+\\.png)\"([^\\]]*)\\]")
	var ext_match: RegExMatch = ext_regex.search(text)
	var region_match: RegExMatch = RegEx.create_from_string("region = Rect2\\(([0-9.]+), ([0-9.]+), ([0-9.]+), ([0-9.]+)\\)").search(text)
	if ext_match == null || region_match == null:
		print("CAN'T READ %s" % icon_path)
		return false

	var atlas_file: String = ext_match.get_string(1)
	var old_path: String = "res://assets/icons/%s" % atlas_file
	if !_atlases.has(old_path):
#		The size of the old atlas (or of the new one when this was
#		run before)
		var size_from: String = "res://art/icons/%s" % atlas_file
		if !FileAccess.file_exists(size_from):
			size_from = old_path
		var size: Vector2i = Image.load_from_file(ProjectSettings.globalize_path(size_from)).get_size()
		_atlases[old_path] = Image.create_empty(size.x, size.y, false, Image.FORMAT_RGBA8)
	var region: Rect2i = Rect2i(int(region_match.get_string(1).to_float()), int(region_match.get_string(2).to_float()), int(region_match.get_string(3).to_float()), int(region_match.get_string(4).to_float()))
	var icon: Image = _make_icon(picture, region.size, glow, glowing_edge)
	_atlases[old_path].blit_rect(icon, Rect2i(Vector2i.ZERO, region.size), region.position)

	text = text.replace(ext_match.get_string(0), "[ext_resource type=\"Texture2D\" path=\"res://art/icons/%s\"%s]" % [atlas_file, ext_match.get_string(2)])
	FileAccess.open(icon_path, FileAccess.WRITE).store_string(text)

	return true


# Icons for tower families whose icon isn't a tower icon yet:
# all of them go into NEW_TOWER_ATLAS (made again every time),
# each gets resources/icons/tower_icons/<family>.tres and every
# tier of the family is pointed at it
func _make_new_tower_icons() -> int:
	var csv_path: String = ProjectSettings.globalize_path("res://data/tower_properties.csv")
	var csv_text: String = FileAccess.get_file_as_string(csv_path)
	var file: FileAccess = FileAccess.open("res://data/tower_properties.csv", FileAccess.READ)
	var header: PackedStringArray = file.get_csv_line()
	var tier_column: int = header.find("tier")
	var rarity_column: int = header.find("rarity")
	var icon_column: int = header.find("icon path")
	var sprite_column: int = header.find("sprite path")

#	Family slug -> [sprite scene, rarity, old icon path] of the
#	tower's first tier. Families already in the new atlas are
#	made again too, so the atlas keeps all of them.
	var families: Dictionary = {}
	var family_order: Array = []
	while !file.eof_reached():
		var row: PackedStringArray = file.get_csv_line()
		if row.size() <= sprite_column || row[tier_column] != "1":
			continue
		var icon: String = row[icon_column]
		var slug: String = row[sprite_column].get_file().get_basename()
		slug = slug.substr(0, slug.rfind("_"))
		var own_icon: String = TOWER_ICON_DIR.path_join(slug + ".tres")
		var has_old_icon: bool = icon.begins_with(TOWER_ICON_DIR) && !FileAccess.get_file_as_string(icon).contains(NEW_TOWER_ATLAS)
		if has_old_icon:
			continue
		families[slug] = [row[sprite_column], row[rarity_column], icon, own_icon]
		family_order.append(slug)

	var rows: int = ceili(family_order.size() / float(NEW_TOWER_ATLAS_COLUMNS))
	var atlas: Image = Image.create_empty(ICON_SIZE * NEW_TOWER_ATLAS_COLUMNS, ICON_SIZE * maxi(rows, 1), false, Image.FORMAT_RGBA8)
	var count: int = 0
	for i in family_order.size():
		var slug: String = family_order[i]
		var frame: Image = _load_first_frame(families[slug][0])
		if frame == null:
			print("NO ART FOR %s" % slug)
			continue
#		Same as _make_tower_icons()
		frame = frame.get_region(Rect2i(0, 0, frame.get_width(), int(frame.get_height() * 0.85)))
		var glow: Color = RARITY_COLORS.get(families[slug][1], Color.GRAY)
		var icon: Image = _make_icon(frame, Vector2i(ICON_SIZE, ICON_SIZE), glow, true)
		var cell: Vector2i = Vector2i(i % NEW_TOWER_ATLAS_COLUMNS, i / NEW_TOWER_ATLAS_COLUMNS) * ICON_SIZE
		atlas.blit_rect(icon, Rect2i(Vector2i.ZERO, icon.get_size()), cell)

		var own_icon: String = families[slug][3]
		var tres: String = "[gd_resource type=\"AtlasTexture\" load_steps=2 format=3]

"
		tres += "[ext_resource type=\"Texture2D\" path=\"%s\" id=\"1_atlas\"]

" % NEW_TOWER_ATLAS
		tres += "[resource]
atlas = ExtResource(\"1_atlas\")
region = Rect2(%d, %d, %d, %d)
" % [cell.x, cell.y, ICON_SIZE, ICON_SIZE]
		FileAccess.open(own_icon, FileAccess.WRITE).store_string(tres)

#		Every tier of the family used the old icon
		var old_icon: String = families[slug][2]
		if old_icon != own_icon:
			var lines: PackedStringArray = csv_text.split("
")
			for line_index in lines.size():
				if lines[line_index].contains("tower_sprites/%s_" % slug):
					lines[line_index] = lines[line_index].replace(old_icon, own_icon)
			csv_text = "
".join(lines)
		count += 1

	atlas.save_png(ProjectSettings.globalize_path(NEW_TOWER_ATLAS))
	FileAccess.open(csv_path, FileAccess.WRITE).store_string(csv_text)

	return count


# Abilities, auras, creep specials and wisdom upgrades that use a
# tower's icon get their own copy of it: the same tower art, with
# a neutral glow and no rarity-colored edge, so they don't look
# like a tower of some rarity. All copies go into
# ABILITY_ICON_ATLAS (made again every time), each gets
# ABILITY_ICON_DIR/<name>.tres, and the data files are pointed at
# them.
func _make_ability_icons() -> int:
#	Tower icon -> sprite scene of the tower's lowest tier
	var tower_art: Dictionary = {}
	var file: FileAccess = FileAccess.open("res://data/tower_properties.csv", FileAccess.READ)
	var header: PackedStringArray = file.get_csv_line()
	var tier_column: int = header.find("tier")
	var icon_column: int = header.find("icon path")
	var sprite_column: int = header.find("sprite path")
	var lowest_tier: Dictionary = {}
	while !file.eof_reached():
		var row: PackedStringArray = file.get_csv_line()
		if row.size() <= sprite_column:
			continue
		var tier: int = row[tier_column].to_int()
		if !tower_art.has(row[icon_column]) || tier < lowest_tier[row[icon_column]]:
			tower_art[row[icon_column]] = row[sprite_column]
			lowest_tier[row[icon_column]] = tier

	var icon_regex: RegEx = RegEx.create_from_string("res://resources/icons/(?:tower_icons|ability_icons)/([a-z0-9_]+)\\.tres")
	var used: Dictionary = {}
	var texts: Dictionary = {}
	for data_file in ABILITY_ICON_USERS:
		var text: String = FileAccess.get_file_as_string(data_file)
		texts[data_file] = text
		for m in icon_regex.search_all(text):
			used[m.get_string(1)] = true

	var names: Array = used.keys()
	names.sort()
	var rows: int = ceili(names.size() / float(NEW_TOWER_ATLAS_COLUMNS))
	var atlas: Image = Image.create_empty(ICON_SIZE * NEW_TOWER_ATLAS_COLUMNS, ICON_SIZE * maxi(rows, 1), false, Image.FORMAT_RGBA8)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(ABILITY_ICON_DIR))
	var count: int = 0
	for i in names.size():
		var icon_name: String = names[i]
		var tower_icon: String = TOWER_ICON_DIR.path_join(icon_name + ".tres")
		var frame: Image = _load_first_frame(tower_art.get(tower_icon, ""))
		if frame == null:
			print("NO ART FOR %s" % icon_name)
			continue
#		Same as _make_tower_icons()
		frame = frame.get_region(Rect2i(0, 0, frame.get_width(), int(frame.get_height() * 0.85)))
		var icon: Image = _make_icon(frame, Vector2i(ICON_SIZE, ICON_SIZE), ABILITY_ICON_GLOW, false)
		var cell: Vector2i = Vector2i(i % NEW_TOWER_ATLAS_COLUMNS, i / NEW_TOWER_ATLAS_COLUMNS) * ICON_SIZE
		atlas.blit_rect(icon, Rect2i(Vector2i.ZERO, icon.get_size()), cell)

		var tres: String = "[gd_resource type=\"AtlasTexture\" load_steps=2 format=3]\n\n"
		tres += "[ext_resource type=\"Texture2D\" path=\"%s\" id=\"1_atlas\"]\n\n" % ABILITY_ICON_ATLAS
		tres += "[resource]\natlas = ExtResource(\"1_atlas\")\nregion = Rect2(%d, %d, %d, %d)\n" % [cell.x, cell.y, ICON_SIZE, ICON_SIZE]
		FileAccess.open(ABILITY_ICON_DIR.path_join(icon_name + ".tres"), FileAccess.WRITE).store_string(tres)
		count += 1

	atlas.save_png(ProjectSettings.globalize_path(ABILITY_ICON_ATLAS))
	for data_file in texts:
		var text: String = texts[data_file].replace("res://resources/icons/tower_icons/", ABILITY_ICON_DIR + "/")
		FileAccess.open(data_file, FileAccess.WRITE).store_string(text)

	return count


# The first texture of the tower's sprite scene
func _load_first_frame(scene_path: String) -> Image:
	if !FileAccess.file_exists(scene_path):
		return null
	var text: String = FileAccess.get_file_as_string(scene_path)
	var id: String = ""
	for line in text.split("\n"):
		if line.begins_with("texture = ExtResource(\""):
			id = line.get_slice("\"", 1)
			break
	if id.is_empty():
		return null
	var path_match: RegExMatch = RegEx.create_from_string("path=\"([^\"]+)\" id=\"%s\"" % id).search(text)
	if path_match == null:
		return null
	var image: Image = Image.load_from_file(ProjectSettings.globalize_path(path_match.get_string(1)))
	image.convert(Image.FORMAT_RGBA8)

	return image.get_region(image.get_used_rect())


# The picture on a dark background with a soft glow behind it,
# as big as fits, standing on the bottom edge. A glowing edge
# also tints the icon's border in the glow color, over the
# picture, so the color shows even when the picture covers the
# background (the tower's rarity in the tower stash).
func _make_icon(picture: Image, size: Vector2i, glow: Color, glowing_edge: bool) -> Image:
#	Drawn big, then scaled down for smooth edges
	var work_size: int = 256
	var icon: Image = Image.create_empty(work_size, work_size, false, Image.FORMAT_RGBA8)
	var center: Vector2 = Vector2(work_size / 2.0, work_size * 0.48)
	for y in range(work_size):
		for x in range(work_size):
			var distance: float = Vector2(x, y).distance_to(center) / (work_size * 0.62)
			var color: Color = BACKGROUND_LIGHT.lerp(BACKGROUND_DARK, clampf(distance, 0.0, 1.0))
			color = color.lerp(glow, clampf(0.55 - distance, 0.0, 0.55) * 0.6)
			icon.set_pixel(x, y, color)

	var space: float = work_size * 0.98
	var s: float = minf(space / picture.get_width(), space / picture.get_height())
	var scaled: Image = picture.duplicate()
	scaled.resize(maxi(1, roundi(picture.get_width() * s)), maxi(1, roundi(picture.get_height() * s)), Image.INTERPOLATE_LANCZOS)
	var position: Vector2i = Vector2i((work_size - scaled.get_width()) / 2, work_size - scaled.get_height())
	icon.blend_rect(scaled, Rect2i(Vector2i.ZERO, scaled.get_size()), position)
	if glowing_edge:
		var half: float = work_size / 2.0
		for y in range(work_size):
			for x in range(work_size):
				var edge_distance: float = maxf(absf(x + 0.5 - half), absf(y + 0.5 - half)) / half
				var strength: float = smoothstep(EDGE_GLOW_START, 1.0, edge_distance) * EDGE_GLOW_STRENGTH
				if strength > 0.0:
					icon.set_pixel(x, y, icon.get_pixel(x, y).lerp(glow, strength))
	icon.resize(size.x, size.y, Image.INTERPOLATE_LANCZOS)

	return icon
