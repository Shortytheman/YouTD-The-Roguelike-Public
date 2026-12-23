class_name LanLobbyMenu extends PanelContainer


# Menu for an open LAN lobby, before the game begins. Everything
# about the match is chosen here, on one page: game settings
# and Play together on the left; map, worker and
# players on the right. The host can change the settings, the
# other players see them.


signal start_pressed()
signal back_pressed()
# The host changed a setting, see get_match_config()
signal config_changed()


@export var _player_list: ItemList
@export var _match_config_panel: MatchConfigPanel
@export var _left_column: VBoxContainer
@export var _right_column: VBoxContainer
@export var _host_address_container: HBoxContainer
@export var _host_address_line_edit: LineEdit
@export var _start_button: Button

var _worker_button: SelectedWorkerButton
var _sharing_options: SharingOptions
var _map_picker: MapPicker
var _map_hint: VBoxContainer


#########################
###     Built-in      ###
#########################

func _ready():
	_sharing_options = SharingOptions.new()
	_sharing_options.changed.connect(_on_sharing_changed)
	_left_column.add_child(_sharing_options)

	_map_picker = MapPicker.new()
	_map_picker.map_selected.connect(func(_map_index: int): config_changed.emit())
	_right_column.add_child(_map_picker)
	_right_column.move_child(_map_picker, 0)

	_map_hint = VBoxContainer.new()
	var map_title: Label = Label.new()
	map_title.text = "Map"
	map_title.add_theme_color_override("font_color", Color.GOLD)
	map_title.add_theme_font_size_override("font_size", 28)
	_map_hint.add_child(map_title)
	var map_hint_text: Label = Label.new()
	map_hint_text.text = "The usual map. Turn on Build together to choose one."
	map_hint_text.add_theme_font_size_override("font_size", 22)
	map_hint_text.add_theme_color_override("font_color", Color(0.7, 0.72, 0.78))
	_map_hint.add_child(map_hint_text)
	_right_column.add_child(_map_hint)
	_right_column.move_child(_map_hint, 1)

	_worker_button = SelectedWorkerButton.add_to_container(_right_column, 2)

	_match_config_panel.changed.connect(_on_match_config_panel_changed)

	set_editable(false)


#########################
###       Public      ###
#########################

func set_player_list(player_list: Array[String]):
	_player_list.clear()

	for player in player_list:
		_player_list.add_item(player)

	for i in range(0, _player_list.item_count):
		_player_list.set_item_selectable(i, false)


# Shows the match config chosen by the host
func display_match_config(match_config: MatchConfig):
	_match_config_panel.set_difficulty(match_config.get_difficulty())
	_match_config_panel.set_game_mode(match_config.get_game_mode())
	_match_config_panel.set_game_length(match_config.get_game_length())
	_match_config_panel.set_team_mode(match_config.get_team_mode())
	_sharing_options.set_flags(match_config.get_share_flags())
	_map_picker.set_selected(match_config.get_map_index())
	_update_availability()


# The match config as chosen in this menu, by the host
func get_match_config() -> MatchConfig:
	var config: MatchConfig = MatchConfig.new(_match_config_panel.get_game_mode(), _match_config_panel.get_difficulty(), _match_config_panel.get_game_length(), _match_config_panel.get_team_mode(), _sharing_options.get_flags())
	config.set_map_index(_map_picker.get_selected())

	return config


# Only the host changes the settings
func set_editable(value: bool):
	_match_config_panel.set_disabled(!value)
	_sharing_options.set_editable(value)
	_map_picker.set_editable(value)


func set_host_address(value: String):
	_host_address_line_edit.text = value


func set_host_address_visible(value: bool):
	_host_address_container.visible = value


func set_start_button_visible(value: bool):
	_start_button.visible = value


func set_team_map_unlocks(team_count: int, missing_names: Dictionary):
	_map_picker.set_team_unlocks(team_count, missing_names)


#########################
###      Private      ###
#########################

func _update_availability():
	var is_coop: bool = _match_config_panel.get_team_mode() == TeamMode.enm.TWO_PLAYERS_PER_TEAM
	_sharing_options.set_available(is_coop)
	var build_together: bool = (_sharing_options.get_flags() & MatchConfig.SHARE_BUILD) != 0
	_map_picker.visible = build_together
	_map_hint.visible = !build_together


#########################
###     Callbacks     ###
#########################

func _on_match_config_panel_changed():
	_update_availability()
	config_changed.emit()


func _on_sharing_changed():
	_update_availability()
	config_changed.emit()


func _on_back_button_pressed():
	back_pressed.emit()


func _on_start_button_pressed():
	start_pressed.emit()
