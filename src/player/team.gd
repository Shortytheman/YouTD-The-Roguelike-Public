class_name Team extends Node

# Represents the player's team. In singleplayer, the player
# simply has a team. In multiplayer it can be 1-2 players
# per team.


signal started_first_wave()
signal game_lose()
signal game_win()
signal level_changed()


const PORTAL_DAMAGE_SFX_COOLDOWN: float = 0.5
const START_WAVE_ACTION_COOLDOWN: float = 2.0


var _id: int = -1
var _lives: float = 100
var _level: int = 1
var _player_list: Array[Player] = []
var _finished_the_game: bool = false
var _player_defined_autospawn_time: float = -1
# Rewards from infinite mode milestones in this run, see
# _grant_roguelike_rewards()
var _endless_summaries: Array[Dictionary] = []
var _allow_shared_build_space: bool = false
# Lives lost per wave level and what got through, for the run
# end stats: level -> {"lives": float, "creeps": {size name: count}}
var _leaks: Dictionary = {}
# A continued run starts after this level, see restore_level()
var _finished_base_level: int = 0

@export var _next_wave_timer: ManualTimer
@export var _portal_damage_sound_cooldown_timer: Timer
@export var _start_wave_action_cooldown_timer: ManualTimer


#########################
###       Public      ###
#########################

func get_players() -> Array[Player]:
	return _player_list


func get_wave_is_in_progress() -> bool:
	var wave_is_in_progress: bool = false

	for player in _player_list:
		if player.wave_is_in_progress():
			wave_is_in_progress = true

			break

	return wave_is_in_progress


func finished_the_game() -> bool:
	return _finished_the_game


func get_next_wave_timer() -> ManualTimer:
	return _next_wave_timer


func start_first_wave():
	_start_wave()
	started_first_wave.emit()


func start_next_wave():
	var reached_last_wave: bool = _level == Globals.get_wave_count()
	var game_is_neverending: bool = Globals.game_is_neverending()

	if reached_last_wave && !game_is_neverending:
		return

	_level += 1
	level_changed.emit()
	_start_wave()


func add_player(player: Player):
	player._team = self
	_player_list.append(player)
	player.wave_spawned.connect(_on_player_wave_spawned)
	player.wave_finished.connect(_on_player_wave_finished)

func remove_player(player: Player):
	var found_player_index = -1
	for i in _player_list.size():
		if _player_list[i].get_id() == player.get_id():
			found_player_index = i

	if (found_player_index != -1):
		_player_list.remove_at(found_player_index)

func get_id() -> int:
	return _id


# NOTE: Team.getLivesPercent() in JASS
func get_lives_percent() -> float:
	return _lives


func get_lives_string() -> String:
	var lives_string: String = Utils.format_percent(floori(_lives) / 100.0, 2)

	return lives_string


# A creep of this wave reached the portal, see
# Creep._deal_damage_to_portal()
func record_leak(level: int, lives_lost: float, creep_size_name: String):
	var leak: Dictionary = _leaks.get(level, {"lives": 0.0, "creeps": {}})
	leak["lives"] += lives_lost
	leak["creeps"][creep_size_name] = leak["creeps"].get(creep_size_name, 0) + 1
	_leaks[level] = leak


func get_leaks() -> Dictionary:
	return _leaks


# The highest wave level such that it and all waves before it
# are finished. A saved run continues after it, see SavedRun.
func get_last_finished_level() -> int:
	var level: int = _finished_base_level
	while level < _level:
		var all_finished: bool = true
		for player in _player_list:
			if !player.wave_is_finished(level + 1):
				all_finished = false
		if !all_finished:
			break
		level += 1

	return level


# A continued run: the waves up to level count as finished and
# the next wave to start is level + 1
func restore_level(level: int):
	_finished_base_level = level
	_level = level + 1
	level_changed.emit()


func modify_lives(amount: float):
	var lives_before: float = _lives
	_lives = max(0.0, _lives + amount)
	if _lives < lives_before && is_local():
		EventBus.local_team_lost_lives.emit(lives_before - _lives)

	if Config.unlimited_portal_lives() && _lives == 0:
		_lives = 1

	var out_of_lives: bool = _lives <= 0

	if out_of_lives && !_finished_the_game:
		_do_game_lose()


# Current level is the level of the last started wave.
# Starts at 0 and becomes 1 when the first wave starts.
# NOTE: Team.getLevel() in JASS
func get_level() -> int:
	return _level


func is_local() -> bool:
	var local_player: Player = PlayerManager.get_local_player()
	var contains_local_player: bool = _player_list.has(local_player)

	return contains_local_player


