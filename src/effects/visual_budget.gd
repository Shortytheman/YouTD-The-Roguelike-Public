class_name VisualBudget


# Limits how many purely visual things (effects, lightning
# sprites, damage numbers) are made, so a screen full of towers
# with huge attack speed and multicrit doesn't slow the game
# down. Late in a run some towers make one effect per creep
# they hit, many times a second; past a point more of them
# can't be seen anyway.
#
# Each physics frame allows a number of new ones, and only a
# few of the same kind, so one tower can't use up the whole
# budget. When too many are on screen already, no new ones are
# made until some are gone. The limits depend on the Graphics
# setting (Quality or Performance).
#
# NOTE: only for things which don't affect gameplay. Damage,
# buffs and everything else happen as usual.


enum Kind {
	EFFECT,
	SPRITE,
	TEXT,
}

# Kind -> [new per frame, new of the same kind per frame, on
# screen at once]
const LIMITS_QUALITY: Dictionary = {
	Kind.EFFECT: [40, 10, 500],
	Kind.SPRITE: [30, 10, 200],
	Kind.TEXT: [12, 4, 80],
}
const LIMITS_PERFORMANCE: Dictionary = {
	Kind.EFFECT: [15, 4, 150],
	Kind.SPRITE: [10, 4, 60],
	Kind.TEXT: [5, 2, 30],
}

static var _frame: int = -1
static var _limits: Dictionary = LIMITS_QUALITY
static var _made_this_frame: Dictionary = {}
# Kind -> type -> count
static var _made_of_type_this_frame: Dictionary = {}


# Returns true if one more of this kind may be made now.
# "type" tells apart kinds of the same thing, like the effect's
# scene path or the text's color. "alive" is how many there are
# now.
# NOTE: called very often, so it doesn't build any strings
static func allow(kind: Kind, type: Variant, alive: int) -> bool:
	if is_used_up(kind, type, alive):
		return false

	_made_this_frame[kind] = _made_this_frame.get(kind, 0) + 1
	var made_of_type_map: Dictionary = _made_of_type_this_frame[kind]
	made_of_type_map[type] = made_of_type_map.get(type, 0) + 1

	return true


# Returns true if one more of this kind can't be made now
static func is_used_up(kind: Kind, type: Variant, alive: int) -> bool:
	var frame: int = Engine.get_physics_frames()
	if frame != _frame:
		_frame = frame
		_made_this_frame.clear()
		for made_kind in Kind.values():
			_made_of_type_this_frame[made_kind] = {}
		_limits = LIMITS_PERFORMANCE if Settings.is_performance_mode() else LIMITS_QUALITY

	var limits: Array = _limits[kind]
	var made: int = _made_this_frame.get(kind, 0)
	var made_of_type_map: Dictionary = _made_of_type_this_frame[kind]
	var made_of_type: int = made_of_type_map.get(type, 0)
	var used_up: bool = made >= limits[0] || made_of_type >= limits[1] || alive >= limits[2]
	if used_up && PerfProbe.enabled:
		PerfProbe.add_count("skipped %s %s" % [Kind.keys()[kind], type])

	return used_up
