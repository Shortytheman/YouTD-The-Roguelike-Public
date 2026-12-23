extends TowerBehavior


# Hybrid tower, Iron + Darkness: hits lower the creep's armor,
# stacking. Creeps it hits drop items more often if they die
# soon after, more so as the tower levels.


var spikes_bt: BuffType
var tithe_bt: BuffType


func get_tier_stats() -> Dictionary:
	return {
		1: {max_stacks = 6, item_chance = 0.15},
		2: {max_stacks = 9, item_chance = 0.25},
	}

const SPIKES_DURATION: float = 5.0
const ARMOR_PER_STACK: float = 1.0
const ITEM_CHANCE_PER_LEVEL: float = 0.01
const TITHE_DURATION: float = 1.0


func load_triggers(triggers: BuffType):
	triggers.add_event_on_damage(on_damage)


func tower_init():
	spikes_bt = BuffType.new("maiden_spikes_bt", SPIKES_DURATION, 0, false, self)
	var spikes_mod: Modifier = Modifier.new()
	spikes_mod.add_modification(ModificationType.enm.MOD_ARMOR, 0, -ARMOR_PER_STACK)
	spikes_bt.set_buff_modifier(spikes_mod)
	spikes_bt.set_buff_icon("res://resources/icons/generic_icons/open_wound.tres")
	spikes_bt.set_buff_tooltip("Spikes\nLess armor for every stack.")

	tithe_bt = BuffType.new("maiden_tithe_bt", TITHE_DURATION, 0, false, self)
	var tithe_mod: Modifier = Modifier.new()
	tithe_mod.add_modification(ModificationType.enm.MOD_ITEM_CHANCE_ON_DEATH, _stats.item_chance, ITEM_CHANCE_PER_LEVEL)
	tithe_bt.set_buff_modifier(tithe_mod)
	tithe_bt.set_hidden()


func on_damage(event: Event):
	var target: Unit = event.get_target()
	var buff: Buff = target.get_buff_of_type(spikes_bt)
	var stacks: int = mini((buff.get_level() if buff != null else 0) + 1, HybridTowerHelpers.grow_stacks(tower, _stats.max_stacks))
	buff = spikes_bt.apply(tower, target, stacks)
	if buff != null:
		buff.set_displayed_stacks(stacks)
	tithe_bt.apply(tower, target, tower.get_level())
