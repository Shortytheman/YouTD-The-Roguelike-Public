extends Node


# Roguelike meta-progression. Stores profiles, and for each
# profile which unique towers, heroes and wave modes have
# been unlocked. Saved to a separate file from Settings.
#
# Non-unique towers (common, uncommon, rare) are always
# available. Unique towers are unlocked per family, so
# unlocking a unique tower also unlocks its upgrades.
#
# Experience and wisdom upgrades are stored by the original
# game code in Settings. Progression copies them into the
# active profile and back when switching profiles, so that
# original code doesn't need to know about profiles.

signal changed()

const SAVE_PATH: String = "user://progression.json"
const TEST_SAVE_PATH: String = "user://test_progression.json"
const SAVE_VERSION: int = 2

# One starter unique tower per element. Values are tower
# ids of first tier towers, which are also family ids.
const STARTER_UNIQUE_FAMILIES: Array[int] = [
	215, # Taita, The Hermit (ice)
	200, # Bonk, the Living Mountain (nature)
	554, # The Fire Lord (fire)
	426, # Drake Whisperer (astral)
	266, # Shadow (darkness)
	141, # Gatling Gun (iron)
	210, # Scales (storm)
]

const STARTER_HERO_COUNT: int = 1

const KEY_VERSION: String = "version"
const KEY_ACTIVE_PROFILE: String = "active_profile"
const KEY_PROFILES: String = "profiles"
const KEY_UNLOCKED_UNIQUE_FAMILIES: String = "unlocked_unique_families"
const KEY_HERO_UNLOCK_COUNT: String = "hero_unlock_count"
const KEY_SELECTED_BUILDER: String = "selected_builder"
# How many heroes the last unlock gave. Only these, the newest,
# unlock more heroes when a run is won with them.
const KEY_NEWEST_HERO_COUNT: String = "newest_hero_count"
const KEY_WISDOM_UPGRADES: String = "wisdom_upgrades"
const KEY_UNLOCKED_WAVE_COUNTS: String = "unlocked_wave_counts"
const KEY_INFINITE_RECORDS: String = "infinite_records"
const KEY_PARAGON_POINTS: String = "paragon_points"
# {paragon bonus id -> rank}
const KEY_PARAGON_RANKS: String = "paragon_ranks"
# {game length as string -> number of wins}
const KEY_WINS: String = "wins"
# {"<game length>|<difficulty>" -> {"count": int, "builders": [ids]}}
const KEY_WIN_RECORDS: String = "win_records"
# How many Build together maps (MapLadder) are unlocked
const KEY_UNLOCKED_MAP_COUNT: String = "unlocked_map_count"
# The rewards of the last win that unlocked something, shown on
# the title screen until the next unlock
const KEY_LAST_UNLOCKS_TEXT: String = "last_unlocks_text"

# Max number of infinite mode records kept per profile
const INFINITE_RECORD_COUNT_MAX: int = 20

# {profile name -> profile Dictionary}
var _profiles: Dictionary = {}
var _active_profile_name: String = ""


#########################
###     Built-in      ###
#########################

func _ready():
	_load()


#########################
###   Public: towers  ###
#########################

func get_unlocked_unique_families() -> Array[int]:
	var result: Array[int] = []
	result.assign(_get_active()[KEY_UNLOCKED_UNIQUE_FAMILIES])

	return result


func is_family_unlocked(family_id: int) -> bool:
	return _get_active()[KEY_UNLOCKED_UNIQUE_FAMILIES].has(family_id)


# Returns true if tower is available for given set of
# unlocked unique families. Non-unique towers are always
# available.
static func is_tower_available(tower_id: int, unlocked_unique_families: Array) -> bool:
	var rarity: Rarity.enm = TowerProperties.get_rarity(tower_id)
	if rarity != Rarity.enm.UNIQUE:
		return true

	var family_id: int = TowerProperties.get_family(tower_id)
	var family_is_unlocked: bool = unlocked_unique_families.has(family_id)

	return family_is_unlocked


func is_tower_unlocked_locally(tower_id: int) -> bool:
	return Progression.is_tower_available(tower_id, _get_active()[KEY_UNLOCKED_UNIQUE_FAMILIES])