func set_waves_paused(paused: bool):
	_next_wave_timer.set_paused(paused)


func set_autospawn_time(time: float):
	_player_defined_autospawn_time = time

#	Takes effect right away, also between waves. While a wave
#	is waiting or spawning (also wave 1 before the game starts),
#	the timer starts once it has spawned, see
#	_on_player_wave_spawned().
	if _finished_the_game:
		return

	var autospawn_time_list: Array[float] = _get_autospawn_time_list(_level)
	if autospawn_time_list.is_empty():
		_next_wave_timer.stop()
	elif !get_wave_is_in_progress():
		_start_timer_before_next_wave(autospawn_time_list.min())


func get_autospawn_time() -> float:
	return _player_defined_autospawn_time


func play_portal_damage_sfx():
	var portal_damage_sfx_on_cooldown: bool = !_portal_damage_sound_cooldown_timer.is_stopped()
	
	if portal_damage_sfx_on_cooldown:
		return
	
	SFX.play_sfx_for_team(self, SfxPaths.HUMAN_DEATH_EXPLODE)

	_portal_damage_sound_cooldown_timer.start(PORTAL_DAMAGE_SFX_COOLDOWN)


# Called once per game on the local client, when the game is
# won, lost or when the player quits.
# NOTE: the original game converted score to experience
# here. Experience and player levels are not used in the
# roguelike, progression comes from wins instead.
func finish_local_run():
	var local_player: Player = PlayerManager.get_local_player()

#	NOTE: this f-n is called once per game when the game
#	ends or when player quits, so it's also where infinite
#	runs are recorded for the scoreboard
	if Globals.game_is_neverending():
		_record_infinite_run(local_player)


# NOTE: only called on the client of the local player.
# Rewards are unlocked in the local profile and use
# local_rng, so they don't affect the synced game state.
# endless_wave: an infinite mode milestone, see
# RoguelikeRewards.get_endless_reward(). Those don't end the run,
# their unlocks are announced and shown when the run is over.
func _grant_roguelike_rewards(endless_wave: int = 0):
	var local_player: Player = PlayerManager.get_local_player()
	var wave_count: int = Globals.get_wave_count()
	var main_element: int = RoguelikeRewards.determine_main_element(local_player)
	var reward_override: Dictionary = RoguelikeRewards.get_endless_reward(endless_wave) if endless_wave > 0 else {}

	var builder_id: int = local_player.get_builder().get_id()
#	The first endless milestone counts as a win
	if endless_wave == 0 || endless_wave == RoguelikeRewards.ENDLESS_FIRST_MILESTONE:
		Progression.add_win(wave_count, Globals.get_difficulty(), builder_id)
	var summary: Dictionary = RoguelikeRewards.grant_for_win(wave_count, main_element, Globals.local_rng, builder_id, reward_override)
	if endless_wave > 0:
		summary["endless_wave"] = endless_wave
#	Ladder maps: winning a map's challenge unlocks the next
	var map_index: int = Globals.get_map_index()
	if Globals.uses_ladder_map() && MapLadder.is_challenge_met(map_index, wave_count, Globals.get_difficulty()):
		if Progression.unlock_map_after(map_index):
			summary["new_map"] = map_index + 1
#	One unique hybrid: of the two highest elements, both 10+
	var element_levels: Dictionary = {}
	for element in Element.get_list():
		element_levels[element] = local_player.get_element_level(element)
	var new_hybrids: Array[int] = []
	var hybrid_family: int = HybridTowers.get_family_to_unlock(element_levels, Progression.get_unlocked_unique_families())
	if hybrid_family != -1:
		Progression.unlock_family(hybrid_family)
		new_hybrids.append(hybrid_family)
	summary["hybrids"] = new_hybrids
	var summary_text: String = RoguelikeRewards.summary_to_text(summary)

	Globals.add_title_screen_notification(summary_text)
#	The title screen keeps showing the last unlocks until
#	something new is unlocked
	if RoguelikeRewards.summary_has_unlocks(summary):
		Progression.set_last_unlocks_text(summary_text)

	if endless_wave > 0:
		_endless_summaries.append(summary)
		Messages.add_normal(local_player, summary_text)
	else:
		EventBus.roguelike_rewards_granted.emit(summary)


