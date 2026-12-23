extends TowerBehavior


# Hybrid tower, Fire + Storm: attacks bounce (see the tower
# table) and every bounce explodes. Crits arc to more creeps.


const EXPLOSION_RATIO: float = 0.08
const EXPLOSION_RANGE: float = 150
const OVERHEAT_ARCS: int = 2
const OVERHEAT_RATIO: float = 0.5
const OVERHEAT_RANGE: float = 500


func load_triggers(triggers: BuffType):
	triggers.add_event_on_damage(on_damage)


func on_damage(event: Event):
	var target: Unit = event.get_target()
	if !event.is_main_target():
		Effect.create_simple_at_unit("res://src/effects/projectile_explosion_fire.tscn", target)
		HybridTowerHelpers.damage_around(tower, target.get_position_wc3_2d(), EXPLOSION_RANGE, event.damage * EXPLOSION_RATIO)

		return

	if event.get_number_of_crits() == 0:
		return

	CombatLog.log_ability(tower, target, "Overheat")
	var nearby: Array[Unit] = HybridTowerHelpers.creeps_near(tower, target.get_position_wc3_2d(), OVERHEAT_RANGE)
	nearby.erase(target)
	Utils.sort_unit_list_by_distance(nearby, target.get_position_wc3_2d())
	for creep in nearby.slice(0, OVERHEAT_ARCS):
		var lightning: InterpolatedSprite = InterpolatedSprite.create_from_unit_to_unit(InterpolatedSprite.LIGHTNING, target, creep)
		lightning.modulate = Color.ORANGE
		lightning.set_lifetime(0.3)
		HybridTowerHelpers.spell(tower, creep, event.damage * OVERHEAT_RATIO)
