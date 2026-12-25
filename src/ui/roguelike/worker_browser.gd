class_name WorkerBrowser extends VBoxContainer


# All workers as a grid of portraits, with the details of the one
# being looked at next to it. Used by the Workers menu and by the
# worker picker of a new run.
#
# Clicking a worker shows it, picking it is up to the menu's
# Select button, see select_inspected(). Hovering doesn't change
# the details, so passing over other workers doesn't replace what
# is being read.
#
# NOTE: everything has a fixed size, nothing moves when another
# worker is shown.

signal inspected(builder_id: int)
# Double click on a worker
signal chosen()

const COLUMNS: int = 7
const CELL_WIDTH: float = 160
const PORTRAIT_SIZE: Vector2 = Vector2(96, 96)
const NAME_HEIGHT: float = 55
const NAME_FONT: int = 22
const MENU_COLORS: Dictionary = {"GREEN": MenuFrame.COLOR_GOOD, "GOLD": MenuFrame.COLOR_TITLE, "RED": MenuFrame.COLOR_DANGER}
const BIG_PORTRAIT_SIZE: Vector2 = Vector2(120, 120)
# The longest description just fits
const INFO_FONT: int = 24

var hint_label: Label
var info_label: RichTextLabel
var button_map: Dictionary = {}
var name_label_map: Dictionary = {}
# Shown on workers which unlock new ones
var tag_map: Dictionary = {}
# White frame on the worker being looked at
var inspect_frame_map: Dictionary = {}
var _selected_frame_map: Dictionary = {}

var _inspected: int = -1
var _portrait: TextureRect
var _name_label: Label
var _state_label: Label
var _unlock_label: Label


#########################
###     Built-in      ###
#########################

func _ready():
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_theme_constant_override("separation", 14)

	hint_label = MenuFrame.make_label("", MenuFrame.FONT_SMALL, MenuFrame.COLOR_MUTED)
	hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
#	NOTE: many new workers make a long line, it must not widen
#	the window
	hint_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	hint_label.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(hint_label)

	var row: HBoxContainer = HBoxContainer.new()
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 32)
	add_child(row)

	var grid: GridContainer = GridContainer.new()
	grid.columns = COLUMNS
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 14)
	row.add_child(grid)
	for builder_id in Progression.get_hero_line():
		grid.add_child(_make_cell(builder_id))

	row.add_child(_make_details())

	update()
	inspect(Progression.get_selected_builder())
	Progression.changed.connect(update)


#########################
###       Public      ###
#########################

func get_inspected() -> int:
	return _inspected


# Shows a worker's details
func inspect(builder_id: int):
	_inspected = builder_id
	for id in inspect_frame_map:
		inspect_frame_map[id].visible = id == builder_id && id != Progression.get_selected_builder()
	show_info(builder_id)
	inspected.emit(builder_id)


func can_select_inspected() -> bool:
	return _inspected != -1 && Progression.is_hero_unlocked(_inspected) && _inspected != Progression.get_selected_builder()


# The text of the menu's Select button
func get_select_text() -> String:
	return "Selected" if _inspected == Progression.get_selected_builder() else "Select"


func select_inspected():
	if can_select_inspected():
		Progression.set_selected_builder(_inspected)


func update():
	var selected_builder: int = Progression.get_selected_builder()
	var hero_line: Array[int] = Progression.get_hero_line()
	var unlock_count: int = Progression.get_hero_unlock_count()
	if unlock_count >= hero_line.size():
		hint_label.text = "All %d workers unlocked." % hero_line.size()
		hint_label.tooltip_text = ""
	else:
		var newest_names: Array = Progression.get_newest_heroes().map(func(id: int) -> String: return BuilderProperties.get_display_name(id))
		hint_label.text = "%d of %d unlocked. Win a run with a worker marked green to unlock the next ones." % [unlock_count, hero_line.size()]
		hint_label.tooltip_text = "Marked green: %s" % ", ".join(newest_names)

	for builder_id in button_map:
		var is_unlocked: bool = Progression.is_hero_unlocked(builder_id)
		Blackout.apply(button_map[builder_id], !is_unlocked)
		var name_label: Label = name_label_map[builder_id]
		name_label.text = BuilderProperties.get_display_name(builder_id) if is_unlocked else "???"
		var is_selected: bool = builder_id == selected_builder
		var name_color: Color = MenuFrame.COLOR_TITLE if is_selected else MenuFrame.COLOR_TEXT
		name_label.add_theme_color_override("font_color", name_color if is_unlocked else MenuFrame.COLOR_OFF)
		tag_map[builder_id].visible = _unlocks_new(builder_id)
		_selected_frame_map[builder_id].visible = is_selected

	if _inspected != -1:
		inspect(_inspected)


