class_name TopBar extends Control


# Decorated bar at the top of the screen which holds the
# Wave/Game status buttons, player resources and the
# Elements/Towers/Items buttons.
#
# The bar texture is drawn in pieces so that it can span any
# screen width: the decorated ends keep their shape, the
# plain band between them is tiled and a shield is drawn in
# the center.
#
# NOTE: existing HUD elements are moved into the bar by
# HUD.setup_top_bar(), so their scripts and signals keep
# working without changes.

# NOTE: images are in art/hud/, made from the magenta-keyed
# originals in art/source/
const TEXTURE: Texture2D = preload("res://art/hud/top_bar.png")
const SHIELD_TEXTURE: Texture2D = preload("res://art/hud/top_bar_shield.png")
# Shield hangs below the band, like the end banners
const SHIELD_HEIGHT: float = 158
const SHIELD_TOP: float = 2
# Inner area of the shield, inside the gold frame, as
# fractions of the shield image size. Measured from
# art/hud/top_bar_shield.png. The worker portrait is drawn
# in this area.
const SHIELD_INNER_POLYGON: PackedVector2Array = [
	Vector2(0.085, 0.10), Vector2(0.30, 0.09), Vector2(0.50, 0.08), Vector2(0.70, 0.09), Vector2(0.915, 0.10),
	Vector2(0.915, 0.45), Vector2(0.895, 0.60), Vector2(0.83, 0.71), Vector2(0.75, 0.80), Vector2(0.63, 0.87), Vector2(0.50, 0.91),
	Vector2(0.37, 0.87), Vector2(0.25, 0.80), Vector2(0.17, 0.71), Vector2(0.105, 0.60), Vector2(0.085, 0.45),
]
# Shows the portrait a bit higher in the shield, by skipping
# this fraction of the top of the portrait image
const PORTRAIT_SHIFT_UP: float = 0.08
const SCALE: float = 0.72

# Regions of the texture, in texture pixels. Measured from
# the image: the decorated ends (scrollwork and banner) are
# CAP_WIDTH wide, the band between them is plain and is
# tiled to fill any screen width.
const TEXTURE_WIDTH: float = 1446
const TEXTURE_HEIGHT: float = 163
const CAP_WIDTH: float = 235
const LEFT_CAP: Rect2 = Rect2(0, 0, CAP_WIDTH, TEXTURE_HEIGHT)
const RIGHT_CAP: Rect2 = Rect2(TEXTURE_WIDTH - CAP_WIDTH, 0, CAP_WIDTH, TEXTURE_HEIGHT)
const BAND_FILL: Rect2 = Rect2(500, 0, 200, TEXTURE_HEIGHT)
# Bottom edge of the band, the end banners hang below it
const BAND_BOTTOM: float = 153
# Dark inner area of the band, where content goes
const INNER_TOP: float = 12
const INNER_BOTTOM: float = 143
const CONTENT_PADDING: float = 24
# The left buttons start this far from the end of the left
# banner's frame: a little into it, under its top ornament
const LEFT_SLOT_OFFSET: float = -30

const BUTTON_SIZE: Vector2 = Vector2(65, 65)
# Menu button icons fade out from this fraction of their radius
const ROUND_ICON_FADE_START: float = 0.8
const RESOURCE_ICON_SIZE: Vector2 = Vector2(58, 58)
# Top bar buttons are gold, a lighter gold under the mouse
const BUTTON_HOVER_COLOR: Color = Color(1.0, 0.92, 0.55)
# Space between the Menu button and the other top bar buttons
const MENU_BUTTON_GAP: float = 40.0
const SLOT_SEPARATION: int = 12
const RESOURCE_WIDTH: float = 155.0
# Below this width (the Large interface size) everything in the
# left half moves closer, or the gold ends up under the portrait
const TIGHT_WIDTH: float = 2400.0
# The hotkey letter in the top right corner of the round menu
# buttons, see adopt_menu_button()
const KEY_BADGE_FONT_SIZE: int = 24
const KEY_BADGE_OFFSET: Vector2 = Vector2(2, -8)

var _left_slot: HBoxContainer
var _right_slot: HBoxContainer
var _status_button_group: ButtonGroup
var _menu_button: Button
var _menu_gap: Control = null
# Portrait of the local player's worker, drawn inside the
# shield. Null until the worker is selected.
var _portrait: Texture2D = null
# Over the shield: hovering the portrait shows the worker's
# name and abilities
var _portrait_hover: PortraitHover


# A see-through area with a rich text tooltip
class PortraitHover extends Control:
	func _make_custom_tooltip(for_text: String) -> Object:
		return Utils.make_rich_text_tooltip(for_text)


