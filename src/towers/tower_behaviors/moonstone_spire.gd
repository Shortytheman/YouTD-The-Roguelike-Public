extends TowerBehavior


# Hybrid tower, Astral + Ice: hits slow the creep, and a slowed
# creep gives more experience to the tower that kills it.


var moonlight_bt: BuffType


func get_tier_stats() -> Dictionary:
	return {
		1: {slow = 0.2},
		2: {slow = 0.25},
	}

const SLOW_DURATION: float = 2.0
const EXPERIENCE: float = 1.0


func load_triggers(triggers: BuffType):
	triggers.add_event_on_damage(on_damage)


func tower_init():
	moonlight_bt = BuffType.new("moonstone_light_bt", SLOW_DURATION, 0, false, self)
	var moonlight_mod: Modifier = Modifier.new()
	moonlight_mod.add_modification(ModificationType.enm.MOD_MOVESPEED, -_stats.slow, 0)
	moonlight_mod.add_modification(ModificationType.enm.MOD_EXP_GRANTED, EXPERIENCE, EXPERIENCE * HybridTowerHelpers.SUPPORT_GROWTH)
	moonlight_bt.set_buff_modifier(moonlight_mod)
	moonlight_bt.set_buff_icon("res://resources/icons/generic_icons/semi_closed_eye.tres")
	moonlight_bt.set_buff_tooltip("Moonlight\nSlowed, and gives more experience when killed.")


func on_damage(event: Event):
	moonlight_bt.apply_custom_timed(tower, event.get_target(), HybridTowerHelpers.growth(tower), HybridTowerHelpers.grow_time(tower, SLOW_DURATION))
