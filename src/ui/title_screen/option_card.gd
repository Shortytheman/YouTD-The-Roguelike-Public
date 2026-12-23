class_name OptionCard extends PanelContainer


# A game option which can be turned on and off by clicking it:
# icon, title, description and ON/OFF on the right. Used for
# the "Play together" options.
#
# NOTE: fixed size, nothing moves when it is toggled.

signal toggled(is_on: bool)

const CARD_SIZE: Vector2 = Vector2(560, 104)
const ICON_SIZE: Vector2 = Vector2(64, 64)
const ON_BORDER: Color = Color(1.0, 0.8, 0.25)
const OFF_BORDER: Color = Color(0.35, 0.38, 0.45)
const ON_BACKGROUND: Color = Color(0.2, 0.17, 0.08, 0.9)
const OFF_BACKGROUND: Color = Color(0.06, 0.07, 0.1, 0.9)

var _is_on: bool = false
var _editable: bool = true
var _available: bool = true
# Shown, but can't be turned on yet
var _coming_soon: bool = false
var _check: Label


func _init(title: String, description_text: String, icon_path: String, coming_soon: bool = false):
	_coming_soon = coming_soon
	custom_minimum_size = CARD_SIZE
	gui_input.connect(_on_gui_input)

	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(row)

	var icon: TextureRect = TextureRect.new()
	icon.texture = load(icon_path)
	icon.custom_minimum_size = ICON_SIZE
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(icon)

	var text_box: VBoxContainer = VBoxContainer.new()
	text_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text_box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	text_box.add_theme_constant_override("separation", 0)
	text_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(text_box)

	var name_label: Label = Label.new()
	name_label.text = title
	name_label.add_theme_color_override("font_color", Color.GOLD)
	name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	text_box.add_child(name_label)

	var description: Label = Label.new()
	description.text = description_text
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	description.add_theme_font_size_override("font_size", 21)
	description.add_theme_color_override("font_color", Color(0.78, 0.8, 0.85))
	description.mouse_filter = Control.MOUSE_FILTER_IGNORE
	text_box.add_child(description)

	_check = Label.new()
	_check.custom_minimum_size = Vector2(70, 0)
	_check.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_check.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_check.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(_check)

	_update()


#########################
###       Public      ###
#########################

func is_on() -> bool:
	return _is_on && _available && !_coming_soon


func set_on(value: bool):
	_is_on = value
	_update()


func set_editable(value: bool):
	_editable = value
	_update()


# Not available: greyed out and off, for example sharing in FFA
func set_available(value: bool):
	_available = value
	_update()


#########################
###      Private      ###
#########################

func _update():
	var shown_on: bool = is_on()
	var clickable: bool = _editable && _available && !_coming_soon

	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = ON_BACKGROUND if shown_on else OFF_BACKGROUND
	style.border_color = ON_BORDER if shown_on else OFF_BORDER
	style.set_border_width_all(3 if shown_on else 2)
	style.set_corner_radius_all(6)
	style.set_content_margin_all(12)
	add_theme_stylebox_override("panel", style)
	modulate = Color.WHITE if _available && !_coming_soon else Color(1, 1, 1, 0.45)
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if clickable else Control.CURSOR_ARROW

	if _coming_soon:
		_check.text = "Soon"
		_check.add_theme_font_size_override("font_size", 21)
		_check.add_theme_color_override("font_color", Color(0.7, 0.72, 0.78))
	else:
		_check.text = "ON" if shown_on else "OFF"
		_check.add_theme_font_size_override("font_size", 22)
		_check.add_theme_color_override("font_color", ON_BORDER if shown_on else Color(0.55, 0.58, 0.65))


func _on_gui_input(event: InputEvent):
	var click: InputEventMouseButton = event as InputEventMouseButton
	if click == null || !click.pressed || click.button_index != MOUSE_BUTTON_LEFT:
		return
	if !_editable || !_available || _coming_soon:
		return

	_is_on = !_is_on
	_update()
	toggled.emit(_is_on)
