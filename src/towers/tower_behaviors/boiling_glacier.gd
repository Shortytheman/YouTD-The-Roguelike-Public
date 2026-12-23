extends TowerBehavior


# Unique hybrid tower, Fire + Ice: every 4th attack is a Frost
# Shard that stuns, every other 4th a Magma Bolt that burns. A
# creep that is stunned and burning at once takes extra damage
# from this tower (Shatter).


var frozen_bt: BuffType
var burn_bt: BuffType

const SHARD_RANGE: float = 250
const SHARD_STUN: float = 0.6
const MAGMA_RANGE: float = 300
const BURN_RATIO: float = 0.6
const BURN_DURATION: float = 3.0
const SHATTER_MULTIPLIER: float = 2.5


func load_triggers(triggers: BuffType):
	triggers.add_event_on_attack(on_attack)
	triggers.add_event_on_damage(on_damage)


func tower_init():
	frozen_bt = CbStun.new("glacier_frozen_bt", 0, 0, false, self)
	burn_bt = HybridTowerHelpers.make_dot_type("glacier_burn_bt", BURN_DURATION, "res://resources/icons/generic_icons/flame.tres", "Magma Burn\nTakes fire damage every second.", self)


func on_attack(event: Event):
	tower.user_int += 1
	if tower.user_int % 4 != 0:
		return

	var target: Unit = event.get_target()
	var damage: float = tower.get_current_attack_damage_with_bonus()
	var center: Vector2 = target.get_position_wc3_2d()
	if tower.user_int % 8 == 4:
		CombatLog.log_ability(tower, target, "Frost Shard")
		Effect.create_simple_at_unit("res://src/effects/frost_armor_damage.tscn", target)
		for creep in HybridTowerHelpers.creeps_near(tower, center, SHARD_RANGE):
			HybridTowerHelpers.spell(tower, creep, damage)
			frozen_bt.apply_only_timed(tower, creep, HybridTowerHelpers.grow_time(tower, SHARD_STUN) / 2 if HybridTowerHelpers.is_boss(creep) else HybridTowerHelpers.grow_time(tower, SHARD_STUN))
	else:
		CombatLog.log_ability(tower, target, "Magma Bolt")
		Effect.create_simple_at_unit("res://src/effects/firelord_death_explode.tscn", target)
		for creep in HybridTowerHelpers.creeps_near(tower, center, MAGMA_RANGE):
			HybridTowerHelpers.spell(tower, creep, damage)
			HybridTowerHelpers.add_dot(burn_bt, tower, creep, damage * BURN_RATIO, BURN_DURATION)


func on_damage(event: Event):
	var target: Unit = event.get_target()
	if target.get_buff_of_type(frozen_bt) != null && target.get_buff_of_type(burn_bt) != null:
		event.damage *= 1.0 + HybridTowerHelpers.grow(tower, SHATTER_MULTIPLIER - 1.0)
