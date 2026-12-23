extends TowerBehavior


# Unique hybrid tower, Nature + Fire: hits burn the creep, and
# every second each burning creep in range sets one more creep
# near it on fire. Creeps burned to death make it stronger.


var burn_bt: BuffType
var multiboard: MultiboardValues

const BURN_RATIO: float = 1.2
const BURN_DURATION: float = 4.0
const SPREAD_RANGE: float = 250
const BURNED_PER_PERCENT: int = 5
const MAX_GROWTH: int = 1000


func load_triggers(triggers: BuffType):
	triggers.add_event_on_damage(on_damage)
	triggers.add_periodic_event(wildfire, 1.0)


func tower_init():
	burn_bt = HybridTowerHelpers.make_dot_type("oak_burn_bt", BURN_DURATION, "res://resources/icons/generic_icons/flame.tres", "Wildfire\nTakes fire damage every second.", self)
	burn_bt.add_event_on_death(burn_bt_on_death)
	multiboard = MultiboardValues.new(1)
	multiboard.set_key(0, "Ash Growth")


func on_tower_details() -> MultiboardValues:
	multiboard.set_value(0, "+%d%%" % (mini(tower.user_int, MAX_GROWTH) / BURNED_PER_PERCENT))

	return multiboard


func on_damage(event: Event):
	HybridTowerHelpers.add_dot(burn_bt, tower, event.get_target(), event.damage * BURN_RATIO, BURN_DURATION)


func wildfire(_event: Event):
	var creeps: Array[Unit] = HybridTowerHelpers.creeps_in_range(tower, tower.get_range())
	var burning: Array = creeps.filter(func(creep: Unit) -> bool: return creep.get_buff_of_type(burn_bt) != null)
	for source in burning:
		var source_buff: Buff = source.get_buff_of_type(burn_bt)
		if source_buff == null:
			continue
		var nearby: Array[Unit] = HybridTowerHelpers.creeps_near(tower, source.get_position_wc3_2d(), SPREAD_RANGE)
		for creep in nearby:
			if creep.get_buff_of_type(burn_bt) != null:
				continue
			var spread: Buff = burn_bt.apply_custom_timed(tower, creep, 0, BURN_DURATION)
			if spread != null:
				spread.user_real = source_buff.user_real
			Effect.create_simple_at_unit("res://src/effects/small_flame_spawn.tscn", creep)
			break


func burn_bt_on_death(_event: Event):
	tower.user_int += 1
	if tower.user_int <= MAX_GROWTH && tower.user_int % BURNED_PER_PERCENT == 0:
		tower.modify_property(ModificationType.enm.MOD_DAMAGE_ADD_PERC, 0.01)
