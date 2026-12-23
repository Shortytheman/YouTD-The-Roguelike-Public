extends TowerBehavior


# Unique hybrid tower, Iron + Darkness: every creep that dies
# in its range gives a soul, kept for the whole game. Every 6
# seconds it grinds the strongest creep in range with the souls,
# which also gives gold.


var multiboard: MultiboardValues

const GRIND_PERIOD: float = 6.0
const RATIO_PER_10_SOULS: float = 0.2
# Grind damage counts at most this many souls, the gold counts
# them all
const MAX_GRIND_SOULS: int = 2000
const SOULS_PER_GOLD: int = 25


func load_triggers(triggers: BuffType):
	triggers.add_periodic_event(grind, GRIND_PERIOD)


func tower_init():
	multiboard = MultiboardValues.new(1)
	multiboard.set_key(0, "Souls")


func on_create(_preceding: Tower):
	HybridTowerHelpers.listen_to_deaths_in_range(tower, on_creep_death)


func on_destruct():
	HybridTowerHelpers.stop_listening(tower)


func on_tower_details() -> MultiboardValues:
	multiboard.set_value(0, str(tower.user_int))

	return multiboard


func on_creep_death(_creep: Unit):
	tower.user_int += 1


func grind(_event: Event):
	var souls: int = tower.user_int
	if souls < 10:
		return

	var target: Unit = null
	for creep in HybridTowerHelpers.creeps_in_range(tower, tower.get_range()):
		if target == null || creep.get_health() > target.get_health():
			target = creep
	if target == null:
		return

	CombatLog.log_ability(tower, target, "Grind")
	Effect.create_simple_at_unit("res://src/effects/death_coil.tscn", target)
	var damage: float = tower.get_current_attack_damage_with_bonus() * RATIO_PER_10_SOULS * (mini(souls, MAX_GRIND_SOULS) / 10.0)
	HybridTowerHelpers.spell(tower, target, damage)
	var gold: int = souls / SOULS_PER_GOLD
	if gold > 0:
		tower.get_player().give_gold(gold, tower, true, true)
