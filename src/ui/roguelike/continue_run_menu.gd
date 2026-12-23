class_name ContinueRunMenu extends PanelContainer


# The saved run, opened with Continue run on the title screen:
# wave, worker, mode, elements, lives and towers, with Continue,
# Delete save and Back. See SavedRun.
#
# NOTE: UI is created programmatically in _ready().

signal close_pressed()
signal continue_pressed(data: Dictionary)
signal save_deleted()

const PANEL_WIDTH: float = 620

var _summary_label: RichTextLabel
var _delete_button: Button
var _data: Dictionary = {}


#########################
###     Built-in      ###
#########################

func _ready():
	theme_type_variation = &"MainPanelContainer"
	custom_minimum_size = Vector2(PANEL_WIDTH, 0)
	size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	size_flags_vertical = Control.SIZE_SHRINK_CENTER

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 16)
	add_child(vbox)

	var title: Label = Label.new()
	title.text = "Continue your run"
	title.theme_type_variation = &"LabelLarge"
	title.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	vbox.add_child(title)

	_summary_label = RichTextLabel.new()
	_summary_label.bbcode_enabled = true
	_summary_label.fit_content = true
	_summary_label.scroll_active = false
	vbox.add_child(_summary_label)

	var buttons: HBoxContainer = HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 12)
	vbox.add_child(buttons)

	_delete_button = Button.new()
	_delete_button.text = "Delete save"
	_delete_button.focus_mode = Control.FOCUS_NONE
	_delete_button.pressed.connect(_on_delete_pressed)
	buttons.add_child(_delete_button)

	var spacer: Control = Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	buttons.add_child(spacer)

	var back_button: Button = Button.new()
	back_button.text = "Back"
	back_button.focus_mode = Control.FOCUS_NONE
	back_button.pressed.connect(func(): close_pressed.emit())
	buttons.add_child(back_button)

	var continue_button: Button = Button.new()
	continue_button.text = "Continue"
	continue_button.focus_mode = Control.FOCUS_NONE
	continue_button.add_theme_color_override("font_color", Color.GOLD)
	continue_button.pressed.connect(func(): continue_pressed.emit(_data))
	buttons.add_child(continue_button)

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

	_summary_label.text = SavedRun.get_summary_text(_data)


func _on_delete_pressed():
	ConfirmPopup.ask(self, "Delete your saved run? It can't be continued after this.",
		func():
			SavedRun.delete()
			save_deleted.emit()
			close_pressed.emit()
	)