func _record_infinite_run(local_player: Player):
	var builder_id: int = local_player.get_builder().get_id()
	var record: Dictionary = {
		"wave": get_level(),
		"score": floori(local_player.get_score()),
		"difficulty": Difficulty.convert_to_string(Globals.get_difficulty()),
		"game_mode": GameMode.convert_to_string(Globals.get_game_mode()),
		"builder": BuilderProperties.get_display_name(builder_id),
		"player_count": PlayerManager.get_player_list().size(),
		"date": Time.get_date_string_from_system(),
	}
	Progression.add_infinite_record(record)

	var message: String = "Infinite run recorded: reached wave [color=GOLD]%d[/color]." % get_level()
	Messages.add_normal(local_player, message)
	Globals.add_title_screen_notification(message)


func get_start_wave_action_is_on_cooldown() -> bool:
	var is_on_cooldown: bool = !_start_wave_action_cooldown_timer.is_stopped()
	
	return is_on_cooldown


func enable_allow_shared_build_space():
	_allow_shared_build_space = true


func get_allow_shared_build_space() -> bool:
	return _allow_shared_build_space


#########################
###      Private      ###
#########################

func _start_wave():
	_next_wave_timer.stop()
	
	for player in _player_list:
		player.start_wave(_level)
	
	var has_boss: bool = !_player_list.is_empty() && _player_list[0].wave_has_boss(_level)
	SFX.play_sfx_for_team(self, SfxPaths.BOSS_WAVE if has_boss else SfxPaths.START_WAVE)

# 	NOTE: "start wave action cooldown" is a cooldown for
# 	player manually starting next wave by clicking on the
# 	button. Need this cooldown for cases where it's possible
# 	for player to accidentally spawn two waves in a row. For
# 	example, if there are two boss waves back to back and
# 	player double clicks. Or if natural timer times out at
# 	the same time as player clicks on the button.
	_start_wave_action_cooldown_timer.start(START_WAVE_ACTION_COOLDOWN)


func _do_game_win():
	var game_is_neverending: bool = Globals.game_is_neverending()
	
	if !game_is_neverending:
		_finished_the_game = true
	
	var game_win_message: String
	if game_is_neverending:
		game_win_message = tr("MESSAGE_GAME_WIN_NEVERENDING")
	else:
		game_win_message = tr("MESSAGE_GAME_WIN_NORMAL")

	for player in _player_list:
		Messages.add_normal(PlayerManager.get_local_player(), game_win_message)

	if is_local():
		finish_local_run()
		_grant_roguelike_rewards()

	game_win.emit()

	var COLOR_LIST: Array[Color] = [Color.WHITE, Color.FOREST_GREEN, Color.CYAN, Color.VIOLET, Color.GOLD, Color.PINK, Color.ORANGE]

	for i in range(10):
		var effect_count: int = 100 + i * 20
		effect_count = ceili(Globals.synced_rng.randf_range(0.5, 1.0) * effect_count)

		for j in range(effect_count):
			var x: float = Globals.synced_rng.randf_range(-4000, 4000)
			var y: float = Globals.synced_rng.randf_range(-4000, 4000)
			var scale: float = Globals.synced_rng.randf_range(1.0, 2.0)
			var speed: float = Globals.synced_rng.randf_range(0.7, 1.0)
			var color: Color = Utils.pick_random(Globals.synced_rng, COLOR_LIST)

			var effect: int = Effect.create_simple("res://src/effects/placeholder.tscn", Vector2(x, y))
			Effect.set_scale(effect, scale)
			Effect.set_color(effect, color)
			Effect.set_animation_speed(effect, speed)

		await Utils.create_manual_timer(0.5, self).timeout


func _do_game_lose():
#	Phoenix boon: the team comes back once per Phoenix
	for player in _player_list:
		var phoenix_lives: float = player.get_roguelike().use_phoenix()
		if phoenix_lives > 0:
			_lives = phoenix_lives
			for each_player in _player_list:
				Messages.add_normal(each_player, "[color=ORANGE]Phoenix! %s's team rises from the ashes.[/color]" % player.get_player_name())

			return

	_finished_the_game = true

#	Delete all creeps for this team
	var creep_list: Array[Creep] = Utils.get_creep_list()
	for creep in creep_list:
		var player_match: bool = _player_list.has(creep.get_player())

		if player_match:
			creep.remove_from_game()

	_next_wave_timer.stop()

	for player in _player_list:
		Messages.add_normal(player, tr("MESSAGE_GAME_LOSE"))

	if is_local():
		finish_local_run()
		var defeat_info: Dictionary = RoguelikeRewards.get_defeat_info(PlayerManager.get_local_player())
		EventBus.local_run_lost.emit(defeat_info)

	game_lose.emit()

	for player in _player_list:
		player.emit_game_lose_signal()


