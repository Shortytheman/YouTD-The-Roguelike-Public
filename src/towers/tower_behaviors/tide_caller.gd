extends TowerBehavior


# New tower: every few seconds a tide pulls the creeps near it
# back along their path and slows them. Bosses can't be pulled,
# they are only slowed.


var tide_bt: BuffType


func get_tier_stats() -> Dictionary:
	return {
		1: {pull_distance = 120, slow = 0.20},
		2: {pull_distance = 150, slow = 0.25},
		3: {pull_distance = 180, slow = 0.30},
		4: {pull_distance = 210, slow = 0.35},
	}

const TIDE_PERIOD: float = 8.0
const TIDE_RANGE: float = 600
const SLOW_DURATION: float = 2.0
const SLOW_ADD: float = 0.002


func load_triggers(triggers: BuffType):
	triggers.add_periodic_event(periodic, TIDE_PERIOD)


func tower_init():
	tide_bt = BuffType.new("tide_bt", SLOW_DURATION, 0, false, self)
	var tide_mod: Modifier = Modifier.new()
	tide_mod.add_modification(ModificationType.enm.MOD_MOVESPEED, -_stats.slow, -SLOW_ADD)
	tide_bt.set_buff_modifier(tide_mod)
	tide_bt.set_buff_icon("res://resources/icons/generic_icons/aquarius.tres")
	tide_bt.set_buff_tooltip("Tide\nPulled back by the tide and slowed.")


func periodic(_event: Event):
	var creeps: Iterate = Iterate.over_units_in_range_of_caster(tower, TargetType.new(TargetType.CREEPS), TIDE_RANGE)
	if creeps.count() == 0:
		return

	CombatLog.log_ability(tower, null, "Tide")
	while true:
		var creep: Creep = creeps.next()
		if creep == null:
			break

		var is_boss: bool = creep.get_size() >= CreepSize.enm.BOSS
		if !is_boss:
			creep.push_back_along_path(_stats.pull_distance)
		tide_bt.apply(tower, creep, tower.get_level())
		Effect.create_simple_at_unit("res://src/effects/crushing_wave.tscn", creep)
