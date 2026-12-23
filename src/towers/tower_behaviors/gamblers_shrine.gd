extends TowerBehavior


# New tower: creeps it kills sometimes pay out a prize: gold,
# a knowledge tome, or an extra item drop.


func get_tier_stats() -> Dictionary:
	return {
		1: {gold = 6, gold_add = 0.3},
		2: {gold = 15, gold_add = 0.75},
		3: {gold = 30, gold_add = 1.5},
		4: {gold = 50, gold_add = 2.5},
	}

const GOLD_CHANCE: float = 0.08
const TOME_CHANCE: float = 0.03
const ITEM_CHANCE: float = 0.015
const CHANCE_ADD: float = 0.0002


func load_triggers(triggers: BuffType):
	triggers.add_event_on_kill(on_kill)


func on_kill(event: Event):
	var creep: Creep = event.get_target()
	var level: int = tower.get_level()
	var player: Player = tower.get_player()

	if tower.calc_chance(GOLD_CHANCE + CHANCE_ADD * level):
		CombatLog.log_ability(tower, creep, "Jackpot: gold")
		player.give_gold(_stats.gold + _stats.gold_add * level, creep, true, true)

	if tower.calc_chance(TOME_CHANCE + CHANCE_ADD * level):
		CombatLog.log_ability(tower, creep, "Jackpot: tome")
		player.add_tomes(1)
		player.display_floating_text("+1 tome", creep, Color.LIGHT_BLUE)

	if tower.calc_chance(ITEM_CHANCE + CHANCE_ADD * level):
		CombatLog.log_ability(tower, creep, "Jackpot: item")
		creep.drop_item(tower, true)
