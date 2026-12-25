class_name ConfigureSinglePlayerMenu extends PanelContainer


signal cancel_pressed()
signal start_button_pressed()

const WINDOW_SIZE: Vector2 = Vector2(1400, 800)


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
	var frame: MenuFrame = MenuFrame.create(self, "New run", WINDOW_SIZE)
	var columns: HBoxContainer = HBoxContainer.new()
	columns.add_theme_constant_override("separation", 48)
	frame.body.add_child(columns)
	var left_column: VBoxContainer = VBoxContainer.new()
	left_column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_column.add_theme_constant_override("separation", 16)
	columns.add_child(left_column)
	left_column.add_child(MenuFrame.make_heading_row("Settings"))
	_match_config_panel.reparent(left_column, false)
	var gap: Control = Control.new()
	gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left_column.add_child(gap)
	left_column.add_child(MenuFrame.make_heading_row("Worker"))
	_worker_button = SelectedWorkerButton.add_to_container(left_column, left_column.get_child_count())

	_map_picker = MapPicker.new()
	_map_picker.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	columns.add_child(_map_picker)

	frame.add_back(_on_cancel_button_pressed)
	frame.add_main("Start", _on_start_button_pressed)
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
		var popup: ConfirmPopup = ConfirmPopup.ask(self, "You have a saved run.\nA new run replaces it.", func(): start_button_pressed.emit(), "Start new run", "Keep my run")
		popup.make_danger()

		return

	start_button_pressed.emit()


func _on_cancel_button_pressed():
	cancel_pressed.emit()
