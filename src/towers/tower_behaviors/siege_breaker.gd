extends TowerBehavior


# New unique tower: a heavy siege engine. Every hit cracks the
# creep's armor, and the cracks stack, so every tower attacking
# the same creeps deals more damage.


var cracked_bt: BuffType

const CRACK_DURATION: float = 8.0
const MAX_CRACKS: int = 10
const ARMOR_PER_CRACK: float = 3.0
# Level Bonus: armor per crack, per tower level
const ARMOR_PER_CRACK_ADD: float = 0.06
# The buff's level is the armor removed in these units
const ARMOR_UNIT: float = 0.01


func load_triggers(triggers: BuffType):
	triggers.add_event_on_damage(on_damage)


func tower_init():
	cracked_bt = BuffType.new("cracked_bt", CRACK_DURATION, 0, false, self)
	var cracked_mod: Modifier = Modifier.new()
	cracked_mod.add_modification(ModificationType.enm.MOD_ARMOR, 0, -ARMOR_UNIT)
	cracked_bt.set_buff_modifier(cracked_mod)
	cracked_bt.set_buff_icon("res://resources/icons/shields/shield_bronze.tres")
	cracked_bt.set_buff_tooltip("Cracked Armor\nLoses armor for each crack, up to %d cracks." % MAX_CRACKS)


# NOTE: the buff's level is the armor removed, in ARMOR_UNIT
# steps, and buff.user_int is how many cracks the creep has
func on_damage(event: Event):
	var target: Unit = event.get_target()
	var buff: Buff = target.get_buff_of_type(cracked_bt)
	var cracks: int = mini((buff.user_int if buff != null else 0) + 1, MAX_CRACKS)
	var armor: float = cracks * (ARMOR_PER_CRACK + ARMOR_PER_CRACK_ADD * tower.get_level())
	buff = cracked_bt.apply(tower, target, roundi(armor / ARMOR_UNIT))
	if buff != null:
		buff.user_int = cracks
		buff.set_displayed_stacks(cracks)
