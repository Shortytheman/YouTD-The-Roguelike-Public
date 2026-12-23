extends SceneTree


# Imports the interface sheets from art/ui/sheets/ (parts 1 and
# 2 of docs/remaining_art_prompts.txt) in place of the old
# interface art in assets/hud/ and assets/misc/:
# - hud_atlas.png (panels, buttons, slots): every region the
#   game uses gets new art of the same size, in a new atlas
#   art/ui/hud_atlas.png. Frames are 9-sliced so their corners
#   fit the texture margins the theme already uses. Files that
#   use the old atlas get the new path and regions.
# - misc3.png and checkbox.png (small symbols): the new symbols
#   at the old places, same layout. The close X and the sort
#   triangle are drawn here, the sell button uses the gold icon.
#   Cells nothing uses stay empty.
# - horadric cube, cast cursor, blood pool: new images.
# - tower tier badges from art/icons/sheets/tier_badges (part 4
#   of the prompts).
#
# Run with the project, then import:
#   godot --headless --path <project> --script res://tools/ui_art/import_ui_art.gd
#   godot --headless --path <project> --import

const SHEETS_DIR: String = "art/ui/sheets"
const OUT_DIR: String = "art/ui"
const ICON_SHEETS_DIR: String = "art/icons/sheets"
const OLD_HUD_ATLAS: String = "res://assets/hud/hud_atlas.png"
const OLD_MISC3: String = "res://assets/hud/misc3.png"
const OLD_CHECKBOX: String = "res://assets/hud/checkbox.png"
const OLD_CUBE: String = "res://assets/hud/horadric_cube.png"
const OLD_CURSOR: String = "res://assets/misc/cast_cursor.png"
const OLD_BLOOD_POOL: String = "res://assets/misc/creep_blood_pool.png"
const OLD_TIER_ATLAS: String = "res://assets/icons/tier_icons_m.png"
const TIER_RARITIES: Array[String] = ["common", "uncommon", "rare", "unique"]
const TIER_COUNT: int = 7

const RARITY_COLORS: Array[Color] = [Color.GREEN, Color.ROYAL_BLUE, Color.MEDIUM_PURPLE, Color.GOLD]
const PURPLE_HUE: float = 0.75

# Pictures on each sheet, row by row
const PANEL_LARGE: int = 0
const PANEL_MEDIUM: int = 1
const PANEL_SMALL: int = 2
const BUTTON_WIDE: int = 0
const BUTTON_WIDE_HOVER: int = 1
const BUTTON_ROUND: int = 2
const BUTTON_ROUND_HOVER: int = 5
# ui_slots: row 1 grey, green, blue, gold rims, row 2 the same
# lit up, row 3 empty, disabled, grey glow, gold glow
const SLOT_GREEN: int = 1
const SLOT_BLUE: int = 2
const SLOT_GOLD: int = 3
const SLOT_HOVER: int = 4
const SLOT_EMPTY: int = 8
const SLOT_GREY_GLOW: int = 10
const SLOT_GOLD_GLOW: int = 11

var _project_dir: String
# Sheet name -> pictures, row by row, magenta removed
var _pictures: Dictionary = {}


func _initialize():
	_project_dir = ProjectSettings.globalize_path("res://")
	for sheet in ["ui_panels", "ui_buttons", "ui_slots", "ui_small_icons", "game_pictures"]:
		if _get_pictures(sheet).is_empty():
			print("MISSING %s" % sheet)
			quit()
			return

	_make_hud_atlas()
	_make_misc3()
	_make_checkbox()
	_make_singles()
	_make_tier_badges()

	quit()


#########################
###     hud_atlas     ###
#########################

func _make_hud_atlas():
	var panels: Array = _get_pictures("ui_panels")
	var buttons: Array = _get_pictures("ui_buttons")
	var slots: Array = _get_pictures("ui_slots")
	var small_icons: Array = _get_pictures("ui_small_icons")

#	Rarity slots: the game's rarity colors are green, blue,
#	purple and gold
	var rarity_slots: Array = [slots[SLOT_GREEN], slots[SLOT_BLUE], _with_hue(slots[SLOT_BLUE], PURPLE_HUE), slots[SLOT_GOLD]]
	var rarity_hover_slots: Array = [slots[SLOT_HOVER + 1], slots[SLOT_HOVER + 2], _with_hue(slots[SLOT_HOVER + 2], PURPLE_HUE), slots[SLOT_HOVER + 3]]
	var rarity_backgrounds: Array = []
	for i in range(3):
		rarity_backgrounds.append(_tinted(slots[SLOT_GREY_GLOW], RARITY_COLORS[i]))
	rarity_backgrounds.append(slots[SLOT_GOLD_GLOW])