func unlock_family(family_id: int):
	var family_list: Array = _get_active()[KEY_UNLOCKED_UNIQUE_FAMILIES]
	if family_list.has(family_id):
		return

	family_list.append(family_id)
	_save()
	changed.emit()


# Returns list of unique families which are not unlocked
# yet, optionally filtered by element.
func get_locked_unique_families(element_filter: int = -1) -> Array[int]:
	var result: Array[int] = []
	var family_list: Array = _get_active()[KEY_UNLOCKED_UNIQUE_FAMILIES]

	for tower_id in TowerProperties.get_tower_id_list():
		var rarity: Rarity.enm = TowerProperties.get_rarity(tower_id)
		var tier: int = TowerProperties.get_tier(tower_id)
		if rarity != Rarity.enm.UNIQUE || tier != 1:
			continue
#		Hybrids are unlocked by their own rule, see
#		HybridTowers.get_family_to_unlock()
		if HybridTowers.is_hybrid(tower_id):
			continue

		var family_id: int = TowerProperties.get_family(tower_id)
		if family_list.has(family_id) || result.has(family_id):
			continue

		if element_filter != -1 && TowerProperties.get_element(tower_id) != element_filter:
			continue

		result.append(family_id)

	result.sort()

	return result


#########################
###   Public: heroes  ###
#########################

# Heroes (builders) are unlocked in a fixed order, from
# Blademaster to Antagonizer.
func get_hero_line() -> Array[int]:
	var result: Array[int] = []

	for builder_id in BuilderProperties.get_id_list():
		if BuilderProperties.get_short_name(builder_id) == "none":
			continue

		result.append(builder_id)

	result.sort()

	return result


func get_hero_unlock_count() -> int:
	return _get_active()[KEY_HERO_UNLOCK_COUNT]


func is_hero_unlocked(builder_id: int) -> bool:
	var index: int = get_hero_line().find(builder_id)
	var is_unlocked: bool = index != -1 && index < get_hero_unlock_count()

	return is_unlocked


# The heroes from the last unlock. Winning a run with one of
# them is the only way to unlock more heroes.
func get_newest_heroes() -> Array[int]:
	var unlock_count: int = get_hero_unlock_count()
	var newest_count: int = _get_active()[KEY_NEWEST_HERO_COUNT]

	return get_hero_line().slice(unlock_count - newest_count, unlock_count)


func can_unlock_heroes_with(builder_id: int) -> bool:
	return get_newest_heroes().has(builder_id)


# Unlocks the next count heroes in the line. Returns the
# list of newly unlocked heroes, which may be shorter than
# count if the end of the line was reached. The new heroes
# become the newest ones.
func unlock_next_heroes(count: int) -> Array[int]:
	var hero_line: Array[int] = get_hero_line()
	var old_count: int = get_hero_unlock_count()
	var new_count: int = clampi(old_count + count, old_count, hero_line.size())

	_get_active()[KEY_HERO_UNLOCK_COUNT] = new_count
	if new_count > old_count:
		_get_active()[KEY_NEWEST_HERO_COUNT] = new_count - old_count
	_save()
	changed.emit()

	return hero_line.slice(old_count, new_count)


# The worker who plays a run. Roguelike workers only play in
# the roguelike mode, the first worker plays the others.
func get_builder_for_run(roguelike_mode: bool) -> int:
	var builder_id: int = get_selected_builder()
	if !roguelike_mode && BuilderProperties.is_roguelike_only(builder_id):
		builder_id = get_hero_line()[0]

	return builder_id


func get_selected_builder() -> int:
	var builder_id: int = _get_active()[KEY_SELECTED_BUILDER]

#	NOTE: fall back to first hero if selection is somehow
#	not unlocked, for example after a profile reset
	if !is_hero_unlocked(builder_id):
		builder_id = get_hero_line()[0]

	return builder_id


func set_selected_builder(builder_id: int):
	if !is_hero_unlocked(builder_id):
		return

	_get_active()[KEY_SELECTED_BUILDER] = builder_id
	_save()
	changed.emit()


#########################
### Public: wave modes ###
#########################

