class_name MenuModal extends CanvasLayer


# A window on top of another menu, for example to choose a map.
# The menu behind it is dimmed. Esc, right click and a click
# outside the window close it. Usage:
#
#	_picker = MenuModal.new()
#	add_child(_picker)
#	var frame: MenuFrame = _picker.create_frame("Choose map", MenuFrame.SIZE_L)
#	...
#	_picker.open()

# Under ConfirmPopup
const LAYER: int = 100
# NOTE: the title screen behind it is already dimmed
const BACKDROP_COLOR: Color = Color(0.02, 0.03, 0.06, 0.25)

var panel: PanelContainer
var _backdrop: ColorRect
# Where the window is on the screen
var size: Vector2:
	get: return panel.size
var position: Vector2:
	get: return panel.global_position


#########################
###     Built-in      ###
#########################

func _init():
	layer = LAYER
	visible = false

	_backdrop = ColorRect.new()
	var backdrop: ColorRect = _backdrop
	backdrop.color = BACKDROP_COLOR
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.gui_input.connect(
		func(event: InputEvent):
			if event is InputEventMouseButton && event.pressed:
				hide()
	)
	add_child(backdrop)

	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)

	panel = PanelContainer.new()
#	NOTE: a CanvasLayer doesn't pass the parent's theme on
	panel.theme = preload("res://resources/theme/wc3_theme.tres")
	center.add_child(panel)


func _ready():
#	The window goes away together with the menu it belongs to
	var parent: Control = get_parent() as Control
	if parent != null:
		parent.visibility_changed.connect(
			func():
				if !parent.is_visible_in_tree():
					hide()
		)


# NOTE: nodes deeper in the tree get input first, so the title
# screen doesn't see these events and doesn't go back too
func _input(event: InputEvent):
	if !visible:
		return

	var right_click: bool = event is InputEventMouseButton && event.pressed && event.button_index == MOUSE_BUTTON_RIGHT
	if event.is_action_pressed("ui_cancel") || right_click:
		hide()
		get_viewport().set_input_as_handled()


#########################
###       Public      ###
#########################

func create_frame(title: String, window_size: Vector2) -> MenuFrame:
	return MenuFrame.create(panel, title, window_size)


func open():
	show()
	UiFade.play(_backdrop)
	UiFade.play(panel)
