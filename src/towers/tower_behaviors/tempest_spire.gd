extends TowerBehavior


# New unique tower: its attacks bounce between creeps, and every
# few attacks it lets out a Thunderclap that hits and stuns all
# creeps around its target.


var stun_bt: BuffType
var multiboard: MultiboardValues

const ATTACKS_PER_THUNDERCLAP: int = 5
const THUNDERCLAP_DAMAGE: float = 3600
const THUNDERCLAP_DAMAGE_ADD: float = 150
const THUNDERCLAP_RANGE: float = 300
const STUN_DURATION: float = 0.5


func load_triggers(triggers: BuffType):
	triggers.add_event_on_attack(on_attack)


func tower_init():
	stun_bt = CbStun.new("stun_bt", 0, 0, false, self)

	multiboard = MultiboardValues.new(1)
	multiboard.set_key(0, "Next Thunderclap")


# NOTE: tower.user_int counts attacks since the last Thunderclap
func on_create(_preceding: Tower):
	tower.user_int = 0


func on_tower_details() -> MultiboardValues:
	multiboard.set_value(0, "in %d attacks" % (ATTACKS_PER_THUNDERCLAP - tower.user_int))

	return multiboard


func on_attack(event: Event):
	tower.user_int += 1
	if tower.user_int < ATTACKS_PER_THUNDERCLAP:
		return
	tower.user_int = 0

	var target: Unit = event.get_target()
	if target == null:
		return

	CombatLog.log_ability(tower, target, "Thunderclap")
	Effect.create_simple_at_unit("res://src/effects/thunder_clap.tscn", target)
	var damage: float = THUNDERCLAP_DAMAGE + THUNDERCLAP_DAMAGE_ADD * tower.get_level()
	var creeps: Array = Utils.get_units_in_range(tower, TargetType.new(TargetType.CREEPS), target.get_position_wc3_2d(), THUNDERCLAP_RANGE)
	for creep in creeps:
		stun_bt.apply_only_timed(tower, creep, STUN_DURATION)
		tower.do_spell_damage(creep, damage, tower.calc_spell_crit_no_bonus())
