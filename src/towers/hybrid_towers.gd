class_name HybridTowers


# Towers of two elements (docs/hybrid_towers.md). The first
# element is the "element" column of the tower table, the
# second one is in data/hybrid_towers.json. A hybrid counts
# as both elements: it needs both researched and effects for
# either element affect it.
#
# Purple hybrids need both elements at PURPLE_LEVEL, uniques
# at UNIQUE_LEVEL (or more if the cost asks for more). Unique
# hybrids are unlocked by winning a game with both elements at
# UNLOCK_LEVEL, one per win, see get_family_to_unlock().

const PURPLE_LEVEL: int = 10
const UNIQUE_LEVEL: int = 15
const UNLOCK_LEVEL: int = 10

# Random modes: chance after each wave per pair that qualifies,
# see TowerDistribution
const PURPLE_ROLL_CHANCE: float = 0.03
const PURPLE_ROLL_CHANCE_ADD: float = 0.005
const UNIQUE_ROLL_CHANCE: float = 0.02
# Attunement: damage and spell damage per wave on the map
const ATTUNEMENT_PER_WAVE: float = 0.01
const ATTUNEMENT_PER_WAVE_UNIQUE: float = 0.02
# The same for every hybrid, the Attunement ability
const ATTUNEMENT_ICON: String = "res://resources/icons/generic_icons/over_infinity.tres"
# Support hybrids: levels and Attunement make their support
# stronger, not their damage. Family id -> what grows, for the
# tooltip.
const SUPPORT_FAMILIES: Dictionary = {
	1028: "Soaked +0.5% per tower level and per wave of Attunement, and 1 more target every 15 waves of Attunement (up to 3)",
	1034: "Fey Blessing +2% stronger per tower level and per wave of Attunement",
	1061: "Clear Mind +2% stronger per tower level and per wave of Attunement",
}

const DATA_PATH: String = "res://data/hybrid_towers.json"

# Hybrids that spread their attacks spread them further with
# Attunement: every WAVES_PER_SPREAD waves, multishot towers
# get 1 more projectile (up to MAX_PROJECTILES, at least
# MIN_EXTRA_PROJECTILES more), bounce towers 1 more bounce and
# splash towers a bigger splash. See Tower._apply_attunement_spread().
const WAVES_PER_SPREAD: int = 15
const MAX_PROJECTILES: int = 5
const MIN_EXTRA_PROJECTILES: int = 2
const MAX_EXTRA_BOUNCES: int = 3
const SPLASH_PER_SPREAD: float = 0.1
const MAX_SPREAD_STEPS_SPLASH: int = 3
# Hybrid families with multishot. Not the Rainmaker, which
# grows its targets as a support tower in its behavior.
const MULTISHOT_FAMILIES: Array[int] = [1010, 1013, 1034, 1037, 1046]

# Tower id -> list of elements, see get_elements()
static var _elements_cache: Dictionary = {}
# Family id -> second element, see _get_second_elements()
static var _second_elements: Dictionary = {}


static func is_hybrid(tower_id: int) -> bool:
	return _get_second_elements().has(TowerProperties.get_family(tower_id))


static func is_hybrid_family(family_id: int) -> bool:
	return _get_second_elements().has(family_id)


# Both elements for a hybrid, the one element otherwise.
# NOTE: don't modify the returned list, it's cached
static func get_elements(tower_id: int) -> Array[Element.enm]:
	if _elements_cache.has(tower_id):
		return _elements_cache[tower_id]

	var elements: Array[Element.enm] = [TowerProperties.get_element(tower_id)]
	var family_id: int = TowerProperties.get_family(tower_id)
	if _get_second_elements().has(family_id):
		elements.append(_get_second_elements()[family_id])
	_elements_cache[tower_id] = elements

	return elements


static func has_element(tower_id: int, element: Element.enm) -> bool:
	return get_elements(tower_id).has(element)


# The lowest level both elements need, before the cost's own
# requirement
static func get_min_element_level(tower_id: int) -> int:
	if !is_hybrid(tower_id):
		return 0

	return UNIQUE_LEVEL if TowerProperties.get_rarity(tower_id) == Rarity.enm.UNIQUE else PURPLE_LEVEL


# "Fire + Ice", colored
static func get_elements_colored_string(tower_id: int) -> String:
	var parts: Array = get_elements(tower_id).map(func(element: Element.enm) -> String: return Element.convert_to_colored_string(element))

	return " + ".join(parts)


# Tier 1 tower ids of all hybrid families
static func get_first_tier_list() -> Array[int]:
	var result: Array[int] = []
	for family_id in _get_second_elements():
		var family: Array = TowerProperties.get_towers_in_family(family_id)
		if !family.is_empty():
			result.append(family[0])

	return result


# The unique hybrid family a win unlocks, or -1: the one of
# the two highest elements, both at UNLOCK_LEVEL or more, which
# isn't unlocked yet (the next best pair if it is). One per win.
static func get_family_to_unlock(element_levels: Dictionary, unlocked_families: Array) -> int:
	var best_family: int = -1
	var best_score: Vector2i = Vector2i(-1, -1)
	for tower_id in get_first_tier_list():
		var family_id: int = TowerProperties.get_family(tower_id)
		if TowerProperties.get_rarity(tower_id) != Rarity.enm.UNIQUE || unlocked_families.has(family_id):
			continue

		var levels: Array = get_elements(tower_id).map(func(element: Element.enm) -> int: return element_levels.get(element, 0))
		var lowest: int = mini(levels[0], levels[1])
		if lowest < UNLOCK_LEVEL:
			continue