# Returns unlocked game lengths, in unlock order
func get_unlocked_wave_counts() -> Array[int]:
	var result: Array[int] = []
	var unlocked_list: Array = _get_active()[KEY_UNLOCKED_WAVE_COUNTS]

	for wave_count in Constants.WAVE_COUNT_LIST:
		if unlocked_list.has(wave_count):
			result.append(wave_count)

	return result


func is_wave_count_unlocked(wave_count: int) -> bool:
	return _get_active()[KEY_UNLOCKED_WAVE_COUNTS].has(wave_count)


# Returns the game length which is unlocked by winning the
# given game length, or 0 if there is none.
func get_next_wave_count(wave_count: int) -> int:
	var index: int = Constants.WAVE_COUNT_LIST.find(wave_count)
	if index == -1 || index + 1 >= Constants.WAVE_COUNT_LIST.size():
		return 0

	return Constants.WAVE_COUNT_LIST[index + 1]


func unlock_wave_count(wave_count: int):
	var unlocked_list: Array = _get_active()[KEY_UNLOCKED_WAVE_COUNTS]
	if unlocked_list.has(wave_count) || !Constants.WAVE_COUNT_LIST.has(wave_count):
		return

	unlocked_list.append(wave_count)
	_save()
	changed.emit()


# Build together maps: the first n of MapLadder are unlocked
func get_unlocked_map_count() -> int:
	return _get_active()[KEY_UNLOCKED_MAP_COUNT]


func is_map_unlocked(map_index: int) -> bool:
	return map_index < get_unlocked_map_count()


# Unlocks the map after this one. Returns true if it was new.
func get_last_unlocks_text() -> String:
	return _get_active()[KEY_LAST_UNLOCKS_TEXT]


func set_last_unlocks_text(text: String):
	_get_active()[KEY_LAST_UNLOCKS_TEXT] = text
	_save()
	changed.emit()


func unlock_map_after(map_index: int) -> bool:
	var next_count: int = mini(map_index + 2, MapLadder.get_count())
	if next_count <= get_unlocked_map_count():
		return false

	_get_active()[KEY_UNLOCKED_MAP_COUNT] = next_count
	_save()
	changed.emit()

	return true


#########################
###  Public: rewards  ###
#########################

func get_paragon_points() -> int:
	return _get_active()[KEY_PARAGON_POINTS]


func add_paragon_points(amount: int):
	_get_active()[KEY_PARAGON_POINTS] = maxi(0, get_paragon_points() + amount)
	_save()
	changed.emit()


func get_paragon_ranks() -> Dictionary:
	return _get_active()[KEY_PARAGON_RANKS].duplicate()


func get_paragon_rank(bonus_id: String) -> int:
	return _get_active()[KEY_PARAGON_RANKS].get(bonus_id, 0)


# Buys one rank of a paragon bonus. Returns false if there
# are not enough points or the bonus is at max rank.
func buy_paragon_rank(bonus_id: String) -> bool:
	if !ParagonBonuses.BONUSES.has(bonus_id):
		return false

	var rank: int = get_paragon_rank(bonus_id)
	var cost: int = ParagonBonuses.get_rank_cost(rank)
	var is_max_rank: bool = rank >= ParagonBonuses.get_max_rank(bonus_id)
	if is_max_rank || cost > get_paragon_points():
		return false

	var profile: Dictionary = _get_active()
	profile[KEY_PARAGON_POINTS] -= cost
	profile[KEY_PARAGON_RANKS][bonus_id] = rank + 1
	_save()
	changed.emit()

	return true


# Removes all paragon ranks and refunds all spent points
func reset_paragon_ranks():
	var profile: Dictionary = _get_active()
	var refund: int = 0
	for bonus_id in profile[KEY_PARAGON_RANKS].keys():
		for rank in range(0, profile[KEY_PARAGON_RANKS][bonus_id]):
			refund += ParagonBonuses.get_rank_cost(rank)

	profile[KEY_PARAGON_POINTS] += refund
	profile[KEY_PARAGON_RANKS] = {}
	_save()
	changed.emit()


func get_win_count(wave_count: int) -> int:
	return _get_active()[KEY_WINS].get(str(wave_count), 0)


