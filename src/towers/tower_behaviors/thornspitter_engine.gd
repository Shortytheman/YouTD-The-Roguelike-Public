extends TowerBehavior


# Hybrid tower, Iron + Nature: shoots several creeps at once
# (see the tower table) and poisons them, stacking. A creep
# that dies while poisoned gives extra gold.


var poison_bt: BuffType


func get_tier_stats() -> Dictionary:
	return {
		1: {gold = 2, max_stacks = 3},
		2: {gold = 3, max_stacks = 5},
	}

const POISON_RATIO: float = 0.3
const POISON_DURATION: float = 4.0
# One more gold for this many levels and waves of Attunement
const GROWTH_PER_GOLD: int = 20


func load_triggers(triggers: BuffType):
	triggers.add_event_on_damage(on_damage)


func tower_init():
	poison_bt = HybridTowerHelpers.make_dot_type("thorn_poison_bt", POISON_DURATION, "res://resources/icons/generic_icons/poison_gas.tres", "Gilded Thorns\nPoisoned. Gives extra gold if it dies like this.", self)
	poison_bt.add_event_on_death(poison_bt_on_death)


func on_damage(event: Event):
	HybridTowerHelpers.add_stacking_dot(poison_bt, tower, event.get_target(), event.damage * POISON_RATIO, POISON_DURATION, _stats.max_stacks)


func poison_bt_on_death(event: Event):
	var creep: Unit = event.get_buff().get_buffed_unit()
	tower.get_player().give_gold(_stats.gold + HybridTowerHelpers.growth(tower) / GROWTH_PER_GOLD, creep, true, true)