#	Old region -> new picture. Margins are the texture margins
#	the theme uses with that region.
	var regions: Array = [
#		Lock laid over towers that can't be built yet and
#		locked items, see-through like the old one
		[Rect2i(10, 11, 110, 109), _make_lock_overlay(Vector2i(110, 109))],
		[Rect2i(130, 3, 124, 124), rarity_slots[0]],
		[Rect2i(260, 3, 124, 124), rarity_slots[1]],
		[Rect2i(390, 3, 124, 124), rarity_slots[2]],
		[Rect2i(519, 2, 124, 124), rarity_slots[3]],
		[Rect2i(130, 311, 124, 124), rarity_hover_slots[0]],
		[Rect2i(260, 311, 124, 124), rarity_hover_slots[1]],
		[Rect2i(390, 310, 124, 124), rarity_hover_slots[2]],
		[Rect2i(519, 310, 124, 124), rarity_hover_slots[3]],
		[Rect2i(139, 451, 108, 108), _nine_slice(rarity_backgrounds[0], 0.2, Vector2i(108, 108), 17)],
		[Rect2i(270, 450, 108, 108), _nine_slice(rarity_backgrounds[1], 0.2, Vector2i(108, 108), 17)],
		[Rect2i(397, 450, 108, 108), _nine_slice(rarity_backgrounds[2], 0.2, Vector2i(108, 108), 17)],
		[Rect2i(529, 450, 108, 108), _nine_slice(rarity_backgrounds[3], 0.2, Vector2i(108, 108), 17)],
		[Rect2i(790, 443, 124, 124), _nine_slice(slots[SLOT_EMPTY], 0.12, Vector2i(124, 124), 14)],
		[Rect2i(790, 74, 48, 48), buttons[BUTTON_ROUND]],
		[Rect2i(790, 11, 48, 48), buttons[BUTTON_ROUND_HOVER]],
		[Rect2i(853, 74, 48, 48), _nine_slice(buttons[BUTTON_WIDE], 0.16, Vector2i(48, 48), 11)],
		[Rect2i(853, 11, 48, 48), _nine_slice(buttons[BUTTON_WIDE_HOVER], 0.16, Vector2i(48, 48), 11)],
		[Rect2i(915, 6, 119, 119), small_icons[9]],
		[Rect2i(1094, 4, 167, 169), _nine_slice(panels[PANEL_LARGE], 0.15, Vector2i(167, 169), 40)],
		[Rect2i(1266, 5, 167, 169), _nine_slice(panels[PANEL_LARGE], 0.15, Vector2i(167, 169), 40)],
		[Rect2i(1095, 180, 176, 178), _nine_slice(panels[PANEL_LARGE], 0.15, Vector2i(176, 178), 40)],
		[Rect2i(1105, 367, 156, 176), _nine_slice(panels[PANEL_LARGE], 0.15, Vector2i(156, 176), 30)],
		[Rect2i(1283, 192, 139, 141), _nine_slice(panels[PANEL_MEDIUM], 0.15, Vector2i(139, 141), 14)],
		[Rect2i(1275, 219, 139, 154), _nine_slice(panels[PANEL_MEDIUM], 0.15, Vector2i(139, 154), 14)],
		[Rect2i(1, 136, 1087, 161), _make_stash_background(Vector2i(1087, 161))],
	]

#	Some old regions overlap, so the new atlas has its own
#	layout: rows of pictures, 2px apart
	var atlas: Image = Image.create_empty(2048, 1024, false, Image.FORMAT_RGBA8)
	var region_map: Dictionary = {}
	var cursor: Vector2i = Vector2i.ZERO
	var row_height: int = 0
	for entry in regions:
		var old_rect: Rect2i = entry[0]
		var picture: Image = entry[1].duplicate()
		if picture.get_size() != old_rect.size:
			picture.resize(old_rect.size.x, old_rect.size.y, Image.INTERPOLATE_LANCZOS)
		if cursor.x + old_rect.size.x > atlas.get_width():
			cursor = Vector2i(0, cursor.y + row_height + 2)
			row_height = 0
		atlas.blit_rect(picture, Rect2i(Vector2i.ZERO, old_rect.size), cursor)
		region_map[old_rect] = Rect2i(cursor, old_rect.size)
		cursor.x += old_rect.size.x + 2
		row_height = maxi(row_height, old_rect.size.y)
	atlas = atlas.get_region(Rect2i(0, 0, atlas.get_width(), cursor.y + row_height))
	atlas.save_png(_project_dir.path_join(OUT_DIR).path_join("hud_atlas.png"))

	for path in _find_users(OLD_HUD_ATLAS):
		_remap_hud_atlas_user(path, region_map)


