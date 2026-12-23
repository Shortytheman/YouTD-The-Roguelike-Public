extends TowerBehavior


# Hybrid tower, Nature + Astral: attacks several creeps at once
# (see the tower table). Towers nearby gain more experience and
# attack faster.


var blessing_bt: BuffType


func get_tier_stats() -> Dictionary:
	return {
		1: {experience = 0.2, attack_speed = 0.1},
		2: {experience = 0.3, attack_speed = 0.15},
	}

const BLESSING_RANGE: float = 400


func load_triggers(triggers: BuffType):
	triggers.add_periodic_event(bless, 1.0)


func tower_init():
	blessing_bt = BuffType.new("moonpetal_blessing_bt", 1.5, 0, true, self)
	var blessing_mod: Modifier = Modifier.new()
	blessing_mod.add_modification(ModificationType.enm.MOD_EXP_RECEIVED, _stats.experience, _stats.experience * HybridTowerHelpers.SUPPORT_GROWTH)
	blessing_mod.add_modification(ModificationType.enm.MOD_ATTACKSPEED, _stats.attack_speed, _stats.attack_speed * HybridTowerHelpers.SUPPORT_GROWTH)
	blessing_bt.set_buff_modifier(blessing_mod)
	blessing_bt.set_buff_icon("res://resources/icons/generic_icons/angel_wings.tres")
	blessing_bt.set_buff_tooltip("Fey Blessing\nGains more experience and attacks faster.")


func bless(_event: Event):
	HybridTowerHelpers.buff_towers_in_range(tower, blessing_bt, BLESSING_RANGE, HybridTowerHelpers.growth(tower), 1.5)
