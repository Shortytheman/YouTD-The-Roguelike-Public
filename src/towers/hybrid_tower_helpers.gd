class_name HybridTowerHelpers


# Shared pieces of the hybrid tower behaviors
# (docs/hybrid_towers.md)


const TOWERS: int = TargetType.TOWERS
const CREEPS: int = TargetType.CREEPS
# Abilities grow this much stronger per tower level, see spell()
const LEVEL_SCALING: float = 0.03
# Auras and debuffs (not slows) grow this part of their base
# value per growth() stack
const SUPPORT_GROWTH: float = 0.02
# Durations of slows, roots, stuns and freezes grow this part
# per growth() stack, see grow_time()
const TIME_GROWTH: float = 0.01
# Stack limits grow by 1 for this many growth() stacks
const STACKS_PER_EXTRA_STACK: int = 10


# Tower level plus Attunement: the buff level of hybrid auras
# and debuffs, see SUPPORT_GROWTH
static func growth(tower: Tower) -> int:
	return tower.get_level() + tower.get_attunement()


# A chance, multiplier or bonus, grown by the tower's level and
# Attunement
static func grow(tower: Tower, value: float) -> float:
	return value * (1.0 + SUPPORT_GROWTH * growth(tower))


# A duration, grown by the tower's level and Attunement
static func grow_time(tower: Tower, seconds: float) -> float:
	return seconds * (1.0 + TIME_GROWTH * growth(tower))


# A stack limit, grown by the tower's level and Attunement
static func grow_stacks(tower: Tower, max_stacks: int) -> int:
	return max_stacks + growth(tower) / STACKS_PER_EXTRA_STACK


# 1.0 at level 0, more for every tower level
static func level_scale(tower: Unit) -> float:
	return 1.0 + LEVEL_SCALING * tower.get_level()


# Ability spell damage of a hybrid tower, which grows with the
# tower's level
static func spell(tower: Unit, target: Unit, damage: float):
	tower.do_spell_damage(target, damage * level_scale(tower), tower.calc_spell_crit_no_bonus())


static func creeps_near(tower: Tower, center: Vector2, radius: float) -> Array[Unit]:
	return Utils.get_units_in_range(tower, TargetType.new(CREEPS), center, radius)


static func creeps_in_range(tower: Tower, radius: float) -> Array[Unit]:
	return creeps_near(tower, tower.get_position_wc3_2d(), radius)


static func is_boss(creep: Unit) -> bool:
	return creep is Creep && (creep as Creep).get_size() >= CreepSize.enm.BOSS


static func is_slowed(creep: Unit) -> bool:
	return creep is Creep && (creep as Creep).get_current_movespeed() < creep.get_base_movespeed() - 0.5


# 0.3 for a creep that walks 30% slower than normal
static func slow_fraction(creep: Unit) -> float:
	if !(creep is Creep) || creep.get_base_movespeed() <= 0:
		return 0.0

	return clampf(1.0 - (creep as Creep).get_current_movespeed() / creep.get_base_movespeed(), 0.0, 1.0)


# Gives every tower of any player within radius the buff, for
# a little longer than the period it's given again in
static func buff_towers_in_range(tower: Tower, buff_type: BuffType, radius: float, level: int, duration: float):
	var towers: Array[Unit] = Utils.get_units_in_range(tower, TargetType.new(TOWERS), tower.get_position_wc3_2d(), radius)
	for target in towers:
		buff_type.apply_custom_timed(tower, target, level, duration)


# The creep in range with the most other creeps around it
static func densest_creep(tower: Tower, radius: float, group_radius: float) -> Unit:
	var creeps: Array[Unit] = creeps_in_range(tower, radius)
	var best: Unit = null
	var best_count: int = -1
	for creep in creeps:
		var count: int = 0
		for other in creeps:
			if other.get_position_wc3_2d().distance_to(creep.get_position_wc3_2d()) <= group_radius:
				count += 1
		if count > best_count:
			best = creep
			best_count = count

	return best


# Spell damage to every creep within radius of center
static func damage_around(tower: Tower, center: Vector2, radius: float, damage: float):
	for creep in creeps_near(tower, center, radius):
		spell(tower, creep, damage)


# A damage over time debuff: deals buff.user_real as spell
# damage every second, times the stacks if it stacks. Set it
# with add_dot() or add_stacking_dot().
static func make_dot_type(name: String, duration: float, icon: String, tooltip: String, parent: TowerBehavior) -> BuffType:
	var dot_bt: BuffType = BuffType.new(name, duration, 0, false, parent)
	dot_bt.set_buff_icon(icon)
	dot_bt.set_buff_tooltip(tooltip)
	dot_bt.add_periodic_event(func(event: Event):
		var buff: Buff = event.get_buff()
		var caster: Unit = buff.get_caster()
		if Utils.unit_is_valid(caster):
			spell(caster, buff.get_buffed_unit(), buff.user_real * maxi(buff.get_level(), 1)), 1.0)

	return dot_bt


# Deals total_damage over the debuff's duration. A new dot
# replaces a weaker one and keeps a stronger one.
static func add_dot(dot_bt: BuffType, tower: Tower, target: Unit, total_damage: float, duration: float) -> Buff:
	var per_second: float = total_damage / maxf(duration, 1.0)
	var old: Buff = target.get_buff_of_type(dot_bt)
	var buff: Buff = dot_bt.apply_custom_timed(tower, target, 0, duration)
	if buff != null:
		buff.user_real = maxf(per_second, old.user_real if old != null && old == buff else 0.0)

	return buff


# Towers hearing about creeps that die in their range, killed
# by any tower. Each: [tower, handler]. Towers are called in
# the order they were built, the same on every client.
static var _death_listeners: Array = []


# handler(creep) is called when a creep dies within the
# tower's range. Call stop_listening() in on_destruct().
static func listen_to_deaths_in_range(tower: Tower, handler: Callable):
	_death_listeners.append([tower, handler])


static func stop_listening(tower: Tower):
	_death_listeners = _death_listeners.filter(func(listener: Array) -> bool: return listener[0] != tower && is_instance_valid(listener[0]))


# Called by Unit when a creep is killed
static func notify_creep_death(creep: Unit):
	for listener in _death_listeners:
		var tower: Tower = listener[0]
		if !is_instance_valid(tower) || !tower.is_inside_tree():
			continue
		if tower.get_position_wc3_2d().distance_to(creep.get_position_wc3_2d()) <= tower.get_range():
			listener[1].call(creep)


# Like add_dot(), but every hit adds a stack, up to max_stacks,
# and each stack deals the damage
static func add_stacking_dot(dot_bt: BuffType, tower: Tower, target: Unit, total_damage: float, duration: float, max_stacks: int) -> Buff:
	var per_second: float = total_damage / maxf(duration, 1.0)
	var old: Buff = target.get_buff_of_type(dot_bt)
	var stacks: int = mini((old.get_level() if old != null else 0) + 1, max_stacks)
	var old_per_second: float = old.user_real if old != null else 0.0
	var buff: Buff = dot_bt.apply_custom_timed(tower, target, stacks, duration)
	if buff != null:
		buff.user_real = maxf(per_second, old_per_second)
		buff.set_displayed_stacks(stacks)

	return buff
