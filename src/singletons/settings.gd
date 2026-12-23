extends Node


# Allows getting and setting persistent settings. Intended
# to be used by settings which are editable by the player
# ingame. Settings are saved to a file on hard drive. For
# example, on Windows the path would be:
# %appdata%/Roaming/Godot/...

signal changed()

const SETTINGS_PATH: String = "user://settings.save"

const WINDOWED_SCREEN_FRACTION: float = 0.8
const WINDOW_MIN_SIZE: Vector2i = Vector2i(1024, 576)
const TEST_SETTINGS_PATH: String = "user://test_settings.save"

enum InterfaceSize {
	SMALL,
	MEDIUM,
	LARGE
}

# Quality shows all effects, Performance shows fewer when the
# screen is busy, for weaker computers. See VisualBudget.
enum GraphicsQuality {
	QUALITY,
	PERFORMANCE,
}

# List of setting names
const ENABLE_PLUS_MODE: String = "enable_plus_mode"
const SHOW_ALL_DAMAGE_NUMBERS: String = "show_all_damage_numbers"
const ENABLE_FLOATING_TEXT: String = "enable_floating_text"
# Damage numbers over creeps (crits and spells) on or off, see
# Unit._add_floating_text_for_damage()
const SHOW_DAMAGE_NUMBERS: String = "show_damage_numbers"
const ENABLE_VFX: String = "enable_vfx"
const ENABLE_SFX: String = "enable_sfx"
# From 0 (off) to 1
const SFX_VOLUME: String = "sfx_volume"
const PROJECTILE_DENSITY: String = "projectile_density"
const MOUSE_SCROLL: String = "mouse_scroll"
const KEYBOARD_SCROLL: String = "keyboard_scroll"
const ENABLE_MOUSE_SCROLL: String = "enable_mouse_scroll"
const SHOW_COMBAT_LOG: String = "show_combat_log"
# NOTE: storing x and y separately instead of Vector2
# because Vector2 can't be deserialized from JSON
const COMBAT_LOG_X: String = "combat_log_x"
const COMBAT_LOG_Y: String = "combat_log_y"
const INTERFACE_SIZE: String = "interface_size"
const INTERFACE_SIZE_DICT: Dictionary = {
	InterfaceSize.SMALL: 0.85,
	InterfaceSize.MEDIUM: 1.0,
	InterfaceSize.LARGE: 1.15
}
const CACHED_GAME_DIFFICULTY: String = "CACHED_GAME_DIFFICULTY"
const CACHED_GAME_MODE: String = "CACHED_GAME_MODE"
const CACHED_GAME_LENGTH: String = "CACHED_GAME_LENGTH"
const CACHED_MAP_INDEX: String = "CACHED_MAP_INDEX"
# The IP address typed in the last time a LAN game was joined
const CACHED_LAN_ADDRESS: String = "CACHED_LAN_ADDRESS"
# The Wave panel stays open or closed between runs
const WAVE_PANEL_OPEN: String = "WAVE_PANEL_OPEN"
const PLAYER_NAME: String = "PLAYER_NAME"
const WISDOM_UPGRADES_CACHED: String = "WISDOM_UPGRADES_CACHED"
const DISPLAY_MODE: String = "DISPLAY_MODE"
const MISSION_STATUS: String = "MISSION_STATUS"
const GRAPHICS_QUALITY: String = "graphics_quality"


var _cache: Dictionary = {}
# Display mode which was last applied to the window, -1 if none
var _applied_display_mode: int = -1


# NOTE: need to convert enum values to floats because JSON
# only supports floats. If we don't do this, then the type
# checking of cache will fail.
var _default_value_map: Dictionary = {
	ENABLE_PLUS_MODE: false,
	SHOW_ALL_DAMAGE_NUMBERS: false,
	ENABLE_FLOATING_TEXT: true,
	SHOW_DAMAGE_NUMBERS: true,
	ENABLE_VFX: true,
	ENABLE_SFX: true,
	SFX_VOLUME: 0.8,
	PROJECTILE_DENSITY: 1.0,
	MOUSE_SCROLL: 0.5,
	KEYBOARD_SCROLL: 0.5,
	ENABLE_MOUSE_SCROLL: true,
	SHOW_COMBAT_LOG: false,
	COMBAT_LOG_X: 20.0,
	COMBAT_LOG_Y: 600.0,
	INTERFACE_SIZE: InterfaceSize.MEDIUM as float,
	CACHED_GAME_DIFFICULTY: "beginner",
	CACHED_GAME_MODE: "random_with_upgrades",
	CACHED_GAME_LENGTH: Constants.WAVE_COUNT_TRIAL as float,
	CACHED_MAP_INDEX: -1.0,
	CACHED_LAN_ADDRESS: "",
	WAVE_PANEL_OPEN: true,
	PLAYER_NAME: "Player",
	WISDOM_UPGRADES_CACHED: {},
	DISPLAY_MODE: DisplayMode.enm.FULLSCREEN as float,
	MISSION_STATUS: {},
	GRAPHICS_QUALITY: GraphicsQuality.QUALITY as float,
}


