extends Node


# NOTE: singleplayer is also treated as ENET type so there's
# no "NONE" connection
enum ConnectionType {
	ENET,
}


# NOTE: these settings are selected during game start. If
# they are accessed before that point, you will get these
# placeholders.
var _player_mode: PlayerMode.enm = PlayerMode.enm.SINGLEPLAYER
var _wave_count: int = 0
var _game_mode: GameMode.enm = GameMode.enm.BUILD
var _difficulty: Difficulty.enm = Difficulty.enm.EASY
var _team_mode: TeamMode.enm = TeamMode.enm.ONE_PLAYER_PER_TEAM
# Which things teammates share, MatchConfig.SHARE_* flags
var _share_flags: int = 0
# Which MapLadder map is played: in Build together, or chosen in
# singleplayer. -1 in singleplayer is the classic map.
var _map_index: int = -1
# Boons after boss waves and a merchant, see RoguelikeRun
var _roguelike_mode: bool = true
var _origin_seed: int = 0
# A saved run to continue in the next game scene, see SavedRun.
# Empty for a new run.
var _saved_run_to_continue: Dictionary = {}
# The Tutorial button's guided run, see TutorialGuide
var _tutorial_mode: bool = false
# NOTE: authoritative, host-provided list of peer id's for the
# current game. Used instead of multiplayer.get_peers() when
# setting up players
const OLD_PROJECT_NAME: String = "YouTD 2"
const MIGRATED_SAVE_FILES: Array[String] = ["settings.save", "progression.json"]
# The real save files are copied to <name>.backup1 (newest) to
# .backupN every time the game is started normally
const BACKED_UP_SAVE_FILES: Array[String] = ["settings.save", "progression.json"]
const SAVE_BACKUP_COUNT: int = 3

var _game_peer_id_list: Array = []
var _update_ticks_per_physics_tick: int = 1
var _connection_type: ConnectionType = ConnectionType.ENET
var _enet_peer_id_to_player_name: Dictionary = {}
# Map of {peer_id -> Array of unlocked unique tower family
# ids}. Provided by host at game start so that all clients
# filter towers the same way for each player.
var _peer_id_to_unlocked_unique_families: Dictionary = {}
var _title_screen_notification_list: Array[String] = []
var _map: Map = null


# NOTE: you must use random functions via one of the
# RandomNumberGenerator instances below. This is to prevent
# desyncs.
# 
# synced_rng => for deterministic code, which is executed in
# the same way on all multiplayer clients. Examples: picking
# a random damage value, picking a random item.
# 
# local_rng => for non-deterministic code, which is executed
# in a way which is particular to local client. Example:
# random offset for floating text which is visible only to
# local player.
# 
# NOTE: need to use RandomNumberGenerator instead of global
# random functions because it's impossible to keep global
# rng pure. This is because some Godot engine components
# (CPUParticles2D) use global rng and corrupt it.
var synced_rng: RandomNumberGenerator = RandomNumberGenerator.new()
var local_rng: RandomNumberGenerator = RandomNumberGenerator.new()


# NOTE: current variables don't need to be reset. If you add
# some variable which needs to be reset, reset it here.
func reset():
	pass


func get_player_mode() -> PlayerMode.enm:
	return _player_mode


func get_wave_count() -> int:
	return _wave_count


func get_game_mode() -> GameMode.enm:
	return _game_mode


func get_difficulty() -> Difficulty.enm:
	return _difficulty


func get_team_mode() -> TeamMode.enm:
	return _team_mode


func get_map_index() -> int:
	return _map_index


# A MapLadder map instead of the classic maps: Build together in
# LAN, or a map chosen in singleplayer
func uses_ladder_map() -> bool:
	if is_shared(MatchConfig.SHARE_BUILD):
		return true

	return _player_mode == PlayerMode.enm.SINGLEPLAYER && _map_index >= 0


func get_roguelike_mode() -> bool:
	return _roguelike_mode


func is_tutorial() -> bool:
	return _tutorial_mode


# True if teammates share this (MatchConfig.SHARE_TOWERS, ...)
func is_shared(flag: int) -> bool:
	return (_share_flags & flag) != 0


# True if the two players are different players on the same
# team and teammates share this
func can_share_with(player: Player, other: Player, flag: int) -> bool:
	if player == null || other == null || player == other || !is_shared(flag):
		return false

	return player.get_team() == other.get_team()


func get_origin_seed() -> int:
	return _origin_seed


func get_game_peer_id_list() -> Array:
	return _game_peer_id_list


