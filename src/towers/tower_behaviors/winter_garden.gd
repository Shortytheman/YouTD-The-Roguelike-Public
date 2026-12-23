extends TowerBehavior


# Unique hybrid tower, Ice + Nature: it keeps a garden of ice
# lilies on the road. Creeps walking over a lily are slowed and
# poisoned, and a creep that dies on one seeds a new lily. When
# a lily withers it bursts into frost, which hurts and freezes
# the creeps around it. Grows stronger with kills.


var cold_bt: BuffType
var poison_bt: BuffType
var frozen_bt: BuffType
var multiboard: MultiboardValues

const LILY_PERIOD: float = 4.0
const LILY_RADIUS: float = 130
const LILY_LIFETIME: float = 8.0
const MAX_LILIES: int = 6
const SLOW: float = 0.3
const SLOW_DURATION: float = 2.0
const POISON_RATIO: float = 0.6
const POISON_DURATION: float = 4.0
const BURST_RADIUS: float = 200
const BURST_RATIO: float = 1.5
const BURST_FREEZE: float = 0.75
const KILLS_PER_PERCENT: int = 15
const MAX_GROWTH_KILLS: int = 1500
const CHECK_PERIOD: float = 0.25

# Each lily: {pos, time_left}
var _lilies: Array = []


func load_triggers(triggers: BuffType):
	triggers.add_periodic_event(plant_lily, LILY_PERIOD)
	triggers.add_periodic_event(check_lilies, CHECK_PERIOD)
	triggers.add_event_on_kill(on_kill)


func tower_init():
	cold_bt = BuffType.new("garden_cold_bt", SLOW_DURATION, 0, false, self)
	var cold_mod: Modifier = Modifier.new()
	cold_mod.add_modification(ModificationType.enm.MOD_MOVESPEED, -SLOW, 0)
	cold_bt.set_buff_modifier(cold_mod)
	cold_bt.set_buff_icon("res://resources/icons/generic_icons/azul_flake.tres")
	cold_bt.set_buff_tooltip("Ice Lily\nSlowed.")

	poison_bt = HybridTowerHelpers.make_dot_type("garden_poison_bt", POISON_DURATION, "res://resources/icons/generic_icons/poison_gas.tres", "Ice Lily\nPoisoned.", self)
	poison_bt.add_event_on_death(poison_bt_on_death)

	frozen_bt = CbStun.new("garden_frozen_bt", 0, 0, false, self)

	multiboard = MultiboardValues.new(2)
	multiboard.set_key(0, "Growth")
	multiboard.set_key(1, "Lilies")


func on_tower_details() -> MultiboardValues:
	multiboard.set_value(0, "+%d%%" % (mini(tower.user_int, MAX_GROWTH_KILLS) / KILLS_PER_PERCENT))
	multiboard.set_value(1, "%d/%d" % [_lilies.size(), MAX_LILIES])

	return multiboard


func on_kill(_event: Event):
	tower.user_int += 1
	if tower.user_int <= MAX_GROWTH_KILLS && tower.user_int % KILLS_PER_PERCENT == 0:
		tower.modify_property(ModificationType.enm.MOD_DAMAGE_ADD_PERC, 0.01)


func plant_lily(_event: Event):
	var creeps: Array[Unit] = HybridTowerHelpers.creeps_in_range(tower, tower.get_range())
	if creeps.is_empty():
		return

	var target: Unit = creeps[Globals.synced_rng.randi_range(0, creeps.size() - 1)]
	CombatLog.log_ability(tower, target, "Ice Lily")
	_add_lily(target.get_position_wc3_2d())


# A creep poisoned by a lily seeds a new one where it dies
func poison_bt_on_death(event: Event):
	var creep: Unit = event.get_buff().get_buffed_unit()
	_add_lily(creep.get_position_wc3_2d())


func check_lilies(_event: Event):
	var poison: float = tower.get_current_attack_damage_with_bonus() * POISON_RATIO
	for lily in _lilies.duplicate():
		lily["time_left"] -= CHECK_PERIOD
		for creep in HybridTowerHelpers.creeps_near(tower, lily["pos"], LILY_RADIUS):
			cold_bt.apply_custom_timed(tower, creep, 0, HybridTowerHelpers.grow_time(tower, SLOW_DURATION))
			if creep.get_buff_of_type(poison_bt) == null:
				HybridTowerHelpers.add_dot(poison_bt, tower, creep, poison, POISON_DURATION)
		if lily["time_left"] <= 0:
			_lilies.erase(lily)
			_burst(lily["pos"])


func _add_lily(pos: Vector2):
	if _lilies.size() >= MAX_LILIES:
		return

	Effect.create_simple("res://src/effects/flower_aura.tscn", pos)
	_lilies.append({"pos": pos, "time_left": LILY_LIFETIME})


# A withering lily bursts into frost
func _burst(pos: Vector2):
	Effect.create_simple("res://src/effects/frost_armor_damage.tscn", pos)
	var damage: float = tower.get_current_attack_damage_with_bonus() * BURST_RATIO
	for creep in HybridTowerHelpers.creeps_near(tower, pos, BURST_RADIUS):
		HybridTowerHelpers.spell(tower, creep, damage)
		frozen_bt.apply_only_timed(tower, creep, HybridTowerHelpers.grow_time(tower, BURST_FREEZE) / 2 if HybridTowerHelpers.is_boss(creep) else HybridTowerHelpers.grow_time(tower, BURST_FREEZE))
