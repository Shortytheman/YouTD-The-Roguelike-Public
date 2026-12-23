class_name MatchConfig


enum Field {
	GAME_MODE,
	DIFFICULTY,
	GAME_LENGTH,
	TEAM_MODE,
	SHARE_FLAGS,
	MAP_INDEX,
	ROGUELIKE_MODE,
	COUNT,
}

# Stores config values for a game match.

# What teammates share in Co-op, as flags in share_flags
const SHARE_TOWERS: int = 1
const SHARE_ITEMS: int = 2
const SHARE_BUILD: int = 4


var _game_mode: GameMode.enm = GameMode.enm.BUILD
var _difficulty: Difficulty.enm = Difficulty.enm.BEGINNER
var _game_length: int = Constants.WAVE_COUNT_FULL
var _team_mode: TeamMode.enm = TeamMode.enm.ONE_PLAYER_PER_TEAM
var _share_flags: int = 0
# Build together: MapLadder map, chosen by the host in the lobby
var _map_index: int = 0
# Boons after boss waves and a merchant, see RoguelikeRun
var _roguelike_mode: bool = true


const KEY_DIFFICULTY: String = "difficulty"
const KEY_GAME_MODE: String = "game_mode"
const KEY_GAME_LENGTH: String = "game_length"
const KEY_TEAM_MODE: String = "team_mode"
const KEY_SHARE_FLAGS: String = "share_flags"
const KEY_ROGUELIKE_MODE: String = "roguelike_mode"


#########################
###     Built-in      ###
#########################

func _init(game_mode: GameMode.enm, difficulty: Difficulty.enm, game_length: int, team_mode: TeamMode.enm, share_flags: int = 0):
	_game_mode = game_mode
	_difficulty = difficulty
	_game_length = game_length
	_team_mode = team_mode
#	NOTE: sharing is between teammates, so only in Co-op
	_share_flags = share_flags if team_mode == TeamMode.enm.TWO_PLAYERS_PER_TEAM else 0


#########################
###       Public      ###
#########################

func get_difficulty() -> Difficulty.enm:
	return _difficulty


func get_game_length() -> int:
	return _game_length


func get_game_mode() -> GameMode.enm:
	return _game_mode


func get_team_mode() -> TeamMode.enm:
	return _team_mode


func get_share_flags() -> int:
	return _share_flags


func get_map_index() -> int:
	return _map_index


func set_map_index(value: int):
	_map_index = clampi(value, 0, MapLadder.get_count() - 1)


func get_roguelike_mode() -> bool:
	return _roguelike_mode


func set_roguelike_mode(value: bool):
	_roguelike_mode = value


func get_display_string_rich() -> String:
	var display_string: String = MatchConfig.convert_configs_to_string(_game_length, _game_mode, _difficulty, _team_mode)

	return display_string


func convert_to_bytes() -> PackedByteArray:
	var dict: Dictionary = {}
	dict[Field.DIFFICULTY] = _difficulty
	dict[Field.GAME_MODE] = _game_mode
	dict[Field.GAME_LENGTH] = _game_length
	dict[Field.TEAM_MODE] = _team_mode
	dict[Field.SHARE_FLAGS] = _share_flags
	dict[Field.MAP_INDEX] = _map_index
	dict[Field.ROGUELIKE_MODE] = _roguelike_mode
	var bytes: PackedByteArray = var_to_bytes(dict)

	return bytes


static func convert_from_bytes(bytes: PackedByteArray) -> MatchConfig:
	var dict: Dictionary = Utils.convert_bytes_to_dict(bytes)

	var dict_is_valid: bool = Utils.check_dict_has_fields(dict, Field.COUNT)
	if !dict_is_valid:
		return null

	var game_mode: GameMode.enm = int(dict[Field.GAME_MODE]) as GameMode.enm
	var difficulty: Difficulty.enm = int(dict[Field.DIFFICULTY]) as Difficulty.enm
	var game_length: int = int(dict[Field.GAME_LENGTH])
	var team_mode: TeamMode.enm = int(dict[Field.TEAM_MODE]) as TeamMode.enm
	var share_flags: int = int(dict[Field.SHARE_FLAGS])
	var match_config: MatchConfig = MatchConfig.new(game_mode, difficulty, game_length, team_mode, share_flags)
	match_config.set_map_index(int(dict[Field.MAP_INDEX]))
	match_config.set_roguelike_mode(bool(dict[Field.ROGUELIKE_MODE]))

	return match_config


func convert_to_dict() -> Dictionary:
	var dict: Dictionary = {}
	var difficulty_string: String = Difficulty.convert_to_string(_difficulty)
	var game_mode_string: String = GameMode.convert_to_string(_game_mode)
	var game_length_string: String = str(_game_length)
	var team_mode_string: String = TeamMode.convert_to_string(_team_mode)
	dict[KEY_DIFFICULTY] = difficulty_string
	dict[KEY_GAME_MODE] = game_mode_string
	dict[KEY_GAME_LENGTH] = game_length_string
	dict[KEY_TEAM_MODE] = team_mode_string
	dict[KEY_SHARE_FLAGS] = str(_share_flags)
	dict[KEY_ROGUELIKE_MODE] = str(_roguelike_mode)

	return dict


static func convert_from_dict(dict: Dictionary) -> MatchConfig:
	var game_mode_string: String = dict.get(KEY_GAME_MODE, "")
	var game_mode: GameMode.enm = GameMode.from_string(game_mode_string)
	var difficulty_string: String = dict.get(KEY_DIFFICULTY, "")
	var difficulty: Difficulty.enm = Difficulty.from_string(difficulty_string)
	var game_length: int = dict.get(KEY_GAME_LENGTH, Constants.WAVE_COUNT_TRIAL) as int
	var team_mode_string: String = dict.get(KEY_TEAM_MODE, "")
	var team_mode: TeamMode.enm = TeamMode.from_string(team_mode_string)
	var share_flags: int = str(dict.get(KEY_SHARE_FLAGS, "0")).to_int()
	var match_config: MatchConfig = MatchConfig.new(game_mode, difficulty, game_length, team_mode, share_flags)
	match_config.set_roguelike_mode(str(dict.get(KEY_ROGUELIKE_MODE, "true")) == "true")

	return match_config


static func convert_configs_to_string(game_length: int, game_mode: GameMode.enm, difficulty: Difficulty.enm, team_mode: TeamMode.enm) -> String:
	var game_length_string: String = _get_game_length_string(game_length)
	var game_mode_string: String = GameMode.convert_to_display_string(game_mode)
	var difficulty_string: String = Difficulty.convert_to_colored_string(difficulty)
	var team_mode_string: String = TeamMode.convert_to_display_string(team_mode)

	var display_string: String = "[color=GOLD]%s[/color], [color=GOLD]%s[/color], %s, %s\n" % [game_length_string, game_mode_string, difficulty_string, team_mode_string]

	return display_string


static func _get_game_length_string(wave_count: int) -> String:
	return MatchConfig.get_game_length_display_string(wave_count)


static func get_game_length_display_string(wave_count: int) -> String:
	if wave_count == Constants.WAVE_COUNT_INFINITE:
		return "Infinite"
	else:
		return "%d waves" % wave_count
