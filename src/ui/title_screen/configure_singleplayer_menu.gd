class_name ConfigureSinglePlayerMenu extends PanelContainer


signal cancel_pressed()
signal start_button_pressed()


@export var _match_config_panel: MatchConfigPanel

var _worker_button: SelectedWorkerButton
var _map_picker: MapPicker


#########################
###     Built-in      ###
#########################

func _ready():
	var cached_difficulty_string: String = Settings.get_setting(Settings.CACHED_GAME_DIFFICULTY)
	var cached_difficulty: Difficulty.enm = Difficulty.from_string(cached_difficulty_string)
	
	var cached_game_mode_string: String = Settings.get_setting(Settings.CACHED_GAME_MODE)
	var cached_game_mode: GameMode.enm = GameMode.from_string(cached_game_mode_string)
	
	var cached_game_length: int = Settings.get_setting(Settings.CACHED_GAME_LENGTH)

	_match_config_panel.set_difficulty(cached_difficulty)
	_match_config_panel.set_game_mode(cached_game_mode)
	_match_config_panel.set_game_length(cached_game_length)
	
	_match_config_panel.hide_team_mode_selector()

#	Two columns: settings and worker on the left, the map
#	on the right
	var vbox: VBoxContainer = _match_config_panel.get_parent()
	var columns: HBoxContainer = HBoxContainer.new()
	columns.add_theme_constant_override("separation", 24)
	vbox.add_child(columns)
	vbox.move_child(columns, _match_config_panel.get_index())
	var left_column: VBoxContainer = VBoxContainer.new()
	left_column.custom_minimum_size = Vector2(560, 0)
	left_column.add_theme_constant_override("separation", 10)
	columns.add_child(left_column)
	columns.add_child(VSeparator.new())

	_match_config_panel.reparent(left_column)
	_worker_button = SelectedWorkerButton.add_to_container(left_column, left_column.get_child_count())

	_map_picker = MapPicker.new()
	columns.add_child(_map_picker)
	_map_picker.set_allow_classic(true)
	_map_picker.set_team_unlocks(Progression.get_unlocked_map_count(), {})
	_map_picker.set_selected(int(Settings.get_setting(Settings.CACHED_MAP_INDEX)))
	Progression.changed.connect(_on_progression_changed)


#########################
###       Public      ###
#########################

func get_difficulty() -> Difficulty.enm:
	return _match_config_panel.get_difficulty()


func get_game_length() -> int:
	return _match_config_panel.get_game_length()


func get_game_mode() -> GameMode.enm:
	return _match_config_panel.get_game_mode()


# -1 for the classic map, otherwise a MapLadder map
func get_map_index() -> int:
	if _map_picker.get_selected() >= Progression.get_unlocked_map_count():
		return -1

	return _map_picker.get_selected()


#########################
###     Callbacks     ###
#########################

# Another profile can have other maps unlocked
func _on_progression_changed():
	_map_picker.set_team_unlocks(Progression.get_unlocked_map_count(), {})
	if _map_picker.get_selected() >= Progression.get_unlocked_map_count():
		_map_picker.set_selected(-1)


# A new run replaces the saved one, so with a save it asks
# for a second click first
func _on_start_button_pressed():
	if SavedRun.exists():
		ConfirmPopup.ask(self, "You have a run to continue. Start a new one and replace it?", func(): start_button_pressed.emit())

		return

	start_button_pressed.emit()


func _on_cancel_button_pressed():
	cancel_pressed.emit()