# Points a file at the new hud atlas and moves the regions of
# its atlas textures that use it. Regions already in the new
# layout are left alone, so this can run again.
func _remap_hud_atlas_user(path: String, region_map: Dictionary):
	var new_path: String = "res://%s/hud_atlas.png" % OUT_DIR
	var text: String = FileAccess.get_file_as_string(path)
	var ext_regex: RegEx = RegEx.create_from_string("\\[ext_resource type=\"Texture2D\"[^\\]]*path=\"(?:%s|%s)\" id=\"([^\"]+)\"\\]" %[OLD_HUD_ATLAS, new_path])
	var ext_match: RegExMatch = ext_regex.search(text)
	var id: String = ext_match.get_string(1)
	text = text.replace(ext_match.get_string(0), "[ext_resource type=\"Texture2D\" path=\"%s\" id=\"%s\"]" % [new_path, id])

	var new_rects: Array = region_map.values()
#	"atlas = ExtResource(id)" followed by its region. Some
#	files have Windows line endings.
	var region_regex: RegEx = RegEx.create_from_string("atlas = ExtResource\\(\"%s\"\\)(\\r?\\n)region = Rect2\\(([0-9.]+), ([0-9.]+), ([0-9.]+), ([0-9.]+)\\)" % id)
	for m in region_regex.search_all(text):
		var rect: Rect2i = Rect2i(int(m.get_string(2).to_float()), int(m.get_string(3).to_float()), int(m.get_string(4).to_float()), int(m.get_string(5).to_float()))
		if new_rects.has(rect):
			continue
		if !region_map.has(rect):
			print("NO NEW ART FOR %s IN %s" % [rect, path])
			continue
		var new_rect: Rect2i = region_map[rect]
		text = text.replace(m.get_string(0), "atlas = ExtResource(\"%s\")%sregion = Rect2(%d, %d, %d, %d)" % [id, m.get_string(1), new_rect.position.x, new_rect.position.y, new_rect.size.x, new_rect.size.y])
	FileAccess.open(path, FileAccess.WRITE).store_string(text)
	print("  %s" % path)


# Gold shapes with a dark outline, like the other symbols. The
# picture is drawn 4 times bigger and scaled down for smooth
# edges.
func _draw_shape(polygons: Array, size: int) -> Image:
	var scale: int = 4
	var big: Image = Image.create_empty(size * scale, size * scale, false, Image.FORMAT_RGBA8)
	var outlines: Array = []
	for polygon in polygons:
		outlines.append_array(Geometry2D.offset_polygon(polygon, 5))
	for y in range(size * scale):
		for x in range(size * scale):
			var point: Vector2 = Vector2(x, y) / scale
			var in_shape: bool = polygons.any(func(polygon: PackedVector2Array) -> bool: return Geometry2D.is_point_in_polygon(point, polygon))
			if in_shape:
#				Light at the top left, darker toward the bottom right
				var shade: float = clampf((point.x + point.y) / (size * 2.0), 0.0, 1.0)
				big.set_pixel(x, y, Color(1.0, 0.85, 0.45).lerp(Color(0.7, 0.45, 0.15), shade))
			elif outlines.any(func(polygon: PackedVector2Array) -> bool: return Geometry2D.is_point_in_polygon(point, polygon)):
				big.set_pixel(x, y, Color(0.1, 0.07, 0.04))
	big.resize(size, size, Image.INTERPOLATE_LANCZOS)

	return big


# The bright object of an icon, cut out of its dark background
# by brightness
func _cut_out_icon(icon: Image) -> Image:
	var result: Image = icon.duplicate()
	for y in range(result.get_height()):
		for x in range(result.get_width()):
			var color: Color = result.get_pixel(x, y)
			color.a = clampf((maxf(color.r, maxf(color.g, color.b)) - 0.3) / 0.2, 0.0, 1.0)
			result.set_pixel(x, y, color)

	return _trim(result)


