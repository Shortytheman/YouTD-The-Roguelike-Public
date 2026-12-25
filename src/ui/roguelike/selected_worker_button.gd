class_name SelectedWorkerButton extends HBoxContainer


# The worker (builder) selected for the next run, as a wide
# button. It opens a window where another unlocked worker can be
# selected, see WorkerBrowser.
#
# NOTE: UI is created programmatically in _ready().

const HEIGHT: float = 116
const PORTRAIT_SIZE: Vector2 = Vector2(88, 88)

var _portrait_button: Button
var _portrait: TextureRect
var _name_label: Label
var _unlocks_new_label: Label
var _picker: MenuModal
var _browser: WorkerBrowser
var _picker_select_button: Button


#########################
###     Built-in      ###
#########################

func _ready():
	_portrait_button = MenuFrame.make_button("", &"MenuTile", 0, HEIGHT)
	_portrait_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_portrait_button.pressed.connect(_open_picker)
	add_child(_portrait_button)

	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 20)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_portrait_button.add_child(row)
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 14)
	_portrait = MenuFrame.make_portrait(PORTRAIT_SIZE)
	row.add_child(_portrait)

	var name_box: VBoxContainer = VBoxContainer.new()
	name_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_box.alignment = BoxContainer.ALIGNMENT_CENTER
	name_box.add_theme_constant_override("separation", 0)
	name_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(name_box)
	_name_label = MenuFrame.make_label("", MenuFrame.FONT_CARD_TITLE)
	_name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	name_box.add_child(_name_label)
	_unlocks_new_label = MenuFrame.make_label("", MenuFrame.FONT_SMALL, MenuFrame.COLOR_GOOD)
	name_box.add_child(_unlocks_new_label)

	var change_button: Button = MenuFrame.make_button("Change", &"", 130, 48)
	change_button.add_theme_font_size_override("font_size", 24)
	change_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	change_button.pressed.connect(_open_picker)
	row.add_child(change_button)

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
	_picker = MenuModal.new()
	add_child(_picker)
	var frame: MenuFrame = _picker.create_frame("Choose worker", MenuFrame.SIZE_L)
	_browser = WorkerBrowser.new()
	frame.body.add_child(_browser)
	frame.add_back(_picker.hide)
	_picker_select_button = frame.add_main("Select", _on_picker_select_pressed)
	_browser.chosen.connect(_on_picker_select_pressed)
	_browser.inspected.connect(func(_builder_id: int): _update_select_button())
	_update_select_button()


func _update_select_button():
	_picker_select_button.disabled = !_browser.can_select_inspected()
	_picker_select_button.text = _browser.get_select_text()


func _update_state():
	var selected_builder: int = Progression.get_selected_builder()
	_portrait.texture = load(BuilderProperties.get_icon_path(selected_builder))
	_name_label.text = BuilderProperties.get_display_name(selected_builder)
	var all_unlocked: bool = Progression.get_hero_unlock_count() >= Progression.get_hero_line().size()
	var unlocks_new: bool = !all_unlocked && Progression.can_unlock_heroes_with(selected_builder)
	_unlocks_new_label.text = "A win unlocks new workers"
	_unlocks_new_label.visible = unlocks_new


func _open_picker():
	_browser.inspect(Progression.get_selected_builder())
	_picker.open()


func _on_picker_select_pressed():
	if !_browser.can_select_inspected():
		return
	_browser.select_inspected()
	_picker.hide()