func add_win(wave_count: int, difficulty: Difficulty.enm, builder_id: int):
	var profile: Dictionary = _get_active()
	var wins: Dictionary = profile[KEY_WINS]
	wins[str(wave_count)] = get_win_count(wave_count) + 1

	var key: String = _get_win_record_key(wave_count, difficulty)
	var record_map: Dictionary = profile[KEY_WIN_RECORDS]
	var record: Dictionary = record_map.get(key, {"count": 0, "builders": []})
	record["count"] = int(record["count"]) + 1
	if !record["builders"].has(builder_id):
		record["builders"].append(builder_id)
	record_map[key] = record

	_save()
	changed.emit()


# Returns {"count": int, "builders": Array of builder ids}
# for wins of given game length on given difficulty
func get_win_record(wave_count: int, difficulty: Difficulty.enm) -> Dictionary:
	var record_map: Dictionary = _get_active()[KEY_WIN_RECORDS]
	var record: Dictionary = record_map.get(_get_win_record_key(wave_count, difficulty), {})
	var builders: Array = []
	for builder_id in record.get("builders", []):
		builders.append(int(builder_id))

	return {"count": int(record.get("count", 0)), "builders": builders}


func _get_win_record_key(wave_count: int, difficulty: Difficulty.enm) -> String:
	return "%d|%s" % [wave_count, Difficulty.convert_to_string(difficulty)]


#########################
### Public: scoreboard ###
#########################

# Saves the result of an infinite mode run for the active
# profile. Only the best runs are kept.
func add_infinite_record(record: Dictionary):
	var record_list: Array = _get_active()[KEY_INFINITE_RECORDS]
	record_list.append(record)
	record_list.sort_custom(Progression.compare_records)
	record_list.resize(mini(record_list.size(), INFINITE_RECORD_COUNT_MAX))
	_save()
	changed.emit()


# Returns infinite mode records of all profiles, best first.
# Each record also has "profile" set to the profile name.
func get_all_infinite_records() -> Array:
	var result: Array = []

	for profile_name in _profiles.keys():
		for record in _profiles[profile_name][KEY_INFINITE_RECORDS]:
			var record_with_profile: Dictionary = record.duplicate()
			record_with_profile["profile"] = profile_name
			result.append(record_with_profile)

	result.sort_custom(Progression.compare_records)

	return result


# Higher wave is better, score breaks ties
static func compare_records(a: Dictionary, b: Dictionary) -> bool:
	var wave_a: int = int(a.get("wave", 0))
	var wave_b: int = int(b.get("wave", 0))
	if wave_a != wave_b:
		return wave_a > wave_b

	return float(a.get("score", 0)) > float(b.get("score", 0))


#########################
###  Public: profiles ###
#########################

func get_profile_name_list() -> Array[String]:
	var result: Array[String] = []
	result.assign(_profiles.keys())
	result.sort()

	return result


func get_active_profile_name() -> String:
	return _active_profile_name


func has_profile(profile_name: String) -> bool:
	return _profiles.has(profile_name)


func create_profile(profile_name: String) -> bool:
	if profile_name.is_empty() || _profiles.has(profile_name):
		return false

	_profiles[profile_name] = _make_default_profile()
	switch_profile(profile_name)

	return true


func switch_profile(profile_name: String):
	if !_profiles.has(profile_name):
		return

	_copy_settings_to_active_profile()
	_active_profile_name = profile_name
	_copy_active_profile_to_settings()
	_save()
	changed.emit()


func rename_active_profile(new_name: String) -> bool:
	if new_name == _active_profile_name:
		return true

	if new_name.is_empty() || _profiles.has(new_name):
		return false

	_profiles[new_name] = _profiles[_active_profile_name]
	_profiles.erase(_active_profile_name)
	_active_profile_name = new_name
	_copy_active_profile_to_settings()
	_save()
	changed.emit()

	return true


# Deletes a profile. The last remaining profile can't be
# deleted.
func delete_profile(profile_name: String) -> bool:
	if !_profiles.has(profile_name) || _profiles.size() <= 1:
		return false

	_profiles.erase(profile_name)

	if profile_name == _active_profile_name:
		_active_profile_name = get_profile_name_list()[0]
		_copy_active_profile_to_settings()

	_save()
	changed.emit()

	return true


