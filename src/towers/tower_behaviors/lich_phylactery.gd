extends TowerBehavior


# Unique hybrid tower, Darkness + Ice: every creep that dies in
# its range releases a frost nova, which hurts and slows the
# creeps around it. Every nova makes the next ones stronger.


var cold_bt: BuffType
var multiboard: MultiboardValues

const NOVA_RATIO: float = 1.0
const NOVA_RANGE: float = 250
const SLOW: float = 0.3
const SLOW_DURATION: float = 2.0
const BONUS_PER_NOVA: float = 0.02
const MAX_NOVAS: int = 100


func tower_init():
	cold_bt = BuffType.new("lich_cold_bt", SLOW_DURATION, 0, false, self)
	var cold_mod: Modifier = Modifier.new()
	cold_mod.add_modification(ModificationType.enm.MOD_MOVESPEED, -SLOW, 0)
	cold_bt.set_buff_modifier(cold_mod)
	cold_bt.set_buff_icon("res://resources/icons/generic_icons/azul_flake.tres")
	cold_bt.set_buff_tooltip("Frost Nova\nSlowed.")

	multiboard = MultiboardValues.new(1)
	multiboard.set_key(0, "Soul Frost")


func on_create(_preceding: Tower):
	HybridTowerHelpers.listen_to_deaths_in_range(tower, on_creep_death)


func on_destruct():
	HybridTowerHelpers.stop_listening(tower)


func on_tower_details() -> MultiboardValues:
	multiboard.set_value(0, "+%d%%" % roundi(tower.user_int * BONUS_PER_NOVA * 100))

	return multiboard


func on_creep_death(creep: Unit):
	var center: Vector2 = creep.get_position_wc3_2d()
	var damage: float = tower.get_current_attack_damage_with_bonus() * NOVA_RATIO * (1.0 + BONUS_PER_NOVA * tower.user_int)
	Effect.create_simple("res://src/effects/frost_armor_damage.tscn", center)
	for other in HybridTowerHelpers.creeps_near(tower, center, NOVA_RANGE):
		if other == creep:
			continue
		HybridTowerHelpers.spell(tower, other, damage)
		cold_bt.apply_custom_timed(tower, other, 0, HybridTowerHelpers.grow_time(tower, SLOW_DURATION))
	tower.user_int = mini(tower.user_int + 1, MAX_NOVAS)
