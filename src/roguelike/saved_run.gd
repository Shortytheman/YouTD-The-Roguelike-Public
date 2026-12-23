class_name SavedRun extends RefCounted


# Save run / Continue run, for single player.
#
# The save is simple: the match settings and seed, the worker,
# the wave the run got to, lives, gold, tomes, elements, the
# towers (where they stand, their level, items, oils and
# ascensions), the stashes, and the roguelike boons. Creeps are
# not saved: the run continues before the first wave that wasn't
# finished, so a wave in progress starts again.
#
# There is one save, for the profile that made it. It is
# deleted when that run is won or lost, and a new run asks
# before it replaces it.
#
# Continuing: the title screen starts a game with the saved
# settings (see start()), and the game scene calls restore()
# once the worker is selected.

const SAVE_PATH: String = "user://saved_run.json"
const TEST_SAVE_PATH: String = "user://test_saved_run.json"
const VERSION: int = 1

# RoguelikeRun variables which are saved as they are
const ROGUELIKE_VARS: Array[String] = [
	"_boon_list", "_boon_counts", "_totals", "_offer_list", "_offer_levels",
	"_picks_by_level", "_last_boss_level", "_boss_waves_without_legendary",
	"_wishing_offers", "_boon_rerolls", "_free_builds", "_phoenix_lives",
	"_waves_without_loss", "_lives_at_last_wave", "_merchant_level",
	"_rare_item_id", "_rare_item_bought", "_times_bought", "_next_offer",
	"_merchant_visits", "_merchant_closed", "_last_finished_level",
]
# Dictionaries whose keys are ints, JSON turns them into strings
const ROGUELIKE_INT_KEY_VARS: Array[String] = ["_picks_by_level", "_times_bought"]


#########################
###       Public      ###
#########################

static func can_save() -> bool:
	return Globals.get_player_mode() == PlayerMode.enm.SINGLEPLAYER && !Globals.is_tutorial()


# The saved run of the active profile, or {} if there is none
static func load_data() -> Dictionary:
	var path: String = _get_path()
	if !FileAccess.file_exists(path):
		return {}

	var file: FileAccess = FileAccess.open(path, FileAccess.READ)
	if file == null:
		return {}

	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if !(parsed is Dictionary) || int(parsed.get("version", 0)) != VERSION:
		return {}
	if parsed.get("profile", "") != Progression.get_active_profile_name():
		return {}

	return parsed


static func exists() -> bool:
	return !load_data().is_empty()


static func delete():
	if FileAccess.file_exists(_get_path()):
		DirAccess.remove_absolute(_get_path())


# Deletes the save if it belongs to the run that is being
# played, for example when it is won or lost
static func delete_if_current_run():
	var data: Dictionary = load_data()
	if !data.is_empty() && int(data["seed"]) == Globals.get_origin_seed():
		delete()


# Saves the local player's run. Returns the wave the run will
# continue at.
static func save(player: Player) -> int:
	var team: Team = player.get_team()
	var finished_level: int = team.get_last_finished_level()

	var element_levels: Dictionary = {}
	for element in Element.get_list():
		element_levels[str(element)] = player.get_element_level(element)

	var towers: Array = []
	for tower in Utils.get_tower_list():
		if tower.get_player() != player:
			continue
		var position: Vector2 = tower.get_position_wc3_2d()
		towers.append({
			"id": tower.get_id(),
			"x": position.x,
			"y": position.y,
			"level": tower._level,
			"exp_centi": tower._experience_centi,
			"exp_offset_centi": tower._level_exp_offset_centi,
			"kills": tower._kill_count,
			"best_hit": tower._best_hit,
			"damage": tower._damage_dealt_total,
			"attunement": tower._attunement,
			"ascensions": Array(tower.get_ascension_list()),
			"items": _save_items(tower.get_item_container()),
			"oils": tower.get_oils().map(func(item: Item) -> int: return item.get_id()),
		})

	var roguelike: Dictionary = {}
	var run: RoguelikeRun = player.get_roguelike()
	for var_name in ROGUELIKE_VARS:
		roguelike[var_name] = run.get(var_name)

	var data: Dictionary = {
		"version": VERSION,
		"profile": Progression.get_active_profile_name(),
		"seed": Globals.get_origin_seed(),
		"wave_count": Globals.get_wave_count(),
		"game_mode": GameMode.convert_to_string(Globals.get_game_mode()),
		"difficulty": Difficulty.convert_to_string(Globals.get_difficulty()),
		"roguelike_mode": Globals.get_roguelike_mode(),
		"map_index": Globals.get_map_index(),
		"builder_id": player.get_builder().get_id(),
		"finished_level": finished_level,
		"lives": team.get_lives_percent(),
		"game_time": Utils.get_time(),
		"gold_centi": player._gold_centi,
		"gold_farmed_centi": player._gold_farmed_centi,
		"tomes": player._tomes,
		"food_cap": player._food_cap,
		"income_rate": player._income_rate,
		"interest_rate": player._interest_rate,
		"score": player._score,
		"total_damage": player._total_damage,
		"tower_roll_count": player._tower_count_for_starting_roll,
		"element_levels": element_levels,
		"tower_stash": _int_keys_to_strings(player.get_tower_stash().get_towers()),
		"item_stash": _save_items(player.get_item_stash()),
		"horadric_stash": _save_items(player.get_horadric_stash()),
		"towers": towers,
		"roguelike": roguelike,
		"leaks": _int_keys_to_strings(team.get_leaks()),
	}

	var file: FileAccess = FileAccess.open(_get_path(), FileAccess.WRITE)
	if file == null:
		push_error("Failed to save the run: %s" % error_string(FileAccess.get_open_error()))

		return -1

	file.store_string(JSON.stringify(data))

	return finished_level + 1


