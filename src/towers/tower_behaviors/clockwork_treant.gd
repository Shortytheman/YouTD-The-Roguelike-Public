extends TowerBehavior


# Unique hybrid tower, Iron + Nature: grows stronger with every
# kill, and every few seconds drops a snare of roots and gears
# on the road that roots the first creeps walking over it.


var rooted_bt: BuffType
var multiboard: MultiboardValues

const DAMAGE_PER_KILL: float = 0.003
const MAX_GROWTH_KILLS: int = 1200
const SNARE_PERIOD: float = 6.0
const SNARE_RADIUS: float = 120
const SNARE_USES: int = 3
const SNARE_LIFETIME: float = 12.0
const ROOT_DURATION: float = 1.0
# A creep caught in a snare takes this much attack damage as
# spell damage
const SNARE_DAMAGE_RATIO: float = 2.0

# Each snare: {pos, uses, time_left, caught}
var _snares: Array = []


func load_triggers(triggers: BuffType):
	triggers.add_event_on_kill(on_kill)
	triggers.add_periodic_event(drop_snare, SNARE_PERIOD)
	triggers.add_periodic_event(check_snares, 0.2)


func tower_init():
	rooted_bt = CbStun.new("treant_rooted_bt", 0, 0, false, self)
	multiboard = MultiboardValues.new(1)
	multiboard.set_key(0, "Growth")


func on_tower_details() -> MultiboardValues:
	multiboard.set_value(0, "+%d%%" % roundi(mini(tower.user_int, MAX_GROWTH_KILLS) * DAMAGE_PER_KILL * 100))

	return multiboard


func on_kill(_event: Event):
	tower.user_int += 1
	if tower.user_int <= MAX_GROWTH_KILLS:
		tower.modify_property(ModificationType.enm.MOD_DAMAGE_ADD_PERC, DAMAGE_PER_KILL)


func drop_snare(_event: Event):
	var creeps: Array[Unit] = HybridTowerHelpers.creeps_in_range(tower, tower.get_range())
	if creeps.is_empty():
		return

	var target: Unit = creeps[Globals.synced_rng.randi_range(0, creeps.size() - 1)]
	var pos: Vector2 = target.get_position_wc3_2d()
	CombatLog.log_ability(tower, target, "Gear Snare")
	Effect.create_simple("res://src/effects/roots.tscn", pos)
	_snares.append({"pos": pos, "uses": SNARE_USES, "time_left": SNARE_LIFETIME, "caught": []})


func check_snares(_event: Event):
	for snare in _snares.duplicate():
		snare["time_left"] -= 0.2
		for creep in HybridTowerHelpers.creeps_near(tower, snare["pos"], SNARE_RADIUS):
			if snare["uses"] <= 0 || snare["caught"].has(creep):
				continue
			snare["caught"].append(creep)
			snare["uses"] -= 1
			rooted_bt.apply_only_timed(tower, creep, HybridTowerHelpers.grow_time(tower, ROOT_DURATION) / 2 if HybridTowerHelpers.is_boss(creep) else HybridTowerHelpers.grow_time(tower, ROOT_DURATION))
			Effect.create_simple_at_unit("res://src/effects/roots.tscn", creep)
			HybridTowerHelpers.spell(tower, creep, tower.get_current_attack_damage_with_bonus() * SNARE_DAMAGE_RATIO)
		if snare["uses"] <= 0 || snare["time_left"] <= 0:
			_snares.erase(snare)
