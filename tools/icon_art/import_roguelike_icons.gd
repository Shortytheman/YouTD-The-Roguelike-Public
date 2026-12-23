extends SceneTree


# Imports the Roguelike mode sheets from art/icons/sheets/
# (docs/relic_icon_prompts.txt for the relic sheet):
# - boon and shop icons: cut at the magenta lines into one atlas
#   per sheet (art/icons/roguelike/<sheet>.png, 128 px per icon)
#   and resources/icons/roguelike/<key>.tres per icon
# - the merchant portrait: art/portraits/merchant.png, 256 px
#
# Run with the project, then import:
#   godot --headless --path <project> --script res://tools/icon_art/import_roguelike_icons.gd
#   godot --headless --path <project> --import

const SHEETS_DIR: String = "art/icons/sheets"
const ATLAS_DIR: String = "res://art/icons/roguelike"
const ICON_DIR: String = "res://resources/icons/roguelike"
const PORTRAIT_PATH: String = "res://art/portraits/merchant.png"
const ICON_SIZE: int = 128
const PORTRAIT_SIZE: int = 256
# Sheet -> icon keys, left to right and top to bottom. Keys are
# the Boons ids, the rest is used by the merchant.
const SHEETS: Dictionary = {
	"boon_icons_01": ["fire_mastery", "ice_mastery", "nature_mastery", "storm_mastery", "astral_mastery", "darkness_mastery", "iron_mastery", "quick_hands", "eagle_eye"],
	"boon_icons_02": ["interest", "extra_pocket", "chain_crits", "long_reach", "arcane_font", "treasure_hunter", "bounty", "scholar", "bulwark"],
	"roguelike_icons_01": ["roguelike_mode", "reroll_items", "reroll_boons", "rare_item"],
	"boon_icons_03": ["lucky_seven", "recycler", "hoarder", "overtime", "bookworm", "snack_break", "mana_battery", "snowball", "comeback_kid"],
	"boon_icons_04": ["jackpot", "bouncy_castle", "executioner", "pinata", "black_market", "time_warp", "pyromaniac", "frozen_solid", "party_time"],
	"boon_icons_05": ["gamblers_coin", "magpie", "chain_reaction", "phoenix", "avatar", "master_builder", "wishing_well", "dragons_hoard", "golden_goose"],
	"boon_icons_06": ["copycat", "pact_of_blood", "fools_gold", "glass_cannon", "hungry_towers", "chaos_theory", "high_five", "buddy_system", "shared_wealth"],
	"boon_icons_07": ["bodyguard"],
	"relic_icons_01": ["splitshot_quiver", "aura_lens", "long_barrel", "shrapnel_core", "ricochet_shard", "heavy_caliber", "hair_trigger", "wild_magic_gem", "crit_prism"],
}
# Same as in import_ability_icons.gd
const LINE_FRACTION: float = 0.35
const INSET: float = 0.045

var _project_dir: String


func _initialize():
	_project_dir = ProjectSettings.globalize_path("res://")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(ATLAS_DIR))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(ICON_DIR))

	for sheet_name in SHEETS:
		var source: String = _find_image(sheet_name)
		if source.is_empty():
			print("MISSING %s" % sheet_name)
			continue
		var keys: Array = SHEETS[sheet_name]
		var expected: Vector2i = Vector2i(3, 3) if keys.size() == 9 else Vector2i(2, 2)
		var image: Image = Image.load_from_file(source)
		image.convert(Image.FORMAT_RGBA8)
		var columns: Array = _find_spans(image, true)
		var rows: Array = _find_spans(image, false)
#		A single icon fills the picture, there are no grid lines
		if keys.size() == 1:
			expected = Vector2i.ONE
			columns = [Vector2i(0, image.get_width())]
			rows = [Vector2i(0, image.get_height())]
		if columns.size() != expected.x || rows.size() != expected.y:
			print("SKIPPED %s: %d x %d icons, should be %d x %d" % [sheet_name, columns.size(), rows.size(), expected.x, expected.y])
			continue

		var atlas: Image = Image.create_empty(ICON_SIZE * expected.x, ICON_SIZE * expected.y, false, Image.FORMAT_RGBA8)
		for i in range(keys.size()):
			var column: Vector2i = columns[i % expected.x]
			var row: Vector2i = rows[i / expected.x]
			var rect: Rect2i = Rect2i(column.x, row.x, column.y - column.x, row.y - row.x)
			var inset: Vector2i = Vector2i(rect.size * INSET)
			rect = rect.grow_individual(-inset.x, -inset.y, -inset.x, -inset.y)
			var side: int = mini(rect.size.x, rect.size.y)
			rect = Rect2i(rect.get_center() - Vector2i(side, side) / 2, Vector2i(side, side))
			var icon: Image = image.get_region(rect)
			icon.resize(ICON_SIZE, ICON_SIZE, Image.INTERPOLATE_LANCZOS)
			var cell_position: Vector2i = Vector2i(i % expected.x, i / expected.x) * ICON_SIZE
			atlas.blit_rect(icon, Rect2i(Vector2i.ZERO, icon.get_size()), cell_position)
			_write_icon(keys[i], sheet_name, cell_position)

		atlas.save_png(ProjectSettings.globalize_path(ATLAS_DIR.path_join(sheet_name + ".png")))
		print("%s: %d icons" % [sheet_name, keys.size()])

	var portrait_source: String = _find_image("merchant_portrait")
	if !portrait_source.is_empty():
		var portrait: Image = Image.load_from_file(portrait_source)
		var side: int = mini(portrait.get_width(), portrait.get_height())
		portrait = portrait.get_region(Rect2i((portrait.get_size() - Vector2i(side, side)) / 2, Vector2i(side, side)))
		portrait.resize(PORTRAIT_SIZE, PORTRAIT_SIZE, Image.INTERPOLATE_LANCZOS)
		portrait.save_png(ProjectSettings.globalize_path(PORTRAIT_PATH))
		print("merchant portrait")

	quit()


func _write_icon(key: String, sheet_name: String, cell_position: Vector2i):
	var tres: String = "[gd_resource type=\"AtlasTexture\" load_steps=2 format=3]\n\n"
	tres += "[ext_resource type=\"Texture2D\" path=\"%s\" id=\"1_atlas\"]\n\n" % ATLAS_DIR.path_join(sheet_name + ".png")
	tres += "[resource]\natlas = ExtResource(\"1_atlas\")\nregion = Rect2(%d, %d, %d, %d)\n" % [cell_position.x, cell_position.y, ICON_SIZE, ICON_SIZE]
	FileAccess.open(ICON_DIR.path_join(key + ".tres"), FileAccess.WRITE).store_string(tres)


# Same as in import_ability_icons.gd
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