# Half see-through dark square with a padlock
func _make_lock_overlay(size: Vector2i) -> Image:
	var padlock: Image = _cut_out_icon(_get_icon_cell("icons_17", 5))

	var result: Image = Image.create_empty(size.x, size.y, false, Image.FORMAT_RGBA8)
	result.fill(Color(0, 0, 0, 0.5))
	var side: int = int(mini(size.x, size.y) * 0.5)
	_paste_fitted_over(result, padlock, Rect2i((size - Vector2i(side, side)) / 2, Vector2i(side, side)))

	return result


# The leather background, made to tile sideways (the stash
# panel tiles it)
func _make_stash_background(size: Vector2i) -> Image:
	var image: Image = _load_sheet("ui_stash_background")
#	Inside the wooden frame and the dark edges
	var inner: Rect2i = Rect2i(Vector2i(image.get_size() * 0.12), Vector2i(image.get_size() * 0.76))
	var fade: int = size.x / 8
	var band_size: Vector2i = Vector2i(size.x + fade, size.y)
	var height: int = int(inner.size.x * band_size.y / float(band_size.x))
	var band: Image = image.get_region(Rect2i(inner.position.x, inner.get_center().y - height / 2, inner.size.x, height))
	band.resize(band_size.x, band_size.y, Image.INTERPOLATE_LANCZOS)

#	The band is longer by the fade, its end fades into its
#	start, so the right edge continues into the left edge
	var result: Image = band.get_region(Rect2i(Vector2i.ZERO, size))
	for x in range(fade):
		var weight: float = x / float(fade)
		for y in range(size.y):
			result.set_pixel(x, y, band.get_pixel(size.x + x, y).lerp(band.get_pixel(x, y), weight))

	return result


#########################
###   misc3, checkbox  ###
#########################

func _make_misc3():
	var small_icons: Array = _get_pictures("ui_small_icons")
#	Only the cells the game uses get a picture, the rest stay
#	empty
	var atlas: Image = Image.create_empty(1024, 512, false, Image.FORMAT_RGBA8)
#	Old cell -> picture on ui_small_icons
	var cells: Dictionary = {
		Vector2i(384, 128): 0,
		Vector2i(768, 384): 1,
		Vector2i(896, 384): 2,
		Vector2i(256, 256): 3,
		Vector2i(0, 128): 4,
		Vector2i(0, 256): 5,
		Vector2i(256, 384): 6,
		Vector2i(0, 384): 7,
		Vector2i(128, 384): 8,
	}
	for cell in cells:
		_paste_fitted(atlas, small_icons[cells[cell]], Rect2i(cell, Vector2i(128, 128)), 8)
#	Level badge behind the tower level: the plain bronze shield
	_paste_fitted(atlas, small_icons[5], Rect2i(768, 128, 128, 128), 8)
#	Sell button: the gold from the gold icon
	_paste_fitted(atlas, _cut_out_icon(_get_icon_cell("icons_15", 16)), Rect2i(128, 256, 128, 128), 10)
#	Close button: an X
	var x_arms: Array = []
	for angle in [PI / 4, -PI / 4]:
		var arm: PackedVector2Array = PackedVector2Array([Vector2(-50, -13), Vector2(50, -13), Vector2(50, 13), Vector2(-50, 13)])
		x_arms.append(Transform2D(angle, Vector2(64, 64)) * arm)
	atlas.blit_rect(_draw_shape(x_arms, 128), Rect2i(0, 0, 128, 128), Vector2i(896, 0))
#	Sort button: a triangle pointing down
	var triangle: PackedVector2Array = PackedVector2Array([Vector2(16, 30), Vector2(112, 30), Vector2(64, 104)])
	atlas.blit_rect(_draw_shape([triangle], 128), Rect2i(0, 0, 128, 128), Vector2i(512, 128))
	atlas.save_png(_project_dir.path_join(OUT_DIR).path_join("misc3.png"))
	for path in _find_users(OLD_MISC3):
		_replace_path(path, OLD_MISC3, "res://%s/misc3.png" % OUT_DIR)


func _make_checkbox():
	var small_icons: Array = _get_pictures("ui_small_icons")
	var atlas: Image = Image.create_empty(64, 32, false, Image.FORMAT_RGBA8)
	_paste_fitted(atlas, small_icons[10], Rect2i(0, 0, 32, 32), 2)
	_paste_fitted(atlas, small_icons[11], Rect2i(32, 0, 32, 32), 2)
	atlas.save_png(_project_dir.path_join(OUT_DIR).path_join("checkbox.png"))
	for path in _find_users(OLD_CHECKBOX):
		_replace_path(path, OLD_CHECKBOX, "res://%s/checkbox.png" % OUT_DIR)


