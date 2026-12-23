class_name ParagonBonuses


# Paragon bonuses are permanent start bonuses which are
# bought with paragon points. Each bonus has ranks, and
# each rank gives a fixed amount. Rank costs increase so
# that maxing out bonuses takes many runs.
#
# Bonuses are applied at the start of a run through
# ActionSelectParagon, so all clients apply them the same
# way.

enum Category {
	OFFENSE,
	ECONOMY,
	UTILITY,
	DEFENSE,
}

const CATEGORY_NAMES: Dictionary = {
	Category.OFFENSE: "Offense",
	Category.ECONOMY: "Economy",
	Category.UTILITY: "Utility",
	Category.DEFENSE: "Defense",
}

# Bonus id -> definition.
# "mods": tower modifications per rank
# "value": per rank amount for non-modifier bonuses
# "format": text for the total bonus, %s is the total value
const BONUSES: Dictionary = {
	"damage": {
		"name": "Damage",
		"category": Category.OFFENSE,
		"max_rank": 50,
		"mods": {ModificationType.enm.MOD_DAMAGE_BASE_PERC: 0.01},
		"format": "+%s%% tower base damage",
		"display_per_rank": 1.0,
	},
	"attack_speed": {
		"name": "Attack Speed",
		"category": Category.OFFENSE,
		"max_rank": 50,
		"mods": {ModificationType.enm.MOD_ATTACKSPEED: 0.005},
		"format": "+%s%% tower attack speed",
		"display_per_rank": 0.5,
	},
	"crit_chance": {
		"name": "Critical Chance",
		"category": Category.OFFENSE,
		"max_rank": 40,
		"mods": {ModificationType.enm.MOD_ATK_CRIT_CHANCE: 0.0025, ModificationType.enm.MOD_SPELL_CRIT_CHANCE: 0.0025},
		"format": "+%s%% attack and spell crit chance",
		"display_per_rank": 0.25,
	},
	"spell_damage": {
		"name": "Spell Damage",
		"category": Category.OFFENSE,
		"max_rank": 50,
		"mods": {ModificationType.enm.MOD_SPELL_DAMAGE_DEALT: 0.01},
		"format": "+%s%% spell damage",
		"display_per_rank": 1.0,
	},
	"start_gold": {
		"name": "Starting Gold",
		"category": Category.ECONOMY,
		"max_rank": 40,
		"value": 15,
		"format": "+%s gold at the start of a run",
		"display_per_rank": 15.0,
	},
	"start_tomes": {
		"name": "Starting Tomes",
		"category": Category.ECONOMY,
		"max_rank": 30,
		"value": 3,
		"format": "+%s knowledge tomes at the start of a run",
		"display_per_rank": 3.0,
	},
	"bounty": {
		"name": "Bounty",
		"category": Category.ECONOMY,
		"max_rank": 30,
		"mods": {ModificationType.enm.MOD_BOUNTY_RECEIVED: 0.01},
		"format": "+%s%% gold from kills",
		"display_per_rank": 1.0,
	},
	"item_chance": {
		"name": "Item Chance",
		"category": Category.ECONOMY,
		"max_rank": 30,
		"mods": {ModificationType.enm.MOD_ITEM_CHANCE_ON_KILL: 0.01},
		"format": "+%s%% item drop chance",
		"display_per_rank": 1.0,
	},
	"food_cap": {
		"name": "Logistics",
		"category": Category.UTILITY,
		"max_rank": 20,
		"value": 1,
		"format": "+%s food cap (more towers)",
		"display_per_rank": 1.0,
	},
	"tower_exp": {
		"name": "Tower Experience",
		"category": Category.UTILITY,
		"max_rank": 50,
		"mods": {ModificationType.enm.MOD_EXP_RECEIVED: 0.01},
		"format": "+%s%% tower experience gained",
		"display_per_rank": 1.0,
	},
	"trigger_chance": {
		"name": "Fortune",
		"category": Category.UTILITY,
		"max_rank": 30,
		"mods": {ModificationType.enm.MOD_TRIGGER_CHANCES: 0.005},
		"format": "+%s%% chance for tower abilities to trigger",
		"display_per_rank": 0.5,
	},
	"mana": {
		"name": "Mana",
		"category": Category.UTILITY,
		"max_rank": 40,
		"mods": {ModificationType.enm.MOD_MANA_PERC: 0.01, ModificationType.enm.MOD_MANA_REGEN_PERC: 0.01},
		"format": "+%s%% tower mana and mana regeneration",
		"display_per_rank": 1.0,
	},
	"lives": {
		"name": "Fortified Portal",
		"category": Category.DEFENSE,
		"max_rank": 25,
		"value": 2,
		"format": "+%s%% portal lives",
		"display_per_rank": 2.0,
	},
	"boss_damage": {
		"name": "Boss Slayer",
		"category": Category.DEFENSE,
		"max_rank": 40,
		"mods": {ModificationType.enm.MOD_DMG_TO_BOSS: 0.01},
		"format": "+%s%% damage to bosses",
		"display_per_rank": 1.0,
	},
	"champion_damage": {
		"name": "Champion Slayer",
		"category": Category.DEFENSE,
		"max_rank": 40,
		"mods": {ModificationType.enm.MOD_DMG_TO_CHAMPION: 0.01},
		"format": "+%s%% damage to champions",
		"display_per_rank": 1.0,
	},
}


