extends TowerBehavior


# Unique hybrid tower, Astral + Fire: every 3rd attack calls a
# sunbeam on the target that hits and burns the creeps around
# it. Towers nearby get more crit chance.


var burn_bt: BuffType
var blessing_bt: BuffType

const SUNBEAM_EVERY: int = 3
const SUNBEAM_RADIUS: float = 300
const SUNBEAM_RATIO: float = 1.0
const BURN_RATIO: float = 0.5
const BURN_DURATION: float = 3.0
const BLESSING_RANGE: float = 500
const BLESSING_CRIT: float = 0.06


func load_triggers(triggers: BuffType):
	triggers.add_event_on_attack(on_attack)
	triggers.add_periodic_event(bless, 1.0)


func tower_init():
	burn_bt = HybridTowerHelpers.make_dot_type("solar_burn_bt", BURN_DURATION, "res://resources/icons/generic_icons/flame.tres", "Sunburn\nTakes fire damage every second.", self)

	blessing_bt = BuffType.new("solar_blessing_bt", 1.5, 0, true, self)
	var blessing_mod: Modifier = Modifier.new()
	blessing_mod.add_modification(ModificationType.enm.MOD_ATK_CRIT_CHANCE, BLESSING_CRIT, BLESSING_CRIT * HybridTowerHelpers.SUPPORT_GROWTH)
	blessing_bt.set_buff_modifier(blessing_mod)
	blessing_bt.set_buff_icon("res://resources/icons/generic_icons/holy_grail.tres")
	blessing_bt.set_buff_tooltip("Solar Blessing\nMore crit chance.")


func on_attack(event: Event):
	tower.user_int += 1
	if tower.user_int % SUNBEAM_EVERY != 0:
		return

	var target: Unit = event.get_target()
	CombatLog.log_ability(tower, target, "Sunbeam")
	Effect.create_simple_at_unit("res://src/effects/holy_bolt.tscn", target)
	var damage: float = tower.get_current_attack_damage_with_bonus() * SUNBEAM_RATIO
	for creep in HybridTowerHelpers.creeps_near(tower, target.get_position_wc3_2d(), SUNBEAM_RADIUS):
		HybridTowerHelpers.spell(tower, creep, damage)
		HybridTowerHelpers.add_dot(burn_bt, tower, creep, damage * BURN_RATIO, BURN_DURATION)


func bless(_event: Event):
	HybridTowerHelpers.buff_towers_in_range(tower, blessing_bt, BLESSING_RANGE, HybridTowerHelpers.growth(tower), 1.5)
