extends TowerBehavior


# New tower: towers near the Anvil sometimes fire a chain
# lightning when they deal a critical hit, for part of the
# hit's damage. Made for multicrit builds.


var aura_bt: BuffType
var lightning_st: SpellType


func get_tier_stats() -> Dictionary:
	return {
		1: {chance = 0.10, damage_ratio = 0.30, chain_count = 3},
		2: {chance = 0.12, damage_ratio = 0.35, chain_count = 4},
		3: {chance = 0.14, damage_ratio = 0.40, chain_count = 5},
	}

const CHANCE_ADD: float = 0.002
const DAMAGE_RATIO_ADD: float = 0.004


func tower_init():
	aura_bt = BuffType.create_aura_effect_type("aura_bt", true, self)
	aura_bt.set_buff_icon("res://resources/icons/generic_icons/electric.tres")
	aura_bt.set_buff_tooltip("Stormforged\nCritical hits from this tower can fire a chain lightning.")
	aura_bt.add_event_on_damage(aura_bt_on_damage)

#	NOTE: damage is passed as "damage_ratio" when casting
	lightning_st = SpellType.new(SpellType.Name.CHAIN_LIGHTNING, 1.0, self)
	lightning_st.data.chain_lightning.damage = 1.0
	lightning_st.data.chain_lightning.damage_reduction = 0.15
	lightning_st.data.chain_lightning.chain_count = _stats.chain_count


# NOTE: the buffed tower dealt damage. Only its main target
# counts, so one attack fires at most one lightning.
func aura_bt_on_damage(event: Event):
	if !event.is_main_target() || event.get_number_of_crits() == 0:
		return

	var buff: Buff = event.get_buff()
	var level: int = buff.get_level()
	var chance: float = _stats.chance + CHANCE_ADD * level
	var buffed_tower: Tower = buff.get_buffed_unit()
	if !buffed_tower.calc_chance(chance):
		return

	var target: Unit = event.get_target()
	var damage: float = event.damage * (_stats.damage_ratio + DAMAGE_RATIO_ADD * level)
	CombatLog.log_ability(tower, target, "Stormforged Lightning")
	lightning_st.target_cast_from_caster(tower, target, damage, 1.0)
