extends TowerBehavior


# Hybrid tower, Ice + Nature: attacks several creeps at once
# (see the tower table) and sometimes roots them in ice.


var rooted_bt: BuffType

const ROOT_CHANCE: float = 0.12
const ROOT_DURATION: float = 0.6


func load_triggers(triggers: BuffType):
	triggers.add_event_on_damage(on_damage)


func tower_init():
	rooted_bt = CbStun.new("frostbloom_rooted_bt", 0, 0, false, self)


func on_damage(event: Event):
	if !tower.calc_chance(HybridTowerHelpers.grow(tower, ROOT_CHANCE)):
		return

	var target: Unit = event.get_target()
	rooted_bt.apply_only_timed(tower, target, HybridTowerHelpers.grow_time(tower, ROOT_DURATION) / 2 if HybridTowerHelpers.is_boss(target) else HybridTowerHelpers.grow_time(tower, ROOT_DURATION))
	Effect.create_simple_at_unit("res://src/effects/frost_armor_damage.tscn", target)
