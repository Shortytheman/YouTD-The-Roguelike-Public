class_name RoguelikeRewards


# Grants roguelike rewards when the local player wins a run.
#
# The "main element" of a run is the element of the unique
# tower which dealt the most damage. Rewards are unique
# tower unlocks (from the main element and from any
# element), the next heroes in the line and the next game
# length.
#
# If there is nothing left to unlock, the player gets
# paragon points instead, which can be spent on start
# bonuses.
#
# NOTE: rewards are only granted on the local client and use
# Globals.local_rng, never synced_rng, because other clients
# don't run this code.

# Rewards per won game length:
# main = unique towers of main element
# random = unique towers of any element
# heroes = next heroes in the line
const REWARD_TABLE: Dictionary = {
	Constants.WAVE_COUNT_TRIAL: {"main": 1, "random": 1, "heroes": 1},
	Constants.WAVE_COUNT_FULL: {"main": 1, "random": 2, "heroes": 2},
	Constants.WAVE_COUNT_LONG: {"main": 2, "random": 2, "heroes": 2},
	Constants.WAVE_COUNT_EPIC: {"main": 2, "random": 3, "heroes": 3},
}

# Paragon points for each reward which couldn't be given
# because everything is already unlocked. Longer runs give
# more points.
const POINTS_PER_MISSED_REWARD: Dictionary = {
	Constants.WAVE_COUNT_TRIAL: 1,
	Constants.WAVE_COUNT_FULL: 2,
	Constants.WAVE_COUNT_LONG: 3,
	Constants.WAVE_COUNT_EPIC: 5,
}

const NO_ELEMENT: int = -1

# Infinite mode: reaching wave ENDLESS_FIRST_MILESTONE counts as
# a win, and every ENDLESS_MILESTONE_EVERY waves after it gives
# more unlocks, see get_endless_reward()
const ENDLESS_FIRST_MILESTONE: int = 160
const ENDLESS_MILESTONE_EVERY: int = 40
const ENDLESS_POINTS_PER_MISSED: int = 3


# Returns the element of the player's unique tower which
# dealt the most damage. If player has no unique towers,
# falls back to the element of the tower which dealt the
# most damage. Returns NO_ELEMENT if player has no towers.
static func determine_main_element(player: Player) -> int:
	var top_tower: Tower = RoguelikeRewards.get_top_tower(player)
	if top_tower == null:
		return NO_ELEMENT

	return top_tower.get_element()


# Returns the player's unique tower which dealt the most
# damage, or the tower which dealt the most damage if the
# player has no unique towers. With uniques_first false, the
# tower which dealt the most damage of all. Returns null if
# player has no towers.
static func get_top_tower(player: Player, uniques_first: bool = true) -> Tower:
	var tower_list: Array[Tower] = Utils.get_tower_list().filter(
		func(tower: Tower) -> bool:
			return tower.get_player() == player
	)

	var unique_list: Array[Tower] = tower_list.filter(
		func(tower: Tower) -> bool:
			return tower.get_rarity() == Rarity.enm.UNIQUE
	)

	var candidate_list: Array[Tower] = unique_list if uniques_first && !unique_list.is_empty() else tower_list
	if candidate_list.is_empty():
		return null

	var best_tower: Tower = candidate_list[0]
	for tower in candidate_list:
		if tower.get_total_damage() > best_tower.get_total_damage():
			best_tower = tower

	return best_tower


# Grants rewards for winning a game of given length and
# returns a summary:
# {wave_count, main_element, main_towers, random_towers,
# heroes, heroes_needed, new_wave_count, paragon_points}
# New heroes only unlock if the run was won with one of the
# newest heroes (builder_id), otherwise heroes_needed lists
# them. -1 doesn't check the hero.
static func grant_for_win(wave_count: int, main_element: int, rng: RandomNumberGenerator, builder_id: int = -1, reward_override: Dictionary = {}) -> Dictionary:
	var summary: Dictionary = {
		"wave_count": wave_count,
		"main_element": main_element,
		"main_towers": [],
		"random_towers": [],
		"heroes": [],
		"heroes_needed": [],
		"new_wave_count": 0,
		"paragon_points": 0,
	}

	if !REWARD_TABLE.has(wave_count) && reward_override.is_empty():
		return summary

	var reward: Dictionary = reward_override if !reward_override.is_empty() else REWARD_TABLE[wave_count]
	var points_per_missed: int = reward.get("points", POINTS_PER_MISSED_REWARD.get(wave_count, 1))
	var missed_count: int = 0

