extends TowerBehavior


# Hybrid tower, Darkness + Ice: hits slow the creep, and while
# slowed by it the creep takes more damage from Darkness
# towers.


var grave_bt: BuffType


func get_tier_stats() -> Dictionary:
	return {
		1: {darkness_damage = 0.15},
		2: {darkness_damage = 0.22},
	}

const SLOW: float = 0.15
const SLOW_DURATION: float = 3.0


func load_triggers(triggers: BuffType):
	triggers.add_event_on_damage(on_damage)


func tower_init():
	grave_bt = BuffType.new("rime_grave_bt", SLOW_DURATION, 0, false, self)
	var grave_mod: Modifier = Modifier.new()
	grave_mod.add_modification(ModificationType.enm.MOD_MOVESPEED, -SLOW, 0)
	grave_mod.add_modification(ModificationType.enm.MOD_DMG_FROM_DARKNESS, _stats.darkness_damage, _stats.darkness_damage * HybridTowerHelpers.SUPPORT_GROWTH)
	grave_bt.set_buff_modifier(grave_mod)
	grave_bt.set_buff_icon("res://resources/icons/generic_icons/azul_flake.tres")
	grave_bt.set_buff_tooltip("Grave Cold\nSlowed, and takes more damage from Darkness towers.")


func on_damage(event: Event):
	grave_bt.apply_custom_timed(tower, event.get_target(), HybridTowerHelpers.growth(tower), HybridTowerHelpers.grow_time(tower, SLOW_DURATION))