# This function starts the timer only if it's not already
# running or if new duration is shorter
# 
# NOTE: it's possible for timer to already be running if the
# difficulty is extreme and the timer has been started
# automatically. In such cases, start timer only if new
# timer is shorter.
func _start_timer_before_next_wave(duration: float):
	var timer_already_running: bool = !_next_wave_timer.is_stopped()
	var new_duration_is_shorter: bool = duration < _next_wave_timer.get_time_left()
	var need_to_start_timer: bool = !timer_already_running || new_duration_is_shorter

	if need_to_start_timer:
		_next_wave_timer.start(duration)


# On extreme difficulty, there's built-in autospawn. This
# f-n calculates the autospawn time.
# Sample values:
# lvl 1 = 25s
# lvl 30 = 40s
# lvl 100 = 40s
# lvl 120 = 40s
# lvl 240 = 34s
# Goes up, stays at 40s, then goes down
func _get_extreme_autospawn_time(level: int) -> float:
	var time: float = min(25 + 0.5 * level, 40) + 6 - max(0.05 * level, 6)
#	NOTE: prevent negative value
	time = max(time, 1)

	return time


# Autospawn times from all sources (player setting, extreme
# difficulty, bonus waves) after the wave of this level
func _get_autospawn_time_list(level: int) -> Array[float]:
	var autospawn_time_list: Array[float] = []
	if _player_defined_autospawn_time > 0:
		autospawn_time_list.append(_player_defined_autospawn_time)
	if Globals.get_difficulty() == Difficulty.enm.EXTREME:
		autospawn_time_list.append(_get_extreme_autospawn_time(level))
	if Globals.game_is_neverending() && Utils.wave_is_bonus(level):
		autospawn_time_list.append(_get_bonus_wave_autospawn_time(level))

	return autospawn_time_list


func _get_bonus_wave_autospawn_time(level: int) -> float:
	const START_TIME: float = 20.0
	const MIN_TIME: float = 1.0
	const REDUCTION_PER_LEVEL: float = 0.1

	var autospawn_time: float = START_TIME - max(0, level - Constants.INFINITE_RAMP_START_LEVEL) * REDUCTION_PER_LEVEL
	autospawn_time = max(autospawn_time, MIN_TIME)

	return autospawn_time


#########################
###     Callbacks     ###
#########################

func _on_next_wave_timer_timeout():
	start_next_wave()


func _on_player_wave_spawned(level: int):
	var wave_is_in_progress: bool = get_wave_is_in_progress()
	if wave_is_in_progress:
		return

#	NOTE: pick shortest autospawn time out of all possible
#	sources
	var autospawn_time_list: Array[float] = _get_autospawn_time_list(level)
	if !autospawn_time_list.is_empty():
		var autospawn_time: float = autospawn_time_list.min()
		_start_timer_before_next_wave(autospawn_time)


func _on_player_wave_finished(level: int):
	if _finished_the_game:
		return

	var all_players_finished: bool = true
	for player in _player_list:
		if !player.wave_is_finished(level):
			all_players_finished = false

	var player_finished_last_level: bool = level == Utils.get_max_level()
	var team_achieved_victory: bool = player_finished_last_level && all_players_finished

	if team_achieved_victory:
		_do_game_win()

	var current_level: int = get_level()
	var finished_current_level: bool = level == current_level
	var game_is_neverending: bool = Globals.game_is_neverending()
	var need_to_start_next_wave_timer: bool = !player_finished_last_level || game_is_neverending
	var can_start_next_wave_timer: bool = all_players_finished

#	NOTE: need to check that *current* level was finished
#	because waves can be finished out of order if they are
#	force spawned by player. If player finished not-current
#	level, then we shouldn't start next wave timer.
	if finished_current_level && need_to_start_next_wave_timer && can_start_next_wave_timer:
		_start_timer_before_next_wave(Constants.TIME_BETWEEN_WAVES)

#	Infinite mode milestones give unlocks, to the local player.
#	NOTE: not only when it is the current wave, bonus waves come
#	on their own and often overlap.
	var granted_already: bool = _endless_summaries.any(func(summary: Dictionary) -> bool: return summary["endless_wave"] == level)
	var is_endless_milestone: bool = game_is_neverending && !RoguelikeRewards.get_endless_reward(level).is_empty() && !granted_already
	if is_endless_milestone && all_players_finished && is_local():
		_grant_roguelike_rewards(level)

#########################
###       Static      ###
#########################

static func make(id: int) -> Team:
	var team: Team = Preloads.team_scene.instantiate()
	team._id = id

	return team


func get_endless_summaries() -> Array[Dictionary]:
	return _endless_summaries