func show_info(builder_id: int):
	var is_unlocked: bool = Progression.is_hero_unlocked(builder_id)
	_portrait.texture = load(BuilderProperties.get_icon_path(builder_id))
	_portrait.self_modulate = Color.WHITE if is_unlocked else Color.BLACK
	if !is_unlocked:
		_name_label.text = "???"
		_state_label.text = "Not discovered yet"
		_state_label.add_theme_color_override("font_color", MenuFrame.COLOR_MUTED)
		_unlock_label.text = ""
		info_label.text = "Win runs to unlock this worker."

		return

	_name_label.text = BuilderProperties.get_display_name(builder_id)
	var is_selected: bool = builder_id == Progression.get_selected_builder()
	_state_label.text = "Selected for your next run" if is_selected else "Unlocked"
	_state_label.add_theme_color_override("font_color", MenuFrame.COLOR_TITLE if is_selected else MenuFrame.COLOR_MUTED)
	if Progression.get_hero_unlock_count() >= Progression.get_hero_line().size():
		_unlock_label.text = ""
	elif _unlocks_new(builder_id):
		_unlock_label.text = "A win unlocks new workers"
		_unlock_label.add_theme_color_override("font_color", MenuFrame.COLOR_GOOD)
	else:
		_unlock_label.text = "A win doesn't unlock new workers"
		_unlock_label.add_theme_color_override("font_color", MenuFrame.COLOR_MUTED)
	info_label.text = _use_menu_colors(BuilderProperties.get_description(builder_id))


#########################
###      Private      ###
#########################

# True if winning a run with this worker unlocks new workers
func _unlocks_new(builder_id: int) -> bool:
	var all_unlocked: bool = Progression.get_hero_unlock_count() >= Progression.get_hero_line().size()

	return !all_unlocked && Progression.can_unlock_heroes_with(builder_id)


# The texts use bright color names, which are too loud on a page
func _use_menu_colors(text: String) -> String:
	for color_name in MENU_COLORS:
		text = text.replace("[color=%s]" % color_name, "[color=#%s]" % MENU_COLORS[color_name].to_html(false))

	return text


func _make_cell(builder_id: int) -> VBoxContainer:
	var cell: VBoxContainer = VBoxContainer.new()
	cell.custom_minimum_size = Vector2(CELL_WIDTH, 0)
	cell.add_theme_constant_override("separation", 2)

	var button: Button = Preloads.builder_button_scene.instantiate()
	button.custom_minimum_size = PORTRAIT_SIZE
	button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	button.icon = load(BuilderProperties.get_icon_path(builder_id))
	button.pressed.connect(inspect.bind(builder_id))
	button.gui_input.connect(
		func(event: InputEvent):
			if event is InputEventMouseButton && event.double_click && event.button_index == MOUSE_BUTTON_LEFT:
				inspect(builder_id)
				chosen.emit()
	)
	cell.add_child(button)

	var name_label: Label = MenuFrame.make_label("", NAME_FONT)
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_label.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	name_label.add_theme_constant_override("line_spacing", -3)
	name_label.custom_minimum_size = Vector2(CELL_WIDTH, NAME_HEIGHT)
	cell.add_child(name_label)

#	NOTE: frames are laid over the portrait, so they take no room
	_selected_frame_map[builder_id] = _add_frame(button, MenuFrame.COLOR_TITLE, 4)
	inspect_frame_map[builder_id] = _add_frame(button, Color(1, 1, 1, 0.9), 2)

#	A green mark in the corner
	var tag: Panel = Panel.new()
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = MenuFrame.COLOR_GOOD
	style.border_color = Color(0.03, 0.05, 0.04)
	style.set_border_width_all(3)
	style.set_corner_radius_all(12)
	tag.add_theme_stylebox_override("panel", style)
	tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(tag)
	tag.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	tag.offset_left = -20
	tag.offset_right = 4
	tag.offset_top = -4
	tag.offset_bottom = 20

	button_map[builder_id] = button
	name_label_map[builder_id] = name_label
	tag_map[builder_id] = tag

	return cell


func _add_frame(button: Button, color: Color, width: int) -> Panel:
	var frame: Panel = Panel.new()
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.draw_center = false
	style.border_color = color
	style.set_border_width_all(width)
	style.set_corner_radius_all(4)
	if color != MenuFrame.COLOR_TITLE:
		style.set_expand_margin_all(4)
	frame.add_theme_stylebox_override("panel", style)
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(frame)
	frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	return frame


func _make_details() -> PanelContainer:
	var card: PanelContainer = MenuFrame.make_card(24)
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 14)
	card.add_child(vbox)

	var top: HBoxContainer = HBoxContainer.new()
	top.add_theme_constant_override("separation", 24)
	vbox.add_child(top)
	_portrait = MenuFrame.make_portrait(BIG_PORTRAIT_SIZE)
	top.add_child(_portrait)

	var texts: VBoxContainer = VBoxContainer.new()
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texts.alignment = BoxContainer.ALIGNMENT_CENTER
	texts.add_theme_constant_override("separation", 4)
	top.add_child(texts)
	_name_label = MenuFrame.make_section_title("")
	_name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	texts.add_child(_name_label)
	_state_label = MenuFrame.make_label("", MenuFrame.FONT_SMALL)
	texts.add_child(_state_label)
	_unlock_label = MenuFrame.make_label("", MenuFrame.FONT_SMALL)
	texts.add_child(_unlock_label)

	vbox.add_child(HSeparator.new())

	info_label = RichTextLabel.new()
	info_label.bbcode_enabled = true
	info_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	info_label.add_theme_font_size_override("normal_font_size", INFO_FONT)
	info_label.add_theme_font_size_override("bold_font_size", INFO_FONT)
	info_label.add_theme_color_override("default_color", MenuFrame.COLOR_TEXT)
	vbox.add_child(info_label)

	return card
