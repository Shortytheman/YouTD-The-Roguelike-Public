class_name MainMenu extends Control


# The main menu of the title screen, laid over the painting:
# logo and buttons in a column on the left, the profile and the
# progress menus in a strip along the bottom. The big button on
# top of the column is what the player most likely wants:
# continuing the saved run, the tutorial on a new profile, or
# starting a run.
#
# NOTE: UI is created programmatically in _ready(). Positions
# are in the 2560x1440 interface; at the Large interface size the
# screen is 2226x1252, and everything still fits.

signal tab_requested(tab: TitleScreen.Tab)
signal tutorial_requested()

const COLUMN_X: float = 96
const COLUMN_WIDTH: float = 480
const COLUMN_Y: float = 400
const LOGO_RECT: Rect2 = Rect2(76, 48, 540, 300)
const HERO_HEIGHT: float = 128
const START_HEIGHT: float = 72
const BUTTON_HEIGHT: float = 64
const QUIET_HEIGHT: float = 48
const HERO_FONT: int = 40
const BUTTON_FONT: int = 32
const QUIET_FONT: int = 26

const STRIP_HEIGHT: float = 112
const STRIP_MARGIN: Vector2 = Vector2(64, 48)
const PROFILE_WIDTH: float = 400
const TILE_WIDTH: float = 286

const SHADE_COLOR: Color = Color("05080f")
const LEFT_SHADE_WIDTH: float = 1080
const BOTTOM_SHADE_HEIGHT: float = 340

var logo: TextureRect
var continue_button: Button
var start_button: Button
var tutorial_button: Button
var patch_notes_button: Button

var _tutorial_hero: Button
var _start_hero: Button
var _multiplayer_button: Button
var _quit_button: Button
var _profile_picture: TextureRect
var _profile_name: Label
var _profile_wins: Label
var _profile_length: Label
# Value labels of the strip's tiles
var _tile_labels: Dictionary = {}
var _unlocks_label: Label


#########################
###     Built-in      ###
#########################

func _ready():
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_make_shades()
	_make_logo()
	_make_column()
	_make_strip()

	update()
	Progression.changed.connect(update)
	visibility_changed.connect(_on_visibility_changed)


#########################
###       Public      ###
#########################

func update():
	if !visible:
		return

	_update_column()
	_update_strip()


#########################
###      Private      ###
#########################

# Dark behind the column and the strip, so text is easy to read
# and the painting stays clear in between
func _make_shades():
	var left: TextureRect = _make_shade(Vector2(0, 0), Vector2(1, 0), [[0.0, 0.95], [0.42, 0.90], [0.68, 0.48], [1.0, 0.0]])
	add_child(left)
	left.set_anchors_and_offsets_preset(Control.PRESET_LEFT_WIDE)
	left.offset_right = LEFT_SHADE_WIDTH

	var bottom: TextureRect = _make_shade(Vector2(0, 0), Vector2(0, 1), [[0.0, 0.0], [0.45, 0.50], [1.0, 0.88]])
	add_child(bottom)
	bottom.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	bottom.offset_top = -BOTTOM_SHADE_HEIGHT


func _make_shade(from: Vector2, to: Vector2, stops: Array) -> TextureRect:
	var gradient: Gradient = Gradient.new()
	gradient.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CUBIC
	gradient.offsets = stops.map(func(stop: Array) -> float: return stop[0])
	gradient.colors = stops.map(func(stop: Array) -> Color: return Color(SHADE_COLOR, stop[1]))
	var texture: GradientTexture2D = GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill_from = from
	texture.fill_to = to
	texture.width = 256
	texture.height = 256
	var shade: TextureRect = TextureRect.new()
	shade.texture = texture
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE

	return shade


func _make_logo():
	logo = TextureRect.new()
	logo.texture = preload("res://art/title/title_logo_keyed.png")
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(logo)
	logo.position = LOGO_RECT.position
	logo.size = LOGO_RECT.size


