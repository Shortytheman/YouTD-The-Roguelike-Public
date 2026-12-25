class_name EncyclopediaGenericTab extends VBoxContainer


signal filter_changed()
signal close_pressed()


@export var _info_label: RichTextLabel
@export var _button_grid: GridContainer
@export var _selected_tower_button: TowerButton
@export var _selected_item_button: ItemButton
@export var _selected_name_label: Label
@export var _search_text_edit: LineEdit

@export var _item_type_filter_container: HBoxContainer
@export var _regular_check: CheckBox
@export var _oil_check: CheckBox
@export var _consumable_check: CheckBox

@export var _element_filter_container: HBoxContainer
@export var _ice_check: CheckBox
@export var _nature_check: CheckBox
@export var _fire_check: CheckBox
@export var _astral_check: CheckBox
@export var _darkness_check: CheckBox
@export var _iron_check: CheckBox
@export var _storm_check: CheckBox

@export var _ice_label: Label
@export var _nature_label: Label
@export var _fire_label: Label
@export var _astral_label: Label
@export var _darkness_label: Label
@export var _iron_label: Label
@export var _storm_label: Label

@export var _common_check: CheckBox
@export var _uncommon_check: CheckBox
@export var _rare_check: CheckBox
@export var _unique_check: CheckBox

@export var _common_label: Label
@export var _uncommon_label: Label
@export var _rare_label: Label
@export var _unique_label: Label

@onready var _item_type_check_map: Dictionary = {
	ItemType.enm.REGULAR: _regular_check,
	ItemType.enm.OIL: _oil_check,
	ItemType.enm.CONSUMABLE: _consumable_check,
}

@onready var _element_check_map: Dictionary = {
	Element.enm.ICE: _ice_check,
	Element.enm.NATURE: _nature_check,
	Element.enm.FIRE: _fire_check,
	Element.enm.ASTRAL: _astral_check,
	Element.enm.DARKNESS: _darkness_check,
	Element.enm.IRON: _iron_check,
	Element.enm.STORM: _storm_check,
}

@onready var _element_label_map: Dictionary = {
	Element.enm.ICE: _ice_label,
	Element.enm.NATURE: _nature_label,
	Element.enm.FIRE: _fire_label,
	Element.enm.ASTRAL: _astral_label,
	Element.enm.DARKNESS: _darkness_label,
	Element.enm.IRON: _iron_label,
	Element.enm.STORM: _storm_label,
}

@onready var _rarity_check_map: Dictionary = {
	Rarity.enm.COMMON: _common_check,
	Rarity.enm.UNCOMMON: _uncommon_check,
	Rarity.enm.RARE: _rare_check,
	Rarity.enm.UNIQUE: _unique_check,
}

@onready var _rarity_label_map: Dictionary = {
	Rarity.enm.COMMON: _common_label,
	Rarity.enm.UNCOMMON: _uncommon_label,
	Rarity.enm.RARE: _rare_label,
	Rarity.enm.UNIQUE: _unique_label,
}

var _shown_frame: Panel


#########################
###     Built-in      ###
#########################

func _ready() -> void:
	_selected_tower_button.hide()
	_selected_tower_button.set_tooltip_is_enabled(false)
	_selected_tower_button.set_tier_visible(false)
	_selected_tower_button.hide_freshness_indicator()
	
	_info_label.clear()
	_selected_name_label.text = ""
	
	for check in _item_type_check_map.values():
		check.toggled.connect(_on_item_type_check_toggled)
	
	for check in _element_check_map.values():
		check.toggled.connect(_on_element_check_toggled)
	
	for element in Element.get_list():
		var element_color: Color = Element.get_color(element)
		var element_label: Label = _element_label_map[element]
		element_label.set("theme_override_colors/font_color", element_color)

	for check in _rarity_check_map.values():
		check.toggled.connect(_on_rarity_check_toggled)
	
