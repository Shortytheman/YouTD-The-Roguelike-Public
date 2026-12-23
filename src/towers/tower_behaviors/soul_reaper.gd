extends TowerBehavior


# New unique tower: creeps it kills give it Souls, each one
# adding attack damage. Against champions and bosses it can
# spend all its Souls on one big reap.


var multiboard: MultiboardValues

const MAX_SOULS: int = 60
const DAMAGE_PER_SOUL: float = 0.03
const SOULS_PER_BIG_KILL: int = 2
const REAP_CHANCE: float = 0.25
const REAP_CHANCE_ADD: float = 0.004
# Each Soul spent deals this much of the tower's attack damage
const REAP_DAMAGE_PER_SOUL: float = 0.25
const REAP_DAMAGE_PER_SOUL_ADD: float = 0.005


func load_triggers(triggers: BuffType):
	triggers.add_event_on_kill(on_kill)
	triggers.add_event_on_attack(on_attack)


func tower_init():
	multiboard = MultiboardValues.new(1)
	multiboard.set_key(0, "Souls")


# NOTE: tower.user_int is how many Souls the tower has, kept
# when the tower is replaced by one of the same family
func on_create(preceding: Tower):
	tower.user_int = 0
	if preceding != null && preceding.get_family() == tower.get_family():
		_set_souls(preceding.user_int)


func on_tower_details() -> MultiboardValues:
	multiboard.set_value(0, "%d / %d" % [tower.user_int, MAX_SOULS])

	return multiboard


func on_kill(event: Event):
	var creep: Creep = event.get_target()
	var gained: int = SOULS_PER_BIG_KILL if creep.get_size() >= CreepSize.enm.CHAMPION else 1
	_set_souls(tower.user_int + gained)


func on_attack(event: Event):
	var target: Creep = event.get_target()
	if target == null || target.get_size() < CreepSize.enm.CHAMPION || tower.user_int == 0:
		return
	if !tower.calc_chance(REAP_CHANCE + REAP_CHANCE_ADD * tower.get_level()):
		return

	var souls: int = tower.user_int
	CombatLog.log_ability(tower, target, "Reap (%d souls)" % souls)
	var damage: float = tower.get_current_attack_damage_with_bonus() * souls * (REAP_DAMAGE_PER_SOUL + REAP_DAMAGE_PER_SOUL_ADD * tower.get_level())
	_set_souls(0)
	Effect.create_simple_at_unit("res://src/effects/death_coil.tscn", target)
	tower.do_spell_damage(target, damage, tower.calc_spell_crit_no_bonus())


# Sets the Souls and the damage bonus they give
func _set_souls(souls: int):
	var new_souls: int = clampi(souls, 0, MAX_SOULS)
	var change: int = new_souls - tower.user_int
	tower.user_int = new_souls
	if change != 0:
		tower.modify_property(ModificationType.enm.MOD_DAMAGE_ADD_PERC, change * DAMAGE_PER_SOUL)