# Tier badges (resources/icons/tier_icons/<rarity>_<tier>.tres,
# picked by UnitIcons): art/icons/sheets/tier_badges has a row
# per rarity and a column per tier. They go into a new atlas of
# 64px cells in that order, and every badge resource is given
# its own cell (in the old one some tiers pointed at the wrong
# cell, and the atlas was shrunk to half on import).
func _make_tier_badges():
	var badges: Array = _get_row_pictures("tier_badges")
	if badges.size() != TIER_RARITIES.size() * TIER_COUNT:
		print("TIER BADGES: expected %d pictures" % (TIER_RARITIES.size() * TIER_COUNT))
		return

	var cell: int = 64
	var atlas: Image = Image.create_empty(cell * TIER_COUNT, cell * TIER_RARITIES.size(), false, Image.FORMAT_RGBA8)
	var new_path: String = "res://art/icons/%s" % OLD_TIER_ATLAS.get_file()
	for row in range(TIER_RARITIES.size()):
		for tier in range(1, TIER_COUNT + 1):
			var region: Rect2i = Rect2i((tier - 1) * cell, row * cell, cell, cell)
			_paste_fitted(atlas, badges[row * TIER_COUNT + tier - 1], region, 2)
			var tres_path: String = "res://resources/icons/tier_icons/%s_%d.tres" % [TIER_RARITIES[row], tier]
			var text: String = FileAccess.get_file_as_string(tres_path)
			var ext_regex: RegEx = RegEx.create_from_string("\\[ext_resource type=\"Texture2D\"[^\\]]*path=\"res://(?:assets|art)/icons/%s\"([^\\]]*)\\]" % OLD_TIER_ATLAS.get_file())
			var ext_match: RegExMatch = ext_regex.search(text)
			text = text.replace(ext_match.get_string(0), "[ext_resource type=\"Texture2D\" path=\"%s\"%s]" % [new_path, ext_match.get_string(1)])
			var region_regex: RegEx = RegEx.create_from_string("region = Rect2\\([^)]*\\)")
			text = region_regex.sub(text, "region = Rect2(%d, %d, %d, %d)" % [region.position.x, region.position.y, cell, cell])
			FileAccess.open(tres_path, FileAccess.WRITE).store_string(text)
	atlas.save_png(ProjectSettings.globalize_path(new_path))
	print("TIER BADGES %d" % badges.size())


#########################
###      singles      ###
#########################

func _make_singles():
	var pictures: Array = _get_pictures("game_pictures")

	var cube: Image = _square(pictures[0])
	cube.resize(512, 512, Image.INTERPOLATE_LANCZOS)
	cube.save_png(_project_dir.path_join(OUT_DIR).path_join("horadric_cube.png"))
	for path in _find_users(OLD_CUBE):
		_replace_path(path, OLD_CUBE, "res://%s/horadric_cube.png" % OUT_DIR)

	var cursor: Image = _square(pictures[1])
	cursor.resize(32, 32, Image.INTERPOLATE_LANCZOS)
	cursor.save_png(_project_dir.path_join(OUT_DIR).path_join("cast_cursor.png"))
	for path in _find_users(OLD_CURSOR):
		_replace_path(path, OLD_CURSOR, "res://%s/cast_cursor.png" % OUT_DIR)

#	The blood pool is the old one's size, 256x128
	var blood_pool: Image = Image.create_empty(256, 128, false, Image.FORMAT_RGBA8)
	_paste_fitted(blood_pool, pictures[2], Rect2i(0, 0, 256, 128), 4)
	blood_pool.save_png(_project_dir.path_join(OUT_DIR).path_join("creep_blood_pool.png"))
	for path in _find_users(OLD_BLOOD_POOL):
		_replace_path(path, OLD_BLOOD_POOL, "res://%s/creep_blood_pool.png" % OUT_DIR)
#		The old pool was white and tinted red by the sprite, the
#		new one is red already
		var text: String = FileAccess.get_file_as_string(path)
		text = text.replace("modulate = Color(0.65098, 0.196078, 0.196078, 0.588235)", "modulate = Color(1, 1, 1, 0.588235)")
		FileAccess.open(path, FileAccess.WRITE).store_string(text)


#########################
###      pictures     ###
#########################

