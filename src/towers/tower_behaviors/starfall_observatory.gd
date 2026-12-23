extends TowerBehavior


# New unique tower: every few seconds a meteor falls on the
# creep with the most health in range, dealing a part of its
# current health plus flat spell damage, and some damage around
# it. Made for bosses and champions.


const METEOR_PERIOD: float = 6.0
const METEOR_RANGE: float = 1000
const HEALTH_RATIO: float = 0.04
const HEALTH_RATIO_BOSS: float = 0.015
# The health part deals at most this many times the flat damage
const MAX_HEALTH_DAMAGE_RATIO: float = 4.0
const FLAT_DAMAGE: float = 6000
const FLAT_DAMAGE_ADD: float = 240
const SPLASH_RANGE: float = 250
const SPLASH_RATIO: float = 0.5


func load_triggers(triggers: BuffType):
	triggers.add_periodic_event(periodic, METEOR_PERIOD)


func periodic(_event: Event):
	var creeps: Iterate = Iterate.over_units_in_range_of_caster(tower, TargetType.new(TargetType.CREEPS), METEOR_RANGE)
	var target: Creep = null
	while true:
		var next: Creep = creeps.next()
		if next == null:
			break
		if target == null || next.get_health() > target.get_health():
			target = next
	if target == null:
		return

	CombatLog.log_ability(tower, target, "Starfall")
	var is_boss: bool = target.get_size() >= CreepSize.enm.BOSS
	var flat_damage: float = FLAT_DAMAGE + FLAT_DAMAGE_ADD * tower.get_level()
	var health_damage: float = minf(target.get_health() * (HEALTH_RATIO_BOSS if is_boss else HEALTH_RATIO), flat_damage * MAX_HEALTH_DAMAGE_RATIO)
	Effect.create_simple_at_unit("res://src/effects/firelord_death_explode.tscn", target)
	tower.do_spell_damage(target, health_damage + flat_damage, tower.calc_spell_crit_no_bonus())

	var nearby: Array = Utils.get_units_in_range(tower, TargetType.new(TargetType.CREEPS), target.get_position_wc3_2d(), SPLASH_RANGE)
	for creep in nearby:
		if creep != target:
			tower.do_spell_damage(creep, flat_damage * SPLASH_RATIO, tower.calc_spell_crit_no_bonus())
