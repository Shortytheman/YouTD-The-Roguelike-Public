extends TowerBehavior


# Unique hybrid tower, Storm + Nature: attacks chain (see the
# tower table) and poison every creep they hit, stacking. Every
# kill makes it attack a little faster.


var poison_bt: BuffType
var multiboard: MultiboardValues

# Each stack deals this part of the hit's damage over the
# duration, so 10% per second
const POISON_RATIO: float = 0.4
const POISON_DURATION: float = 4.0
const MAX_POISON_STACKS: int = 8
const SPEED_PER_KILL: float = 0.001
const MAX_GROWTH_KILLS: int = 500


func load_triggers(triggers: BuffType):
	triggers.add_event_on_damage(on_damage)
	triggers.add_event_on_kill(on_kill)


func tower_init():
	poison_bt = HybridTowerHelpers.make_dot_type("thunderbird_poison_bt", POISON_DURATION, "res://resources/icons/generic_icons/poison_gas.tres", "Thunder Wings\nPoisoned, more for every stack.", self)
	multiboard = MultiboardValues.new(1)
	multiboard.set_key(0, "Fledging")


func on_tower_details() -> MultiboardValues:
	multiboard.set_value(0, "+%d%% attack speed" % roundi(mini(tower.user_int, MAX_GROWTH_KILLS) * SPEED_PER_KILL * 100))

	return multiboard


func on_damage(event: Event):
	HybridTowerHelpers.add_stacking_dot(poison_bt, tower, event.get_target(), event.damage * POISON_RATIO, POISON_DURATION, HybridTowerHelpers.grow_stacks(tower, MAX_POISON_STACKS))


func on_kill(_event: Event):
	tower.user_int += 1
	if tower.user_int <= MAX_GROWTH_KILLS:
		tower.modify_property(ModificationType.enm.MOD_ATTACKSPEED, SPEED_PER_KILL)
