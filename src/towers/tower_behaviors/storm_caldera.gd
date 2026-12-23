extends TowerBehavior


# Unique hybrid tower, Fire + Storm: attacks faster with every
# attack during a wave (starts over each wave). Every 20th
# attack drops a burning meteor wrapped in lightning.


var storm_bt: BuffType
var stunned_bt: BuffType

const SPEED_PER_ATTACK: float = 0.02
const MAX_STACKS: int = 30
const METEOR_EVERY: int = 20
const METEOR_RATIO: float = 6.0
const METEOR_RANGE: float = 350
const METEOR_STUN: float = 1.0

var _wave: int = -1
var _stacks: int = 0


func load_triggers(triggers: BuffType):
	triggers.add_event_on_attack(on_attack)


func tower_init():
	storm_bt = BuffType.new("caldera_storm_bt", 999, 0, true, self)
	var storm_mod: Modifier = Modifier.new()
	storm_mod.add_modification(ModificationType.enm.MOD_ATTACKSPEED, 0, SPEED_PER_ATTACK)
	storm_bt.set_buff_modifier(storm_mod)
	storm_bt.set_buff_icon("res://resources/icons/generic_icons/rolling_energy.tres")
	storm_bt.set_buff_tooltip("Building Storm\nAttacks faster with every attack this wave.")

	stunned_bt = CbStun.new("caldera_stunned_bt", 0, 0, false, self)


func on_attack(event: Event):
#	A new wave: the storm starts over
	var wave: int = tower.get_player().get_team().get_level()
	if wave != _wave:
		_wave = wave
		_stacks = 0

	_stacks = mini(_stacks + 1, HybridTowerHelpers.grow_stacks(tower, MAX_STACKS))
	var buff: Buff = storm_bt.apply(tower, tower, _stacks)
	if buff != null:
		buff.set_displayed_stacks(_stacks)

	tower.user_int += 1
	if tower.user_int % METEOR_EVERY != 0:
		return

	var target: Unit = event.get_target()
	CombatLog.log_ability(tower, target, "Meteor Bolt")
	Effect.create_simple_at_unit("res://src/effects/firelord_death_explode.tscn", target)
	Effect.create_simple_at_unit("res://src/effects/monsoon_bolt.tscn", target)
	var damage: float = tower.get_current_attack_damage_with_bonus() * METEOR_RATIO
	for creep in HybridTowerHelpers.creeps_near(tower, target.get_position_wc3_2d(), METEOR_RANGE):
		HybridTowerHelpers.spell(tower, creep, damage)
		stunned_bt.apply_only_timed(tower, creep, HybridTowerHelpers.grow_time(tower, METEOR_STUN) / 2 if HybridTowerHelpers.is_boss(creep) else HybridTowerHelpers.grow_time(tower, METEOR_STUN))
