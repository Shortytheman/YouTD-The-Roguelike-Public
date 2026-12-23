extends TowerBehavior


# Hybrid tower, Fire + Iron: its shots splash (see the tower
# table) and burn. A crit that kills melts the creep into gold.


var burn_bt: BuffType
var crit_mark_bt: BuffType


func get_tier_stats() -> Dictionary:
	return {
		1: {gold = 3},
		2: {gold = 4},
	}

const BURN_RATIO: float = 0.3
const BURN_DURATION: float = 3.0
# One more gold for this many levels and waves of Attunement
const GROWTH_PER_GOLD: int = 20


func load_triggers(triggers: BuffType):
	triggers.add_event_on_damage(on_damage)
	triggers.add_event_on_kill(on_kill)


func tower_init():
	burn_bt = HybridTowerHelpers.make_dot_type("furnace_burn_bt", BURN_DURATION, "res://resources/icons/generic_icons/flame.tres", "Molten Shot\nTakes fire damage every second.", self)
	crit_mark_bt = BuffType.new("furnace_crit_mark_bt", 0.3, 0, false, self)
	crit_mark_bt.set_hidden()


func on_damage(event: Event):
	var target: Unit = event.get_target()
	HybridTowerHelpers.add_dot(burn_bt, tower, target, event.damage * BURN_RATIO, BURN_DURATION)
	if event.get_number_of_crits() > 0:
		crit_mark_bt.apply(tower, target, 0)


func on_kill(event: Event):
	var creep: Unit = event.get_target()
	if creep.get_buff_of_type(crit_mark_bt) != null:
		tower.get_player().give_gold(_stats.gold + HybridTowerHelpers.growth(tower) / GROWTH_PER_GOLD, creep, true, true)
