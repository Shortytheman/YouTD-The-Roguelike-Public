extends TowerBehavior


# Unique hybrid tower, Nature + Astral: roots every creep the
# first time it comes into range. When a new wave starts,
# towers nearby gain experience.


var rooted_bt: BuffType

# Same as the attack range in the tower table
const ROOT_RANGE: float = 1000
const ROOT_DURATION: float = 0.8
const GIFT_RANGE: float = 500
const GIFT_EXPERIENCE: float = 50

# Creeps rooted already, see on_unit_in_range()
var _rooted: Array = []
var _wave: int = -1


func load_triggers(triggers: BuffType):
	triggers.add_event_on_unit_comes_in_range(on_unit_in_range, ROOT_RANGE, TargetType.new(TargetType.CREEPS))
	triggers.add_periodic_event(check_wave, 1.0)


func tower_init():
	rooted_bt = CbStun.new("world_tree_rooted_bt", 0, 0, false, self)


func on_unit_in_range(event: Event):
	var creep: Unit = event.get_target()
	if _rooted.has(creep):
		return

	_rooted = _rooted.filter(func(other) -> bool: return is_instance_valid(other))
	_rooted.append(creep)
	rooted_bt.apply_only_timed(tower, creep, HybridTowerHelpers.grow_time(tower, ROOT_DURATION) / 2 if HybridTowerHelpers.is_boss(creep) else HybridTowerHelpers.grow_time(tower, ROOT_DURATION))
	Effect.create_simple_at_unit("res://src/effects/roots.tscn", creep)


func check_wave(_event: Event):
	var wave: int = tower.get_player().get_team().get_level()
	if _wave == -1:
		_wave = wave

		return
	if wave == _wave:
		return
	_wave = wave

	CombatLog.log_ability(tower, null, "Gift of Ages")
	var towers: Array[Unit] = Utils.get_units_in_range(tower, TargetType.new(TargetType.TOWERS), tower.get_position_wc3_2d(), GIFT_RANGE)
	for target in towers:
		target.add_exp(GIFT_EXPERIENCE * (1.0 + HybridTowerHelpers.SUPPORT_GROWTH * HybridTowerHelpers.growth(tower)))
