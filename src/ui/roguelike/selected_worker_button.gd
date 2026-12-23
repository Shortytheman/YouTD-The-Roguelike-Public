class_name SelectedWorkerButton extends HBoxContainer


# Shows the portrait of the worker (builder) selected for the
# next run. Clicking the portrait opens a picker where
# another unlocked worker can be selected.
#
# NOTE: UI is created programmatically in _ready().

const PORTRAIT_SIZE: Vector2 = Vector2(88, 88)
const PICKER_PORTRAIT_SIZE: Vector2 = Vector2(96, 96)
const PICKER_COLUMNS: int = 11
const INFO_MIN_HEIGHT: float = 200
# The picker keeps this far from the top and bottom of the screen
const PICKER_SCREEN_MARGIN: float = 40

var _portrait_button: Button
var _name_label: Label
var _unlocks_new_label: Label
var _picker: PopupPanel
var _picker_button_map: Dictionary = {}
var _picker_tag_map: Dictionary = {}
var _picker_hint_label: Label
var _picker_info_label: RichTextLabel
var _picker_select_button: Button
# Builder id -> white frame shown on the worker being looked at
var _picker_inspect_frame_map: Dictionary = {}
# The worker whose info is shown, picked with the Select button
var _inspected_builder: int = -1


#########################
###     Built-in      ###
#########################

func _ready():
	add_theme_constant_override("separation", 12)

	var label: Label = Label.new()
	label.text = "Worker:"
	label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	add_child(label)

	_portrait_button = Preloads.builder_button_scene.instantiate()
	_portrait_button.custom_minimum_size = PORTRAIT_SIZE
	_portrait_button.tooltip_text = "Click to choose another worker"
	_portrait_button.pressed.connect(_open_picker)
	add_child(_portrait_button)

	var name_box: VBoxContainer = VBoxContainer.new()
	name_box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	add_child(name_box)

	_name_label = Label.new()
	_name_label.add_theme_color_override("font_color", Color.GOLD)
	name_box.add_child(_name_label)

	_unlocks_new_label = _make_unlocks_new_label()
	name_box.add_child(_unlocks_new_label)

	_create_picker()

	_update_state()
	Progression.changed.connect(_update_state)


#########################
###       Public      ###
#########################

static func add_to_container(container: Container, index: int) -> SelectedWorkerButton:
	var button: SelectedWorkerButton = SelectedWorkerButton.new()
	container.add_child(button)
	container.move_child(button, index)

	return button


#########################
###      Private      ###
#########################

func _create_picker():
	_picker = PopupPanel.new()
#	NOTE: popups are separate windows which don't inherit the
#	theme, so set it explicitly and use the same panel style
#	as the other menus
	_picker.theme = preload("res://resources/theme/wc3_theme.tres")
	_picker.transparent_bg = true
	_picker.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	add_child(_picker)

	var panel: PanelContainer = PanelContainer.new()
	panel.theme_type_variation = &"MainPanelContainer"
	_picker.add_child(panel)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 16)
	panel.add_child(vbox)

	var title: Label = Label.new()
	title.text = "Choose worker"
	title.theme_type_variation = &"LabelLarge"
	title.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	vbox.add_child(title)

	_picker_hint_label = Label.new()
	_picker_hint_label.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_picker_hint_label.add_theme_color_override("font_color", Color.LIME_GREEN)
	vbox.add_child(_picker_hint_label)

	var grid: GridContainer = GridContainer.new()
	grid.columns = PICKER_COLUMNS
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	vbox.add_child(grid)

	for builder_id in Progression.get_hero_line():
		var button: Button = Preloads.builder_button_scene.instantiate()
		button.custom_minimum_size = PICKER_PORTRAIT_SIZE
		button.icon = load(BuilderProperties.get_icon_path(builder_id))
#		NOTE: clicking shows the worker, the Select button picks
#		it. Hovering does nothing, so passing over other workers
#		doesn't replace the info being read.
		button.pressed.connect(_inspect.bind(builder_id))
		grid.add_child(button)
		_picker_button_map[builder_id] = button