#########################
###     Built-in      ###
#########################

func _ready():
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	offset_bottom = get_bar_height()

	_left_slot = _make_slot()
	_right_slot = _make_slot()

	_portrait_hover = PortraitHover.new()
	_portrait_hover.name = "PortraitHover"
	_portrait_hover.mouse_filter = Control.MOUSE_FILTER_PASS
	add_child(_portrait_hover)

	resized.connect(_update_layout)
	_update_layout()


func _draw():
	var width: float = size.x
	var left_end: float = LEFT_CAP.size.x * SCALE
	var right_start: float = width - RIGHT_CAP.size.x * SCALE
	var height: float = get_bar_height()

	_draw_band(left_end, right_start, height)
	draw_texture_rect_region(TEXTURE, Rect2(0, 0, left_end, height), LEFT_CAP)
	draw_texture_rect_region(TEXTURE, Rect2(right_start, 0, RIGHT_CAP.size.x * SCALE, height), RIGHT_CAP)
	draw_texture_rect(SHIELD_TEXTURE, _get_shield_rect(), false)

	if _portrait != null:
		_draw_portrait_in_shield()


#########################
###       Public      ###
#########################

# Bottom of the bar band. Menus which open below the bar
# should start at this y position.
static func get_band_bottom() -> float:
	return BAND_BOTTOM * SCALE


func get_bar_height() -> float:
	return TEXTURE_HEIGHT * SCALE


# Adds Wave/Game status toggle buttons. Clicking the open
# tab's button again closes the menu.
func add_status_buttons(top_left_menu: TopLeftMenu):
	_status_button_group = ButtonGroup.new()
	_status_button_group.allow_unpress = true

	var tab_names: Array[String] = ["Wave", "Game"]
	for i in range(0, tab_names.size()):
		var button: Button = Button.new()
		button.text = tab_names[i]
		button.toggle_mode = true
		button.button_group = _status_button_group
		button.focus_mode = Control.FOCUS_NONE
		button.custom_minimum_size = Vector2(108, 50)
		button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		button.tooltip_text = "Show %s status. Click again to hide." % tab_names[i].to_lower()
#		Gold like the other top bar buttons, white while its
#		window is open
		button.add_theme_font_size_override("font_size", 23)
		button.add_theme_color_override("font_color", Color.GOLD)
		button.add_theme_color_override("font_hover_color", BUTTON_HOVER_COLOR)
		button.add_theme_color_override("font_pressed_color", Color.WHITE)
		button.add_theme_color_override("font_hover_pressed_color", Color.WHITE)
		_left_slot.add_child(button)

	_status_button_group.pressed.connect(
		func(_button: BaseButton):
			_update_status_menu(top_left_menu)
	)

#	NOTE: also update when a button is unpressed, which
#	doesn't emit ButtonGroup.pressed
	for button in _status_button_group.get_buttons():
		button.toggled.connect(func(_value: bool): _update_status_menu(top_left_menu))

#	Wave status is open at the start of the game, unless the
#	player closed it in the last one
	if Globals.is_test_run() || Settings.get_bool_setting(Settings.WAVE_PANEL_OPEN):
		_status_button_group.get_buttons()[0].button_pressed = true
	_update_status_menu(top_left_menu)
	for button in _status_button_group.get_buttons():
		button.toggled.connect(func(_value: bool): _save_wave_panel_open())

#	Start game / Next wave are moved here from wave status, so
#	they can be pressed without opening it. They stay connected
#	to wave status, which shows and hides them.
	var wave_status: WaveStatus = top_left_menu._wave_status
	for button in [wave_status._start_game_button, wave_status._start_next_wave_button]:
		button.reparent(_left_slot, false)
#		Wide enough for "Start game (N)"
		button.custom_minimum_size = Vector2(176, 50)
		button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		button.add_theme_font_size_override("font_size", 23)
		button.add_theme_color_override("font_color", Color.GOLD)
		button.add_theme_color_override("font_hover_color", BUTTON_HOVER_COLOR)

#	Menu: the same as pressing Esc
	_menu_button = Button.new()
	_menu_button.text = "Menu"
	_menu_button.focus_mode = Control.FOCUS_NONE
	_menu_button.custom_minimum_size = Vector2(108, 50)
	_menu_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_menu_button.tooltip_text = "Open the game menu (Esc)"
	_menu_button.add_theme_font_size_override("font_size", 23)
	_menu_button.add_theme_color_override("font_color", Color.GOLD)
	_menu_button.add_theme_color_override("font_hover_color", BUTTON_HOVER_COLOR)
	_menu_button.pressed.connect(func(): EventBus.player_requested_game_menu.emit())
