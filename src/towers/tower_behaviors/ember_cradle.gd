extends TowerBehavior


# New unique tower: grows stronger every wave of the run, more
# for waves where the portal loses no lives. Weak early, strong
# late, and a long project in infinite mode.


var multiboard: MultiboardValues
# Lives when the last wave finished, to see if a wave lost any
var _lives_at_last_wave: float = -1.0

const GROWTH_PER_WAVE: float = 0.01
const GROWTH_PER_CLEAN_WAVE: float = 0.02
const MAX_GROWTH: float = 1.5
# Level Bonus: the Embers bonus is this much stronger per tower
# level
const STRENGTH_PER_LEVEL: float = 0.02

# The damage bonus applied to the tower now: the Embers grown
# so far, made stronger by the tower's level
var _applied_bonus: float = 0.0


func tower_init():
	multiboard = MultiboardValues.new(1)
	multiboard.set_key(0, "Embers")


# NOTE: tower.user_real is the Embers grown so far, kept when
# the tower is replaced by one of the same family
func on_create(preceding: Tower):
	tower.user_real = 0.0
	if preceding != null && preceding.get_family() == tower.get_family():
		_add_growth(preceding.user_real)

	_lives_at_last_wave = tower.get_player().get_team().get_lives_percent()
	tower.get_player().wave_finished.connect(_on_wave_finished)
	tower.level_changed.connect(func(_level_increased: bool): _refresh_bonus())
	_refresh_bonus()


func on_tower_details() -> MultiboardValues:
	multiboard.set_value(0, "+%s damage" % Utils.format_percent(_applied_bonus, 0))

	return multiboard


func _on_wave_finished(_level: int):
	var lives: float = tower.get_player().get_team().get_lives_percent()
	var clean_wave: bool = lives >= _lives_at_last_wave
	_lives_at_last_wave = lives

	_add_growth(GROWTH_PER_CLEAN_WAVE if clean_wave else GROWTH_PER_WAVE)


func _add_growth(amount: float):
	var new_total: float = minf(tower.user_real + amount, MAX_GROWTH)
	var gained: float = new_total - tower.user_real
	if gained <= 0:
		return

	tower.user_real = new_total
	_refresh_bonus()


func _refresh_bonus():
	var bonus: float = tower.user_real * (1.0 + STRENGTH_PER_LEVEL * tower.get_level())
	tower.modify_property(ModificationType.enm.MOD_DAMAGE_ADD_PERC, bonus - _applied_bonus)
	_applied_bonus = bonus
