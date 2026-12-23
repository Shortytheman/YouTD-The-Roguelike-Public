extends TowerBehavior


# Hybrid tower, Astral + Storm: towers nearby regenerate mana
# faster and deal more spell damage.


var clear_mind_bt: BuffType


func get_tier_stats() -> Dictionary:
	return {
		1: {mana_regen = 0.3, spell_damage = 0.1},
		2: {mana_regen = 0.4, spell_damage = 0.15},
	}

const CLEAR_MIND_RANGE: float = 400


func load_triggers(triggers: BuffType):
	triggers.add_periodic_event(bless, 1.0)


func tower_init():
	clear_mind_bt = BuffType.new("aurora_clear_mind_bt", 1.5, 0, true, self)
	var clear_mind_mod: Modifier = Modifier.new()
	clear_mind_mod.add_modification(ModificationType.enm.MOD_MANA_REGEN_PERC, _stats.mana_regen, _stats.mana_regen * HybridTowerHelpers.SUPPORT_GROWTH)
	clear_mind_mod.add_modification(ModificationType.enm.MOD_SPELL_DAMAGE_DEALT, _stats.spell_damage, _stats.spell_damage * HybridTowerHelpers.SUPPORT_GROWTH)
	clear_mind_bt.set_buff_modifier(clear_mind_mod)
	clear_mind_bt.set_buff_icon("res://resources/icons/generic_icons/spell_book.tres")
	clear_mind_bt.set_buff_tooltip("Clear Mind\nRegenerates mana faster and deals more spell damage.")


func bless(_event: Event):
	HybridTowerHelpers.buff_towers_in_range(tower, clear_mind_bt, CLEAR_MIND_RANGE, HybridTowerHelpers.growth(tower), 1.5)
