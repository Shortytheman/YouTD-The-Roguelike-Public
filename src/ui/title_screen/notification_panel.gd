class_name NotificationPanel extends PanelContainer


# Used for displaying notifications in title screen.
# Fades out after a delay, unless it's the persistent text,
# which stays (the last unlocks). A notification that fades
# out goes back to the persistent text.

const VISIBLE_DURATION: float = 10.0
const FADEOUT_DURATION: float = 1.0

@export var _label: RichTextLabel
@export var _fadeout_timer: Timer

var _persistent_text: String = ""


func display_text(text: String):
	_show_text(text)
	_fadeout_timer.start(VISIBLE_DURATION)


func set_persistent_text(text: String):
	_persistent_text = text
	if _fadeout_timer.is_stopped():
		_show_persistent_text()


func _show_text(text: String):
	_label.clear()
	_label.append_text(text)
	modulate = Color.WHITE
	show()


func _show_persistent_text():
	if _persistent_text.is_empty():
		hide()
	else:
		_show_text(_persistent_text)


func _on_fadeout_timer_timeout():
	var modulate_tween = create_tween()
	modulate_tween.tween_property(self, "modulate",
		Color(modulate.r, modulate.g, modulate.b, 0),
		FADEOUT_DURATION).set_trans(Tween.TRANS_LINEAR)
	if !_persistent_text.is_empty():
		modulate_tween.tween_callback(_show_persistent_text)
