extends Node

# Functions that display messages to the player. Messages
# will be displayed only if player arg is equal to local
# player. Pass null to player arg to display message to all
# players.

const ERROR_MESSAGE_MAX: int = 3
const ERROR_DELAY_BEFORE_FADE_START: float = 2.0
const ERROR_FADE_DURATION: float = 2.0
const NORMAL_MESSAGE_MAX: int = 6
const NORMAL_DELAY_BEFORE_FADE_START: float = 7.0
const NORMAL_FADE_DURATION: float = 1.0
const NORMAL_FONT_SIZE: int = 26
# Dark backing, so messages are readable over the map
const NORMAL_BACKGROUND: Color = Color(0.03, 0.04, 0.06, 0.62)


var _normal_background: StyleBoxFlat = null


# Adds an error message to the center of the screen. Note
# that error messages are always colored red.
# NOTE: try to use Utils.add_ui_error() instead of this f-n
# because it also plays an error sound.
func add_error(player: Player, text: String):
	var player_match: bool = player == PlayerManager.get_local_player() || player == null
	
	if !player_match:
		return

	var hud: HUD = get_tree().get_root().get_node_or_null("GameScene/UI/HUD")

	if hud == null:
		push_warning("hud is null. You can ignore this warning during game restart.")
		
		return

	var error_message_container: VBoxContainer = hud.get_error_message_container()

	var formatted_text: String = "[center][color=RED]%s[/color][/center]" % text

	var label: RichTextLabel = Utils.create_message_label(formatted_text)

	label.modulate = Color.WHITE
	var modulate_tween: Tween = create_tween()
	modulate_tween.tween_property(label, "modulate",
		Color(label.modulate.r, label.modulate.g, label.modulate.b, 0),
		ERROR_FADE_DURATION).set_delay(ERROR_DELAY_BEFORE_FADE_START)

	error_message_container.add_child(label)

	var label_count: int = error_message_container.get_children().size()
	var reached_max: bool = label_count >= ERROR_MESSAGE_MAX + 1

	if reached_max:
		var child_list: Array = error_message_container.get_children()
		var last_label: RichTextLabel = child_list.front()

		error_message_container.remove_child(last_label)
		last_label.queue_free()


# Adds a normal message to the left side of the screen.
func add_normal(player: Player, text: String):
	var player_match: bool = player == PlayerManager.get_local_player() || player == null

	if !player_match:
		return

	var hud: HUD = get_tree().get_root().get_node_or_null("GameScene/UI/HUD")
	
	if hud == null:
		push_warning("hud is null. You can ignore this warning during game restart.")
		
		return
	
	var normal_message_container: VBoxContainer = hud.get_normal_message_container()

	var label: RichTextLabel = Utils.create_message_label(text)
	label.add_theme_stylebox_override("normal", _get_normal_background())
	for font_size_name in ["normal_font_size", "bold_font_size"]:
		label.add_theme_font_size_override(font_size_name, NORMAL_FONT_SIZE)

	label.modulate = Color.WHITE
	var modulate_tween: Tween = create_tween()
	modulate_tween.tween_property(label, "modulate",
		Color(label.modulate.r, label.modulate.g, label.modulate.b, 0),
		NORMAL_FADE_DURATION).set_delay(NORMAL_DELAY_BEFORE_FADE_START)
	
	normal_message_container.add_child(label)
	
	var label_count: int = normal_message_container.get_children().size()
	var reached_max: bool = label_count >= NORMAL_MESSAGE_MAX + 1

	if reached_max:
		var child_list: Array = normal_message_container.get_children()
		var last_label: RichTextLabel = child_list.front()

		normal_message_container.remove_child(last_label)
		last_label.queue_free()


func _get_normal_background() -> StyleBoxFlat:
	if _normal_background == null:
		_normal_background = StyleBoxFlat.new()
		_normal_background.bg_color = NORMAL_BACKGROUND
		_normal_background.set_corner_radius_all(6)
		_normal_background.content_margin_left = 12
		_normal_background.content_margin_right = 12
		_normal_background.content_margin_top = 4
		_normal_background.content_margin_bottom = 4

	return _normal_background