#	NOTE: first in the bar, in the top left corner, a little apart
#	from the Wave, Game and Next wave buttons
	_left_slot.add_child(_menu_button)
	_left_slot.move_child(_menu_button, 0)
	_menu_gap = Control.new()
	_menu_gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_left_slot.add_child(_menu_gap)
	_left_slot.move_child(_menu_gap, 1)
	_update_layout()


func add_left_spacer():
	var spacer: Control = Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_left_slot.add_child(spacer)


func add_right_spacer():
	var spacer: Control = Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_right_slot.add_child(spacer)


# Moves an existing control into the left or right half of
# the bar
func adopt(control: Control, to_left: bool):
	var slot: HBoxContainer = _left_slot if to_left else _right_slot
	control.reparent(slot, false)
	control.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	control.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN


# Moves a resource display into the bar, with a new icon and
# without its own background, since the bar is the
# background
func adopt_resource(resource_panel: ResourceStatusPanel, icon: Texture2D, to_left: bool):
	resource_panel.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	resource_panel._icon.texture = icon
	resource_panel._icon.custom_minimum_size = RESOURCE_ICON_SIZE
	resource_panel._icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	resource_panel._icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	resource_panel._icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	resource_panel._label.get_parent().size_flags_vertical = Control.SIZE_SHRINK_CENTER
	resource_panel._label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	resource_panel._label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	resource_panel.custom_minimum_size = Vector2(RESOURCE_WIDTH, RESOURCE_ICON_SIZE.y)
	adopt(resource_panel, to_left)
	_update_layout()


# key is the hotkey letter shown in the button's top right
# corner, if any
func adopt_menu_button(button: MenuExpandingButton, key: String = ""):
	button.show_connector_panel = false
	button.custom_minimum_size = BUTTON_SIZE
	if button.icon != null:
		button.icon = _make_round_icon(button.icon)
	adopt(button, false)

	if !key.is_empty():
		var badge: Label = Label.new()
		badge.text = key
		badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		badge.add_theme_font_size_override("font_size", KEY_BADGE_FONT_SIZE)
		badge.add_theme_color_override("font_color", Color.GOLD)
		badge.add_theme_color_override("font_outline_color", Color.BLACK)
		badge.add_theme_constant_override("outline_size", 5)
		button.add_child(badge)
		badge.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE)
		badge.position += KEY_BADGE_OFFSET


#########################
###      Private      ###
#########################

# The icon with its square corners faded out: a round icon with
# a soft edge, so it sits on the bar without a square outline
func _make_round_icon(texture: Texture2D) -> Texture2D:
	var image: Image = Utils.get_texture_image(texture)
	var center: Vector2 = Vector2(image.get_size()) / 2.0
	var radius: float = minf(center.x, center.y)
	for y in range(image.get_height()):
		for x in range(image.get_width()):
			var distance: float = (Vector2(x, y) + Vector2(0.5, 0.5)).distance_to(center) / radius
			var color: Color = image.get_pixel(x, y)
			color.a *= 1.0 - smoothstep(ROUND_ICON_FADE_START, 1.0, distance)
			image.set_pixel(x, y, color)

	return ImageTexture.create_from_image(image)


func _make_slot() -> HBoxContainer:
	var slot: HBoxContainer = HBoxContainer.new()
	slot.add_theme_constant_override("separation", SLOT_SEPARATION)
	slot.alignment = BoxContainer.ALIGNMENT_BEGIN
	slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(slot)

	return slot


func _update_layout():
	var width: float = size.x
	var left_end: float = LEFT_CAP.size.x * SCALE
	var right_start: float = width - RIGHT_CAP.size.x * SCALE
	var shield_rect: Rect2 = _get_shield_rect()
	var top: float = INNER_TOP * SCALE
	var height: float = (INNER_BOTTOM - INNER_TOP) * SCALE

	var is_tight: bool = width < TIGHT_WIDTH
	_left_slot.add_theme_constant_override("separation", 4 if is_tight else SLOT_SEPARATION)
	if _menu_gap != null:
		_menu_gap.custom_minimum_size.x = 0.0 if is_tight else MENU_BUTTON_GAP
	for child in _left_slot.get_children():
		if child is ResourceStatusPanel:
			child.custom_minimum_size.x = 140.0 if is_tight else RESOURCE_WIDTH

	_left_slot.position = Vector2(left_end + LEFT_SLOT_OFFSET, top)
	_left_slot.size = Vector2(shield_rect.position.x - left_end - LEFT_SLOT_OFFSET - CONTENT_PADDING, height)
	_right_slot.position = Vector2(shield_rect.end.x + CONTENT_PADDING, top)
	_right_slot.size = Vector2(right_start - shield_rect.end.x - CONTENT_PADDING * 2, height)
	_portrait_hover.position = shield_rect.position
	_portrait_hover.size = shield_rect.size

	queue_redraw()