# The separate pictures on a sheet, row by row, left to right,
# cropped and with the magenta removed
func _get_pictures(sheet: String) -> Array:
	if _pictures.has(sheet):
		return _pictures[sheet]

	var image: Image = _load_sheet(sheet)
	if image == null:
		return []
	_remove_magenta(image)

#	Find the pictures on a coarse grid of blocks, so glows and
#	splashes close to a picture belong to it
	var block: int = 8
	var grow: int = 3
	var grid_size: Vector2i = image.get_size() / block
	var filled: Dictionary = {}
	for by in range(grid_size.y):
		for bx in range(grid_size.x):
			for y in range(by * block, by * block + block, 2):
				var found: bool = false
				for x in range(bx * block, bx * block + block, 2):
					if image.get_pixel(x, y).a > 0.2:
						found = true
						break
				if found:
					filled[Vector2i(bx, by)] = true
					break

	var rects: Array = []
	var seen: Dictionary = {}
	for start in filled:
		if seen.has(start):
			continue
		var rect: Rect2i = Rect2i(start, Vector2i.ONE)
		var stack: Array = [start]
		seen[start] = true
		while !stack.is_empty():
			var cell: Vector2i = stack.pop_back()
			rect = rect.expand(cell).expand(cell + Vector2i.ONE)
			for dy in range(-grow, grow + 1):
				for dx in range(-grow, grow + 1):
					var next: Vector2i = cell + Vector2i(dx, dy)
					if filled.has(next) && !seen.has(next):
						seen[next] = true
						stack.append(next)
		rect = Rect2i(rect.position * block, rect.size * block).intersection(Rect2i(Vector2i.ZERO, image.get_size()))
		if rect.get_area() > image.get_size().x * image.get_size().y * 0.002:
			rects.append(rect)

#	Row by row: a picture starts a new row when it's below the
#	middle of the row so far
	rects.sort_custom(func(a: Rect2i, b: Rect2i) -> bool: return a.position.y < b.position.y)
	var rows: Array = []
	for rect in rects:
		if !rows.is_empty() && rect.position.y < rows[-1][0].get_center().y:
			rows[-1].append(rect)
		else:
			rows.append([rect])
	var result: Array = []
	for row in rows:
		row.sort_custom(func(a: Rect2i, b: Rect2i) -> bool: return a.position.x < b.position.x)
		for rect in row:
			result.append(_trim(image.get_region(rect)))
	print("%s: %d pictures" % [sheet, result.size()])
	_pictures[sheet] = result

	return result


# Like _get_pictures(), for sheets of tight rows where pictures
# are made of separate parts (a group of stars): rows are split
# by empty lines across the sheet, then each row by empty
# columns
func _get_row_pictures(sheet: String) -> Array:
	var image: Image = _load_sheet(sheet)
	if image == null:
		return []
	_remove_magenta(image)

	var result: Array = []
	for row in _find_filled_spans(image, Rect2i(Vector2i.ZERO, image.get_size()), false, 1):
		var row_rect: Rect2i = Rect2i(0, row.x, image.get_width(), row.y - row.x)
		for column in _find_filled_spans(image, row_rect, true, 8):
			result.append(_trim(image.get_region(Rect2i(column.x, row_rect.position.y, column.y - column.x, row_rect.size.y))))
	print("%s: %d pictures" % [sheet, result.size()])

	return result


# Spans [start, end) of the rect along x (columns) or y (rows)
# that have something drawn, gaps up to max_gap are kept inside
func _find_filled_spans(image: Image, rect: Rect2i, along_x: bool, max_gap: int) -> Array:
	var start_i: int = rect.position.x if along_x else rect.position.y
	var end_i: int = rect.end.x if along_x else rect.end.y
	var spans: Array = []
	var start: int = -1
	var last_filled: int = -1
	for i in range(start_i, end_i + 1):
		var filled: bool = false
		if i < end_i:
			var j_start: int = rect.position.y if along_x else rect.position.x
			var j_end: int = rect.end.y if along_x else rect.end.x
			for j in range(j_start, j_end, 2):
				var color: Color = image.get_pixel(i, j) if along_x else image.get_pixel(j, i)
				if color.a > 0.3:
					filled = true
					break
		if filled:
			if start == -1:
				start = i
			last_filled = i
		elif start != -1 && (i - last_filled > max_gap || i == end_i):
			if last_filled - start > 10:
				spans.append(Vector2i(start, last_filled + 1))
			start = -1

	return spans


