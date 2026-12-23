extends TowerBehavior


# Hybrid tower, Nature + Fire: hits burn the creep. A creep
# that dies while burning sets the closest creep on fire.


var burn_bt: BuffType

const BURN_RATIO: float = 0.4
const BURN_DURATION: float = 4.0
const SPREAD_RANGE: float = 300


func load_triggers(triggers: BuffType):
	triggers.add_event_on_damage(on_damage)


func tower_init():
	burn_bt = HybridTowerHelpers.make_dot_type("thicket_burn_bt", BURN_DURATION, "res://resources/icons/generic_icons/flame.tres", "Burning Thorns\nTakes fire damage every second.", self)
	burn_bt.add_event_on_death(burn_bt_on_death)


func on_damage(event: Event):
	HybridTowerHelpers.add_dot(burn_bt, tower, event.get_target(), event.damage * BURN_RATIO, BURN_DURATION)


func burn_bt_on_death(event: Event):
	var buff: Buff = event.get_buff()
	var dead: Unit = buff.get_buffed_unit()
	var nearby: Array[Unit] = HybridTowerHelpers.creeps_near(tower, dead.get_position_wc3_2d(), SPREAD_RANGE)
	nearby.erase(dead)
	if nearby.is_empty():
		return

	Utils.sort_unit_list_by_distance(nearby, dead.get_position_wc3_2d())
	var spread: Buff = burn_bt.apply_custom_timed(tower, nearby[0], 0, BURN_DURATION)
	if spread != null:
		spread.user_real = maxf(spread.user_real, buff.user_real)
	Effect.create_simple_at_unit("res://src/effects/small_flame_spawn.tscn", nearby[0])