#	NOTE: each check is followed by its label, see
#	_make_filter_chips()
	for element in Element.DISPLAY_ORDER:
		for control in [_element_check_map[element], _element_label_map[element]]:
			_element_filter_container.move_child(control, -1)

	for rarity in Rarity.get_list():
		var rarity_color: Color = Rarity.get_color(rarity)
		var rarity_label: Label = _rarity_label_map[rarity]
		rarity_label.set("theme_override_colors/font_color", rarity_color)

	for container in [_item_type_filter_container, _element_filter_container, _rarity_check_map[Rarity.enm.COMMON].get_parent()]:
		_make_filter_chips(container)
	_arrange()


const FILTER_CHIP_HEIGHT: int = 48
const FILTER_CHIP_FONT_SIZE: int = 26
const GRID_COLUMNS: int = 8
const SEARCH_SIZE: Vector2 = Vector2(480, 56)

var _empty_icon: Texture2D = ImageTexture.create_from_image(Image.create_empty(1, 1, false, Image.FORMAT_RGBA8))


# Tabs and search in one row, icons on the left, details in a
# card on the right
func _arrange():
	var header: HBoxContainer = _search_text_edit.get_parent()
	header.get_node("Label").hide()
	var gap: Control = Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(gap)
	header.move_child(_search_text_edit, -1)
	_search_text_edit.custom_minimum_size = SEARCH_SIZE
	_search_text_edit.placeholder_text = "Search by name"
	_search_text_edit.clear_button_enabled = true
	_search_text_edit.add_theme_font_size_override("font_size", MenuFrame.FONT_BODY)
	$CloseButton.hide()

	_button_grid.columns = GRID_COLUMNS
	var scroll: ScrollContainer = _button_grid.get_parent()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var cards: HBoxContainer = $HBoxContainer
	cards.add_theme_constant_override("separation", 24)
	$HBoxContainer/PanelContainer.size_flags_horizontal = Control.SIZE_FILL
	_button_grid.add_theme_constant_override("h_separation", 4)
	_button_grid.add_theme_constant_override("v_separation", 6)
	$HBoxContainer/PanelContainer.add_theme_stylebox_override("panel", MenuFrame.make_card_style(false, 6))
	$HBoxContainer/PanelContainer2.add_theme_stylebox_override("panel", MenuFrame.make_card_style(false, 14))
	_selected_name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_selected_name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_selected_name_label.add_theme_font_size_override("font_size", MenuFrame.FONT_SECTION)
	_selected_name_label.add_theme_color_override("font_color", MenuFrame.COLOR_TITLE)


# Turns each checkbox and its label in a filter row into one
# wide toggle with the label's text and color. The toggles
# share the row's width, so the row is filled.
func _make_filter_chips(container: HBoxContainer):
	container.add_theme_constant_override("separation", 8)

	for child in container.get_children():
		var check: CheckBox = child as CheckBox
		if check == null:
			continue

		var label: Label = container.get_child(check.get_index() + 1) as Label
		var color: Color = Color(0.85, 0.85, 0.85)
		if label != null:
			check.text = tr(label.text)
			if label.has_theme_color_override("font_color"):
				color = label.get_theme_color("font_color")
			label.hide()

		check.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		check.custom_minimum_size.y = FILTER_CHIP_HEIGHT
		check.alignment = HORIZONTAL_ALIGNMENT_CENTER
		check.add_theme_font_size_override("font_size", FILTER_CHIP_FONT_SIZE)
		for color_name in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color"]:
			check.add_theme_color_override(color_name, color)
		check.add_theme_stylebox_override("normal", _make_filter_chip_style(color, false, false))
		check.add_theme_stylebox_override("hover", _make_filter_chip_style(color, false, true))
		check.add_theme_stylebox_override("pressed", _make_filter_chip_style(color, true, false))
		check.add_theme_stylebox_override("hover_pressed", _make_filter_chip_style(color, true, true))
		check.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
#		NOTE: the toggle's own look shows if it's on, so no box
		for icon_name in ["checked", "unchecked"]:
			check.add_theme_icon_override(icon_name, _empty_icon)
		check.add_theme_constant_override("h_separation", 0)


