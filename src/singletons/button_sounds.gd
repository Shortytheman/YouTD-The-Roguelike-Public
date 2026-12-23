extends Node


# Sounds for clicking any button and for opening and closing
# windows. Only one of them is played per frame: a button which
# opens a window or does something with its own sound has no
# click, and switching windows only plays the opening.


const CLICK_VOLUME: float = 0.0

var _clicked: bool = false
var _opened: bool = false
var _closed: bool = false
var _is_waiting: bool = false


func _enter_tree() -> void:
	get_tree().node_added.connect(_on_node_added)


func add_window(window: Control):
	window.visibility_changed.connect(_on_window_visibility_changed.bind(window))


func _on_node_added(node:Node) -> void:
#	NOTE: a button can enter the tree again, for example when
#	a popup is shown again
	if node is Button && !node.pressed.is_connected(_on_button_pressed):
		node.pressed.connect(_on_button_pressed)


func _on_button_pressed() -> void:
	_clicked = true
	_play_later()


func _on_window_visibility_changed(window: Control):
	if window.is_visible_in_tree():
		_opened = true
	else:
		_closed = true
	_play_later()


# Waits until everything in this frame has happened
func _play_later():
	if !_is_waiting:
		_is_waiting = true
		_play.call_deferred()


func _play():
	if !SFX.ui_sound_played_this_frame():
		if _opened:
			SFX.play_sfx_random_pitch(SfxPaths.WINDOW_OPEN)
		elif _closed:
			SFX.play_sfx_random_pitch(SfxPaths.WINDOW_CLOSE)
		elif _clicked:
			SFX.play_sfx_random_pitch(SfxPaths.BUTTON_CLICK, CLICK_VOLUME)

	_clicked = false
	_opened = false
	_closed = false
	_is_waiting = false
