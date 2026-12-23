extends PanelContainer


signal close_pressed()


var _regex_allowed_chars: RegEx


@export var _name_edit: LineEdit

enum PendingConfirm {
	NONE,
	DELETE,
	RESET,
}

var _profile_option_button: OptionButton
var _delete_profile_button: Button
var _new_profile_dialog: ConfirmationDialog
var _new_profile_name_edit: LineEdit
var _confirm_dialog: ConfirmationDialog
var _pending_confirm: PendingConfirm = PendingConfirm.NONE


#########################
###     Built-in      ###
#########################

func _ready():
	_regex_allowed_chars = RegEx.new()
	_regex_allowed_chars.compile(Constants.PLAYER_NAME_ALLOWED_CHARS)

	var player_name: String = Settings.get_setting(Settings.PLAYER_NAME)
	_name_edit.text = player_name

	_create_profile_controls()
	_add_records_panel()
	Progression.changed.connect(_on_progression_changed)


#########################
###      Private      ###
#########################

# Shows the profile's records next to the name
func _add_records_panel():
	var records_panel: RecordsPanel = RecordsPanel.new()
	$VBoxContainer/HBoxContainer3.add_child(records_panel)


# Creates the row for switching, creating, deleting and
# resetting profiles. Inserted below the menu title.
func _create_profile_controls():
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)

	var label: Label = Label.new()
	label.text = "Profile:"
	row.add_child(label)

	_profile_option_button = OptionButton.new()
	_profile_option_button.focus_mode = Control.FOCUS_NONE
	_profile_option_button.custom_minimum_size = Vector2(220, 0)
	_profile_option_button.item_selected.connect(_on_profile_option_selected)
	row.add_child(_profile_option_button)

	var new_button: Button = Button.new()
	new_button.text = "New"
	new_button.focus_mode = Control.FOCUS_NONE
	new_button.pressed.connect(_on_new_profile_pressed)
	row.add_child(new_button)

	_delete_profile_button = Button.new()
	_delete_profile_button.text = "Delete"
	_delete_profile_button.focus_mode = Control.FOCUS_NONE
	_delete_profile_button.pressed.connect(_on_delete_profile_pressed)
	row.add_child(_delete_profile_button)

	var reset_button: Button = Button.new()
	reset_button.text = "Reset profile"
	reset_button.focus_mode = Control.FOCUS_NONE
	reset_button.pressed.connect(_on_reset_profile_pressed)
	row.add_child(reset_button)

	var vbox: VBoxContainer = $VBoxContainer
	vbox.add_child(row)
	vbox.move_child(row, 1)

	_new_profile_dialog = ConfirmationDialog.new()
	_new_profile_dialog.title = "New profile"
	_new_profile_dialog.ok_button_text = "Create"
	_new_profile_name_edit = LineEdit.new()
	_new_profile_name_edit.placeholder_text = "Profile name"
	_new_profile_name_edit.max_length = Constants.PLAYER_NAME_LENGTH_MAX
	_new_profile_dialog.add_child(_new_profile_name_edit)
	_new_profile_dialog.register_text_enter(_new_profile_name_edit)
	_new_profile_dialog.confirmed.connect(_on_new_profile_confirmed)
	add_child(_new_profile_dialog)

	_confirm_dialog = ConfirmationDialog.new()
	_confirm_dialog.confirmed.connect(_on_confirm_dialog_confirmed)
	add_child(_confirm_dialog)

	_update_profile_controls()


func _update_profile_controls():
	var profile_list: Array[String] = Progression.get_profile_name_list()
	var active_profile: String = Progression.get_active_profile_name()

	_profile_option_button.clear()
	for profile_name in profile_list:
		_profile_option_button.add_item(profile_name)

	_profile_option_button.select(profile_list.find(active_profile))
	_delete_profile_button.disabled = profile_list.size() <= 1


func _reload_profile_values():
	_name_edit.text = Settings.get_setting(Settings.PLAYER_NAME)


func _validate_profile_name(profile_name: String) -> String:
	if profile_name.length() < Constants.PLAYER_NAME_LENGTH_MIN:
		return tr("PROFILE_MENU_ERROR_NAME_TOO_SHORT")

	var allowed_text: String = ""
	for valid_character in _regex_allowed_chars.search_all(profile_name):
		allowed_text += valid_character.get_string()

	if allowed_text != profile_name:
		return "Profile name contains characters which are not allowed."

	if Progression.has_profile(profile_name) && profile_name != Progression.get_active_profile_name():
		return "A profile with this name already exists."

	return ""


#########################
###     Callbacks     ###
#########################

func _on_name_edit_text_changed(new_text: String):
	var old_caret_column: int = _name_edit.get_caret_column()

	var regexed_text: String = ""
	for valid_character in _regex_allowed_chars.search_all(new_text):
		regexed_text += valid_character.get_string()
	
	_name_edit.set_text(regexed_text)

	_name_edit.set_caret_column(old_caret_column)


func _on_close_button_pressed():
	var player_name: String = _name_edit.get_text()

	var name_is_too_short: bool = player_name.length() < Constants.PLAYER_NAME_LENGTH_MIN
	if name_is_too_short:
		Utils.show_popup_message(self, tr("GENERIC_ERROR_TITLE"), tr("PROFILE_MENU_ERROR_NAME_TOO_SHORT"))

		return

#	NOTE: player name is the profile name, so changing the
#	name renames the active profile
	var name_error: String = _validate_profile_name(player_name)
	if !name_error.is_empty():
		Utils.show_popup_message(self, tr("GENERIC_ERROR_TITLE"), name_error)

		return

	Progression.rename_active_profile(player_name)

	close_pressed.emit()


func _on_progression_changed():
	_update_profile_controls()
	_reload_profile_values()


func _on_profile_option_selected(index: int):
	var profile_name: String = _profile_option_button.get_item_text(index)
	Progression.switch_profile(profile_name)


func _on_new_profile_pressed():
	_new_profile_name_edit.text = ""
	_new_profile_dialog.popup_centered(Vector2i(400, 120))
	_new_profile_name_edit.grab_focus()


func _on_new_profile_confirmed():
	var profile_name: String = _new_profile_name_edit.text.strip_edges()

	var name_error: String = _validate_profile_name(profile_name)
	if name_error.is_empty() && Progression.has_profile(profile_name):
		name_error = "A profile with this name already exists."

	if !name_error.is_empty():
		Utils.show_popup_message(self, tr("GENERIC_ERROR_TITLE"), name_error)

		return

	Progression.create_profile(profile_name)


func _on_delete_profile_pressed():
	_pending_confirm = PendingConfirm.DELETE
	_confirm_dialog.title = "Delete profile"
	_confirm_dialog.dialog_text = "Delete profile \"%s\"? All of its progress will be lost." % Progression.get_active_profile_name()
	_confirm_dialog.popup_centered()


func _on_reset_profile_pressed():
	_pending_confirm = PendingConfirm.RESET
	_confirm_dialog.title = "Reset profile"
	_confirm_dialog.dialog_text = "Reset profile \"%s\"? All of its unlocks and progress will be lost." % Progression.get_active_profile_name()
	_confirm_dialog.popup_centered()


func _on_confirm_dialog_confirmed():
	match _pending_confirm:
		PendingConfirm.DELETE: Progression.delete_profile(Progression.get_active_profile_name())
		PendingConfirm.RESET: Progression.reset_active_profile()

	_pending_confirm = PendingConfirm.NONE
