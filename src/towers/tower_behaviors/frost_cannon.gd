extends TowerBehavior


# Hybrid tower, Ice + Iron: its shells splash (see the tower
# table) and slow every creep they hit. Hits deal more damage
# the more the creep is slowed.


var cold_bt: BuffType


func get_tier_stats() -> Dictionary:
	return {
		1: {brittle = 1.5},
		2: {brittle = 2.0},
	}

const SLOW: float = 0.15
const SLOW_DURATION: float = 2.0


func load_triggers(triggers: BuffType):
	triggers.add_event_on_damage(on_damage)


func tower_init():
	cold_bt = BuffType.new("cryo_shell_bt", SLOW_DURATION, 0, false, self)
	var cold_mod: Modifier = Modifier.new()
	cold_mod.add_modification(ModificationType.enm.MOD_MOVESPEED, -SLOW, 0)
	cold_bt.set_buff_modifier(cold_mod)
	cold_bt.set_buff_icon("res://resources/icons/generic_icons/azul_flake.tres")
	cold_bt.set_buff_tooltip("Cryo Shell\nSlowed.")


func on_damage(event: Event):
	var target: Unit = event.get_target()
#	NOTE: brittle 1.5 on a creep slowed by 40% is +60% damage
	event.damage *= 1.0 + HybridTowerHelpers.grow(tower, _stats.brittle) * HybridTowerHelpers.slow_fraction(target)
	cold_bt.apply_custom_timed(tower, target, 0, HybridTowerHelpers.grow_time(tower, SLOW_DURATION))
