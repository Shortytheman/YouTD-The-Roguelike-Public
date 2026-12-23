extends TowerBehavior


# Hybrid tower, Storm + Darkness: attacks chain (see the tower
# table) and curse every creep they hit: less armor, stacking.


var curse_bt: BuffType

const ARMOR_PER_STACK: float = 2.0
const MAX_STACKS: int = 5
const CURSE_DURATION: float = 4.0


func load_triggers(triggers: BuffType):
	triggers.add_event_on_damage(on_damage)


func tower_init():
	curse_bt = BuffType.new("thundercloud_curse_bt", CURSE_DURATION, 0, false, self)
	var curse_mod: Modifier = Modifier.new()
	curse_mod.add_modification(ModificationType.enm.MOD_ARMOR, 0, -ARMOR_PER_STACK)
	curse_bt.set_buff_modifier(curse_mod)
	curse_bt.set_buff_icon("res://resources/icons/generic_icons/omega.tres")
	curse_bt.set_buff_tooltip("Cursed Bolts\nLess armor for every stack.")


func on_damage(event: Event):
	var target: Unit = event.get_target()
	var buff: Buff = target.get_buff_of_type(curse_bt)
	var stacks: int = mini((buff.get_level() if buff != null else 0) + 1, HybridTowerHelpers.grow_stacks(tower, MAX_STACKS))
	buff = curse_bt.apply(tower, target, stacks)
	if buff != null:
		buff.set_displayed_stacks(stacks)