func _load_sheet(sheet: String) -> Image:
	for dir in [SHEETS_DIR, ICON_SHEETS_DIR]:
		for extension in ["png", "jpg", "jpeg", "webp"]:
			var path: String = _project_dir.path_join(dir).path_join("%s.%s" % [sheet, extension])
			if FileAccess.file_exists(path):
				var image: Image = Image.load_from_file(path)
				image.convert(Image.FORMAT_RGBA8)
				return image

	return null


# A cell of an icon sheet, cut the same way as
# tools/icon_art/import_icons.gd does
func _get_icon_cell(sheet: String, cell: int) -> Image:
	var image: Image
	for extension in ["png", "jpg", "jpeg", "webp"]:
		var path: String = _project_dir.path_join(ICON_SHEETS_DIR).path_join("%s.%s" % [sheet, extension])
		if FileAccess.file_exists(path):
			image = Image.load_from_file(path)
			break
	image.convert(Image.FORMAT_RGBA8)
	var columns: Array = _find_grid_spans(image, true)
	var rows: Array = _find_grid_spans(image, false)
	var column: Vector2i = columns[cell % columns.size()]
	var row: Vector2i = rows[cell / columns.size()]
	var rect: Rect2i = Rect2i(column.x, row.x, column.y - column.x, row.y - row.x)
	var inset: Vector2i = Vector2i(rect.size * 0.045)
	rect = rect.grow_individual(-inset.x, -inset.y, -inset.x, -inset.y)
	var side: int = mini(rect.size.x, rect.size.y)

	return image.get_region(Rect2i(rect.get_center() - Vector2i(side, side) / 2, Vector2i(side, side)))


# Spans [start, end) between the magenta grid lines of an icon
# sheet, along x (columns) or y (rows)
func _find_grid_spans(image: Image, along_x: bool) -> Array:
	var length: int = image.get_width() if along_x else image.get_height()
	var across: int = image.get_height() if along_x else image.get_width()
	var spans: Array = []
	var start: int = -1
	for i in range(length + 1):
		var line: bool = i == length
		if !line:
			var magenta_count: int = 0
			for j in range(0, across, 2):
				var color: Color = image.get_pixel(i, j) if along_x else image.get_pixel(j, i)
				if color.r > 0.5 && color.b > 0.5 && color.g < 0.45 && minf(color.r, color.b) - color.g > 0.3:
					magenta_count += 1
			line = magenta_count > 0.35 * across / 2.0
		if !line && start == -1:
			start = i
		elif line && start != -1:
			spans.append(Vector2i(start, i))
			start = -1
	var widest: int = 0
	for span in spans:
		widest = maxi(widest, span.y - span.x)

	return spans.filter(func(span: Vector2i) -> bool: return span.y - span.x > widest * 0.5)


# Removes the magenta background, also from the soft edges
# where the image's colors are mixed with it
func _remove_magenta(image: Image):
	var data: PackedByteArray = image.get_data()
	for i in range(image.get_width() * image.get_height()):
		var r: float = data[i * 4] / 255.0
		var g: float = data[i * 4 + 1] / 255.0
		var b: float = data[i * 4 + 2] / 255.0
		var magenta: float = minf(r, b) - g
		var a: float = clampf((0.55 - magenta) / 0.3, 0.0, 1.0)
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
	image.set_data(image.get_width(), image.get_height(), false, Image.FORMAT_RGBA8, data)


# Cuts off the empty space around the picture
func _trim(image: Image) -> Image:
	var used: Rect2i = image.get_used_rect()
	if used.size == Vector2i.ZERO:
		return image

	return image.get_region(used)


# Pads the picture with empty space to a square
func _square(image: Image) -> Image:
	var side: int = maxi(image.get_width(), image.get_height())
	var result: Image = Image.create_empty(side, side, false, Image.FORMAT_RGBA8)
	result.blit_rect(image, Rect2i(Vector2i.ZERO, image.get_size()), (Vector2i(side, side) - image.get_size()) / 2)

	return result


# Clears the rect and puts the picture in it, as big as fits
# with the padding, keeping its shape
func _paste_fitted(target: Image, picture: Image, rect: Rect2i, padding: int):
	target.fill_rect(rect, Color.TRANSPARENT)
	_paste_fitted_over(target, picture, rect.grow(-padding))


