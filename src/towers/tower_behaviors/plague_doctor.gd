extends TowerBehavior


# New tower: hits add a stack of Plague, which deals spell
# damage every second for each stack. When a plagued creep
# dies, its plague jumps to the creeps nearest to it.


var plague_bt: BuffType


func get_tier_stats() -> Dictionary:
	return {
		1: {damage_per_stack = 6, damage_per_stack_add = 0.25},
		2: {damage_per_stack = 20, damage_per_stack_add = 0.8},
		3: {damage_per_stack = 45, damage_per_stack_add = 1.8},
		4: {damage_per_stack = 80, damage_per_stack_add = 3.2},
	}

const PLAGUE_DURATION: float = 6.0
const MAX_STACKS: int = 10
const SPREAD_COUNT: int = 2
const SPREAD_RANGE: float = 300


func load_triggers(triggers: BuffType):
	triggers.add_event_on_damage(on_damage)


func tower_init():
	plague_bt = BuffType.new("plague_bt", PLAGUE_DURATION, 0, false, self)
	plague_bt.set_buff_icon("res://resources/icons/generic_icons/poison_gas.tres")
	plague_bt.set_buff_tooltip("Plague\nTakes spell damage every second for each stack. Spreads when the creep dies.")
	plague_bt.add_periodic_event(plague_bt_periodic, 1.0)
	plague_bt.add_event_on_death(plague_bt_on_death)


func on_damage(event: Event):
	add_plague(event.get_target(), 1)


func add_plague(target: Unit, stacks: int):
	var buff: Buff = target.get_buff_of_type(plague_bt)
	var active_stacks: int = buff.get_level() if buff != null else 0
	var new_stacks: int = mini(active_stacks + stacks, MAX_STACKS)

	buff = plague_bt.apply(tower, target, new_stacks)
	buff.set_displayed_stacks(new_stacks)


func plague_bt_periodic(event: Event):
	var buff: Buff = event.get_buff()
	var creep: Unit = buff.get_buffed_unit()
	var damage: float = (_stats.damage_per_stack + _stats.damage_per_stack_add * tower.get_level()) * buff.get_level()
	tower.do_spell_damage(creep, damage, tower.calc_spell_crit_no_bonus())


# The plague jumps to the nearest creeps with all its stacks
func plague_bt_on_death(event: Event):
	var buff: Buff = event.get_buff()
	var dead_creep: Unit = buff.get_buffed_unit()
	var stacks: int = buff.get_level()

	var nearby: Array = Utils.get_units_in_range(tower, TargetType.new(TargetType.CREEPS), dead_creep.get_position_wc3_2d(), SPREAD_RANGE)
	nearby.erase(dead_creep)
	Utils.sort_unit_list_by_distance(nearby, dead_creep.get_position_wc3_2d())

	for creep in nearby.slice(0, SPREAD_COUNT):
		add_plague(creep, stacks)
