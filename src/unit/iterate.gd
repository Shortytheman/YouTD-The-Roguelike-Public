class_name Iterate


# Iterate is a wrapper over get_units_in_range() f-n which
# stores the resulting unit list and allows iterating over
# units.


var _next_list: Array[Unit] = []
# Units before this index in _next_list were given out already
var _index: int = 0


func _init(caster: Unit, center_pos: Vector2, target_type: TargetType, radius: float):
	_next_list = Utils.get_units_in_range(caster, target_type, center_pos, radius)


# NOTE: Iterate.overUnitsInRangeOf() in JASS
static func over_units_in_range_of(caster: Unit, target_type: TargetType, center_pos: Vector2, radius: float) -> Iterate:
	var it: Iterate = Iterate.new(caster, center_pos, target_type, radius)

	return it


# NOTE: Iterate.overUnitsInRangeOfCaster() in JASS
static func over_units_in_range_of_caster(caster: Unit, target_type: TargetType, radius: float) -> Iterate:
	var center_pos: Vector2 = caster.get_position_wc3_2d()
	var it: Iterate = Iterate.new(caster, center_pos, target_type, radius)

	return it


# NOTE: Iterate.overUnitsInRangeOfUnit() in JASS
static func over_units_in_range_of_unit(caster: Unit, target_type: TargetType, center: Unit, radius: float) -> Iterate:
	var center_pos: Vector2 = center.get_position_wc3_2d()
	var it: Iterate = Iterate.new(caster, center_pos, target_type, radius)

	return it


static func over_corpses_in_range(caster: Unit, center_pos: Vector2, radius: float) -> Iterate:
	var it: Iterate = Iterate.new(caster, center_pos, TargetType.new(TargetType.CORPSES), radius)

	return it


# NOTE: iterate.next() in JASS
# NOTE: returns the next unit which is still valid, units may
# be killed or removed while iterating. Checks only the units
# it passes, filtering the whole list on every call was slow
# with many creeps in range.
func next() -> Unit:
	while _index < _next_list.size():
		var unit: Unit = _next_list[_index]
		_index += 1

		if Utils.unit_is_valid(unit):
			return unit

	return null


# NOTE: iterate.nextRandom() in JASS
func next_random() -> Unit:
	_remove_invalid_units()
	
	var next_unit: Unit

	if !_next_list.is_empty():
		next_unit = Utils.pick_random(Globals.synced_rng, _next_list)
		_next_list.erase(next_unit)
	else:
		next_unit = null

	return next_unit


# NOTE: iterate.nextCorpse() in JASS
func next_corpse() -> Unit:
	var corpse: Unit = next()

	return corpse


# NOTE: iterate.destroy() in JASS
# JASS engine had this f-n but it's not needed in Godot
# engine - do not call it.
# func destroy():
	# pass


# NOTE: iterate.count() in JASS
func count() -> int:
	_remove_invalid_units()

	return _next_list.size()


# NOTE: need to remove invalid units before each call to
# next() or count() because units may be killed or removed
# from the game while Iterate is used.
func _remove_invalid_units():
	if _index > 0:
		_next_list = _next_list.slice(_index)
		_index = 0

	_next_list = _next_list.filter(
		func(unit) -> bool:
			var unit_is_valid: bool = Utils.unit_is_valid(unit)

			return unit_is_valid
	)