# Puts the picture over what's in the rect, as big as fits,
# keeping its shape
func _paste_fitted_over(target: Image, picture: Image, rect: Rect2i):
	var padding: int = 0
	var space: Vector2 = Vector2(rect.size - Vector2i(padding, padding) * 2)
	var s: float = minf(space.x / picture.get_width(), space.y / picture.get_height())
	var size: Vector2i = Vector2i(maxi(1, roundi(picture.get_width() * s)), maxi(1, roundi(picture.get_height() * s)))
	var scaled: Image = picture.duplicate()
	scaled.resize(size.x, size.y, Image.INTERPOLATE_LANCZOS)
	target.blend_rect(scaled, Rect2i(Vector2i.ZERO, size), rect.position + (rect.size - size) / 2)


# Stretches a frame to a size, keeping its corners: the source
# corners (corner_fraction of the shorter side) become
# target_margin pixels
func _nine_slice(source: Image, corner_fraction: float, size: Vector2i, target_margin: int) -> Image:
	var source_margin: int = int(mini(source.get_width(), source.get_height()) * corner_fraction)
	var source_stops: Array = [[0, source_margin, source.get_width() - source_margin, source.get_width()], [0, source_margin, source.get_height() - source_margin, source.get_height()]]
	var target_stops: Array = [[0, target_margin, size.x - target_margin, size.x], [0, target_margin, size.y - target_margin, size.y]]
	var result: Image = Image.create_empty(size.x, size.y, false, Image.FORMAT_RGBA8)
	for j in range(3):
		for i in range(3):
			var source_rect: Rect2i = Rect2i(source_stops[0][i], source_stops[1][j], source_stops[0][i + 1] - source_stops[0][i], source_stops[1][j + 1] - source_stops[1][j])
			var target_rect: Rect2i = Rect2i(target_stops[0][i], target_stops[1][j], target_stops[0][i + 1] - target_stops[0][i], target_stops[1][j + 1] - target_stops[1][j])
			if source_rect.get_area() <= 0 || target_rect.get_area() <= 0:
				continue
			var piece: Image = source.get_region(source_rect)
			piece.resize(target_rect.size.x, target_rect.size.y, Image.INTERPOLATE_LANCZOS)
			result.blit_rect(piece, Rect2i(Vector2i.ZERO, target_rect.size), target_rect.position)

	return result


func _with_hue(image: Image, hue: float) -> Image:
	var result: Image = image.duplicate()
	for y in range(result.get_height()):
		for x in range(result.get_width()):
			var color: Color = result.get_pixel(x, y)
			if color.s > 0.2:
				color.h = hue
				result.set_pixel(x, y, color)

	return result


# Colors a grey picture, keeping its light and dark
func _tinted(image: Image, tint: Color) -> Image:
	var result: Image = image.duplicate()
	for y in range(result.get_height()):
		for x in range(result.get_width()):
			var color: Color = result.get_pixel(x, y)
			var value: float = color.get_luminance() * 1.6
			result.set_pixel(x, y, Color(tint.r * value, tint.g * value, tint.b * value, color.a))

	return result


#########################
###       files       ###
#########################

# Scenes, resources and scripts that use the path. Also finds
# files already pointed at the new art, so this can run again.
func _find_users(old_path: String) -> Array:
	var new_path: String = "res://%s/%s" % [OUT_DIR, old_path.get_file()]
	var result: Array = []
	for dir in ["res://src", "res://resources"]:
		_find_users_in(dir, [old_path, new_path], result)

	return result


func _find_users_in(dir: String, paths: Array, result: Array):
	for file in DirAccess.get_files_at(dir):
		if !(file.ends_with(".tscn") || file.ends_with(".tres") || file.ends_with(".gd")):
			continue
		var path: String = dir.path_join(file)
		var text: String = FileAccess.get_file_as_string(path)
		for p in paths:
			if text.contains("\"%s\"" % p):
				result.append(path)
				break
	for sub_dir in DirAccess.get_directories_at(dir):
		_find_users_in(dir.path_join(sub_dir), paths, result)


# Replaces the path, and drops the uid of its ext_resource line
# (the uid was the old file's, the path finds the new one)
func _replace_path(path: String, old_path: String, new_path: String):
	var text: String = FileAccess.get_file_as_string(path)
	var ext_regex: RegEx = RegEx.create_from_string("\\[ext_resource type=\"Texture2D\" uid=\"[^\"]+\" path=\"%s\"" % old_path)
	text = ext_regex.sub(text, "[ext_resource type=\"Texture2D\" path=\"%s\"" % new_path, true)
	text = text.replace("\"%s\"" % old_path, "\"%s\"" % new_path)
	FileAccess.open(path, FileAccess.WRITE).store_string(text)
	print("  %s" % path)
