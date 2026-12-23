class_name Blackout


# Hides what's on a button by turning its icon black and
# showing a "?" on top. Used for towers and heroes which
# are not unlocked yet, so that players discover them by
# unlocking them.

const LABEL_NAME: String = "BlackoutLabel"
const ICON_COLOR_NAMES: Array[String] = [
	"icon_normal_color",
	"icon_hover_color",
	"icon_pressed_color",
	"icon_focus_color",
	"icon_hover_pressed_color",
	"icon_disabled_color",
]


static func apply(button: Button, value: bool):
	for color_name in ICON_COLOR_NAMES:
		if value:
			button.add_theme_color_override(color_name, Color.BLACK)
		else:
			button.remove_theme_color_override(color_name)

	var label: Label = button.get_node_or_null(LABEL_NAME)

	if label == null && value:
		label = Label.new()
		label.name = LABEL_NAME
		label.text = "?"
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		label.add_theme_font_size_override("font_size", 48)
		label.add_theme_color_override("font_color", Color(0.55, 0.55, 0.55))
		button.add_child(label)
		label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	if label != null:
		label.visible = value
