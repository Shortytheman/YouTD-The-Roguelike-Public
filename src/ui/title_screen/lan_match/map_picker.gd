class_name MapPicker extends VBoxContainer


# Map choice for "Build together" in the LAN lobby: the chosen
# map as a big card, and for the host a "Change map" button
# which opens all MapLadder maps as cards. A map can be chosen
# when every player in the lobby has unlocked it; maps the
# local player hasn't unlocked are hidden ("?"), maps only a
# teammate is missing say so.
#
# NOTE: UI is created programmatically in _ready(). Cards have a
# fixed size, nothing moves on hover.

signal map_selected(map_index: int)

const CARD_SIZE: Vector2 = Vector2(250, 205)
const BIG_CARD_SIZE: Vector2 = Vector2(400, 290)
const COLUMNS: int = 4
const SELECTED_BORDER: Color = Color(1.0, 0.8, 0.25)
const NORMAL_BORDER: Color = Color(0.35, 0.38, 0.45)
const BLOCKED_COLOR: Color = Color(1.0, 0.45, 0.4)

var _editable: bool = true
# Singleplayer: the classic map is a choice too, index -1
var _allow_classic: bool = false
var _selected: int = 0
# Maps every player in the lobby has unlocked
var _team_count: int = 1
# Name of a player missing a map, per map index
var _missing_names: Dictionary = {}
var _big_card_holder: Control
var _change_button: Button
var _popup: PopupPanel
var _grid: GridContainer


func _ready():
	add_theme_constant_override("separation", 8)

	var title: Label = Label.new()
	title.text = "Map"
	title.add_theme_color_override("font_color", Color.GOLD)
	title.add_theme_font_size_override("font_size", 28)
	add_child(title)

	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	add_child(row)

	_big_card_holder = CenterContainer.new()
	_big_card_holder.custom_minimum_size = BIG_CARD_SIZE
	row.add_child(_big_card_holder)

	_change_button = Button.new()
	_change_button.text = "Change map"
	_change_button.focus_mode = Control.FOCUS_NONE
	_change_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_change_button.pressed.connect(_open_popup)
	row.add_child(_change_button)

	_create_popup()
	_update()
	Progression.changed.connect(_update)


#########################
###       Public      ###
#########################

func set_editable(value: bool):
	_editable = value
	_update()


func get_selected() -> int:
	return _selected


func set_selected(map_index: int):
	_selected = clampi(map_index, -1 if _allow_classic else 0, MapLadder.get_count() - 1)
	_update()


func set_allow_classic(value: bool):
	_allow_classic = value
	_update()


# How many maps every player has unlocked, and who is missing
# which map
func set_team_unlocks(team_count: int, missing_names: Dictionary):
	_team_count = team_count
	_missing_names = missing_names
	_update()


#########################
###      Private      ###
#########################

func _create_popup():
	_popup = PopupPanel.new()
#	NOTE: popups are separate windows which don't inherit the
#	theme, see SelectedWorkerButton
	_popup.theme = preload("res://resources/theme/wc3_theme.tres")
	_popup.transparent_bg = true
	_popup.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	add_child(_popup)

	var panel: PanelContainer = PanelContainer.new()
	panel.theme_type_variation = &"MainPanelContainer"
	_popup.add_child(panel)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 14)
	panel.add_child(vbox)

	var title: Label = Label.new()
	title.text = "Choose map"
	title.theme_type_variation = &"LabelLarge"
	title.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	vbox.add_child(title)

	var hint: Label = Label.new()
	hint.text = "Win a map's challenge to unlock the next one."
	hint.add_theme_color_override("font_color", Color.LIME_GREEN)
	hint.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	vbox.add_child(hint)

	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(CARD_SIZE.x * COLUMNS + 50, CARD_SIZE.y * 2.6)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vbox.add_child(scroll)

	_grid = GridContainer.new()
	_grid.columns = COLUMNS
	_grid.add_theme_constant_override("h_separation", 10)
	_grid.add_theme_constant_override("v_separation", 10)
	scroll.add_child(_grid)

	var close_button: Button = Button.new()
	close_button.text = tr("CLOSE_BUTTON")
	close_button.focus_mode = Control.FOCUS_NONE
	close_button.size_flags_horizontal = Control.SIZE_SHRINK_END
	close_button.pressed.connect(_popup.hide)
	vbox.add_child(close_button)


func _open_popup():
	_update()
	_popup.popup_centered()


func _update():
	if _big_card_holder == null:
		return

	_change_button.visible = _editable

	for child in _big_card_holder.get_children():
		child.queue_free()
	if _selected == -1:
		_big_card_holder.add_child(_make_classic_card(BIG_CARD_SIZE, false))
	else:
		_big_card_holder.add_child(_make_card(_selected, BIG_CARD_SIZE, false))

	for child in _grid.get_children():
		child.queue_free()
	if _allow_classic:
		_grid.add_child(_make_classic_card(CARD_SIZE, true))
	for map_index in range(MapLadder.get_count()):
		_grid.add_child(_make_card(map_index, CARD_SIZE, true))


