extends TowerBehavior


# Hybrid tower, Ice + Storm: attacks bounce (see the tower
# table) and every hit slows a little more, up to a limit.


var cold_bt: BuffType

const SLOW_PER_STACK: float = 0.06
const MAX_STACKS: int = 6
const COLD_DURATION: float = 3.0


func load_triggers(triggers: BuffType):
	triggers.add_event_on_damage(on_damage)


func tower_init():
	cold_bt = BuffType.new("hail_cold_bt", COLD_DURATION, 0, false, self)
	var cold_mod: Modifier = Modifier.new()
	cold_mod.add_modification(ModificationType.enm.MOD_MOVESPEED, 0, -SLOW_PER_STACK)
	cold_bt.set_buff_modifier(cold_mod)
	cold_bt.set_buff_icon("res://resources/icons/generic_icons/azul_flake.tres")
	cold_bt.set_buff_tooltip("Biting Cold\nSlowed for each stack.")


func on_damage(event: Event):
	var target: Unit = event.get_target()
	var buff: Buff = target.get_buff_of_type(cold_bt)
	var stacks: int = mini((buff.get_level() if buff != null else 0) + 1, MAX_STACKS)
	buff = cold_bt.apply_custom_timed(tower, target, stacks, HybridTowerHelpers.grow_time(tower, COLD_DURATION))
	if buff != null:
		buff.set_displayed_stacks(stacks)