#		The pair with the highest lower level wins, then the
#		highest sum, then the lowest family id
		var score: Vector2i = Vector2i(lowest, levels[0] + levels[1])
		if score > best_score:
			best_score = score
			best_family = family_id

	return best_family


static func _get_second_elements() -> Dictionary:
	if _second_elements.is_empty():
		var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(DATA_PATH))
		for key in data:
			if key.is_valid_int():
				_second_elements[key.to_int()] = Element.from_string(data[key])

	return _second_elements


static func get_attunement_per_wave(tower_id: int) -> float:
	if TowerProperties.get_rarity(tower_id) == Rarity.enm.UNIQUE:
		return ATTUNEMENT_PER_WAVE_UNIQUE
	else:
		return ATTUNEMENT_PER_WAVE


static func get_spread_steps(attunement: int) -> int:
	return attunement / WAVES_PER_SPREAD


static func has_multishot_spread(tower_id: int) -> bool:
	return MULTISHOT_FAMILIES.has(TowerProperties.get_family(tower_id))


static func get_projectile_count(base_count: int, attunement: int) -> int:
	var max_count: int = maxi(MAX_PROJECTILES, base_count + MIN_EXTRA_PROJECTILES)
	return mini(base_count + get_spread_steps(attunement), max_count)


static func get_extra_bounces(attunement: int) -> int:
	return mini(get_spread_steps(attunement), MAX_EXTRA_BOUNCES)


static func get_splash_bonus(attunement: int) -> float:
	return mini(get_spread_steps(attunement), MAX_SPREAD_STEPS_SPLASH) * SPLASH_PER_SPREAD


# The spread line of the Attunement text, empty for towers
# that don't spread their attacks
static func get_spread_text(tower_id: int, attunement: int) -> Array[String]:
	if has_multishot_spread(tower_id):
		var base_count: int = TowerProperties.get_multishot(tower_id)
		var max_count: int = maxi(MAX_PROJECTILES, base_count + MIN_EXTRA_PROJECTILES)
		var projectiles: int = get_projectile_count(base_count, attunement)
		return ["1 more projectile every %d waves of Attunement (up to %d projectiles)" % [WAVES_PER_SPREAD, max_count], "%d %s" % [projectiles, "projectile" if projectiles == 1 else "projectiles"]]
	elif !TowerProperties.get_bounce_attack(tower_id).is_empty():
		var extra: int = get_extra_bounces(attunement)
		return ["1 more bounce every %d waves of Attunement (up to %d more)" % [WAVES_PER_SPREAD, MAX_EXTRA_BOUNCES], "+%d %s" % [extra, "bounce" if extra == 1 else "bounces"]]
	elif !TowerProperties.get_splash_attack(tower_id).is_empty():
		return ["%s bigger splash every %d waves of Attunement (up to %s)" % [Utils.format_percent(SPLASH_PER_SPREAD, 0), WAVES_PER_SPREAD, Utils.format_percent(SPLASH_PER_SPREAD * MAX_SPREAD_STEPS_SPLASH, 0)], "+%s splash radius" % Utils.format_percent(get_splash_bonus(attunement), 0)]
	else:
		return []


static func is_support(tower_id: int) -> bool:
	return SUPPORT_FAMILIES.has(TowerProperties.get_family(tower_id))


static func get_support_growth_text(tower_id: int) -> String:
	return SUPPORT_FAMILIES.get(TowerProperties.get_family(tower_id), "")



# The Attunement ability's text: what the tower gains every
# wave it stays on the map, and what it has now
static func get_attunement_text(tower: Tower) -> String:
	var tower_id: int = tower.get_id()
	var stacks: int = tower.get_attunement()
	var text: String = "Every wave this tower stays on the map it gains a stack of Attunement. The stacks are kept through upgrades.\n \n[color=GOLD]Each stack:[/color]\n"

	var current_list: Array[String] = []
	if is_support(tower_id):
		text += get_support_growth_text(tower_id) + "\n"
		if TowerProperties.get_family(tower_id) == 1028:
			current_list.append("Soaked +%s" % Utils.format_percent(0.005 * stacks, 1))
			var extra_targets: int = mini(stacks / 15, 3)
			current_list.append("+%d %s" % [extra_targets, "target" if extra_targets == 1 else "targets"])
		else:
			current_list.append("+%s stronger" % Utils.format_percent(HybridTowerHelpers.SUPPORT_GROWTH * stacks, 0))
	else:
		var per_wave: float = get_attunement_per_wave(tower_id)
		text += "+%s damage and spell damage\n" % Utils.format_percent(per_wave, 0)
		current_list.append("+%s damage and spell damage" % Utils.format_percent(per_wave * stacks, 0))
		text += "Also counts as a tower level for the Level Bonus of its effects: chances, durations, auras and debuffs (not its ability damage)\n"

#	More projectiles, bounces or splash
	var spread: Array[String] = get_spread_text(tower_id, stacks)
	if !spread.is_empty():
		text += spread[0] + "\n"
		current_list.append(spread[1])

	text += " \n[color=GOLD]Now:[/color] %d %s\n%s" % [stacks, "stack" if stacks == 1 else "stacks", "\n".join(current_list)]

	return text
