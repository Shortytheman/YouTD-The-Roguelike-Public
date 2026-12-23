class_name UiFade


# A short fade-in for windows and menus each time they show, so
# they don't pop in from one frame to the next. Nothing moves or
# changes size, and closing is still instant. Usage:
#
#	UiFade.add_to(_merchant_panel)

const DURATION: float = 0.12
# NOTE: not from 0, so that a menu is seen in the same frame as
# the click
const START_ALPHA: float = 0.3
const META_TWEEN: String = "ui_fade_tween"


static func add_to(control: Control):
	control.visibility_changed.connect(_on_visibility_changed.bind(control))


static func play(control: Control):
	if control.has_meta(META_TWEEN):
		var old_tween: Tween = control.get_meta(META_TWEEN)
		if old_tween != null:
			old_tween.kill()

	control.modulate.a = START_ALPHA
	var tween: Tween = control.create_tween()
#	NOTE: the game menu pauses the game
	tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tween.tween_property(control, "modulate:a", 1.0, DURATION)
	control.set_meta(META_TWEEN, tween)


static func _on_visibility_changed(control: Control):
	if control.is_visible_in_tree():
		play(control)
