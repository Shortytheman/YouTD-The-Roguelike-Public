class_name Ascension


# A tower at max level can ascend: it goes back to
# RESET_LEVEL and keeps a permanent bonus, picked from
# CHOICE_COUNT choices. Bonuses stay through upgrades and
# transforms, and a tower can ascend again every time it
# reaches max level.


enum Bonus {
	MIGHT,
	SORCERY,
	HASTE,
	PRECISION,
	RUIN,
	CLARITY,
	FORTUNE,
	GREED,
}

const RESET_LEVEL: int = 1
const CHOICE_COUNT: int = 3

const _NAMES: Dictionary = {
	Bonus.MIGHT: "Might",
	Bonus.SORCERY: "Sorcery",
	Bonus.HASTE: "Haste",
	Bonus.PRECISION: "Precision",
	Bonus.RUIN: "Ruin",
	Bonus.CLARITY: "Clarity",
	Bonus.FORTUNE: "Fortune",
	Bonus.GREED: "Greed",
}

const _ICONS: Dictionary = {
	Bonus.MIGHT: "res://resources/icons/generic_icons/mighty_force.tres",
	Bonus.SORCERY: "res://resources/icons/generic_icons/star_swirl.tres",
	Bonus.HASTE: "res://resources/icons/generic_icons/sprint.tres",
	Bonus.PRECISION: "res://resources/icons/generic_icons/root_tip.tres",
	Bonus.RUIN: "res://resources/icons/generic_icons/mine_explosion.tres",
	Bonus.CLARITY: "res://resources/icons/generic_icons/spell_book.tres",
	Bonus.FORTUNE: "res://resources/icons/generic_icons/holy_grail.tres",
	Bonus.GREED: "res://resources/icons/generic_icons/gold_bar.tres",
}

# Bonus -> [[modification type, value], ...]
const _MODS: Dictionary = {
	Bonus.MIGHT: [[ModificationType.enm.MOD_DAMAGE_ADD_PERC, 0.25]],
	Bonus.SORCERY: [[ModificationType.enm.MOD_SPELL_DAMAGE_DEALT, 0.25]],
	Bonus.HASTE: [[ModificationType.enm.MOD_ATTACKSPEED, 0.15]],
	Bonus.PRECISION: [[ModificationType.enm.MOD_ATK_CRIT_CHANCE, 0.05], [ModificationType.enm.MOD_SPELL_CRIT_CHANCE, 0.05]],
	Bonus.RUIN: [[ModificationType.enm.MOD_ATK_CRIT_DAMAGE, 0.5], [ModificationType.enm.MOD_SPELL_CRIT_DAMAGE, 0.5]],
	Bonus.CLARITY: [[ModificationType.enm.MOD_MANA_REGEN_PERC, 0.4]],
	Bonus.FORTUNE: [[ModificationType.enm.MOD_ITEM_CHANCE_ON_KILL, 0.15]],
	Bonus.GREED: [[ModificationType.enm.MOD_BOUNTY_RECEIVED, 0.3]],
}

const _TEXTS: Dictionary = {
	Bonus.MIGHT: "+25% attack damage",
	Bonus.SORCERY: "+25% spell damage",
	Bonus.HASTE: "+15% attack speed",
	Bonus.PRECISION: "+5% attack and spell crit chance",
	Bonus.RUIN: "+50% attack and spell crit damage",
	Bonus.CLARITY: "+40% mana regeneration",
	Bonus.FORTUNE: "+15% item chance",
	Bonus.GREED: "+30% bounty",
}


static func get_bonus_name(bonus: Bonus) -> String:
	return _NAMES[bonus]


static func get_bonus_text(bonus: Bonus) -> String:
	return _TEXTS[bonus]


static func get_bonus_icon(bonus: Bonus) -> String:
	return _ICONS[bonus]


# The same choices on every client: they only depend on the
# tower and how many times it has ascended
static func get_choices(tower: Tower) -> Array[Bonus]:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = hash([tower.get_uid(), tower.get_ascension_list().size()])
	var all: Array = Bonus.values()
	var choices: Array[Bonus] = []
	var count: int = get_choice_count(tower.get_player())
	while choices.size() < count:
		var bonus: Bonus = all.pop_at(rng.randi_range(0, all.size() - 1))
		choices.append(bonus)

	return choices


# The Ascendant worker gets more choices
static func get_choice_count(player: Player) -> int:
	return CHOICE_COUNT + player.get_builder().get_ascension_choice_bonus()


static func make_modifier(bonus_list: Array[int]) -> Modifier:
	var modifier: Modifier = Modifier.new()
	for bonus in bonus_list:
		for mod in _MODS[bonus]:
			modifier.add_modification(mod[0], mod[1], 0)

	return modifier


# "Might x2, Haste" for the tower's tooltip
static func get_summary(bonus_list: Array[int]) -> String:
	var counts: Dictionary = {}
	for bonus in bonus_list:
		counts[bonus] = counts.get(bonus, 0) + 1
	var parts: Array[String] = []
	for bonus in counts:
		var count: int = counts[bonus]
		parts.append("%s: %s%s" % [get_bonus_name(bonus), get_bonus_text(bonus), " (x%d)" % count if count > 1 else ""])

	return "\n".join(parts)