func _make_column():
	var column: VBoxContainer = VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(column)
	column.position = Vector2(COLUMN_X, COLUMN_Y)
	column.custom_minimum_size = Vector2(COLUMN_WIDTH, 0)

	continue_button = _make_hero_button("Continue run", TitleScreen.Tab.CONTINUE_RUN)
	column.add_child(continue_button)
	_tutorial_hero = _make_hero_button("Tutorial")
	_tutorial_hero.pressed.connect(func(): tutorial_requested.emit())
	column.add_child(_tutorial_hero)
	_start_hero = _make_hero_button("Start", TitleScreen.Tab.CONFIGURE_SINGLEPLAYER)
	column.add_child(_start_hero)

	start_button = _make_button("Start", START_HEIGHT, TitleScreen.Tab.CONFIGURE_SINGLEPLAYER)
	column.add_child(start_button)
	_multiplayer_button = _make_button("Multiplayer", BUTTON_HEIGHT, TitleScreen.Tab.LAN_CONNECT_MENU)
	column.add_child(_multiplayer_button)
	tutorial_button = _make_button("Tutorial", BUTTON_HEIGHT)
	tutorial_button.pressed.connect(func(): tutorial_requested.emit())
	column.add_child(tutorial_button)
	for button in [tutorial_button, _tutorial_hero]:
		button.tooltip_text = "A guided first run: elements, building, waves, armor, items and upgrades. About 5 minutes."

	var gap: Control = Control.new()
	gap.custom_minimum_size = Vector2(0, 8)
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(gap)

	var quiet_list: VBoxContainer = VBoxContainer.new()
	quiet_list.add_theme_constant_override("separation", 4)
	quiet_list.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(quiet_list)
	quiet_list.add_child(_make_quiet_button("Settings", TitleScreen.Tab.SETTINGS))
	patch_notes_button = _make_quiet_button("Patch notes  v%s" % PatchNotesMenu.get_current_version(), TitleScreen.Tab.PATCH_NOTES)
	quiet_list.add_child(patch_notes_button)
	quiet_list.add_child(_make_quiet_button("Credits", TitleScreen.Tab.CREDITS))
	_quit_button = _make_quiet_button("Quit")
	_quit_button.pressed.connect(func(): get_tree().quit())
#	NOTE: quitting only makes sense on pc, not on web
	_quit_button.visible = OS.has_feature("pc")
	quiet_list.add_child(_quit_button)


func _make_button(text: String, height: float, tab: int = -1) -> Button:
	var button: Button = MenuFrame.make_button(text, &"", COLUMN_WIDTH, height)
	button.add_theme_font_size_override("font_size", BUTTON_FONT)
	if tab != -1:
		button.pressed.connect(func(): tab_requested.emit(tab))

	return button


func _make_quiet_button(text: String, tab: int = -1) -> Button:
	var button: Button = _make_button(text, QUIET_HEIGHT, tab)
	button.theme_type_variation = &"ButtonQuiet"
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.add_theme_font_size_override("font_size", QUIET_FONT)

	return button


# The big gold button: a title with a line of text under it, and
# room for a picture on the left
func _make_hero_button(title: String, tab: int = -1) -> Button:
	var button: Button = _make_button("", HERO_HEIGHT, tab)
	button.theme_type_variation = &"ButtonPrimary"

	var row: HBoxContainer = HBoxContainer.new()
	row.name = "Row"
	row.add_theme_constant_override("separation", 20)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(row)
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 16)

	var picture: TextureRect = MenuFrame.make_portrait(Vector2(96, 96))
	picture.name = "Picture"
	picture.visible = false
	row.add_child(picture)

	var text_box: VBoxContainer = VBoxContainer.new()
	text_box.name = "Texts"
	text_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text_box.alignment = BoxContainer.ALIGNMENT_CENTER
	text_box.add_theme_constant_override("separation", 0)
	text_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(text_box)
	text_box.add_child(MenuFrame.make_label(title, HERO_FONT, Color("fff1cc")))
	var subtitle: Label = MenuFrame.make_label("", MenuFrame.FONT_SMALL, Color("ecd9ae"))
	subtitle.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	text_box.add_child(subtitle)

	return button


func _set_hero_text(button: Button, subtitle: String, picture: Texture2D = null):
	var texts: VBoxContainer = button.get_node("Row/Texts")
	texts.get_child(1).text = subtitle
	var picture_rect: TextureRect = button.get_node("Row/Picture")
	picture_rect.texture = picture
	picture_rect.visible = picture != null
	var alignment: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT if picture != null else HORIZONTAL_ALIGNMENT_CENTER
	for label in texts.get_children():
		label.horizontal_alignment = alignment


