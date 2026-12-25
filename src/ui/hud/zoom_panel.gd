class_name ZoomPanel extends VBoxContainer


# Small zoom buttons in the top left corner, under the banner:
# "Zoom" and the levels 1-5 under it, 1 is the farthest out.
# For picking a zoom without the mouse wheel, which is easy to
# overshoot on a laptop touchpad. More visible while hovered.
# Under them, "Auto" picks when the next wave is sent by
# itself.
#
# NOTE: UI is created programmatically in make().

const BUTTON_SIZE: Vector2 = Vector2(60, 44)
const FONT_SIZE: int = 20
# The Auto list's items, bigger to be easy to hit
const POPUP_FONT_SIZE: int = 26
const IDLE_ALPHA: float = 0.8
const HOVER_ALPHA: float = 1.0
# Under the banner in the top left corner, left of the wave
# panel
const POSITION: Vector2 = Vector2(6, 116)
const CURRENT_COLOR: Color = MenuFrame.COLOR_TITLE
# See RoguelikeHud, which keeps its buttons under this panel
const GROUP: String = "zoom_panel"
# Seconds after a wave has spawned until the next one is sent
const AUTOSPAWN_MAX: int = 15
const AUTOSPAWN_WIDTH: float = 104
# Around the text, less than on the big buttons of the theme
const ZOOM_PADDING: float = 6
const ACTION_PADDING: float = 10
const ARROW_SPACE: float = 34
const BUTTON_STYLES: Dictionary = {
	"normal": "res://resources/theme/unit_button/small_button_normal.tres",
	"hover": "res://resources/theme/unit_button/small_button_hover.tres",
	"pressed": "res://resources/theme/menu/button_pressed.tres",
	"hover_pressed": "res://resources/theme/menu/button_pressed.tres",
}
# The pick takes effect once the game has run its action, until
# then the dropdown keeps showing it
const AUTOSPAWN_SYNC_DELAY_MSEC: int = 1000
const ACTION_TOOLTIP: String = "Jump to the action (F): where your towers are shooting at creeps right now."
const AUTOSPAWN_TOOLTIP: String = "Auto-send the next wave this many seconds after a wave has spawned. For the whole team."

var _camera_controller: CameraController
var _button_list: Array[Button] = []
var _autospawn_button: OptionButton
# Ticks (msec) when the player picked a time, see _process()
var _autospawn_picked_msec: int = -AUTOSPAWN_SYNC_DELAY_MSEC


#########################
###     Built-in      ###
#########################

func _ready():
	add_to_group(GROUP)
	modulate.a = IDLE_ALPHA
	mouse_entered.connect(_set_hovered.bind(true))
	mouse_exited.connect(_set_hovered.bind(false))
	_camera_controller.camera_zoomed.connect(_on_camera_zoomed)
	_update_current_level()


# Shows the team's setting, which a teammate or the chat
# command can also change
func _process(_delta: float):
	var local_player: Player = PlayerManager.get_local_player()
	if local_player == null:
		return
	if Time.get_ticks_msec() - _autospawn_picked_msec < AUTOSPAWN_SYNC_DELAY_MSEC:
		return

	var autospawn_time: int = maxi(0, roundi(local_player.get_team().get_autospawn_time()))
	if _autospawn_button.get_selected_id() == autospawn_time:
		return
	if _autospawn_button.get_item_index(autospawn_time) == -1:
		_autospawn_button.add_item("%ds" % autospawn_time, autospawn_time)
	_autospawn_button.select(_autospawn_button.get_item_index(autospawn_time))


#########################
###       Public      ###
#########################

static func make(camera_controller: CameraController) -> ZoomPanel:
	var panel: ZoomPanel = ZoomPanel.new()
	panel._camera_controller = camera_controller
	panel.mouse_filter = Control.MOUSE_FILTER_PASS
	panel.add_theme_constant_override("separation", 2)
	panel.position = POSITION

	var title: Label = Label.new()
	title.text = "Zoom"
	title.add_theme_font_size_override("font_size", FONT_SIZE)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	panel.add_child(title)

	for level in range(1, CameraController.ZOOM_LEVELS.size() + 1):
		var button: Button = Button.new()
		button.text = str(level)
		button.custom_minimum_size = BUTTON_SIZE
		_set_padding(button, ZOOM_PADDING, ZOOM_PADDING)
		button.focus_mode = Control.FOCUS_NONE
		button.add_theme_font_size_override("font_size", FONT_SIZE)
		button.tooltip_text = "Zoom level %d" % level
		button.pressed.connect(panel._on_level_pressed.bind(level))
		button.mouse_entered.connect(panel._set_hovered.bind(true))
		button.mouse_exited.connect(panel._set_hovered.bind(false))
		button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		panel.add_child(button)
		panel._button_list.append(button)