# Starts the saved run from the title screen
static func start(title_screen: TitleScreen, data: Dictionary):
	Globals._saved_run_to_continue = data
	var peer_id: int = title_screen.multiplayer.get_unique_id()
	var peer_unlock_map: Dictionary = {peer_id: Progression.get_unlocked_unique_families()}
	title_screen.start_game(PlayerMode.enm.SINGLEPLAYER, int(data["wave_count"]), GameMode.from_string(data["game_mode"]), Difficulty.from_string(data["difficulty"]), TeamMode.enm.ONE_PLAYER_PER_TEAM, int(data["seed"]), Globals.ConnectionType.ENET, [peer_id], {}, peer_unlock_map, 0, int(data["map_index"]), bool(data["roguelike_mode"]))


# Puts the saved run's state into the game. Called by the game
# scene after the worker is selected.
static func restore(data: Dictionary, player: Player, build_space: BuildSpace):
	var team: Team = player.get_team()
	var finished_level: int = int(data["finished_level"])

#	Waves: the next one to start is the first unfinished one
	if Globals.game_is_neverending():
		player._wave_spawner.generate_waves_up_to(finished_level + 20)
	team.restore_level(finished_level)
	team._lives = float(data["lives"])
	team._leaks = _string_keys_to_ints(data.get("leaks", {}))
	var game_time: GameTime = player.get_tree().get_root().get_node_or_null("GameScene/Gameplay/GameTime")
	if game_time != null:
		game_time._current_game_time = float(data["game_time"])

	player._set_gold_centi(int(data["gold_centi"]))
	player._gold_farmed_centi = int(data["gold_farmed_centi"])
	player._set_tomes(int(data["tomes"]))
	player._food_cap = int(data["food_cap"])
	player._income_rate = float(data["income_rate"])
	player._interest_rate = float(data["interest_rate"])
	player._score = float(data["score"])
	player._total_damage = float(data["total_damage"])
	player._tower_count_for_starting_roll = int(data["tower_roll_count"])
	for element_string in data["element_levels"]:
		player._element_level_map[int(element_string)] = int(data["element_levels"][element_string])
	player.element_level_changed.emit()

#	Boons first: new towers get the boons when they are made
	var run: RoguelikeRun = player.get_roguelike()
	var saved_roguelike: Dictionary = data["roguelike"]
	for var_name in ROGUELIKE_VARS:
		if !saved_roguelike.has(var_name):
			continue
		var value: Variant = saved_roguelike[var_name]
		if ROGUELIKE_INT_KEY_VARS.has(var_name):
			value = _string_keys_to_ints(value)
		var current: Variant = run.get(var_name)
#		NOTE: JSON numbers come back as floats
		if var_name == "_boon_counts":
			for key in value:
				value[key] = int(value[key])
		if current is Array:
			if current.get_typed_builtin() == TYPE_INT:
				value = value.map(func(number: Variant) -> int: return int(number))
			current.assign(value)
		elif current is Dictionary:
			current.clear()
			current.merge(value)
		elif current is int:
			run.set(var_name, int(value))
		elif current is float:
			run.set(var_name, float(value))
		else:
			run.set(var_name, value)

	var tower_stash: TowerStash = player.get_tower_stash()
	tower_stash._tower_map = _string_keys_to_ints(data["tower_stash"])
	tower_stash.changed.emit()

	_restore_items(data["item_stash"], player.get_item_stash(), player)
	_restore_items(data["horadric_stash"], player.get_horadric_stash(), player)

	for tower_data in data["towers"]:
		_restore_tower(tower_data, player, build_space)

	run.recalculate_dynamic()
	run.changed.emit()

	Messages.add_normal(player, "[color=GOLD]Run continued. Wave %d is next.[/color]" % (finished_level + 1))


