class_name NotificationPanel extends PanelContainer


# A message in the corner of the title screen, for example after
# a run. Fades out after a while.

const VISIBLE_DURATION: float = 10.0
const FADEOUT_DURATION: float = 1.0

@export var _label: RichTextLabel
@export var _fadeout_timer: Timer


func _ready():
	add_theme_stylebox_override("panel", MenuFrame.make_card_style(false, 14))


func display_text(text: String):
	_label.clear()
	_label.append_text(text)
	modulate = Color.WHITE
	show()
	_fadeout_timer.start(VISIBLE_DURATION)


func _on_fadeout_timer_timeout():
	var tween: Tween = create_tween()
	tween.tween_property(self, "modulate:a", 0.0, FADEOUT_DURATION)
	tween.tween_callback(hide)
