class_name SettingsMenu extends PanelContainer


signal cancel_pressed()
signal ok_pressed()


@export var _enable_plus_mode: CheckBox
@export var _damage_numbers: CheckBox
@export var _enable_floating_text: CheckBox
@export var _enable_vfx: CheckBox
@export var _enable_sfx: CheckBox
@export var _enable_mouse_scroll: CheckBox
@export var _show_combat_log: CheckBox
@export var _projectile_density: Slider
@export var _mouse_scroll: Slider
@export var _keyboard_scroll: Slider
@export var _interface_size_button_group: ButtonGroup
@export var _apply_button: Button
@export var _display_mode_combo: OptionButton
@export var _interface_size_button_small: Button
@export var _interface_size_button_medium: Button
@export var _interface_size_button_large: Button
@export var _graphics_combo: OptionButton


var _setting_to_combo_map: Dictionary
var _setting_to_checkbox_map: Dictionary
var _setting_to_slider_map: Dictionary
@onready var _interface_size_button_to_size_map: Dictionary = {
	_interface_size_button_small: Settings.InterfaceSize.SMALL,
	_interface_size_button_medium: Settings.InterfaceSize.MEDIUM,
	_interface_size_button_large: Settings.InterfaceSize.LARGE,
}
# While the controls are filled in, their signals change nothing
var _is_loading: bool = false
var _sfx_volume: HSlider
var _columns: HBoxContainer

const WINDOW_SIZE: Vector2 = Vector2(1400, 1060)
const COLUMN_SEPARATION: int = 24
const SECTION_PADDING: float = 24
const COMBO_SIZE: Vector2 = Vector2(0, 54)
const SIZE_BUTTON_SIZE: Vector2 = Vector2(0, 50)

# Shown at the bottom of the menu, for reading only
const CONTROLS_LIST: Array = [
	["W A S D / arrows", "Move the camera"],
	["Mouse wheel", "Zoom"],
	["F", "Jump to the action"],
	["E / T / I", "Elements, Towers, Items"],
	["N", "Send the next wave"],
	["1 / 2 / 3", "Game speed"],
	["U / R", "Upgrade / sell the selected tower"],
	["Shift + build", "Build another one"],
	["Right click", "Cancel building, or use an item"],
	["Tab", "Wave and Game panels"],
	["Space", "Close all windows"],
	["Enter", "Chat"],
	["Esc", "Game menu"],
]


#########################
###     Built-in      ###
#########################

func _ready():
	_make_sound_section()

#	NOTE: need to setup these maps inside ready() because this map uses @export vars which are not ready before ready()
	_setting_to_combo_map = {
		Settings.DISPLAY_MODE: _display_mode_combo,
	}
	
	for setting in _setting_to_combo_map.keys():
		var combo: OptionButton = _setting_to_combo_map[setting]
		combo.item_selected.connect(_on_combo_changed)
	
	_setting_to_checkbox_map = {
		Settings.ENABLE_PLUS_MODE: _enable_plus_mode,
		Settings.SHOW_DAMAGE_NUMBERS: _damage_numbers,
		Settings.ENABLE_FLOATING_TEXT: _enable_floating_text,
		Settings.ENABLE_VFX: _enable_vfx,
		Settings.ENABLE_SFX: _enable_sfx,
		Settings.ENABLE_MOUSE_SCROLL: _enable_mouse_scroll,
		Settings.SHOW_COMBAT_LOG: _show_combat_log,
	}
	
	for setting in _setting_to_checkbox_map.keys():
		var checkbox: CheckBox = _setting_to_checkbox_map[setting]
		checkbox.pressed.connect(_on_checkbox_pressed)
		
	_setting_to_slider_map = {
		Settings.PROJECTILE_DENSITY: _projectile_density,
		Settings.MOUSE_SCROLL: _mouse_scroll,
		Settings.KEYBOARD_SCROLL: _keyboard_scroll,
		Settings.SFX_VOLUME: _sfx_volume,
	}
	
	for setting in _setting_to_slider_map.keys():
		var slider: Slider = _setting_to_slider_map[setting]
		slider.value_changed.connect(_on_slider_changed)
	
	_interface_size_button_group.pressed.connect(_on_interface_size_button_group_pressed)
	_graphics_combo.item_selected.connect(_on_combo_changed)

	_load_current_settings()
	_hide_removed_settings()
	_add_controls_list()
	_arrange_in_columns()
	_sfx_volume.value_changed.connect(_on_sfx_volume_changed)

#	Every change applies right away, so there is only Back
	var frame: MenuFrame = MenuFrame.create(self, "Settings", WINDOW_SIZE)
	_columns.reparent(frame.body, false)
	$MarginContainer.hide()
	frame.add_back(func(): ok_pressed.emit())


#########################
###       Public      ###
#########################

# NOTE: plus mode was hidden in-game in the original game.
# It is now always hidden, see _hide_removed_settings().
func set_opened_in_game(_opened_in_game: bool):
	pass


