extends TowerBehavior


# New unique tower: the heart of a grove. Towers near it attack
# faster and deal more damage for every Nature tower around the
# Grove Heart, so it rewards building a Nature cluster.


var grove_bt: BuffType
var multiboard: MultiboardValues

const GROVE_RANGE: float = 450
const BONUS_PER_NATURE_TOWER: float = 0.015
# Level Bonus: per Nature tower, per tower level
const BONUS_PER_NATURE_TOWER_ADD: float = 0.0006
const MAX_NATURE_TOWERS: int = 12
const REFRESH_PERIOD: float = 2.0
# The buff's level is the bonus in these units, see periodic()
const BONUS_UNIT: float = 0.0001


func load_triggers(triggers: BuffType):
	triggers.add_periodic_event(periodic, REFRESH_PERIOD)


func tower_init():
	grove_bt = BuffType.new("grove_bt", REFRESH_PERIOD + 1.0, 0, true, self)
	var grove_mod: Modifier = Modifier.new()
	grove_mod.add_modification(ModificationType.enm.MOD_ATTACKSPEED, 0, BONUS_UNIT)
	grove_mod.add_modification(ModificationType.enm.MOD_DAMAGE_ADD_PERC, 0, BONUS_UNIT)
	grove_bt.set_buff_modifier(grove_mod)
	grove_bt.set_buff_icon("res://resources/icons/generic_icons/root_tip.tres")
	grove_bt.set_buff_tooltip("Grove Heart\nAttacks faster and deals more damage for every Nature tower around the Grove Heart.")

	multiboard = MultiboardValues.new(1)
	multiboard.set_key(0, "Nature towers")


func on_tower_details() -> MultiboardValues:
	multiboard.set_value(0, str(_count_nature_towers()))

	return multiboard


func periodic(_event: Event):
	var nature_count: int = _count_nature_towers()
	if nature_count == 0:
		return

#	NOTE: the buff's level is the bonus in BONUS_UNIT steps
	var bonus: float = nature_count * (BONUS_PER_NATURE_TOWER + BONUS_PER_NATURE_TOWER_ADD * tower.get_level())
	var buff_level: int = roundi(bonus / BONUS_UNIT)
	var towers: Iterate = Iterate.over_units_in_range_of_caster(tower, TargetType.new(TargetType.TOWERS), GROVE_RANGE)
	while true:
		var next: Tower = towers.next()
		if next == null:
			break
		grove_bt.apply_custom_timed(tower, next, buff_level, REFRESH_PERIOD + 1.0)


func _count_nature_towers() -> int:
	var count: int = 0
	var towers: Iterate = Iterate.over_units_in_range_of_caster(tower, TargetType.new(TargetType.TOWERS), GROVE_RANGE)
	while true:
		var next: Tower = towers.next()
		if next == null:
			break
		if next != tower && next.has_element(Element.enm.NATURE):
			count += 1

	return mini(count, MAX_NATURE_TOWERS)
