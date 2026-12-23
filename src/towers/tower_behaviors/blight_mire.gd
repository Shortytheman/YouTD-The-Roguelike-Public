extends TowerBehavior


# Hybrid tower, Nature + Darkness: hits add Rot, which poisons
# the creep and lowers its armor for every stack.
#
# Attunement gives it more projectiles, see
# HybridTowers.MULTISHOT_FAMILIES.


var rot_bt: BuffType

const MAX_STACKS: int = 8
const ROT_DURATION: float = 5.0
const POISON_RATIO_PER_STACK: float = 0.04
const ARMOR_PER_STACK: float = 1.0


func load_triggers(triggers: BuffType):
	triggers.add_event_on_damage(on_damage)


func tower_init():
	rot_bt = make_rot_type(self, "mire_rot_bt")


# Also used by The Corpse Bloom
static func make_rot_type(parent: TowerBehavior, name: String) -> BuffType:
	var bt: BuffType = BuffType.new(name, ROT_DURATION, 0, false, parent)
	var rot_mod: Modifier = Modifier.new()
	rot_mod.add_modification(ModificationType.enm.MOD_ARMOR, 0, -ARMOR_PER_STACK)
	bt.set_buff_modifier(rot_mod)
	bt.set_buff_icon("res://resources/icons/generic_icons/poison_gas.tres")
	bt.set_buff_tooltip("Rot\nPoisoned and less armor for every stack.")
	bt.add_periodic_event(func(event: Event):
		var buff: Buff = event.get_buff()
		var caster: Unit = buff.get_caster()
		if Utils.unit_is_valid(caster):
			HybridTowerHelpers.spell(caster, buff.get_buffed_unit(), buff.user_real * buff.get_level()), 1.0)

	return bt


# Adds stacks of Rot, poison based on the tower's damage
static func add_rot(bt: BuffType, caster: Tower, target: Unit, stacks: int):
	var buff: Buff = target.get_buff_of_type(bt)
	var new_stacks: int = mini((buff.get_level() if buff != null else 0) + stacks, MAX_STACKS)
	buff = bt.apply(caster, target, new_stacks)
	if buff != null:
		buff.set_displayed_stacks(new_stacks)
		buff.user_real = caster.get_current_attack_damage_with_bonus() * POISON_RATIO_PER_STACK


func on_damage(event: Event):
	add_rot(rot_bt, tower, event.get_target(), 1)
