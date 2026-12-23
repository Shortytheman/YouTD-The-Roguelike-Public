extends TowerBehavior


# Unique hybrid tower, Darkness + Astral: creeps killed in its
# range complete constellations. Each one adds a lasting bonus
# for towers nearby, in a fixed order (damage, crit chance,
# attack speed, range, item chance, then again). Every 4th
# attack a shooting star falls on the target.


var multiboard: MultiboardValues
# One buff type per kind of bonus, its level is how many
# constellations of that kind there are
var sky_bt_list: Array[BuffType] = []

const KILLS_PER_CONSTELLATION: int = 25
const MAX_CONSTELLATIONS: int = 15
const SKY_RANGE: float = 500
const STAR_EVERY: int = 4
const STAR_RATIO: float = 1.0
const STAR_RATIO_PER_CONSTELLATION: float = 0.05
const STAR_RADIUS: float = 250

# Kind of bonus: [name, modification, value per constellation]
const BONUSES: Array = [
	["damage", ModificationType.enm.MOD_DAMAGE_ADD_PERC, 0.05],
	["crit chance", ModificationType.enm.MOD_ATK_CRIT_CHANCE, 0.04],
	["attack speed", ModificationType.enm.MOD_ATTACKSPEED, 0.05],
	["range", -1, 60.0],
	["item chance", ModificationType.enm.MOD_ITEM_CHANCE_ON_KILL, 0.08],
]

func load_triggers(triggers: BuffType):
	triggers.add_event_on_attack(on_attack)
	triggers.add_periodic_event(shine, 1.0)


func tower_init():
	for bonus in BONUSES:
		var bt: BuffType = BuffType.new("night_sky_%s_bt" % bonus[0].replace(" ", "_"), 1.5, 0, true, self)
		if bonus[1] != -1:
			var mod: Modifier = Modifier.new()
			mod.add_modification(bonus[1], 0, bonus[2])
			bt.set_buff_modifier(mod)
		else:
			bt.add_event_on_create(range_bt_on_change)
			bt.add_event_on_refresh(range_bt_on_change)
			bt.add_event_on_cleanup(range_bt_on_cleanup)
		bt.set_buff_icon("res://resources/icons/generic_icons/star_swirl.tres")
		bt.set_buff_tooltip("Constellation\n+%s from The Night Sky." % bonus[0])
		sky_bt_list.append(bt)

	multiboard = MultiboardValues.new(2)
	multiboard.set_key(0, "Constellations")
	multiboard.set_key(1, "Kills to next")


func on_tower_details() -> MultiboardValues:
	multiboard.set_value(0, "%d/%d" % [get_constellations(), MAX_CONSTELLATIONS])
	multiboard.set_value(1, str(KILLS_PER_CONSTELLATION - tower.user_int % KILLS_PER_CONSTELLATION) if get_constellations() < MAX_CONSTELLATIONS else "-")

	return multiboard


func get_constellations() -> int:
	return mini(tower.user_int / KILLS_PER_CONSTELLATION, MAX_CONSTELLATIONS)


# How many constellations give the bonus of this kind
func get_count(kind: int) -> int:
	var total: int = get_constellations()

	return total / BONUSES.size() + (1 if kind < total % BONUSES.size() else 0)


func on_create(_preceding: Tower):
	HybridTowerHelpers.listen_to_deaths_in_range(tower, on_creep_death)


func on_destruct():
	HybridTowerHelpers.stop_listening(tower)


func on_creep_death(_creep: Unit):
	var before: int = get_constellations()
	tower.user_int += 1
	if get_constellations() > before:
		CombatLog.log_ability(tower, null, "Constellation")
		Effect.create_simple_at_unit("res://src/effects/starfall_target.tscn", tower)


func shine(_event: Event):
	for kind in BONUSES.size():
		var count: int = get_count(kind)
		if count > 0:
			HybridTowerHelpers.buff_towers_in_range(tower, sky_bt_list[kind], SKY_RANGE, count, 1.5)


func on_attack(event: Event):
	tower.user_int2 += 1
	if tower.user_int2 % STAR_EVERY != 0:
		return

	var target: Unit = event.get_target()
	CombatLog.log_ability(tower, target, "Shooting Star")
	Effect.create_simple_at_unit("res://src/effects/starfall_target.tscn", target)
	var ratio: float = STAR_RATIO * (1.0 + STAR_RATIO_PER_CONSTELLATION * get_constellations())
	HybridTowerHelpers.damage_around(tower, target.get_position_wc3_2d(), STAR_RADIUS, tower.get_current_attack_damage_with_bonus() * ratio)


# Range has no modification type, it's added to the tower
# directly (like a relic's) and taken back when the buff ends
func range_bt_on_change(event: Event):
	var buff: Buff = event.get_buff()
	var target: Tower = buff.get_buffed_unit()
	var bonus: float = BONUSES[3][2] * buff.get_level()
	if bonus != buff.user_real:
		target.add_relic_range_bonus(bonus - buff.user_real)
		buff.user_real = bonus


func range_bt_on_cleanup(event: Event):
	var buff: Buff = event.get_buff()
	var target: Tower = buff.get_buffed_unit()
	target.add_relic_range_bonus(-buff.user_real)
	buff.user_real = 0