# Cost of buying the next rank when the bonus is at
# current_rank. First 10 ranks cost 1 point, next 10 cost 2
# points and so on.
static func get_rank_cost(current_rank: int) -> int:
	return 1 + current_rank / 10


static func get_max_rank(bonus_id: String) -> int:
	return BONUSES[bonus_id]["max_rank"]


static func get_bonus_ids_for_category(category: Category) -> Array[String]:
	var result: Array[String] = []
	for bonus_id in BONUSES.keys():
		if BONUSES[bonus_id]["category"] == category:
			result.append(bonus_id)

	return result


# Returns text for the total bonus at given rank
static func get_bonus_text(bonus_id: String, rank: int) -> String:
	var bonus: Dictionary = BONUSES[bonus_id]
	var total: float = bonus["display_per_rank"] * rank
	var total_string: String = str(snappedf(total, 0.01)).trim_suffix(".0")

	return bonus["format"] % total_string


# Removes invalid bonus ids and clamps ranks. Used for data
# loaded from save files and received over the network.
static func sanitize_ranks(ranks: Dictionary) -> Dictionary:
	var result: Dictionary = {}

	for bonus_id in ranks.keys():
		var id_string: String = str(bonus_id)
		if !BONUSES.has(id_string):
			continue

		var rank: int = clampi(int(ranks[bonus_id]), 0, get_max_rank(id_string))
		if rank > 0:
			result[id_string] = rank

	return result


static func generate_modifier(ranks: Dictionary) -> Modifier:
	var modifier: Modifier = Modifier.new()

#	NOTE: iterate in a fixed order so that all clients
#	generate the same modifier
	var bonus_id_list: Array = ranks.keys()
	bonus_id_list.sort()

	for bonus_id in bonus_id_list:
		var bonus: Dictionary = BONUSES[bonus_id]
		if !bonus.has("mods"):
			continue

		var rank: int = ranks[bonus_id]
		var mods: Dictionary = bonus["mods"]
		for mod_type in mods.keys():
			modifier.add_modification(mod_type, mods[mod_type] * rank, 0.0)

	return modifier


# Applies non-modifier bonuses to the player. Called once
# at the start of a run.
static func apply_start_bonuses(player: Player, ranks: Dictionary):
	var gold_rank: int = ranks.get("start_gold", 0)
	if gold_rank > 0:
		player.add_gold(BONUSES["start_gold"]["value"] * gold_rank)

	var tomes_rank: int = ranks.get("start_tomes", 0)
	if tomes_rank > 0:
		player.add_tomes(BONUSES["start_tomes"]["value"] * tomes_rank)

	var food_rank: int = ranks.get("food_cap", 0)
	if food_rank > 0:
		player.modify_food_cap(BONUSES["food_cap"]["value"] * food_rank)

	var lives_rank: int = ranks.get("lives", 0)
	if lives_rank > 0:
		player.get_team().modify_lives(BONUSES["lives"]["value"] * lives_rank)
