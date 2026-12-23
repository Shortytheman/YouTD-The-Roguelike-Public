extends TowerBehavior


# Unique hybrid tower, Ice + Storm: every 8 seconds a blizzard
# sits on the densest group of creeps, lightning striking and
# freezing creeps in it. The tower attacks faster for every
# slowed creep in range.


var frozen_bt: BuffType
var feed_bt: BuffType

const BLIZZARD_PERIOD: float = 8.0
const BLIZZARD_DURATION: float = 4.0
const BLIZZARD_TICK: float = 0.4
const BLIZZARD_RADIUS: float = 350
const STRIKE_RATIO: float = 0.4
const STRIKE_FREEZE: float = 0.3
const SPEED_PER_SLOWED: float = 0.04
const MAX_SLOWED: int = 10

var _blizzard_center: Vector2
var _blizzard_ticks_left: int = 0


func load_triggers(triggers: BuffType):
	triggers.add_periodic_event(start_blizzard, BLIZZARD_PERIOD)
	triggers.add_periodic_event(blizzard_tick, BLIZZARD_TICK)
	triggers.add_periodic_event(count_slowed, 1.0)


func tower_init():
	frozen_bt = CbStun.new("blizzard_frozen_bt", 0, 0, false, self)
	feed_bt = BuffType.new("blizzard_feed_bt", 1.5, 0, true, self)
	var feed_mod: Modifier = Modifier.new()
	feed_mod.add_modification(ModificationType.enm.MOD_ATTACKSPEED, 0, SPEED_PER_SLOWED)
	feed_bt.set_buff_modifier(feed_mod)
	feed_bt.set_buff_icon("res://resources/icons/generic_icons/rolling_energy.tres")
	feed_bt.set_buff_tooltip("Storm Feeds on Cold\nAttacks faster for every slowed creep in range.")


func start_blizzard(_event: Event):
	var center_creep: Unit = HybridTowerHelpers.densest_creep(tower, tower.get_range(), BLIZZARD_RADIUS)
	if center_creep == null:
		return

	CombatLog.log_ability(tower, center_creep, "Blizzard")
	_blizzard_center = center_creep.get_position_wc3_2d()
	_blizzard_ticks_left = int(BLIZZARD_DURATION / BLIZZARD_TICK)
	Effect.create_simple("res://src/effects/cloud_of_fog_cycle.tscn", _blizzard_center)


func blizzard_tick(_event: Event):
	if _blizzard_ticks_left <= 0:
		return
	_blizzard_ticks_left -= 1

	var creeps: Array[Unit] = HybridTowerHelpers.creeps_near(tower, _blizzard_center, BLIZZARD_RADIUS)
	if creeps.is_empty():
		return

	var target: Unit = creeps[Globals.synced_rng.randi_range(0, creeps.size() - 1)]
	Effect.create_simple_at_unit("res://src/effects/monsoon_bolt.tscn", target)
	HybridTowerHelpers.spell(tower, target, tower.get_current_attack_damage_with_bonus() * STRIKE_RATIO)
	frozen_bt.apply_only_timed(tower, target, HybridTowerHelpers.grow_time(tower, STRIKE_FREEZE))


func count_slowed(_event: Event):
	var count: int = 0
	for creep in HybridTowerHelpers.creeps_in_range(tower, tower.get_range()):
		if HybridTowerHelpers.is_slowed(creep):
			count += 1
	count = mini(count, HybridTowerHelpers.grow_stacks(tower, MAX_SLOWED))
	if count > 0:
		feed_bt.apply_custom_timed(tower, tower, count, 1.5)