# For the Continue run button: wave, worker, elements, mode
static func get_summary_text(data: Dictionary) -> String:
	var wave_count: int = int(data["wave_count"])
	var length: String = "Infinite" if wave_count == Constants.WAVE_COUNT_INFINITE else str(wave_count)
	var text: String = "Wave [color=GOLD]%d[/color] of %s\n" % [int(data["finished_level"]) + 1, length]
	text += "Worker: [color=GOLD]%s[/color]\n" % BuilderProperties.get_display_name(int(data["builder_id"]))
	text += "%s, %s%s\n" % [Difficulty.convert_to_colored_string(Difficulty.from_string(data["difficulty"])), GameMode.convert_to_display_string(GameMode.from_string(data["game_mode"])), "" if data["roguelike_mode"] else ", without boons and merchant"]

	var element_parts: Array[String] = []
	for element_string in data["element_levels"]:
		var level: int = int(data["element_levels"][element_string])
		if level > 0:
			element_parts.append("%s %d" % [Element.convert_to_colored_string(int(element_string) as Element.enm), level])
	text += "Elements: %s\n" % (", ".join(element_parts) if !element_parts.is_empty() else "none yet")
	text += "Lives: %s%%   Towers: %d" % [Utils.format_float_trimmed(float(data["lives"]), 1), data["towers"].size()]

	return text


#########################
###      Private      ###
#########################

static func _get_path() -> String:
	if Globals.is_test_run():
		return TEST_SAVE_PATH

	return SAVE_PATH


# [[slot index, item id, charges], ...]
static func _save_items(container: ItemContainer) -> Array:
	var result: Array = []
	for item in container.get_item_list():
		result.append([container.get_item_index(item), item.get_id(), item.get_charges() if item._uses_charges else -1])

	return result


static func _restore_items(item_list: Array, container: ItemContainer, player: Player):
	for entry in item_list:
		var item: Item = Item.make(int(entry[1]), player)
		if item == null:
			continue
		item.set_is_fresh(false)
		if int(entry[2]) >= 0:
			item.set_charges(int(entry[2]))
		var index: int = int(entry[0])
		if index >= container.get_capacity() || container.get_item_at_index(index) != null:
			index = -1
		if !container.have_item_space():
			player.get_item_stash().add_item(item)
		else:
			container.add_item(item, index)


static func _restore_tower(tower_data: Dictionary, player: Player, build_space: BuildSpace):
	var tower_id: int = int(tower_data["id"])
	var tower: Tower = Tower.make(tower_id, player)
	if tower == null:
		return

	player.add_food_for_tower(tower_id)
	tower.set_position_wc3_2d(Vector2(float(tower_data["x"]), float(tower_data["y"])))
	Utils.add_object_to_world(tower)
	build_space.set_occupied_by_tower(tower, true)

	tower.set_level(int(tower_data["level"]))
	tower._experience_centi = int(tower_data["exp_centi"])
	tower._level_exp_offset_centi = int(tower_data["exp_offset_centi"])
	tower._kill_count = int(tower_data["kills"])
	tower._best_hit = float(tower_data["best_hit"])
	tower._damage_dealt_total = float(tower_data["damage"])
	tower._attunement = int(tower_data["attunement"])
	tower._ascension_list.assign(tower_data["ascensions"].map(func(bonus: Variant) -> int: return int(bonus)))
	tower._apply_attunement_spread()
	tower._refresh_growth_modifier()

	_restore_items(tower_data["items"], tower.get_item_container(), player)
	for oil_id in tower_data["oils"]:
		var oil: Item = Item.make(int(oil_id), player)
		if oil != null:
			oil._is_oil_and_was_applied_already = true
			tower.get_item_container().add_item(oil)


static func _int_keys_to_strings(dict: Dictionary) -> Dictionary:
	var result: Dictionary = {}
	for key in dict:
		result[str(key)] = dict[key]

	return result


static func _string_keys_to_ints(dict: Dictionary) -> Dictionary:
	var result: Dictionary = {}
	for key in dict:
		var value: Variant = dict[key]
		if value is float && value == floorf(value):
			value = int(value)
		result[int(key)] = value

	return result
