extends TowerBehavior


# New tower: puts Thorns on the creeps it hits. While a creep
# has Thorns, every attack hit from any tower also deals a
# little nature spell damage, so fast towers and multicrit
# get the most out of it.


var thorns_bt: BuffType


func get_tier_stats() -> Dictionary:
	return {
		1: {thorn_damage = 60, thorn_damage_add = 2.5},
		2: {thorn_damage = 140, thorn_damage_add = 6.0},
		3: {thorn_damage = 250, thorn_damage_add = 10.0},
	}

const THORNS_DURATION: float = 5.0
# A creep's thorns deal damage at most this many times a
# second, so very fast towers don't make it too strong
const MAX_THORN_HITS_PER_SECOND: int = 10


func load_triggers(triggers: BuffType):
	triggers.add_event_on_damage(on_damage)


func tower_init():
	thorns_bt = BuffType.new("thorns_bt", THORNS_DURATION, 0, false, self)
	thorns_bt.set_buff_icon("res://resources/icons/generic_icons/root_tip.tres")
	thorns_bt.set_buff_tooltip("Thorns\nAttack hits on this creep deal extra nature spell damage.")
	thorns_bt.add_event_on_damaged(thorns_bt_on_damaged)


func on_damage(event: Event):
	var target: Unit = event.get_target()
	thorns_bt.apply(tower, target, tower.get_level())


func thorns_bt_on_damaged(event: Event):
	if event.is_spell_damage():
		return

	var buff: Buff = event.get_buff()
	var creep: Unit = buff.get_buffed_unit()

#	NOTE: user_int is the second the hits are counted for,
#	user_int2 how many hits dealt damage in it
	var second: int = floori(Utils.get_time())
	if buff.user_int != second:
		buff.user_int = second
		buff.user_int2 = 0
	if buff.user_int2 >= MAX_THORN_HITS_PER_SECOND:
		return
	buff.user_int2 += 1

	var damage: float = _stats.thorn_damage + _stats.thorn_damage_add * tower.get_level()
	tower.do_spell_damage(creep, damage, tower.calc_spell_crit_no_bonus())
