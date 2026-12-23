extends TowerBehavior


# Unique hybrid tower, Iron + Astral: every 3 seconds its holy
# hammer falls on the densest group of creeps. Towers nearby
# find more items and gain more experience.


var patron_bt: BuffType

const HAMMER_PERIOD: float = 3.0
const HAMMER_RATIO: float = 4.0
const HAMMER_RANGE: float = 300
const PATRON_RANGE: float = 500
const PATRON_ITEM_CHANCE: float = 0.1
const PATRON_EXPERIENCE: float = 0.1


func load_triggers(triggers: BuffType):
	triggers.add_periodic_event(hammer, HAMMER_PERIOD)
	triggers.add_periodic_event(bless, 1.0)


func tower_init():
	patron_bt = BuffType.new("colossus_patron_bt", 1.5, 0, true, self)
	var patron_mod: Modifier = Modifier.new()
	patron_mod.add_modification(ModificationType.enm.MOD_ITEM_CHANCE_ON_KILL, PATRON_ITEM_CHANCE, PATRON_ITEM_CHANCE * HybridTowerHelpers.SUPPORT_GROWTH)
	patron_mod.add_modification(ModificationType.enm.MOD_EXP_RECEIVED, PATRON_EXPERIENCE, PATRON_EXPERIENCE * HybridTowerHelpers.SUPPORT_GROWTH)
	patron_bt.set_buff_modifier(patron_mod)
	patron_bt.set_buff_icon("res://resources/icons/generic_icons/holy_grail.tres")
	patron_bt.set_buff_tooltip("Patron\nFinds more items and gains more experience.")


func hammer(_event: Event):
	var target: Unit = HybridTowerHelpers.densest_creep(tower, tower.get_range(), HAMMER_RANGE)
	if target == null:
		return

	CombatLog.log_ability(tower, target, "Hammer of Light")
	Effect.create_simple_at_unit("res://src/effects/holy_bolt.tscn", target)
	HybridTowerHelpers.damage_around(tower, target.get_position_wc3_2d(), HAMMER_RANGE, tower.get_current_attack_damage_with_bonus() * HAMMER_RATIO)


func bless(_event: Event):
	HybridTowerHelpers.buff_towers_in_range(tower, patron_bt, PATRON_RANGE, HybridTowerHelpers.growth(tower), 1.5)
