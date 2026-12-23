class_name WorkersMenu extends PanelContainer


# Shows the hero (builder) timeline. Heroes are unlocked in
# a fixed order by winning runs. Clicking an unlocked hero
# selects it for the next run.
#
# NOTE: UI is created programmatically in _ready().

signal close_pressed()

const CARD_WIDTH: int = 140
# NOTE: fixed heights so that cards never change size when
# names are revealed or status text changes
const NAME_HEIGHT: int = 80
const STATUS_HEIGHT: int = 30
const CONNECTOR_SIZE: Vector2 = Vector2(36, 6)
const COLOR_UNLOCKED: Color = Color(0.85, 0.7, 0.3)
const COLOR_LOCKED: Color = Color(0.25, 0.25, 0.25)
const INFO_MIN_HEIGHT: float = 260
# The menu keeps this far from the top and bottom of the screen
const SCREEN_MARGIN: float = 40

var _button_map: Dictionary = {}
var _status_label_map: Dictionary = {}
var _name_label_map: Dictionary = {}
var _connector_list: Array[ColorRect] = []
var _progress_label: Label
var _info_label: RichTextLabel
var _scroll: ScrollContainer


#########################
###     Built-in      ###
#########################

func _ready():
	theme_type_variation = &"MainPanelContainer"

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 16)
	add_child(vbox)

	var title: Label = Label.new()
	title.text = "Workers"
	title.theme_type_variation = &"LabelLarge"
	title.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	vbox.add_child(title)

	_progress_label = Label.new()
	_progress_label.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	vbox.add_child(_progress_label)

	_scroll = ScrollContainer.new()
	_scroll.custom_minimum_size = Vector2(1100, 300)
	_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vbox.add_child(_scroll)

	var timeline: HBoxContainer = HBoxContainer.new()
	timeline.add_theme_constant_override("separation", 0)
	_scroll.add_child(timeline)

	var hero_line: Array[int] = Progression.get_hero_line()
	for i in range(0, hero_line.size()):
		if i > 0:
			var connector: ColorRect = ColorRect.new()
			connector.custom_minimum_size = CONNECTOR_SIZE
			connector.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			connector.mouse_filter = Control.MOUSE_FILTER_IGNORE
			timeline.add_child(connector)
			_connector_list.append(connector)

		var builder_id: int = hero_line[i]
		var card: VBoxContainer = _make_card(builder_id, i + 1)
		timeline.add_child(card)

	_info_label = RichTextLabel.new()
	_info_label.bbcode_enabled = true
#	NOTE: info box has a fixed size so that the menu
#	doesn't change size when hovering over heroes. Long
#	descriptions scroll inside the box.
	_info_label.fit_content = false
	_info_label.scroll_active = true
	_info_label.custom_minimum_size = Vector2(0, INFO_MIN_HEIGHT)
	vbox.add_child(_info_label)

	var close_button: Button = Button.new()
	close_button.text = tr("CLOSE_BUTTON")
	close_button.focus_mode = Control.FOCUS_NONE
	close_button.size_flags_horizontal = Control.SIZE_SHRINK_END
	close_button.pressed.connect(func(): close_pressed.emit())
	vbox.add_child(close_button)

	_update_state()
	Progression.changed.connect(_update_state)
	visibility_changed.connect(_on_visibility_changed)


#########################
###      Private      ###
#########################

func _make_card(builder_id: int, number: int) -> VBoxContainer:
	var card: VBoxContainer = VBoxContainer.new()
	card.custom_minimum_size = Vector2(CARD_WIDTH, 0)
	card.alignment = BoxContainer.ALIGNMENT_CENTER

	var number_label: Label = Label.new()
	number_label.text = str(number)
	number_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	card.add_child(number_label)

	var button: Button = Preloads.builder_button_scene.instantiate()
	button.custom_minimum_size = Vector2(110, 110)
	button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	button.icon = load(BuilderProperties.get_icon_path(builder_id))
	button.pressed.connect(_on_hero_pressed.bind(builder_id))
	button.mouse_entered.connect(_show_info.bind(builder_id))
	card.add_child(button)

	var name_label: Label = Label.new()
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	name_label.custom_minimum_size = Vector2(CARD_WIDTH, NAME_HEIGHT)
	name_label.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	card.add_child(name_label)

	var status_label: Label = Label.new()
	status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status_label.custom_minimum_size = Vector2(0, STATUS_HEIGHT)
	card.add_child(status_label)

	_button_map[builder_id] = button
	_name_label_map[builder_id] = name_label
	_status_label_map[builder_id] = status_label

	return card