func _can_choose(map_index: int) -> bool:
	return map_index < _team_count && Progression.is_map_unlocked(map_index)


# The card's frame with an empty VBoxContainer in it
func _make_card_frame(card_size: Vector2, is_selected: bool) -> PanelContainer:
	var card: PanelContainer = PanelContainer.new()
	card.custom_minimum_size = card_size
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = Color(0.06, 0.07, 0.1, 0.95)
	style.border_color = SELECTED_BORDER if is_selected else NORMAL_BORDER
	style.set_border_width_all(4 if is_selected else 2)
	style.set_corner_radius_all(6)
	style.set_content_margin_all(8)
	card.add_theme_stylebox_override("panel", style)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 4)
	vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(vbox)

	return card


# Singleplayer: the classic map with its lanes, always open
func _make_classic_card(card_size: Vector2, clickable: bool) -> PanelContainer:
	var big: bool = card_size == BIG_CARD_SIZE
	var card: PanelContainer = _make_card_frame(card_size, _selected == -1)
	var vbox: VBoxContainer = card.get_child(0)

	var name_label: Label = Label.new()
	name_label.text = "Classic"
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_label.add_theme_color_override("font_color", Color.GOLD)
	name_label.add_theme_font_size_override("font_size", 26 if big else 20)
	name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(name_label)

	var preview: TextureRect = TextureRect.new()
	preview.texture = load("res://resources/icons/hud/research_elements.tres")
	preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	preview.size_flags_vertical = Control.SIZE_EXPAND_FILL
	preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(preview)

	var info: Label = Label.new()
	info.text = "The usual map, no challenge"
	info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	info.add_theme_font_size_override("font_size", 18 if big else 15)
	info.add_theme_color_override("font_color", Color(0.85, 0.87, 0.92))
	info.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(info)

	if clickable && _editable:
		card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		card.gui_input.connect(_on_card_gui_input.bind(-1))

	return card


func _make_card(map_index: int, card_size: Vector2, clickable: bool) -> PanelContainer:
	var unlocked: bool = Progression.is_map_unlocked(map_index)
	var choosable: bool = _can_choose(map_index)
	var is_selected: bool = map_index == _selected

	var card: PanelContainer = _make_card_frame(card_size, is_selected)
	var vbox: VBoxContainer = card.get_child(0)

	var big: bool = card_size == BIG_CARD_SIZE
	var name_label: Label = Label.new()
	name_label.text = "%d. %s" % [map_index + 1, MapLadder.get_display_name(map_index)] if unlocked else "%d. ???" % (map_index + 1)
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_label.add_theme_color_override("font_color", Color.GOLD if unlocked else Color(0.5, 0.52, 0.58))
	name_label.add_theme_font_size_override("font_size", 26 if big else 20)
	name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(name_label)

	var preview: TextureRect = TextureRect.new()
	preview.texture = MapPreview.get_texture(map_index)
	preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	preview.size_flags_vertical = Control.SIZE_EXPAND_FILL
	preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(preview)
	if !unlocked:
		preview.self_modulate = Color(0.03, 0.03, 0.04)
		var question: Label = Label.new()
		question.text = "?"
		question.add_theme_font_size_override("font_size", 64 if big else 48)
		question.add_theme_color_override("font_color", Color(0.55, 0.57, 0.62))
		question.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		question.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		question.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		question.mouse_filter = Control.MOUSE_FILTER_IGNORE
		preview.add_child(question)

	var info: Label = Label.new()
	info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	info.add_theme_font_size_override("font_size", 18 if big else 15)
	info.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if !unlocked:
		info.text = "Locked"
		info.add_theme_color_override("font_color", Color(0.5, 0.52, 0.58))
	elif !choosable:
		info.text = "Not unlocked by %s" % _missing_names.get(map_index, "your teammate")
		info.add_theme_color_override("font_color", BLOCKED_COLOR)
	elif map_index == MapLadder.get_count() - 1:
		info.text = "Final challenge: %s" % MapLadder.get_challenge_text(map_index).to_lower()
		info.add_theme_color_override("font_color", Color(0.85, 0.87, 0.92))
	else:
		info.text = "Next map: %s" % MapLadder.get_challenge_text(map_index).to_lower()
		info.add_theme_color_override("font_color", Color(0.85, 0.87, 0.92))
	vbox.add_child(info)

	if clickable && choosable && _editable:
		card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		card.gui_input.connect(_on_card_gui_input.bind(map_index))

	return card


func _on_card_gui_input(event: InputEvent, map_index: int):
	var click: InputEventMouseButton = event as InputEventMouseButton
	if click == null || !click.pressed || click.button_index != MOUSE_BUTTON_LEFT:
		return

	_selected = map_index
	_popup.hide()
	_update()
	map_selected.emit(map_index)
