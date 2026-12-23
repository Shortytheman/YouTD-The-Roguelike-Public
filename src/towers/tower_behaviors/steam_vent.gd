extends TowerBehavior


# Hybrid tower, Fire + Ice: hits chill the creep. Hitting a
# chilled creep bursts into scalding steam, which hits the
# creeps around it too.


var chill_bt: BuffType


func get_tier_stats() -> Dictionary:
	return {
		1: {shock_ratio = 0.25},
		2: {shock_ratio = 0.35},
	}

const CHILL_SLOW: float = 0.12
const CHILL_DURATION: float = 3.0
const STEAM_RANGE: float = 200


func load_triggers(triggers: BuffType):
	triggers.add_event_on_damage(on_damage)


func tower_init():
	chill_bt = BuffType.new("chill_bt", CHILL_DURATION, 0, false, self)
	var chill_mod: Modifier = Modifier.new()
	chill_mod.add_modification(ModificationType.enm.MOD_MOVESPEED, -CHILL_SLOW, 0)
	chill_bt.set_buff_modifier(chill_mod)
	chill_bt.set_buff_icon("res://resources/icons/generic_icons/azul_flake.tres")
	chill_bt.set_buff_tooltip("Chill\nSlowed. Hitting it again bursts into scalding steam.")


func on_damage(event: Event):
	var target: Unit = event.get_target()
	if target.get_buff_of_type(chill_bt) != null:
		CombatLog.log_ability(tower, target, "Thermal Shock")
		Effect.create_simple_at_unit("res://src/effects/cloud_of_fog_small.tscn", target)
		HybridTowerHelpers.damage_around(tower, target.get_position_wc3_2d(), STEAM_RANGE, event.damage * _stats.shock_ratio)

	chill_bt.apply_custom_timed(tower, target, 0, HybridTowerHelpers.grow_time(tower, CHILL_DURATION))
