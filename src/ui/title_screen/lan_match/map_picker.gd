class_name MapPicker extends VBoxContainer


# Map choice for "Build together" in the LAN lobby: the chosen
# map as a big card, and for the host a "Change map" button
# which opens a window with all MapLadder maps as cards. A map can be chosen
# when every player in the lobby has unlocked it; maps the
# local player hasn't unlocked are hidden ("?"), maps only a
# teammate is missing say so.
#
# NOTE: UI is created programmatically in _ready(). Cards have a
# fixed size, nothing moves on hover.

signal map_selected(map_index: int)

const CARD_SIZE: Vector2 = Vector2(301, 262)
const BIG_CARD_WIDTH: float = 608
const BIG_CARD_HEIGHT: float = 400
const COLUMNS: int = 6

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
var _popup: MenuModal
var _grid: GridContainer
var _big_card_height: float = BIG_CARD_HEIGHT


func _init(big_card_height: float = BIG_CARD_HEIGHT):
	_big_card_height = big_card_height


func _ready():
	add_theme_constant_override("separation", 12)

	var row: HBoxContainer = HBoxContainer.new()
	add_child(row)
	var title: Label = MenuFrame.make_heading_row("Map")
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(title)
	_change_button = MenuFrame.make_button("Change map", &"", 0, MenuFrame.HEADING_HEIGHT)
	_change_button.add_theme_font_size_override("font_size", 24)
	_change_button.pressed.connect(_open_popup)
	row.add_child(_change_button)

	_big_card_holder = MarginContainer.new()
	_big_card_holder.custom_minimum_size = Vector2(BIG_CARD_WIDTH, _big_card_height)
	add_child(_big_card_holder)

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
	_popup = MenuModal.new()
	add_child(_popup)
	var frame: MenuFrame = _popup.create_frame("Choose map", MenuFrame.SIZE_L)
	frame.add_back(_popup.hide)

	var hint: Label = MenuFrame.make_label("Win a map's challenge to unlock the next one.", MenuFrame.FONT_SMALL, MenuFrame.COLOR_MUTED)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	frame.body.add_child(hint)

	_grid = GridContainer.new()
	_grid.columns = COLUMNS
	_grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_grid.add_theme_constant_override("h_separation", 16)
	_grid.add_theme_constant_override("v_separation", 14)
	frame.body.add_child(_grid)


func _open_popup():
	_update()
	_popup.open()


func _update():
	if _big_card_holder == null:
		return

	_change_button.visible = _editable

	for child in _big_card_holder.get_children():
		child.queue_free()
	_big_card_holder.add_child(_make_card(_selected, true))

	for child in _grid.get_children():
		child.queue_free()
	if _allow_classic:
		_grid.add_child(_make_card(-1, false))
	for map_index in range(MapLadder.get_count()):
		_grid.add_child(_make_card(map_index, false))


func _can_choose(map_index: int) -> bool:
	return map_index == -1 || (map_index < _team_count && Progression.is_map_unlocked(map_index))


# A map's name, picture and challenge. -1 is the classic map,
# which is always open.
func _make_card(map_index: int, is_big: bool) -> PanelContainer:
	var is_unlocked: bool = map_index == -1 || Progression.is_map_unlocked(map_index)
	var is_choosable: bool = _can_choose(map_index)
	var is_selected: bool = map_index == _selected && !is_big

	var card: PanelContainer = PanelContainer.new()
	card.custom_minimum_size = Vector2(BIG_CARD_WIDTH, _big_card_height) if is_big else CARD_SIZE
	card.add_theme_stylebox_override("panel", MenuFrame.make_card_style(is_selected, 10))
	card.clip_contents = true

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 6)
	vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(vbox)

	var map_name: String = "Classic"
	if map_index != -1:
		map_name = "%d. %s" % [map_index + 1, MapLadder.get_display_name(map_index) if is_unlocked else "???"]
	vbox.add_child(_make_card_label(map_name, MenuFrame.FONT_CARD_TITLE if is_big else 24, MenuFrame.COLOR_TITLE if is_unlocked else MenuFrame.COLOR_OFF))

	var preview: TextureRect = TextureRect.new()
	preview.texture = MapPreview.get_texture(map_index)
	preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	preview.size_flags_vertical = Control.SIZE_EXPAND_FILL
	preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(preview)
	if !is_unlocked:
		preview.self_modulate = Color(0.03, 0.03, 0.04)
		var question: Label = MenuFrame.make_label("?", 64, MenuFrame.COLOR_OFF)
		question.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		question.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		preview.add_child(question)
		question.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var info: String = ""
	var info_color: Color = MenuFrame.COLOR_TEXT
	if map_index == -1:
		info = "The usual map, no challenge"
	elif !is_unlocked:
		info = "Locked"
		info_color = MenuFrame.COLOR_OFF
	elif !is_choosable:
		info = "Not unlocked by %s" % _missing_names.get(map_index, "your teammate")
		info_color = MenuFrame.COLOR_DANGER
	elif is_big:
		info = "%s: %s" % ["Final challenge" if map_index == MapLadder.get_count() - 1 else "To unlock the next map", MapLadder.get_challenge_text(map_index).to_lower()]
	else:
		info = MapLadder.get_challenge_text(map_index)
	vbox.add_child(_make_card_label(info, MenuFrame.FONT_SMALL if is_big else 20, info_color))

	if _editable && (is_big || is_choosable):
		card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		card.gui_input.connect(_on_card_gui_input.bind(map_index, is_big))
		card.mouse_entered.connect(func(): card.add_theme_stylebox_override("panel", MenuFrame.make_card_style(is_selected, 10, true)))
		card.mouse_exited.connect(func(): card.add_theme_stylebox_override("panel", MenuFrame.make_card_style(is_selected, 10)))

	return card


# NOTE: long names end in "...", so a card never gets wider than
# the others
func _make_card_label(text: String, font_size: int, color: Color) -> Label:
	var label: Label = MenuFrame.make_label(text, font_size, color)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS

	return label


# The big card opens the window, the cards in it pick a map
func _on_card_gui_input(event: InputEvent, map_index: int, is_big: bool):
	var click: InputEventMouseButton = event as InputEventMouseButton
	if click == null || !click.pressed || click.button_index != MOUSE_BUTTON_LEFT:
		return

	if is_big:
		_open_popup()

		return

	_selected = map_index
	_popup.hide()
	_update()
	map_selected.emit(map_index)