#		Green frame and label on workers that unlock new ones
		var tag: Panel = Panel.new()
		var frame: StyleBoxFlat = StyleBoxFlat.new()
		frame.draw_center = false
		frame.border_color = Color.LIME_GREEN
		frame.set_border_width_all(3)
		frame.set_corner_radius_all(4)
		tag.add_theme_stylebox_override("panel", frame)
		tag.set_anchors_preset(Control.PRESET_FULL_RECT)
		tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
		button.add_child(tag)

		var tag_label: Label = _make_unlocks_new_label()
		tag_label.text = "Unlocks"
		tag_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		tag_label.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE, Control.PRESET_MODE_MINSIZE, 4)
		tag_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tag.add_child(tag_label)
		_picker_tag_map[builder_id] = tag

		var inspect_frame: Panel = Panel.new()
		var inspect_style: StyleBoxFlat = StyleBoxFlat.new()
		inspect_style.draw_center = false
		inspect_style.border_color = Color.WHITE
		inspect_style.set_border_width_all(4)
		inspect_style.set_corner_radius_all(4)
		inspect_frame.add_theme_stylebox_override("panel", inspect_style)
		inspect_frame.set_anchors_preset(Control.PRESET_FULL_RECT)
		inspect_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
		inspect_frame.visible = false
		button.add_child(inspect_frame)
		_picker_inspect_frame_map[builder_id] = inspect_frame

#	NOTE: fixed size, so the picker never changes size when
#	looking at workers with longer descriptions. It is as tall
#	as the longest description, see _fit_info_height(), so it
#	never needs to scroll.
	_picker_info_label = RichTextLabel.new()
	_picker_info_label.bbcode_enabled = true
	_picker_info_label.fit_content = false
	_picker_info_label.scroll_active = false
	_picker_info_label.custom_minimum_size = Vector2(0, INFO_MIN_HEIGHT)
	vbox.add_child(_picker_info_label)

	var button_row: HBoxContainer = HBoxContainer.new()
	button_row.alignment = BoxContainer.ALIGNMENT_END
	button_row.add_theme_constant_override("separation", 12)
	vbox.add_child(button_row)

	_picker_select_button = Button.new()
	_picker_select_button.text = "Select"
	_picker_select_button.focus_mode = Control.FOCUS_NONE
	_picker_select_button.pressed.connect(_on_picker_select_pressed)
	button_row.add_child(_picker_select_button)

	var close_button: Button = Button.new()
	close_button.text = tr("CLOSE_BUTTON")
	close_button.focus_mode = Control.FOCUS_NONE
	close_button.pressed.connect(_picker.hide)
	button_row.add_child(close_button)


# Small green tag for workers that unlock new workers when a
# run is won with them
func _make_unlocks_new_label() -> Label:
	var label: Label = Label.new()
	label.text = "Unlocks new"
	label.add_theme_font_size_override("font_size", 21)
	label.add_theme_color_override("font_color", Color.LIME_GREEN)
	label.add_theme_color_override("font_outline_color", Color.BLACK)
	label.add_theme_constant_override("outline_size", 6)

	return label


func _all_workers_unlocked() -> bool:
	return Progression.get_hero_unlock_count() >= Progression.get_hero_line().size()


# True if winning a run with this worker unlocks new workers
func _unlocks_new(builder_id: int) -> bool:
	return !_all_workers_unlocked() && Progression.can_unlock_heroes_with(builder_id)


