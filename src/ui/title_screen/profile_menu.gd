extends PanelContainer


signal close_pressed()


var _regex_allowed_chars: RegEx


const FIELD_HEIGHT: float = 56

var _name_edit: LineEdit
var _profile_option_button: OptionButton
var _delete_profile_button: Button
var _new_profile_window: MenuModal
var _new_profile_name_edit: LineEdit


#########################
###     Built-in      ###
#########################

func _ready():
	_regex_allowed_chars = RegEx.new()
	_regex_allowed_chars.compile(Constants.PLAYER_NAME_ALLOWED_CHARS)

	var frame: MenuFrame = MenuFrame.create(self, "Profile", MenuFrame.SIZE_M)
	_create_profile_controls(frame)
	frame.body.add_child(RecordsPanel.new())
	frame.add_back(_on_close_button_pressed)
	_delete_profile_button = frame.add_danger("Delete profile", _on_delete_profile_pressed)
	frame.add_danger("Reset profile", _on_reset_profile_pressed)
	_create_new_profile_window()

	_update_profile_controls()
	_reload_profile_values()
	Progression.changed.connect(_on_progression_changed)


#########################
###      Private      ###
#########################

# Which profile is used, a new one, and the name of this one
func _create_profile_controls(frame: MenuFrame):
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	frame.body.add_child(row)

	row.add_child(MenuFrame.make_label("Profile", MenuFrame.FONT_BODY, MenuFrame.COLOR_MUTED))
	_profile_option_button = OptionButton.new()
	_profile_option_button.focus_mode = Control.FOCUS_NONE
	_profile_option_button.custom_minimum_size.y = FIELD_HEIGHT
	_profile_option_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_profile_option_button.clip_text = true
	_profile_option_button.item_selected.connect(_on_profile_option_selected)
	row.add_child(_profile_option_button)

	var new_button: Button = MenuFrame.make_button("New", &"", 130, FIELD_HEIGHT)
	new_button.pressed.connect(_on_new_profile_pressed)
	row.add_child(new_button)

	var gap: Control = Control.new()
	gap.custom_minimum_size.x = 16
	row.add_child(gap)

	row.add_child(MenuFrame.make_label("Rename", MenuFrame.FONT_BODY, MenuFrame.COLOR_MUTED))
	_name_edit = _make_name_edit()
	_name_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_name_edit.text_changed.connect(_on_name_edit_text_changed.bind(_name_edit))
	row.add_child(_name_edit)


func _make_name_edit() -> LineEdit:
	var name_edit: LineEdit = LineEdit.new()
	name_edit.custom_minimum_size.y = FIELD_HEIGHT
	name_edit.max_length = Constants.PLAYER_NAME_LENGTH_MAX
	name_edit.context_menu_enabled = false
	name_edit.caret_blink = true
	name_edit.add_theme_font_size_override("font_size", MenuFrame.FONT_BODY)

	return name_edit


func _create_new_profile_window():
	_new_profile_window = MenuModal.new()
	add_child(_new_profile_window)
	var frame: MenuFrame = _new_profile_window.create_frame("New profile", MenuFrame.SIZE_S)
	_new_profile_name_edit = _make_name_edit()
	_new_profile_name_edit.placeholder_text = "Profile name"
	_new_profile_name_edit.text_changed.connect(_on_name_edit_text_changed.bind(_new_profile_name_edit))
	_new_profile_name_edit.text_submitted.connect(func(_text: String): _on_new_profile_confirmed())
	frame.body.add_child(_new_profile_name_edit)
	frame.add_back(_new_profile_window.hide)
	frame.add_main("Create", _on_new_profile_confirmed)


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

func _on_name_edit_text_changed(new_text: String, name_edit: LineEdit):
	var old_caret_column: int = name_edit.get_caret_column()

	var regexed_text: String = ""
	for valid_character in _regex_allowed_chars.search_all(new_text):
		regexed_text += valid_character.get_string()
	
	name_edit.set_text(regexed_text)

	name_edit.set_caret_column(old_caret_column)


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
	_new_profile_window.open()
	_new_profile_name_edit.grab_focus()


func _on_new_profile_confirmed():
	var profile_name: String = _new_profile_name_edit.text.strip_edges()

	var name_error: String = _validate_profile_name(profile_name)
	if name_error.is_empty() && Progression.has_profile(profile_name):
		name_error = "A profile with this name already exists."

	if !name_error.is_empty():
		Utils.show_popup_message(self, tr("GENERIC_ERROR_TITLE"), name_error)

		return

	_new_profile_window.hide()
	Progression.create_profile(profile_name)


func _on_delete_profile_pressed():
	var popup: ConfirmPopup = ConfirmPopup.ask(self, "Delete the profile \"%s\"?\nAll of its progress is lost." % Progression.get_active_profile_name(),
		func(): Progression.delete_profile(Progression.get_active_profile_name()),
		"Delete profile", "Keep it"
	)
	popup.make_danger()


func _on_reset_profile_pressed():
	var popup: ConfirmPopup = ConfirmPopup.ask(self, "Reset the profile \"%s\"?\nAll of its unlocks and progress are lost." % Progression.get_active_profile_name(),
		func(): Progression.reset_active_profile(),
		"Reset profile", "Keep it"
	)
	popup.make_danger()
