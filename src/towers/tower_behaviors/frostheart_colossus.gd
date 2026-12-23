extends TowerBehavior


# New unique tower: hits add Chill to the creep. At full Chill
# the creep freezes solid and shatters: it's stunned and takes
# a big hit of spell damage, which also hits creeps around it.


var chill_bt: BuffType
var frozen_bt: BuffType

const CHILL_DURATION: float = 6.0
const CHILL_STACKS_TO_FREEZE: int = 8
const SLOW_PER_STACK: float = 0.03
const FREEZE_DURATION: float = 1.5
const FREEZE_DURATION_BOSS: float = 0.5
const SHATTER_DAMAGE_RATIO: float = 3.0
const SHATTER_DAMAGE_RATIO_ADD: float = 0.06
const SHATTER_AOE_RANGE: float = 250
const SHATTER_AOE_RATIO: float = 0.25


func load_triggers(triggers: BuffType):
	triggers.add_event_on_damage(on_damage)


func tower_init():
	chill_bt = BuffType.new("chill_bt", CHILL_DURATION, 0, false, self)
	var chill_mod: Modifier = Modifier.new()
	chill_mod.add_modification(ModificationType.enm.MOD_MOVESPEED, 0, -SLOW_PER_STACK)
	chill_bt.set_buff_modifier(chill_mod)
	chill_bt.set_buff_icon("res://resources/icons/generic_icons/azul_flake.tres")
	chill_bt.set_buff_tooltip("Chill\nSlowed for each stack. Freezes and shatters at %d stacks." % CHILL_STACKS_TO_FREEZE)

	frozen_bt = CbStun.new("frozen_bt", 0, 0, false, self)


func on_damage(event: Event):
	var target: Unit = event.get_target()
	var buff: Buff = target.get_buff_of_type(chill_bt)
	var stacks: int = (buff.get_level() if buff != null else 0) + 1

	if stacks < CHILL_STACKS_TO_FREEZE:
		buff = chill_bt.apply(tower, target, stacks)
		buff.set_displayed_stacks(stacks)

		return

	if buff != null:
		buff.remove_buff()
	_shatter(target)


func _shatter(target: Unit):
	CombatLog.log_ability(tower, target, "Shatter")
	var is_boss: bool = target.get_size() >= CreepSize.enm.BOSS
	frozen_bt.apply_only_timed(tower, target, FREEZE_DURATION_BOSS if is_boss else FREEZE_DURATION)

	var damage: float = tower.get_current_attack_damage_with_bonus() * (SHATTER_DAMAGE_RATIO + SHATTER_DAMAGE_RATIO_ADD * tower.get_level())
	tower.do_spell_damage(target, damage, tower.calc_spell_crit_no_bonus())
	Effect.create_simple_at_unit("res://src/effects/frost_armor_damage.tscn", target)

	var nearby: Array = Utils.get_units_in_range(tower, TargetType.new(TargetType.CREEPS), target.get_position_wc3_2d(), SHATTER_AOE_RANGE)
	for creep in nearby:
		if creep != target:
			tower.do_spell_damage(creep, damage * SHATTER_AOE_RATIO, tower.calc_spell_crit_no_bonus())