func game_mode_is_random() -> bool:
	return Globals.get_game_mode() == GameMode.enm.RANDOM_WITH_UPGRADES || Globals.get_game_mode() == GameMode.enm.TOTALLY_RANDOM


func game_mode_allows_transform() -> bool:
	return Globals.get_game_mode() != GameMode.enm.BUILD || Config.allow_transform_in_build_mode()


func game_is_neverending() -> bool:
	return _wave_count == Constants.WAVE_COUNT_INFINITE


func get_update_ticks_per_physics_tick() -> int:
	return _update_ticks_per_physics_tick


func set_update_ticks_per_physics_tick(value: int):
	_update_ticks_per_physics_tick = value


func get_connect_type() -> ConnectionType:
	return _connection_type


func get_player_name_from_peer_id(peer_id: int):
	var player_name: String = _enet_peer_id_to_player_name.get(peer_id, "")

	return player_name


func get_map() -> Map:
	return _map


func add_title_screen_notification(text: String):
	_title_screen_notification_list.append(text)


func get_title_screen_notification_list() -> Array[String]:
	return _title_screen_notification_list


func clear_title_screen_notification_list():
	_title_screen_notification_list.clear()


# NOTE: if a peer's unlocks are missing (for example, online
# matches), fall back to starter towers so that all clients
# still agree on the result.
func get_unlocked_unique_families_for_peer(peer_id: int) -> Array:
	if _peer_id_to_unlocked_unique_families.has(peer_id):
		return _peer_id_to_unlocked_unique_families[peer_id]
	else:
		return Progression.STARTER_UNIQUE_FAMILIES.duplicate()


# Returns true when the game was not started the normal way,
# by a player: by an automated test (see lan_smoke_test.gd),
# with another scene than the title screen, or with a tool
# script. Such runs use separate save files, so that they can
# never change the player's real profile.
# NOTE: a test scene that reset the profile was once run
# directly (godot --path . res://some_check.tscn) and wiped the
# real profile, that's why every way of starting the game other
# than the normal one counts.
func is_test_run() -> bool:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--lan-test"):
			return true

	for arg in OS.get_cmdline_args():
		var is_scene_or_script: bool = arg.begins_with("res://") || arg.ends_with(".tscn") || arg.ends_with(".scn") || arg.ends_with(".gd")
		var is_tool_run: bool = arg in ["--script", "-s", "--import", "--editor", "-e", "--check-only", "--doctool", "--headless", "--quit", "-q"] || arg.begins_with("--export") || arg.begins_with("--quit-after")
		if is_scene_or_script || is_tool_run:
			return true

	return false


# NOTE: Globals is the first autoload, so this runs before
# Settings and Progression load their save files
func _enter_tree():
	_migrate_save_files_from_old_name()
	if !is_test_run():
		_back_up_save_files()


# Keeps copies of the real save files from the last few starts,
# so a lost or broken profile can be restored by copying a
# backup over the save file
func _back_up_save_files():
	var dir: String = OS.get_user_data_dir()
	for file_name in BACKED_UP_SAVE_FILES:
		var path: String = dir.path_join(file_name)
		if !FileAccess.file_exists(path):
			continue

		for i in range(SAVE_BACKUP_COUNT, 1, -1):
			var older: String = "%s.backup%d" % [path, i - 1]
			if FileAccess.file_exists(older):
				DirAccess.copy_absolute(older, "%s.backup%d" % [path, i])
		DirAccess.copy_absolute(path, path + ".backup1")


# The project was renamed from "YouTD 2" to "YouTD - The
# Roguelike". Godot names the save folder after the project,
# so copy save files from the old folder on first start.
# Files are copied, not moved, so the old folder stays as a
# backup.
func _migrate_save_files_from_old_name():
	var new_dir: String = OS.get_user_data_dir()
	var old_dir: String = new_dir.get_base_dir().path_join(OLD_PROJECT_NAME)

	if new_dir == old_dir || !DirAccess.dir_exists_absolute(old_dir):
		return

	for file_name in MIGRATED_SAVE_FILES:
		var old_path: String = old_dir.path_join(file_name)
		var new_path: String = new_dir.path_join(file_name)

		if FileAccess.file_exists(new_path) || !FileAccess.file_exists(old_path):
			continue

		var copy_result: Error = DirAccess.copy_absolute(old_path, new_path)
		if copy_result == OK:
			print("Copied save file from old project folder: %s" % file_name)
		else:
			push_error("Failed to copy save file %s: %s" % [file_name, error_string(copy_result)])