func _update_column():
	var save: Dictionary = SavedRun.load_data()
	var has_save: bool = !save.is_empty()
	var is_new: bool = !has_save && _get_total_wins() == 0

	continue_button.visible = has_save
	_tutorial_hero.visible = is_new
	_start_hero.visible = !has_save && !is_new
	start_button.visible = has_save || is_new
	tutorial_button.visible = !is_new

	if has_save:
		var builder_id: int = int(save["builder_id"])
		var wave_count: int = int(save["wave_count"])
		var wave_text: String = "Wave %d" % (int(save["finished_level"]) + 1)
		if wave_count != Constants.WAVE_COUNT_INFINITE:
			wave_text += " of %d" % wave_count
		_set_hero_text(continue_button, "%s  ·  %s" % [wave_text, BuilderProperties.get_display_name(builder_id)], load(BuilderProperties.get_icon_path(builder_id)))
	_set_hero_text(_tutorial_hero, "New here? About 5 minutes")
	_set_hero_text(_start_hero, _get_last_setup_text())


# The settings the next run opens with
func _get_last_setup_text() -> String:
	var difficulty: Difficulty.enm = Difficulty.from_string(Settings.get_setting(Settings.CACHED_GAME_DIFFICULTY))
	var wave_count: int = int(Settings.get_setting(Settings.CACHED_GAME_LENGTH))
	if !Progression.is_wave_count_unlocked(wave_count):
		wave_count = Constants.WAVE_COUNT_TRIAL

	return "%s  ·  %s" % [MatchConfig.get_game_length_display_string(wave_count), Difficulty.get_display_string(difficulty)]


func _make_strip():
	var strip: HBoxContainer = HBoxContainer.new()
	strip.add_theme_constant_override("separation", 16)
	strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(strip)
	strip.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	strip.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	strip.grow_vertical = Control.GROW_DIRECTION_BEGIN
	strip.offset_right = -STRIP_MARGIN.x
	strip.offset_left = strip.offset_right
	strip.offset_bottom = -STRIP_MARGIN.y
	strip.offset_top = strip.offset_bottom

	var profile: Button = _make_tile(PROFILE_WIDTH, TitleScreen.Tab.PROFILE)
	strip.add_child(profile)
	_profile_picture = MenuFrame.make_portrait(Vector2(84, 84))
	profile.get_node("Row").add_child(_profile_picture)
	var profile_texts: VBoxContainer = _make_tile_texts()
	profile.get_node("Row").add_child(profile_texts)
	_profile_name = MenuFrame.make_label("", 30, MenuFrame.COLOR_TITLE)
	_profile_wins = MenuFrame.make_label("", MenuFrame.FONT_SMALL)
	_profile_length = MenuFrame.make_label("", MenuFrame.FONT_SMALL, MenuFrame.COLOR_MUTED)
#	Three lines need more room than the tiles' two
	var profile_row: Control = profile.get_node("Row")
	profile_row.offset_top = 6
	profile_row.offset_bottom = -6
	profile_texts.add_theme_constant_override("separation", -5)
	for label in [_profile_name, _profile_wins, _profile_length]:
		label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		profile_texts.add_child(label)

	for tile_info in [
		["Workers", TitleScreen.Tab.WORKERS, "res://resources/icons/roguelike/master_builder.tres"],
		["Paragon", TitleScreen.Tab.PARAGON, "res://resources/icons/generic_icons/polar_star.tres"],
		["Scoreboard", TitleScreen.Tab.SCOREBOARD, "res://resources/icons/generic_icons/holy_grail.tres"],
		["Encyclopedia", TitleScreen.Tab.ENCYCLOPEDIA, "res://resources/icons/hud/knowledge_tome.tres"],
	]:
		var tile: Button = _make_tile(TILE_WIDTH, tile_info[1])
		strip.add_child(tile)
		tile.get_node("Row").add_child(MenuFrame.make_picture(load(tile_info[2]), Vector2(64, 64)))
		var texts: VBoxContainer = _make_tile_texts()
		tile.get_node("Row").add_child(texts)
		texts.add_child(MenuFrame.make_label(tile_info[0], MenuFrame.FONT_BODY))
		var value_label: Label = MenuFrame.make_label("", MenuFrame.FONT_SMALL, MenuFrame.COLOR_MUTED)
		value_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		texts.add_child(value_label)
		_tile_labels[tile_info[0]] = value_label

