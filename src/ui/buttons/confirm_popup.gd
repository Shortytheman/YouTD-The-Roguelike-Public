class_name ConfirmPopup extends CanvasLayer


# A small "Are you sure?" popup with No and Yes, over everything
# else, for buttons that end or throw away a run. Usage:
#
#	ConfirmPopup.ask(self, "Quit to menu?", func(): do_the_thing())
#
# No, Esc or a click outside the box closes it. A third button
# can be added with add_choice(). It works while
# the game is paused (the game menu pauses the game).
#
# NOTE: UI is created programmatically in ask().

const LAYER: int = 120
const BOX_WIDTH: float = 460
const BACKDROP_COLOR: Color = Color(0, 0, 0, 0.5)

var _on_yes: Callable
var _yes_button: Button
var _no_button: Button
var _button_row: HBoxContainer


#########################
###       Public      ###
#########################

# Opens the popup on top of the scene that node is in. on_yes
# is called if the player picks Yes.
static func ask(node: Node, question: String, on_yes: Callable, yes_text: String = "Yes", no_text: String = "No") -> ConfirmPopup:
	var popup: ConfirmPopup = ConfirmPopup.new()
	popup._on_yes = on_yes
	popup.layer = LAYER
	popup.process_mode = Node.PROCESS_MODE_ALWAYS

	var backdrop: ColorRect = ColorRect.new()
	backdrop.color = BACKDROP_COLOR
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	backdrop.gui_input.connect(
		func(event: InputEvent):
			if event is InputEventMouseButton && event.pressed:
				popup._close()
	)
	popup.add_child(backdrop)

	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	popup.add_child(center)

	var box: PanelContainer = PanelContainer.new()
	box.theme = preload("res://resources/theme/wc3_theme.tres")
	box.theme_type_variation = &"MainPanelContainer"
	box.custom_minimum_size = Vector2(BOX_WIDTH, 0)
	center.add_child(box)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 20)
	box.add_child(vbox)

	var label: Label = Label.new()
	label.text = question
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", 28)
	vbox.add_child(label)

	var buttons: HBoxContainer = HBoxContainer.new()
	popup._button_row = buttons
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override("separation", 24)
	vbox.add_child(buttons)

	popup._no_button = Button.new()
	popup._no_button.text = no_text
	popup._no_button.focus_mode = Control.FOCUS_NONE
	popup._no_button.custom_minimum_size = Vector2(140, 0)
	popup._no_button.pressed.connect(popup._close)
	buttons.add_child(popup._no_button)

	popup._yes_button = Button.new()
	popup._yes_button.text = yes_text
	popup._yes_button.focus_mode = Control.FOCUS_NONE
	popup._yes_button.custom_minimum_size = Vector2(140, 0)
	popup._yes_button.add_theme_color_override("font_color", Color.GOLD)
	popup._yes_button.pressed.connect(popup._confirm)
	buttons.add_child(popup._yes_button)

	node.get_tree().root.add_child(popup)
	UiFade.play(box)

	return popup


# Adds a button between No and Yes
func add_choice(text: String, on_pressed: Callable) -> Button:
	var button: Button = Button.new()
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size = Vector2(140, 0)
	button.pressed.connect(
		func():
			_on_yes = on_pressed
			_confirm()
	)
	_button_row.add_child(button)
	_button_row.move_child(button, _yes_button.get_index())

	return button


#########################
###     Built-in      ###
#########################

# Esc and right click mean No. Keys don't reach the game behind
# the popup.
func _input(event: InputEvent):
	var right_click: bool = event is InputEventMouseButton && event.pressed && event.button_index == MOUSE_BUTTON_RIGHT
	if event.is_action_pressed("ui_cancel") || event.is_action_pressed("pause") || right_click:
		_close()
		get_viewport().set_input_as_handled()

		return
	if event is InputEventKey:
		get_viewport().set_input_as_handled()


#########################
###      Private      ###
#########################

func _confirm():
	var on_yes: Callable = _on_yes
	_close()
	on_yes.call()


func _close():
	if is_queued_for_deletion():
		return

	queue_free()
