extends TowerBehavior


# Unique hybrid tower, Astral + Storm: attacks chain (see the
# tower table), and every hit makes towers nearby attack a
# little faster for a while. Every 30th attack, stars fall on
# every creep in range.


var speed_bt: BuffType

const SPEED_RANGE: float = 400
const SPEED_PER_STACK: float = 0.01
const MAX_STACKS: int = 20
const SPEED_DURATION: float = 4.0
const STARFALL_EVERY: int = 30
const STARFALL_RATIO: float = 2.5


func load_triggers(triggers: BuffType):
	triggers.add_event_on_damage(on_damage)
	triggers.add_event_on_attack(on_attack)


func tower_init():
	speed_bt = BuffType.new("conductor_speed_bt", SPEED_DURATION, 0, true, self)
	var speed_mod: Modifier = Modifier.new()
	speed_mod.add_modification(ModificationType.enm.MOD_ATTACKSPEED, 0, SPEED_PER_STACK)
	speed_bt.set_buff_modifier(speed_mod)
	speed_bt.set_buff_icon("res://resources/icons/generic_icons/star_swirl.tres")
	speed_bt.set_buff_tooltip("Starlight Chain\nAttacks faster for every stack.")


func on_damage(_event: Event):
	var towers: Array[Unit] = Utils.get_units_in_range(tower, TargetType.new(TargetType.TOWERS), tower.get_position_wc3_2d(), SPEED_RANGE)
	for target in towers:
		var buff: Buff = target.get_buff_of_type(speed_bt)
		var stacks: int = mini((buff.get_level() if buff != null else 0) + 1, HybridTowerHelpers.grow_stacks(tower, MAX_STACKS))
		buff = speed_bt.apply(tower, target, stacks)
		if buff != null:
			buff.set_displayed_stacks(stacks)


func on_attack(_event: Event):
	tower.user_int += 1
	if tower.user_int % STARFALL_EVERY != 0:
		return

	var creeps: Array[Unit] = HybridTowerHelpers.creeps_in_range(tower, tower.get_range())
	if creeps.is_empty():
		return

	CombatLog.log_ability(tower, null, "Starfall")
	var damage: float = tower.get_current_attack_damage_with_bonus() * STARFALL_RATIO
	for creep in creeps:
		Effect.create_simple_at_unit("res://src/effects/starfall_target.tscn", creep)
		HybridTowerHelpers.spell(tower, creep, damage)