#	Main element towers. If main element has nothing left
#	to unlock, the reward becomes a random tower instead.
	var random_count: int = reward["random"]
	for i in range(0, reward["main"]):
		var family_id: int = 0
		if main_element != NO_ELEMENT:
			family_id = _unlock_random_family(Progression.get_locked_unique_families(main_element), rng)

		if family_id != 0:
			summary["main_towers"].append(family_id)
		else:
			random_count += 1

	for i in range(0, random_count):
		var family_id: int = _unlock_random_family(Progression.get_locked_unique_families(), rng)

		if family_id != 0:
			summary["random_towers"].append(family_id)
		else:
			missed_count += 1

	var hero_count: int = reward["heroes"]
	var heroes_left: bool = Progression.get_hero_unlock_count() < Progression.get_hero_line().size()
	if hero_count > 0 && heroes_left && builder_id != -1 && !Progression.can_unlock_heroes_with(builder_id):
#		NOTE: not turned into paragon points, the heroes are
#		still there to unlock with the right hero
		summary["heroes_needed"] = Progression.get_newest_heroes()
	else:
		var new_heroes: Array[int] = Progression.unlock_next_heroes(hero_count)
		summary["heroes"] = new_heroes
		missed_count += hero_count - new_heroes.size()

	var next_wave_count: int = Progression.get_next_wave_count(wave_count)
	if next_wave_count != 0 && !Progression.is_wave_count_unlocked(next_wave_count):
		Progression.unlock_wave_count(next_wave_count)
		summary["new_wave_count"] = next_wave_count

	var points: int = missed_count * points_per_missed
	if points > 0:
		Progression.add_paragon_points(points)
	summary["paragon_points"] = points

	return summary


# Returns rewards summary as rich text, for messages and the
# rewards panel. The victory panel shows the unlocked towers,
# workers and map as icons, so it leaves them out of the text.
# True if the win unlocked anything new
static func summary_has_unlocks(summary: Dictionary) -> bool:
	return !summary["main_towers"].is_empty() || !summary["random_towers"].is_empty() || !summary["heroes"].is_empty() || summary["new_wave_count"] != 0 || summary.get("new_map", -1) != -1 || !summary.get("hybrids", []).is_empty()


static func summary_to_text(summary: Dictionary, list_unlocks: bool = true) -> String:
	var text: String = ""
	var wave_count: int = summary["wave_count"]
	var endless_wave: int = summary.get("endless_wave", 0)
	if endless_wave > 0:
		text += "[color=GOLD]Endless milestone: wave %d reached![/color]\n \n" % endless_wave
	else:
		text += "[color=GOLD]You won the %s mode.[/color]\n \n" % MatchConfig.get_game_length_display_string(wave_count)

	var main_element: int = summary["main_element"]
	if main_element != NO_ELEMENT:
		text += "Main element: %s\n \n" % Element.convert_to_colored_string(main_element as Element.enm)

	var tower_list: Array = summary["main_towers"] + summary["random_towers"]
	if list_unlocks && !tower_list.is_empty():
		text += "[color=GOLD]New towers:[/color]\n"
		for family_id in tower_list:
			var element: Element.enm = TowerProperties.get_element(family_id)
			text += "  %s (%s)\n" % [TowerProperties.get_display_name(family_id), Element.convert_to_colored_string(element)]
		text += " \n"

	var hero_list: Array = summary["heroes"]
	if list_unlocks && !hero_list.is_empty():
		text += "[color=GOLD]New workers:[/color]\n"
		for builder_id in hero_list:
			text += "  %s\n" % BuilderProperties.get_display_name(builder_id)
		text += " \n"

	var heroes_needed: Array = summary.get("heroes_needed", [])
	if !heroes_needed.is_empty():
		var names: Array = heroes_needed.map(func(id): return BuilderProperties.get_display_name(id))
		text += "[color=GOLD]No new workers:[/color] only a win with your newest %s (%s) unlocks more.\n \n" % ["worker" if names.size() == 1 else "workers", " or ".join(names)]

	var new_wave_count: int = summary["new_wave_count"]
	if new_wave_count != 0:
		text += "[color=GOLD]New mode unlocked:[/color] %s\n \n" % MatchConfig.get_game_length_display_string(new_wave_count)

	var new_map: int = summary.get("new_map", -1)
	if list_unlocks && new_map != -1:
		text += "[color=GOLD]New map unlocked:[/color] %s\n \n" % MapLadder.get_display_name(new_map)

	var hybrid_list: Array = summary.get("hybrids", [])
	if list_unlocks && !hybrid_list.is_empty():
		text += "[color=GOLD]New hybrid towers:[/color]\n"
		for family_id in hybrid_list:
			text += "  %s (%s)\n" % [TowerProperties.get_display_name(family_id), HybridTowers.get_elements_colored_string(family_id)]
		text += " \n"

	var points: int = summary["paragon_points"]
	if points > 0:
		text += "[color=GOLD]+%d paragon points[/color] (nothing left to unlock)\n" % points

	return text


# Picks a random family from the list and unlocks it.
# Returns 0 if list is empty.
static func _unlock_random_family(family_list: Array[int], rng: RandomNumberGenerator) -> int:
	if family_list.is_empty():
		return 0

	var family_id: int = family_list[rng.randi_range(0, family_list.size() - 1)]
	Progression.unlock_family(family_id)

	return family_id