func _update_state():
	var selected_builder: int = Progression.get_selected_builder()
	_portrait_button.icon = load(BuilderProperties.get_icon_path(selected_builder))
	_name_label.text = BuilderProperties.get_display_name(selected_builder)
	_unlocks_new_label.visible = _unlocks_new(selected_builder)
	_portrait_button.tooltip_text = "Click to choose another worker"

	if _all_workers_unlocked():
		_picker_hint_label.text = "All workers unlocked."
	else:
		var newest_names: Array = Progression.get_newest_heroes().map(func(id): return BuilderProperties.get_display_name(id))
		_picker_hint_label.text = "Win a run with %s to unlock new workers." % " or ".join(newest_names)

	for builder_id in _picker_button_map.keys():
		var button: Button = _picker_button_map[builder_id]
		var is_unlocked: bool = Progression.is_hero_unlocked(builder_id)
		Blackout.apply(button, !is_unlocked)
		button.disabled = !is_unlocked
		button.tooltip_text = BuilderProperties.get_display_name(builder_id) if is_unlocked else "???"
#		Highlight the selected worker
		if builder_id == selected_builder:
			button.modulate = Color(1.3, 1.15, 0.6)
		else:
			button.modulate = Color.WHITE
		_picker_tag_map[builder_id].visible = _unlocks_new(builder_id)


func _open_picker():
	_update_state()
	_picker.popup_centered()
	await get_tree().process_frame
	_fit_info_height()
	_picker.reset_size()
	_picker.popup_centered()
	_inspect(Progression.get_selected_builder())


# Makes the info as tall as the longest worker info, so it
# never changes size. If the picker would then be taller than
# the screen, the info gets shorter and scrolls instead, so the
# Select button is always on screen.
func _fit_info_height():
	var height: float = INFO_MIN_HEIGHT
	_picker_info_label.custom_minimum_size.y = height
	for builder_id in Progression.get_hero_line():
		_picker_info_label.text = _get_picker_info_text(builder_id)
		height = maxf(height, _picker_info_label.get_content_height())
	height += 8

	_picker.reset_size()
	var other_height: float = _picker.get_contents_minimum_size().y - _picker_info_label.custom_minimum_size.y
	var screen_height: float = get_viewport().get_visible_rect().size.y - 2 * PICKER_SCREEN_MARGIN
	var fits: bool = other_height + height <= screen_height
	if !fits:
		height = maxf(INFO_MIN_HEIGHT, screen_height - other_height)
	_picker_info_label.scroll_active = !fits
	_picker_info_label.custom_minimum_size.y = height


# Shows the clicked worker's info, framed in white
func _inspect(builder_id: int):
	_inspected_builder = builder_id
	for id in _picker_inspect_frame_map:
		_picker_inspect_frame_map[id].visible = id == builder_id
	_show_picker_info(builder_id)
	var can_select: bool = Progression.is_hero_unlocked(builder_id) && builder_id != Progression.get_selected_builder()
	_picker_select_button.disabled = !can_select


func _on_picker_select_pressed():
	if _inspected_builder == -1 || !Progression.is_hero_unlocked(_inspected_builder):
		return
	Progression.set_selected_builder(_inspected_builder)
	_picker.hide()


func _show_picker_info(builder_id: int):
	if !Progression.is_hero_unlocked(builder_id):
		_picker_info_label.text = "[color=GRAY]???\n \nNot discovered yet. Win runs to unlock this worker.[/color]"

		return

	_picker_info_label.text = _get_picker_info_text(builder_id)


func _get_picker_info_text(builder_id: int) -> String:
	var display_name: String = BuilderProperties.get_display_name(builder_id)
	var description: String = BuilderProperties.get_description(builder_id)
	var is_selected: bool = builder_id == Progression.get_selected_builder()
	var selected_text: String = "  [color=GRAY](selected)[/color]" if is_selected else ""

	var unlock_text: String
	if _unlocks_new(builder_id):
		unlock_text = "[color=LIME_GREEN]Winning a run with this worker unlocks new workers.[/color]"
	else:
		unlock_text = "[color=GRAY]Winning with this worker doesn't unlock new workers, only your newest ones do.[/color]"

	return "[color=GOLD]%s[/color]%s\n%s\n \n%s" % [display_name, selected_text, unlock_text, description]