#########################
###     Built-in      ###
#########################

# NOTE: it is intentional that changed() signal is not
# emitted at the end of _ready(). This is because
# Settings._ready() is called before the majority of the
# game nodes are created (Settings is a singleton). Nodes
# must load initial values manually instead of relying on
# Settings.changed() signal.
func _ready():
	var settings_file: FileAccess = FileAccess.open(_get_settings_path(), FileAccess.READ)

	if settings_file != null and settings_file.get_length() > 0:
		var cache_string: String = settings_file.get_as_text()
		_cache = JSON.parse_string(cache_string) as Dictionary
		_validate_cache()
		
		print_verbose("Opened settings file at path:", settings_file.get_path_absolute())
	else:
		var open_error: Error = FileAccess.get_open_error()
		if open_error == Error.ERR_FILE_NOT_FOUND:
			print_verbose("No settings file found. Will create new one from scratch.")
		else:
			push_error("Failed to open settings file. Error:", error_string(open_error))

		_cache = _default_value_map

#		NOTE: call flush() to save default settings to file.
#		This will create settings file for the first time.
		flush()

	_reset_locked_settings()

	_load_window_settings()

	_load_language()


# The game's texts are only in English
func _load_language():
	TranslationServer.set_locale("en")
	var theme: Theme = preload("res://resources/theme/wc3_theme.tres")
	theme.default_font = Preloads.main_font


#########################
###       Public      ###
#########################

func get_setting(setting: String) -> Variant:
	if !_default_value_map.has(setting):
		push_error("No such setting exists:" % setting)

		return null

	var default_value: Variant = _default_value_map[setting]
	var value: Variant = _cache.get(setting, default_value)

	return value


func is_performance_mode() -> bool:
	return get_setting(GRAPHICS_QUALITY) as int == GraphicsQuality.PERFORMANCE


func get_bool_setting(setting: String) -> bool:
	var value: bool = get_setting(setting) as bool

	return value


func set_setting(setting: String, value: Variant):
	_cache[setting] = value


# Save all changes to file
func flush():
	var settings_file: FileAccess = FileAccess.open(_get_settings_path(), FileAccess.WRITE)
	var cache_string: String = JSON.stringify(_cache, "    ")
	settings_file.store_line(cache_string)

	_load_window_settings()
	
	changed.emit()


func get_interface_size_enum() -> Settings.InterfaceSize:
	var interface_size_int: int = Settings.get_setting(Settings.INTERFACE_SIZE) as int
	var interface_size_enum: Settings.InterfaceSize = interface_size_int as Settings.InterfaceSize
	
	return interface_size_enum


func get_interface_size() -> float:
	var interface_size_enum: Settings.InterfaceSize = get_interface_size_enum()
	var interface_size: float = INTERFACE_SIZE_DICT[interface_size_enum]

	return interface_size


# NOTE: need to convert keys to ints because JSON dicts
# forces keys to be strings.
func get_wisdom_upgrades() -> Dictionary:
	var upgrades_from_file: Dictionary = Settings.get_setting(Settings.WISDOM_UPGRADES_CACHED) as Dictionary
	
	var result: Dictionary = {}

	var upgrade_id_list: Array = WisdomUpgradeProperties.get_id_list()
	for upgrade_id in upgrade_id_list:
		if upgrades_from_file.has(upgrade_id):
			result[upgrade_id] = upgrades_from_file[upgrade_id]
		elif upgrades_from_file.has(str(upgrade_id)):
			result[upgrade_id] = upgrades_from_file[str(upgrade_id)]
		else:
			result[upgrade_id] = false

	return result


#########################
###      Private      ###
#########################

func _validate_cache():
	var cache_was_fixed: bool = false

	for _cache_key in _default_value_map.keys():
		if !_cache.has(_cache_key):
#			NOTE: normal after an update which added a setting
			print_verbose("Settings file doesn't have value for [%s]. Loading default value instead." % _cache_key)
			_cache[_cache_key] = _default_value_map[_cache_key]
			cache_was_fixed = true

#		Cache should have comparable types with the default map
		if typeof(_default_value_map[_cache_key]) != typeof(_cache[_cache_key]):
			push_error("Saved setting [%s] has incorrect type. Loading default value instead." % _cache_key)
			_cache[_cache_key] = _default_value_map[_cache_key]
			cache_was_fixed = true

#	NOTE: need to flush settings if cache was fixed to save
#	fixed settings to file
	if cache_was_fixed:
		flush()