# Resets all progress of the active profile: unlocks,
# heroes, experience and wisdom upgrades.
func reset_active_profile():
	_profiles[_active_profile_name] = _make_default_profile()
	_copy_active_profile_to_settings()
	_save()
	changed.emit()


#########################
###      Private      ###
#########################

func _get_active() -> Dictionary:
	return _profiles[_active_profile_name]


func _make_default_profile() -> Dictionary:
	return {
		KEY_UNLOCKED_UNIQUE_FAMILIES: STARTER_UNIQUE_FAMILIES.duplicate(),
		KEY_HERO_UNLOCK_COUNT: STARTER_HERO_COUNT,
		KEY_SELECTED_BUILDER: get_hero_line()[0],
		KEY_NEWEST_HERO_COUNT: 1,
		KEY_WISDOM_UPGRADES: {},
		KEY_UNLOCKED_WAVE_COUNTS: [Constants.WAVE_COUNT_LIST[0]],
		KEY_INFINITE_RECORDS: [],
		KEY_PARAGON_POINTS: 0,
		KEY_PARAGON_RANKS: {},
		KEY_WINS: {},
		KEY_WIN_RECORDS: {},
		KEY_UNLOCKED_MAP_COUNT: 1,
		KEY_LAST_UNLOCKS_TEXT: "",
	}


# Fixes up a profile loaded from file: fills in missing
# values and converts JSON floats back to ints.
func _sanitize_profile(raw: Dictionary) -> Dictionary:
	var profile: Dictionary = _make_default_profile()

	var family_list: Array = []
	for value in raw.get(KEY_UNLOCKED_UNIQUE_FAMILIES, []):
		var family_id: int = int(value)
		if TowerProperties.get_tower_id_list().has(family_id) && !family_list.has(family_id):
			family_list.append(family_id)

#	NOTE: starter towers are always unlocked, even if the
#	save file somehow lost them
	for family_id in STARTER_UNIQUE_FAMILIES:
		if !family_list.has(family_id):
			family_list.append(family_id)

	profile[KEY_UNLOCKED_UNIQUE_FAMILIES] = family_list
	profile[KEY_HERO_UNLOCK_COUNT] = clampi(int(raw.get(KEY_HERO_UNLOCK_COUNT, STARTER_HERO_COUNT)), STARTER_HERO_COUNT, get_hero_line().size())
	profile[KEY_SELECTED_BUILDER] = int(raw.get(KEY_SELECTED_BUILDER, get_hero_line()[0]))
#	NOTE: profiles from before this was saved count only the
#	last hero as the newest
	profile[KEY_NEWEST_HERO_COUNT] = clampi(int(raw.get(KEY_NEWEST_HERO_COUNT, 1)), 1, profile[KEY_HERO_UNLOCK_COUNT])

	var wisdom_upgrades: Variant = raw.get(KEY_WISDOM_UPGRADES, {})
	if wisdom_upgrades is Dictionary:
		profile[KEY_WISDOM_UPGRADES] = wisdom_upgrades

	var wave_count_list: Array = profile[KEY_UNLOCKED_WAVE_COUNTS]
	for value in raw.get(KEY_UNLOCKED_WAVE_COUNTS, []):
		var wave_count: int = int(value)
		if Constants.WAVE_COUNT_LIST.has(wave_count) && !wave_count_list.has(wave_count):
			wave_count_list.append(wave_count)

	var record_list: Array = []
	for record in raw.get(KEY_INFINITE_RECORDS, []):
		if record is Dictionary:
			record_list.append(record)
	profile[KEY_INFINITE_RECORDS] = record_list

	profile[KEY_PARAGON_POINTS] = maxi(0, int(raw.get(KEY_PARAGON_POINTS, 0)))

	var paragon_ranks: Variant = raw.get(KEY_PARAGON_RANKS, {})
	if paragon_ranks is Dictionary:
		profile[KEY_PARAGON_RANKS] = ParagonBonuses.sanitize_ranks(paragon_ranks)

	var wins: Variant = raw.get(KEY_WINS, {})
	if wins is Dictionary:
		for key in wins.keys():
			profile[KEY_WINS][str(key)] = int(wins[key])

	var win_records: Variant = raw.get(KEY_WIN_RECORDS, {})
	if win_records is Dictionary:
		for key in win_records.keys():
			var record: Variant = win_records[key]
			if record is Dictionary:
				profile[KEY_WIN_RECORDS][str(key)] = {"count": int(record.get("count", 0)), "builders": Array(record.get("builders", []))}

	profile[KEY_UNLOCKED_MAP_COUNT] = clampi(int(raw.get(KEY_UNLOCKED_MAP_COUNT, 1)), 1, MapLadder.get_count())
	profile[KEY_LAST_UNLOCKS_TEXT] = str(raw.get(KEY_LAST_UNLOCKS_TEXT, ""))

	return profile


