extends TowerBehavior


# Hybrid tower, Iron + Astral: gains extra experience, and
# creeps it hits drop items more often if they die soon after.


var treasure_bt: BuffType


func get_tier_stats() -> Dictionary:
	return {
		1: {item_chance = 0.12},
		2: {item_chance = 0.18},
	}

const EXPERIENCE: float = 0.5


func load_triggers(triggers: BuffType):
	triggers.add_event_on_damage(on_damage)


func tower_init():
	treasure_bt = BuffType.new("sentinel_treasure_bt", 1.0, 0, false, self)
	var treasure_mod: Modifier = Modifier.new()
	treasure_mod.add_modification(ModificationType.enm.MOD_ITEM_CHANCE_ON_DEATH, _stats.item_chance, _stats.item_chance * HybridTowerHelpers.SUPPORT_GROWTH)
	treasure_bt.set_buff_modifier(treasure_mod)
	treasure_bt.set_hidden()


func on_create(_preceding: Tower):
	tower.modify_property(ModificationType.enm.MOD_EXP_RECEIVED, EXPERIENCE)


func on_damage(event: Event):
	treasure_bt.apply(tower, event.get_target(), HybridTowerHelpers.growth(tower))