func _update_state():
	var hero_line: Array[int] = Progression.get_hero_line()
	var unlock_count: int = Progression.get_hero_unlock_count()
	var selected_builder: int = Progression.get_selected_builder()

	var newest_names: Array = Progression.get_newest_heroes().map(func(id): return BuilderProperties.get_display_name(id))
	if unlock_count < hero_line.size():
		_progress_label.text = "Unlocked %d / %d. Win a run with your newest %s (%s) to unlock the next ones." % [unlock_count, hero_line.size(), "worker" if newest_names.size() == 1 else "workers", " or ".join(newest_names)]
	else:
		_progress_label.text = "Unlocked %d / %d. All workers unlocked." % [unlock_count, hero_line.size()]

	for i in range(0, hero_line.size()):
		var builder_id: int = hero_line[i]
		var is_unlocked: bool = Progression.is_hero_unlocked(builder_id)
		var is_next: bool = i == unlock_count
		var is_selected: bool = builder_id == selected_builder
		var unlocks_new: bool = unlock_count < hero_line.size() && Progression.can_unlock_heroes_with(builder_id)

		var button: Button = _button_map[builder_id]
		Blackout.apply(button, !is_unlocked)

		var name_label: Label = _name_label_map[builder_id]
		if is_unlocked:
			name_label.text = BuilderProperties.get_display_name(builder_id)
		else:
			name_label.text = "???"

		var status_label: Label = _status_label_map[builder_id]
		if is_selected:
			status_label.text = "SELECTED, unlocks new" if unlocks_new else "SELECTED"
			status_label.add_theme_color_override("font_color", Color.GOLD)
		elif unlocks_new:
			status_label.text = "Unlocks new"
			status_label.add_theme_color_override("font_color", Color.LIME_GREEN)
		elif is_next:
			status_label.text = "Next unlock"
			status_label.add_theme_color_override("font_color", Color.LIGHT_GRAY)
		else:
			status_label.text = ""

#	Connector before hero i+1 is lit if that hero is unlocked
	for i in range(0, _connector_list.size()):
		var next_is_unlocked: bool = i + 1 < unlock_count
		_connector_list[i].color = COLOR_UNLOCKED if next_is_unlocked else COLOR_LOCKED

	_show_info(selected_builder)


func _show_info(builder_id: int):
	if !Progression.is_hero_unlocked(builder_id):
		_info_label.text = "[color=GRAY]???\n \nNot discovered yet. Win runs to unlock this worker.[/color]"

		return

	var display_name: String = BuilderProperties.get_display_name(builder_id)
	var description: String = BuilderProperties.get_description(builder_id)
	var is_selected: bool = builder_id == Progression.get_selected_builder()
	var footer: String = "[color=GOLD]Selected for your next run.[/color]" if is_selected else "[color=LIGHT_GRAY]Click to select for your next run.[/color]"

	var all_unlocked: bool = Progression.get_hero_unlock_count() >= Progression.get_hero_line().size()
	if !all_unlocked:
		if Progression.can_unlock_heroes_with(builder_id):
			footer += "\n[color=LIME_GREEN]Winning a run with this worker unlocks new workers.[/color]"
		else:
			footer += "\n[color=LIGHT_GRAY]Winning with this worker doesn't unlock new workers, only your newest ones do.[/color]"

	_info_label.text = "[color=GOLD]%s[/color]\n \n%s\n \n%s" % [display_name, description, footer]


# Scroll so that the selected hero is visible
func _scroll_to_selected():
	var selected_builder: int = Progression.get_selected_builder()
	var button: Button = _button_map.get(selected_builder, null)
	if button != null:
		_scroll.ensure_control_visible(button)


#########################
###     Callbacks     ###
#########################

func _on_hero_pressed(builder_id: int):
	if !Progression.is_hero_unlocked(builder_id):
		return

	Progression.set_selected_builder(builder_id)


func _on_visibility_changed():
	if visible:
		_update_state()
		_scroll_to_selected.call_deferred()
		_fit_info_height.call_deferred()


# Makes the info as tall as the longest worker info, so it
# never needs to scroll and never changes size. If the menu
# would then be taller than the screen, the info scrolls.
func _fit_info_height():
#	NOTE: the text wraps by the label's width, which is only
#	right once the menu has been laid out
	await get_tree().process_frame
	await get_tree().process_frame
	var shown_text: String = _info_label.text
	var height: float = INFO_MIN_HEIGHT
	for builder_id in Progression.get_hero_line():
		_show_info(builder_id)
		height = maxf(height, _info_label.get_content_height())
	_info_label.text = shown_text
#	NOTE: room for one more line, the footer changes when a
#	worker gets selected
	height += 40

	_info_label.scroll_active = false
	_info_label.custom_minimum_size.y = height

#	NOTE: measure where the menu really is once it has its new
#	size
	await get_tree().process_frame
	await get_tree().process_frame
	var screen: Rect2 = get_viewport().get_visible_rect().grow(-SCREEN_MARGIN)
	var rect: Rect2 = get_global_rect()
	var overflow: float = maxf(0.0, rect.end.y - screen.end.y) + maxf(0.0, screen.position.y - rect.position.y)
	if overflow > 0:
		_info_label.scroll_active = true
		_info_label.custom_minimum_size.y = maxf(INFO_MIN_HEIGHT, height - overflow)
