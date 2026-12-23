extends TowerBehavior


# Hybrid tower, Darkness + Fire: hits curse the creep (it takes
# more damage) and burn it. The burn is stronger on cursed
# creeps.


var curse_bt: BuffType
var burn_bt: BuffType


func get_tier_stats() -> Dictionary:
	return {
		1: {curse = 0.1},
		2: {curse = 0.14},
	}

const CURSE_DURATION: float = 4.0
const BURN_RATIO: float = 0.4
const BURN_DURATION: float = 4.0
const DAMNATION_MULTIPLIER: float = 1.5


func load_triggers(triggers: BuffType):
	triggers.add_event_on_damage(on_damage)


func tower_init():
	curse_bt = BuffType.new("hellfire_curse_bt", CURSE_DURATION, 0, false, self)
	var curse_mod: Modifier = Modifier.new()
	curse_mod.add_modification(ModificationType.enm.MOD_ATK_DAMAGE_RECEIVED, _stats.curse, _stats.curse * HybridTowerHelpers.SUPPORT_GROWTH)
	curse_mod.add_modification(ModificationType.enm.MOD_SPELL_DAMAGE_RECEIVED, _stats.curse, _stats.curse * HybridTowerHelpers.SUPPORT_GROWTH)
	curse_bt.set_buff_modifier(curse_mod)
	curse_bt.set_buff_icon("res://resources/icons/generic_icons/omega.tres")
	curse_bt.set_buff_tooltip("Hellfire Curse\nTakes more damage.")

	burn_bt = HybridTowerHelpers.make_dot_type("hellfire_burn_bt", BURN_DURATION, "res://resources/icons/generic_icons/flame.tres", "Hellfire\nTakes fire damage every second.", self)


func on_damage(event: Event):
	var target: Unit = event.get_target()
	var cursed: bool = target.get_buff_of_type(curse_bt) != null
	var burn: float = event.damage * BURN_RATIO * (DAMNATION_MULTIPLIER if cursed else 1.0)
	curse_bt.apply(tower, target, HybridTowerHelpers.growth(tower))
	HybridTowerHelpers.add_dot(burn_bt, tower, target, burn, BURN_DURATION)
