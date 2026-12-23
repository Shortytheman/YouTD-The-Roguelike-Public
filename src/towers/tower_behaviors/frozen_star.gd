extends TowerBehavior


# Unique hybrid tower, Astral + Ice: every 12 seconds it stops
# time for every creep in range. Frozen creeps take more damage
# from this tower.


var frozen_bt: BuffType

const STOP_PERIOD: float = 12.0
const STOP_DURATION: float = 1.5
const FROZEN_MULTIPLIER: float = 1.5


func load_triggers(triggers: BuffType):
	triggers.add_periodic_event(stop_time, STOP_PERIOD)
	triggers.add_event_on_damage(on_damage)


func tower_init():
	frozen_bt = CbStun.new("frozen_star_bt", 0, 0, false, self)


func stop_time(_event: Event):
	var creeps: Array[Unit] = HybridTowerHelpers.creeps_in_range(tower, tower.get_range())
	if creeps.is_empty():
		return

	CombatLog.log_ability(tower, null, "Stop Time")
	Effect.create_simple_at_unit("res://src/effects/starfall_target.tscn", tower)
	for creep in creeps:
		frozen_bt.apply_only_timed(tower, creep, HybridTowerHelpers.grow_time(tower, STOP_DURATION) / 2 if HybridTowerHelpers.is_boss(creep) else HybridTowerHelpers.grow_time(tower, STOP_DURATION))
		Effect.create_simple_at_unit("res://src/effects/frost_armor_damage.tscn", creep)


func on_damage(event: Event):
	if event.get_target().get_buff_of_type(frozen_bt) != null:
		event.damage *= 1.0 + HybridTowerHelpers.grow(tower, FROZEN_MULTIPLIER - 1.0)