func _make_filter_chip_style(color: Color, pressed: bool, hovered: bool) -> StyleBoxFlat:
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = Color(color, 0.22) if pressed else Color(0, 0, 0, 0.35)
	if hovered:
		style.bg_color = style.bg_color.lightened(0.08)
	style.border_color = color if pressed else Color(color, 0.35)
	style.set_border_width_all(2)
	style.set_corner_radius_all(6)
	style.content_margin_left = 10
	style.content_margin_right = 10

	return style


#########################
###       Public      ###
#########################

func add_tab_button(button: Button, index: int):
	var header: HBoxContainer = _search_text_edit.get_parent()
	header.add_child(button)
	header.move_child(button, index)


func set_item_type_filters_visible(value: bool):
	_item_type_filter_container.visible = value


func set_element_filters_visible(value: bool):
	_element_filter_container.visible = value


func add_button_to_grid(button: Button):
	_button_grid.add_child(button)
	button.pressed.connect(mark_button.bind(button))


# A gold frame on the button whose details are shown
func mark_button(button: Button):
	if _shown_frame == null:
		_shown_frame = Panel.new()
		var style: StyleBoxFlat = StyleBoxFlat.new()
		style.draw_center = false
		style.border_color = MenuFrame.COLOR_TITLE
		style.set_border_width_all(4)
		style.set_corner_radius_all(4)
		_shown_frame.add_theme_stylebox_override("panel", style)
		_shown_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if _shown_frame.get_parent() != null:
		_shown_frame.get_parent().remove_child(_shown_frame)
	button.add_child(_shown_frame)
	_shown_frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func set_selected_tower_id(tower_id: int, not_unlocked: bool = false):
	_selected_tower_button.set_tower_id(tower_id)
	_selected_tower_button.set_not_unlocked(not_unlocked)
	_selected_tower_button.show()
	_selected_item_button.hide()


func set_selected_item_id(item_id: int):
	_selected_item_button.setup_button_for_encyclopedia(item_id)
	_selected_item_button.show()
	_selected_tower_button.hide()


func set_selected_name(selected_name: String):
	_selected_name_label.text = selected_name


func set_info_text(text: String):
	_info_label.clear()
	_info_label.append_text(text)


func get_item_type_filter() -> Array[ItemType.enm]:
	var item_type_filter_list: Array[ItemType.enm] = []
	
	for item_type in _item_type_check_map.keys():
		var check: CheckBox = _item_type_check_map[item_type]
		var item_type_is_included: bool = check.button_pressed
		
		if item_type_is_included:
			item_type_filter_list.append(item_type)
	
	if item_type_filter_list.is_empty():
		return ItemType.get_list()
	
	return item_type_filter_list


func get_element_filter() -> Array[Element.enm]:
	var element_filter_list: Array[Element.enm] = []
	
	for element in _element_check_map.keys():
		var check: CheckBox = _element_check_map[element]
		var element_is_included: bool = check.button_pressed
		
		if element_is_included:
			element_filter_list.append(element)
	
	if element_filter_list.is_empty():
		return Element.get_list()
	
	return element_filter_list


func get_rarity_filter() -> Array[Rarity.enm]:
	var rarity_filter_list: Array[Rarity.enm] = []
	
	for rarity in _rarity_check_map.keys():
		var check: CheckBox = _rarity_check_map[rarity]
		var rarity_is_included: bool = check.button_pressed
		
		if rarity_is_included:
			rarity_filter_list.append(rarity)
	
	if rarity_filter_list.is_empty():
		return Rarity.get_list()
	
	return rarity_filter_list


func get_search_text() -> String:
	return _search_text_edit.text


#########################
###     Callbacks     ###
#########################

func _on_close_button_pressed() -> void:
	close_pressed.emit()


func _on_search_box_text_changed(_new_text: String) -> void:
	filter_changed.emit()


func _on_item_type_check_toggled(_toggled_on: bool) -> void:
	filter_changed.emit()


func _on_element_check_toggled(_toggled_on: bool):
	filter_changed.emit()


func _on_rarity_check_toggled(_toggled_on: bool):
	filter_changed.emit()