#########################
###      Private      ###
#########################

# Only display mode, graphics, interface size, damage numbers,
# visual effects, sound volume and camera speed are shown. The other settings are reset to defaults
# on startup, see Settings.LOCKED_SETTINGS.
func _hide_removed_settings():
	var removed_list: Array[Control] = [
		_enable_plus_mode,
		_enable_sfx,
		_show_combat_log,
		_enable_floating_text,
		_projectile_density,
		_enable_mouse_scroll,
	]

	for control in removed_list:
		control.hide()

#	Labels which belong to removed settings
	var section_display: Node = _display_mode_combo.get_parent()
	section_display.get_node("ProjectileDensityLabel").hide()

#	The chosen size has a gold frame
	for button in _interface_size_button_to_size_map.keys():
		button.flat = false
		button.custom_minimum_size = SIZE_BUTTON_SIZE
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.remove_theme_color_override("font_color")
		button.add_theme_color_override("font_pressed_color", MenuFrame.COLOR_TITLE)
		button.add_theme_color_override("font_hover_pressed_color", MenuFrame.COLOR_TITLE)

	_damage_numbers.text = "Damage numbers"
	_damage_numbers.tooltip_text = "Show damage numbers over creeps for critical hits and spells"


# The misc section only has the sound volume
func _make_sound_section():
	var box: Node = _enable_sfx.get_parent()
	box.get_node("Label").text = "Sound"

	var label: Label = Label.new()
	label.text = "Sound volume"
	box.add_child(label)

	_sfx_volume = _mouse_scroll.duplicate()
	_sfx_volume.name = "SfxVolume"
	_sfx_volume.step = 0.05
	box.add_child(_sfx_volume)


# Left: display and camera. Right: sound and controls. This way
# everything fits without scrolling.
func _arrange_in_columns():
	var content: Container = _get_section(_display_mode_combo).get_parent()
	var columns: HBoxContainer = HBoxContainer.new()
	columns.add_theme_constant_override("separation", COLUMN_SEPARATION)
	content.add_child(columns)
	_columns = columns

	var controls_section: Control = content.get_node("SectionControls")
	for section_list in [
		[_get_section(_display_mode_combo), _get_section(_mouse_scroll)],
		[_get_section(_enable_sfx), controls_section],
	]:
		var column: VBoxContainer = VBoxContainer.new()
		column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		column.size_flags_stretch_ratio = 1.0
		column.add_theme_constant_override("separation", COLUMN_SEPARATION)
		columns.add_child(column)
		for section in section_list:
			section.reparent(column, false)
			_style_section(section)


func _style_section(section: PanelContainer):
#	The lowest box of each column reaches the bottom
	section.size_flags_vertical = Control.SIZE_EXPAND_FILL if section.get_child(0).get_children().any(func(child: Node) -> bool: return child is GridContainer) else Control.SIZE_FILL
	section.add_theme_stylebox_override("panel", MenuFrame.make_card_style(false, SECTION_PADDING))
	for child in section.get_child(0).get_children():
		if child is Label && child.theme_type_variation == &"LabelLarge":
			child.theme_type_variation = &""
			child.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
			child.add_theme_font_size_override("font_size", MenuFrame.FONT_SECTION)
			child.add_theme_color_override("font_color", MenuFrame.COLOR_TITLE)
		elif child is Label:
			child.add_theme_color_override("font_color", MenuFrame.COLOR_MUTED)
		elif child is OptionButton:
			child.size_flags_horizontal = Control.SIZE_FILL
			child.custom_minimum_size = COMBO_SIZE
		elif child is HSlider && child.visible:
			_add_slider_value(child)


# The slider fills the row, with its value in percent behind it
func _add_slider_value(slider: HSlider):
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	slider.get_parent().add_child(row)
	row.get_parent().move_child(row, slider.get_index())
	slider.reparent(row, false)
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	slider.custom_minimum_size.y = 36
	var value_label: Label = MenuFrame.make_label("", MenuFrame.FONT_BODY)
	value_label.custom_minimum_size.x = 80
	value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(value_label)
	var show_value: Callable = func(value: float): value_label.text = "%d%%" % roundi(value * 100)
	slider.value_changed.connect(show_value)
	show_value.call(slider.value)


func _get_section(control: Control) -> Control:
	return control.get_parent().get_parent()


func _add_controls_list():
	var section: PanelContainer = PanelContainer.new()
	section.name = "SectionControls"
	_display_mode_combo.get_parent().get_parent().get_parent().add_child(section)
	var box: VBoxContainer = VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	section.add_child(box)

	var title: Label = Label.new()
	title.text = "Controls"
	title.theme_type_variation = &"LabelLarge"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)

	var grid: GridContainer = GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 30)
	grid.add_theme_constant_override("v_separation", 6)
	box.add_child(grid)
	for row in CONTROLS_LIST:
		var key_label: Label = Label.new()
		key_label.text = row[0]
		key_label.add_theme_color_override("font_color", MenuFrame.COLOR_TITLE)
		grid.add_child(key_label)
		var action_label: Label = Label.new()
		action_label.text = row[1]
		grid.add_child(action_label)