#	The last unlocks, one line over the strip
	_unlocks_label = MenuFrame.make_label("", MenuFrame.FONT_SMALL, MenuFrame.COLOR_TITLE)
	_unlocks_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_unlocks_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_unlocks_label.mouse_filter = Control.MOUSE_FILTER_STOP
	_unlocks_label.add_theme_color_override("font_outline_color", Color(SHADE_COLOR, 0.8))
	_unlocks_label.add_theme_constant_override("outline_size", 6)
	add_child(_unlocks_label)
	_unlocks_label.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	_unlocks_label.offset_right = -STRIP_MARGIN.x
	_unlocks_label.offset_left = _unlocks_label.offset_right - (PROFILE_WIDTH + 4 * (TILE_WIDTH + 16))
	_unlocks_label.offset_bottom = -STRIP_MARGIN.y - STRIP_HEIGHT - 14
	_unlocks_label.offset_top = _unlocks_label.offset_bottom - 32


func _make_tile(width: float, tab: TitleScreen.Tab) -> Button:
	var tile: Button = MenuFrame.make_button("", &"MenuTile", width, STRIP_HEIGHT)
	tile.pressed.connect(func(): tab_requested.emit(tab))
	var row: HBoxContainer = HBoxContainer.new()
	row.name = "Row"
	row.add_theme_constant_override("separation", 14)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tile.add_child(row)
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 14)

	return tile


func _make_tile_texts() -> VBoxContainer:
	var texts: VBoxContainer = VBoxContainer.new()
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texts.alignment = BoxContainer.ALIGNMENT_CENTER
	texts.add_theme_constant_override("separation", -2)
	texts.mouse_filter = Control.MOUSE_FILTER_IGNORE

	return texts


func _update_strip():
	_profile_picture.texture = load(BuilderProperties.get_icon_path(Progression.get_selected_builder()))
	_profile_name.text = Progression.get_active_profile_name()
	var total_wins: int = _get_total_wins()
	_profile_wins.text = "%d %s" % [total_wins, "win" if total_wins == 1 else "wins"]
	_profile_length.text = _get_longest_unlocked_text()

	_tile_labels["Workers"].text = "%d / %d" % [Progression.get_hero_unlock_count(), Progression.get_hero_line().size()]
	var points: int = Progression.get_paragon_points()
	_tile_labels["Paragon"].text = "%d %s" % [points, "point" if points == 1 else "points"]
	var record_list: Array = Progression.get_all_infinite_records()
	_tile_labels["Scoreboard"].text = "Best: wave %d" % int(record_list[0].get("wave", 0)) if !record_list.is_empty() else "No runs yet"
	_tile_labels["Encyclopedia"].text = "Towers and items"

	var unlocks_text: String = Progression.get_last_unlocks_text()
	var unlock_list: Array[String] = MainMenu.get_unlock_names(unlocks_text)
	_unlocks_label.text = "New: %s" % ", ".join(unlock_list) if !unlock_list.is_empty() else ""
	_unlocks_label.tooltip_text = Utils.strip_bbcode(unlocks_text) if !unlock_list.is_empty() else ""


# Other menus change the save, the worker and the settings
func _on_visibility_changed():
	update()


# The names in a rewards text, see RoguelikeRewards.summary_to_text():
# lists are indented, single unlocks follow "New ... unlocked:"
static func get_unlock_names(rewards_text: String) -> Array[String]:
	var result: Array[String] = []
	for line in Utils.strip_bbcode(rewards_text).split("\n"):
		if line.begins_with("  "):
			result.append(line.strip_edges())
		elif line.begins_with("New ") && line.contains(" unlocked: "):
			result.append(line.get_slice(" unlocked: ", 1).strip_edges())

	return result


func _get_total_wins() -> int:
	var total_wins: int = 0
	for wave_count in Constants.WAVE_COUNT_LIST:
		total_wins += Progression.get_win_count(wave_count)

	return total_wins


func _get_longest_unlocked_text() -> String:
	if Progression.is_wave_count_unlocked(Constants.WAVE_COUNT_INFINITE):
		return "Infinite mode unlocked"

	var longest: int = 0
	for wave_count in Constants.WAVE_COUNT_LIST:
		if Progression.is_wave_count_unlocked(wave_count):
			longest = maxi(longest, wave_count)

	return "Unlocked up to %d waves" % longest