func _copy_settings_to_active_profile():
	if !_profiles.has(_active_profile_name):
		return

	var profile: Dictionary = _get_active()
	profile[KEY_WISDOM_UPGRADES] = Settings.get_setting(Settings.WISDOM_UPGRADES_CACHED)


func _copy_active_profile_to_settings():
	var profile: Dictionary = _get_active()
	Settings.set_setting(Settings.PLAYER_NAME, _active_profile_name)
	Settings.set_setting(Settings.WISDOM_UPGRADES_CACHED, profile[KEY_WISDOM_UPGRADES])
	Settings.flush()


func _load():
	_profiles.clear()

	var data: Dictionary = _read_save_file()
	var version: int = int(data.get(KEY_VERSION, 0))

	if version >= 2:
		var raw_profiles: Variant = data.get(KEY_PROFILES, {})
		if raw_profiles is Dictionary:
			for profile_name in raw_profiles.keys():
				var raw: Variant = raw_profiles[profile_name]
				if raw is Dictionary:
					_profiles[str(profile_name)] = _sanitize_profile(raw)

		_active_profile_name = str(data.get(KEY_ACTIVE_PROFILE, ""))

#	NOTE: create first profile from existing settings. This
#	also migrates version 1 files, which stored unlocks of
#	a single profile at the top level.
	if _profiles.is_empty():
		var profile_name: String = Settings.get_setting(Settings.PLAYER_NAME)
		var profile: Dictionary = _sanitize_profile(data)
		profile[KEY_WISDOM_UPGRADES] = Settings.get_setting(Settings.WISDOM_UPGRADES_CACHED)
		_profiles[profile_name] = profile
		_active_profile_name = profile_name

	if _profiles.has(_active_profile_name):
#		NOTE: Settings always hold the active profile's exp
#		and wisdom upgrades, and may be newer than this file
#		because the game saves exp to Settings at the end
#		of a run.
		_copy_settings_to_active_profile()
	else:
		_active_profile_name = get_profile_name_list()[0]
		_copy_active_profile_to_settings()

	Settings.set_setting(Settings.PLAYER_NAME, _active_profile_name)
	Settings.flush()
	_save()


func _read_save_file() -> Dictionary:
	if !FileAccess.file_exists(_get_save_path()):
		return {}

	var file: FileAccess = FileAccess.open(_get_save_path(), FileAccess.READ)
	if file == null:
		push_error("Failed to open progression file: %s" % error_string(FileAccess.get_open_error()))

		return {}

	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if !(parsed is Dictionary):
		push_error("Progression file is corrupted, using defaults.")

		return {}

	return parsed


func _save():
	_copy_settings_to_active_profile()

	var data: Dictionary = {
		KEY_VERSION: SAVE_VERSION,
		KEY_ACTIVE_PROFILE: _active_profile_name,
		KEY_PROFILES: _profiles,
	}

	var file: FileAccess = FileAccess.open(_get_save_path(), FileAccess.WRITE)
	if file == null:
		push_error("Failed to save progression file: %s" % error_string(FileAccess.get_open_error()))

		return

	file.store_string(JSON.stringify(data, "\t"))


func _get_save_path() -> String:
	if Globals.is_test_run():
		return TEST_SAVE_PATH
	else:
		return SAVE_PATH