func _load_current_settings():
	_is_loading = true
	var selected_display_mode_int: int = Settings.get_setting(Settings.DISPLAY_MODE) as int
	_display_mode_combo.select(selected_display_mode_int)
	
	for setting in _setting_to_checkbox_map.keys():
		var checkbox: CheckBox = _setting_to_checkbox_map[setting]
		var enabled: bool = Settings.get_bool_setting(setting)
		checkbox.set_pressed(enabled)
		
	for setting in _setting_to_slider_map.keys():
		var slider: Slider = _setting_to_slider_map[setting]
		var value: float = Settings.get_setting(setting) as float
		slider.value = value
	
#	NOTE: option index is the Settings.GraphicsQuality value
	_graphics_combo.select(Settings.get_setting(Settings.GRAPHICS_QUALITY) as int)

	var selected_interface_size: Settings.InterfaceSize = Settings.get_interface_size_enum()
	for button in _interface_size_button_to_size_map.keys():
		var button_interface_size: Settings.InterfaceSize = _interface_size_button_to_size_map[button]
		var button_is_selected: bool = button_interface_size == selected_interface_size
		
		if button_is_selected:
			button.set_pressed(true)
			break
	
	_is_loading = false


# NOTE: the display setting is a special case and is not
# handled here. Instead, it's handled in
# _on_display_mode_combo_item_selected()
func _apply_changes():
	for setting in _setting_to_checkbox_map.keys():
		var checkbox: CheckBox = _setting_to_checkbox_map[setting]
		var enabled: bool = checkbox.is_pressed()
		Settings.set_setting(setting, enabled)
	
	for setting in _setting_to_slider_map.keys():
		var slider: Slider = _setting_to_slider_map[setting]
		var value: float = slider.value
		Settings.set_setting(setting, value)
	
	Settings.set_setting(Settings.GRAPHICS_QUALITY, _graphics_combo.selected)

	var pressed_interface_size_button: Button = _interface_size_button_group.get_pressed_button()
	var selected_interface_size: Settings.InterfaceSize = _interface_size_button_to_size_map[pressed_interface_size_button]
	Settings.set_setting(Settings.INTERFACE_SIZE, selected_interface_size)

	# NOTE: tricky interaction here, if the player disabled
	# the "plus mode" setting in the menu, then we need to
	# also disable all of the "plus mode" upgrades before
	# saving settings. The function below does this.
	_filter_wisdom_upgrades_based_on_plus_mode()
	
	Settings.flush()


func _on_setting_changed():
	if !_is_loading:
		_apply_changes()


# Disable all "plus mode" wisdom upgrades. This will also be
# reflected in the wisdom upgrade UI in Profile menu because
# Profile menu will pull in the changes when Profile menu is
# opened.
func _filter_wisdom_upgrades_based_on_plus_mode():
	var plus_mode_is_enabled: bool = Settings.get_bool_setting(Settings.ENABLE_PLUS_MODE)

	# If plus mode is enabled, do not need to filter
	# anything because all upgrades are available
	if plus_mode_is_enabled:
		return

	var upgrades_cache: Dictionary = Settings.get_wisdom_upgrades()
	var plus_mode_upgrade_list: Array = WisdomUpgradeProperties.get_plus_mode_upgrade_list()

	for upgrade in plus_mode_upgrade_list:
		upgrades_cache[upgrade] = false

	Settings.set_setting(Settings.WISDOM_UPGRADES_CACHED, upgrades_cache)


#########################
###     Callbacks     ###
#########################

func _on_cancel_button_pressed():
	_load_current_settings()
	cancel_pressed.emit()


func _on_apply_button_pressed():
	_apply_changes()


func _on_ok_button_pressed():
	ok_pressed.emit()


func _on_interface_size_button_group_pressed(_button: BaseButton):
	_on_setting_changed()


func _on_slider_changed(_value: float):
	_on_setting_changed()


# So the new volume can be heard right away
func _on_sfx_volume_changed(_value: float):
	if !_is_loading:
		SFX.play_sfx(SfxPaths.BUTTON_CLICK)


func _on_combo_changed(_index: int):
	_on_setting_changed()


func _on_checkbox_pressed():
	_on_setting_changed()


# Load current settings when menu is opened. Need to do this because settings can get changed outside of this menu, in code.
func _on_visibility_changed():
	if visible:
		_load_current_settings()


func _on_display_mode_combo_item_selected(index: int):
	var display_mode_int: int = index
	Settings.set_setting(Settings.DISPLAY_MODE, display_mode_int)
	_on_setting_changed()

