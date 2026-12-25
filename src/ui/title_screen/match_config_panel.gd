class_name MatchConfigPanel extends GridContainer


signal team_mode_changed()
# Any setting was changed by the player
signal changed()


# NOTE: game length options are filled in _ready() with the
# game lengths which are unlocked in roguelike progression
var _combo_index_to_game_length: Dictionary = {}
# Infinite runs are always on this difficulty, see
# _update_difficulty_lock()
const INFINITE_DIFFICULTY: Difficulty.enm = Difficulty.enm.MEDIUM
var _is_disabled: bool = false
# The difficulty picked before choosing Infinite, given back
# when another length is chosen
var _unlocked_difficulty: int = -1

@export var _difficulty_combo: OptionButton
@export var _game_length_combo: OptionButton
@export var _game_mode_combo: OptionButton
@export var _team_mode_label: Label
@export var _team_mode_combo: OptionButton


const ROW_HEIGHT: float = 56
const COMBO_WIDTH: float = 420


func _ready():
	_style_rows()
	_update_game_length_options()
	_team_mode_combo.item_selected.connect(func(_index: int): team_mode_changed.emit())
	for combo in [_difficulty_combo, _game_length_combo, _game_mode_combo, _team_mode_combo]:
		combo.item_selected.connect(func(_index: int): changed.emit())
	_game_length_combo.item_selected.connect(func(_index: int): _update_difficulty_lock())
	Progression.changed.connect(_update_game_length_options)
	_update_difficulty_lock()


# Names in a quiet color on the left, equally wide dropdowns on
# the right
func _style_rows():
	add_theme_constant_override("h_separation", 24)
	add_theme_constant_override("v_separation", 12)
	for child in get_children():
		if child is OptionButton:
			child.custom_minimum_size = Vector2(COMBO_WIDTH, ROW_HEIGHT)
		elif child is Label:
			child.text = tr(child.text).trim_suffix(":")
			child.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			child.add_theme_font_size_override("font_size", MenuFrame.FONT_BODY)
			child.add_theme_color_override("font_color", MenuFrame.COLOR_MUTED)


func _update_game_length_options():
	var previous_game_length: int = Constants.WAVE_COUNT_TRIAL
	if !_combo_index_to_game_length.is_empty():
		previous_game_length = get_game_length()

	_game_length_combo.clear()
	_combo_index_to_game_length.clear()

	var unlocked_list: Array[int] = Progression.get_unlocked_wave_counts()
	for i in range(0, unlocked_list.size()):
		var game_length: int = unlocked_list[i]
		_game_length_combo.add_item(MatchConfig.get_game_length_display_string(game_length), i)
		_combo_index_to_game_length[i] = game_length
		if game_length == Constants.WAVE_COUNT_INFINITE:
			_game_length_combo.set_item_tooltip(i, "Infinite milestones give unlocks:\n" + RoguelikeRewards.get_endless_overview(6))

	set_game_length(previous_game_length)


func hide_team_mode_selector():
	_team_mode_label.hide()
	_team_mode_combo.hide()


func set_difficulty(difficulty: Difficulty.enm):
#	While Infinite is selected the shown difficulty stays locked,
#	this one comes back when another length is chosen
	if _unlocked_difficulty != -1:
		_unlocked_difficulty = difficulty

		return

	_difficulty_combo.select(difficulty)


func set_game_mode(game_mode: GameMode.enm):
	_game_mode_combo.select(game_mode)


func set_team_mode(team_mode: TeamMode.enm):
	_team_mode_combo.select(team_mode)


func set_game_length(game_length: int):
	var combo_index = _combo_index_to_game_length.find_key(game_length)

#	NOTE: in the LAN lobby players see the length the host
#	chose, even if they haven't unlocked it themselves
	if combo_index == null && _game_length_combo.disabled:
		combo_index = _combo_index_to_game_length.size()
		_game_length_combo.add_item(MatchConfig.get_game_length_display_string(game_length), combo_index)
		_combo_index_to_game_length[combo_index] = game_length

#	NOTE: game length may not be unlocked, for example after
#	switching profiles. Fall back to first option.
	if combo_index == null:
		combo_index = 0

	_game_length_combo.select(combo_index)
	_update_difficulty_lock()


func set_disabled(value: bool):
	_is_disabled = value
	_difficulty_combo.disabled = value
	_game_length_combo.disabled = value
	_game_mode_combo.disabled = value
	_team_mode_combo.disabled = value
#	Drops a locked length added while it was disabled
	_update_game_length_options()
	_update_difficulty_lock()


func get_difficulty() -> Difficulty.enm:
	if get_game_length() == Constants.WAVE_COUNT_INFINITE:
		return INFINITE_DIFFICULTY

	var selected_index: int = _difficulty_combo.get_selected()
	var difficulty: Difficulty.enm = selected_index as Difficulty.enm
	
	return difficulty


func get_game_length() -> int:
	var selected_index: int = _game_length_combo.get_selected()
	var game_length: int = _combo_index_to_game_length.get(selected_index, Constants.WAVE_COUNT_TRIAL)
	
	return game_length


func get_game_mode() -> GameMode.enm:
	var selected_index: int = _game_mode_combo.get_selected()
	var game_mode: GameMode.enm = selected_index as GameMode.enm
	
	return game_mode


func get_team_mode() -> TeamMode.enm:
	var selected_index: int = _team_mode_combo.get_selected()
	var team_mode: TeamMode.enm = selected_index as TeamMode.enm
	
	return team_mode


func get_match_config() -> MatchConfig:
	var game_mode: GameMode.enm = get_game_mode()
	var difficulty: Difficulty.enm = get_difficulty()
	var game_length: int = get_game_length()
	var team_mode: TeamMode.enm = get_team_mode()
	var match_config: MatchConfig = MatchConfig.new(game_mode, difficulty, game_length, team_mode)
	
	return match_config


# The infinite mode is always on INFINITE_DIFFICULTY: the
# difficulty can't be chosen while it is selected
func _update_difficulty_lock():
	var is_infinite: bool = !_combo_index_to_game_length.is_empty() && get_game_length() == Constants.WAVE_COUNT_INFINITE
	if is_infinite:
		if _unlocked_difficulty == -1:
			_unlocked_difficulty = _difficulty_combo.get_selected()
		_difficulty_combo.select(INFINITE_DIFFICULTY)
		_difficulty_combo.disabled = true
		_difficulty_combo.tooltip_text = "Infinite runs are always on %s difficulty." % Difficulty.convert_to_string(INFINITE_DIFFICULTY).capitalize()
	else:
		if _unlocked_difficulty != -1:
			_difficulty_combo.select(_unlocked_difficulty)
			_unlocked_difficulty = -1
		_difficulty_combo.disabled = _is_disabled
		_difficulty_combo.tooltip_text = ""
