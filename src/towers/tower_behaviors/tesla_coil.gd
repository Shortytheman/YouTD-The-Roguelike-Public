extends TowerBehavior


# Hybrid tower, Storm + Iron: attacks chain (see the tower
# table). Every 5th attack is overcharged: more damage, and
# it arcs to more creeps.


const OVERCHARGE_EVERY: int = 5
const OVERCHARGE_MULTIPLIER: float = 1.5
const EXTRA_ARCS: int = 2
const EXTRA_ARC_RATIO: float = 0.5
const EXTRA_ARC_RANGE: float = 500

var _overcharged: bool = false


func load_triggers(triggers: BuffType):
	triggers.add_event_on_attack(on_attack)
	triggers.add_event_on_damage(on_damage)


func on_attack(_event: Event):
	tower.user_int += 1
	_overcharged = tower.user_int % OVERCHARGE_EVERY == 0


func on_damage(event: Event):
	if !_overcharged || !event.is_main_target():
		return
	_overcharged = false

	var target: Unit = event.get_target()
	CombatLog.log_ability(tower, target, "Overcharge")
	event.damage *= 1.0 + HybridTowerHelpers.grow(tower, OVERCHARGE_MULTIPLIER - 1.0)

	var nearby: Array[Unit] = HybridTowerHelpers.creeps_near(tower, target.get_position_wc3_2d(), EXTRA_ARC_RANGE)
	nearby.erase(target)
	Utils.sort_unit_list_by_distance(nearby, target.get_position_wc3_2d())
	for creep in nearby.slice(0, EXTRA_ARCS):
		var lightning: InterpolatedSprite = InterpolatedSprite.create_from_unit_to_unit(InterpolatedSprite.LIGHTNING, target, creep)
		lightning.set_lifetime(0.3)
		HybridTowerHelpers.spell(tower, creep, event.damage * EXTRA_ARC_RATIO)