func _load_window_settings():
	var window: Window = get_window()

	var interface_size: float = Settings.get_interface_size()
	window.content_scale_factor = interface_size

	var display_mode_int: int = Settings.get_setting(Settings.DISPLAY_MODE) as int
	var display_mode: DisplayMode.enm = display_mode_int as DisplayMode.enm

#	NOTE: this f-n is called every time settings are saved, so
#	only change the window when the display mode changed.
#	Otherwise a window resized by the player would be reset.
	if display_mode == _applied_display_mode:
		return

	_applied_display_mode = display_mode

#	Test runs can be put on another monitor with
#	"--lan-test-screen=<index>" or "--lan-test-screen=secondary"
#	(the first monitor which isn't the main one), so they don't
#	pop up over the developer's work.
#	NOTE: Godot's screen indexes don't follow the Windows
#	display numbers
	if Globals.is_test_run():
		for arg in OS.get_cmdline_user_args():
			if arg.begins_with("--lan-test-screen="):
				var value: String = arg.get_slice("=", 1)
				var screen: int = int(value)
				if value == "secondary":
					screen = 1 if DisplayServer.get_primary_screen() == 0 else 0
				if screen < DisplayServer.get_screen_count():
					window.mode = Window.MODE_WINDOWED
					window.current_screen = screen

#	Test runs use a borderless window instead of exclusive
#	fullscreen, which takes over the monitor and keeps the
#	mouse inside the game (except the test of display modes)
	var is_display_test: bool = OS.get_cmdline_user_args().has("--lan-test=display")
	if Globals.is_test_run() && !is_display_test && display_mode == DisplayMode.enm.FULLSCREEN:
		display_mode = DisplayMode.enm.BORDERLESS

	Settings.apply_display_mode(window, display_mode)


# Applies display mode so that it works on any screen size:
# - Fullscreen: exclusive fullscreen.
# - Borderless: a borderless window covering the whole screen.
#   NOTE: Godot's non-exclusive fullscreen mode doesn't
#   reliably take effect on Windows when switching from
#   exclusive fullscreen, so a borderless window is used.
# - Windowed: a window at 80% of the screen, centered. The
#   project's base size (2560x1440) would be larger than most
#   screens.
static func apply_display_mode(window: Window, display_mode: DisplayMode.enm):
	var screen: int = window.current_screen
	var usable_rect: Rect2i = DisplayServer.screen_get_usable_rect(screen)
	var screen_rect: Rect2i = Rect2i(DisplayServer.screen_get_position(screen), DisplayServer.screen_get_size(screen))

	window.min_size = WINDOW_MIN_SIZE

	match display_mode:
		DisplayMode.enm.FULLSCREEN:
			window.borderless = false
			window.mode = Window.MODE_EXCLUSIVE_FULLSCREEN
		DisplayMode.enm.BORDERLESS:
			window.mode = Window.MODE_WINDOWED
			window.borderless = true
			window.position = screen_rect.position
#			NOTE: 1px taller than the screen, otherwise Windows
#			treats a borderless window which exactly covers the
#			screen as exclusive fullscreen
			window.size = screen_rect.size + Vector2i(0, 1)
		DisplayMode.enm.WINDOWED:
			window.mode = Window.MODE_WINDOWED
			window.borderless = false
			var window_size: Vector2i = Settings.get_windowed_size(usable_rect.size)
			window.size = window_size
			window.position = usable_rect.position + (usable_rect.size - window_size) / 2


# Returns the largest 16:9 size which fits in 80% of the
# available screen area
static func get_windowed_size(available_size: Vector2i) -> Vector2i:
	var max_size: Vector2 = Vector2(available_size) * WINDOWED_SCREEN_FRACTION
	var width: float = minf(max_size.x, max_size.y * 16.0 / 9.0)
	var height: float = width * 9.0 / 16.0
	var result: Vector2i = Vector2i(roundi(width), roundi(height))
	result = result.max(WINDOW_MIN_SIZE)

	return result


func _get_settings_path() -> String:
	if Globals.is_test_run():
		return TEST_SETTINGS_PATH
	else:
		return SETTINGS_PATH


# NOTE: these settings were removed from the settings menu,
# so they are always reset to their defaults. Plus mode in
# particular changes how towers are rolled, so different
# values between LAN players would cause desyncs.
const LOCKED_SETTINGS: Array[String] = [
	ENABLE_PLUS_MODE,
#	The volume can be set to 0 instead
	ENABLE_SFX,
	SHOW_ALL_DAMAGE_NUMBERS,
	ENABLE_FLOATING_TEXT,
	PROJECTILE_DENSITY,
	ENABLE_MOUSE_SCROLL,
	SHOW_COMBAT_LOG,
]


func _reset_locked_settings():
	for setting in LOCKED_SETTINGS:
		_cache[setting] = _default_value_map[setting]