# Draws the worker portrait inside the shield's gold frame,
# covering the griffin. The portrait is clipped to the shape
# of the shield by drawing it as a textured polygon.
func _draw_portrait_in_shield():
	var shield_rect: Rect2 = _get_shield_rect()
	var points: PackedVector2Array = PackedVector2Array()
	var uvs: PackedVector2Array = PackedVector2Array()

	var bounds: Rect2 = _get_polygon_bounds(SHIELD_INNER_POLYGON)
#	NOTE: portraits are square and the shield is taller than
#	it is wide, so use the middle part of the portrait's
#	width
	var shield_aspect: float = (bounds.size.x * shield_rect.size.x) / (bounds.size.y * shield_rect.size.y)
	var u_width: float = shield_aspect * (1.0 - PORTRAIT_SHIFT_UP)
	var u_margin: float = (1.0 - u_width) / 2

	for point in SHIELD_INNER_POLYGON:
		points.append(shield_rect.position + point * shield_rect.size)
		var normalized: Vector2 = (point - bounds.position) / bounds.size
		uvs.append(Vector2(u_margin + normalized.x * u_width, PORTRAIT_SHIFT_UP + normalized.y * (1.0 - PORTRAIT_SHIFT_UP)))

	draw_polygon(points, PackedColorArray([Color.WHITE]), uvs, _portrait)

#	Gold line to hide the seam between portrait and frame
	var outline: PackedVector2Array = points.duplicate()
	outline.append(points[0])
	draw_polyline(outline, Color(0.85, 0.68, 0.3), 2.0, true)


static func _get_polygon_bounds(polygon: PackedVector2Array) -> Rect2:
	var bounds: Rect2 = Rect2(polygon[0], Vector2.ZERO)
	for point in polygon:
		bounds = bounds.expand(point)

	return bounds


func _get_shield_rect() -> Rect2:
	var shield_size: Vector2 = SHIELD_TEXTURE.get_size() * (SHIELD_HEIGHT / SHIELD_TEXTURE.get_height())
	var shield_position: Vector2 = Vector2((size.x - shield_size.x) / 2, SHIELD_TOP)

	return Rect2(shield_position, shield_size)


func _draw_band(from_x: float, to_x: float, height: float):
	var tile_width: float = BAND_FILL.size.x * SCALE
	var x: float = from_x
	while x < to_x:
		var piece_width: float = minf(tile_width, to_x - x)
		var source: Rect2 = Rect2(BAND_FILL.position, Vector2(piece_width / SCALE, BAND_FILL.size.y))
		draw_texture_rect_region(TEXTURE, Rect2(x, 0, piece_width, height), source)
		x += piece_width


# Closed -> Wave -> Game -> closed, for the Tab key
func cycle_status_menu():
	var buttons: Array[BaseButton] = _status_button_group.get_buttons()
	var pressed_index: int = buttons.find(_status_button_group.get_pressed_button())
	var next_index: int = pressed_index + 1
	if next_index < buttons.size():
		buttons[next_index].button_pressed = true
	else:
		buttons[pressed_index].button_pressed = false


func _save_wave_panel_open():
	if Globals.is_test_run():
		return

#	NOTE: written to the file with the next change of settings or
#	when the run is left, see HUD
	Settings.set_setting(Settings.WAVE_PANEL_OPEN, _status_button_group.get_pressed_button() != null)


func close_status_menu():
	var pressed_button: BaseButton = _status_button_group.get_pressed_button()
	if pressed_button != null:
		pressed_button.button_pressed = false


func _update_status_menu(top_left_menu: TopLeftMenu):
	var pressed_button: BaseButton = _status_button_group.get_pressed_button()
	var tab_index: int = -1
	if pressed_button != null:
		tab_index = _status_button_group.get_buttons().find(pressed_button)

	top_left_menu.show_tab(tab_index)


# Bottom of the shield. Menus which open below the center of
# the bar should start at this y position.
static func get_shield_bottom() -> float:
	return SHIELD_TOP + SHIELD_HEIGHT


# Shows the worker in the shield: its portrait, and its name
# and abilities when hovered
func set_worker(builder_id: int):
	_portrait = load(BuilderProperties.get_icon_path(builder_id))
	var display_name: String = BuilderProperties.get_display_name(builder_id)
	var description: String = BuilderProperties.get_description(builder_id)
	_portrait_hover.tooltip_text = "[color=GOLD]%s[/color]\n \n%s" % [display_name, description]
	queue_redraw()