# Returns a summary of a lost run, for the defeat screen:
# {wave_reached, wave_count, difficulty, game_mode,
# builder_id, main_element, top_tower_id, best_wave}
static func get_defeat_info(player: Player) -> Dictionary:
	var top_tower: Tower = RoguelikeRewards.get_top_tower(player)
#	The best tower shown is the one which dealt the most damage,
#	whatever its rarity
	var most_damage_tower: Tower = RoguelikeRewards.get_top_tower(player, false)

	var best_wave: int = 0
	var active_profile: String = Progression.get_active_profile_name()
	for record in Progression.get_all_infinite_records():
		if record.get("profile", "") == active_profile:
			best_wave = maxi(best_wave, int(record.get("wave", 0)))

	return {
		"wave_reached": player.get_team().get_level(),
		"wave_count": Globals.get_wave_count(),
		"difficulty": Globals.get_difficulty(),
		"game_mode": Globals.get_game_mode(),
		"builder_id": player.get_builder().get_id(),
		"main_element": top_tower.get_element() if top_tower != null else NO_ELEMENT,
		"top_tower_id": most_damage_tower.get_id() if most_damage_tower != null else 0,
		"best_wave": best_wave,
		"endless_summaries": player.get_team().get_endless_summaries(),
	}


static func defeat_info_to_text(info: Dictionary) -> String:
	var text: String = ""
	var wave_count: int = info["wave_count"]
	var wave_reached: int = info["wave_reached"]
	var is_infinite: bool = wave_count == Constants.WAVE_COUNT_INFINITE

	if is_infinite:
		text += "[color=GOLD]Infinite run over at wave %d.[/color]\n" % wave_reached
		var best_wave: int = info["best_wave"]
		if wave_reached >= best_wave:
			text += "[color=GOLD]New personal best![/color]\n"
		else:
			text += "Personal best: wave %d\n" % best_wave
		text += " \n"
	else:
		text += "Your portal fell at wave [color=GOLD]%d[/color] of %d.\n \n" % [wave_reached, wave_count]

	text += "Mode: %s, %s, %s\n" % [MatchConfig.get_game_length_display_string(wave_count), Difficulty.convert_to_colored_string(info["difficulty"]), GameMode.convert_to_display_string(info["game_mode"])]
	text += "Worker: [color=GOLD]%s[/color]\n" % BuilderProperties.get_display_name(info["builder_id"])

	var main_element: int = info["main_element"]
	if main_element != NO_ELEMENT:
		text += "Main element: %s\n" % Element.convert_to_colored_string(main_element as Element.enm)

	var top_tower_id: int = info["top_tower_id"]
	if top_tower_id != 0:
		text += "Top tower: [color=GOLD]%s[/color]\n" % TowerProperties.get_display_name(top_tower_id)

	if !is_infinite:
		text += " \n[color=GRAY]Win a run to unlock new towers, workers and longer modes.[/color]\n"

	return text


# The rewards for finishing this wave in the infinite mode, or
# {} if it isn't a milestone. The first milestone also counts as
# a win. Later milestones alternate between a worker and more
# towers.
static func get_endless_reward(level: int) -> Dictionary:
	if level < ENDLESS_FIRST_MILESTONE || (level - ENDLESS_FIRST_MILESTONE) % ENDLESS_MILESTONE_EVERY != 0:
		return {}

	var index: int = (level - ENDLESS_FIRST_MILESTONE) / ENDLESS_MILESTONE_EVERY

	return {
		"main": 1,
		"random": mini(1 + index / 2, 3),
		"heroes": 1 if index % 2 == 0 else 0,
		"points": ENDLESS_POINTS_PER_MISSED,
	}


# "Wave 160: 1 main element tower, 1 random tower, 1 worker,
# 1 hybrid tower", for the first count milestones. Milestones up
# to best_wave are shown as reached.
static func get_endless_overview(count: int, best_wave: int = 0) -> String:
	var lines: Array[String] = []
	for i in range(count):
		var level: int = ENDLESS_FIRST_MILESTONE + i * ENDLESS_MILESTONE_EVERY
		var reward: Dictionary = get_endless_reward(level)
		var parts: Array[String] = ["%d main element tower" % reward["main"], "%d random tower%s" % [reward["random"], "s" if reward["random"] > 1 else ""]]
		if reward["heroes"] > 0:
			parts.append("%d worker" % reward["heroes"])
		parts.append("1 hybrid tower")
		var first_text: String = " (counts as a win)" if i == 0 else ""
		var line: String = "Wave %d%s: %s" % [level, first_text, ", ".join(parts)]
		if best_wave >= level:
			line = "[color=LIME_GREEN]%s (reached)[/color]" % line
		lines.append(line)
	lines.append("...and so on every %d waves." % ENDLESS_MILESTONE_EVERY)

	return "\n".join(lines)
