class_name ContinueRunMenu extends PanelContainer


# The saved run, opened with Continue run on the title screen:
# worker, wave, settings, elements, lives and towers, with Back,
# Delete save and Continue. See SavedRun.
#
# NOTE: UI is created programmatically in _ready().

signal close_pressed()
signal continue_pressed(data: Dictionary)

const WINDOW_SIZE: Vector2 = Vector2(960, 0)
const PORTRAIT_SIZE: Vector2 = Vector2(150, 150)
const ELEMENT_ICON_SIZE: Vector2 = Vector2(48, 48)

var _portrait: TextureRect
var _wave_label: Label
var _wave_bar: ProgressBar
var _worker_label: Label
var _settings_label: Label
var _elements_row: HBoxContainer
var _state_label: Label
var _delete_button: Button
var _data: Dictionary = {}


#########################
###     Built-in      ###
#########################

func _ready():
	var frame: MenuFrame = MenuFrame.create(self, "Continue your run", WINDOW_SIZE)

	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 32)
	frame.body.add_child(row)
	_portrait = MenuFrame.make_portrait(PORTRAIT_SIZE)
	row.add_child(_portrait)

	var texts: VBoxContainer = VBoxContainer.new()
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texts.alignment = BoxContainer.ALIGNMENT_CENTER
	texts.add_theme_constant_override("separation", 8)
	row.add_child(texts)
	_wave_label = MenuFrame.make_section_title("")
	texts.add_child(_wave_label)
	_wave_bar = ProgressBar.new()
	_wave_bar.show_percentage = false
	_wave_bar.custom_minimum_size = Vector2(0, 14)
	texts.add_child(_wave_bar)
	_worker_label = MenuFrame.make_label("")
	texts.add_child(_worker_label)
	_settings_label = MenuFrame.make_label("", MenuFrame.FONT_SMALL, MenuFrame.COLOR_MUTED)
	texts.add_child(_settings_label)

	var card: PanelContainer = MenuFrame.make_card()
	frame.body.add_child(card)
	var card_row: HBoxContainer = HBoxContainer.new()
	card.add_child(card_row)
	_elements_row = HBoxContainer.new()
	_elements_row.custom_minimum_size.y = ELEMENT_ICON_SIZE.y
	_elements_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_elements_row.add_theme_constant_override("separation", 10)
	card_row.add_child(_elements_row)
	_state_label = MenuFrame.make_label("")
	card_row.add_child(_state_label)

	frame.add_back(func(): close_pressed.emit())
	_delete_button = frame.add_danger("Delete save", _on_delete_pressed)
	frame.add_main("Continue", func(): continue_pressed.emit(_data))

	visibility_changed.connect(_load)


#########################
###      Private      ###
#########################

func _load():
	if !visible:
		return

	_data = SavedRun.load_data()
	if _data.is_empty():
		close_pressed.emit()

		return

	var builder_id: int = int(_data["builder_id"])
	var wave: int = int(_data["finished_level"]) + 1
	var wave_count: int = int(_data["wave_count"])
	var is_infinite: bool = wave_count == Constants.WAVE_COUNT_INFINITE
	_portrait.texture = load(BuilderProperties.get_icon_path(builder_id))
	_wave_label.text = "Wave %d of an infinite run" % wave if is_infinite else "Wave %d of %d" % [wave, wave_count]
	_wave_bar.visible = !is_infinite
	_wave_bar.max_value = maxi(1, wave_count)
	_wave_bar.value = wave - 1
	_worker_label.text = BuilderProperties.get_display_name(builder_id)
	_settings_label.text = "%s  ·  %s" % [Difficulty.get_display_string(Difficulty.from_string(_data["difficulty"])), GameMode.convert_to_display_string(GameMode.from_string(_data["game_mode"]))]
	if !_data["roguelike_mode"]:
		_settings_label.text += "  ·  without boons and merchant"
	_state_label.text = "%s%% lives      %d towers" % [Utils.format_float_trimmed(float(_data["lives"]), 1), _data["towers"].size()]

	for child in _elements_row.get_children():
		_elements_row.remove_child(child)
		child.queue_free()
	for element in Element.DISPLAY_ORDER:
		var level: int = int(_data["element_levels"].get(str(element), 0))
		if level == 0:
			continue
		_elements_row.add_child(MenuFrame.make_picture(load("res://resources/icons/elements/%s.tres" % Element.convert_to_string(element)), ELEMENT_ICON_SIZE))
		var level_label: Label = MenuFrame.make_label(str(level))
		level_label.custom_minimum_size.x = 40
		_elements_row.add_child(level_label)
	if _elements_row.get_child_count() == 0:
		_elements_row.add_child(MenuFrame.make_label("No elements yet", MenuFrame.FONT_BODY, MenuFrame.COLOR_MUTED))


func _on_delete_pressed():
	var popup: ConfirmPopup = ConfirmPopup.ask(self, "Delete your saved run? It can't be continued after this.",
		func():
			SavedRun.delete()
			close_pressed.emit(),
		"Delete save", "Keep it"
	)
	popup.make_danger()