#	Jump to where your towers are shooting, see
#	CameraController.jump_to_action()
	var action_spacer: Control = Control.new()
	action_spacer.custom_minimum_size = Vector2(0, 4)
	panel.add_child(action_spacer)

	var action_button: Button = Button.new()
	action_button.text = "Action"
	_set_padding(action_button, ACTION_PADDING, ACTION_PADDING)
	action_button.custom_minimum_size = Vector2(AUTOSPAWN_WIDTH, BUTTON_SIZE.y)
	action_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	action_button.focus_mode = Control.FOCUS_NONE
	action_button.add_theme_font_size_override("font_size", FONT_SIZE)
	action_button.tooltip_text = ACTION_TOOLTIP
	action_button.pressed.connect(func(): camera_controller.jump_to_action())
	action_button.mouse_entered.connect(panel._set_hovered.bind(true))
	action_button.mouse_exited.connect(panel._set_hovered.bind(false))
	panel.add_child(action_button)

#	Auto-send the next wave, for the whole team. Same as the
#	"/autospawn" chat command.
	var spacer: Control = Control.new()
	spacer.custom_minimum_size = Vector2(0, 10)
	panel.add_child(spacer)

	var auto_title: Label = Label.new()
	auto_title.text = "Auto"
	auto_title.add_theme_font_size_override("font_size", FONT_SIZE)
	auto_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	auto_title.tooltip_text = AUTOSPAWN_TOOLTIP
	auto_title.mouse_filter = Control.MOUSE_FILTER_PASS
	panel.add_child(auto_title)

	var autospawn_button: OptionButton = OptionButton.new()
	_set_padding(autospawn_button, ACTION_PADDING, ARROW_SPACE)
	autospawn_button.custom_minimum_size = Vector2(AUTOSPAWN_WIDTH, BUTTON_SIZE.y)
	autospawn_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	autospawn_button.focus_mode = Control.FOCUS_NONE
	autospawn_button.fit_to_longest_item = true
	autospawn_button.add_theme_font_size_override("font_size", FONT_SIZE)
	autospawn_button.get_popup().add_theme_font_size_override("font_size", POPUP_FONT_SIZE)
	autospawn_button.tooltip_text = AUTOSPAWN_TOOLTIP
	autospawn_button.add_item("Off", 0)
	for seconds in range(1, AUTOSPAWN_MAX + 1):
		autospawn_button.add_item("%ds" % seconds, seconds)
	autospawn_button.item_selected.connect(panel._on_autospawn_selected)
	autospawn_button.mouse_entered.connect(panel._set_hovered.bind(true))
	autospawn_button.mouse_exited.connect(panel._set_hovered.bind(false))
	panel.add_child(autospawn_button)
	panel._autospawn_button = autospawn_button

	return panel


#########################
###      Private      ###
#########################

static func _set_padding(button: Button, left: float, right: float):
	for style_name in BUTTON_STYLES:
		var style: StyleBox = load(BUTTON_STYLES[style_name]).duplicate()
		style.content_margin_left = left
		style.content_margin_right = right
		style.content_margin_top = 4
		style.content_margin_bottom = 4
		button.add_theme_stylebox_override(style_name, style)


func _set_hovered(hovered: bool):
	modulate.a = HOVER_ALPHA if hovered else IDLE_ALPHA


func _update_current_level():
	var current_level: int = _camera_controller.get_zoom_level()
	for i in _button_list.size():
		var button: Button = _button_list[i]
		if i + 1 == current_level:
			button.add_theme_color_override("font_color", CURRENT_COLOR)
		else:
			button.remove_theme_color_override("font_color")


#########################
###     Callbacks     ###
#########################

func _on_level_pressed(level: int):
	_camera_controller.set_zoom_level(level)


func _on_camera_zoomed(_zoom_value: float):
	_update_current_level()


func _on_autospawn_selected(index: int):
	_autospawn_picked_msec = Time.get_ticks_msec()
	EventBus.player_requested_autospawn_time.emit(_autospawn_button.get_item_id(index))
